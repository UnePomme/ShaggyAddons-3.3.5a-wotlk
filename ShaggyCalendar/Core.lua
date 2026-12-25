--[[
	ShaggyCalendar (new code by Shaggy): the holidays, the Darkmoon Faire, the battleground weekends and the fishing contests
	in a calendar, with what is on now and what comes next, notes of your own, and when your long crafting cooldowns are over.
	The dates are ChromieCraft's (Data.lua). On a server that has them on other days, each of them can be moved by a number of
	days, earlier or later, and all of them together; that is kept for each realm on its own.
	/scal opens it. So does a click on the calendar at the minimap (a right click there opens the game's own). Settings: ShaggyCalendarDB.
	Days are counted from 1 January 1970, times in minutes from there, all of it by the server's clock.
]]
ShaggyCalendar = {}
local SC = ShaggyCalendar
local floor = math.floor

SC.GROUPS = {
	{ "note", "Notes", 0.10, 0.46, 0.46 },
	{ "holiday", "Holidays", 0.72, 0.50, 0.10 },
	{ "darkmoon", "Darkmoon", 0.48, 0.20, 0.62 },
	{ "raid", "Resets", 0.16, 0.45, 0.20 },
	{ "craft", "Crafting", 0.62, 0.32, 0.12 },
	{ "pvp", "Battlegrounds", 0.62, 0.12, 0.10 },
	{ "fishing", "Fishing", 0.10, 0.38, 0.62 },
	{ "other", "Zul'Gurub", 0.36, 0.36, 0.36 },
}
SC.GROUP = {}
for i, g in ipairs(SC.GROUPS) do SC.GROUP[g[1]] = { rank = i, name = g[2], r = g[3], g = g[4], b = g[5] } end

function SC.DB()
	if type(ShaggyCalendarDB) ~= "table" then ShaggyCalendarDB = {} end
	local db = ShaggyCalendarDB
	if db.login == nil then db.login = true end
	if type(db.hide) ~= "table" then db.hide = { other = true, fishing = true, pvp = true } end     -- groups that are not shown
	if type(db.realms) ~= "table" then db.realms = {} end
	if type(db.notes) ~= "table" then db.notes = {} end
	if db.craftTell == nil then db.craftTell = true end
	return db
end
-- this realm's own part: off = { key = days }, all = days, gone = { key = true } (not held on this realm)
function SC.Realm()
	local realms, name = SC.DB().realms, GetRealmName() or "?"
	local r = realms[name]
	if type(r) ~= "table" then r = {} realms[name] = r end
	if type(r.off) ~= "table" then r.off = {} end
	if type(r.gone) ~= "table" then r.gone = {} end
	r.all = tonumber(r.all) or 0
	return r
end
function SC.Offset(key) local r = SC.Realm() return (r.off[key] or 0) + r.all end

function SC.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyCalendar|r: " .. tostring(msg)) end

-- something done a little later (once for each name)
local waiting, clock = {}, CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self, e)
	local due
	for name, w in pairs(waiting) do
		w.left = w.left - e
		if w.left <= 0 then due = due or {} due[#due + 1] = name end
	end
	if due then
		for _, name in ipairs(due) do
			local w = waiting[name]
			waiting[name] = nil
			if w then w.fn() end
		end
	end
	if not next(waiting) then self:Hide() end
end)
function SC.Later(name, seconds, fn) waiting[name] = { left = seconds, fn = fn } clock:Show() end

-- ------------------------------------------------------------------------------------------------
-- days
-- ------------------------------------------------------------------------------------------------
local BEFORE = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }     -- days in the year before each month
local function Leap(y) return (y % 4 == 0 and y % 100 ~= 0) or y % 400 == 0 end
-- (a day past the end of its month simply runs on into the next)
function SC.Day(y, m, d)
	local p = y - 1
	local n = p * 365 + floor(p / 4) - floor(p / 100) + floor(p / 400) + BEFORE[m] + d
	if m > 2 and Leap(y) then n = n + 1 end
	return n - 719163
end
function SC.MonthDays(y, m)
	if m == 12 then return 31 end
	return SC.Day(y, m + 1, 1) - SC.Day(y, m, 1)
end
function SC.Date(n)
	local y = floor(n / 365.2425) + 1970
	while SC.Day(y, 1, 1) > n do y = y - 1 end
	while SC.Day(y + 1, 1, 1) <= n do y = y + 1 end
	local m = 12
	while SC.Day(y, m, 1) > n do m = m - 1 end
	return y, m, n - SC.Day(y, m, 1) + 1
end
function SC.Weekday(n) return (n + 4) % 7 end        -- 0: Sunday

SC.MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
SC.WEEK = { [0] = "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
function SC.Short(n) local _, m, d = SC.Date(n) return SC.MONTHS[m]:sub(1, 3) .. " " .. d end
function SC.Clock(minutes)
	local h, m = floor(minutes / 60) % 24, minutes % 60
	if GetCVar("timeMgrUseMilitaryTime") == "1" then return ("%d:%02d"):format(h, m) end
	return ("%d:%02d %s"):format((h + 11) % 12 + 1, m, h < 12 and "AM" or "PM")
end

-- the server's day, and its minute. (nil for a moment while the game is starting)
function SC.Now()
	local _, m, d, y = CalendarGetDate()
	if not y or y < 2000 or not m or m < 1 then return end
	local h, min = GetGameTime()
	local day = SC.Day(y, m, d)
	return day, day * 1440 + (h or 0) * 60 + (min or 0)
end

-- ------------------------------------------------------------------------------------------------
-- rules: each is a function(from, to, add) that calls add(day) for every start between two days (and may call it for
-- some just outside of them)
-- ------------------------------------------------------------------------------------------------
local function Yearly(day)
	return function(from, to, add)
		for y = (SC.Date(from)), (SC.Date(to)) do
			local n = day(y)
			if n then add(n) end
		end
	end
end
function SC.Fixed(m, d) return Yearly(function(y) return SC.Day(y, m, d) end) end
-- the first such weekday on or after a date
local function OnOrAfter(y, m, d, wd)
	local n = SC.Day(y, m, d)
	return n + (wd - SC.Weekday(n)) % 7
end
function SC.OnOrAfter(m, d, wd) return Yearly(function(y) return OnOrAfter(y, m, d, wd) end) end
-- the nth such weekday of a month, and some days from there
function SC.Nth(m, nth, wd, plus) return Yearly(function(y) return OnOrAfter(y, m, 1, wd) + (nth - 1) * 7 + plus end) end
-- from a list by year, 2020 first
function SC.Table(list, m) return Yearly(function(y) local d = list[y - 2019] return d and SC.Day(y, m, d) end) end
-- some days from Easter Sunday: the Sunday after the first full moon of spring, as the church counts it
function SC.Easter(plus)
	return Yearly(function(y)
		local c = floor(y / 100)
		local moon = (19 * (y % 19) + c - floor(c / 4) - floor((c - floor((c + 8) / 25) + 1) / 3) + 15) % 30
		if moon == 29 or (moon == 28 and y % 19 > 10) then moon = moon - 1 end
		local full = SC.Day(y, 3, 21) + moon
		return full + 7 - SC.Weekday(full) + plus
	end)
end
-- the first Sunday of every third month
function SC.Darkmoon(which)
	return function(from, to, add)
		local y, m = SC.Date(from)
		while SC.Day(y, m, 1) <= to do
			if m % 3 == which then add(OnOrAfter(y, m, 1, 0)) end
			m = m + 1
			if m > 12 then y, m = y + 1, 1 end
		end
	end
end
-- again and again after so many days
function SC.Every(y, m, d, days)
	local first = SC.Day(y, m, d)
	return function(from, to, add)
		for n = first + math.max(0, math.ceil((from - first) / days)) * days, to, days do add(n) end
	end
end

-- ------------------------------------------------------------------------------------------------
-- what is on between two days: a list of { event, from, to (the last day), start, stop (in minutes) }, the earliest first
-- ------------------------------------------------------------------------------------------------
SC.raids = {}
function SC.Entry(e, start, stop)
	return { e = e, start = start, stop = stop, from = floor(start / 1440), to = floor((stop - 1) / 1440) }
end
-- every: also what is switched off. art: the holidays too when they are switched off, marked .bare (their pictures stay)
function SC.Between(from, to, every, key, art)
	local out, hide, gone = {}, SC.DB().hide, SC.Realm().gone
	for _, e in ipairs(SC.EVENTS) do
		if (not key or e[1] == key) and (every or not (gone[e[1]] or hide[e[4]] and not (art and e[4] == "holiday"))) then
			local off, len = SC.Offset(e[1]), e[9] * 60
			local before = math.ceil((e[8] + len) / 1440)
			e[7](from - off - before, to - off, function(n)
				local x = SC.Entry(e, (n + off) * 1440 + e[8], (n + off) * 1440 + e[8] + len)
				x.bare = hide[e[4]]
				if x.from <= to and x.to >= from then out[#out + 1] = x end
			end)
		end
	end
	if not key then
		local function Add(list) for _, x in ipairs(list) do if x.from <= to and x.to >= from then out[#out + 1] = x end end end
		if not hide.raid then Add(SC.raids) end
		if not hide.note and SC.Notes then Add(SC.Notes()) end
		if not hide.craft and SC.Crafts then Add(SC.Crafts()) end
	end
	table.sort(out, function(a, b)
		if a.start ~= b.start then return a.start < b.start end
		local x, y = SC.GROUP[a.e[4]].rank, SC.GROUP[b.e[4]].rank
		if x ~= y then return x < y end
		return a.e[2] < b.e[2]
	end)
	return out
end
-- when it is on, in words
function SC.When(x)
	if x.ready then return "Ready to make" end
	if x.e[4] == "craft" then return SC.Clock(x.start % 1440) end
	if x.e[9] < 24 and x.e[8] > 0 or x.e[4] == "raid" then
		return x.e[4] == "raid" and SC.Clock(x.start % 1440) or SC.Clock(x.start % 1440) .. " - " .. SC.Clock(x.stop % 1440)
	elseif x.from == x.to then return "All day" end
	return SC.Short(x.from) .. " - " .. SC.Short(x.to)
end
-- how far away it is: on now, or in so many days
function SC.Away(x, day, minute)
	if x.ready then return "|cff4dff4dready|r", true end
	if minute >= x.start and minute < x.stop then
		local left = x.to - day + 1          -- (today counts: it is not over yet)
		return left <= 1 and "|cff4dff4dlast day|r" or ("|cff4dff4don, %d days left|r"):format(left), true
	end
	if minute >= x.stop then return "over" end
	local n = x.from - day
	if n <= 0 then return "today, " .. SC.Clock(x.start % 1440) end
	return n == 1 and "tomorrow" or ("in %d days"):format(n)
end

-- ------------------------------------------------------------------------------------------------
-- this character's raid locks
-- ------------------------------------------------------------------------------------------------
local function ReadRaids()
	local _, minute = SC.Now()
	if not minute then return end
	local out = {}
	for i = 1, GetNumSavedInstances() or 0 do
		local name, _, left, _, locked, _, _, _, _, kind = GetSavedInstanceInfo(i)
		if name and locked and (left or 0) > 0 then
			-- (to the nearest five minutes: the time left is counted in seconds, the clock here in minutes)
			local at = floor((minute + left / 60) / 5 + 0.5) * 5
			-- (the game says "5 Player (Heroic)": one pair of brackets is enough)
			local full = name .. (type(kind) == "string" and kind ~= "" and ", " .. kind:gsub("%s*%((.-)%)", " %1"):lower() or "")
			out[#out + 1] = SC.Entry({ "raid", full .. ": reset", name, "raid", [[Icons\INV_Misc_Key_14]], "", nil, 0, 0, "Your lock on this one ends." }, at, at + 1)
		end
	end
	SC.raids = out
	if SC.Refresh then SC.Refresh() end
end

-- ------------------------------------------------------------------------------------------------
-- a line in chat after logging in: what is on, and what begins tomorrow
-- ------------------------------------------------------------------------------------------------
local function Greet()
	local day, minute = SC.Now()
	if not day or not SC.DB().login then return end
	local on, soon = {}, {}
	for _, x in ipairs(SC.Between(day, day + 1)) do
		if x.e[4] ~= "raid" and x.e[4] ~= "other" and x.e[4] ~= "craft" then
			if x.from <= day and minute < x.stop then
				on[#on + 1] = "|cffffd100" .. x.e[2] .. "|r" .. (x.from ~= x.to and " (to " .. SC.Short(x.to) .. ")" or x.e[8] > 0 and " (" .. SC.Clock(x.start % 1440) .. ")" or "")
			elseif x.from == day + 1 then soon[#soon + 1] = "|cffffd100" .. x.e[2] .. "|r" end
		end
	end
	if #on > 0 then SC.Print("today: " .. table.concat(on, ", ") .. ".") end
	if #soon > 0 then SC.Print("tomorrow: " .. table.concat(soon, ", ") .. ".") end
	if SC.TellCrafts then SC.TellCrafts(true) end
end

local ev, greeted = CreateFrame("Frame"), false
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("UPDATE_INSTANCE_INFO")
ev:SetScript("OnEvent", function(_, event)
	if event == "UPDATE_INSTANCE_INFO" then SC.Later("raids", 0.5, ReadRaids) return end
	if greeted then return end
	greeted = true
	SC.DB()
	if RequestRaidInfo then RequestRaidInfo() end
	SC.Later("greet", 6, Greet)
	-- the calendar at the minimap: a click opens this one, a right click the game's
	local b = rawget(_G, "GameTimeFrame")
	local old = b and b:GetScript("OnClick")
	if old then
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(self, button, ...)
			if button == "RightButton" then old(self, button, ...) else ShaggyCalendar_Toggle() end
		end)
	end
end)

SLASH_SHAGGYCALENDAR1 = "/scal"
SLASH_SHAGGYCALENDAR2 = "/shaggycalendar"
SlashCmdList["SHAGGYCALENDAR"] = function(msg)
	msg = (msg or ""):lower()
	if msg:find("date") then SC.Open("dates") elseif msg:find("craft") then SC.Open("craft") else ShaggyCalendar_Toggle() end
end
