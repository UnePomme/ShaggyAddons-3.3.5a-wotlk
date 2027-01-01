--[[
	ShaggyMaps: quests on the map and the minimap (new code by Shaggy; it does what Questie does there, written fresh).
	  !      a quest you can take: it goes by your level, race, class, professions, reputations, the quests you have done, and
	         the holidays in the game's calendar. Blue: a daily. Dark: far below your level (a setting)
	  ?      a quest you can hand in. Blue: a daily, or one that can be handed in again and again
	  swords, bags and gears
	         where to do what is left of the quests in your log: whom to kill (for a thing they drop as well), where
	         things to pick up or buy are, and the rest (something to use, also on a creature; a place to see)
	  Tooltips of creatures, items and objects say which of your quests want them, and how many are left.
	The quests, who gives them and where things are come from the server's own data (QuestData.lua, made by
	build-quests.py). Right-click a quest's mark on the map to hide it for good; the settings bring them back.
]]
local SM = ShaggyMaps
local D = ShaggyMapsQuests
if not D then return end
local Q = {}
SM.Q = Q
local floor, max, cos, sin = math.floor, math.max, math.cos, math.sin
local GREY = "|cff9c9c9c"

-- ------------------------------------------------------------------------------------------------
-- what the data holds, taken apart when it is asked for
-- ------------------------------------------------------------------------------------------------
local function Split(s, by)
	local out, at = {}, 1
	while true do
		local e = s:find(by, at, true)
		out[#out + 1] = s:sub(at, e and e - 1 or nil)
		if not e then return out end
		at = e + 1
	end
end
local function Who(s)
	local out = {}
	for kind, n in s:gmatch("(%a)(%d+)") do out[#out + 1] = { kind, tonumber(n) } end
	return out
end

-- "zone:xxxyyyxxxyyy;zone:...;@map" -> { { zone's name, x, y } (0 to 1) ... }, a dungeon is where its door is
local door
local function Places(s)
	if not door then
		door = {}
		for zone, list in pairs(SM.data.doors or {}) do
			for _, d in ipairs(list) do door[d[1]] = door[d[1]] or { zone, d[2] / 100, d[3] / 100 } end
		end
	end
	local out = {}
	for part in (s or ""):gmatch("[^;]+") do
		local map = tonumber(part:match("^@(%d+)"))
		if map then
			local d, info = door[map], SM.data.dungeons[map]
			if d then out[#out + 1] = { d[1], d[2], d[3], info and info[1] or "a dungeon" } end
		else
			local z, all = part:match("^(%d+):(%d+)$")
			local zone = D.zones[tonumber(z)]
			for x, y in (all or ""):gmatch("(%d%d%d)(%d%d%d)") do out[#out + 1] = { zone, x / 1000, y / 1000 } end
		end
	end
	return out
end
-- (kept only for as long as something uses them)
local WEAK = { __mode = "v" }
local places = { c = setmetatable({}, WEAK), g = setmetatable({}, WEAK) }
function Q.PlacesOf(kind, n)
	if kind == "v" then kind = "c" end
	local known = places[kind]
	if not known then return {} end
	local at = known[n]
	if not at then
		local s = (kind == "c" and D.npc or D.object)[n]
		at = Places(s and s:match("([^|]*)$"))
		known[n] = at
	end
	return at
end
function Q.NameOf(kind, n)
	local s = (kind == "i" and D.item or kind == "g" and D.object or D.npc)[n]
	return s and s:match("^([^|]*)") or (kind == "i" and GetItemInfo(n)) or "?"
end
local function SideOf(kind, n)
	local s = kind == "c" and D.npc[n]
	return s and s:match("^[^|]*|([^|]*)") or ""
end

-- where a thing comes from: { { kind, number, chance } ... }, and whether very many creatures drop it
local sources = setmetatable({}, WEAK)
function Q.SourcesOf(item)
	local s = sources[item]
	if not s then
		s = { many = false }
		local text = D.item[item] and D.item[item]:match("|(.*)$") or ""
		s.many = text:find("*", 1, true) ~= nil
		for kind, n, ch in text:gmatch("(%a)(%d+):(%d+)") do s[#s + 1] = { kind, tonumber(n), tonumber(ch) } end
		sources[item] = s
	end
	return s
end

local parsed = setmetatable({}, WEAK)
function Q.Get(id)
	local q = parsed[id]
	if q then return q end
	local s = D.quest[id]
	if not s then return nil end
	local p = Split(s, "|")
	q = { id = id, title = p[1], level = tonumber(p[2]) or 0, min = tonumber(p[3]) or 0, races = tonumber(p[4]) or 0, classes = tonumber(p[5]) or 0,
		how = p[6], zone = D.zones[tonumber(p[7]) or 0], from = Who(p[8]), to = Who(p[9]), objs = {}, rest = {}, need = {} }
	if p[10] ~= "" then
		for _, o in ipairs(Split(p[10], "^")) do
			if o:sub(1, 1) == "e" then q.objs[#q.objs + 1] = { kind = "e", places = Places(o:sub(2)) } else
				local kind, n, count, text = o:match("^(%a)(%d+)%*(%d+)=?(.*)$")
				q.objs[#q.objs + 1] = { kind = kind, n = tonumber(n), count = tonumber(count), text = text }
			end
		end
	end
	for w in (p[11] or ""):gmatch("%S+") do
		local tag, v = w:sub(1, 1), w:sub(2)
		if tag == "a" or tag == "o" or tag == "l" or tag == "y" then
			local g, n = v:match("(%d+):(%d+)")
			q.need[#q.need + 1] = { tag, tonumber(g), tonumber(n) }
		elseif tag == "s" or tag == "r" or tag == "R" then
			local n, value = v:match("(%d+):(%-?%d+)")
			q.rest[tag] = { tonumber(n), tonumber(value) }
		elseif tag == "H" then q.rest.H = v:gsub("_", " ")
		else q.rest[tag] = tonumber(v) end
	end
	parsed[id] = q
	return q
end

-- ------------------------------------------------------------------------------------------------
-- you
-- ------------------------------------------------------------------------------------------------
local RACE = { Human = 0, Orc = 1, Dwarf = 2, NightElf = 3, Scourge = 4, Tauren = 5, Gnome = 6, Troll = 7, BloodElf = 9, Draenei = 10 }
local CLASS = { WARRIOR = 0, PALADIN = 1, HUNTER = 2, ROGUE = 3, PRIEST = 4, DEATHKNIGHT = 5, SHAMAN = 6, MAGE = 7, WARLOCK = 8, DRUID = 10 }
local SKILL = { [129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [182] = "Herbalism", [185] = "Cooking",
	[186] = "Mining", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [356] = "Fishing", [393] = "Skinning", [755] = "Jewelcrafting",
	[762] = "Riding", [773] = "Inscription" }
local me = { race = 0, class = 0, side = "A", level = 1, skill = {} }
local function Has(mask, bit) return mask == 0 or floor(mask / 2 ^ bit) % 2 == 1 end
local function ReadMe()
	me.race, me.class = RACE[select(2, UnitRace("player"))] or 0, CLASS[select(2, UnitClass("player"))] or 0
	me.side = UnitFactionGroup("player") == "Horde" and "H" or "A"
	me.level = UnitLevel("player")
	me.skill = {}
	for i = 1, GetNumSkillLines() do
		local name, head, _, rank = GetSkillLineInfo(i)
		if name and not head then me.skill[name] = rank end
	end
end
-- (points of a reputation, counted from the start of neutral; nil: not met)
local reps
local function Reputation(faction)
	if not reps then
		reps = {}
		for i = 1, GetNumFactions() do
			local name, _, _, _, _, now, _, _, head, _, has = GetFactionInfo(i)
			if name and (not head or has) then reps[name] = now end
		end
	end
	return reps[D.faction[faction] or ""]
end

-- the holidays on today, by the game's calendar. (Turning the calendar to a month makes the game tell of a change in it,
-- which is what we listen for: so it is turned only when it shows another month.) True when they are not what they were
local holidays = {}
local function ReadHolidays()
	if not CalendarGetDate or not CalendarGetNumDayEvents then return end
	local _, month, day, year = CalendarGetDate()
	local shownMonth, shownYear = CalendarGetMonth()
	if (shownMonth ~= month or shownYear ~= year) and CalendarSetAbsMonth and not (rawget(_G, "CalendarFrame") and CalendarFrame:IsShown()) then
		CalendarSetAbsMonth(month, year)
		shownMonth, shownYear = CalendarGetMonth()
	end
	if shownMonth ~= month or shownYear ~= year then return end
	local found = {}
	for i = 1, CalendarGetNumDayEvents(0, day) or 0 do
		local title, hour, minute, kind, stage = CalendarGetDayEvent(0, day, i)
		if title and kind == "HOLIDAY" then
			local now = GetGameTime() * 60 + select(2, GetGameTime())
			local at = (hour or 0) * 60 + (minute or 0)
			if not (stage == "START" and now < at) and not (stage == "END" and now >= at) then found[title] = true end
		end
	end
	-- (the presents under the tree: not in the calendar)
	if month == 12 and day >= 25 or month == 1 and day <= 2 then found["Winter Veil gifts"] = true end
	local other = false
	for title in pairs(found) do if not holidays[title] then other = true end end
	for title in pairs(holidays) do if not found[title] then other = true end end
	holidays = found
	return other
end

-- ------------------------------------------------------------------------------------------------
-- quests done, and quests in the log
-- ------------------------------------------------------------------------------------------------
Q.done, Q.log = {}, {}
local reading = false

-- dailies done today: kept until the server's day ends
local function Today()
	local db = SM.DB()
	db.today = type(db.today) == "table" and db.today or {}
	local key = (GetRealmName() or "?") .. "-" .. (UnitName("player") or "?")
	local t = db.today[key]
	if not t or t.ends <= time() then
		t = { ends = time() + (GetQuestResetTime and max(60, GetQuestResetTime() or 0) or 86400) }
		db.today[key] = t
	end
	return t
end

-- weeklies: until the night to Wednesday
local function DidWeekly(id)
	local db = SM.DB()
	db.week = type(db.week) == "table" and db.week or {}
	local key = (GetRealmName() or "?") .. "-" .. (UnitName("player") or "?")
	local ends = Today().ends
	while date("%w", ends) ~= "3" do ends = ends + 86400 end
	db.week[key] = db.week[key] or {}
	db.week[key][id] = ends
end
local function Did(id)
	if Today()[id] then return true end
	local week = SM.DB().week
	week = week and week[(GetRealmName() or "?") .. "-" .. (UnitName("player") or "?")]
	return week and week[id] and week[id] > time()
end

-- the quests in the log. Those under a folded heading are not told: folds are opened for the reading, and closed again
local function ReadLog()
	reading = true
	local folded, i, at = {}, 1, GetQuestLogSelection()
	while i <= (GetNumQuestLogEntries()) do
		local title, _, _, _, head, shut = GetQuestLogTitle(i)
		if head and shut and title then folded[title] = true ExpandQuestHeader(i) end
		i = i + 1
	end
	local log, order = {}, 0
	for k = 1, (GetNumQuestLogEntries()) do
		local title, level, tag, _, head, _, complete, daily = GetQuestLogTitle(k)
		if title and not head then
			local link = GetQuestLink(k)
			local id = link and tonumber(link:match("quest:(%d+)"))
			if id then
				order = order + 1
				local e = { id = id, title = title, link = link, level = level, daily = daily, order = order, failed = complete == -1, parts = {} }
				local left = 0
				for j = 1, GetNumQuestLeaderBoards(k) or 0 do
					local text, kind, ok = GetQuestLogLeaderBoard(j, k)
					e.parts[j] = { text = text, kind = kind, ok = ok and true or false }
					if not ok then left = left + 1 end
				end
				-- (a place to explore can be missing from the parts the game lists)
				local q = Q.Get(id)
				local place = q and q.objs[1] and q.objs[1].kind == "e"
				e.ready = complete == 1 or (#e.parts == 0 and complete ~= -1 and not place)
				log[id] = e
			end
		end
	end
	if next(folded) then
		for k = (GetNumQuestLogEntries()), 1, -1 do
			local title, _, _, _, head, shut = GetQuestLogTitle(k)
			if head and not shut and folded[title] then CollapseQuestHeader(k) end
		end
	end
	if at and at > 0 and GetQuestLogSelection() ~= at then SelectQuestLogEntry(at) end
	reading = false
	-- a quest that has just been handed in is done
	local handed
	for id, e in pairs(Q.log) do
		if not log[id] and Q.handing == e.title then
			Q.done[id] = true
			handed = id
			local q = Q.Get(id)
			if q and q.how == "w" then DidWeekly(id) elseif e.daily or q and q.how == "d" then Today()[id] = true end
			Q.handing = nil
		end
	end
	if Q.read and SM.Bark then SM.Bark(Q.log, log, handed) end
	Q.log = log
	Q.read = true
	if SM.Share then SM.Share() end
	if SM.TrackerSoon then SM.TrackerSoon() end
end
function Q.Reading() return reading end

-- the parts of a quest in the log, each with what the data says of it: the game lists creatures and objects in the
-- data's order, then things, each kind counted for itself
function Q.Parts(id)
	local e, q = Q.log[id], Q.Get(id)
	local out = {}
	if not e or not q then return out end
	local byKind = { thing = {}, being = {}, place = {} }
	for _, o in ipairs(q.objs) do tinsert(o.kind == "i" and byKind.thing or o.kind == "e" and byKind.place or byKind.being, o) end
	local at = { thing = 0, being = 0, place = 0 }
	for j, p in ipairs(e.parts) do
		local k = p.kind == "item" and "thing" or (p.kind == "monster" or p.kind == "object") and "being" or p.kind == "event" and "place" or nil
		local o
		if k then
			at[k] = at[k] + 1
			o = byKind[k][at[k]]
			-- (told by its name when the order does not fit)
			if k == "thing" and p.text then
				for _, other in ipairs(byKind.thing) do if p.text:find(Q.NameOf("i", other.n), 1, true) then o = other end end
			end
		end
		out[j] = { text = p.text, ok = p.ok, obj = o }
	end
	return out
end

-- ------------------------------------------------------------------------------------------------
-- can it be taken
-- ------------------------------------------------------------------------------------------------
local before, group, pool    -- quest -> the quests one of which comes before it;  group of quests that shut each other out;  those of which one is offered a day
-- quests that are not for you and never will be again (done, for others, outgrown): not looked at a second time
local over, small = {}, {}
-- the reputations and professions that quests ask for, and which of them you have: only when that changes does it matter
local gates, stood
local function Gates()
	local t = {}
	for i, g in ipairs(gates) do
		local v
		if g[1] == "s" then v = me.skill[SKILL[g[2]] or ""] else v = Reputation(g[2]) end
		t[i] = v and v >= g[3] and "1" or "0"
	end
	return table.concat(t)
end
local function DoneNow(id)
	local s = D.quest[id]
	if s and select(6, strsplit("|", s)) ~= "" then return Did(id) end
	return Q.done[id]
end
local function BeforeDone(id)
	if not Q.done[id] then return false end
	local x = Q.Get(id)
	x = x and x.rest.x
	if x and x < 0 then for _, other in ipairs(group[x] or {}) do if not Q.done[other] then return false end end end
	return true
end
function Q.CanTake(id)
	local q = Q.Get(id)
	if not q or #q.from == 0 or not Has(q.races, me.race) or not Has(q.classes, me.class) or q.how == "" and Q.done[id]
		or q.rest.M and me.level > q.rest.M then over[id] = true return false end
	if Q.log[id] or me.level < q.min then return false end
	if q.how == "" then
	elseif q.how == "r" then if not SM.DB().qRepeat then return false end
	elseif Did(id) then return false end
	local r = q.rest
	if r.H and not holidays[r.H] then return false end
	if r.p and r.p < 0 and not Q.log[-r.p] then return false end
	local first = before[id]
	if first then
		local ok = false
		for _, b in ipairs(first) do if BeforeDone(b) then ok = true break end end
		if not ok then return false end
	end
	if r.b and (Q.done[r.b] or Q.log[r.b]) then return false end
	if r.x and r.x > 0 then
		for _, other in ipairs(group[r.x] or {}) do if other ~= id and (Q.log[other] or DoneNow(other)) then return false end end
	end
	if r.P then for _, other in ipairs(pool[r.P] or {}) do if Q.log[other] or Did(other) then return false end end end
	if r.s then
		local have = me.skill[SKILL[r.s[1]] or ""]
		if not have or have < r.s[2] then return false end
	end
	if r.r then local v = Reputation(r.r[1]) if not v or v < r.r[2] then return false end end
	if r.R then local v = Reputation(r.R[1]) if v and v >= r.R[2] then return false end end
	if #q.need > 0 then
		local groups = {}
		for _, n in ipairs(q.need) do
			local ok
			if n[1] == "a" then ok = Q.done[n[3]]
			elseif n[1] == "o" then ok = not Q.done[n[3]]
			elseif n[1] == "l" then ok = Q.log[n[3]]
			else ok = Did(n[3]) end
			if groups[n[2]] ~= false then groups[n[2]] = ok and true or false end
		end
		local any = false
		for _, ok in pairs(groups) do any = any or ok end
		if not any then return false end
	end
	return true
end

-- how you stand with a quest, and why: "ready" "log" "done" "take", "later" (and what is missing), "never" (not for you)
local STAND = { { 42000, "Exalted" }, { 21000, "Revered" }, { 9000, "Honored" }, { 3000, "Friendly" }, { 0, "Neutral" }, { -3000, "Unfriendly" }, { -6000, "Hostile" } }
local function Named(id) local q = Q.Get(id) return q and "\"" .. q.title .. "\"" or "another quest" end
function Q.Holiday(name) return holidays[name] and true or false end
function Q.State(id)
	local q = Q.Get(id)
	if not q then return "never", { "unknown" } end
	if Q.log[id] then return Q.log[id].ready and "ready" or "log" end
	if q.how == "" and Q.done[id] then return "done" end
	if not Has(q.classes, me.class) then return "never", { "for another class" } end
	if not Has(q.races, me.race) then return "never", { "for other races" } end
	if #q.from == 0 then return "never", { "nobody gives it" } end
	local side = false
	for _, w in ipairs(q.from) do local s = SideOf(w[1], w[2]) if s == "" or s == me.side then side = true end end
	if not side then return "never", { "for the other side" } end
	if q.how ~= "" and q.how ~= "r" and Did(id) then return "done" end
	local r = q.rest
	if r.M and me.level > r.M then return "never", { "only up to level " .. r.M } end
	if r.b and (Q.done[r.b] or Q.log[r.b]) then return "never", { "only led to " .. Named(r.b) } end
	local why = {}
	if r.x and r.x > 0 then
		for _, other in ipairs(group and group[r.x] or {}) do
			if other ~= id then
				if DoneNow(other) and q.how == "" then return "never", { "you did " .. Named(other) .. " instead" } end
				if Q.log[other] or DoneNow(other) then why[#why + 1] = "not together with " .. Named(other) break end
			end
		end
	end
	if me.level < q.min then why[#why + 1] = "level " .. q.min end
	local first = before and before[id]
	if first then
		local ok, names = false, {}
		for _, b in ipairs(first) do
			if BeforeDone(b) then ok = true break end
			local x = Q.Get(b)
			if x and Has(x.races, me.race) and Has(x.classes, me.class) and not Q.done[b] then names[#names + 1] = Named(b) end
		end
		if not ok then why[#why + 1] = "first " .. (names[1] or "another quest") .. (#names > 1 and " or " .. (#names - 1) .. " other" .. (#names > 2 and "s" or "") or "") end
	end
	if r.p and r.p < 0 and not Q.log[-r.p] then why[#why + 1] = "while you have " .. Named(-r.p) end
	if r.s then
		local have = me.skill[SKILL[r.s[1]] or ""]
		if not have or have < r.s[2] then why[#why + 1] = (SKILL[r.s[1]] or "a profession") .. " " .. r.s[2] end
	end
	local function Standing(v) for _, s in ipairs(STAND) do if v >= s[1] then return s[2] .. (v > s[1] and " (" .. v - s[1] .. ")" or "") end end return "Hated" end
	if r.r then local v = Reputation(r.r[1]) if not v or v < r.r[2] then why[#why + 1] = Standing(r.r[2]) .. " with " .. (D.faction[r.r[1]] or "?") end end
	if r.R then local v = Reputation(r.R[1]) if v and v >= r.R[2] then why[#why + 1] = "less than " .. Standing(r.R[2]) .. " with " .. (D.faction[r.R[1]] or "?") end end
	if r.H and not holidays[r.H] then why[#why + 1] = "during " .. r.H end
	if r.P then for _, other in ipairs(pool and pool[r.P] or {}) do if other ~= id and (Q.log[other] or Did(other)) then why[#why + 1] = "another day" break end end end
	if #q.need > 0 then
		local groups, miss = {}, nil
		for _, n in ipairs(q.need) do
			local ok
			if n[1] == "a" then ok = Q.done[n[3]] if not ok then miss = miss or "first " .. Named(n[3]) end
			elseif n[1] == "o" then ok = not Q.done[n[3]] if not ok then miss = miss or "not after " .. Named(n[3]) end
			elseif n[1] == "l" then ok = Q.log[n[3]] if not ok then miss = miss or "while you have " .. Named(n[3]) end
			else ok = Did(n[3]) if not ok then miss = miss or "on a day you did " .. Named(n[3]) end end
			if groups[n[2]] ~= false then groups[n[2]] = ok and true or false end
		end
		local any = false
		for _, ok in pairs(groups) do any = any or ok end
		if not any then why[#why + 1] = miss or "something else first" end
	end
	if #why > 0 then return "later", why end
	return "take"
end

-- the chain a quest is in: all that comes before it and after it, in order. { { id =, step = } ... }
local after
function Q.Chain(id)
	if not before then return { { id = id, step = 1 } } end
	if not after then
		after = {}
		for q, list in pairs(before) do for _, b in ipairs(list) do after[b] = after[b] or {} tinsert(after[b], q) end end
	end
	local function Mine(n) local q = Q.Get(n) return n == id or q and (Has(q.races, me.race) and Has(q.classes, me.class)) end
	local set, count = { [id] = true }, 1
	local function Walk(from, up)
		local todo = { from }
		while #todo > 0 and count < 80 do
			local n = tremove(todo)
			local function Take(b) if not set[b] and Q.Get(b) and Mine(b) then set[b] = true count = count + 1 todo[#todo + 1] = b end end
			for _, b in ipairs((up and before or after)[n] or {}) do
				Take(b)
				-- (some must all be done before it goes on)
				local x = up and Q.Get(b) and Q.Get(b).rest.x
				if x and x < 0 then for _, other in ipairs(group[x] or {}) do Take(other) end end
			end
		end
	end
	Walk(id, true)
	Walk(id, false)
	-- the step: one more than the latest of those before it
	local step, busy = {}, {}
	local function Step(n)
		if step[n] then return step[n] end
		if busy[n] then return 0 end
		busy[n] = true
		local s = 0
		for _, b in ipairs(before[n] or {}) do if set[b] then s = max(s, Step(b)) end end
		step[n] = s + 1
		return s + 1
	end
	local out = {}
	for n in pairs(set) do out[#out + 1] = { id = n, step = Step(n) } end
	table.sort(out, function(a, b) if a.step ~= b.step then return a.step < b.step end return a.id < b.id end)
	return out
end

local function LevelOf(q) return q.level > 0 and q.level or me.level end
local function TooLow(q) return me.level - LevelOf(q) > GetQuestGreenRange() end

-- ------------------------------------------------------------------------------------------------
-- the marks: by zone, { kind = "take" "hand" or "todo", x, y, list of what is there }
-- ------------------------------------------------------------------------------------------------
Q.zones, Q.wants = {}, { c = {}, g = {}, i = {}, name = {} }

local function Mark(zones, zone, kind, x, y, near, entry)
	if not zone then return end
	local list = zones[zone]
	if not list then list = {} zones[zone] = list end
	for _, m in ipairs(list) do
		if m.kind == kind and math.abs(m.x - x) < near and math.abs(m.y - y) < near * 1.5 and (kind ~= "todo" or m[1].id == entry.id) then
			for _, e in ipairs(m) do if e.id == entry.id and e.part == entry.part and e.who == entry.who then return end end
			m[#m + 1] = entry
			return
		end
	end
	list[#list + 1] = { kind = kind, x = x, y = y, entry }
end

local function Want(wants, kind, n, id, part, chance)
	local t = wants[kind]
	if not t then return end
	t[n] = t[n] or {}
	for _, w in ipairs(t[n]) do if w.id == id and w.part == part then return end end
	tinsert(t[n], { id = id, part = part, chance = chance })
end

-- worked out a little at a time, so that nothing stutters: the marks on show change when it is done
local worker, again
local steps = 0
local function Breathe() steps = steps + 1 if steps % 60 == 0 then coroutine.yield() end end
local function Work()
	local db = SM.DB()
	local zones, wants = {}, { c = {}, g = {}, i = {}, name = {} }
	if not before then
		local b, g, o, asks, known = {}, {}, {}, {}, {}
		for id, s in pairs(D.quest) do
			local rest = s:match("|([^|]*)$")
			local p, n, x = tonumber(rest:match("%f[%a]p(%-?%d+)")), tonumber(rest:match("%f[%a]n(%-?%d+)")), tonumber(rest:match("%f[%a]x(%-?%d+)"))
			if p and p > 0 then b[id] = b[id] or {} tinsert(b[id], p) end
			if n and n > 0 and D.quest[n] then b[n] = b[n] or {} tinsert(b[n], id) end
			if x then g[x] = g[x] or {} tinsert(g[x], id) end
			local one = tonumber(rest:match("%f[%a]P(%d+)"))
			if one then o[one] = o[one] or {} tinsert(o[one], id) end
			for tag, what, n in rest:gmatch("%f[%a]([rRs])(%d+):(%-?%d+)") do
				local key = (tag == "s" and "s" or "r") .. what .. ":" .. n
				if not known[key] then known[key] = true asks[#asks + 1] = { tag == "s" and "s" or "r", tonumber(what), tonumber(n) } end
			end
			Breathe()
		end
		before, group, pool, gates = b, g, o, asks
	end
	stood = Gates()
	-- what is in the log
	for id, e in pairs(Q.log) do
		local q = Q.Get(id)
		if q and not db.qHide[id] then
			if e.ready then
				for _, w in ipairs(q.to) do
					for _, p in ipairs(Q.PlacesOf(w[1], w[2])) do Mark(zones, p[1], "hand", p[2], p[3], 0.008, { id = id, who = Q.NameOf(w[1], w[2]), inside = p[4] }) end
				end
			elseif not e.failed then
				for j, part in ipairs(Q.Parts(id)) do
					local o = part.obj
					if o and not part.ok then
						-- The mark: swords where something is to be killed, also for a thing it drops; a bag where a thing is
						-- picked up or bought; a gear for the rest. A creature that only counts once something is done to it
						-- (the quest words it its own way: "Peons Awoken") is not for killing: a gear.
						local how = o.kind
						if how == "c" and o.text and o.text ~= "" then
							local words = o.text:lower()
							if not (words:find("slain") or words:find("kill") or words:find("destroy") or words:find("defeat") or words:find("dead")) then how = "use" end
						end
						local function Go(kind, n, chance)
							local job = (o.kind == "i" and kind == "c") and "c" or how
							for _, p in ipairs(Q.PlacesOf(kind, n)) do
								Mark(zones, p[1], "todo", p[2], p[3], 0.006, { id = id, part = j, who = Q.NameOf(kind, n), inside = p[4], chance = chance, sold = kind == "v", job = job })
							end
						end
						if o.kind == "c" then
							Go("c", o.n) Want(wants, "c", o.n, id, j)
							for _, n in ipairs(D.credit[o.n] or {}) do Go("c", n) Want(wants, "c", n, id, j) end
						elseif o.kind == "g" then
							Go("g", o.n) Want(wants, "name", Q.NameOf("g", o.n), id, j)
						elseif o.kind == "i" then
							Want(wants, "i", o.n, id, j)
							local s = Q.SourcesOf(o.n)
							-- (creatures that hardly ever have it are not worth the walk when others often do)
							local best = 0
							for _, f in ipairs(s) do if f[1] ~= "v" then best = max(best, f[3]) end end
							for _, f in ipairs(s) do
								if f[1] ~= "i" and f[3] >= best / 5 then
									Go(f[1], f[2], f[3])
									if f[1] == "c" then Want(wants, "c", f[2], id, j, f[3]) elseif f[1] == "g" then Want(wants, "name", Q.NameOf("g", f[2]), id, j, f[3]) end
								end
							end
						elseif o.kind == "e" then
							for _, p in ipairs(o.places) do Mark(zones, p[1], "todo", p[2], p[3], 0.006, { id = id, part = j, inside = p[4] }) end
						end
					end
				end
				if #e.parts == 0 and q.objs[1] and q.objs[1].places then
					for _, p in ipairs(q.objs[1].places) do Mark(zones, p[1], "todo", p[2], p[3], 0.006, { id = id, inside = p[4] }) end
				end
			end
		end
		Breathe()
	end
	-- what can be taken (once the server has told which quests are done)
	for id in pairs(Q.told and D.quest or {}) do
		if not over[id] and not db.qHide[id] and (db.qLow or not small[id]) and Q.CanTake(id) then
			local q = Q.Get(id)
			local low = TooLow(q)
			if low then small[id] = true end
			if db.qLow or not low then
				for _, w in ipairs(q.from) do
					local side = SideOf(w[1], w[2])
					if w[1] ~= "i" and (side == "" or side == me.side) then
						for _, p in ipairs(Q.PlacesOf(w[1], w[2])) do Mark(zones, p[1], "take", p[2], p[3], 0.008, { id = id, who = Q.NameOf(w[1], w[2]), inside = p[4] }) end
					end
				end
			end
		end
		Breathe()
	end
	-- (drawn in this order: dots under the marks of quests to take, those to hand in on top)
	local rank = { todo = 1, take = 2, hand = 3 }
	for _, list in pairs(zones) do table.sort(list, function(a, b) return rank[a.kind] < rank[b.kind] end) end
	Q.zones, Q.wants = zones, wants
end

if debugprofilestart then debugprofilestart() end          -- (the stopwatch runs)
local clock = CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self)
	if not worker then
		if not again then self:Hide() return end
		again = nil
		reps = nil
		ReadMe()
		worker = coroutine.create(Work)
	end
	-- (without the game's stopwatch: one step in each frame)
	local Clock = debugprofilestop or function() return 0 end
	local from = Clock()
	repeat
		local ok, err = coroutine.resume(worker)
		if not ok then worker = nil geterrorhandler()(err) return end
	until coroutine.status(worker) == "dead" or not debugprofilestop or Clock() - from > 4
	if coroutine.status(worker) == "dead" then
		worker = nil
		Q.ready = true
		if SM.Arrow then SM.Arrow.Reindex() SM.TrackerSoon() end
		if SM.FinderSoon then SM.FinderSoon() end
		Q.WorldPins()
		Q.MiniPins()
	end
end)
function Q.Again(anyway)
	-- (the tracker and the arrow need the marks too)
	local db = SM.DB()
	if not (anyway or db.quests or db.qTrack or db.qArrow) then return end
	again = true
	clock:Show()
end

-- ------------------------------------------------------------------------------------------------
-- what a mark says
-- ------------------------------------------------------------------------------------------------
local HOW = { d = "daily", w = "weekly", m = "monthly", r = "repeatable" }
local KIND = { [1] = "group", [41] = "PvP", [62] = "raid", [81] = "dungeon", [85] = "heroic", [88] = "raid", [89] = "raid" }
function Q.Title(id)
	local q, e = Q.Get(id), Q.log[id]
	if not q then return e and e.title or "?" end
	local level = LevelOf(q)
	local c = GetQuestDifficultyColor(level)
	local more = {}
	if HOW[q.how] then more[#more + 1] = HOW[q.how] end
	if KIND[q.rest.t or 0] then more[#more + 1] = KIND[q.rest.t] .. (q.rest.g and " of " .. q.rest.g or "") end
	return ("|cff%02x%02x%02x[%d] %s|r"):format(c.r * 255, c.g * 255, c.b * 255, level, q.title) .. (#more > 0 and GREY .. "  " .. table.concat(more, ", ") .. "|r" or "")
end

local function Tell(tip, m)
	local who, lastQuest
	local told = {}
	for i, e in ipairs(m) do
		if i > 14 and m.kind == "todo" then tip:AddLine(GREY .. "and " .. (#m - 14) .. " more|r") break end
		if m.kind == "todo" then
			if lastQuest ~= e.id then tip:AddLine(Q.Title(e.id)) lastQuest = e.id end
			local part = Q.log[e.id] and Q.log[e.id].parts[e.part]
			if part and part.text and (i == 1 or m[i - 1].part ~= e.part or m[i - 1].id ~= e.id) then tip:AddLine("  " .. part.text, 1, 1, 1) end
			if e.who then tip:AddLine("    " .. GREY .. e.who .. (e.sold and ", sells it" or e.chance and e.chance < 100 and ", " .. e.chance .. "%" or "") .. "|r") end
		else
			if who ~= e.who then who = e.who tip:AddLine(e.who, 1, 0.82, 0) end
			-- (of some the server offers one a day, and does not say which: told once)
			local q = Q.Get(e.id)
			local one = m.kind == "take" and q and q.rest.P
			if one then
				if not told[one] then
					told[one] = true
					local n = 0
					for _, other in ipairs(m) do local x = Q.Get(other.id) if x and x.rest.P == one then n = n + 1 end end
					tip:AddLine("  " .. Q.Title(e.id) .. (n > 1 and GREY .. "  or one of " .. (n - 1) .. " others|r" or ""))
				end
			else tip:AddLine("  " .. Q.Title(e.id) .. (m.kind == "hand" and "  |cff40ff40done|r" or "")) end
		end
		if e.inside then tip:AddLine("    inside: " .. e.inside, 0.6, 0.8, 1) end
	end
end

-- take a quest, hand one in, a daily, something handed in again and again: the yellow and the blue ! and ? of the game's own
-- sheet of minimap marks (256 by 64). Far below your level: its icon for trivial quests
local SHEET = [[Interface\Minimap\ObjectIcons]]
local ICON = {
	take = { SHEET, 33.5 / 256, 63.5 / 256, 33 / 64, 63 / 64 },
	hand = { SHEET, 67.25 / 256, 95.75 / 256, 33.75 / 64, 62.25 / 64 },
	daily = { SHEET, 97.5 / 256, 127.5 / 256, 33 / 64, 63 / 64 },
	again = { SHEET, 131.25 / 256, 159.75 / 256, 33.75 / 64, 62.25 / 64 },
	low = { [[Interface\Minimap\Tracking\TrivialQuests]], 2 / 32, 1, 1 / 32, 31 / 32 },
}
-- (the game's own: the sword the mouse turns into over an enemy; the bag of its merchants; its gear)
local JOB = { c = { [[Interface\Cursor\Attack]], 0, 1, 0, 1 }, i = { [[Interface\Cursor\Buy]], 2 / 32, 29 / 32, 0, 27 / 32,
	-- (the bag the mouse turns into over a merchant, without the corner all such pointers have at the top left: drawn in
	-- pieces that go down around it. Each: from, to (rows of the picture, 32 high) and its left edge)
	cut = { { 0, 2, 13 }, { 2, 4, 11 }, { 4, 6, 9 }, { 6, 8, 7 }, { 8, 11, 6.5 }, { 11, 27, 4.5 } } } }
local GEAR = { [[Interface\Cursor\Interact]], 3.5 / 32, 28.5 / 32, 3.5 / 32, 28.5 / 32,
	cut = { { 3.5, 6, 10 }, { 6, 8, 7.4 }, { 8, 12, 5.5 }, { 12, 28.5, 3.5 } } }
Q.ICON, Q.JOB, Q.GEAR = ICON, JOB, GEAR
-- an icon on a frame that has a picture (f.tex): { picture, left, right, top, bottom, color, cut = }
function SM.Paint(f, i, wide, shade)
	-- (already just so. shade: darker by so much)
	shade = shade or 1
	if f.painted == i and f.wide == wide and f.shade == shade then return end
	f.painted, f.wide, f.shade = i, wide, shade
	local k = i[6]
	local r, g, b = (k and k.r or 1) * shade, (k and k.g or 1) * shade, (k and k.b or 1) * shade
	local a, z, top, foot = i[2] or 0, i[3] or 1, i[4] or 0, i[5] or 1
	f:SetWidth(wide) f:SetHeight(wide)
	local n = i.cut and #i.cut or 0
	if n == 0 then
		f.tex:SetTexture(i[1])
		f.tex:SetTexCoord(a, z, top, foot)
		f.tex:SetVertexColor(r, g, b)
		f.tex:Show()
	else
		f.tex:Hide()
		f.cuts = f.cuts or {}
		for j, c in ipairs(i.cut) do
			local t = f.cuts[j]
			if not t then t = f:CreateTexture(nil, "OVERLAY") f.cuts[j] = t end
			local y1, y2, x = c[1] / 32, c[2] / 32, c[3] / 32
			t:SetTexture(i[1])
			t:SetTexCoord(x, z, y1, y2)
			t:SetVertexColor(r, g, b)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", f, "TOPLEFT", (x - a) / (z - a) * wide, -(y1 - top) / (foot - top) * wide)
			t:SetWidth((z - x) / (z - a) * wide) t:SetHeight((y2 - y1) / (foot - top) * wide)
			t:Show()
		end
	end
	for j = n + 1, f.cuts and #f.cuts or 0 do f.cuts[j]:Hide() end
end
-- the icon of a mark: of several quests at one place, the one that matters most: an ordinary quest, then a daily, then what is
-- handed in again and again, then those far below you
function Q.IconOf(m)
	local best = 0
	for _, e in ipairs(m) do
		local q = Q.Get(e.id)
		local how = q and q.how or ""
		local n
		if m.kind == "hand" then n = how == "" and 4 or 2
		else n = (how == "d" or how == "w" or how == "m") and 3 or how == "r" and 2 or q and TooLow(q) and 1 or 4 end
		if n > best then best = n end
	end
	if m.kind == "hand" then return best == 4 and ICON.hand or ICON.again end
	return best == 4 and ICON.take or best == 3 and ICON.daily or best == 2 and ICON.again or ICON.low
end
local function Dress(p, m, size)
	p.mark = m
	local scale = SM.Size(m.kind == "todo" and "todo" or "quest")
	p.scale, size = scale, size * scale
	if m.kind == "todo" then
		local job = JOB[m[1].job or ""] or GEAR
		SM.Paint(p, job, size * 0.9)
	else
		SM.Paint(p, Q.IconOf(m), size)
	end
end

-- ------------------------------------------------------------------------------------------------
-- on the world map
-- ------------------------------------------------------------------------------------------------
local pins, used = {}, 0
Q.pins = pins
local function Pin(n, parent)
	local p = pins[n]
	if p then return p end
	p = CreateFrame("Button", nil, parent)
	p.shaggyPin = true
	p:SetFrameLevel(parent:GetFrameLevel() + 5)
	p.tex = p:CreateTexture(nil, "OVERLAY")
	p.tex:SetAllPoints()
	p:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	p:SetScript("OnEnter", function(self)
		if not self.mark then return end
		local t = SM.Tip()
		t:SetOwner(self, "ANCHOR_RIGHT")
		t:ClearLines()
		Tell(t, self.mark)
		t:AddLine(GREY .. "Click: the arrow. Right-click: hide|r")
		t:Show()
	end)
	p:SetScript("OnLeave", function() SM.Tip():Hide() end)
	p:SetScript("OnClick", function(self, mouse)
		if mouse == "RightButton" and self.mark then
			for _, e in ipairs(self.mark) do SM.DB().qHide[e.id] = true end
			SM.Print("hidden: " .. Q.Title(self.mark[1].id) .. (#self.mark > 1 and " and the others there" or "") .. ". The settings bring hidden quests back.")
			SM.Tip():Hide()
			Q.Again()
		elseif self.mark and SM.Arrow then
			-- the arrow to just this place
			local m = self.mark
			local part = m.kind == "todo" and Q.log[m[1].id] and Q.log[m[1].id].parts[m[1].part or 0]
			local job = m.kind == "todo" and (JOB[m[1].job or ""] or GEAR) or Q.IconOf(m)
			SM.Arrow.Follow({ SM.MapZone(), m.x, m.y, Q.Get(m[1].id).title, text = part and part.text or m[1].who, icon = job })
		end
	end)
	pins[n] = p
	return p
end

function Q.WorldPins()
	local map = rawget(_G, "WorldMapDetailFrame")
	if not map then return end
	local db, n = SM.DB(), 0
	local list = db.quests and db.qWorld and map:IsVisible() and Q.zones[SM.MapZone() or ""]
	if list then
		local parent = rawget(_G, "WorldMapButton") or map
		local w, h = map:GetWidth(), map:GetHeight()
		for _, m in ipairs(list) do
			if m.kind ~= "todo" or db.qTodo then
				n = n + 1
				local p = Pin(n, parent)
				Dress(p, m, 18 * SM.PinScale())
				p:SetFrameLevel(parent:GetFrameLevel() + (m.kind == "todo" and 5 or m.kind == "take" and 6 or 7))
				p:ClearAllPoints()
				p:SetPoint("CENTER", map, "TOPLEFT", m.x * w, -m.y * h)
				p:Show()
			end
		end
	end
	for i = n + 1, used do pins[i]:Hide() end
	used = n
	return n
end

-- ------------------------------------------------------------------------------------------------
-- on the minimap
-- ------------------------------------------------------------------------------------------------
local mini, miniUsed = {}, 0
function Q.MiniPins()
	local db, n = SM.DB(), 0
	local zone = GetRealZoneText()
	local info, list = SM.data.zones[zone or ""], Q.zones[zone or ""]
	if db.quests and db.qMini and info and list and SM.MapZone() == zone then
		local px, py = GetPlayerMapPosition("player")
		if px > 0 or py > 0 then
			local radius = SM.Across() / 2
			local turn = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or nil
			local c, s = turn and cos(turn) or 1, turn and sin(turn) or 0
			local half = Minimap:GetWidth() / 2
			for _, m in ipairs(list) do
				-- (where to do a quest: with "Where to do my quests". The "!" and "?": only with their own tick)
				if (m.kind == "todo" and db.qTodo) or (m.kind ~= "todo" and db.qMiniBang) then
					local east, north = (m.x - px) * info[4], (py - m.y) * info[5]
					if east * east + north * north < (radius * 0.94) ^ 2 then
						if turn then east, north = east * c + north * s, north * c - east * s end
						n = n + 1
						local p = mini[n]
						if not p then
							p = CreateFrame("Frame", nil, Minimap)
							p.tex = p:CreateTexture(nil, "OVERLAY")
							p.tex:SetAllPoints()
							p:EnableMouse(true)
							p:SetScript("OnEnter", function(self)
								GameTooltip:SetOwner(self, "ANCHOR_LEFT")
								GameTooltip:ClearLines()
								Tell(GameTooltip, self.mark)
								GameTooltip:Show()
							end)
							p:SetScript("OnLeave", function() GameTooltip:Hide() end)
							mini[n] = p
						end
						if p.mark ~= m or p.scale ~= SM.Size(m.kind == "todo" and "todo" or "quest") then Dress(p, m, 14) end
						p:SetFrameLevel(Minimap:GetFrameLevel() + (m.kind == "todo" and 3 or 4))
						p:ClearAllPoints()
						p:SetPoint("CENTER", Minimap, "CENTER", east / radius * half, north / radius * half)
						p.mx, p.my, p.gone = m.x, m.y, nil
						p:Show()
					end
				end
			end
		end
	end
	for i = n + 1, miniUsed do mini[i]:Hide() mini[i].mark = nil end
	miniUsed = n
	SM.Moves("quests", mini, n)
	return n
end

-- ------------------------------------------------------------------------------------------------
-- tooltips: which of your quests want this
-- ------------------------------------------------------------------------------------------------
-- whom or what one part of a quest is about, and where it comes from: fn("c" a creature, "i" a thing or "name" an object's name, which, chance)
function Q.Wanted(kind, n, fn)
	if kind == "c" then
		fn("c", n)
		for _, other in ipairs(D.credit[n] or {}) do fn("c", other) end
	elseif kind == "g" then fn("name", Q.NameOf("g", n))
	elseif kind == "i" then
		fn("i", n)
		local s, best = Q.SourcesOf(n), 0
		for _, f in ipairs(s) do if f[1] ~= "v" then best = max(best, f[3]) end end
		for _, f in ipairs(s) do
			if f[3] >= best / 5 then
				if f[1] == "c" then fn("c", f[2], f[3]) elseif f[1] == "g" then fn("name", Q.NameOf("g", f[2]), f[3]) end
			end
		end
	end
end

local function Far(have, need) return (have >= need and "|cff40ff40" or "|cffffffff") .. have .. "/" .. need .. "|r" end
-- The game writes the quests of some things and creatures into the tooltip itself ("Egg Hunt", " - Silithid Egg: 7/12"). What stands
-- there already is not said again: the game's own line for this part of a quest, and whether it is the last of the tooltip
local function Plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Bare(s) return (s:gsub("%s*:%s*%d+%s*/%s*%d+%s*$", "")) end
local function Theirs(tip, title, text)
	local name = tip:GetName()
	if not name or not title or not text or text == "" then return end
	local under
	for i = 2, tip:NumLines() or 0 do
		local line = rawget(_G, name .. "TextLeft" .. i)
		local s = line and line:GetText()
		if s then
			s = Plain(s)
			if s == title then under = true
			elseif under then
				local part = s:match("^%s*%-%s*(.-)%s*$")
				if not part then under = nil
				elseif Bare(part) == Bare(text) then return line, i == tip:NumLines() end
			end
		end
	end
end
-- kind and n: what the tooltip is about, as in Q.wants. Yours first, then what only others in the party need (Share.lua)
local function Say(tip, kind, n)
	local db, P = SM.DB(), SM.P
	if not db.quests or not db.qTips then return end
	local shown, any = {}, nil
	local party = P and db.qParty
	local function One(id, part, key, chance)
		local e, q = Q.log[id], Q.Get(id)
		local mark = id .. (key or "/" .. (part or 0))
		if shown[mark] then return end
		shown[mark] = true
		any = true
		local odds = chance and chance < 100 and GREY .. "   " .. chance .. "%|r" or ""
		local mine = e and part and e.parts[part]
		local on = party and key and P.On(id, key) or {}
		local mute = party and mine and P.Mute(id) or {}
		local head = id .. "head"
		local line, last = Theirs(tip, e and e.title, mine and mine.text)
		if line then
			if odds ~= "" then line:SetText(line:GetText() .. odds) end
			if #on == 0 and #mute == 0 then return end
			-- (the others who need it, under the game's line, or by the name of the thing when something stands between)
			if not last then tip:AddLine("  " .. Bare(mine.text), 0.8, 0.8, 0.8) end
			for _, o in ipairs(on) do tip:AddLine("    " .. P.Colored(o[1]) .. "  " .. Far(o[2], o[3]), 1, 1, 1) end
			for _, name in ipairs(mute) do tip:AddLine("    " .. P.Colored(name) .. "  " .. GREY .. "on this quest|r", 1, 1, 1) end
			return
		end
		if not shown[head] then shown[head] = true tip:AddLine(e and e.title or q and q.title or "?", 1, 0.82, 0) end
		if #on == 0 and #mute == 0 then
			tip:AddLine("  " .. (mine and mine.text or "") .. odds, 1, 1, 1)
			return
		end
		-- with others on it: what is wanted, then each by name
		local what, have, need = (mine and mine.text or ""):match("^(.-)%s*:%s*(%d+)/(%d+)%s*$")
		if not what then what = mine and mine.text or Q.NameOf(key:sub(1, 1), tonumber(key:sub(2))) end
		tip:AddLine("  " .. what .. odds, 0.8, 0.8, 0.8)
		if mine then
			tip:AddLine("    " .. P.Colored(UnitName("player")) .. "  " .. (have and Far(tonumber(have), tonumber(need)) or mine.ok and "|cff40ff40done|r" or "not yet"), 1, 1, 1)
		end
		for _, o in ipairs(on) do tip:AddLine("    " .. P.Colored(o[1]) .. "  " .. Far(o[2], o[3]), 1, 1, 1) end
		for _, name in ipairs(mute) do tip:AddLine("    " .. P.Colored(name) .. "  " .. GREY .. "on this quest|r", 1, 1, 1) end
	end
	for _, w in ipairs(Q.wants[kind][n] or {}) do
		local e = Q.log[w.id]
		local part = e and e.parts[w.part]
		if part and not part.ok then
			local o = Q.Parts(w.id)[w.part].obj
			One(w.id, w.part, o and o.n and o.kind .. o.n, w.chance)
		end
	end
	for _, w in ipairs(party and P.wants[kind][n] or {}) do
		-- (yours may be done already: then it says so)
		local mine
		for j, p in ipairs(Q.Parts(w.id)) do if p.obj and p.obj.n and p.obj.kind .. p.obj.n == w.key then mine = j end end
		One(w.id, mine, w.key, w.chance)
	end
	if any then tip:Show() end
	return any
end
local function OnUnit(tip)
	local _, unit = tip:GetUnit()
	local guid = unit and not UnitIsPlayer(unit) and UnitGUID(unit)
	local kind = guid and guid:sub(3, 5)
	if kind == "F13" or kind == "F15" or kind == "F53" then Say(tip, "c", tonumber(guid:sub(8, 12), 16) or 0) end
end
local function OnItem(tip)
	if tip.shaggyQuest then return end
	local _, link = tip:GetItem()
	local id = link and tonumber(link:match("item:(%d+)"))
	if id then tip.shaggyQuest = true Say(tip, "i", id) end
end
GameTooltip:HookScript("OnTooltipSetUnit", function(tip) pcall(OnUnit, tip) end)
GameTooltip:HookScript("OnTooltipSetItem", function(tip) pcall(OnItem, tip) end)
GameTooltip:HookScript("OnTooltipCleared", function(tip) tip.shaggyQuest, tip.shaggyThing = nil, nil end)
-- (an object in the world has only its name in the tooltip)
GameTooltip:HookScript("OnShow", function(tip)
	if tip.shaggyThing or tip:GetUnit() or tip:GetItem() or not tip:IsOwned(UIParent) then return end
	local line = rawget(_G, "GameTooltipTextLeft1")
	local name = line and line:GetText()
	-- (marked first: showing the lines calls this again)
	if name and (Q.wants.name[name] or SM.P and SM.P.wants.name[name]) then tip.shaggyThing = true Say(tip, "name", name) end
end)

-- ------------------------------------------------------------------------------------------------
-- when to look again
-- ------------------------------------------------------------------------------------------------
local ev, due = CreateFrame("Frame"), nil
local function Soon(what, wait) due = due or {} due[what] = wait end
for _, e in ipairs({ "PLAYER_LOGIN", "QUEST_LOG_UPDATE", "QUEST_QUERY_COMPLETE", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "UPDATE_FACTION",
	"CALENDAR_UPDATE_EVENT_LIST", "WORLD_MAP_UPDATE", "ZONE_CHANGED_NEW_AREA" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, event)
	if event == "WORLD_MAP_UPDATE" then Q.WorldPins() return end
	if event == "PLAYER_LOGIN" then
		Soon("ask", 6) Soon("log", 2) Soon("days", 5)
	elseif event == "QUEST_LOG_UPDATE" then
		if not reading then Soon("log", 0.5) end
	elseif event == "QUEST_QUERY_COMPLETE" then
		local t = GetQuestsCompleted()
		if type(t) == "table" then
			for id in pairs(t) do Q.done[id] = true end
			Q.told = true
			Soon("work", 0.3)
		end
	elseif event == "CALENDAR_UPDATE_EVENT_LIST" then Soon("days", 1)
	elseif event == "ZONE_CHANGED_NEW_AREA" then Q.MiniPins()
	elseif event == "UPDATE_FACTION" or event == "SKILL_LINES_CHANGED" then Soon("stand", 4)
	else Soon("work", event == "PLAYER_LEVEL_UP" and 1 or 4) end
end)
local wait, busyLog = 0, nil
ev:SetScript("OnUpdate", function(_, e)
	wait = wait + e
	if wait < 0.1 then return end
	local passed = wait
	wait = 0
	if due then
		local now = {}
		for what, left in pairs(due) do
			left = left - passed
			if left <= 0 then now[what] = true due[what] = nil else due[what] = left end
		end
		if not next(due) then due = nil end
		if now.ask then if QueryQuestsCompleted then QueryQuestsCompleted() end if OpenCalendar then OpenCalendar() end end
		if now.days then
			local ok, other = pcall(ReadHolidays)
			if ok and other then now.work = true end
			-- (some begin or end in the middle of a day)
			Soon("days", 600)
		end
		if now.log then
			-- (only when something in it has changed: the event comes for many other reasons)
			ReadLog()
			local sum = {}
			for id, q in pairs(Q.log) do
				local n = 0
				for _, p in ipairs(q.parts) do n = n * 2 + (p.ok and 1 or 0) end
				sum[#sum + 1] = id .. ":" .. (q.ready and "r" or "") .. n .. ":" .. q.order
			end
			table.sort(sum)
			sum = table.concat(sum, ",")
			if sum ~= busyLog then busyLog = sum now.work = true end
		end
		-- (reputation comes with every kill: looked at again only when it opens or shuts a quest)
		if now.stand and not now.work then
			ReadMe()
			reps = nil
			if not gates or Gates() ~= stood then now.work = true end
		end
		if now.work then Q.Again() end
	end
	if SM.Moved("quests") then Q.MiniPins() end
end)
-- a quest handed in: known by its title, until the log no longer has it
hooksecurefunc("GetQuestReward", function() Q.handing = GetTitleText() Soon("log", 1) end)
