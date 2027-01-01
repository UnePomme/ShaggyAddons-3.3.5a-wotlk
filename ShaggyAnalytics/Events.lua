--[[
	ShaggyAnalytics: the page "Events": what the game tells the addons, as it happens, and the combat log, with filters.
	Runs: one is kept of each dungeon (Normal and Heroic by themselves); the next one takes its place. Its events and fights are
	written by Fights.lua, which draws the graph too. "Timers" is the combat log counted: how long after the pull each creature
	casts each spell, and how often. It asks as you enter a dungeon (or always does it, or never), ends with the last boss, and
	asks to be saved as you leave. It can also be started by hand.
	Nothing of it is ever sent.
]]
local SA = ShaggyAnalytics
if not (SA and SA.Kit and SA.Fights) then return end
local K, F = SA.Kit, SA.Fights
local floor, max = math.floor, math.max
local page, list, pane, view              -- view: "runs", "graph", "log", "timers" or "options"
local log, first, count = {}, 1, 0        -- the last MOST of them: log[first .. count]
local MOST, KEEP = 4000, 5000
local shown, picked, dirty = {}, nil, false
local on, began, pulled, place = false, 0, nil, "?"
local timerRows, runRows, lineRows = {}, {}, {}
local book, seen                          -- the run that is written now (or was last), and the one looked at (nil: that one)
local since, roam, ending, unsaved = 0, false, nil, false      -- since when; started outside, so not for one dungeon only; when it ends; anything new
local which                               -- the fight that is looked at (its number in the run; nil: all of them)
local LINES, BACK, WEEK = 5000, 2700, 6 * 86400            -- lines shown at once, how long one can be away from a dungeon, and from a raid, and go on with it (seconds)
local OUT = "Outside dungeons"
local ear = CreateFrame("Frame")
-- what only makes noise; the same as another one; or comes with every movement of the mouse
local QUIET = { "COMBAT_LOG_EVENT", "UPDATE_MOUSEOVER_UNIT", "CURSOR_UPDATE", "SPELL_UPDATE_USABLE", "ACTIONBAR_UPDATE_USABLE", "WORLD_MAP_UPDATE", "MODIFIER_STATE_CHANGED",
	"UNIT_POWER", "UNIT_MANA", "UNIT_ENERGY", "UNIT_RAGE", "UNIT_RUNIC_POWER", "CHAT_MSG_CHANNEL", "UNIT_COMBAT", "COMBAT_TEXT_UPDATE", "SPELL_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_COOLDOWN",
	"BAG_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_STATE" }

-- the last boss of each dungeon and raid (from the server's list of encounters), and the spells that stand for one that does not die
local LAST = {}
for id in ([[639 18373 18344 18473 18708 29311 29120 4829 9019 9568 10363 18096 17881 17942 17798 17882 11492 11486 11501 7800 29306 17537
	17377 16808 24664 12201 11520 7358 4421 4543 6487 3975 3977 1853 4275 10813 10440 5709 20912 17977 19220 26723 27656 1716 31134 2748
	28923 27978 23954 26861 3654 7267 26632 26533 35451 22917 11583 17968 21212 34564 19044 17257 15690 11502 15990 10184 15727 15339 25315 19622
	28859 28860 32871 23863 14834 36502 36658 36597 38433 39863]]):gmatch("%d+") do LAST[tonumber(id)] = true end
-- those that fall and rise again (from the server's scripts): how often they have to die in one fight
local FALLS = { [23954] = 2, [35451] = 3 }             -- Ingvar the Plunderer, The Black Knight
local fallen, ended = {}, 0               -- how often each has, and when the last fight was over
local LAST_SPELL = { [58630] = true, [68663] = true, [61863] = true, [65184] = true, [72830] = true }

local function DB()
	if type(ShaggyAnalyticsDB) ~= "table" then ShaggyAnalyticsDB = {} end
	local d = ShaggyAnalyticsDB
	d.watch = d.watch or { game = true, fight = true, casts = false, quiet = {} }
	local w = d.watch
	d.runs = type(d.runs) == "table" and d.runs or {}
	if not w.quiet.COMBAT_LOG_EVENT then for _, e in ipairs(QUIET) do w.quiet[e] = true end end
	return w
end

-- the combat log's words by their place: 1-8 are always the same, then the spell, then what came of it
local HEAD = { "time", "what", "source guid", "source", "source flags", "target guid", "target", "target flags" }
local SPELL = { "spell", "spell name", "school" }
local TAIL = {
	_DAMAGE = { "amount", "overkill", "school", "resisted", "blocked", "absorbed", "critical", "glancing", "crushing" }, _MISSED = { "miss", "amount" },
	_HEAL = { "amount", "overheal", "absorbed", "critical" }, _ENERGIZE = { "amount", "power" }, _DRAIN = { "amount", "power", "extra" }, _LEECH = { "amount", "power", "extra" },
	_INTERRUPT = { "other spell", "other name", "other school" }, _DISPEL = { "other spell", "other name", "other school", "aura" }, _STOLEN = { "other spell", "other name", "other school", "aura" },
	_AURA_APPLIED = { "aura" }, _AURA_REMOVED = { "aura" }, _AURA_REFRESH = { "aura" }, _AURA_APPLIED_DOSE = { "aura", "stack" }, _AURA_REMOVED_DOSE = { "aura", "stack" }, _CAST_FAILED = { "why" },
}
local function Words(what)
	local w = {}
	for k, h in ipairs(HEAD) do w[k] = h end
	local spell = what:match("^SPELL") or what:match("^RANGE") or what:match("^DAMAGE_S") or what:match("^DAMAGE_SPLIT")
	if spell then for _, s in ipairs(SPELL) do w[#w + 1] = s end end
	if what:match("^ENVIRONMENTAL") then w[#w + 1] = "from" end
	local best
	for t, names in pairs(TAIL) do if what:sub(-#t) == t and (not best or #t > #best) then best = t end end
	if best then for _, s in ipairs(TAIL[best]) do w[#w + 1] = s end end
	return w
end
-- the number of the creature in a guid: 0xF13000B2C9000123
local function CreatureOf(guid)
	if type(guid) ~= "string" then return nil end
	local kind = guid:sub(3, 5)
	if kind ~= "F13" and kind ~= "F15" then return nil end
	return tonumber(guid:sub(7, 12), 16)
end
local function Short(v) v = tostring(v) return #v > 60 and v:sub(1, 58) .. ".." or v end

-- ------------------------------------------------------------------------------------------------
-- listening
-- ------------------------------------------------------------------------------------------------
local CASTS = { SPELL_CAST_START = "begins", SPELL_CAST_SUCCESS = "casts", SPELL_SUMMON = "summons" }
-- where you are: a dungeon with how hard it is (the times are not the same on Heroic). What a run of it is called, and is it one?
local function Place()
	local name, kind, _, hard = GetInstanceInfo()
	if (kind == "party" or kind == "raid") and name and name ~= "" then
		place = name .. (hard and hard ~= "" and " - " .. hard or "")
		return place, true, kind == "raid"
	end
	place = GetRealZoneText() or "?"
	return OUT, false
end

-- a run ------------------------------------------------------------------------------------------------------------------
local function Clean(r) for _, t in pairs(r.timers) do t.last, t.fight = nil, nil end end
local function Long(r) return (r.long or 0) + (on and r == book and not r.done and GetTime() - since or 0) end
-- nothing was heard in it: gone
local function Drop(r)
	local runs = ShaggyAnalyticsDB.runs
	for k = #runs, 1, -1 do if runs[k] == r then tremove(runs, k) end end
	if seen == r then seen, which = nil, nil end
	if book == r then book = nil end
end
-- the one of this place that can be gone on with
local function Open(name, inst, raid)
	local runs = DB() and ShaggyAnalyticsDB.runs
	for k = #runs, 1, -1 do
		local r = runs[k]
		if r.place == name and not r.done and (not inst or time() - (r.last or 0) < ((raid or r.raid) and WEEK or BACK)) then return r end
	end
end
local function Write(name, inst, raid)
	local r = Open(name, inst, raid)
	if not r then
		r = { place = name, inst = inst or nil, raid = raid or nil, at = time(), last = time(), long = 0, timers = {}, fights = {}, v = 2, group = max(GetNumRaidMembers(), GetNumPartyMembers() + 1) }
		local runs = ShaggyAnalyticsDB.runs
		runs[#runs + 1] = r
		wipe(fallen)
	end
	r.fights, r.away = r.fights or {}, nil
	for _, t in pairs(r.timers) do t.last = t.last or {} end
	book, since, seen, which, ending = r, GetTime(), nil, nil, nil
	F.Start(r, since)
end
-- the first fight: now it takes the place of the last run of this dungeon
local function Replace()
	local runs = ShaggyAnalyticsDB.runs
	for k = #runs, 1, -1 do if runs[k] ~= book and runs[k].place == book.place then tremove(runs, k) end end
end
local function Shut()
	if not book then return end
	F.Stop(GetTime())
	pulled = nil
	if on then book.long = floor(Long(book) + 0.5) end
	book.last = time()
	since = GetTime()
	Clean(book)
	local r = book
	if not next(r.timers) and #r.fights == 0 then Drop(r) end
	F.Trim(ShaggyAnalyticsDB.runs)
	return r
end
local function Pull(now)
	if pulled or not book or book.done then return end
	pulled = now
	-- (a new try, and not the same fight that paused for a moment)
	if now - ended > 60 then wipe(fallen) end
	for _, t in pairs(book.timers) do wipe(t.last) end
	Replace()
	F.Open(now)
	if book.inst then unsaved = true end
end
local function Count(now, what, guid, source, flags, spell, name)
	local id = CreatureOf(guid)
	-- (not what a player steers: pets, and the drakes and the like you ride)
	if not id or not CASTS[what] or bit.band(tonumber(flags) or 0, 0x100) ~= 0 then return end
	local timers = book.timers
	local key = place .. id .. what .. spell
	local t = timers[key]
	if not t then
		t = { place = place, id = id, who = source or "?", what = CASTS[what], spell = spell, name = name or "?", n = 0, last = {} }
		timers[key] = t
	end
	t.n = t.n + 1
	if pulled then
		-- (each one of a kind by itself: two of them casting in turn is not one casting twice as often)
		local was = t.last[guid]
		if was then
			local gap = now - was
			t.low, t.high = math.min(t.low or gap, gap), math.max(t.high or gap, gap)
			t.sum, t.gaps = (t.sum or 0) + gap, (t.gaps or 0) + 1
		elseif t.fight ~= pulled then
			local f = now - pulled
			t.f1, t.f2 = math.min(t.f1 or f, f), math.max(t.f2 or f, f)
			t.fight = pulled
		end
		t.last[guid] = now
	end
end
local function Heard(_, event, ...)
	local w = DB()
	local now = GetTime()
	if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then Place()
	elseif not book or book.done then -- (the last boss is dead: nothing more is written)
	elseif event == "PLAYER_REGEN_DISABLED" then
		Pull(now)                       -- (it ends when nobody of the group is fighting any more: see the keeper)
	elseif event == "CHAT_MSG_LOOT" then F.Loot(now, (...))
	elseif event == "LFG_COMPLETION_REWARD" then
		if book.inst then ending = ending or now + 5 end
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		local _, what, guid, source, flags, whom, whomName, vflags, spell, name = ...
		-- (a boss met in the middle of a fight, or the fight going on after his death: a new fight, and the timers
		-- count from here)
		if F.Turn(now, what, guid, source, flags, whom, whomName, vflags) and pulled then
			pulled = now
			for _, t in pairs(book.timers) do wipe(t.last) end
		end
		if what == "UNIT_DIED" then
			local id = CreatureOf(whom)
			if id and LAST[id] and book.inst and bit.band(tonumber(vflags) or 0, 0x100) == 0 then
				fallen[id] = (fallen[id] or 0) + 1
				if fallen[id] >= (FALLS[id] or 1) then ending = ending or now + 5 end
			end
		else
			if LAST_SPELL[spell] and book.inst then ending = ending or now + 5 end
			Count(now, what, guid, source, flags, spell, name)
		end
		F.Combat(now, ...)
	end
	if w.quiet[event] then return end
	local fight = event == "COMBAT_LOG_EVENT_UNFILTERED"
	if fight and not w.fight or not fight and not w.game then return end
	if fight and w.casts and not CASTS[(select(2, ...))] then return end
	count = count + 1
	log[count] = { n = select("#", ...), t = now - began, event = event, fight = fight, ... }
	if count - first >= KEEP then
		-- (the oldest go)
		local new, j = {}, 0
		for k = count - MOST + 1, count do j = j + 1 new[j] = log[k] end
		log, first, count = new, 1, j
	end
	dirty = true
end

-- ------------------------------------------------------------------------------------------------
-- drawing
-- ------------------------------------------------------------------------------------------------
local function Title(e) return e.saved or e.fight and tostring(e[2]) or e.event end
local function Line(e)
	if e.saved then return e.say end
	if e.fight then
		local s = ("%s > %s"):format(tostring(e[4] or "-"), tostring(e[7] or "-"))
		if e[10] and type(e[9]) == "number" then s = s .. "  |cffffd100" .. tostring(e[10]) .. "|r |cff999999" .. e[9] .. "|r" end
		return s
	end
	local t = {}
	for k = 1, math.min(e.n, 8) do t[k] = Short(e[k]) end
	return table.concat(t, ", ")
end
-- the run that is looked at
-- (what was recorded outside of a dungeon is left out of the list, and not picked by itself, unless the options say to show it)
local function Shown(r) return r.inst or ShaggyAnalyticsDB.showOut end
local function Look()
	if seen or book then return seen or book end
	local runs = ShaggyAnalyticsDB.runs
	for k = #runs, 1, -1 do if Shown(runs[k]) then return runs[k] end end
end

-- ------------------------------------------------------------------------------------------------
-- The run you are looking at beside DBM's timers, as text to copy: for each boss of the run that DBM has a file for,
-- every timer DBM keeps for it (how long, as DBM has it loaded now) and what the run saw of that spell (when first,
-- and from one to the next), with a mark where they do not go together; then what the boss cast that DBM has no
-- timer for. Nothing in DBM is changed. DBM's boss files come in parts that load when needed: the ones for this
-- kind of place are loaded for it. (When a boss first does a thing is written in DBM's files as a plain number,
-- which cannot be read from here: only the run's side of that is given.)
-- ------------------------------------------------------------------------------------------------
local function CompareDBM()
	local r = Look()
	if not r or type(r.timers) ~= "table" then K.Say("no run to compare.") return end
	local dbm = rawget(_G, "DBM")
	if type(dbm) ~= "table" or type(dbm.Mods) ~= "table" then K.Say("DBM is not on.") return end
	if InCombatLockdown() then K.Say("not while you are fighting.") return end
	local raid = r.place and (r.place:find("10 Player") or r.place:find("25 Player") or r.place:find("40 Player"))
	for i = 1, GetNumAddOns() do
		local name = GetAddOnInfo(i)
		if name and name:find("^DBM%-") and IsAddOnLoadOnDemand(i) and not IsAddOnLoaded(i) and (raid or name:find("^DBM%-Party")) then pcall(LoadAddOn, name) end
	end
	-- what the run saw, by creature: its number -> { name, casts by the spell's name }
	local seenOf = {}
	for _, e in pairs(r.timers) do
		if type(e) == "table" and e.id and e.name then
			local c = seenOf[e.id] or { who = e.who, casts = {} }
			seenOf[e.id] = c
			c.casts[e.name] = c.casts[e.name] or {}
			tinsert(c.casts[e.name], e)
		end
	end
	local function Saw(e)
		local every = (e.gaps or 0) > 0 and (e.low == e.high and ("every %.1f"):format(e.low) or ("every %.1f to %.1f"):format(e.low, e.high)) .. (" (%d)"):format(e.gaps) or ((e.n or 0) <= 1 and "seen once" or "never twice in one fight")
		return ("%s: first %s, %s, %d in all"):format(e.what or "casts", e.f1 and ("%.1f"):format(e.f1) or "?", every, e.n or 0)
	end
	local out = { r.place .. ", " .. date("%Y-%m-%d %H:%M", r.at), "DBM's timers beside this run. <<< marks what does not go together.", "" }
	local found = 0
	for _, mod in ipairs(dbm.Mods) do
		local id = tonumber(mod.creatureId)
		local c = id and seenOf[id]
		if c then
			found = found + 1
			out[#out + 1] = ("%s (%d), DBM: %s"):format(c.who or "?", id, tostring(mod.id or mod.name or "?"))
			local had = {}
			for _, t in ipairs(type(mod.timers) == "table" and mod.timers or {}) do
				local secs, spell = tonumber(t.timer), tonumber(t.spellId)
				local name = spell and GetSpellInfo(spell)
				if secs and name then
					local kind = tostring(t.type or "?")
					out[#out + 1] = ("  %s (%d): DBM %s %s s"):format(name, spell, kind, tostring(secs))
					for _, e in ipairs(c.casts[name] or {}) do
						had[e] = true
						local mark = ""
						if (e.gaps or 0) > 0 and (kind:find("cd") or kind:find("next")) then
							if e.low < secs - 1.5 then mark = ("   <<< seen %.1f apart, sooner than DBM's %s"):format(e.low, tostring(secs))
							elseif kind:find("next") and e.low > secs + 1.5 then mark = ("   <<< never sooner than %.1f apart, DBM says %s"):format(e.low, tostring(secs)) end
						end
						out[#out + 1] = "      run, " .. Saw(e) .. mark
					end
					if not c.casts[name] then out[#out + 1] = "      run: not seen" end
				end
			end
			local rest = {}
			for name, list in pairs(c.casts) do
				for _, e in ipairs(list) do if not had[e] then rest[#rest + 1] = ("  no DBM timer: %s (%d), %s"):format(name, e.spell or 0, Saw(e)) end end
			end
			table.sort(rest)
			for _, l in ipairs(rest) do out[#out + 1] = l end
			out[#out + 1] = ""
		end
	end
	if found == 0 then out[#out + 1] = "DBM has no boss file for any creature of this run (or the run has no boss in it)." end
	SA.CopyText(table.concat(out, "\n"))
end
-- is the log what was heard since the game was loaded, or what was kept of a run?
local function Raw() return which == nil and seen == nil and (on or count > 0) or Look() == nil end
local lineOf, lineW, lineN
local function Kept(r) local n = 0 for _, f in ipairs(r.fights or {}) do n = n + (f.ev and #f.ev or 0) end return n + (r.ev and #r.ev or 0) end
local function Filter()
	if not Raw() then
		local r = Look()
		if which and not (r.fights and r.fights[which]) then which = nil end
		if lineOf ~= r or lineW ~= which or lineN ~= Kept(r) then lineRows, lineOf, lineW, lineN = F.Lines(r, which, LINES), r, which, Kept(r) end
		local want = strtrim(page.find:GetText() or ""):lower()
		wipe(shown)
		for k = #lineRows, 1, -1 do
			local e = lineRows[k]
			if want == "" or (e.saved .. " " .. e.say):lower():find(want, 1, true) then shown[#shown + 1] = e end
		end
		return
	end
	local want = strtrim(page.find:GetText() or ""):lower()
	local q = DB().quiet
	wipe(shown)
	for k = count, first, -1 do
		local e = log[k]
		if not q[e.event] and not (e.fight and q[e[2]]) and (want == "" or (Title(e) .. " " .. Line(e)):lower():find(want, 1, true)) then shown[#shown + 1] = e end
	end
end
-- how many kinds were left out by hand (those of QUIET always are: they would push everything else out of the log)
local noise = {}
for _, e in ipairs(QUIET) do noise[e] = true end
local function Mine()
	local n = 0
	for e in pairs(DB().quiet) do if not noise[e] then n = n + 1 end end
	return n
end
local View, Remove
local function Side()
	local e = picked
	local out = {}
	if view == "options" then
		K.Wrap("Everything here stays on this computer. It is never sent, also not with Send Analytics.", 38, out, function(l) return { l } end)
	elseif view == "runs" or view == "graph" then
		local r = Look()
		if r then
			K.Wrap(r.place, 34, out, function(l) return { l, head = true } end)
			out[#out + 1] = { date("%b %d, %Y  %I:%M %p", r.at) }
			out[#out + 1] = { "Recorded", SA.Stats.Time(Long(r)) }
			out[#out + 1] = { "Group", tostring(r.group or "?") }
			if r.size and r.size > 0 then out[#out + 1] = { "Log", SA.Stats.Size(r.size / 1024) .. (r.full and ", full" or "") }
			elseif r.short then out[#out + 1] = { "Log", "|cff999999let go for room|r" } end
			out[#out + 1] = { "Last boss", r.done and "|cff40ff40killed|r" or "|cff999999-|r" }
			out[#out + 1] = { "" }
			local f = which and r.fights and r.fights[which]
			local from = #out
			for k, x in ipairs(r.fights or {}) do
				if not which or which == k then
					for _, d in ipairs(x.deaths) do
						if #out == from then out[#out + 1] = { "Deaths", head = true } end
						out[#out + 1] = { "|cffff6050" .. d[2] .. "|r", d[3] and ("%s: %s"):format(d[3], d[4]) or "", tip = function(self)
							GameTooltip:SetOwner(self, "ANCHOR_LEFT")
							GameTooltip:SetText(d[2])
							GameTooltip:AddLine(("%d s into %s"):format(d[1], F.Name(x)), 1, 1, 1)
							if d[3] then GameTooltip:AddLine(("%s: %s, %d"):format(d[3], d[4], d[5] or 0), 1, 1, 1) end
							GameTooltip:Show()
						end }
					end
				end
			end
			if #out > from then out[#out + 1] = { "" } end
			if r.fights and #r.fights > 0 then
				out[#out + 1] = { "Fights", "|cff999999click one|r", head = true }
				local function Go(k) return function() which = k list.top = 0 if view == "runs" then View("graph") else dirty = true end end end
				out[#out + 1] = { (which and "" or "|cff40ff40> |r") .. "Whole run", tostring(#r.fights), click = Go(nil) }
				for _, bosses in ipairs({ true, false }) do
					for k, x in ipairs(r.fights) do
						if (x.boss and true or false) == bosses then
							out[#out + 1] = { (which == k and "|cff40ff40> |r" or "") .. (x.boss and "|cffffd100" or "|cffcccccc") .. F.Name(x) .. "|r", SA.Stats.Time(x.long), click = Go(k) }
						end
					end
				end
			end
		else
			K.Wrap("No runs yet. Go into a dungeon, or press Start.", 38, out, function(l) return { l } end)
		end
	elseif view == "timers" then
		out[#out + 1] = { "Timers", head = true }
		K.Wrap("What the creatures around you cast while this listens. First: how long after you came into combat. Every: the time from one to the next by the same creature. \"begins\" is the start of a cast, \"casts\" its end. Those of the last run of each dungeon are kept: see Runs.", 38, out, function(l) return { l } end)
		out[#out + 1] = { "" }
		if e and e.spell and e.what then
			out[#out + 1] = { e.who, tostring(e.id) }
			out[#out + 1] = { e.name, tostring(e.spell) }
			K.Wrap(e.place or "?", 38, out, function(l) return { "|cff999999" .. l .. "|r" } end)
		end
	elseif e and e.saved then
		out[#out + 1] = { e.saved, head = true }
		if e.who then out[#out + 1] = { e.who, e.id and tostring(e.id) or "" } end
		if e.on then out[#out + 1] = { "> " .. e.on } end
		if e.name then out[#out + 1] = { e.name, e.spell and tostring(e.spell) or "" } end
		if e.more then out[#out + 1] = { e.more } end
		if e.after then out[#out + 1] = { "After the pull", ("%.1f s"):format(e.after) } end
		out[#out + 1] = { "Into the run", ("%.1f s"):format(e.t) }
	elseif e then
		out[#out + 1] = { Title(e), head = true }
		out[#out + 1] = { "|cff999999" .. ("%.2f s after the start"):format(e.t) .. "|r" }
		local words = e.fight and Words(tostring(e[2])) or {}
		for k = 1, e.n do
			local v = e[k]
			local d = { ("|cff999999%d %s|r"):format(k, words[k] or type(v)), Short(v) }
			local id = e.fight and (k == 3 or k == 6) and CreatureOf(v)
			if id then
				d[2] = "|cffffd100creature " .. id .. "|r"
			elseif e.fight and k == 9 and type(v) == "number" and words[9] == "spell" then
				d[2] = "|cffffd100" .. v .. "|r"
			end
			out[#out + 1] = d
		end
		out[#out + 1] = { "" }
		out[#out + 1] = { "|cffff8000Do not show this kind any more|r", click = function()
			DB().quiet[Title(e)] = true
			picked = nil
			dirty = true
		end }
	else
		local mine = Mine()
		if mine > 0 then
			out[#out + 1] = { ("|cffff8000You left out %d kind%s|r"):format(mine, mine == 1 and "" or "s") }
			out[#out + 1] = { "|cffffd100Click here to show them again|r", click = function() wipe(DB().quiet) dirty = true end }
			out[#out + 1] = { "" }
		end
		out[#out + 1] = { on and "Click a line to see all of it." or "Press Start, then play." }
	end
	pane:Fill(out)
end
local function Span(a, b) if not a then return "|cff999999-|r" end return b - a < 0.15 and ("%.1f"):format((a + b) / 2) or ("%.1f - %.1f"):format(a, b) end

local function Draw()
	dirty = false
	local look = Look()
	if view == "options" then page.options:Draw()
	elseif view == "graph" then
		if which and not (look and look.fights and look.fights[which]) then which = nil end
		page.graph:Show2(look, which)
	elseif view == "runs" then
		local want = strtrim(page.find:GetText() or ""):lower()
		wipe(runRows)
		local runs = ShaggyAnalyticsDB.runs
		for k = #runs, 1, -1 do if Shown(runs[k]) and (want == "" or runs[k].place:lower():find(want, 1, true)) then runRows[#runRows + 1] = runs[k] end end
		page.runs:Set(runRows)
	elseif view == "timers" then
		local want = strtrim(page.find:GetText() or ""):lower()
		wipe(timerRows)
		for _, t in pairs(look and look.timers or {}) do
			if want == "" or (t.who .. " " .. t.name .. " " .. t.spell .. " " .. (t.place or "")):lower():find(want, 1, true) then timerRows[#timerRows + 1] = t end
		end
		table.sort(timerRows, function(a, b) if a.who ~= b.who then return a.who < b.who end if a.name ~= b.name then return a.name < b.name end return a.what .. a.spell < b.what .. b.spell end)
		page.times:Set(timerRows)
	else
		-- (looking further down: the place is kept while new ones come in)
		local at = list.top > 0 and shown[list.top + 1]
		Filter()
		if at then for k, e in ipairs(shown) do if e == at then list.top = k - 1 break end end end
		list:Set(shown)
	end
	local mine, raw = Mine(), view == "log" and Raw()
	local words = (view == "options" or view == "graph") and "" or view == "runs" and ("%d runs"):format(#runRows) or view == "timers" and ("%d timers"):format(#timerRows) or ("%d shown of %d"):format(#shown, raw and count - first + 1 or #lineRows)
	page.status:SetText((on and "|cff40ff40Listening|r" or "|cff999999Not listening|r") .. "   " .. words .. (mine > 0 and raw and ("   %d left out"):format(mine) or "")
		.. (look and view ~= "runs" and view ~= "options" and not raw and "   |cffffd100" .. look.place .. (which and view == "log" and ", " .. F.Name(look.fights[which]) or "") .. "|r" or ""))
	page.go:SetText(on and "Stop" or "Start")
	for v, b in pairs(page.views) do if v == view then b:Disable() else b:Enable() end end
	page.clear.sure = nil
	page.clear:SetText("Clear")
	Side()
end

-- roaming: started outside of a dungeon, so it goes on from place to place
local function Listen(yes, roaming)
	if yes then
		local name, inst, raid = Place()
		if on then Shut() end
		roam = roaming or not inst
		Write(name, inst, raid)
		on = true
		if count == 0 then began = GetTime() end
		pulled = InCombatLockdown() and GetTime() or nil
		if pulled then pulled = nil Pull(GetTime()) end
		ear:SetScript("OnEvent", Heard)
		ear:RegisterAllEvents()
	else
		ear:UnregisterAllEvents()
		ear:SetScript("OnEvent", nil)
		if on then Shut() end
		on, ending = false, nil
	end
	if page then Draw() end
end
-- by hand: stopped inside a dungeon, it does not ask about that one again for a while
local function ByHand(yes)
	Listen(yes)
	local name, inst = Place()
	ShaggyAnalyticsDB.no = not yes and inst and { place = name, at = time() } or nil
end

-- the run that is looked at, away
function Remove()
	local r = Look()
	if Raw() or r == book then
		wipe(log)
		first, count = 1, 0
		began = GetTime()
	end
	picked, which = nil, nil
	if r then
		local writing = on and r == book
		if writing then F.Stop(GetTime()) pulled = nil end
		Drop(r)
		if writing then Write(Place()) end
	end
	list.top = 0
	Draw()
end

function View(to)
	view = to
	ShaggyAnalyticsDB.watch.view = to
	picked = nil
	for _, set in ipairs({ { list, view == "log" }, { page.times, view == "timers" }, { page.runs, view == "runs" } }) do
		for _, h in ipairs(set[1].heads) do if set[2] then h:Show() else h:Hide() end end
		set[1].away = not set[2]
		if not set[2] then for _, r in ipairs(set[1].rows) do r:Hide() end set[1].bar:Hide() end
	end
	if view == "graph" then page.graph:Show() page.box:Hide() else page.graph:Hide() page.box:Show() end
	page.box:SetPoint("TOPLEFT", 8, view == "options" and -68 or -92)
	if view == "options" then page.options:Show() else page.options:Hide() end
	for _, c in ipairs(page.ticks) do if view == "log" then c:Show() else c:Hide() end end
	if view == "graph" or view == "options" then page.find:Hide() else page.find:Show() end
	Draw()
end

function SA.MakeEventsPage(window)
	page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()
	page:Hide()
	page.go = K.Button(page, "Start", 60, function()
		if on then ByHand(false) else StaticPopup_Show("SHAGGYANALYTICS_START", (Place())) end
	end)
	page.go:SetPoint("TOPLEFT", 14, -42)
	K.Tip(page.go, "Start or stop", "It listens on while this window is closed, until you stop it or leave the game (a /reload does not stop it). It costs the game a little in a big fight.")
	page.views = {}
	local before = page.go
	for k, v in ipairs({ { "runs", "Runs", 56, "The last run of each dungeon you recorded. Click one, then Graph, Log or Timers shows it." },
		{ "graph", "Graph", 62, "Damage, healing and damage taken of everybody in the group, for each fight or the whole run." },
		{ "log", "Log", 50, "Every event by itself, the newest first. Of a run: what is ticked under Options. Of one fight: pick it on the right of the Graph." },
		{ "timers", "Timers", 70, "When after the pull, and how often, each creature casts what." },
		{ "options", "Options", 74, "What is recorded, and what happens as you enter and leave a dungeon." } }) do
		local b = K.Button(page, v[2], v[3], function() View(v[1]) end, v[4])
		b:SetPoint("LEFT", before, "RIGHT", k == 1 and 10 or 3, 0)
		page.views[v[1]] = b
		before = b
	end
	local clear = K.Button(page, "Clear", 66, function(self)
		if not self.sure then self.sure = true self:SetText("Really?") return end
		Remove()
	end, "Deletes the run you are looking at. The others stay. It asks once more before it does.")
	page.clear = clear
	local copy = K.Button(page, "Copy", 58, function()
		if view == "graph" or view == "runs" then
			local r = Look()
			if r and r.fights and #r.fights > 0 then SA.CopyText(F.Report(r, view == "graph" and which or nil)) return end
		end
		local t = {}
		local r = Look()
		if r and (view ~= "log" or not Raw()) then t[1] = r.place .. ", " .. date("%Y-%m-%d %H:%M", r.at) .. (r.done and ", last boss killed" or "") t[2] = "" end
		if view ~= "log" then
			if view ~= "timers" then
				wipe(timerRows)
				for _, x in pairs(r and r.timers or {}) do timerRows[#timerRows + 1] = x end
				table.sort(timerRows, function(a, b) if a.who ~= b.who then return a.who < b.who end return a.name .. a.what < b.name .. b.what end)
			end
			local sorted, last = {}, nil
			for i, r in ipairs(timerRows) do sorted[i] = { r, i } end
			table.sort(sorted, function(a, b) local p, q = a[1].place or "?", b[1].place or "?" if p ~= q then return p < q end return a[2] < b[2] end)
			for _, s in ipairs(sorted) do local r = s[1] if r.place ~= last then last = r.place t[#t + 1] = (#t > 0 and "\n" or "") .. (last or "?") end t[#t + 1] = ("%s (%d)  %s  %s (%d)  first %s  every %s  x%d"):format(r.who, r.id, r.what, r.name, r.spell, Span(r.f1, r.f2), Span(r.low, r.high), r.n) end
		else
			for k = math.min(#shown, r and not Raw() and LINES or 400), 1, -1 do
				local e = shown[k]
				local a = {}
				for j = 1, e.n or 0 do a[j] = tostring(e[j]) end
				t[#t + 1] = ("%.2f %s %s"):format(e.t, e.saved or e.event, e.say or table.concat(a, ", "))
			end
		end
		SA.CopyText((table.concat(t, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
	end, "What is shown, as text. From Runs: damage, healing and deaths of the whole run and of each boss.")
	clear:SetPoint("RIGHT", copy, "LEFT", -4, 0)
	local dbm = K.Button(page, "DBM", 54, CompareDBM, "The run you are looking at beside DBM's timers, as text to copy: for each boss, what DBM has and what the run saw, with a mark where they differ. Nothing in DBM is changed.")
	dbm:SetPoint("RIGHT", clear, "LEFT", -4, 0)
	page.find = K.Find(page, "ShaggyAnalyticsEventsFind", 180, function() list.top = 0 Draw() end, "Part of an event, a name, a spell or a dungeon.")
	page.find:SetPoint("TOPRIGHT", window, "TOPLEFT", 598, -69)
	before = nil
	page.ticks = {}
	for _, t in ipairs({ { "game", "Game events", "What the game tells the addons: bags, quests, chat, units.", 110 }, { "fight", "Combat log", "Everything the combat log hears.", 104 },
		{ "casts", "Casts only", "Of the combat log only what is cast and summoned.", 0 } }) do
		local c = K.Tick(page, t[2], function() return DB()[t[1]] end, function(v) DB()[t[1]] = v end, t[3])
		if before then c:SetPoint("LEFT", before, "RIGHT", before.gap, 0) else c:SetPoint("TOPLEFT", 14, -68) end
		c.gap = t[4]
		page.ticks[#page.ticks + 1] = c
		before = c
	end
	list = K.List(page, {
		{ "Time", 58, function(e) return ("|cff999999%.2f|r"):format(e.t) end },
		{ "Event", 200, function(e) return (e.fight and "|cff80c0ff" or "|cffffffff") .. Title(e) .. "|r" end },
		{ "What it says", 324, Line },
	}, { x = 14, y = -96, rows = 21,
		click = function(e, button)
			if button == "RightButton" and not e.saved then DB().quiet[Title(e)] = true picked = nil else picked = e end
			Draw()
		end, picked = function(e) return e == picked end })
	page.times = K.List(page, {
		{ "Who", 150, function(t) return t.who end, function(t) return t.who end },
		{ "Spell", 172, function(t) return t.name .. " |cff999999" .. t.spell .. "|r" end, function(t) return t.name end },
		{ "", 54, function(t) return "|cff999999" .. t.what .. "|r" end },
		{ "First", 80, function(t) return Span(t.f1, t.f2) end, function(t) return t.f1 or 1e6 end, true },
		{ "Every", 86, function(t) return Span(t.low, t.high) end, function(t) return t.low or 1e6 end, true },
		{ "Times", 40, function(t) return tostring(t.n) end, function(t) return t.n end, true },
	}, { x = 14, y = -96, rows = 21, click = function(t) picked = t Draw() end, picked = function(t) return t == picked end })
	page.runs = K.List(page, {
		{ "Dungeon", 262, function(r) return r.place end, function(r) return r.place end },
		{ "When", 110, function(r) return date("%b %d, %H:%M", r.at) end, function(r) return -r.at end },
		{ "Recorded", 76, function(r) return SA.Stats.Time(Long(r)) end, function(r) return Long(r) end, true },
		{ "Fights", 58, function(r) return r.fights and tostring(#r.fights) or "-" end, nil, true },
		{ "Last boss", 76, function(r) return on and r == book and not r.done and "|cff40ff40now|r" or r.done and "killed" or "|cff999999-|r" end, nil, true },
	}, { x = 14, y = -96, rows = 21, click = function(r) if r == book and on then seen = nil else seen = r end which, list.top = nil, 0 Draw() end, picked = function(r) return r == Look() end })
	for _, l in ipairs({ page.times, page.runs }) do
		for _, h in ipairs(l.heads) do h:Hide() end
		for _, r in ipairs(l.rows) do r:Hide() end
		l.bar:Hide()
		l.away = true
	end
	page.graph, page.options = F.MakeGraph(page), F.MakeOptions(page)
	F.changed = function() dirty = true end
	page.status = K.Text(page, 13)
	page.status:SetPoint("BOTTOMLEFT", 18, 14)
	page.status:SetHeight(15) page.status:SetJustifyH("LEFT")
	local X = 624
	local side = K.Frame(page, X - 9, -40, -8, 8)
	page.box = K.Frame(page, 8, -92, 0, 40)
	page.box:SetPoint("BOTTOMRIGHT", page, "BOTTOMLEFT", X - 13, 40)
	pane = K.Pane(page, X, -50, window:GetWidth() - X - 20, 27)
	function page.Fit(dw, dh)
		local more = math.floor(dw * 0.65)
		copy:SetPoint("BOTTOMRIGHT", page, "BOTTOMLEFT", 606 + more, 10)
		page.status:SetWidth(410 + more)
		X = 624 + more
		page.find:SetPoint("TOPRIGHT", window, "TOPLEFT", 598 + more, -69)
		list:Fit(21 + math.floor(dh / 18), 3, more)
		page.times:Fit(21 + math.floor(dh / 18), 2, more)
		page.runs:Fit(21 + math.floor(dh / 18), 1, more)
		page.graph:Fit(more, dh)
		side:SetPoint("TOPLEFT", X - 9, -40)
		page.box:SetPoint("BOTTOMRIGHT", page, "BOTTOMLEFT", X - 13, 40)
		pane:Fit(X, window:GetWidth() - X - 20, 27 + math.floor(dh / 17))
	end
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d)
		local x = GetCursorPosition() / page:GetEffectiveScale() - page:GetLeft()
		if x > X - 8 then pane:Wheel(d) elseif view == "runs" then page.runs:Wheel(d) elseif view == "graph" then page.graph.list:Wheel(d) elseif view == "options" then return elseif view == "timers" then page.times:Wheel(d) else list:Wheel(d) end
	end)
	-- (what is new is drawn three times a second, not with every event)
	local wait = 0
	page:SetScript("OnUpdate", function(_, s)
		wait = wait + s
		if wait > 0.33 then
			wait = 0
			if dirty then Draw() end
		end
	end)
	page:SetScript("OnShow", Draw)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, page) end
	SA.evPage, SA.evList, SA.evPane, SA.evHeard, SA.evView, SA.evLook = page, list, pane, Heard, View, Look
	View(DB().view or "runs")
	return page
end

-- ------------------------------------------------------------------------------------------------
-- into a dungeon, out of it
-- ------------------------------------------------------------------------------------------------
local saving                              -- the run (its name) that is to be saved as soon as you are out of combat
local ask
local line = {}                            -- questions that wait for the one before them
local Ask
local function Next()
	local q = tremove(line, 1)
	if q then Ask(unpack(q)) end
end
local function Hush(key)
	for k = #line, 1, -1 do if line[k][1] == key then tremove(line, k) end end
	if ask and ask:IsShown() and ask.key == key then ask:Hide() Next() end
end
-- the answers "Don't ask again" keeps: yes, no
local KEEPS = { enter = { "always", "never" }, raidLog = { "on", "off" }, raidOut = { "off", "keep" } }
-- the dungeon without its size and difficulty ("The Oculus - 5 Player (Heroic)": "The Oculus")
local function Dungeon(name) return name and (name:match("^(.-) %- %d") or name) end
-- a question with "Don't ask again", which keeps the answer. key: "enter" or "raidLog" (or "test": it keeps nothing)
-- (here: the dungeon it is asked in. It had a tick of its own once, "Don't ask again for this dungeon"; the answers
-- kept with it still count, and "Ask again" in the options forgets them)
function Ask(key, title, words, yes, no, answer, here)
	if ask and ask:IsShown() then line[#line + 1] = { key, title, words, yes, no, answer, here } return end
	if not ask then
		ask = CreateFrame("Frame", "ShaggyAnalyticsAsk", UIParent)
		ask:SetWidth(400) ask:SetHeight(168)
		ask:SetPoint("TOP", 0, -140)
		ask:SetFrameStrata("DIALOG")
		ask:EnableMouse(true)
		ask:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		ask:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
		ask.title = K.Text(ask, 16)
		ask.title:SetPoint("TOP", 0, -14) ask.title:SetWidth(370)
		ask.title:SetTextColor(1, 0.82, 0)
		ask.words = K.Text(ask, 13)
		ask.words:SetPoint("TOP", ask.title, "BOTTOM", 0, -8) ask.words:SetWidth(360)
		ask.again = K.Tick(ask, "Don't ask again", function() return false end, function() end, "Keeps your answer for the next time. To change it: /san events, Options.")
		ask.again:SetPoint("BOTTOMLEFT", 134, 42)
		ask.yes = K.Button(ask, "Yes", 130, function() ask.done(true) end)
		ask.yes:SetPoint("BOTTOMRIGHT", ask, "BOTTOM", -8, 14)
		ask.no = K.Button(ask, "No", 130, function() ask.done(false) end)
		ask.no:SetPoint("BOTTOMLEFT", ask, "BOTTOM", 8, 14)
		if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, ask) end
	end
	ask.key = key
	ask.title:SetText(title)
	ask.words:SetText(words)
	ask.yes:SetText(yes) ask.no:SetText(no)
	ask.again:SetChecked(false)
	if KEEPS[key] or key == "test" then ask.again:Show() else ask.again:Hide() end
	-- (the tick and its words together in the middle, whatever the font makes of their width)
	ask.again:ClearAllPoints()
	ask.again:SetPoint("BOTTOMLEFT", ask, "BOTTOM", -(22 + 1 + (ask.again.label:GetStringWidth() or 100)) / 2, 42)
	ask.done = function(said)
		if ask.again:GetChecked() and KEEPS[key] then
			ShaggyAnalyticsDB[key] = KEEPS[key][said and 1 or 2]
			if page and page:IsVisible() then Draw() end
		end
		ask:Hide()
		answer(said)
		Next()
	end
	ask:Show()
end

local function AskRaid(key, name, answer)
	Ask(key, "Record this raid?", name .. "\nBoss timers, damage and healing here, and the game's combat log file (Logs\\WoWCombatLog.txt).", "Record", "Not now", answer)
end
-- out of a raid (or the test of it, where the file is off already)
function F.AskOut(test)
	if ask and ask:IsShown() and ask.key == "raidOut" then return end
	Ask(test and "test" or "raidOut", "Done with the raid?", (test and "This is a test.\n" or "") .. "The game's combat log file is still on. Do you want to turn it off?", "Turn it off", "Keep it on", function(said)
		if test then K.Say(said and "test: this turns the combat log file off." or "test: this keeps the combat log file on, until you leave the game or the next raid is over.")
		elseif said then F.RaidOff()
		else ShaggyAnalyticsDB.keepLog = true K.Say("the combat log file stays on. /combatlog turns it off.") end
		-- (this was a click: the raid can be saved with it)
		if not test and saving and not InCombatLockdown() then saving = nil ReloadUI() end
	end)
end
local function AskDungeon(key, name, answer)
	Ask(key, "Record this dungeon?", name .. "\nIt ends when the last boss dies, and takes the place of the last run you recorded here.", "Record", "Not now", answer,
		key == "enter" and Dungeon(name) or true)
end
-- the dungeons with an answer of their own: how many; and forgetting them all
function F.KeptDungeons()
	local n = 0
	for _ in pairs(type(ShaggyAnalyticsDB.enterHere) == "table" and ShaggyAnalyticsDB.enterHere or {}) do n = n + 1 end
	return n
end
function F.AskEverywhere() ShaggyAnalyticsDB.enterHere = nil end
function F.AskTest(dungeon)
	if dungeon then
		AskDungeon("test", "Utgarde Keep - 5 Player (this is a test)", function(said) K.Say(said and "test: in a dungeon it would record from here on." or "test: \"Not now\" records nothing.") end)
		return
	end
	AskRaid("test", "Ulduar - 25 Player (this is a test)", function(said)
		if said then F.RaidTest() else K.Say("test: \"Not now\" records nothing.") end
	end)
end

local function Record(name)
	Listen(true)
	if book then book.file = ShaggyAnalyticsDB.raidOn end
	K.Say("recording " .. name .. ". It ends with the last boss, or when you leave.")
end
local resume                              -- it was listening when the interface was loaded again
local function Arrived()
	-- (a ghost on the way back to its body has not left)
	if UnitIsDeadOrGhost("player") then return end
	local d = ShaggyAnalyticsDB
	local name, inst = Place()
	local was = d.where
	d.where = inst and name or nil
	if select(2, GetInstanceInfo()) == "raid" then Hush("raidOut") end
	F.Raid()
	local _, kind = GetInstanceInfo()
	local raid = kind == "raid"
	if not raid then Hush("raidLog") end
	if resume then
		local roaming = resume == "roam"
		resume = nil
		if roaming or inst and was == name then
			Listen(true, roaming)
			K.Say("still recording. /san events stop ends it.")
			return
		end
	end
	if on then
		if book and book.place == name then return end
		if roam then Shut() Write(name, inst, raid) if page then Draw() end return end
		if book then book.away = true end
		Listen(false)
	end
	if inst then
		saving = nil
		Hush("save")
		if was == name then return end
		local r = Open(name, inst, raid)
		if r and r.away and time() - (r.last or 0) < BACK then
			if raid and r.file then F.Raid(true) end
			Listen(true)
			K.Say("recording goes on: " .. name .. ".")
			return
		end
		if raid then
			-- raids have a setting of their own, for the recording and the game's combat log file together
			if d.no and d.no.place == name and time() - d.no.at < BACK or d.raidLog == "off" then return end
			if d.raidLog == "on" then Record(name) return end
			AskRaid("raidLog", name, function(said)
				if said then
					local now, still = Place()
					if still then F.Raid(true) Record(now) end
				else d.no = { place = name, at = time() } end
			end)
			return
		end
		if d.no and d.no.place == name and time() - d.no.at < BACK then return end
		-- (the answer kept for this dungeon alone comes before the one for all of them)
		local here = type(d.enterHere) == "table" and d.enterHere[Dungeon(name)]
		if here == "never" then return end
		if here == "always" then Record(name) return end
		if d.enter == "never" then return end
		if d.enter == "always" then Record(name) return end
		AskDungeon("enter", name, function(said)
			if said then
				local now, still = Place()
				if still then Record(now) end
			else d.no = { place = name, at = time() } end
		end)
	else
		Hush("enter")
		-- out of a dungeon with a finished run: the game writes to disk only when the interface is loaded again, so that is done here
		-- (a raid is saved each time: it goes on another day more often than not)
		if was and unsaved and d.leave ~= "never" and book and (book.done or book.raid) and book.place == was then saving = was end
	end
end

local keeper = CreateFrame("Frame")
local wait
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD", "PLAYER_UNGHOST", "PLAYER_ALIVE" }) do keeper:RegisterEvent(e) end
local look = 0
keeper:SetScript("OnUpdate", function(_, s)
	look = look + s
	if look > 0.5 then
		look = 0
		-- a fight begins and ends with the group, not with you alone
		if on and book and not book.done then
			F.Look(GetTime())
			if F.Fighting() then Pull(GetTime())
			elseif pulled and not InCombatLockdown() then pulled, ended = nil, GetTime() F.Close(ended) dirty = true end
		end
	end
	if saving and not InCombatLockdown() and not (ask and ask:IsShown()) then
		-- (the game lets an addon load the interface again only when something is clicked: so it takes a button)
		local name = saving
		saving = nil
		Ask("save", "Save the recording?", name .. "\nIt is kept until you leave the game, and saved then or with a /reload. Saving now takes a few seconds.", "Save now", "Later", function(said) if said then ReloadUI() end end)
	end
	if wait then
		wait = wait - s
		if wait <= 0 then wait = nil Arrived() end
	end
	if ending and GetTime() >= ending and not (book and not book.done and F.Fighting()) then
		-- the last boss is dead, and nobody of the group is fighting any more
		ending = nil
		if book then
			F.Stop(GetTime())
			pulled = nil
			book.long, book.last = floor(Long(book) + 0.5), time()
			book.done = true
			local name = book.place
			if not roam then Listen(false) end
			K.Say("the last boss is dead: the recording of " .. name .. " is finished." .. (book and book.inst and ShaggyAnalyticsDB.leave ~= "never" and " You can save it as you leave." or ""))
			if page and page:IsVisible() then Draw() end
		end
	end
end)
keeper:SetScript("OnEvent", function(_, event)
	DB()
	local d = ShaggyAnalyticsDB
	if event == "PLAYER_LOGIN" then
		-- the timers from before each run was kept by itself
		if type(d.timers) == "table" then
			local of = {}
			for key, t in pairs(d.timers) do
				local inst = tostring(t.place):find(" Player", 1, true) ~= nil
				local name = inst and t.place or OUT
				local r = of[name]
				if not r then
					r = { place = name, inst = inst or nil, at = time(), last = 0, long = 0, timers = {} }
					of[name] = r
					d.runs[#d.runs + 1] = r
				end
				r.timers[key] = t
			end
			d.timers = nil
		end
		if d.listening and time() - d.listening < 180 then resume = d.roam and "roam" or "run" end
		if not resume and d.where and not (d.listening and time() - d.listening < 180) then
			-- (back after a while: the dungeon you log in to is asked about again; a /reload in one is not)
			if time() - (d.left or 0) > 180 then d.where = nil end
		end
		for _, r in ipairs(d.runs) do
			r.lines = nil
			-- (the first runs took a hunter's Feign Death for a death)
			if not r.v then
				r.v = 2
				for _, x in ipairs(r.fights or {}) do
					for k = #x.deaths, 1, -1 do if not x.deaths[k][3] and r.class and r.class[x.deaths[k][2]] == "HUNTER" then tremove(x.deaths, k) end end
				end
			end
		end
		F.fresh = time() - (d.left or 0) > 180
		d.listening, d.roam = nil, nil
	elseif event == "PLAYER_LOGOUT" then
		d.left = time()
		d.listening, d.roam = on and time() or nil, on and roam or nil
		Shut()
	else
		wait = event == "PLAYER_ENTERING_WORLD" and 2 or 1
	end
end)

StaticPopupDialogs["SHAGGYANALYTICS_START"] = {
	text = "Are you sure you want to start recording?\n\n%s\n\nWith the first fight it takes the place of the last run recorded here.", button1 = YES, button2 = NO,
	OnAccept = function() if not on then ByHand(true) end end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs["SHAGGYANALYTICS_RUNS"] = {
	text = "Delete every recorded run? This cannot be undone.", button1 = YES, button2 = NO,
	OnAccept = function()
		if on then Listen(false) end
		wipe(ShaggyAnalyticsDB.runs)
		wipe(log)
		first, count, picked, book, seen, which = 1, 0, nil, nil, nil, nil
		if page then Draw() end
	end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-- /sanalytics events [start | stop | clear]
function SA.EventsCommand(rest)
	if rest == "start" or rest == "stop" then
		ByHand(rest == "start")
		K.Say(on and "recording. /san events shows what was heard." or "not recording any more. /san events shows what was heard.")
	elseif rest == "clear" then StaticPopup_Show("SHAGGYANALYTICS_RUNS")
	else SA.Open("events") end
end
