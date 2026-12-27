-- ShaggyBags: taking over the game's bag keys and buttons, the bank, opening by itself, and item counts in tooltips
local SB = ShaggyBags
if not SB or SB.Hook then return end

local function IsBag(id) return id and id >= 0 and id <= 4 end

function SB.Hook()
	-- the game's bag functions open these windows instead (the bag keys, the backpack and bag buttons, other addons)
	ToggleBackpack = function() SB.Toggle("bags") end
	OpenBackpack = function() SB.Open("bags") end
	CloseBackpack = function() SB.Close("bags") end
	OpenAllBags = function(force) if force then SB.Open("bags") else SB.Toggle("bags") end end
	CloseAllBags = function() SB.Close("bags") end
	local origToggleBag = ToggleBag
	ToggleBag = function(id)
		if IsBag(id) then SB.Toggle("bags")
		elseif id == KEYRING_CONTAINER or id == -2 then
			local w = SB.Window("bags")
			w.showKeys = true
			SB.Open("bags")
		elseif origToggleBag then origToggleBag(id) end
	end
	if ToggleKeyRing then ToggleKeyRing = function() local w = SB.Window("bags") w.showKeys = not w.showKeys SB.Open("bags") w:Update() end end
	if OpenBag then
		local origOpen = OpenBag
		OpenBag = function(id) if IsBag(id) then SB.Open("bags") else origOpen(id) end end
	end
	if CloseBag then
		local origClose = CloseBag
		CloseBag = function(id) if IsBag(id) then SB.Close("bags") else origClose(id) end end
	end
	-- the bank: this window instead of the game's
	if BankFrame then BankFrame:UnregisterEvent("BANKFRAME_OPENED") end
end

SB.On("BANKFRAME_OPENED", function()
	SB.atBank = true
	SB.SaveAll(true)
	SB.Open("bank")
	if SB.DB().open.bank then SB.Open("bags") end
end)
SB.On("BANKFRAME_CLOSED", function()
	SB.atBank = false
	SB.Close("bank")
	if SB.DB().open.bank then SB.Close("bags") end
end)

-- opening (and closing) with other windows
local OPENERS = {
	{ "merchant", "MERCHANT_SHOW", "MERCHANT_CLOSED" },
	{ "mail", "MAIL_SHOW", "MAIL_CLOSED" },
	{ "auction", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" },
	{ "trade", "TRADE_SHOW", "TRADE_CLOSED" },
	{ "guildbank", "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" },
}
local openedFor = {}
for _, o in ipairs(OPENERS) do
	SB.On(o[2], function()
		if SB.DB().open[o[1]] and not SB.IsOpen("bags") then
			SB.Open("bags")
			openedFor[o[1]] = true
		end
	end)
	SB.On(o[3], function()
		if openedFor[o[1]] then
			openedFor[o[1]] = nil
			SB.Close("bags")
		end
	end)
end

-- ------------------------------------------------------------------------------------------------
-- the guild bank, kept for each guild: guilds[realm][guild] = { at, tabs = { [n] = { items = { [slot] = "item:...;count" } } } }
-- The server tells of one tab at a time and only when asked, so each you may look into is asked for in turn while it is
-- open. With ShaggyJournal installed there is nothing to do: it keeps the same, and is read here.
-- ------------------------------------------------------------------------------------------------
local guildOpen, asked, askAt = false, {}, 0
local noteIn, askIn                     -- (seconds left until each is done)
local clock = CreateFrame("Frame")
clock:Hide()
local function NoteGuild()
	local guild = GetGuildInfo("player")
	if not guild then return end
	local db, realm = SB.DB(), GetRealmName() or "?"
	db.guilds = type(db.guilds) == "table" and db.guilds or {}
	db.guilds[realm] = db.guilds[realm] or {}
	local g = { at = time(), money = GetGuildBankMoney(), tabs = db.guilds[realm][guild] and db.guilds[realm][guild].tabs or {} }
	db.guilds[realm][guild] = g
	for tab in pairs(asked) do
		if select(3, GetGuildBankTabInfo(tab)) then
			local items = {}
			for slot = 1, 98 do
				local link = GetGuildBankItemLink(tab, slot)
				local item = link and link:match("item:[%-%d:]+")
				if item then items[slot] = item .. ";" .. (select(2, GetGuildBankItemInfo(tab, slot)) or 1) end
			end
			local name, icon = GetGuildBankTabInfo(tab)
			g.tabs[tab] = { items = items, name = name, icon = icon }
		end
	end
end
local function AskTab()
	while askAt < (GetNumGuildBankTabs() or 0) do
		askAt = askAt + 1
		if select(3, GetGuildBankTabInfo(askAt)) then
			asked[askAt] = true
			QueryGuildBankTab(askAt)
			askIn = 2                        -- (no answer: on to the next one all the same)
			return
		end
	end
end
clock:SetScript("OnUpdate", function(self, e)
	if not guildOpen then self:Hide() return end
	if noteIn then noteIn = noteIn - e if noteIn <= 0 then noteIn = nil NoteGuild() end end
	if askIn then askIn = askIn - e if askIn <= 0 then askIn = nil AskTab() end end
	if not noteIn and not askIn then self:Hide() end
end)
SB.On("GUILDBANKFRAME_OPENED", function()
	if IsAddOnLoaded("ShaggyJournal") then return end
	guildOpen, asked, askAt, noteIn, askIn = true, {}, 0, nil, 1
	clock:Show()
end)
SB.On("GUILDBANKFRAME_CLOSED", function() guildOpen = false end)
SB.On("GUILDBANKBAGSLOTS_CHANGED", function()
	if not guildOpen then return end
	noteIn = 0.3
	if askAt > 0 then askIn = 0.6 end
	clock:Show()
end)

-- how many of an item the guild banks seen on this realm hold: { { guild, count }, ... }. Counted once for each, until
-- it is seen again; when both addons have one, the newer
local counted = {}
SB.On("GUILDBANKFRAME_CLOSED", function() counted = {} end)
-- the guild banks seen on this realm: { [guild] = { at, money, tabs } }
function SB.Guilds()
	local realm, newest = GetRealmName() or "?", {}
	for _, all in ipairs({ SB.DB().guilds or {}, type(ShaggyJournalDB) == "table" and ShaggyJournalDB.guilds or {} }) do
		for guild, g in pairs(all[realm] or {}) do
			if not newest[guild] or (g.at or 0) > (newest[guild].at or 0) then newest[guild] = g end
		end
	end
	return newest
end
function SB.GuildCounts(id)
	local newest, out = SB.Guilds(), {}
	for guild, g in pairs(newest) do
		local c = counted[guild]
		if not c or c.at ~= g.at then
			c = { at = g.at, n = {} }
			counted[guild] = c
			for _, tab in pairs(g.tabs or {}) do
				for _, s in pairs(tab.items or {}) do
					local item = tonumber(s:match("item:(%d+)"))
					if item then c.n[item] = (c.n[item] or 0) + (tonumber(s:match(";(%d+)$")) or 1) end
				end
			end
		end
		if c.n[id] then out[#out + 1] = { guild, c.n[id] } end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

-- ------------------------------------------------------------------------------------------------
-- item tooltips: how many each character has
-- ------------------------------------------------------------------------------------------------
-- Recipes fill the tooltip in two goes (the item they teach, then the rest) and the game calls us after each:
-- the counts go after the second, once. A recipe filled in one go is done on the next frame, and remembered.
local RECIPE = select(9, GetAuctionItemClasses())
local oneGo, waiting = {}, {}
local AddCounts
local late = CreateFrame("Frame")
late:Hide()
late:SetScript("OnUpdate", function(self)
	self:Hide()
	local list = waiting
	waiting = {}
	for _, w in ipairs(list) do
		local tip, id = w[1], w[2]
		if tip.shaggyBagsHalf and not tip.shaggyBagsCounted and tip:IsShown() then
			local _, link = tip:GetItem()
			if SB.ItemID(link) == id then
				oneGo[id] = true
				pcall(AddCounts, tip)
			end
		end
	end
end)

AddCounts = function(tip)
	if tip.shaggyBagsCounted or not SB.DB().counts then return end
	local _, link = tip:GetItem()
	local id = SB.ItemID(link)
	if not id then return end
	if RECIPE and not oneGo[id] and not tip.shaggyBagsHalf and select(6, GetItemInfo(link)) == RECIPE then
		tip.shaggyBagsHalf = true
		waiting[#waiting + 1] = { tip, id }
		late:Show()
		return
	end
	tip.shaggyBagsCounted = true
	local counts = SB.Counts(id)
	local guilds = SB.GuildCounts(id)
	local names = {}
	for name in pairs(counts) do names[#names + 1] = name end
	if #names == 0 and #guilds == 0 then return end
	table.sort(names)
	local total = 0
	for _, name in ipairs(names) do
		local c = counts[name]
		local parts = {}
		if c[1] > 0 then parts[#parts + 1] = "Bags x" .. c[1] end
		if c[2] > 0 then parts[#parts + 1] = "Bank x" .. c[2] end
		total = total + c[1] + c[2]
		-- (in the color of its class)
		local class = SB.Char(name).class
		local k = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
		tip:AddDoubleLine(name, table.concat(parts, ", "), k and k.r or 0.8, k and k.g or 0.7, k and k.b or 0.4, 1, 1, 1)
	end
	if #names > 1 then tip:AddDoubleLine("Total", "x" .. total, 0.8, 0.7, 0.4, 1, 1, 1) end
	-- (not in the total: it is the guild's)
	for _, g in ipairs(guilds) do tip:AddDoubleLine("<" .. g[1] .. ">", "Guild Bank x" .. g[2], 0.8, 0.7, 0.4, 1, 1, 1) end
	tip:Show()
end

SB.On("PLAYER_LOGIN", function()
	for _, tip in ipairs({ GameTooltip, ItemRefTooltip }) do
		if tip then
			tip:HookScript("OnTooltipSetItem", function(t) pcall(AddCounts, t) end)
			tip:HookScript("OnTooltipCleared", function(t) t.shaggyBagsCounted, t.shaggyBagsHalf = nil, nil end)
		end
	end
end)
