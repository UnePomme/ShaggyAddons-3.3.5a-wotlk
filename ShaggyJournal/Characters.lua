--[[
	ShaggyJournal: all your characters. Each one notes what it has while you play it (level, gold, time played, gear,
	professions, tokens, raid lockouts, mail and quests), so that any other
	can look it up. What is in bags and banks is noted here too, unless ShaggyBags is there: that keeps it already.
]]
local SJ = ShaggyJournal
local GREY, GOLD, YES, NO = "|cff8c8c8c", "|cffffd100", SJ.YES, SJ.NO
local DAY, HOUR, TOP = 86400, 3600, 80
local list, details, search, picked
local Refresh

-- ------------------------------------------------------------------------------------------------
-- small things
-- ------------------------------------------------------------------------------------------------
local function Realm() return GetRealmName() or "?" end
local function Me() return UnitName("player") or "?" end
local function Money(c)
	c = math.floor((c or 0) + 0.5)
	local g, s, k, out = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100, {}
	if g > 0 then
		local t = tostring(g):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
		out[1] = t .. "|cffffd70ag|r"
	end
	if s > 0 then out[#out + 1] = s .. "|cffc7c7cfs|r" end
	if k > 0 or #out == 0 then out[#out + 1] = k .. "|cffeda55fc|r" end
	return table.concat(out, " ")
end
local function Span(sec)
	sec = math.max(0, sec or 0)
	local d, h, m = math.floor(sec / DAY), math.floor(sec % DAY / HOUR), math.floor(sec % HOUR / 60)
	if d > 0 then return d .. "d " .. h .. "h" end
	if h > 0 then return h .. "h " .. m .. "m" end
	return m .. "m"
end
local function Color(class, text)
	local c = RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]
	if not c then return text end
	return ("|cff%02x%02x%02x%s|r"):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5, text)
end

-- this character's own record
local function Mine()
	local db = SJ.DB()
	db.alts[Realm()] = db.alts[Realm()] or {}
	local r = db.alts[Realm()]
	r[Me()] = r[Me()] or {}
	return r[Me()]
end

-- the game's lists with headings hide what is under a folded one: opened for the reading, and folded again after it
local busy, quiet = false, 0
local function Unfolded(count, head, open, shut, read)
	local folded, i = {}, 1
	while i <= count() do
		local name, is, closed = head(i)
		if is and closed and name then folded[name] = true open(i) end
		i = i + 1
	end
	for k = 1, count() do read(k) end
	if next(folded) then
		for k = count(), 1, -1 do
			local name, is, closed = head(k)
			if is and not closed and folded[name] then shut(k) end
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- noting
-- ------------------------------------------------------------------------------------------------
local started = false
local NoteBags
local Note = {}

function Note.self(a)
	a.level, a.side, a.at = UnitLevel("player"), SJ.Side(), time()
	a.className, a.class = UnitClass("player")
	a.race = (UnitRace("player"))
	a.guild, a.guildRank = GetGuildInfo("player")
	a.zone, a.sub = GetRealZoneText(), GetSubZoneText and GetSubZoneText() or nil
	a.home = GetBindLocation and GetBindLocation() or nil
	a.xp, a.xpMax = UnitXP("player"), UnitXPMax("player")
	a.rest, a.resting = GetXPExhaustion() or 0, IsResting() and true or false
end
function Note.money(a) a.money = GetMoney() end

function Note.gear(a)
	a.gear = {}
	local sum, n = 0, 0
	for slot = 1, 19 do
		local link = GetInventoryItemLink("player", slot)
		if link then
			a.gear[slot] = link:match("item:[%-%d:]+") or link
			local lvl = slot ~= 4 and slot ~= 19 and select(4, GetItemInfo(link))
			if lvl then sum, n = sum + lvl, n + 1 end
		end
	end
	a.ilvl = n > 0 and sum / n or 0
end

function Note.talents(a)
	a.specs, a.spec = {}, GetActiveTalentGroup and GetActiveTalentGroup() or 1
	for g = 1, GetNumTalentGroups and GetNumTalentGroups() or 1 do
		local pts, best, name = {}, 0, nil
		for i = 1, 3 do
			local n, _, p = GetTalentTabInfo(i, false, false, g)
			pts[i] = p or 0
			if pts[i] > best then best, name = pts[i], n end
		end
		a.specs[g] = { name, table.concat(pts, " / ") }
	end
end

function Note.skills(a)
	local out, under = {}, nil
	Unfolded(GetNumSkillLines, function(i) local n, head, open = GetSkillLineInfo(i) return n, head, not open end, ExpandSkillHeader, CollapseSkillHeader, function(i)
		local name, head, _, rank, _, _, max, drop = GetSkillLineInfo(i)
		if head then under = name
		elseif name and (drop or under and under:find("^Secondary") ) then out[#out + 1] = { name, rank, max, drop and 1 or 2 } end
	end)
	a.skills = out
end

function Note.tokens(a)
	if not GetCurrencyListSize then return end
	local out = {}
	Unfolded(GetCurrencyListSize, function(i) local n, head, open = GetCurrencyListInfo(i) return n, head, not open end,
		function(i) ExpandCurrencyList(i, 1) end, function(i) ExpandCurrencyList(i, 0) end, function(i)
		local name, head, _, unused, _, count, _, icon, item = GetCurrencyListInfo(i)
		if name and not head and (count or 0) > 0 then out[#out + 1] = { name, count, item or 0 } end
	end)
	a.tokens = out
end

function Note.quests(a)
	local out, at = {}, GetQuestLogSelection and GetQuestLogSelection() or 0
	Unfolded(GetNumQuestLogEntries, function(i) local n, _, _, _, head, closed = GetQuestLogTitle(i) return n, head, closed end, ExpandQuestHeader, CollapseQuestHeader, function(i)
		local name, level, _, _, head, _, complete, daily = GetQuestLogTitle(i)
		if name and not head then out[#out + 1] = { name, level or 0, complete == 1 and 1 or complete == -1 and -1 or 0, daily and 1 or 0 } end
	end)
	if at > 0 and GetQuestLogSelection() ~= at then SelectQuestLogEntry(at) end
	a.quests = out
end

function Note.locks(a)
	local out = {}
	for i = 1, GetNumSavedInstances() do
		local name, _, reset, _, locked, extended, _, raid, _, mode = GetSavedInstanceInfo(i)
		if name and (locked or extended) and (reset or 0) > 0 then out[#out + 1] = { name, mode or "", time() + reset, raid and 1 or 0 } end
	end
	a.locks = out
end

function Note.points(a)
	a.points = GetTotalAchievementPoints and GetTotalAchievementPoints() or nil
	-- (kept by earlier versions, for a page that is gone)
	a.reps, a.companions, a.done, a.questsDone = nil, nil, nil, nil
end

local function Do(what)
	if not started then return end
	local ok, err = pcall(Note[what], Mine())
	if not ok then geterrorhandler()(err) end
end
-- (a burst of events is noted once, a moment later)
local LISTS = { skills = true, tokens = true, quests = true }
local function Soon(what, wait)
	return function()
		-- (opening and folding the lists sets off the same events: those are not news)
		if not started or LISTS[what] and (busy or GetTime() < quiet) then return end
		SJ.Later("note " .. what, wait or 1, function()
			busy = true
			Do(what)
			busy, quiet = false, GetTime() + 0.5
			SJ.Later("noted", 0.1, function() if Refresh then Refresh(true) end end)
		end)
	end
end

-- time played: the server is asked at login, without its two lines in the chat
local muted
local function Unmute()
	if not muted then return end
	for _, f in ipairs(muted) do f:RegisterEvent("TIME_PLAYED_MSG") end
	muted = nil
end
local function AskPlayed()
	if muted or not RequestTimePlayed then return end
	muted = {}
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local f = _G["ChatFrame" .. i]
		if f and f.IsEventRegistered and f:IsEventRegistered("TIME_PLAYED_MSG") then f:UnregisterEvent("TIME_PLAYED_MSG") muted[#muted + 1] = f end
	end
	RequestTimePlayed()
	SJ.Later("unmute", 15, Unmute)
end
SJ.On("TIME_PLAYED_MSG", function(total, level)
	local a = Mine()
	a.played, a.playedLevel, a.playedAt = total, level, time()
	SJ.Later("unmute", 0.2, Unmute)
end)

SJ.On("PLAYER_LOGIN", function()
	SJ.Later("characters", 4, function()
		started = true
		busy = true
		for _, what in ipairs({ "self", "money", "gear", "talents", "skills", "tokens", "quests", "points" }) do Do(what) end
		busy, quiet = false, GetTime() + 0.5
		NoteBags({ 0, 1, 2, 3, 4 }, "at")
		if RequestRaidInfo then RequestRaidInfo() end
		AskPlayed()
		SJ.MailNotice()
	end)
end)
SJ.On("PLAYER_MONEY", Soon("money", 0.5))
for _, e in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING", "ZONE_CHANGED_NEW_AREA", "PLAYER_GUILD_UPDATE" }) do SJ.On(e, Soon("self")) end
SJ.On("PLAYER_EQUIPMENT_CHANGED", Soon("gear"))
SJ.On("PLAYER_TALENT_UPDATE", Soon("talents"))
SJ.On("ACTIVE_TALENT_GROUP_CHANGED", Soon("talents"))
SJ.On("SKILL_LINES_CHANGED", Soon("skills", 2))
SJ.On("CURRENCY_DISPLAY_UPDATE", Soon("tokens", 2))
SJ.On("QUEST_LOG_UPDATE", Soon("quests", 3))
SJ.On("ACHIEVEMENT_EARNED", Soon("points", 3))
SJ.On("UPDATE_INSTANCE_INFO", Soon("locks", 0.5))
-- (nothing is read as you log out: the game has let go of it by then, and says 0 to everything)
SJ.On("PLAYER_LOGOUT", function() if started then Mine().at = time() end end)

SJ.On("MAIL_INBOX_UPDATE", function()
	if not started then return end
	local m = { at = time(), n = 0, money = 0, items = {} }
	local shown, all = GetInboxNumItems()
	for i = 1, shown or 0 do
		local _, _, sender, subject, money, cod, days, has = GetInboxHeaderInfo(i)
		m.n = m.n + 1
		m.money = m.money + (money or 0)
		if days and (has or (money or 0) > 0) then
			local ends = time() + math.floor(days * DAY)
			if not m.soon or ends < m.soon then m.soon = ends end
		end
		if has then
			for k = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
				local link = GetInboxItemLink(i, k)
				local id = link and tonumber(link:match("item:(%d+)"))
				if id then m.items[#m.items + 1] = id .. ";" .. (select(3, GetInboxItem(i, k)) or 1) end
			end
		end
	end
	m.n = math.max(m.n, all or 0)
	Mine().mail = m
end)
SJ.On("AUCTION_OWNED_LIST_UPDATE", function()
	if not started then return end
	local n, all = GetNumAuctionItems("owner")
	Mine().auctions = { math.max(n or 0, all or 0), time() }
end)

-- bags and bank, kept the way ShaggyBags does ({ bags = { [bag] = { size, items = { [slot] = "item:...;count" } } }, at,
-- bankAt }). With ShaggyBags installed there is nothing to do: BagsOf looks there first.
local BAGS, BANK = { 0, 1, 2, 3, 4 }, { -1, 5, 6, 7, 8, 9, 10, 11 }
local bankOpen = false
local function KeepsBags() return IsAddOnLoaded and IsAddOnLoaded("ShaggyBags") and true or false end
NoteBags = function(which, stamp)
	if not started then return end
	local a = Mine()
	if KeepsBags() then a.store = nil return end
	a.store = a.store or { bags = {} }
	for _, bag in ipairs(which) do
		local entry = { size = GetContainerNumSlots(bag) or 0, items = {} }
		for slot = 1, entry.size do
			local link = GetContainerItemLink(bag, slot)
			local item = link and link:match("item:[%-%d:]+")
			if item then entry.items[slot] = item .. ";" .. (select(2, GetContainerItemInfo(bag, slot)) or 1) end
		end
		a.store.bags[bag] = entry
	end
	a.store[stamp] = time()
	SJ.Later("noted", 0.1, function() if Refresh then Refresh(true) end end)
end
local function BagsSoon() SJ.Later("note bags", 1, function() NoteBags(BAGS, "at") end) end
-- (the bank can be read only while it is open)
local function BankSoon()
	if bankOpen then SJ.Later("note bank", 0.1, function() if bankOpen then NoteBags(BANK, "bankAt") end end) end
end
SJ.On("BAG_UPDATE", function() BagsSoon() BankSoon() end)
SJ.On("PLAYERBANKSLOTS_CHANGED", BankSoon)
SJ.On("PLAYERBANKBAGSLOTS_CHANGED", BankSoon)
SJ.On("BANKFRAME_OPENED", function() bankOpen = true BankSoon() end)
SJ.On("BANKFRAME_CLOSED", function() bankOpen = false end)

-- the guild bank, kept for each guild: { at, money, tabs = { [n] = { name, items = { [slot] = "item:...;count" } } } }.
-- The server tells of one tab at a time and only when asked, so each you may look into is asked for in turn while it is open.
local guildOpen, asked, askAt = false, {}, 0
local function NoteGuild()
	local guild = GetGuildInfo("player")
	if not guildOpen or not guild then return end
	local db, realm = SJ.DB(), Realm()
	db.guilds[realm] = db.guilds[realm] or {}
	local g = db.guilds[realm][guild] or { tabs = {} }
	db.guilds[realm][guild] = g
	g.at, g.money = time(), GetGuildBankMoney()
	for tab in pairs(asked) do
		local name, _, may = GetGuildBankTabInfo(tab)
		if may then
			local t = { name = name, items = {} }
			for slot = 1, 98 do
				local link = GetGuildBankItemLink(tab, slot)
				local item = link and link:match("item:[%-%d:]+")
				if item then t.items[slot] = item .. ";" .. (select(2, GetGuildBankItemInfo(tab, slot)) or 1) end
			end
			g.tabs[tab] = t
		end
	end
	SJ.Later("noted", 0.1, function() if Refresh then Refresh(true) end end)
end
local function AskTab()
	while guildOpen and askAt < (GetNumGuildBankTabs() or 0) do
		askAt = askAt + 1
		if select(3, GetGuildBankTabInfo(askAt)) then
			asked[askAt] = true
			QueryGuildBankTab(askAt)
			-- (no answer: on to the next one all the same)
			SJ.Later("guild tab", 2, AskTab)
			return
		end
	end
end
SJ.On("GUILDBANKFRAME_OPENED", function()
	guildOpen, asked, askAt = true, {}, 0
	SJ.Later("guild tab", 1, AskTab)
end)
SJ.On("GUILDBANKFRAME_CLOSED", function() guildOpen = false end)
SJ.On("GUILDBANKBAGSLOTS_CHANGED", function()
	if not guildOpen then return end
	SJ.Later("note guild", 0.3, NoteGuild)
	if askAt > 0 then SJ.Later("guild tab", 0.6, AskTab) end
end)

-- profession cooldowns (transmutes, cloth ...), when a profession's window is open
SJ.On("TRADE_SKILL_UPDATE", function()
	if not started or not GetNumTradeSkills or IsTradeSkillLinked and IsTradeSkillLinked() then return end
	local a = Mine()
	a.cooldowns = a.cooldowns or {}
	local seen = {}
	for i = 1, GetNumTradeSkills() do
		local name, kind = GetTradeSkillInfo(i)
		if name and kind ~= "header" then
			-- (the transmutes share one)
			if name:find("^Transmute") then name = "Transmutes" end
			seen[name] = math.max(seen[name] or 0, GetTradeSkillCooldown(i) or 0)
		end
	end
	for name, left in pairs(seen) do
		if left > 60 then a.cooldowns[name] = time() + math.floor(left)
		elseif a.cooldowns[name] and a.cooldowns[name] > time() then a.cooldowns[name] = nil end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- looking up
-- ------------------------------------------------------------------------------------------------
-- every character: { realm, name, key, a (its record), me }. One that only ShaggyBags knows so far is there as well.
local function Everyone()
	local out, all = {}, SJ.DB().altRealms
	local have = {}
	for realm, chars in pairs(SJ.DB().alts) do
		if all or realm == Realm() then
			for name, a in pairs(chars) do
				have[realm .. "/" .. name] = true
				out[#out + 1] = { realm = realm, name = name, key = realm .. "/" .. name, a = a, me = realm == Realm() and name == Me() }
			end
		end
	end
	local bags = type(ShaggyBagsDB) == "table" and type(ShaggyBagsDB.realms) == "table" and ShaggyBagsDB.realms or {}
	for realm, chars in pairs(bags) do
		if (all or realm == Realm()) and type(chars) == "table" then
			for name, c in pairs(chars) do
				local key = realm .. "/" .. name
				if type(c) == "table" and c.class and not have[key] and not SJ.DB().altGone[key] then
					out[#out + 1] = { realm = realm, name = name, key = key, thin = true,
						a = { class = c.class, side = c.faction == "Horde" and "H" or "A", money = c.money, at = c.at } }
				end
			end
		end
	end
	return out
end
local function BagsOf(e)
	local r = type(ShaggyBagsDB) == "table" and type(ShaggyBagsDB.realms) == "table" and ShaggyBagsDB.realms[e.realm]
	local c = r and r[e.name]
	if type(c) == "table" and type(c.bags) == "table" then return c end
	c = e.a.store
	return type(c) == "table" and type(c.bags) == "table" and c or nil
end

-- the rested bonus by now: a twentieth of a level for each eight hours in an inn or a city, a quarter of that elsewhere,
-- and never more than a level and a half
local function RestNow(e)
	local a = e.a
	if not a.xpMax or a.xpMax == 0 or (a.level or 0) >= TOP then return nil end
	local rest = a.rest or 0
	if not e.me then rest = rest + a.xpMax * 0.05 * (time() - (a.at or time())) / (8 * HOUR) * (a.resting and 1 or 0.25) end
	return math.min(1.5, rest / a.xpMax)
end
local function Played(e)
	local a = e.a
	if not a.played then return nil end
	return a.played + (e.me and time() - (a.playedAt or time()) or 0)
end
local function GuildOf(e)
	local r = e.a.guild and SJ.DB().guilds[e.realm]
	return r and r[e.a.guild] or nil
end
local function LocksOf(e)
	local out = {}
	for _, l in ipairs(e.a.locks or {}) do if l[3] > time() then out[#out + 1] = l end end
	table.sort(out, function(x, y) if x[3] ~= y[3] then return x[3] < y[3] end return x[1] < y[1] end)
	return out
end

-- where a thing is: { [character's key] = { bags, bank, worn, mail } }
local function Things(want)
	local found, order = {}, {}
	local function Add(e, id, where, n)
		if not id then return end
		local t = found[id]
		if t == nil then
			local name = GetItemInfo(id) or SJ.DATA.names[id] and SJ.DATA.names[id]:sub(2)
			t = name and name:lower():find(want, 1, true) and { id = id, name = name, total = 0, who = {} } or false
			found[id] = t
			if t then order[#order + 1] = t end
		end
		if not t then return end
		t.who[e.key] = t.who[e.key] or { e = e, 0, 0, 0, 0, 0 }
		t.who[e.key][where] = t.who[e.key][where] + n
		if where == 5 then t.guild = (t.guild or 0) + n else t.total = t.total + n end
	end
	for _, e in ipairs(Everyone()) do
		local c = BagsOf(e)
		if c then
			for bag, b in pairs(c.bags) do
				local where = (bag == -1 or bag >= 5 and bag <= 11) and 2 or 1
				for _, s in pairs(type(b) == "table" and b.items or {}) do Add(e, tonumber(s:match("item:(%d+)")), where, tonumber(s:match(";(%d+)$")) or 1) end
			end
		end
		for _, s in pairs(e.a.gear or {}) do Add(e, tonumber(s:match("item:(%d+)")), 3, 1) end
		for _, s in ipairs(e.a.mail and e.a.mail.items or {}) do Add(e, tonumber(s:match("^(%d+)")), 4, tonumber(s:match(";(%d+)$")) or 1) end
	end
	for realm, guilds in pairs(SJ.DB().guilds) do
		if SJ.DB().altRealms or realm == Realm() then
			for name, g in pairs(guilds) do
				local e = { key = "~" .. realm .. "/" .. name, realm = realm, name = "<" .. name .. ">", a = {} }
				for _, tab in pairs(g.tabs) do
					for _, s in pairs(tab.items) do Add(e, tonumber(s:match("item:(%d+)")), 5, tonumber(s:match(";(%d+)$")) or 1) end
				end
			end
		end
	end
	table.sort(order, function(x, y) if x.name ~= y.name then return x.name < y.name end return x.id < y.id end)
	return order
end

-- ------------------------------------------------------------------------------------------------
-- the page
-- ------------------------------------------------------------------------------------------------
StaticPopupDialogs["SHAGGYJOURNAL_FORGET"] = {
	text = "Forget %s? Only what ShaggyJournal has noted about this character goes. It is noted again the next time you play it.",
	button1 = "Forget", button2 = CANCEL or "Cancel", timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function(_, e)
		if not e then return end
		if SJ.DB().alts[e.realm] then SJ.DB().alts[e.realm][e.name] = nil end
		if SJ.DB().chars[e.realm] then SJ.DB().chars[e.realm][e.name] = nil end
		SJ.DB().altGone[e.key] = true
		picked, list.pickedKey = nil, nil
		Refresh()
	end,
}

local SLOTS = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Ring", "Ring", "Trinket", "Trinket", "Back", "Main hand", "Off hand", "Ranged", "Tabard" }
local ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
local Detail

-- a heading that folds what is under it (as everywhere: a "+" before one that is folded)
local function Section(lines, key, title, sub)
	local shut = SJ.DB().shut
	local k = "character:" .. key
	lines[#lines + 1] = { GOLD .. (shut[k] and "+ " or "") .. title .. "|r", size = sub and 13 or 14, gap = sub and 4 or 10, indent = sub and 8 or 0, rule = true, tipTitle = title, tip = shut[k] and "Click to open." or "Click to fold away.",
		click = function() shut[k] = not shut[k] or nil Detail(true) end }
	return not shut[k]
end

-- slots free and slots in all, over some bags (nil: nothing known of them)
local function Slots(c, which)
	local size, used = 0, 0
	for _, bag in ipairs(which) do
		local b = c.bags[bag]
		if type(b) == "table" then size = size + (b.size or 0) for _ in pairs(b.items or {}) do used = used + 1 end end
	end
	if size > 0 then return size - used, size end
end

-- the things in some bags: the best first, the same ones together
local function ItemLines(lines, from, indent)
	local count, all = {}, {}
	for _, items in ipairs(from) do
		for _, s in pairs(items) do
			local id = tonumber(s:match("item:(%d+)"))
			if id then
				local t = count[id]
				if not t then
					local name, _, quality = GetItemInfo(id)
					t = { id = id, n = 0, name = name or SJ.DATA.names[id] and SJ.DATA.names[id]:sub(2) or "", quality = quality or -1, tip = s:match("item:([%-%d:]+)") }
					count[id] = t
					all[#all + 1] = t
				end
				t.n = t.n + (tonumber(s:match(";(%d+)$")) or 1)
			end
		end
	end
	table.sort(all, function(x, y)
		if x.quality ~= y.quality then return x.quality > y.quality end
		if x.name ~= y.name then return x.name < y.name end
		return x.id < y.id
	end)
	for _, t in ipairs(all) do lines[#lines + 1] = { SJ.ItemName(t.id) .. (t.n > 1 and " x" .. t.n or ""), indent = indent, item = t.tip or t.id } end
	if #all == 0 then lines[#lines + 1] = { GREY .. "Empty|r", indent = indent } end
end

-- how old what follows is
local function AsItWas(at)
	local ago = time() - at
	return { GREY .. "As it was " .. (ago < 60 and "less than a minute" or Span(ago)) .. " ago|r", indent = 8 }
end

-- what is in the bags, or in the bank
local function StoreLines(e, lines, key, title, which, at)
	local c = BagsOf(e)
	if not c then return end
	local free, size = Slots(c, which)
	at = tonumber(c[at])
	if not Section(lines, key, title .. (free and (" (%d of %d slots free)"):format(free, size) or "")) then return end
	if not free then
		lines[#lines + 1] = { GREY .. (which == BANK and "Not seen yet: open the bank once on this character.|r" or "Not seen yet.|r"), indent = 8 }
		return
	end
	if at and not (e.me and which == BAGS) then lines[#lines + 1] = AsItWas(at) end
	local from = {}
	for _, bag in ipairs(which) do if type(c.bags[bag]) == "table" then from[#from + 1] = c.bags[bag].items or {} end end
	ItemLines(lines, from, 8)
end

-- the bank of the character's guild, tab by tab
local function GuildLines(e, lines)
	if not e.a.guild then return end
	local g = GuildOf(e)
	if not Section(lines, "guildbank", "Guild bank") then return end
	if not g then
		lines[#lines + 1] = { GREY .. "Not seen yet: open the bank of <" .. e.a.guild .. "> once.|r", indent = 8 }
		return
	end
	if g.at then lines[#lines + 1] = AsItWas(g.at) end
	if g.money then lines[#lines + 1] = { "Gold: " .. Money(g.money), indent = 8 } end
	local tabs = {}
	for n in pairs(g.tabs) do tabs[#tabs + 1] = n end
	table.sort(tabs)
	for _, n in ipairs(tabs) do
		local t = g.tabs[n]
		if Section(lines, "guildbank" .. n, t.name and t.name ~= "" and t.name or "Tab " .. n, true) then ItemLines(lines, { t.items }, 16) end
	end
end

local function OneCharacter(e)
	local a = e.a
	local lines = { { Color(a.class, e.name), size = 17 } }
	local function Add(t, indent, more)
		local l = more or {}
		l[1], l.indent = t, indent or 8
		lines[#lines + 1] = l
	end
	Add((a.level and "Level " .. a.level .. " " or "") .. (a.race and a.race .. " " or "") .. (a.className or LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[a.class] or "") .. (a.guild and "   " .. GREY .. "<" .. a.guild .. ">|r" or ""), 0)
	if e.thin then
		Add("Gold: " .. Money(a.money), 0, { gap = 8 })
		Add(GREY .. "Log in on this character once, and the rest is filled in.|r", 0, { gap = 8 })
		StoreLines(e, lines, "bags", "Bags", BAGS, "at")
		StoreLines(e, lines, "bank", "Bank", BANK, "bankAt")
		return lines
	end
	Add(e.me and YES .. "You are playing it now.|r" or GREY .. "Last played " .. Span(time() - (a.at or time())) .. " ago" .. (a.zone and a.zone ~= "" and ", in " .. a.zone or "") .. "|r", 0)

	if Section(lines, "overview", "Overview") then
		Add("Gold: " .. Money(a.money))
		local played = Played(e)
		if played then Add("Time played: " .. Span(played) .. ((a.level or 0) < TOP and a.playedLevel and GREY .. "   this level: " .. Span(a.playedLevel) .. "|r" or "")) end
		if (a.level or 0) < TOP and (a.xpMax or 0) > 0 then
			Add(("Experience: %d%%"):format((a.xp or 0) / a.xpMax * 100) .. GREY .. ("   rested: %d%% of a level|r"):format((RestNow(e) or 0) * 100))
		end
		for g, s in ipairs(a.specs or {}) do
			if s[1] then Add("Talents: " .. s[1] .. "  " .. GREY .. s[2] .. "|r" .. (#a.specs > 1 and g == a.spec and GREY .. "   (in use)|r" or "")) end
		end
		if a.home and a.home ~= "" then Add("Hearthstone: " .. a.home) end
		if a.points then Add("Achievement points: " .. a.points) end
		local c = BagsOf(e)
		if c then
			local free, size = Slots(c, BAGS)
			if free then Add(("Bags: %d of %d slots free"):format(free, size)) end
			free, size = Slots(c, BANK)
			if free then Add(("Bank: %d of %d slots free"):format(free, size)) end
		end
		if a.auctions and a.auctions[1] > 0 then Add("Auctions: " .. a.auctions[1] .. GREY .. "   when last looked at, " .. Span(time() - a.auctions[2]) .. " ago|r") end
	end

	local m = a.mail
	if m and m.n > 0 and Section(lines, "mail", "Mail (" .. m.n .. ")") then
		Add(GREY .. "As it was " .. Span(time() - m.at) .. " ago|r")
		if m.money > 0 then Add("Gold in it: " .. Money(m.money)) end
		if m.soon then Add(m.soon <= time() and NO .. "Some of it has run out by now.|r" or (m.soon - time() < 3 * DAY and NO or "") .. "The first runs out in " .. Span(m.soon - time()) .. (m.soon - time() < 3 * DAY and "|r" or "")) end
		for _, s in ipairs(m.items) do
			local id, n = s:match("^(%d+);(%d+)$")
			Add(SJ.ItemName(tonumber(id)) .. (n ~= "1" and " x" .. n or ""), 8, { item = tonumber(id) })
		end
	end

	local locks = LocksOf(e)
	if #locks > 0 and Section(lines, "locks", "Lockouts (" .. #locks .. ")") then
		for _, l in ipairs(locks) do Add(l[1] .. (l[2] ~= "" and GREY .. "  " .. l[2] .. "|r" or "") .. "   " .. GOLD .. Span(l[3] - time()) .. "|r") end
	end

	if #(a.skills or {}) > 0 and Section(lines, "skills", "Professions") then
		for _, s in ipairs(a.skills) do Add((s[4] == 2 and "|cffc8c8c8" or "") .. s[1] .. (s[4] == 2 and "|r" or "") .. "   " .. (s[2] >= s[3] and YES or GOLD) .. s[2] .. "|r" .. GREY .. " / " .. s[3] .. "|r") end
		local names = {}
		for name in pairs(a.cooldowns or {}) do names[#names + 1] = name end
		table.sort(names)
		for _, name in ipairs(names) do
			local left = a.cooldowns[name] - time()
			Add(name .. ":  " .. (left <= 0 and YES .. "ready again|r" or GOLD .. Span(left) .. "|r"), 8, { size = 12 })
		end
	end

	if #(a.tokens or {}) > 0 and Section(lines, "tokens", "Currencies") then
		for _, t in ipairs(a.tokens) do Add(t[1] .. "   " .. GOLD .. t[2] .. "|r", 8, { item = t[3] > 0 and t[3] or nil }) end
	end

	if a.gear and next(a.gear) and Section(lines, "gear", ("Gear (item level %d)"):format(a.ilvl or 0)) then
		for _, slot in ipairs(ORDER) do
			local s = a.gear[slot]
			local id = s and tonumber(s:match("item:(%d+)"))
			if id then
				local lvl = select(4, GetItemInfo(id))
				-- (the tooltip shows it as it is worn: with its enchant and gems)
				Add(GREY .. SLOTS[slot] .. ":|r  " .. SJ.ItemName(id) .. (lvl and GREY .. "  " .. lvl .. "|r" or ""), 8, { item = s:match("^item:(.+)$") or id })
			end
		end
	end

	if #(a.quests or {}) > 0 and Section(lines, "quests", "Quest log (" .. #a.quests .. ")") then
		for _, q in ipairs(a.quests) do
			Add(GREY .. "[" .. q[2] .. "]|r " .. q[1] .. (q[4] == 1 and GREY .. "  daily|r" or "") .. (q[3] == 1 and YES .. "  ready to hand in|r" or q[3] == -1 and NO .. "  failed|r" or ""), 8, { size = 12 })
		end
	end
	StoreLines(e, lines, "bags", "Bags", BAGS, "at")
	StoreLines(e, lines, "bank", "Bank", BANK, "bankAt")
	GuildLines(e, lines)
	return lines
end

local function OneThing(t)
	local lines = { { SJ.ItemName(t.id), size = 17, item = t.id }, { "You have " .. t.total .. " of it." .. (t.guild and GREY .. "   " .. t.guild .. " more in a guild bank|r" or ""), size = 14 } }
	local who = {}
	for _, w in pairs(t.who) do who[#who + 1] = w end
	table.sort(who, function(x, y) return x.e.key < y.e.key end)
	for _, w in ipairs(who) do
		local parts = {}
		for i, where in ipairs({ "Bags", "Bank", "Worn", "Mail", "Guild Bank" }) do if w[i] > 0 then parts[#parts + 1] = where .. " x" .. w[i] end end
		lines[#lines + 1] = { Color(w.e.a.class, w.e.name) .. ":  " .. table.concat(parts, ", ") .. (w.e.realm ~= Realm() and GREY .. "   " .. w.e.realm .. "|r" or ""), indent = 8, gap = #lines == 2 and 8 or 0 }
	end
	return lines
end

-- nothing picked: all of them together, and what is worth a look
local function Overview()
	local all, gold, played, levels = Everyone(), 0, 0, 0
	local news = {}
	local function News(e, text) news[#news + 1] = { Color(e.a.class, e.name) .. ":  " .. text, indent = 8, tipTitle = e.name, tip = "Click: shows this character.",
		click = function() picked, list.pickedKey = e, e.key list.Paint() Detail() end } end
	table.sort(all, function(x, y) return x.key < y.key end)
	for _, e in ipairs(all) do
		gold, played, levels = gold + (e.a.money or 0), played + (Played(e) or 0), levels + (e.a.level or 0)
		local m = e.a.mail
		if m and m.soon and not e.me then
			local left = m.soon - time()
			if left <= 0 then News(e, NO .. "mail has run out|r") elseif left < 5 * DAY then News(e, NO .. "mail runs out in " .. Span(left) .. "|r") end
		end
		if not e.me then
			local rest = RestNow(e)
			if rest and rest >= 1.5 then News(e, YES .. "fully rested|r") end
			for name, ends in pairs(e.a.cooldowns or {}) do if ends <= time() then News(e, name .. ", " .. YES .. "ready again|r") end end
		end
		local n = #LocksOf(e)
		if n > 0 then News(e, n .. (n == 1 and " lockout" or " lockouts")) end
	end
	local lines = { { GOLD .. "All your characters|r", size = 17 }, { "Characters: " .. #all, size = 14, gap = 4 }, { "Gold: " .. Money(gold), size = 14 } }
	if played > 0 then lines[#lines + 1] = { "Time played: " .. Span(played), size = 14 } end
	if levels > 0 then lines[#lines + 1] = { "Levels: " .. levels, size = 14 } end
	if #news > 0 then
		lines[#lines + 1] = { GOLD .. "Worth a look|r", size = 14, gap = 12 }
		for _, n in ipairs(news) do lines[#lines + 1] = n end
	end
	lines[#lines + 1] = { GREY .. "Pick a character on the left. The search finds characters, and things: who has how many, in bags, bank, guild bank, mail or worn.|r", size = 12, gap = 14 }
	return lines
end

local buttons = {}
Detail = function(keep)
	local e = picked
	-- (the whole height, but for the button when there is one)
	local forget = e and not e.thing and not e.me
	if forget then buttons.forget:Show() else buttons.forget:Hide() end
	details:SetHeight(buttons.high - (forget and 30 or 0))
	details:Set(not e and Overview() or e.thing and OneThing(e.thing) or OneCharacter(e), keep)
end

local function Fill()
	local want = search:Want()
	local groups, order = {}, {}
	for _, e in ipairs(Everyone()) do
		if want == "" or e.name:lower():find(want, 1, true) then
			local g = e.realm .. (e.a.side == "H" and ": Horde" or ": Alliance")
			if not groups[g] then groups[g] = {} order[#order + 1] = g end
			tinsert(groups[g], e)
		end
	end
	table.sort(order, function(x, y)
		local mx, my = x:find(Realm(), 1, true) == 1, y:find(Realm(), 1, true) == 1
		if mx ~= my then return mx end
		return x < y
	end)
	local out = {}
	for _, g in ipairs(order) do
		table.sort(groups[g], function(x, y)
			if (x.a.level or 0) ~= (y.a.level or 0) then return (x.a.level or 0) > (y.a.level or 0) end
			return x.name < y.name
		end)
		out[#out + 1] = { head = true, name = g }
		for _, e in ipairs(groups[g]) do out[#out + 1] = e end
	end
	if #want >= 2 then
		local things = Things(want)
		if #things > 0 then
			out[#out + 1] = { head = true, name = "Things (" .. #things .. ")" }
			for _, t in ipairs(things) do out[#out + 1] = { key = "item" .. t.id, name = t.name, thing = t } end
		end
	end
	return out
end

Refresh = function(keep)
	if not list then return end
	local data = Fill()
	-- (the records are read anew each time: what was picked is found again by its key)
	if picked then
		local again
		for _, d in ipairs(data) do if d.key and d.key == picked.key then again = d end end
		if again then picked = again elseif not keep then picked, list.pickedKey = nil, nil end
	end
	list:Set(data, keep)
	Detail(keep)
end

-- once at login: mail that is about to run out on another character
function SJ.MailNotice()
	if SJ.DB().altMail == false then return end
	for _, e in ipairs(Everyone()) do
		local m = e.a.mail
		if m and m.soon and not e.me and m.soon > time() and m.soon - time() < 3 * DAY then
			SJ.Print(e.name .. " has mail that runs out in " .. Span(m.soon - time()) .. ".")
		end
	end
end

tinsert(SJ.tabs, { name = "Characters", Refresh = function(keep) Refresh(keep) end, Build = function(page)
	local db = SJ.DB()
	-- (one after the other, each as far along as the words before it need)
	search = SJ.Search(page, 100, function() Refresh() end)
	search:SetPoint("TOPLEFT", 8, 0)
	local a = SJ.Check(page, "All realms", function() return db.altRealms end, function(on) db.altRealms = on Refresh() end)
	a:SetPoint("LEFT", search, "RIGHT", 6, 0)
	local b = SJ.Check(page, "Mail notice", function() return db.altMail ~= false end, function(on) db.altMail = on end, "Says in chat at login when mail on another character runs out within three days.")
	b:SetPoint("LEFT", a.label, "RIGHT", 8, 0)
	local c = SJ.Check(page, "Tooltip info", function() return db.tips end, function(on) db.tips = on end, "Creatures and items that still count for one of your achievements say so in their tooltip.")
	c:SetPoint("LEFT", b.label, "RIGHT", 8, 0)
	list = SJ.List(page, 24, function(row, e)
		list.Lay(row, e.thing and select(10, GetItemInfo(e.thing.id)) or nil, e.head and 0 or 6)
		if e.head then row.text:SetText(GOLD .. e.name .. "|r") row.right:SetText("") return end
		if e.thing then row.text:SetText(SJ.ItemName(e.thing.id)) row.right:SetText(e.thing.total > 0 and "x" .. e.thing.total or GREY .. "Guild x" .. e.thing.guild .. "|r") return end
		row.text:SetText((e.a.level and "|cffc8c8c8" .. e.a.level .. "|r  " or "") .. Color(e.a.class, e.name))
		row.right:SetText(e.a.money and Money(e.a.money) or "")
	end, function(e)
		if e.head then return end
		picked, list.pickedKey = e, e.key
		list.Paint()
		Detail()
	end)
	list.id, list.search = "characters", search
	list:SetPoint("TOPLEFT", 0, -28)
	list:SetWidth(SJ.LIST_W) list:SetHeight(page:GetHeight() - 28)
	list:Build()
	details = SJ.Details(page)
	details:SetPoint("TOPLEFT", SJ.LIST_W + 12, 0)
	details:SetWidth(page:GetWidth() - SJ.LIST_W - 12)
	buttons.high = page:GetHeight()
	details:SetHeight(buttons.high)
	buttons.forget = SJ.Button(page, "Forget", 90, function()
		if not picked then return end
		local box = StaticPopup_Show("SHAGGYJOURNAL_FORGET", picked.name)
		if box then box.data = picked end
	end, "Takes this character out of the list.")
	buttons.forget:SetPoint("BOTTOMLEFT", SJ.LIST_W + 16, 0)
end })
