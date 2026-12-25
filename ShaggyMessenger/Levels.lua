--[[
	ShaggyMessenger: levels and classes (new code by Shaggy).
	Chat gives a name and nothing else, and the list of who is in a channel only names. So the level and the class are
	noted whenever the game does tell: your guild, group and friends, whoever you target or point at, any /who.
	For the rest the server is asked, the way /who does it, quietly: one question every ten seconds at most, never in
	a fight, and not for a while after a /who of your own. While the list of a channel is open and many on it are not
	known, whole ranges of levels are asked for (up to 49 people an answer; a fuller range is asked again in parts);
	someone who speaks and is not known is asked for by name.
	The server answers only so many /who and drops the rest without a word. So a question that gets no answer is asked
	again later, and the time between two grows until all are answered (kept, so it is found once). And if a /who you
	typed was dropped because one of the quiet ones went just before it, it is sent again for you.
	What was learned is kept (per realm), so most are known at once the next time: a level 80 for good, as nothing
	about it changes any more, and is never asked for again; the others for a month.
]]
local SME = ShaggyMessenger
if not SME or SME.Level then return end
local floor, max, min = math.floor, math.max, math.min

local EVERY, SLOWEST, FULL, MONTH = 10, 60, 49, 30
local function Day() return floor(time() / 86400) end

-- name -> "80:PALADIN:20446" (level, class, the day it was learned)
local function Known()
	local db = SME.DB()
	if type(db.who) ~= "table" then db.who = {} end
	local realm = GetRealmName() or "?"
	if type(db.who[realm]) ~= "table" then db.who[realm] = {} end
	return db.who[realm]
end

local read = {}            -- name -> { level, class, day }: read once out of the text
local function Info(name)
	local i = read[name]
	if i == nil then
		local s = Known()[name]
		local l, c, d
		if type(s) == "string" then l, c, d = s:match("^(%d+):(%a*):(%d+)$") end
		i = l and { tonumber(l), c ~= "" and c or nil, tonumber(d) } or false
		read[name] = i
	end
	return i or nil
end

function SME.Level(name) local i = name and Info(name) return i and i[1] or nil end
function SME.ClassByName(name) local i = name and Info(name) return i and i[2] or nil end

local told                 -- name -> true: news since the window was last told
local function Told(name)
	if told then told[name] = true return end
	told = { [name] = true }
	SME.After(1, function()
		local names = told
		told = nil
		if SME.LevelsLearned then SME.LevelsLearned(names) end
	end)
end

function SME.Learn(name, level, class)
	level = tonumber(level) or 0
	if type(name) ~= "string" or name == "" or name == (UNKNOWNOBJECT or "Unknown") or level < 1 then return end
	local i = Info(name)
	class = class and class ~= "" and class or i and i[2] or nil
	local day = Day()
	if i and i[1] == level and i[2] == class and i[3] == day then return end
	local news = not i or i[1] ~= level or i[2] ~= class
	read[name] = { level, class, day }
	Known()[name] = level .. ":" .. (class or "") .. ":" .. day
	if news then Told(name) end
end

-- the level before a name in a line of chat. In the chat windows the name stands in brackets: [80:Name]
function SME.WithLevels(text, window)
	if not SME.DB().levels or not text:find("|Hplayer:", 1, true) then return text end
	-- (a line that says the level anyway: the answer to a /who)
	if text:find("%]|h: Level %d") then return text end
	if not window then
		-- (before the name's own colour)
		return (text:gsub("(|c%x%x%x%x%x%x%x%x)(|Hplayer:([^:|]+))", function(colour, link, name)
			local level = SME.Level(name)
			return level and "|cff9c8a68[" .. level .. "]|r " .. colour .. link or nil
		end))
	end
	return (text:gsub("(|Hplayer:([^:|]+)[^|]*|h%[)", function(link, name)
		local level = SME.Level(name)
		return level and link .. level .. ":" or nil
	end))
end

-- ------------------------------------------------------------------------------------------------
-- what the game tells by itself
-- ------------------------------------------------------------------------------------------------
local function Unit(unit)
	if UnitExists(unit) and UnitIsPlayer(unit) and UnitIsFriend("player", unit) then
		local name, realm = UnitName(unit)
		if name and (not realm or realm == "") then SME.Learn(name, UnitLevel(unit), (select(2, UnitClass(unit)))) end
	end
end
SME.On("PLAYER_TARGET_CHANGED", function() Unit("target") end)
SME.On("UPDATE_MOUSEOVER_UNIT", function() Unit("mouseover") end)
SME.On("PARTY_MEMBERS_CHANGED", function() for i = 1, GetNumPartyMembers() do Unit("party" .. i) end end)
SME.On("RAID_ROSTER_UPDATE", function()
	for i = 1, GetNumRaidMembers() do
		local name, _, _, level, _, class = GetRaidRosterInfo(i)
		SME.Learn(name, level, class)
	end
end)
local guildAt = -99
SME.On("GUILD_ROSTER_UPDATE", function()
	if GetTime() - guildAt < 20 then return end
	guildAt = GetTime()
	for i = 1, GetNumGuildMembers(true) or 0 do
		local name, _, _, level, _, _, _, _, _, _, class = GetGuildRosterInfo(i)
		SME.Learn(name, level, class)
	end
end)

-- ------------------------------------------------------------------------------------------------
-- asking
-- ------------------------------------------------------------------------------------------------
local out, nextAt, ours = nil, 0, false        -- the question that is out: { at, name, lo, hi, class }
local again = {}                               -- names asked for a second time
local names, asked = {}, {}                    -- names to ask for, the newest last; name -> when it was asked for
local parts, sweptAt = {}, -9999               -- ranges to ask for: { lo, hi, class }
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- the time between two questions, as far as this server is known
local function Every() return min(SLOWEST, max(EVERY, tonumber(SME.DB().whoEvery) or EVERY)) end
local dropped = 0                              -- questions without an answer, one after another
local quietAt = -999                           -- when a quiet question last went out, from any Shaggy addon
local mine                                     -- a /who of your own that may have been dropped: { text, at, skip }

-- The game's Who window opens by itself on an answer, and opening it closes the auction house, the mail and the like.
-- An answer can come long after the question (while a full scan comes in), so from the first quiet question on the
-- window does not hear of answers at all, until you type a /who or open it yourself.
-- (where answers of three or fewer go: with the Who window open into it, as the game has it, else into the chat)
local function ToWindow() return WhoFrame and WhoFrame:IsShown() and 1 or 0 end
local function Quiet(on)
	if FriendsFrame and FriendsFrame.RegisterEvent then
		if on then FriendsFrame:UnregisterEvent("WHO_LIST_UPDATE") else FriendsFrame:RegisterEvent("WHO_LIST_UPDATE") end
	end
	if SetWhoToUI then SetWhoToUI(on and 1 or ToWindow()) end
end
local function Over() out = nil end
-- is this the answer to that question, and not a late one to an earlier question?
local function Fits(q, n)
	for i = 1, n do
		local name, _, level, _, _, _, class = GetWhoInfo(i)
		level = tonumber(level) or 0
		if q.name then
			if not (name and name:lower():find(q.name:lower(), 1, true)) then return false end
		elseif level < q.lo or level > q.hi or q.class and class and class ~= q.class then
			return false
		end
	end
	return true
end
local lateWas                                  -- the time between two before the last one was taken for dropped

-- someone who spoke
function SME.WantLevel(name)
	if not SME.DB().levels or type(name) ~= "string" or name == SME.me then return end
	local i = Info(name)
	-- (one who was below 80 may have gone up since yesterday)
	if i and (i[1] >= 80 or i[3] >= Day()) then return end
	if asked[name] and GetTime() - asked[name] < 900 then return end
	for k, n in ipairs(names) do if n == name then tremove(names, k) break end end
	names[#names + 1] = name
	if #names > 12 then tremove(names, 1) end
end

-- the list of who is there: many unknown on it, and everyone who is online is gone through; a few, and they are asked for
function SME.WantLevels(list)
	if not SME.DB().levels or #parts > 0 then return end
	local new = {}
	for _, e in ipairs(list) do if not e.gm and not Info(e.name) then new[#new + 1] = e.name end end
	if #new == 0 then return end
	if #new >= 10 then
		if GetTime() - sweptAt > 900 then
			sweptAt = GetTime()
			parts = { { 1, 79 }, { 80, 80 } }
		end
	elseif #names < 6 then
		for _, n in ipairs(new) do if not asked[n] or GetTime() - asked[n] > 900 then SME.WantLevel(n) if #names >= 6 then break end end end
	end
end

local function Send(q)
	q.at = GetTime()
	out, nextAt, quietAt = q, q.at + Every(), q.at
	Quiet(true)
	local text
	if q.name then
		asked[q.name] = q.at
		text = 'n-"' .. q.name .. '"'
	else
		text = q.lo .. "-" .. q.hi
		if q.class then text = text .. ' c-"' .. ((LOCALIZED_CLASS_NAMES_MALE or {})[q.class] or q.class) .. '"' end
	end
	-- (the other Shaggy addons that ask in this way see by this that it is not you who typed a /who)
	ours, ShaggyWhoQuiet = true, true
	SendWho(text)
	ours, ShaggyWhoQuiet = false, nil
end

-- no answer: the server dropped it. More time between them from now on, and the same one again later
local function Dropped()
	local q = out
	Over()
	dropped = dropped + 1
	lateWas = lateWas or Every()
	SME.DB().whoEvery = min(SLOWEST, Every() + 5)
	nextAt = GetTime() + (dropped >= 3 and 300 or Every())
	if q.name then
		if not q.again then again[q.name] = true tinsert(names, 1, q.name) end
	else
		tinsert(parts, 1, { q.lo, q.hi, q.class })
	end
end

-- your own /who without an answer, sent again once the server takes one
local function Mine(now)
	if now - mine.at < 3 or now < quietAt + Every() then return end
	local text = mine.text
	mine = nil
	Quiet(false)
	ours = true
	SendWho(text)
	ours = false
	nextAt = now + max(20, Every())
end

local clock = CreateFrame("Frame")
clock.t = 0
clock:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if self.t < 0.5 then return end
	self.t = 0
	local now = GetTime()
	if mine then Mine(now) return end
	if out then
		if now - out.at > 10 then Dropped() end
		return
	end
	if now < nextAt or (#names == 0 and #parts == 0) or InCombatLockdown() or not SendWho then return end
	if not SME.DB().levels then names, parts = {}, {} return end
	if WhoFrame and WhoFrame:IsShown() then nextAt = now + 10 return end
	-- (a full scan of the auction house: the connection has enough to do)
	local ah = rawget(_G, "ShaggyAuctions")
	if ah and ah.Scanning and ah.Scanning() then nextAt = now + 5 return end
	-- someone who just spoke goes before the ranges, every other time
	if #names > 0 and (#parts == 0 or not self.last) then
		self.last = true
		local name = tremove(names)
		local i = Info(name)
		if not (i and (i[1] >= 80 or i[3] >= Day())) then Send({ name = name, again = again[name] }) again[name] = nil end
	else
		self.last = false
		local p = tremove(parts, 1)
		Send({ lo = p[1], hi = p[2], class = p[3] })
	end
end)

SME.On("WHO_LIST_UPDATE", function()
	local n, total = GetNumWhoResults()
	for i = 1, n or 0 do
		local name, _, level, _, _, _, class = GetWhoInfo(i)
		SME.Learn(name, level, class)
	end
	if mine then
		if mine.skip then mine.skip = nil else mine = nil end
	end
	local q = out
	if not q or not Fits(q, n or 0) then
		-- late, not dropped: no reason to ask less often
		if lateWas and not mine then SME.DB().whoEvery, lateWas, dropped = lateWas, nil, 0 end
		return
	end
	dropped, lateWas = 0, nil
	if SetWhoToUI then SetWhoToUI(ToWindow()) end
	if not q.name and max(n or 0, total or 0) >= FULL then
		-- more than fit in one answer: in parts
		if q.hi > q.lo then
			local mid = floor((q.lo + q.hi) / 2)
			tinsert(parts, 1, { mid + 1, q.hi, q.class })
			tinsert(parts, 1, { q.lo, mid, q.class })
		elseif not q.class then
			for k = #CLASSES, 1, -1 do tinsert(parts, 1, { q.lo, q.hi, CLASSES[k] }) end
		end
	end
	Over()
end)
-- a /who of your own (or of another addon): ours is let go of, and none is sent for a while
if hooksecurefunc and SendWho then
	hooksecurefunc("SendWho", function(text)
		if ours then return end
		local now, pending = GetTime(), out
		if pending then
			-- (not answered yet: it goes back to be asked again)
			if pending.name then tinsert(names, 1, pending.name) else tinsert(parts, 1, { pending.lo, pending.hi, pending.class }) end
			Over()
		end
		if not rawget(_G, "ShaggyWhoQuiet") then Quiet(false) end
		if rawget(_G, "ShaggyWhoQuiet") then
			quietAt = now
			nextAt = now + Every()
		else
			mine = now - quietAt < Every() and type(text) == "string" and { text = text, at = now, skip = pending and true } or nil
			nextAt = now + max(20, Every())
		end
	end)
	-- (three people or fewer are answered as lines in the chat)
	SME.On("CHAT_MSG_SYSTEM", function(_, a, b)
		local text = type(a) == "string" and a or b
		if mine and type(text) == "string" and (text:find("|h: ", 1, true) or text:find("^%d+ .*player")) then mine = nil end
	end)
end

if WhoFrame and WhoFrame.HookScript then WhoFrame:HookScript("OnShow", function() Quiet(false) end) end

-- old ones are let go of
tinsert(SME.onLogin, function()
	-- (a slow evening is not held against the server for good)
	local db = SME.DB()
	if db.whoEvery then db.whoEvery = max(EVERY, (tonumber(db.whoEvery) or EVERY) - 5) end
	local list, today = Known(), Day()
	for name, s in pairs(list) do
		local l, d
		if type(s) == "string" then l, d = s:match("^(%d+):%a*:(%d+)$") end
		l, d = tonumber(l or ""), tonumber(d or "")
		if not (l and d) or l < 80 and today - d > MONTH then list[name] = nil end
	end
end)
