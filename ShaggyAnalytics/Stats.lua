--[[
	ShaggyAnalytics: how the Shaggy addons are used, on this computer.
	Nothing is asked of the other addons: all of it is watched from here.
	  Windows     each addon's windows, by their names: how often opened, and for how long
	  Commands    what is typed (/smaps finder): the command and its first word, never the rest
	  Settings    an addon's saved settings before and after its window was open, or its command was used: what changed
	  Errors      from ShaggyHub's error log, when ShaggyHub is there
	  Load        memory (read once in five minutes, not in a fight), and processor time while the game measures it
	  Play        time played, frames, and frames that took longer than a tenth of a second
	Kept in ShaggyAnalyticsDB.stats by day (60 days) and in all, and in each of these once more for every character (`chars`).
]]
ShaggyAnalytics = {}
local SA = ShaggyAnalytics
local S = {}
SA.Stats = S
S.skip = { ShaggyAnalytics = true }          -- (looking at the numbers is no change of settings)
S.heard = {}                                 -- called when the numbers have changed
local DAYS, READ, FLUSH, SLOW = 60, 300, 10, 0.1
local floor = math.floor

-- the windows: the addon each belongs to, and what to call it. (Others that close with Escape and are named Shaggy... are found too.)
local WINDOWS = {
	ShaggyGuildWindow = "Guild",
	ShaggyAccountingFrame = "Ledger", ShaggyAccountingExport = "Export",
	ShaggyAlertWindow = "Options", ShaggyMapsRareList = "Rares",
	ShaggyAnalyticsWindow = "Analytics",
	ShaggyAuctionsFrame = "Auctions", ShaggyAuctionsOptions = "Options", ShaggyAuctionsPostBox = "Post", ShaggyAuctionsConfirm = "Confirm",
	ShaggyBagsBags = "Bags", ShaggyBagsBank = "Bank", ShaggyBagsOptions = "Options",
	ShaggyBarsOptions = "Options", ShaggyBarsMeterLog = "Combat log",
	ShaggyBuffsWindow = "Buffs", ShaggyBuffsClassWindow = "Class",
	ShaggyDisenchantFrame = "Disenchant",
	ShaggyGamesWindow = "Games",
	ShaggyGiveawaysWindow = "Giveaways",
	ShaggyHubFrame = "Hub", ShaggyHubErrorsFrame = "Errors", ShaggyHubPerf = "Speed", ShaggyHubPerfCopy = "Speed report", ShaggyHubMinimapList = "Minimap buttons",
	ShaggyRaidsWindow = "Raids",
	ShaggyJournalWindow = "Journal",
	ShaggyLootFrame = "Loot", ShaggyLootOptions = "Options",
	ShaggyMacroFrame = "Macros",
	ShaggyMailOptions = "Options", ShaggyMailBook = "Address book",
	ShaggyMapsWindow = "Options", ShaggyMapsFinder = "Quest finder", ShaggyMapsDungeons = "Dungeons",
	ShaggyMessengerFrame = "Messages", ShaggyMessengerOptions = "Options", ShaggyMessengerCopy = "Copy",
	ShaggyOutfitsWindow = "Outfits", ShaggyOutfitsLooksWindow = "Looks",
	ShaggyProfileFrame = "Profiles", ShaggyProfileTextFrame = "Text",
	ShaggyRecipesWindow = "Recipes",
	ShaggyStatsPanel = "Stats", ShaggyStatsInspect = "Inspect",
	ShaggyTalentsWindow = "Talents",
	ShaggyTooltipsFrame = "Options",
	ShaggyTranslateFrame = "Phrases",
}
-- commands that do not begin with the name of their addon
local COMMANDS = { SHAGGYCUBE = "ShaggyBuffs", SHAGGYWAY = "ShaggyMaps", SHAGGYMINIMAP = "ShaggyHub" }
-- what is saved with the settings and is none
local DATA = {}
for w in ([[accounting prices pricesFromAIO importedFromAIO found dealLeads dealLeadsAt lastScan realms guilds plateNames plateCount
	record computer errors perf alts altGone chars book clean cleanAt today week ways follow flights kills looks stats saved profiles
	free arrowPos mapPos trackPos masters moved defaultsVer nextId
	x y w h l r t b point rel relPoint left right top bottom width height pos position hue]]):gmatch("%S+") do DATA[w] = true end

local addons, isAddon = {}, {}          -- the Shaggy addons that are loaded
local function FindAddons()
	wipe(addons) wipe(isAddon)
	for i = 1, GetNumAddOns() do
		local name = GetAddOnInfo(i)
		if name and name:find("^Shaggy") and IsAddOnLoaded(i) then addons[#addons + 1] = name isAddon[name] = i end
	end
	table.sort(addons)
end
function S.Addons() return addons end

-- the longest name that `word` begins with
local function Owner(word)
	word = word:lower()
	local best
	for _, a in ipairs(addons) do
		if word:sub(1, #a) == a:lower() and (not best or #a > #best) then best = a end
	end
	return best
end

-- keeping ------------------------------------------------------------------------------------------------
local function New() return { play = 0, frames = 0, slow = 0, logins = 0, a = {} } end
local function DB()
	if type(ShaggyAnalyticsDB) ~= "table" then ShaggyAnalyticsDB = {} end
	local d = ShaggyAnalyticsDB.stats
	if type(d) ~= "table" or type(d.days) ~= "table" or type(d.all) ~= "table" then d = { days = {}, all = New(), since = date("%Y-%m-%d") } ShaggyAnalyticsDB.stats = d end
	return d
end
local me, realm
local into = {}
-- where a number is added: to the day and to all time, and to this character's part of both
local function Both()
	local d, key = DB(), date("%Y-%m-%d")
	if not d.days[key] then
		d.days[key] = New()
		local keys = {}
		for k in pairs(d.days) do keys[#keys + 1] = k end
		table.sort(keys)
		for i = 1, #keys - DAYS do d.days[keys[i]] = nil end
	end
	wipe(into)
	into[1], into[2] = d.days[key], d.all
	if me then
		for i = 1, 2 do
			into[i].chars = into[i].chars or {}
			into[i].chars[me] = into[i].chars[me] or New()
			into[i + 2] = into[i].chars[me]
		end
	end
	return into
end
-- adds n to a number of the day and of all time: of an addon (or, without one, of the play itself), or to `sub` in a list of it
local function Add(addon, field, n, sub)
	for _, t in ipairs(Both()) do
		if addon then t.a[addon] = t.a[addon] or {} t = t.a[addon] end
		if sub then t[field] = t[field] or {} t = t[field] end
		local key = sub or field
		t[key] = (t[key] or 0) + n
	end
end
local function Most(addon, field, n)
	for _, t in ipairs(Both()) do
		t.a[addon] = t.a[addon] or {}
		if n > (t.a[addon][field] or 0) then t.a[addon][field] = n end
	end
end

-- settings -----------------------------------------------------------------------------------------------
local function Flat(t, path, depth, out)
	local n = 0
	for _ in pairs(t) do n = n + 1 if n > 80 then return end end          -- (a long list is no setting)
	for k, v in pairs(t) do
		local word = type(k) == "string" and #k <= 30 and k:find("^[%a_][%w_]*$") and not DATA[k] and k ~= me and k ~= realm
		if word or (type(k) == "number" and k >= 1 and k <= 40 and k == floor(k)) then
			local p = path == "" and tostring(k) or path .. "." .. k
			local kind = type(v)
			if kind == "table" then if depth < 5 then Flat(v, p, depth + 1, out) end
			elseif kind == "boolean" or kind == "string" or (kind == "number" and math.abs(v) < 1e8) then out[p] = v end
		end
	end
end
local function Settings(addon)
	local out = {}
	for _, tail in ipairs({ "DB", "CharDB" }) do
		local t = _G[addon .. tail]
		if type(t) == "table" then Flat(t, "", 1, out) end
	end
	return out
end
local function Compare(addon, before)
	if S.skip[addon] then return end
	local now, n = Settings(addon), 0
	local function One(p) n = n + 1 if n <= 30 then Add(addon, "s", 1) Add(addon, "set", 1, p) end end
	for p, v in pairs(now) do if before[p] ~= v then One(p) end end
	for p in pairs(before) do if now[p] == nil then One(p) end end
end

-- windows ------------------------------------------------------------------------------------------------
local open, watched = {}, {}            -- window's name -> { addon, since, before }; those that are watched
local function Bank(name)
	local o = open[name]
	if not o then return end
	local now = GetTime()
	Add(o.addon, "t", now - o.since)
	Add(o.addon, "wt", now - o.since, name)
	o.since = now
end
local function Opened(name, addon)
	local o = open[name]
	if o then o.since = o.hidden and GetTime() or o.since o.hidden = nil return end      -- (the whole interface was hidden and is back)
	open[name] = { addon = addon, since = GetTime(), before = Settings(addon) }
	Add(addon, "o", 1)
	Add(addon, "w", 1, name)
end
local function Closed(name)
	local o = open[name]
	if not o or o.hidden then return end
	Bank(name)
	if not UIParent:IsShown() then o.hidden = true return end
	open[name] = nil
	Compare(o.addon, o.before)
end
local function Watch(name)
	if watched[name] then return end
	local f = _G[name]
	if type(f) ~= "table" or not f.HookScript or not f.IsVisible then return end
	local addon = Owner(name)
	if not addon then return end
	watched[name] = true
	f:HookScript("OnShow", function() Opened(name, addon) end)
	f:HookScript("OnHide", function() Closed(name) end)
	if f:IsVisible() then Opened(name, addon) end
end
function S.WindowName(name)
	if WINDOWS[name] then return WINDOWS[name] end
	local a = Owner(name)
	return a and #name > #a and name:sub(#a + 1) or name
end

-- commands -----------------------------------------------------------------------------------------------
local wrapped = {}
local function Commands()
	local found = {}
	for id, run in pairs(SlashCmdList) do
		if type(id) == "string" and id:find("^SHAGGY") and wrapped[id] ~= run then found[id] = run end
	end
	for id, run in pairs(found) do
		local addon = COMMANDS[id] or id:find("^SHAGGYST") and not id:find("^SHAGGYSTATS") and "ShaggyTranslate" or Owner(id)
		if addon then
			local words = addon ~= "ShaggyTranslate"           -- (what is said to others is nobody's business)
			local new = function(msg, box, ...)
				-- (with the chat's text box: typed. Without: a button of another window called it)
				if box then
					local first = words and type(msg) == "string" and msg:lower():match("^%s*(%a+)")
					local cmd = _G["SLASH_" .. id .. "1"] or id
					Add(addon, "c", 1)
					Add(addon, "cmd", 1, first and #first <= 14 and first ~= (me or ""):lower() and cmd .. " " .. first or cmd)
				end
				local before = box and not S.skip[addon] and Settings(addon)
				run(msg, box, ...)
				if before then Compare(addon, before) end
			end
			-- (the chat may remember the old one from an earlier use)
			if type(hash_SlashCmdList) == "table" then
				for word, f in pairs(hash_SlashCmdList) do if f == run then hash_SlashCmdList[word] = new end end
			end
			SlashCmdList[id], wrapped[id] = new, new
		end
	end
end

-- errors: ShaggyHub's log ----------------------------------------------------------------------------------
local counted = {}
local function Errors()
	local d = type(ShaggyHubDB) == "table" and isAddon.ShaggyHub and ShaggyHubDB.errors
	if type(d) ~= "table" or type(d.list) ~= "table" then return end
	for _, e in ipairs(d.list) do
		if e.session == d.session then
			local n = (e.count or 1) - (counted[e] or 0)
			if n > 0 then
				counted[e] = e.count or 1
				local addon = isAddon[e.addon or ""] and e.addon or "Others"
				local v = isAddon[addon] and GetAddOnMetadata(addon, "Version")
				Add(addon, "e", n)
				Add(addon, "err", n, ((v and v .. ": " or "") .. tostring(e.msg):gsub("^Interface[\\/]AddOns[\\/]", "")):sub(1, 160))
			end
		end
	end
end

-- The errors are forgotten: the counts and what they said, of every addon, day and character, and ShaggyHub's own
-- log of them with it (so that they are not counted in again). Nothing else is touched.
function S.ClearErrors()
	local d = DB()
	local function Wipe(t)
		if type(t) ~= "table" then return end
		for _, a in pairs(type(t.a) == "table" and t.a or {}) do
			if type(a) == "table" then a.e, a.err = nil, nil end
		end
		for _, c in pairs(type(t.chars) == "table" and t.chars or {}) do
			for _, a in pairs(type(c) == "table" and type(c.a) == "table" and c.a or {}) do
				if type(a) == "table" then a.e, a.err = nil, nil end
			end
		end
	end
	Wipe(d.all)
	for _, day in pairs(d.days) do Wipe(day) end
	local hub = type(ShaggyHubDB) == "table" and ShaggyHubDB.errors
	if type(hub) == "table" and type(hub.list) == "table" then
		for i = #hub.list, 1, -1 do hub.list[i] = nil end
	end
	for e in pairs(counted) do counted[e] = nil end
end
-- When errors have been mended in the addons, the old ones are of no use any more: they are forgotten once, the
-- first time a version with a higher number here is loaded.
local MENDED = 1

-- memory and processor time ------------------------------------------------------------------------------
local measuring = GetCVar("scriptProfile") == "1"
local mem, cpu, cpuAt = {}, {}, nil
S.mem, S.measuring = mem, measuring
local quiet, skip = GetTime() + 10, 0
local function Load()
	UpdateAddOnMemoryUsage()
	if measuring then UpdateAddOnCPUUsage() end
	local now = GetTime()
	for _, a in ipairs(addons) do
		mem[a] = GetAddOnMemoryUsage(isAddon[a]) or 0
		Most(a, "kb", floor(mem[a] + 0.5))
		if measuring then
			local ms = GetAddOnCPUUsage(isAddon[a]) or 0
			-- (a test of the page Speed starts the count again: then it is less than before)
			if cpuAt then Add(a, "ms", ms >= (cpu[a] or 0) and ms - (cpu[a] or 0) or ms) Add(a, "msFor", now - cpuAt) end
			cpu[a] = ms
		end
	end
	cpuAt = now
	skip = 2                             -- (the reading makes this frame longer)
end
S.Load = Load

-- the clock ----------------------------------------------------------------------------------------------
local clock = CreateFrame("Frame")
local frames, secs, slow = 0, 0, 0
local nextLook, nextFlush, nextRead = 0, 0, 0
local function Flush()
	if secs > 0 then Add(nil, "play", secs) Add(nil, "frames", frames) Add(nil, "slow", slow) end
	frames, secs, slow = 0, 0, 0
	for name, o in pairs(open) do if not o.hidden then Bank(name) end end
	Errors()
end
S.Flush = Flush
local function Tick(_, e)
	local now = GetTime()
	if skip > 0 then skip = skip - 1
	elseif now > quiet then
		frames, secs = frames + 1, secs + e
		if e >= SLOW then slow = slow + 1 end
	end
	if now < nextLook then return end
	nextLook = now + 0.5
	for name in pairs(WINDOWS) do if not watched[name] and _G[name] then Watch(name) end end
	if now >= nextFlush then
		nextFlush = now + FLUSH
		for _, name in ipairs(UISpecialFrames) do if type(name) == "string" and not watched[name] and name:find("^Shaggy") then Watch(name) end end
		Commands()
		Flush()
		for _, tell in ipairs(S.heard) do tell() end
	end
	if now >= nextRead and now > quiet and not InCombatLockdown() then nextRead = now + READ Load() end
end
clock:RegisterEvent("PLAYER_LOGIN")
clock:RegisterEvent("PLAYER_ENTERING_WORLD")
clock:RegisterEvent("PLAYER_LEAVING_WORLD")
clock:RegisterEvent("PLAYER_LOGOUT")
clock:SetScript("OnEvent", function(self, event)
	quiet = GetTime() + 10
	if event == "PLAYER_LOGIN" then
		me, realm = UnitName("player"), GetRealmName()
		local d = DB()
		d.class = d.class or {}
		d.class[me] = select(2, UnitClass("player"))
		if ShaggyAnalyticsDB.mended ~= MENDED then
			ShaggyAnalyticsDB.mended = MENDED
			S.ClearErrors()
		end
		FindAddons()
		Add(nil, "logins", 1)
		Commands()
		self:SetScript("OnUpdate", Tick)
	elseif event == "PLAYER_LOGOUT" then
		for name, o in pairs(open) do if not o.hidden then Bank(name) end Compare(o.addon, o.before) end
		wipe(open)
		Flush()
	end
end)

-- reading ------------------------------------------------------------------------------------------------
local function Join(into, t)
	for k, v in pairs(t) do
		if type(v) == "table" then into[k] = into[k] or {} Join(into[k], v)
		elseif k == "kb" then into[k] = math.max(into[k] or 0, v)
		else into[k] = (into[k] or 0) + v end
	end
end
-- numbers that were kept somewhere else, added to these
function S.Merge(other)
	if type(other) ~= "table" or type(other.all) ~= "table" or type(other.days) ~= "table" then return end
	local d = DB()
	Join(d.all, other.all)
	Join(d.days, other.days)
	d.class = d.class or {}
	for name, class in pairs(other.class or {}) do d.class[name] = class end
	if other.since and other.since < d.since then d.since = other.since end
end
-- what this character did on each day from `from` on: { { "2026-12-26", numbers }, ... }, the oldest first
function S.Mine(from)
	local out = {}
	for day, t in pairs(DB().days) do
		if day >= from and me and t.chars and t.chars[me] then out[#out + 1] = { day, t.chars[me] } end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end
local function Period(period)
	local d = DB()
	if period == "all" then return d.all, d.since end
	if period == "today" then return d.days[date("%Y-%m-%d")] or New() end
	local out, now = New(), time()
	for i = 0, 6 do
		local day = d.days[date("%Y-%m-%d", now - i * 86400)]
		if day then Join(out, day) end
	end
	return out
end
-- period: "today", "week" (the last seven days) or "all"; char: the name of a character, or nil for all of them
function S.Get(period, char)
	local t, since = Period(period)
	if char then t = t.chars and t.chars[char] or New() end
	return t, since
end
-- { { name, seconds played }, ... } the most played first
function S.Chars(period)
	local out = {}
	for name, t in pairs(Period(period).chars or {}) do out[#out + 1] = { name, t.play or 0, t } end
	table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	return out
end
-- a name in the color of its class
function S.CharName(name)
	local c = RAID_CLASS_COLORS[(DB().class or {})[name] or ""]
	return c and ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, name) or name
end
function S.Clear()
	if type(ShaggyAnalyticsDB) == "table" then ShaggyAnalyticsDB.stats = nil end
	if me then DB().class = { [me] = select(2, UnitClass("player")) } end
	for _, o in pairs(open) do o.since = GetTime() end
	frames, secs, slow = 0, 0, 0
end
-- { { name, count }, ... } the most first
function S.Sorted(t)
	local out = {}
	for k, v in pairs(t or {}) do out[#out + 1] = { k, v } end
	table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	return out
end
function S.Time(s)
	s = s or 0
	if s < 60 then return ("%d s"):format(s) elseif s < 3600 then return ("%.1f min"):format(s / 60) end
	return ("%d h %02d min"):format(floor(s / 3600), floor(s % 3600 / 60))
end
function S.Size(kb) return kb >= 1024 and ("%.1f MB"):format(kb / 1024) or ("%d KB"):format(kb) end

local PERIOD = { today = "today", week = "the last 7 days", all = "all time" }
-- other: numbers from elsewhere, { d =, title =, addons =, v = { addon = version } }
function S.Report(period, char, other)
	Flush()
	local d, since = S.Get(period, char)
	if other then d, since = other.d, nil end
	local out = {}
	local function Line(...) out[#out + 1] = string.format(...) end
	Line("Shaggy analytics, %s, %s%s, written %s", other and other.title or char or "all characters", PERIOD[period], since and " (since " .. since .. ")" or "", date("%Y-%m-%d %H:%M"))
	Line("played %s, %d logins, %.0f frames a second, %d slow frames", S.Time(d.play), d.logins, d.play > 0 and d.frames / d.play or 0, d.slow)
	if not other then Line("game %s, %s, screen %s, interface scale %.2f", (GetBuildInfo()), GetLocale(), GetCVar("gxResolution") or "?", UIParent:GetScale() or 1) end
	Line("")
	Line("addon; version; opened; time open; commands; settings changed; errors; most memory; ms a second")
	local names = {}
	for _, a in ipairs(other and other.addons or addons) do names[#names + 1] = a end
	if d.a.Others then names[#names + 1] = "Others" end
	for _, a in ipairs(names) do
		local t = d.a[a] or {}
		Line("%s; %s; %d; %s; %d; %d; %d; %s; %s", a, other and (other.v and other.v[a] or "") or isAddon[a] and GetAddOnMetadata(a, "Version") or "", t.o or 0, S.Time(t.t), t.c or 0, t.s or 0, t.e or 0,
			S.Size(t.kb or 0), (t.msFor or 0) > 0 and ("%.2f"):format(t.ms / t.msFor) or "not measured")
	end
	if not char and not other then
		Line("") Line("characters (played, logins, windows opened, addons used most)")
		local chars = S.Chars(period)
		for _, c in ipairs(chars) do
			local used, opened = {}, 0
			for a, t in pairs(c[3].a) do if (t.o or 0) > 0 then used[a] = t.o opened = opened + t.o end end
			local best = {}
			for i, x in ipairs(S.Sorted(used)) do if i <= 3 then best[i] = x[1] .. " " .. x[2] end end
			Line("%s; %s; %d; %d; %s", c[1], S.Time(c[2]), c[3].logins, opened, #best > 0 and table.concat(best, ", ") or "none")
		end
		if #chars == 0 then Line("none") end
	end
	for _, part in ipairs({ { "w", "windows (opened, time)" }, { "cmd", "commands" }, { "set", "settings changed" }, { "err", "errors" } }) do
		Line("") Line("%s", part[2])
		local any
		for _, a in ipairs(names) do
			local t = d.a[a]
			for _, x in ipairs(S.Sorted(t and t[part[1]])) do
				any = true
				if part[1] == "w" then Line("%s, %s; %d; %s", a, S.WindowName(x[1]), x[2], S.Time(t.wt and t.wt[x[1]]))
				else Line("%s; %s; %d", a, x[1], x[2]) end
			end
		end
		if not any then Line("none") end
	end
	return table.concat(out, "\n")
end
