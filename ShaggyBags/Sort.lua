-- ShaggyBags: sorting. First partial stacks of the same item are put together, then every item is moved to its
-- place, many at a time (see the passes below). Only normal bags are sorted.
local SB = ShaggyBags
if not SB or SB.Sort then return end

local CLASS_ORDER = {}   -- item class name -> rank (the game's own order of the auction house classes)
do
	local classes = { GetAuctionItemClasses() }
	-- weapons and armour first, then consumables, trade goods, recipes, gems, quest items, the rest
	local want = { 1, 2, 4, 3, 6, 5, 7, 9, 8, 10, 11, 12 }
	for rank, i in ipairs(want) do if classes[i] then CLASS_ORDER[classes[i]] = rank end end
end

local function Key(link, count)
	local name, _, quality, ilvl, _, kind, sub, _, equip = GetItemInfo(link)
	return {
		(CLASS_ORDER[kind or ""] or 50),
		-(quality or 0),
		kind == "Armor" and (equip or "") or (sub or ""),
		-(ilvl or 0),
		name or link,
		-(count or 1),
	}
end

local function Less(a, b)
	for i = 1, #a do
		if a[i] ~= b[i] then return a[i] < b[i] end
	end
	return false
end

-- the normal-bag slots of a set of bags, in order
local function Slots(bags)
	local out = {}
	for _, bag in ipairs(bags) do
		local _, family = GetContainerNumFreeSlots(bag)
		if family == 0 then
			for slot = 1, GetContainerNumSlots(bag) or 0 do out[#out + 1] = { bag, slot } end
		end
	end
	return out
end

local function Info(s)
	local _, count, locked = GetContainerItemInfo(s[1], s[2])
	return GetContainerItemLink(s[1], s[2]), count or 0, locked
end

local job
local runner = CreateFrame("Frame")
runner:Hide()

-- Many moves go out at once: every pass moves as many items as it can, each in slots that no other move of that
-- pass touches and that the game is not still busy with (a slot stays locked until the server has answered).
-- So a full sort takes a handful of passes, not one wait for every item.

-- put partial stacks of the same item together. Returns moves made, and whether any slot was still locked
local function StackPass(slots)
	local partial = {}   -- itemID -> a slot with room that no move of this pass has touched
	local moves, locked = 0, false
	for _, s in ipairs(slots) do
		local link, count, lock = Info(s)
		if lock then
			locked = true
		elseif link then
			local id = SB.ItemID(link)
			local max = select(8, GetItemInfo(link)) or 1
			if max > 1 and count < max then
				local first = partial[id]
				if first then
					PickupContainerItem(s[1], s[2])
					PickupContainerItem(first[1], first[2])
					if CursorHasItem() then ClearCursor() end
					partial[id] = nil
					moves = moves + 1
				else
					partial[id] = s
				end
			end
		end
	end
	return moves, locked
end

-- move items to their places. Returns moves made, whether any slot was locked, and how many are still out of place
local function SortPass(slots)
	local n = #slots
	local link, count, lock = {}, {}, {}
	local items, locked = {}, false
	for i, s in ipairs(slots) do
		link[i], count[i], lock[i] = Info(s)
		if lock[i] then locked = true end
		if link[i] then items[#items + 1] = { link = link[i], count = count[i] } end
	end
	-- the keys are worked out once per item, not once per comparison
	for _, it in ipairs(items) do
		local k = job.keys[it.link .. "#" .. it.count]
		if not k then k = Key(it.link, it.count) job.keys[it.link .. "#" .. it.count] = k end
		it.key = k
	end
	table.sort(items, function(a, b) return Less(a.key, b.key) end)
	-- where each kind of item still sits out of place (and may be taken from)
	local function Right(i) local w = items[i] return w and link[i] == w.link and count[i] == w.count end
	local from = {}   -- "link#count" -> list of slot numbers holding it that are not where they belong
	local wrong = 0
	for i = 1, n do
		if link[i] and not Right(i) then
			local k = link[i] .. "#" .. count[i]
			from[k] = from[k] or {}
			tinsert(from[k], i)
		end
		if (items[i] or link[i]) and not Right(i) then wrong = wrong + 1 end
	end
	local used, moves = {}, 0
	for i = 1, #items do
		if not Right(i) and not lock[i] and not used[i] then
			local list = from[items[i].link .. "#" .. items[i].count]
			-- the last one of that kind that is free to move
			local pick
			if list then
				for x = #list, 1, -1 do
					local j = list[x]
					if j ~= i and not lock[j] and not used[j] then pick = x break end
				end
			end
			if pick then
				local j = tremove(list, pick)
				PickupContainerItem(slots[j][1], slots[j][2])
				PickupContainerItem(slots[i][1], slots[i][2])
				if CursorHasItem() then ClearCursor() end
				used[i], used[j] = true, true
				moves = moves + 1
			end
		end
	end
	return moves, locked, wrong
end

local function Stop(msg)
	if msg then SB.Print(msg) end
	job = nil
	runner:Hide()
	if SB.Refresh then SB.Refresh() end
end

runner:SetScript("OnUpdate", function(self, e)
	if not job then self:Hide() return end
	job.t = job.t + e
	if job.t < 0.05 then return end
	job.idle = job.idle + job.t
	job.t = 0
	if InCombatLockdown() then return Stop("Sorting stopped: you are in combat.") end
	if CursorHasItem() then ClearCursor() end
	local moves, locked, wrong
	if job.phase == 1 then
		moves, locked = StackPass(job.slots)
		if moves == 0 and not locked then job.phase = 2 job.idle = 0 return end
	else
		moves, locked, wrong = SortPass(job.slots)
		if wrong == 0 and not locked then return Stop("Sorted.") end
	end
	if moves > 0 then
		job.idle = 0
		job.moves = job.moves + moves
		if job.moves > 2000 then return Stop("Sorting stopped (too many moves).") end
	elseif job.idle > 6 then
		-- nothing could be moved for a while: the game is not answering, or an item will not go where it should
		return Stop("Sorting stopped: the game did not finish a move.")
	end
end)

function SB.Sort(bags)
	if job then SB.Print("Already sorting.") return end
	if InCombatLockdown() then SB.Print("Not in combat.") return end
	if bags == SB.BANK and not SB.atBank then SB.Print("The bank can only be sorted at the banker.") return end
	job = { slots = Slots(bags), phase = 1, t = 0, idle = 0, moves = 0, keys = {} }
	runner:Show()
end

function SB.Sorting() return job ~= nil end

-- ------------------------------------------------------------------------------------------------
-- a tab of the guild bank. The server makes these moves one by one and tells everybody at the guild bank about each, so
-- it goes gently: a few at a time, and the next few when those have arrived. Moves inside a tab take nothing out: they
-- are in no log and cost none of the withdrawals of the day. What it does next is worked out anew from what is there, so
-- somebody else taking or putting things meanwhile does no harm.
-- ------------------------------------------------------------------------------------------------
local AT_ONCE, EVERY, PATIENCE = 4, 0.5, 3
local g                                  -- the sort going on: { tab, keys, sent, since, missed, moves, stacked }
local gent = CreateFrame("Frame")
gent:Hide()

local function See(slot)
	local _, count, locked = GetGuildBankItemInfo(g.tab, slot)
	return GetGuildBankItemLink(g.tab, slot), count or 0, locked
end
local function GuildStop(msg)
	if msg then SB.Print(msg) end
	g = nil
	gent:Hide()
	if SB.Refresh then SB.Refresh() end
end
-- from one slot to another (n: only so many of the stack)
local function Move(from, to, n)
	local link, count = See(to)
	if n then SplitGuildBankItem(g.tab, from, n) else PickupGuildBankItem(g.tab, from) end
	PickupGuildBankItem(g.tab, to)
	if CursorHasItem() then ClearCursor() end
	g.sent[#g.sent + 1] = { to, link, count }
	g.moves = g.moves + 1
end
local function Arrived()
	for _, m in ipairs(g.sent) do
		local link, count, locked = See(m[1])
		if locked or (link == m[2] and count == m[3]) then return false end
	end
	return true
end

-- partial stacks of the same item together
local function GuildStack()
	local partial = {}
	for slot = 1, 98 do
		local link, count, locked = See(slot)
		if link and not locked then
			local id = SB.ItemID(link)
			local most = select(8, GetItemInfo(link)) or 1
			if count < most then
				local first = partial[id]
				if first then
					local room = most - select(2, See(first))
					Move(slot, first, count > room and room or nil)
					partial[id] = nil
					if #g.sent >= AT_ONCE then return end
				else partial[id] = slot end
			end
		end
	end
end
-- every item to its place. (Stacks of the same item may lie in any order among themselves: to swap two of them would
-- only pour one into the other.) Returns whether all is in place
local function GuildPlace()
	local link, busy, items = {}, {}, {}
	for slot = 1, 98 do
		local count, locked
		link[slot], count, locked = See(slot)
		busy[slot] = locked
		if link[slot] then
			local id = link[slot] .. "#" .. count
			g.keys[id] = g.keys[id] or Key(link[slot], count)
			items[#items + 1] = { link = link[slot], key = g.keys[id] }
		end
	end
	table.sort(items, function(a, b) return Less(a.key, b.key) end)
	local right = true
	for slot = 1, #items do
		local want = items[slot].link
		if link[slot] ~= want then
			right = false
			if not busy[slot] then
				for from = 98, slot + 1, -1 do
					-- (not one that is in its place already)
					if link[from] == want and not busy[from] and not (items[from] and items[from].link == want) then
						Move(from, slot)
						busy[from], busy[slot] = true, true
						break
					end
				end
				if #g.sent >= AT_ONCE then break end
			end
		end
	end
	return right
end

gent:SetScript("OnUpdate", function(self, e)
	if not g then self:Hide() return end
	g.since = g.since + e
	if g.since < EVERY then return end
	if not SB.atGuild then return GuildStop() end
	if GetCurrentGuildBankTab() ~= g.tab then return GuildStop("Sorting stopped: you went to another tab.") end
	if InCombatLockdown() then return GuildStop("Sorting stopped: you are in combat.") end
	if not Arrived() then
		if g.since < PATIENCE then return end
		g.missed = g.missed + 1
		if g.missed >= 3 then return GuildStop("Sorting stopped: the guild bank did not take a move.") end
	else g.missed = 0 end
	-- (something is held that this did not pick up: you are moving something yourself)
	if CursorHasItem() then return GuildStop("Sorting stopped: you picked something up.") end
	g.sent, g.since = {}, 0
	if not g.stacked then
		GuildStack()
		if #g.sent > 0 then return end
		g.stacked = true
	end
	if GuildPlace() then return GuildStop("The tab is sorted.") end
	if g.moves > 500 then return GuildStop("Sorting stopped (too many moves).") end
end)

function SB.SortGuild(tab)
	if g then return GuildStop("Sorting stopped.") end
	if not SB.atGuild then return end
	if InCombatLockdown() then SB.Print("Not in combat.") return end
	if CursorHasItem() then ClearCursor() end
	g = { tab = tab, keys = {}, sent = {}, since = EVERY, missed = 0, moves = 0 }
	gent:Show()
	if SB.Refresh then SB.Refresh() end
end
function SB.SortingGuild() return g ~= nil end
