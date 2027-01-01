--[[
	ShaggyAnalytics: what a run of a dungeon is made of (Events.lua begins and ends it).
	  Events    every event of the kinds ticked under Options, as short lines: when, what, who, on whom, spell, how much
	  Fights    for each pull: who did how much damage and healing, and took how much, in all and for every five seconds; who died
	and the page "Graph" that draws the fights.
	In a run (ShaggyAnalyticsDB.runs, on this computer only, never sent): names and npc (who is number 7), spells, class,
	fights = { { at, long, name, boss, who = { [player] = { d, h, t, dc, hc, tc } }, deaths, ev }, ... }. ev: the lines, some hundred
	of them in one text, which costs far less room than a table each.
]]
local SA = ShaggyAnalytics
if not (SA and SA.Kit) then return end
local K, F = SA.Kit, {}
SA.Fights = F
local floor, ceil, max, min, band = math.floor, math.ceil, math.max, math.min, bit.band
local PIECE, MOST, ALL, STEP = 300, 60000, 8000000, 5     -- lines in one text, lines of one run, letters of all runs, seconds in one point of the graph

F.KINDS = {
	{ "casts", "Casts", true, "What creatures and your group cast, and when." },
	{ "damage", "Damage", true, "Every hit: who, on whom, with what, how much." },
	{ "misses", "Misses", true, "Dodged, parried, missed, resisted, immune." },
	{ "heals", "Healing", true, "Every heal, and how much of it was too much." },
	{ "auras", "Buffs and debuffs", true, "Each one that begins or ends. These take the most room." },
	{ "stops", "Interrupts and dispels", true, "Who stopped or took off what." },
	{ "power", "Mana, rage and energy gained", false, "Every gain. Many of them, and seldom of use." },
	{ "loot", "Loot", true, "What you and your group picked up." },
	{ "file", "The game's combat log file", false, "Also lets the game write Logs\\WoWCombatLog.txt during a run, for sites that read it. That file only ever grows: the game adds to it, and an addon cannot empty it. Delete it yourself now and then." },
}
function F.Rec()
	local d = ShaggyAnalyticsDB
	d.rec = type(d.rec) == "table" and d.rec or {}
	for _, k in ipairs(F.KINDS) do if d.rec[k[1]] == nil then d.rec[k[1]] = k[3] end end
	return d.rec
end

local BOSS = {}
for id in ([[639 643 644 645 646 647 1663 1666 1696 1716 1717 1763 1853 2748 3653 3654 3669 3670 3671 3673 3674 3886 3887 3914 3927 3974 3975 3977 3983 4274 4275 4278 4279 4420 4421
	4422 4424 4428 4542 4543 4829 4830 4831 4832 4854 4887 5709 5710 5719 5720 5721 5722 5775 6168 6229 6235 6243 6487 6906 6910 7079 7206 7228 7267 7271 7272 7273 7275 7291
	7355 7357 7358 7361 7795 7796 7800 8127 8443 8567 8580 8983 9016 9017 9018 9019 9024 9025 9033 9035 9041 9056 9156 9196 9236 9237 9319 9499 9502 9537 9543 9568 9736 9816
	9938 10096 10184 10220 10264 10268 10363 10429 10430 10432 10433 10435 10436 10437 10438 10439 10440 10502 10503 10504 10505 10506 10507 10508 10516 10558 10584 10596
	10808 10811 10813 10901 10997 11032 11261 11380 11382 11486 11487 11488 11489 11490 11492 11496 11501 11502 11517 11518 11519 11520 11583 11622 11981 11982 11983 11988
	12017 12018 12056 12057 12098 12118 12201 12203 12225 12236 12258 12259 12264 12435 12902 13020 13280 13282 13596 13601 14020 14321 14322 14323 14324 14325 14326 14327
	14507 14509 14510 14515 14517 14601 14834 15083 15114 15263 15275 15299 15339 15340 15341 15348 15369 15370 15509 15510 15516 15517 15544 15687 15688 15689 15690 15691
	15727 15928 15931 15932 15936 15952 15953 15954 15956 15989 15990 16011 16028 16060 16061 16152 16457 16524 16807 16808 16809 16812 17225 17257 17306 17308 17377 17380
	17381 17537 17767 17770 17796 17797 17798 17808 17826 17842 17848 17862 17879 17880 17881 17882 17888 17941 17942 17968 17975 17976 17977 17978 17980 17991 18096 18105
	18341 18343 18344 18371 18373 18472 18473 18667 18708 18731 18732 18805 18831 19044 19219 19220 19221 19514 19516 19622 20870 20885 20886 20912 20923 21212 21213 21214
	21215 21216 21217 22520 22841 22871 22887 22898 22917 22930 22947 22948 23035 23420 23426 23574 23576 23577 23578 23863 23953 23954 24201 24239 24560 24664 24723 24744
	24882 24892 25038 25165 25315 25840 26529 26530 26532 26533 26630 26631 26632 26668 26687 26693 26723 26731 26763 26794 26796 26861 27447 27483 27654 27655 27656 27975
	27977 27978 28546 28586 28587 28684 28859 28860 28921 28923 29120 29304 29305 29306 29308 29309 29310 29311 29315 29316 29573 29932 30258 30449 30451 30452 31125 31134
	32871 32930 33113 33118 33186 33271 33288 33293 33432 33515 33993 34496 34564 34780 34797 35013 35451 36476 36494 36497 36502 36597 36612 36626 36627 36658 36678 36853
	36855 37813 37955 37970 38112 38113 38433 39746 39747 39751 39863]]):gmatch("%d+") do BOSS[tonumber(id)] = true end

local run, fight, holder                  -- what is written now; the lines go to the holder (the last fight, or the run before its first)
local since, base = 0, 0
local piece, n, lines = {}, 0, 0
local nameAt, foes, owner, hit = {}, {}, {}, {}
local scanned = 0
local function Clock(now) return base + now - since end

local function Flush()
	if n > 0 and holder then
		local text = table.concat(piece, "\n", 1, n)
		holder.ev = holder.ev or {}
		holder.ev[#holder.ev + 1] = text
		run.size = (run.size or 0) + #text
	end
	n = 0
end
-- vital: what the bosses do, who dies. It has more room than the rest, so that a long raid keeps it to the end
local function Put(now, kind, words, vital)
	if lines >= (vital and MOST * 3 or MOST) then run.full = true return end
	n, lines = n + 1, lines + 1
	piece[n] = ("%.1f,%s,%s"):format(Clock(now), kind, words or "")
	if n >= PIECE then Flush() end
end

-- the group, and whose pet or mount is whose -----------------------------------------------------------------------------
local units = {}
local function Scan(now)
	scanned = now
	wipe(units)
	units[1] = "player"
	for k = 1, GetNumRaidMembers() do units[#units + 1] = "raid" .. k end
	if #units == 1 then for k = 1, GetNumPartyMembers() do units[#units + 1] = "party" .. k end end
	for _, u in ipairs(units) do
		local name = UnitName(u)
		if name then
			if run then run.class[name] = select(2, UnitClass(u)) end
			for _, p in ipairs(u == "player" and { "pet", "vehicle" } or { u:gsub("^(%a+)(%d+)$", "%1pet%2"), nil }) do
				local g = UnitGUID(p)
				if g then owner[g] = name end
			end
		end
	end
end
-- is anybody of the group fighting?
function F.Fighting()
	if #units == 0 then Scan(GetTime()) end
	for _, u in ipairs(units) do if UnitAffectingCombat(u) then return true end end
	return false
end
-- the player of the group behind it, or nil
local function Ours(now, guid, name, flags)
	if not guid or not flags then return nil end
	if owner[guid] then return owner[guid] end
	if band(flags, 0x400) ~= 0 then return band(flags, 7) ~= 0 and name or nil end
	if band(flags, 0x100) ~= 0 and band(flags, 0x40) == 0 then
		if now - scanned > 1 then Scan(now) end
		return owner[guid]
	end
end
local function Npc(guid) local k = guid and guid:sub(3, 5) if k == "F13" or k == "F15" then return tonumber(guid:sub(7, 12), 16) end end
-- its number in the run. Players of others are no names here
local function Who(guid, name, flags)
	local id = Npc(guid)
	if not name then return "" end
	flags = flags or 0
	if not id and band(flags, 0x400) ~= 0 and band(flags, 7) == 0 then name = "another player" end
	local key = name .. (id or "")
	local k = nameAt[key]
	if not k then
		k = #run.names + 1
		run.names[k], run.npc[k], nameAt[key] = name, id or 0, k
	end
	return k
end
local function Spell(id, name) if type(id) == "number" and name and not run.spells[id] then run.spells[id] = name end return id end

-- fights -----------------------------------------------------------------------------------------------------------------
local function Person(name)
	local p = fight.who[name]
	if not p then p = { d = 0, h = 0, t = 0, dc = {}, hc = {}, tc = {} } fight.who[name] = p end
	return p
end
local function Add(now, name, what, amount)
	if not fight or amount <= 0 then return end
	local p, k = Person(name), floor((Clock(now) - fight.at) / STEP) + 1
	p[what] = p[what] + amount
	local c = p[what .. "c"]
	c[k] = (c[k] or 0) + amount
end
-- A player of the group fell. A hunter who feigns death looks the same to the combat log: so a moment later it is looked at
-- whether that one is really dead.
local waiting = {}
local function Dead(name)
	for _, u in ipairs(units) do
		if UnitName(u) == name then return UnitIsDeadOrGhost(u) and not (UnitIsFeignDeath and UnitIsFeignDeath(u)) end
	end
	return true
end
function F.Look(now)
	for k = #waiting, 1, -1 do
		local w = waiting[k]
		if now - w.now >= 0.4 then
			tremove(waiting, k)
			if run and Dead(w.on) then
				Put(w.now, "dies", "," .. w.who, true)
				if w.fight then w.fight.deaths[#w.fight.deaths + 1] = w end
				w.now, w.on, w.who, w.fight = nil, nil, nil, nil
			end
		end
	end
end
-- the bosses of the fight that is written now: met (true while alive, false once dead), how many are alive, and when
-- the last one of them died
local bosses = { met = {}, alive = 0 }
function F.Open(now)
	if fight or not run then return end
	bosses.met, bosses.alive, bosses.deadAt = {}, 0, nil
	Flush()
	fight = { at = floor(Clock(now) * 10 + 0.5) / 10, long = 0, who = {}, deaths = {} }
	run.fights[#run.fights + 1] = fight
	holder = fight
	wipe(foes) wipe(hit)
	Scan(now)
	Put(now, "pull", nil, true)
end
function F.Close(now)
	if not fight then return end
	Put(now, "end", nil, true)
	fight.long = max(1, floor((Clock(now) - fight.at) * 10 + 0.5) / 10)
	local best
	for _, f in pairs(foes) do if not best or (f.boss and not best.boss) or (f.boss == best.boss and f.n > best.n) then best = f end end
	fight.name, fight.boss = best and best.name or "Nothing hit", best and best.boss or nil
	local over = fight
	fight = nil
	Flush()
	-- the trash of a raid: its graph and timers are kept, its single events are not (they would take the room of the bosses)
	if run.raid and not over.boss and over.ev then
		local size = 0
		for _, t in ipairs(over.ev) do size = size + #t end
		run.size, over.ev = max(0, (run.size or 0) - size), nil
		lines = max(0, lines - floor(size / 24))
	end
end
function F.InFight() return fight ~= nil end

-- A group that goes from one boss to the next without ever leaving combat would have them all in one fight, and every
-- "first after the pull" would be wrong. So a boss makes a fight of his own: it begins as he and one of the group first
-- hit each other (if the fight so far was trash, or the boss before him is dead), and when he is dead and the group
-- fights on, what follows is a fight of its own again. Bosses that fight together stay in one fight.
-- True when a new fight has begun.
local function Engaged(now, what, sg, sn, sf, dg, dn, df)
	local tail = what:sub(-7)
	if tail ~= "_DAMAGE" and tail ~= "_MISSED" then return nil end
	local a, b = Npc(sg), Npc(dg)
	if a and band(sf, 0x100) == 0 and band(df, 0x400) ~= 0 and Ours(now, dg, dn, df) then return a end
	if b and band(df, 0x100) == 0 and Ours(now, sg, sn, sf) then return b end
end
function F.Turn(now, what, sg, sn, sf, dg, dn, df)
	if not run or not fight or type(what) ~= "string" then return false end
	sf, df = tonumber(sf) or 0, tonumber(df) or 0
	if what == "UNIT_DIED" then
		local id = Npc(dg)
		if id and bosses.met[id] then
			bosses.met[id], bosses.alive = false, bosses.alive - 1
			if bosses.alive <= 0 then bosses.deadAt = now end
		end
		return false
	end
	local id = Engaged(now, what, sg, sn, sf, dg, dn, df)
	if not id then return false end
	if BOSS[id] then
		if bosses.met[id] ~= nil then return false end
		local split = bosses.alive <= 0 and (next(bosses.met) ~= nil or Clock(now) - fight.at > 3)
		if split then F.Close(now) F.Open(now) end
		bosses.met[id], bosses.alive, bosses.deadAt = true, max(0, bosses.alive) + 1, nil
		return split
	elseif bosses.deadAt and now - bosses.deadAt > 5 then
		F.Close(bosses.deadAt + 5)
		F.Open(now)
		return true
	end
	return false
end

function F.Start(r, now)
	run, fight, since, base, n, lines = r, nil, now, r.long or 0, 0, 0
	for _, k in ipairs({ "names", "npc", "spells", "class", "fights" }) do r[k] = r[k] or {} end
	wipe(nameAt) wipe(owner)
	for k, name in ipairs(r.names) do nameAt[name .. (r.npc[k] ~= 0 and r.npc[k] or "")] = k end
	holder = r.fights[#r.fights] or r
	-- (gone on with: about how many lines it has)
	lines = floor((r.size or 0) / 24)
	Scan(now)
	if F.Rec().file and LoggingCombat and not LoggingCombat() then LoggingCombat(true) F.file = true end
end
function F.Stop(now)
	if not run then return end
	F.Look(now + 1)
	F.Close(now)
	Flush()
	if F.file then LoggingCombat(false) F.file = nil end
	run, holder = nil, nil
end
-- the game's combat log file in raids: on as you enter (by itself, or when the question in Events.lua is answered with yes: said), off as you leave. (Not if you had it on yourself. raidOn is kept, so
-- that a /reload in the raid does not forget whose it is. keepLog: it was asked for after the raid too, until you leave the game)
local tester = CreateFrame("Frame")
tester:Hide()
local function Told() if F.changed then F.changed() end end
function F.RaidOff()
	local d = ShaggyAnalyticsDB
	d.raidOn, d.keepLog = nil, nil
	if LoggingCombat() then LoggingCombat(false) K.Say("the combat log file is off again.") end
	Told()
end
function F.Raid(yes)
	local d = ShaggyAnalyticsDB
	if F.testing or not LoggingCombat then return end
	local _, kind = GetInstanceInfo()
	if kind == "raid" and (yes or d.raidLog == "on" or d.raidOn and d.raidLog ~= "off") then
		if LoggingCombat() and not F.file and not d.raidOn then return end
		local said = d.raidOn and LoggingCombat()
		F.file, d.raidOn, d.keepLog = nil, true, nil
		LoggingCombat(true)
		if not said then K.Say(LoggingCombat() and "raid: the combat log file is on (Logs\\WoWCombatLog.txt)." or "raid: the game did not turn the combat log file on.") end
	elseif d.raidOn then
		if kind == "raid" or d.raidOut == "off" then F.RaidOff()
		elseif F.fresh then d.raidOn, d.keepLog = nil, nil            -- (left the game since: the file is off anyway)
		else
			-- out of the raid: it stays on until the question is answered. (A /reload turns it off: on again)
			if not LoggingCombat() then LoggingCombat(true) end
			if d.raidOut == "keep" then d.keepLog = true end
			if not d.keepLog then F.AskOut() end
		end
	end
	F.fresh = nil
	Told()
end
function F.RaidTest()
	if F.testing then return end
	if not LoggingCombat then K.Say("test: this game has no combat log file.") return end
	if LoggingCombat() then K.Say("test: the combat log file is on already, so there is nothing to test. Turn it off first (/combatlog).") return end
	LoggingCombat(true)
	if not LoggingCombat() then K.Say("test: |cffff6050it did not work|r: the game did not turn the combat log file on.") return end
	F.testing = 20
	K.Say("test: |cff40ff40it works|r, the combat log file is on, as in a raid. It goes off in 20 seconds. Hit something, so that there is something to write.")
	tester:Show()
	Told()
end
tester:SetScript("OnUpdate", function(self, s)
	F.testing = F.testing - s
	if F.testing > 0 then return end
	self:Hide()
	F.testing = nil
	LoggingCombat(false)
	K.Say(LoggingCombat() and "test: |cffff6050the combat log file did not go off|r. /combatlog turns it off." or "test finished: the combat log file is off again. What was written is in Logs\\WoWCombatLog.txt.")
	F.Raid()
	F.AskOut(true)
	Told()
end)
-- so that it cannot grow without end: the oldest runs lose their lines (not their fights and timers) when all are too much
function F.Trim(runs)
	local all = 0
	for _, r in ipairs(runs) do all = all + (r.size or 0) end
	for _, r in ipairs(runs) do
		if all <= ALL then return end
		if r ~= run and (r.size or 0) > 0 then
			all = all - r.size
			r.size, r.ev, r.short = 0, nil, true
			for _, f in ipairs(r.fights or {}) do f.ev = nil end
		end
	end
end

function F.Loot(now, words)
	if run and F.Rec().loot then Put(now, "loot", (tostring(words):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|H.-|h", ""):gsub("|h", ""):gsub("|r", ""):gsub("[\n|]", " "))) end
end
local CAST = { SPELL_CAST_START = "begins", SPELL_CAST_SUCCESS = "casts", SPELL_SUMMON = "summons" }
local AURA = { SPELL_AURA_APPLIED = "gets", SPELL_AURA_APPLIED_DOSE = "stack", SPELL_AURA_REMOVED = "loses", SPELL_AURA_REFRESH = "again" }
local STOP = { SPELL_INTERRUPT = "stops", SPELL_DISPEL = "dispels", SPELL_STOLEN = "steals" }
function F.Combat(now, _, what, sg, sn, sf, dg, dn, df, a9, a10, a11, a12, a13, a14, a15, a16, a17, a18)
	if not run or type(what) ~= "string" then return end
	local rec = F.Rec()
	sf, df = tonumber(sf) or 0, tonumber(df) or 0
	local foe = band(sf, 0x500) == 0 and Npc(sg) ~= nil
	local function Both(kind, spell, name, more, vital) Put(now, kind, Who(sg, sn, sf) .. "," .. Who(dg, dn, df) .. "," .. tostring(Spell(spell, name) or 0) .. (more and "," .. more or ""), vital) end
	if what:sub(-7) == "_DAMAGE" or what == "DAMAGE_SHIELD" or what == "DAMAGE_SPLIT" then
		local spell, name, amount, over, crit = a9, a10, a12, a13, a18
		if what == "SWING_DAMAGE" then spell, name, amount, over, crit = 0, nil, a9, a10, a15
		elseif what == "ENVIRONMENTAL_DAMAGE" then spell, name, amount, over, crit = -1, tostring(a9), a10, a11, nil end
		amount, over = tonumber(amount) or 0, tonumber(over) or 0
		local from, on = Ours(now, sg, sn, sf), band(df, 0x400) ~= 0 and Ours(now, dg, dn, df)
		local real = amount - max(0, over)
		if on then
			Add(now, on, "t", real)
			hit[on] = { sn or name or "?", spell == 0 and "a hit" or name or "?", amount }
		elseif from and not Ours(now, dg, dn, df) then
			Add(now, from, "d", real)
			if fight and dn then
				local id = Npc(dg)
				local f = foes[dn]
				if not f then f = { name = dn, n = 0, boss = id and BOSS[id] or nil } foes[dn] = f end
				f.n = f.n + real
			end
		end
		if rec.damage then Both("hits", spell, name, amount .. (over > 0 and "," .. over or ",0") .. (crit and ",crit" or "")) end
	elseif what:sub(-5) == "_HEAL" then
		local amount, over = tonumber(a12) or 0, tonumber(a13) or 0
		local from = Ours(now, sg, sn, sf)
		if from then Add(now, from, "h", amount - over) end
		if rec.heals then Both("heals", a9, a10, amount .. "," .. over .. (a15 and ",crit" or "")) end
	elseif what == "UNIT_DIED" then
		local on = band(df, 0x400) ~= 0 and band(df, 7) ~= 0 and dn
		if on then
			local h = hit[on]
			waiting[#waiting + 1] = { fight and floor(Clock(now) - fight.at + 0.5) or 0, on, h and h[1], h and h[2], h and h[3], now = now, on = on, who = Who(dg, dn, df), fight = fight }
		elseif band(df, 0x100) == 0 then Put(now, "dies", "," .. Who(dg, dn, df), true) if fight and BOSS[Npc(dg) or 0] then fight.killed = true end end
	elseif CAST[what] then
		if what == "SPELL_SUMMON" and dg then owner[dg] = Ours(now, sg, sn, sf) end
		if rec.casts then Both(CAST[what], a9, a10, nil, foe) end
	elseif AURA[what] then
		if rec.auras then Both(AURA[what], a9, a10, a12 == "DEBUFF" and "debuff" or "buff", foe) end
	elseif STOP[what] then
		if rec.stops then Both(STOP[what], a9, a10, tostring(a13)) end
	elseif what:sub(-7) == "_MISSED" then
		if rec.misses then
			if what == "SWING_MISSED" then Both("misses", 0, nil, tostring(a9)) else Both("misses", a9, a10, tostring(a12)) end
		end
	elseif what:sub(-9) == "_ENERGIZE" then
		if rec.power then Both("gains", a9, a10, tostring(a12)) end
	end
end

-- ------------------------------------------------------------------------------------------------
-- reading
-- ------------------------------------------------------------------------------------------------
local WORD = { begins = "begins to cast", stack = "gets one more", again = "gets again", ["end"] = "end of the fight", loot = "loot" }
function F.Name(f) return f.name or "Going on" end
-- the lines of a run, or of one fight of it, the oldest first: { saved, t, say, who, spell, name, after }. The last `most` of them
function F.Lines(r, which, most)
	local out, texts = {}, {}
	local function From(h, at) for _, t in ipairs(h and h.ev or {}) do texts[#texts + 1] = { t, at } end end
	if which then From(r.fights[which], r.fights[which].at)
	else From(r) for _, f in ipairs(r.fights or {}) do From(f, f.at) end end
	local from = 1
	if most then from = max(1, #texts - ceil(most / PIECE)) end
	for k = from, #texts do
		local at = texts[k][2]
		for l in texts[k][1]:gmatch("[^\n]+") do
			local t, kind, rest = l:match("^([%d%.]+),(%a+),(.*)$")
			if t then
				t = tonumber(t)
				local e = { saved = WORD[kind] or kind, t = t, after = at and t >= at and t - at or nil }
				if kind == "loot" then e.say = rest
				elseif kind == "pull" or kind == "end" then e.say = ""
				else
					local s, d, spell, more = rest:match("^(%d*),(%d*),?(%-?%d*),?(.*)$")
					s, d, spell = tonumber(s), tonumber(d), tonumber(spell)
					e.who, e.id = s and r.names[s], s and r.npc[s] ~= 0 and r.npc[s] or nil
					e.on = d and r.names[d]
					e.spell = spell and spell > 0 and spell or nil
					e.name = spell and (spell == 0 and kind ~= "dies" and "melee" or r.spells[spell]) or nil
					local a, b, c = (more or ""):match("^([^,]*),?([^,]*),?(.*)$")
					e.more = a ~= "" and a .. (b ~= "" and b ~= "0" and " (" .. b .. (kind == "heals" and " too much" or " over") .. ")" or "") .. (c ~= "" and " " .. c or "") or nil
					e.say = (e.who or "") .. (e.on and e.on ~= e.who and (e.who and " > " or "") .. e.on or "") .. (e.name and "  |cffffd100" .. e.name .. "|r" or "") .. (e.more and "  " .. e.more or "")
				end
				out[#out + 1] = e
			end
		end
	end
	return out
end

-- how long a fight was, or has been until now
local function Long(f)
	if f.long > 0 then return f.long end
	local k = 1
	for _, p in pairs(f.who) do for _, w in ipairs({ "dc", "hc", "tc" }) do for s in pairs(p[w]) do k = max(k, s) end end end
	return k * STEP
end
-- every player of a fight, or of the whole run: { name, d, h, t, deaths, dc, hc, tc }, and how long it was
function F.People(r, which)
	local by, list, long = {}, {}, 0
	for k, f in ipairs(r and r.fights or {}) do
		if not which or which == k then
			local lasts = Long(f)
			local steps = max(1, ceil(lasts / STEP))
			local rest = STEP / max(2, lasts - (steps - 1) * STEP)       -- (the last point is of fewer seconds)
			for name, p in pairs(f.who) do
				local q = by[name]
				if not q then q = { name = name, d = 0, h = 0, t = 0, deaths = 0, dc = {}, hc = {}, tc = {} } by[name] = q list[#list + 1] = q end
				for _, w in ipairs({ "d", "h", "t" }) do
					q[w] = q[w] + p[w]
					for s, v in pairs(p[w .. "c"]) do local at = long / STEP + min(s, steps) q[w .. "c"][at] = (q[w .. "c"][at] or 0) + (s >= steps and v * rest or v) end
				end
			end
			for _, x in ipairs(f.deaths) do if by[x[2]] then by[x[2]].deaths = by[x[2]].deaths + 1 end end
			long = long + steps * STEP
		end
	end
	local real = 0
	for k, f in ipairs(r and r.fights or {}) do if not which or which == k then real = real + Long(f) end end
	return list, real, floor(long / STEP + 0.5)
end

function F.Number(v)
	if v >= 1e6 then return ("%.2fm"):format(v / 1e6) elseif v >= 1e4 then return ("%.1fk"):format(v / 1e3) end
	return ("%d"):format(v)
end
function F.Report(r, which)
	local out = { r.place .. ", " .. date("%Y-%m-%d %H:%M", r.at) .. (r.done and ", last boss killed" or "") }
	local function One(k, title)
		local list, long = F.People(r, k)
		out[#out + 1] = ""
		out[#out + 1] = ("%s, %s"):format(title, SA.Stats.Time(long))
		out[#out + 1] = "player; damage; a second; healing; a second; taken; deaths"
		table.sort(list, function(a, b) return a.d > b.d end)
		for _, p in ipairs(list) do out[#out + 1] = ("%s; %d; %.0f; %d; %.0f; %d; %d"):format(p.name, p.d, p.d / max(1, long), p.h, p.h / max(1, long), p.t, p.deaths) end
		for i, f in ipairs(r.fights) do
			if not k or k == i then for _, x in ipairs(f.deaths) do out[#out + 1] = ("died: %s, %d s into %s%s"):format(x[2], x[1], F.Name(f), x[3] and (" (%s: %s, %d)"):format(x[3], tostring(x[4]), x[5] or 0) or "") end end
		end
	end
	One(which, which and F.Name(r.fights[which]) or "Whole run")
	if not which then for k, f in ipairs(r.fights) do if f.boss then One(k, F.Name(f)) end end end
	return table.concat(out, "\n")
end

-- ------------------------------------------------------------------------------------------------
-- the graph: a line for each player (the ten with the most), and all of them in a list under it
-- ------------------------------------------------------------------------------------------------
local WHITE = [[Interface\Buttons\WHITE8X8]]
local WHAT = { { "d", "Damage", 80 }, { "h", "Healing", 80 }, { "t", "Taken", 70 } }
local HIGH, SLICE, LINES = 176, 3, 10
function F.MakeGraph(page)
	local g = CreateFrame("Frame", nil, page)
	g:SetAllPoints()
	g:Hide()
	g.what = "d"
	local buttons = {}
	for k, w in ipairs(WHAT) do
		local b = K.Button(g, w[2], w[3], function() g.what = w[1] g:Draw() end, w[1] == "t" and "Damage taken." or w[1] == "h" and "Healing that was needed: what was too much does not count." or "Damage done, pets and mounts with it.")
		if k == 1 then b:SetPoint("TOPLEFT", 14, -68) else b:SetPoint("LEFT", buttons[k - 1], "RIGHT", 4, 0) end
		b.what = w[1]
		buttons[k] = b
	end
	g.title = K.Text(g, 14)
	g.title:SetPoint("LEFT", buttons[3], "RIGHT", 16, 0)
	g.title:SetJustifyH("LEFT")
	local box = CreateFrame("Frame", nil, g)
	box:SetPoint("TOPLEFT", 14, -98)
	box:SetWidth(582) box:SetHeight(HIGH)
	g.box = box
	local around, under = K.Frame(g, 8, -92, 0, 0), K.Frame(g, 8, -281, 0, 40)
	local function Around(more)
		around:SetPoint("BOTTOMRIGHT", g, "TOPLEFT", 611 + more, -279)
		under:SetPoint("BOTTOMRIGHT", g, "BOTTOMLEFT", 611 + more, 40)
	end
	Around(0)
	g.marks = {}
	for k = 0, 3 do
		local l = K.Fill(box, "BORDER", 1, 1, 1, 0.10)
		l:SetHeight(1)
		l:SetPoint("BOTTOMLEFT", 0, k * (HIGH - 16) / 3) l:SetPoint("BOTTOMRIGHT", 0, k * (HIGH - 16) / 3)
		local t = K.Text(box, 12)
		t:SetPoint("BOTTOMLEFT", 4, k * (HIGH - 16) / 3 + 1)
		t:SetTextColor(0.6, 0.6, 0.6)
		g.marks[k] = t
	end
	g.none = K.Text(box, 14)
	g.none:SetPoint("CENTER") g.none:SetWidth(480)
	g.deaths = {}
	local slices, used = {}, 0
	local function Slice(x, y, h, c)
		used = used + 1
		local t = slices[used]
		if not t then t = box:CreateTexture(nil, "ARTWORK") t:SetTexture(WHITE) slices[used] = t end
		t:SetVertexColor(c[1], c[2], c[3], 1)
		t:ClearAllPoints()
		t:SetPoint("BOTTOMLEFT", x, y)
		t:SetWidth(SLICE) t:SetHeight(h)
		t:Show()
	end
	local function A(w) return function(p) return F.Number(p[w] / max(1, g.long)) end end
	local function N(w) return function(p) return F.Number(p[w]) end end
	local function By(w) return function(p) return p[w] end end
	g.list = K.List(g, {
		-- (a box before the name, ticked while their line is in the graph: a click on the row takes it out or puts it back)
		{ "Player", 158, function(p)
			if g.off[p.name] then return "|TInterface\\Buttons\\UI-CheckBox-Up:16:16|t |cff777777" .. p.name .. "|r" end
			return ("|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t |cff%02x%02x%02x%s|r"):format(p.c[1] * 255, p.c[2] * 255, p.c[3] * 255, p.name)
		end, By("name") },
		{ "Damage", 78, N("d"), By("d"), true }, { "DPS", 62, A("d"), By("d"), true }, { "Healing", 78, N("h"), By("h"), true }, { "HPS", 62, A("h"), By("h"), true },
		{ "Taken", 78, N("t"), By("t"), true }, { "Deaths", 66, function(p) return p.deaths > 0 and "|cffff6050" .. p.deaths .. "|r" or "" end, By("deaths"), true },
	}, { x = 14, y = -286, rows = 10, click = function(p) g.off[p.name] = not g.off[p.name] or nil g:Draw() end })
	g.off = {}          -- a player's name -> true: not in the graph (the numbers stay in the list)
	function g:Show2(r, which) self.r, self.which = r, which self:Draw() end
	function g:Draw()
		for i = 1, used do slices[i]:Hide() end
		used = 0
		for _, t in ipairs(self.deaths) do t:Hide() end
		for _, b in ipairs(buttons) do if b.what == self.what then b:Disable() else b:Enable() end end
		local r, which = self.r, self.which
		local list, long, steps = F.People(r, which)
		self.long = long
		local f = which and r.fights[which]
		self.title:SetText(r and #list > 0 and ("|cffffd100" .. (f and F.Name(f) or "Whole run") .. "|r  " .. SA.Stats.Time(long) .. (f and "" or " of fighting")) or "")
		local w, seen = self.what, {}
		table.sort(list, function(a, b) if a[w] ~= b[w] then return a[w] > b[w] end return a.name < b.name end)
		for _, p in ipairs(list) do
			local class = r.class and r.class[p.name]
			local c = RAID_CLASS_COLORS[class or ""] or { r = 0.7, g = 0.7, b = 0.7 }
			-- (two of a class: the second is darker, the third lighter)
			local k = seen[class or ""] or 0
			seen[class or ""] = k + 1
			local m = k == 1 and 0.62 or 1
			local up = k == 2 and 0.45 or 0
			p.c = { (c.r + (1 - c.r) * up) * m, (c.g + (1 - c.g) * up) * m, (c.b + (1 - c.b) * up) * m }
		end
		self.list:Set(list)
		self.none:SetText(#list == 0 and (r and "No fights are recorded in this run." or "No runs yet. Go into a dungeon, or press Start.") or "")
		-- the highest point
		local wide, high, most = box:GetWidth(), HIGH - 16, 0
		for i = 1, min(LINES, #list) do
			if not self.off[list[i].name] then for _, v in pairs(list[i][w .. "c"]) do most = max(most, v / STEP) end end
		end
		for k = 0, 3 do self.marks[k]:SetText(most > 0 and k > 0 and F.Number(most * k / 3) or "") end
		if most <= 0 then return end
		for i = min(LINES, #list), 1, -1 do
			local p = list[i]
			local c = p[w .. "c"]
			local function At(x)
				local s = steps > 1 and x / wide * (steps - 1) + 1 or 1
				local a = floor(s)
				local va, vb = c[a] or 0, c[min(steps, a + 1)] or 0
				return (va + (vb - va) * (s - a)) / STEP / most * (high - 3)
			end
			if p[w] > 0 and not self.off[p.name] then
				local y = At(0)
				for x = 0, wide - SLICE, SLICE do
					local z = At(x + SLICE)
					Slice(x, min(y, z), max(2, z > y and z - y + 2 or y - z + 2), p.c)
					y = z
				end
			end
		end
		-- who died when: a red line
		local at, d = 0, 0
		for k, x in ipairs(r.fights) do
			if not which or which == k then
				for _, y in ipairs(x.deaths) do
					d = d + 1
					local t = self.deaths[d]
					if not t then t = box:CreateTexture(nil, "OVERLAY") t:SetTexture(WHITE) t:SetVertexColor(1, 0.2, 0.15, 0.55) t:SetWidth(1) self.deaths[d] = t end
					local px = min(1, (at + y[1]) / max(1, steps * STEP)) * wide
					t:ClearAllPoints()
					t:SetPoint("TOPLEFT", px, 0) t:SetPoint("BOTTOMLEFT", px, 0)
					t:Show()
				end
				at = at + max(1, ceil(Long(x) / STEP)) * STEP
			end
		end
	end
	function g:Fit(more, dh)
		box:SetWidth(582 + more)
		Around(more)
		self.list:Fit(10 + floor(dh / 18), 1, more)
		if self:IsVisible() then self:Draw() end
	end
	return g
end

-- ------------------------------------------------------------------------------------------------
-- the options
-- ------------------------------------------------------------------------------------------------
-- (what each choice is while nothing is set)
local FIRST = { enter = "ask", leave = "always", raidLog = "ask", raidOut = "ask" }
function F.MakeOptions(page)
	local o = CreateFrame("Frame", nil, page)
	o:SetAllPoints()
	o:Hide()
	local y = -82
	local function Head(words) local t = K.Text(o, 15, words) t:SetPoint("TOPLEFT", 20, y) t:SetTextColor(1, 0.82, 0) y = y - 24 end
	Head("What is recorded of a run")
	for k, d in ipairs(F.KINDS) do
		local c = K.Tick(o, d[2], function() return F.Rec()[d[1]] end, function(v) F.Rec()[d[1]] = v end, d[4])
		c:SetPoint("TOPLEFT", k % 2 == 1 and 18 or 310, y)
		if k % 2 == 0 or k == #F.KINDS then y = y - 24 end
	end
	local t = K.Text(o, 13, "Pulls, deaths, the timers and the graph are always kept. These ticks are for the log of single events, and count from the next event on.")
	t:SetPoint("TOPLEFT", 20, y - 4) t:SetWidth(560) t:SetJustifyH("LEFT") t:SetTextColor(0.65, 0.65, 0.65)
	y = y - 54
	-- Each choice: its answers as ticks under each other, of which one is on (a click on another moves the tick there; a
	-- click on the one that is on leaves it). Two beside each other, then the raids; under the dungeons and the raids
	-- a button that shows their question.
	o.ticks = {}
	local enterY, raidY
	for k, c in ipairs({
		{ "enter", "When you enter a dungeon", { { "ask", "Ask me" }, { "always", "Always start saving" }, { "never", "Never" } },
			"Ask each time, always record the run from the moment you are in, or never. (A dungeon you answered for by itself keeps its own answer.)" },
		{ "leave", "When you leave after the last boss", { { "always", "Offer to save" }, { "never", "Don't ask to reload" } },
			"Offer to save: a button to save the run is shown when you are out (the game writes to disk only when the interface is loaded again, and lets an addon do that only on a click). Don't ask: the run is still kept, and written when you log out, leave the game or reload; only a crash before that loses it." },
		{ "raidLog", "When you enter a raid", { { "ask", "Ask me" }, { "on", "Always record" }, { "off", "Never" } },
			"Ask each time, always record, or never. It records the raid here, and turns on the game's combat log file (Logs\\WoWCombatLog.txt) from the moment you are in." },
		{ "raidOut", "When you leave a raid", { { "ask", "Ask me" }, { "off", "Turn the log off" }, { "keep", "Keep it on" } },
			"Ask each time whether to turn the combat log file off, turn it off, or keep it on until you leave the game." } }) do
		local x = k % 2 == 0 and 200 or 20
		local t = K.Text(o, 15, c[2])
		t:SetPoint("TOPLEFT", x, y) t:SetTextColor(1, 0.82, 0)
		for n, v in ipairs(c[3]) do
			local tick = K.Tick(o, v[2], function() return (ShaggyAnalyticsDB[c[1]] or FIRST[c[1]]) == v[1] end, function()
				ShaggyAnalyticsDB[c[1]] = v[1]
				if c[1] == "raidLog" then F.Raid() end
				o:Draw()
			end, c[4])
			tick.get = function() return (ShaggyAnalyticsDB[c[1]] or FIRST[c[1]]) == v[1] end
			tick:SetPoint("TOPLEFT", x - 2, y - 20 - (n - 1) * 22)
			o.ticks[#o.ticks + 1] = tick
		end
		if c[1] == "enter" then enterY = y elseif c[1] == "raidLog" then raidY = y end
		if k % 2 == 0 then y = y - 94 end
	end
	-- (at the right, one under the other: the two tests, the combat log file by hand, and how that file stands)
	o.dungeon = K.Button(o, "Dungeon Test", 150, function() F.AskTest(true) end, "Shows the question as you will see it when you enter a dungeon. Nothing is recorded.")
	o.dungeon:SetPoint("TOPLEFT", 448, enterY - 20)
	o.test = K.Button(o, "Raid Test", 150, function() F.AskTest() end, "Shows the question as you will see it when you enter a raid. If you say yes to it, the combat log file goes on for 20 seconds, to see that it works, and then the question for leaving is shown.")
	o.test:SetPoint("TOPLEFT", o.dungeon, "BOTTOMLEFT", 0, -4)
	o.logOn = K.Button(o, "Combat log On", 150, function()
		if not LoggingCombat then return end
		if LoggingCombat() then K.Say("the combat log file is on already.")
		else
			LoggingCombat(true)
			K.Say(LoggingCombat() and "the combat log file is on (Logs\\WoWCombatLog.txt)." or "the game did not turn the combat log file on.")
		end
		o:Draw()
	end, "Turns the game's combat log file on now: the game writes Logs\\WoWCombatLog.txt from here on, until it is turned off or you leave the game.")
	o.logOn:SetPoint("TOPLEFT", o.test, "BOTTOMLEFT", 0, -4)
	o.logOff = K.Button(o, "Combat log Off", 150, function()
		if not LoggingCombat then return end
		if LoggingCombat() then F.RaidOff() else K.Say("the combat log file is off already.") end
		o:Draw()
	end, "Turns the game's combat log file off now.")
	o.logOff:SetPoint("TOPLEFT", o.logOn, "BOTTOMLEFT", 0, -4)
	-- beside the dungeon's test: the answers kept for single dungeons ("Don't ask again for this dungeon") are forgotten
	o.forget = K.Button(o, "", 112, function() F.AskEverywhere() o:Draw() end, "The answers you kept with \"Don't ask again for this dungeon\" are forgotten: you are asked in those dungeons again.")
	o.state = K.Text(o, 13)
	o.state:SetPoint("TOPLEFT", o.logOff, "BOTTOMLEFT", 4, -8)
	o.forget:SetPoint("TOPLEFT", o.state, "BOTTOMLEFT", -4, -8)
	local out = K.Tick(o, "Show \"Outside dungeons\" in Runs", function() return ShaggyAnalyticsDB.showOut and true or false end, function(on)
		ShaggyAnalyticsDB.showOut = on or nil
		o:Draw()
	end, "What you record with Start outside of a dungeon is kept, but left out of the Runs list. Tick this to see it there.")
	out.get = function() return ShaggyAnalyticsDB.showOut and true or false end
	out:SetPoint("TOPLEFT", 18, y)
	o.ticks[#o.ticks + 1] = out
	y = y - 28
	local u = K.Text(o, 13, "One run is kept of each dungeon, Normal and Heroic by themselves: the next one takes its place with its first fight.")
	u:SetPoint("TOPLEFT", 20, y - 2) u:SetWidth(560) u:SetJustifyH("LEFT") u:SetTextColor(0.65, 0.65, 0.65)
	function o:Draw()
		for _, tick in ipairs(self.ticks) do tick:SetChecked(tick.get()) end
		local on = LoggingCombat and LoggingCombat()
		self.state:SetText("Combat log file: " .. (on and "|cff40ff40on|r" or "|cff999999off|r"))
		if F.testing then self.test:Disable() else self.test:Enable() end
		local kept = F.KeptDungeons()
		self.forget:SetText("Ask again (" .. kept .. ")")
		if kept > 0 then self.forget:Show() else self.forget:Hide() end
	end
	return o
end
