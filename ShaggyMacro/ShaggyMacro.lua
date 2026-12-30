--[[
	ShaggyMacro - long macros and one-button sequences for World of Warcraft 3.3.5a.  By Shaggy.

	Every macro you write here lives on its own hidden button, so it can be far longer than the game's 255
	characters (a very long one is spread over several buttons). "Put on bar" makes a small normal macro that
	presses that button, and hands it to your cursor to drop on an action bar.

	A macro becomes a SEQUENCE when it has a #sequence line. Each press then runs the NEXT step:

	  #showtooltip            <- lines above #sequence go on the action-bar macro itself (icon, tooltip)
	  #sequence
	  #reset combat           <- optional: back to step 1 when combat ends
	  #reset [mod:shift]      <- optional: back to step 1 while these conditions are true
	  #reset 10               <- optional: back to step 1 if you haven't pressed it for 10 seconds
	  #gcd                    <- optional: during the global cooldown the button waits at its step, however often it is
	                             pressed; the moment it is over the step is tried. (See GCD further down for how it knows)
	  #hold 1.5               <- optional: stay on each step for 1.5 s, however often it is pressed. Keeps the order
	                             strictly, but a step that is on cooldown then holds up the others as long
	  #clear                  <- optional: no red error text while you press it (works in a plain macro too)
	  #pre                    <- optional: lines run on EVERY press, before the step
	  /startattack
	  #steps                  <- one line = one step
	  /cast Spell A
	  /cast Spell B
	  /cast Spell C
	  #loop 2                 <- optional: after the last step go back to step 2 (step 1 = opener)
	  #post                   <- optional: lines run on EVERY press, after the step
	  /use 13

	The game only lets one global-cooldown spell start per press and no addon can check cooldowns or procs in
	combat, so a step that can't be cast is skipped over by simply pressing again - a sequence never gets stuck.
	For the same reason a plain /cast under #pre would stand in the way of every step (when it can't be cast, the
	game does not get to the step), so it takes turns with the steps instead: one press for it, the next for a step.

	/sm or /smacro opens the window.  /smacro help shows the format.  /smacro import copies the macros you had in
	Super Duper Macro (from its saved data; it does not need to be installed).

	The idea of stepping through a list on one button comes from GnomeSequencer (semlar) and GSE - Gnome Sequencer
	Enhanced (TimothyLuke); running long macros through a hidden button is the approach Super Duper Macro
	(hypehuman) made popular. No code from any of them is used here.
	Uses no Blizzard dropdown menus.
]]
if ShaggyMacro_Toggle then return end   -- already loaded (the pack module and the standalone addon are the same code)
local VERSION = GetAddOnMetadata and GetAddOnMetadata("ShaggyMacro", "Version") or "?"
local MAXTEXT = 1023          -- longest macro text one press of a button can run
local MAXREAL = 255           -- longest text of a normal macro
local PREFIX = "ShaggyMacroBtn"

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffShaggyMacro|r: " .. msg) end
local function Trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
local function BtnName(id) return PREFIX .. id end

local function DB()
	if type(ShaggyMacroDB) ~= "table" then ShaggyMacroDB = {} end
	local d = ShaggyMacroDB
	if type(d.macros) ~= "table" then d.macros = {} end
	if type(d.nextId) ~= "number" then d.nextId = 1 end
	return d
end

------------------------------------------------------------------------
-- things that must wait until combat ends (buttons are protected in combat)
------------------------------------------------------------------------
local waiting = {}
local function Safe(fn)
	if InCombatLockdown() then waiting[#waiting + 1] = fn return false end
	fn()
	return true
end

------------------------------------------------------------------------
-- reading a macro's text
------------------------------------------------------------------------
-- a comment: "--" and what follows it, on a line of its own or after a command. Returns where it starts
local function Comment(line)
	if line:find("^%s*%-%-") then return (line:find("%-%-")) end
	local at = line:find("%s%-%-")
	return at and at + 1
end
-- returns: head (lines for the action-bar macro), seq (nil for a plain macro), body (text of a plain macro), and whether it
-- has a #clear line (anywhere)
local function Parse(text)
	local head, seq, sec, found = {}, { pre = {}, steps = {}, post = {} }, "steps", false
	local lines, clear = {}, false
	for line in (text or ""):gmatch("[^\r\n]+") do
		local at = Comment(line)
		if at then line = line:sub(1, at - 1):gsub("%s+$", "") end
		if Trim(line):lower() == "#clear" then clear = true
		elseif line ~= "" then lines[#lines + 1] = line end
	end
	for _, line in ipairs(lines) do
		local t = Trim(line)
		local low = t:lower()
		if not found then
			if low == "#sequence" then found = true else head[#head + 1] = line end
		elseif low == "#pre" or low == "#steps" or low == "#post" then
			sec = low:sub(2)
		elseif low:match("^#hold") then
			seq.gcd = tonumber(low:match("^#hold%s+([%d%.]+)"))
		elseif low:match("^#gcd") then
			seq.wait = true
		elseif low:match("^#loop") then
			seq.loop = tonumber(low:match("^#loop%s+(%d+)"))
		elseif low:match("^#reset") then
			local arg = t:match("^#%a+%s+(.+)$")
			if arg and arg:lower() == "combat" then
				seq.combat = true
			elseif arg and tonumber(arg) and tonumber(arg) > 0 then
				seq.idle = tonumber(arg)
			elseif arg and arg:find("^%[") then
				seq.reset = arg .. " reset"
			end
		elseif t ~= "" then
			table.insert(seq[sec], t)
		end
	end
	if found then return head, seq, nil, clear end
	-- (see TakeTurns for what happens to the steps next)
	-- a plain macro: leading #show / #showtooltip lines belong on the action-bar macro, the rest runs on the button
	local top, body, inHead = {}, {}, true
	for _, line in ipairs(lines) do
		if inHead and Trim(line):lower():match("^#show") then top[#top + 1] = line else inHead = false body[#body + 1] = line end
	end
	return top, nil, table.concat(body, "\n"), clear
end

------------------------------------------------------------------------
-- the hidden buttons
------------------------------------------------------------------------
-- plain casts under #pre get presses of their own, between the steps.
-- returns: the lines for every press, the list of { text, true when it is one of those casts }, how many go before each step
local function TakeTurns(seq)
	local every, casts, list = {}, {}, {}
	for _, line in ipairs(seq.pre) do
		if line:lower():match("^/cast%s") and not line:find("[", 1, true) then casts[#casts + 1] = line
		else every[#every + 1] = line end
	end
	for _, s in ipairs(seq.steps) do
		for _, c in ipairs(casts) do list[#list + 1] = { c, true } end
		list[#list + 1] = { s }
	end
	return every, list, #casts
end

-- Protected code can't read the time (it has no GetTime), so the header counts for it: the game's own state driver sets
-- "tick" to 1 on each of its rounds, about five a second and in combat too, and this puts it back to 0 for the next one.
local TICK = [=[
	if newstate == "1" then
		T = (T or 0) + 1
		self:SetAttribute("state-tick", "0")
	end
]=]
-- GCD. Protected code can't ask for a cooldown either. But the game's own stance bar (auras, forms, presences, stances)
-- draws the global cooldown on its buttons, with code of the game that also runs in a fight: the sweep on its first button
-- is shown while there is one. A protected frame of ours inside the sweep makes the sweep itself count as protected, and
-- then protected code may ask whether it is shown. For paladins, druids and priests in Shadowform (the other classes' stance
-- buttons don't show it: see "The other classes" below).
-- Two more things. The sweep stays for another second after it is over (its closing flash), until the game next looks at
-- its stance bar; and the game looks on any event that bar is told of. So the bar is told of every macro line that is run,
-- and the macro on the action bar runs an empty line first (a click on a button that does nothing): by the time it gets to
-- ours, the game has just looked.
local NOP = "ShaggyMacroNop"
local sweep
local function Sweep()
	if sweep == nil then
		sweep = false
		local s = rawget(_G, "ShapeshiftButton1Cooldown")
		if s then
			CreateFrame("Frame", "ShaggyMacroSweep", s, "SecureFrameTemplate")
			if s:IsProtected() and ShapeshiftBarFrame then
				sweep = s
				CreateFrame("Button", NOP, nil, "SecureActionButtonTemplate")
				ShapeshiftBarFrame:RegisterEvent("EXECUTE_CHAT_LINE")
			end
		end
	end
	-- (only where that first button shows nothing but the global cooldown)
	local _, class = UnitClass("player")
	if class ~= "PALADIN" and class ~= "DRUID" and class ~= "PRIEST" then return end
	return sweep and (GetNumShapeshiftForms() or 0) > 0 and sweep or nil
end
-- The other classes: the game's own action buttons show the global cooldown too. For the moment of a press, one of them
-- (a button of the game's stance action bar) is turned to a slot of yours that holds a spell with no cooldown of its own;
-- turning it makes the game look at that spell's cooldown there and then, and what its sweep shows is the global cooldown.
-- Then it is turned back, before anything is drawn. These are spells that do (by number, so that it works in any language):
local PLAIN = {
	WARRIOR = { 772, 1464, 20243, 7386, 6673, 1160, 1715, 469, 34428, 5308 },
	ROGUE = { 1752, 1329, 16511, 53, 2098, 5171, 1943, 8676, 32645, 8647 },
	DEATHKNIGHT = { 47541, 49143 },
	SHAMAN = { 403, 331, 8004, 1064, 324, 8017, 8024, 8232, 8075, 5394, 3599 },
	HUNTER = { 56641, 1978, 1130 },
	MAGE = { 116, 133, 30451, 44614, 30455, 2948, 1459, 11366, 44457 },
	WARLOCK = { 686, 348, 172, 980, 29722, 30108, 1454, 5676 },
	PRIEST = { 585, 589, 2050, 2061, 139, 34914, 15407, 48045, 1243 },
	DRUID = { 8921, 5176, 2912, 774, 5221, 1822, 33745, 5570, 1126, 50464 },
	PALADIN = { 19750, 635, 20165, 20166, 21084, 19740, 19742, 4987, 53563, 31801, 20375 },
}
local plain   -- their names
-- the spell a slot of your bars holds: itself, or a macro that always shows the same one
local function SlotSpell(slot)
	local kind, id, book, spell = GetActionInfo(slot)
	if kind == "spell" then
		if spell and spell > 0 then return (GetSpellInfo(spell)) end
		return id and id > 0 and (GetSpellName(id, book or "spell")) or nil
	elseif kind == "macro" then
		local _, _, body = GetMacroInfo(id)
		local s = body and body:match("^#showtooltip ([^\n%[;,]+)")
		return s and Trim(s:gsub("%(.-%)%s*$", ""))
	end
end
local watchSlot, useSlot   -- the slot in use; useSlot: paladins and the like use this way too (/smacro gcdtest)
local function FindSlot()
	if not plain then
		plain = {}
		for _, id in ipairs(PLAIN[select(2, UnitClass("player"))] or {}) do
			local n = GetSpellInfo(id)
			if n then plain[n] = true end
		end
	end
	if watchSlot and plain[SlotSpell(watchSlot) or ""] then return watchSlot end
	watchSlot = nil
	for slot = 1, 120 do
		if plain[SlotSpell(slot) or ""] then watchSlot = slot break end
	end
	return watchSlot
end
-- returns: the sweep to look at, the game's button it is on, the page to turn it to (nil when there is no such spell)
local function SlotSweep()
	local slot = FindSlot()
	if not slot then return end
	local n = "BonusActionButton" .. ((slot - 1) % 12 + 1)
	local b, cd = rawget(_G, n), rawget(_G, n .. "Cooldown")
	if not b or not cd then return end
	if not cd:IsProtected() then CreateFrame("Frame", "ShaggyMacroSweep" .. n, cd, "SecureFrameTemplate") end
	if cd:IsProtected() then return cd, b, math.floor((slot - 1) / 12) + 1 end
end
-- runs inside the game's protected code on every press of a sequence button, before the press does its work
local SNIPPET = [=[
	local n = self:GetAttribute("smq_n") or 0
	if n < 1 then return end
	local i = self:GetAttribute("smq_i") or 1
	local now = (T or 0) * 0.21   -- seconds, see TICK
	local reset
	local r = self:GetAttribute("smq_reset")
	if r and SecureCmdOptionParse(r) then i = 1 reset = true end
	local idle = self:GetAttribute("smq_idle")
	if idle then
		local last = self:GetAttribute("smq_last")
		if last and now - last > idle then i = 1 reset = true end
		self:SetAttribute("smq_last", now)
	end
	local pre, post = self:GetAttribute("smq_pre") or "", self:GetAttribute("smq_post") or ""
	local gcd = self:GetAttribute("smq_gcd")
	if gcd and not reset then
		local adv, cur = self:GetAttribute("smq_adv"), self:GetAttribute("smq_cur")
		if adv and cur and not self:GetAttribute("smq_x" .. cur) and now - adv < gcd then
			-- pressed again within the #hold time: run the same step again instead of moving on
			self:SetAttribute("macrotext", pre .. (self:GetAttribute("smq_s" .. cur) or "") .. post)
			return
		end
	end
	if i > n then i = 1 end
	if self:GetAttribute("smq_wait") then
		local g, page = self:GetFrameRef("sweep"), self:GetAttribute("smq_page")
		local busy
		if page then
			-- turn the game's button to your spell (from another page, so that it looks anew), look, and turn it back
			local b = self:GetFrameRef("game")
			local was = b:GetAttribute("actionpage")
			b:SetAttribute("actionpage", page == 1 and 2 or 1)
			b:SetAttribute("actionpage", page)
			busy = g:IsShown() and true or false
			b:SetAttribute("actionpage", was)
		else
			busy = g and g:IsShown() and true or false
		end
		self:SetAttribute("smq_busy", busy)
		if not busy then
			self:SetAttribute("smq_since", nil)
			self:SetAttribute("smq_stale", nil)
		elseif not self:GetAttribute("smq_stale") then
			local since = self:GetAttribute("smq_since") or now
			self:SetAttribute("smq_since", since)
			if now - since < 8 then
				-- the global cooldown is on: try this step (it may just be over), and stay at it
				self:SetAttribute("macrotext", pre .. (self:GetAttribute("smq_s" .. i) or "") .. post)
				self:SetAttribute("smq_cur", i)
				return
			end
			-- longer than several of them: the sweep was not taken away. Go on without it until it is
			self:SetAttribute("smq_stale", true)
		end
	end
	self:SetAttribute("macrotext", pre .. (self:GetAttribute("smq_s" .. i) or "") .. post)
	self:SetAttribute("smq_cur", i)
	self:SetAttribute("smq_adv", now)
	i = i + 1
	if i > n then i = self:GetAttribute("smq_loop") or 1 end
	self:SetAttribute("smq_i", i)
]=]

local header, ticking
local wrapped, combatReset, idleReset, lastPress = {}, {}, {}, {}
local Pressed   -- set while /smacro watch is on
local clears = {}       -- button name -> true: its macro has a #clear line
local pressedAt = -9    -- when one of those was last pressed (see "red text")
local ClearErrors       -- takes away the red text that is already there

-- (re)builds the button of one macro. Out of combat only. Returns a list of problems found in the text.
local function Build(m)
	local notes = {}
	local name = BtnName(m.id)
	if not header then
		header = CreateFrame("Frame", "ShaggyMacroHeader", UIParent, "SecureHandlerStateTemplate")
		header:SetAttribute("_onstate-tick", TICK)
	end
	local f = _G[name] or CreateFrame("Button", name, nil, "SecureActionButtonTemplate")
	f:SetAttribute("type", "macro")
	if not wrapped[name] then
		SecureHandlerWrapScript(f, "OnClick", header, SNIPPET)
		f:HookScript("PreClick", function() if clears[name] then pressedAt = GetTime() ClearErrors() end end)   -- (before the spell is tried)
		f:HookScript("OnClick", function(self) lastPress[name] = GetTime() if Pressed then Pressed(self, name) end end)
		wrapped[name] = true
	end
	local head, seq, body, clear = Parse(m.text)
	clears[name] = clear or nil
	combatReset[name], idleReset[name] = nil, nil
	if not seq then
		f:SetAttribute("smq_n", 0)
		if #body <= MAXTEXT then
			f:SetAttribute("macrotext", body)
			return notes, head
		end
		-- longer than one button can run: spread the lines over several, and let this one press them in turn
		local parts, part = {}, ""
		for line in body:gmatch("[^\r\n]+") do
			if #line > MAXTEXT then notes[#notes + 1] = ("one line is %d characters too long and is left out."):format(#line - MAXTEXT)
			elseif #part + #line + 1 > MAXTEXT then parts[#parts + 1] = part part = line
			else part = part == "" and line or (part .. "\n" .. line) end
		end
		if part ~= "" then parts[#parts + 1] = part end
		local press = {}
		for i, text in ipairs(parts) do
			local pn = name .. "Part" .. i
			local p = _G[pn] or CreateFrame("Button", pn, nil, "SecureActionButtonTemplate")
			p:SetAttribute("type", "macro")
			p:SetAttribute("macrotext", text)
			press[i] = "/click " .. pn
		end
		f:SetAttribute("macrotext", table.concat(press, "\n"))
		return notes, head
	end
	if #seq.steps == 0 then
		f:SetAttribute("smq_n", 0)
		f:SetAttribute("macrotext", "")
		notes[#notes + 1] = "the sequence has no steps (put one /command per line under #sequence or #steps)."
		return notes, head
	end
	local every, list, turns = TakeTurns(seq)
	local pre = #every > 0 and (table.concat(every, "\n") .. "\n") or ""
	local post = #seq.post > 0 and ("\n" .. table.concat(seq.post, "\n")) or ""
	for i, s in ipairs(seq.steps) do
		local over = #pre + #s + #post - MAXTEXT
		if over > 0 then notes[#notes + 1] = ("step %d (with #pre / #post) is %d characters too long."):format(i, over) end
	end
	local loop = seq.loop
	if loop and (loop < 1 or loop > #seq.steps) then
		notes[#notes + 1] = ("#loop %d is not a step number (1-%d); using 1."):format(loop, #seq.steps)
		loop = nil
	end
	local old = f:GetAttribute("smq_n") or 0
	for i = #list + 1, old do f:SetAttribute("smq_s" .. i, nil) f:SetAttribute("smq_x" .. i, nil) end
	for i, s in ipairs(list) do f:SetAttribute("smq_s" .. i, s[1]) f:SetAttribute("smq_x" .. i, s[2]) end
	if (seq.gcd or seq.idle or seq.wait) and not ticking then
		ticking = true
		RegisterStateDriver(header, "tick", "1")
	end
	f:SetAttribute("smq_pre", pre)
	f:SetAttribute("smq_post", post)
	f:SetAttribute("smq_n", #list)
	f:SetAttribute("smq_loop", ((loop or 1) - 1) * (turns + 1) + 1)
	f:SetAttribute("smq_reset", seq.reset)
	f:SetAttribute("smq_idle", seq.idle)
	f:SetAttribute("smq_last", nil)
	f:SetAttribute("smq_gcd", seq.gcd)
	local s, game, page
	if seq.wait then
		s = not useSlot and Sweep() or nil
		if not s then s, game, page = SlotSweep() end
	end
	if s then SecureHandlerSetFrameRef(f, "sweep", s) end
	if game then SecureHandlerSetFrameRef(f, "game", game) end
	f:SetAttribute("smq_page", page)
	if seq.wait and not s then
		local names = {}
		for n in pairs(plain or {}) do names[#names + 1] = n end
		table.sort(names)
		notes[#notes + 1] = "#gcd needs a spell without a cooldown of its own somewhere on your action bars. Any of these will do: " .. table.concat(names, ", ") .. ". Until then every press goes on to the next step."
	end
	f:SetAttribute("smq_wait", s and true or nil)
	f:SetAttribute("smq_since", nil)
	f:SetAttribute("smq_stale", nil)
	f:SetAttribute("smq_adv", nil)
	f:SetAttribute("smq_cur", nil)
	f:SetAttribute("smq_i", 1)
	f:SetAttribute("macrotext", "")
	combatReset[name], idleReset[name] = seq.combat, seq.idle
	return notes, head
end

-- a deleted macro's button can't be destroyed, so it is emptied
local function Empty(id)
	local name = BtnName(id)
	local f = _G[name]
	if f then f:SetAttribute("smq_n", 0) f:SetAttribute("macrotext", "") end
	combatReset[name], idleReset[name], clears[name] = nil, nil, nil
end

------------------------------------------------------------------------
-- the normal macro that presses the button (the thing you put on a bar)
------------------------------------------------------------------------
local function ClickLine(id) return "/click " .. BtnName(id) end
local function FindReal(id)
	local tag = ClickLine(id) .. "\n"
	for i = 1, 54 do
		local name, _, body = GetMacroInfo(i)
		if name and body and (body .. "\n"):find(tag, 1, true) then return i end
	end
end
local function RealBody(m, head)
	local click = ClickLine(m.id)
	local _, seq = Parse(m.text)
	if seq and seq.wait and not useSlot and Sweep() then click = "/click " .. NOP .. "\n" .. click end   -- (see GCD)
	local out, room = {}, MAXREAL - #click
	for _, line in ipairs(head or {}) do
		if #line + 1 <= room then out[#out + 1] = line room = room - #line - 1 end
	end
	out[#out + 1] = click
	return table.concat(out, "\n")
end
local function RealName(m)
	local n = Trim(m.name or "")
	if n == "" then n = "ShaggyMacro" end
	return n:sub(1, 16)
end
-- keeps an existing action-bar macro in step with the text; with create = true makes one. Returns its index.
local function SyncReal(m, head, create)
	local idx = FindReal(m.id)
	local body = RealBody(m, head)
	if idx then
		EditMacro(idx, RealName(m), nil, body)   -- nil = keep the icon you picked for it
		return FindReal(m.id)
	end
	if not create then return end
	local account, own = GetNumMacros()
	if m.char then
		if (own or 0) >= 18 then return nil, "this character's macro list is full (18). Delete one in /macro first." end
	elseif account >= 36 then return nil, "your general macro list is full (36). Delete one in /macro first." end
	CreateMacro(RealName(m), 1, body, m.char and 1 or nil)
	return FindReal(m.id)
end

------------------------------------------------------------------------
-- saving, deleting
------------------------------------------------------------------------
local Refresh   -- the window, further down
local function ById(id) for _, m in ipairs(DB().macros) do if m.id == id then return m end end end

-- builds the button now, or as soon as combat ends; says what is wrong with the text, if anything
local function Apply(m, quiet)
	local done = Safe(function()
		local notes, head = Build(m)
		SyncReal(m, head, false)
		if not quiet then for _, n in ipairs(notes) do Print(("\"%s\": %s"):format(m.name, n)) end end
	end)
	return done
end

local me   -- "Name - Realm" of who is playing
local function Me()
	me = me or ((UnitName("player") or "?") .. " - " .. (GetRealmName() or "?"))
	return me
end

-- is this macro for who is playing? (some are for one character only, the rotations for one class)
local function Mine(m)
	return (not m.char or m.char == Me()) and (not m.class or m.class == select(2, UnitClass("player")))
end

local function NewMacro(name, text, class)
	local d = DB()
	local m = { id = d.nextId, name = name or ("Macro " .. d.nextId), text = text or "", class = class }
	d.nextId = d.nextId + 1
	d.macros[#d.macros + 1] = m
	Apply(m, true)
	return m
end

local EXAMPLE = table.concat({
	"#showtooltip Spell A -- icon on your bar",
	"#clear -- no red error text while you press it",
	"#sequence -- one step on every press",
	"#reset combat -- step 1 again after a fight",
	"#pre -- lines below run on every press",
	"/startattack -- attack your target",
	"#steps -- the steps begin here",
	"/cast Spell A -- step 1, the opener",
	"/cast Spell B -- step 2",
	"/cast Spell C -- step 3",
	"#loop 2 -- after step 3 go back to step 2",
}, "\n")
-- the example as it was in earlier versions: replaced where it was left as it came
local OLD_EXAMPLE = {
	["#showtooltip\n#sequence\n#reset combat\n#gcd 1.5\n#pre\n/startattack\n#steps\n/cast Spell A\n/cast Spell B\n/cast Spell C\n#loop 2"] = true,
	["#showtooltip\n#sequence\n#reset combat\n#pre\n/startattack\n#steps\n/cast Spell A\n/cast Spell B\n/cast Spell C\n#loop 2"] = true,
	[(EXAMPLE:gsub("#clear[^\n]*\n", ""))] = true,
}
-- the example is in the list from the start: put there once, so that it stays away when it is deleted
local function AddExample()
	local d = DB()
	for _, m in ipairs(d.macros) do if OLD_EXAMPLE[m.text] then m.text = EXAMPLE Apply(m, true) end end
	-- (it was called "Example" before: renamed once, so that it stands at the top of the list)
	if not d.exampleFirst then
		d.exampleFirst = true
		for _, m in ipairs(d.macros) do if m.name == "Example" then m.name = "1. Example" Apply(m, true) break end end
	end
	if d.example then return end
	d.example = true
	for _, m in ipairs(d.macros) do if m.name:lower():find("^1?%.?%s*example$") then return end end
	NewMacro("1. Example", EXAMPLE)
end

-- The "Hide error text" tick was for all macros at once; now a #clear line says it for each. The macros that were there when
-- the tick went are given that line once, so that they stay as quiet as they were (not if the tick was off).
local function AddClear()
	local d = DB()
	if d.clearLine then return end
	d.clearLine = true
	local quiet = not d.allErrors
	d.allErrors = nil
	if not quiet then return end
	for _, m in ipairs(d.macros) do
		local _, seq, body, has = Parse(m.text)
		if not has and (seq or body ~= "") then
			-- under the #showtooltip line, if it begins with one
			local first, rest = m.text:match("^(%s*#[sS][hH][oO][wW][^\r\n]*)(.*)$")
			m.text = first and (first .. "\n#clear" .. rest) or ("#clear\n" .. m.text)
			if Mine(m) then Apply(m, true) end
		end
	end
end

-- the rotations of your class (Rotations.lua): put into the list once, so that they stay away when they are deleted.
-- With again = true those that are missing come back. Returns how many were added
local function AddRotations(again)
	local d, _, class = DB(), UnitClass("player")
	local set = class and type(ShaggyMacroRotations) == "table" and ShaggyMacroRotations[class]
	if type(d.rotations) ~= "table" then d.rotations = {} end
	if not set or (d.rotations[class] and not again) then return 0 end
	d.rotations[class] = true
	local have, added = {}, 0
	for _, m in ipairs(d.macros) do if m.class == class or m.was == class then have[m.name] = true end end
	for _, r in ipairs(set) do
		if not have[r[1]] then NewMacro(r[1], (r[2]:gsub("^(#show[^\n]*\n)", "%1#clear\n")), class) added = added + 1 end
	end
	return added
end

local function DeleteMacro_(m)
	local d = DB()
	for i, x in ipairs(d.macros) do if x == m then table.remove(d.macros, i) break end end
	Safe(function()
		Empty(m.id)
		local idx = FindReal(m.id)
		if idx then DeleteMacro(idx) end
	end)
end

------------------------------------------------------------------------
-- resets that happen outside a press
------------------------------------------------------------------------
local tick = 0
local lookAgain = true
local worker = CreateFrame("Frame")
worker:SetScript("OnUpdate", function(_, elapsed)
	tick = tick + elapsed
	if tick < 1 then return end
	tick = 0
	if InCombatLockdown() then return end
	if lookAgain then
		-- your bars changed: is the spell #gcd looks at still where it was?
		lookAgain = nil
		local old = watchSlot
		if (useSlot or not Sweep()) and (FindSlot() ~= old or not old) then
			for _, m in ipairs(DB().macros) do
				local _, seq = Parse(m.text)
				if seq and seq.wait and Mine(m) then Apply(m, true) end
			end
		end
	end
	local now = GetTime()
	for name, secs in pairs(idleReset) do
		local f, last = _G[name], lastPress[name]
		if f and last and now - last > secs and f:GetAttribute("smq_i") ~= 1 then
			f:SetAttribute("smq_i", 1)
			f:SetAttribute("smq_adv", nil)
			lastPress[name] = nil
		end
	end
end)
worker:RegisterEvent("PLAYER_LOGIN")
worker:RegisterEvent("PLAYER_REGEN_ENABLED")
worker:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
worker:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
worker:RegisterEvent("UPDATE_MACROS")
worker:SetScript("OnEvent", function(_, event)
	if event == "ACTIONBAR_SLOT_CHANGED" or event == "UPDATE_MACROS" then lookAgain = true return end
	if event == "PLAYER_LOGIN" then
		for _, m in ipairs(DB().macros) do if Mine(m) then Apply(m, true) end end
		AddExample()
		AddClear()
		AddRotations()
		return
	end
	if event == "UPDATE_SHAPESHIFT_FORMS" then
		-- the stance bar can come a moment after you do: the macros with #gcd that had to go without it
		if not Sweep() then return end
		for _, m in ipairs(DB().macros) do
			local f, _, seq = _G[BtnName(m.id)], Parse(m.text)
			if Mine(m) and f and seq and seq.wait and not f:GetAttribute("smq_wait") then Apply(m, true) end
		end
		return
	end
	-- combat ended: #reset combat, then whatever was waiting
	for name, on in pairs(combatReset) do
		local f = on and _G[name]
		if f then f:SetAttribute("smq_i", 1) f:SetAttribute("smq_adv", nil) end
	end
	local list = waiting
	waiting = {}
	for _, fn in ipairs(list) do fn() end
	if #list > 0 and Refresh then Refresh() end
end)

------------------------------------------------------------------------
-- help, import
------------------------------------------------------------------------
-- what the help window says: a heading, or { what is written, what it does }
local HELP = {
	"Macros",
	{ "New", "Starts a macro. Give it a name, write one /command per line, then Save." },
	{ "Put on bar", "Makes a small macro that runs this one and puts it on your cursor. Drop it on an action bar." },
	{ "Length", "As long as you like; the game's own macros stop at 255 characters." },
	{ "Class specific", "Keeps a macro for characters of this class. \"This character\" keeps it for one." },
	{ "Rotations", "One for each spec of your class, for level 80, is in the list. The grey line says what to press by hand. /sm rotations brings back deleted ones." },
	{ "#clear", "A line of its own, anywhere in any macro: no red error text while you press that macro, whatever the error is." },
	"Sequences: one button, the next step on every press",
	{ "#sequence", "Makes the macro a sequence. Every line under it is one step. What stands above it stays on the action bar macro, such as #showtooltip Spell Name." },
	{ "#pre", "The lines under it run on every press, before the step. A plain /cast there takes turns with the steps." },
	{ "#steps", "The steps begin here (needed after #pre)." },
	{ "#post", "The lines under it run on every press, after the step." },
	{ "#loop 2", "After the last step go back to step 2, so that step 1 is only an opener." },
	{ "#gcd", "During the global cooldown the button waits at its step; the moment it is over the step is tried. Needs a spell without a cooldown on your bars (not for paladins and druids)." },
	{ "#hold 1.5", "Stay on each step for 1.5 seconds. Strict order, but a step on cooldown holds up the rest." },
	"Back to the first step",
	{ "#reset combat", "When a fight ends." },
	{ "#reset 10", "When the button was not pressed for 10 seconds." },
	{ "#reset [mod:shift]", "When you press it with Shift held (or any other condition)." },
	"Good to know",
	{ "-- text", "A comment, on a line of its own or after a command. It is grey and is not run." },
	{ "Example", "Puts a sample sequence into an empty macro." },
	{ "/smacro watch", "Shows in chat what every press does, to find out why a macro does not work. Type it again to stop." },
	{ "/smacro import", "Copies the macros you had in Super Duper Macro." },
}
local helpWin
local function Help()
	if helpWin and helpWin:IsShown() then helpWin:Hide() return end
	local main = _G.ShaggyMacroFrame
	if not helpWin then
		local W, CODE = 460, 124
		local f = CreateFrame("Frame", "ShaggyMacroHelp", UIParent)
		helpWin = f
		f:SetWidth(W) f:SetHeight(400)
		f:SetFrameStrata("HIGH")
		f:SetToplevel(true)
		f:SetClampedToScreen(true)
		f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
			tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
		f:EnableMouse(true) f:SetMovable(true) f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		f:Hide()
		tinsert(UISpecialFrames, "ShaggyMacroHelp")
		local title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
		title:SetPoint("TOP", 0, -18) title:SetText("ShaggyMacro help")
		CreateFrame("Button", nil, f, "UIPanelCloseButton"):SetPoint("TOPRIGHT", -6, -6)
		local lines = {}
		for i, h in ipairs(HELP) do
			local l = {}
			if type(h) == "string" then
				l.head = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
				l.head.skinSize = 16
				l.head:SetText(h)
			else
				l.code = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
				l.code.skinSize = 13
				l.code:SetWidth(CODE) l.code:SetJustifyH("LEFT")
				l.code:SetText("|cff66ccff" .. h[1] .. "|r")
				l.what = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
				l.what.skinSize = 13
				l.what:SetWidth(W - 40 - CODE - 10) l.what:SetJustifyH("LEFT")
				l.what:SetText(h[2])
			end
			lines[i] = l
		end
		if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(f) end
		-- (laid out after that: the font decides how tall each line is)
		local y = 46
		for i, l in ipairs(lines) do
			if l.head then
				if i > 1 then y = y + 8 end
				l.head:SetPoint("TOPLEFT", 20, -y)
				y = y + (l.head:GetStringHeight() or 14) + 6
			else
				l.code:SetPoint("TOPLEFT", 20, -y)
				l.what:SetPoint("TOPLEFT", 20 + CODE + 10, -y)
				y = y + math.max(l.code:GetStringHeight() or 12, l.what:GetStringHeight() or 12) + 4
			end
		end
		f:SetHeight(y + 18)
	end
	-- beside the macros when they are open, on the side with room
	helpWin:ClearAllPoints()
	if main and main:IsShown() then
		local right = (main:GetRight() or 0) * main:GetEffectiveScale()
		if right + helpWin:GetWidth() * helpWin:GetEffectiveScale() <= UIParent:GetWidth() * UIParent:GetEffectiveScale() then
			helpWin:SetPoint("TOPLEFT", main, "TOPRIGHT", 4, 0)
		else
			helpWin:SetPoint("TOPRIGHT", main, "TOPLEFT", -4, 0)
		end
	else
		helpWin:SetPoint("CENTER")
	end
	helpWin:Show()
end

-- copies button and floating macros out of Super Duper Macro's saved list (only reads its saved data)
local function Import()
	if type(sdm_macros) ~= "table" then Print("no saved Super Duper Macro macros were found.") return end
	local have, added = {}, 0
	for _, m in ipairs(DB().macros) do have[m.name .. "\001" .. m.text] = true end
	for _, s in pairs(sdm_macros) do
		if type(s) == "table" and type(s.text) == "string" and s.text ~= "" and (s.type == "b" or s.type == "f") then
			local name = tostring(s.name or "SDM macro")
			if not have[name .. "\001" .. s.text] then
				NewMacro(name, s.text)
				have[name .. "\001" .. s.text] = true
				added = added + 1
			end
		end
	end
	Print(("%d macro(s) copied from Super Duper Macro. Use \"Put on bar\" for the ones you want on a bar."):format(added))
	if Refresh then Refresh() end
end

------------------------------------------------------------------------
-- window
------------------------------------------------------------------------
local ROWS = 19
local win, selected, offset = nil, nil, 0
local confirmDelete

local function Sorted()
	local t = {}
	for _, m in ipairs(DB().macros) do if Mine(m) then t[#t + 1] = m end end
	table.sort(t, function(a, b)
		local x, y = a.name:lower(), b.name:lower()
		if x == y then return a.id < b.id end
		return x < y
	end)
	return t
end

-- Comments are grey while you type. The box can only colour text by codes in the text itself, so they are put in after
-- each change and taken out again before the text is used: Plain(box) is what you wrote.
local GREY = "|cff808080"
-- the text without the codes, and where in it the place `cur` of the coloured text is
local function Uncolor(s, cur)
	local out, i, n, at = {}, 1, 0, nil
	while i <= #s do
		if cur and not at and i > cur then at = n end
		local two = s:sub(i, i + 1)
		if two == "||" then out[#out + 1] = two n = n + 2 i = i + 2
		elseif s:sub(i, i + #GREY - 1) == GREY then i = i + #GREY
		elseif two == "|r" then i = i + 2
		else out[#out + 1] = s:sub(i, i) n = n + 1 i = i + 1 end
	end
	return table.concat(out), at or n
end
-- the text with the codes, and where the place `cur` is in that. (The grey ends after the line break, not before it, so
-- that nothing unseen stands between the end of a line and the cursor.)
local function Color(s, cur)
	local out, size, seen, at, open = {}, 0, 0, nil, false
	local function Put(x, real)
		if real and not at and cur <= seen + #x then at = size + cur - seen end
		out[#out + 1] = x
		size = size + #x
		if real then seen = seen + #x end
	end
	if cur == 0 then at = 0 end
	for line, br in (s .. "\0"):gmatch("([^\n%z]*)([\n%z])") do
		if open then Put("|r") open = false end
		local c = Comment(line)
		if c then
			Put(line:sub(1, c - 1), true)
			Put(GREY)
			Put(line:sub(c), true)
			open = true
		else Put(line, true) end
		if br == "\n" then Put("\n", true) end
	end
	return table.concat(out), at or size
end
local function Plain(box) return (Uncolor(box:GetText() or "")) end
local lastPlain, lastColored, lastCursor = nil, nil, 0
local function Recolor(box)
	local now = box:GetText() or ""
	if now == lastColored then return end
	local cur = box:GetCursorPosition() or 0
	local plain, at = Uncolor(now, cur)
	-- something was rubbed out: a code, or a part of one, can be in it, so it is worked out from the text before
	local gone = lastColored and #lastColored - #now or 0
	if gone > 0 and now == lastColored:sub(1, cur) .. lastColored:sub(cur + gone + 1) then
		local _, from = Uncolor(lastColored, cur)
		local _, to = Uncolor(lastColored, cur + gone)
		-- nothing you can see was in it: rub out the letter you meant (before the cursor, or with Delete after it)
		if from == to then if cur < lastCursor then from = math.max(0, from - 1) else to = to + 1 end end
		plain, at = lastPlain:sub(1, from) .. lastPlain:sub(to + 1), from
	end
	local colored, to = Color(plain, at)
	lastPlain, lastColored = plain, colored
	if colored ~= now then
		box:SetText(colored)
		box:SetCursorPosition(to)
	end
	lastCursor = box:GetCursorPosition() or 0
end

local function Status(msg) if win then win.status:SetText(msg or "") end end

-- writes what is in the boxes back to the selected macro
local function Commit()
	if not win or not selected then return end
	local m = ById(selected)
	if not m then return end
	local name = Trim(win.name:GetText() or "")
	if name == "" then name = "Macro " .. m.id end
	local text = Plain(win.edit)
	if name == m.name and text == m.text then return end
	m.name, m.text = name, text
	if Apply(m) then Status("Saved.") else Status("Saved. It takes effect when combat ends.") end
end

local function Show(m)
	selected = m and m.id or nil
	confirmDelete = nil
	win.del:SetText("Delete")
	if m then
		win.name:SetText(m.name)
		lastPlain, lastColored = nil, nil   -- (another text: nothing to compare with)
		win.edit:SetText(m.text)
		win.edit:SetCursorPosition(0)
		win.own:SetChecked(m.char and 1 or nil)
		win.ofClass:SetChecked(m.class and 1 or nil)
		win.right:Show()
	else
		win.right:Hide()
	end
end

function Refresh()
	if not win or not win:IsShown() then return end
	local list = Sorted()
	if selected and not ById(selected) then selected = nil end
	if offset > #list - ROWS then offset = math.max(0, #list - ROWS) end
	for i = 1, ROWS do
		local row, m = win.rows[i], list[i + offset]
		if m then
			row.id = m.id
			local isSeq = m.text:lower():find("#sequence", 1, true)
			row.text:SetText((isSeq and "|cff66ccff>|r " or "   ") .. m.name)
			if m.id == selected then row.sel:Show() else row.sel:Hide() end
			row:Show()
		else row:Hide() end
	end
	win.count:SetText(#list == 0 and "No macros yet: click New." or (#list .. " macro" .. (#list == 1 and "" or "s")))
	if not selected then win.right:Hide() end
end

local function Button(parent, text, width)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(width) b:SetHeight(22)
	b:SetText(text)
	return b
end

local function MakeWindow()
	win = CreateFrame("Frame", "ShaggyMacroFrame", UIParent)
	win:SetWidth(664) win:SetHeight(430)
	win:SetPoint("CENTER")
	win:SetFrameStrata("HIGH")
	win:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
	win:EnableMouse(true) win:SetMovable(true) win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	tinsert(UISpecialFrames, "ShaggyMacroFrame")   -- Esc closes it

	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -18) title:SetText("ShaggyMacro")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -6, -6)

	-- left: the list
	local left = CreateFrame("Frame", nil, win)
	left:SetPoint("TOPLEFT", 20, -48) left:SetWidth(180) left:SetHeight(ROWS * 16 + 10)
	left:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	left:SetBackdropColor(0, 0, 0, .6)
	left:EnableMouseWheel(true)
	left:SetScript("OnMouseWheel", function(_, delta)
		offset = math.max(0, offset - delta * 3)
		Refresh()
	end)
	win.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, left)
		row:SetHeight(16) row:SetWidth(168)
		row:SetPoint("TOPLEFT", 6, -5 - (i - 1) * 16)
		row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		row.sel = row:CreateTexture(nil, "BACKGROUND")
		row.sel:SetAllPoints(row)
		row.sel:SetTexture(1, .82, 0, .25)
		row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		row.text:SetPoint("LEFT", 2, 0) row.text:SetPoint("RIGHT", -2, 0)
		row.text:SetJustifyH("LEFT")
		row:SetScript("OnClick", function(self)
			Commit()
			Show(ById(self.id))
			Refresh()
		end)
		row:SetScript("OnEnter", function(self)
			local m = ById(self.id)
			if not m then return end
			local _, seq = Parse(m.text)
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetText(m.name)
			if seq then
				GameTooltip:AddLine("|cff66ccff>|r Sequence, " .. #seq.steps .. " step" .. (#seq.steps == 1 and "" or "s"), 1, 1, 1)
				GameTooltip:AddLine("Every press goes on to the next step.", nil, nil, nil, true)
			else
				GameTooltip:AddLine("Plain macro", 1, 1, 1)
				GameTooltip:AddLine(m.text:lower():find("/castsequence", 1, true) and "Every press runs all of it. Its /castsequence goes on to the next spell when one was cast."
					or "Every press runs all of it.", nil, nil, nil, true)
			end
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		win.rows[i] = row
	end
	win.count = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	win.count:SetPoint("TOPLEFT", left, "BOTTOMLEFT", 4, -6)
	local new = Button(win, "New", 80)
	new:SetPoint("BOTTOMLEFT", 20, 20)
	new:SetScript("OnClick", function()
		Commit()
		local m = NewMacro()
		Show(m)
		Refresh()
		win.name:SetFocus()
		win.name:HighlightText()
	end)
	local help = Button(win, "Help", 80)
	help:SetPoint("LEFT", new, "RIGHT", 6, 0)
	help:SetScript("OnClick", Help)

	-- right: the selected macro
	local right = CreateFrame("Frame", nil, win)
	right:SetPoint("TOPLEFT", left, "TOPRIGHT", 14, 0)
	right:SetPoint("BOTTOMRIGHT", -20, 20)
	win.right = right
	local nl = right:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	nl:SetPoint("TOPLEFT", 0, -4) nl:SetText("Name:")
	win.name = CreateFrame("EditBox", "ShaggyMacroName", right, "InputBoxTemplate")
	win.name:SetAutoFocus(false)
	win.name:SetHeight(20) win.name:SetWidth(130)
	win.name:SetPoint("LEFT", nl, "RIGHT", 12, 0)
	win.name:SetMaxLetters(40)
	win.name:SetScript("OnEnterPressed", function(self) self:ClearFocus() Commit() Refresh() end)
	win.name:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

	-- for your class only (the rotations come that way), or without it for all of your characters
	local ofClass = CreateFrame("CheckButton", "ShaggyMacroClass", right, "UICheckButtonTemplate")
	win.ofClass = ofClass
	ofClass:SetWidth(22) ofClass:SetHeight(22)
	ofClass:SetPoint("LEFT", win.name, "RIGHT", 8, 0)
	local ofText = ofClass:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	ofText:SetPoint("LEFT", ofClass, "RIGHT", 2, 0)
	ofText:SetText("Class specific")
	ofClass:SetScript("OnClick", function(self)
		local m = selected and ById(selected)
		if not m then return end
		Commit()
		local _, class = UnitClass("player")
		if self:GetChecked() then m.class = class else m.was, m.class = m.class or m.was, nil end   -- (was: see AddRotations)
		Status(m.class and "Saved: only for characters of this class." or "Saved: for all of your characters.")
	end)
	ofClass:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Class specific")
		GameTooltip:AddLine("Ticked: only your characters of this class (" .. (UnitClass("player") or "?") .. ") have this macro in their list. Unticked: all of your characters have it.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	ofClass:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local own = CreateFrame("CheckButton", "ShaggyMacroOwn", right, "UICheckButtonTemplate")
	win.own = own
	own:SetWidth(22) own:SetHeight(22)
	own:SetPoint("LEFT", ofText, "RIGHT", 8, 0)
	local ownText = own:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	ownText:SetPoint("LEFT", own, "RIGHT", 2, 0)
	ownText:SetText("This character")
	own:SetScript("OnClick", function(self)
		local m = selected and ById(selected)
		if not m then return end
		if InCombatLockdown() then self:SetChecked(m.char and 1 or nil) Status("Not in combat.") return end
		Commit()
		m.char = self:GetChecked() and Me() or nil
		-- its action bar macro sits in the other list now: take it away, "Put on bar" makes the right one
		local idx = FindReal(m.id)
		if idx then DeleteMacro(idx) Status("Now click \"Put on bar\" and place it again.") else Status("Saved.") end
	end)

	local box = CreateFrame("Frame", nil, right)
	box:SetPoint("TOPLEFT", 0, -32) box:SetPoint("BOTTOMRIGHT", 0, 52)
	box:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	box:SetBackdropColor(0, 0, 0, .6)
	local scroll = CreateFrame("ScrollFrame", "ShaggyMacroScroll", box, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 8, -8) scroll:SetPoint("BOTTOMRIGHT", -28, 8)
	local edit = CreateFrame("EditBox", "ShaggyMacroEdit", scroll)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetFontObject(ChatFontNormal)
	edit:SetWidth(360)
	edit:SetMaxLetters(0)
	edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	edit:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
	edit:SetScript("OnUpdate", function(self, elapsed) ScrollingEdit_OnUpdate(self, elapsed, scroll) lastCursor = self:GetCursorPosition() or 0 end)
	edit:SetScript("OnTextChanged", function(self)
		Recolor(self)
		ScrollingEdit_OnTextChanged(self, scroll)
		local text = Plain(self)
		local _, seq, body = Parse(text)
		if seq then win.chars:SetText(#seq.steps .. " step" .. (#seq.steps == 1 and "" or "s"))
		else win.chars:SetText(#(body or "") .. " characters") end
	end)
	scroll:SetScrollChild(edit)
	scroll:EnableMouse(true)
	scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)
	win.edit = edit

	win.chars = right:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	win.chars:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", -4, -4)
	win.status = right:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	win.status:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 4, -4)
	win.status:SetPoint("RIGHT", win.chars, "LEFT", -8, 0)
	win.status:SetJustifyH("LEFT")

	local save = Button(right, "Save", 70)
	save:SetPoint("BOTTOMLEFT", 0, 0)
	save:SetScript("OnClick", function() win.edit:ClearFocus() win.name:ClearFocus() Commit() Refresh() end)
	local bar = Button(right, "Put on bar", 100)
	bar:SetPoint("LEFT", save, "RIGHT", 6, 0)
	bar:SetScript("OnClick", function()
		Commit()
		local m = selected and ById(selected)
		if not m then return end
		if InCombatLockdown() then Status("Not in combat.") return end
		local _, head = Build(m)
		local idx, problem = SyncReal(m, head, true)
		if idx then PickupMacro(idx) Status("Drop it on an action bar.") else Status(problem or "Could not make the macro.") end
	end)
	local example = Button(right, "Example", 80)
	example:SetPoint("LEFT", bar, "RIGHT", 6, 0)
	example:SetScript("OnClick", function()
		if Plain(win.edit) ~= "" then Status("Example: only into an empty macro (click New first).") return end
		win.edit:SetText(EXAMPLE)
		Status("An example sequence. Replace the spell names, then Save.")
	end)
	win.del = Button(right, "Delete", 80)
	win.del:SetPoint("BOTTOMRIGHT", 0, 0)
	win.del:SetScript("OnClick", function(self)
		local m = selected and ById(selected)
		if not m then return end
		if confirmDelete ~= m.id then
			confirmDelete = m.id
			self:SetText("Really?")
			Status("Click again to delete \"" .. m.name .. "\" and its action-bar macro.")
			return
		end
		DeleteMacro_(m)
		Show(nil)
		Status("")
		Refresh()
	end)

	win:SetScript("OnHide", function() Commit() end)
	win:Hide()
end

function ShaggyMacro_Toggle()
	if not win then
		MakeWindow()
		-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
		if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(win) end
	end
	if win:IsShown() then win:Hide() return end
	win:Show()
	local list = Sorted()
	Show((selected and ById(selected)) or list[1])
	Status("")
	Refresh()
end

------------------------------------------------------------------------
-- a button in the game's own macro window (loaded when it is first opened), at its top right above the scroll bar
------------------------------------------------------------------------
local function DoorButton()
	local b = CreateFrame("Button", "ShaggyMacroDoor", MacroFrame)
	b:SetWidth(26) b:SetHeight(26)
	b:SetPoint("CENTER", MacroFrame, "TOPLEFT", 329, -57)
	b:SetFrameLevel((MacroFrame:GetFrameLevel() or 1) + 5)
	local function Face(state)
		local t = b:CreateTexture(nil, "BORDER")
		t:SetTexture([[Interface\AddOns\ShaggyMacro\media\DiabolicUI_UIButton_61x55_]] .. state)
		-- (the button in the picture is 61 x 55 with a shadow around it: sized so that the button itself is 26 x 26)
		t:SetTexCoord(29 / 128, 100 / 128, 29 / 128, 100 / 128)
		t:SetWidth(71 * 26 / 61) t:SetHeight(71 * 26 / 55)
		t:SetPoint("CENTER")
		return t
	end
	local up, down = Face("Normal"), Face("Pushed")
	down:Hide()
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetTexture([[Interface\Icons\Trade_Engineering]])
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:SetWidth(17) icon:SetHeight(17)
	icon:SetPoint("CENTER")
	local function Press(on)
		if on then up:Hide() down:Show() else down:Hide() up:Show() end
		icon:SetPoint("CENTER", 0, on and -1 or 0)
	end
	b:SetScript("OnMouseDown", function() Press(true) end)
	b:SetScript("OnMouseUp", function() Press(false) end)
	b:SetScript("OnHide", function() Press(false) end)
	b:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	b:SetScript("OnClick", function()
		GameTooltip:Hide()
		HideUIPanel(MacroFrame)   -- (it also saves what is in its box, before ours looks at the macros)
		if not (win and win:IsShown()) then ShaggyMacro_Toggle() end
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("ShaggyMacro")
		GameTooltip:AddLine("Long macros and one-button sequences.", 1, 1, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local door = CreateFrame("Frame")
door:RegisterEvent("ADDON_LOADED")
door:SetScript("OnEvent", function(self, _, name)
	if name ~= "Blizzard_MacroUI" then return end
	self:UnregisterEvent("ADDON_LOADED")
	DoorButton()
end)
if IsAddOnLoaded and IsAddOnLoaded("Blizzard_MacroUI") then door:UnregisterEvent("ADDON_LOADED") DoorButton() end

------------------------------------------------------------------------
-- red text: pressing a macro quickly tries many spells that are not ready, and the game says so each time. A macro with a
-- #clear line says nothing: the red text on the screen goes when you press it, and none comes for half a second after.
-- (Yellow text, how far a quest is for one, is not an error: it stays.)
------------------------------------------------------------------------
local toldAt = -99   -- when there last was yellow text (it is in the same place, and can't be taken away on its own)
local redUp = false
function ClearErrors()
	if redUp and UIErrorsFrame and GetTime() - toldAt > 5 then UIErrorsFrame:Clear() end
	redUp = false
end
if UIErrorsFrame then
	local own = UIErrorsFrame:GetScript("OnEvent")
	UIErrorsFrame:SetScript("OnEvent", function(self, event, ...)
		if event == "UI_ERROR_MESSAGE" then
			if GetTime() - pressedAt < 0.5 then return end
			redUp = true
		else
			toldAt = GetTime()
		end
		if own then return own(self, event, ...) end
	end)
end

------------------------------------------------------------------------
-- /smacro watch: what does each press really do?
------------------------------------------------------------------------
local eyes, hooked, began
local function Note(s)
	local log = DB().log
	if log and #log < 600 then log[#log + 1] = ("%.2f %s"):format(GetTime() - began, s) end
	Print(s)
end
local function OnBar(idx)
	local at = {}
	for slot = 1, 120 do
		local kind, id = GetActionInfo(slot)
		if kind == "macro" and id == idx then at[#at + 1] = slot end
	end
	return #at > 0 and ("on the bar in slot " .. table.concat(at, ", ")) or "NOT on any bar"
end
local function Watch()
	if Pressed then
		Pressed = nil
		eyes:UnregisterAllEvents()
		Print("watching stopped.")
		return
	end
	began = GetTime()
	DB().log = {}
	Note("watching, version " .. VERSION .. ". Press your macro a few times on a target, then type /smacro watch again.")
	for _, m in ipairs(Sorted()) do
		local f, idx = _G[BtnName(m.id)], FindReal(m.id)
		Note(("\"%s\": button %s, %d steps, %s"):format(m.name, f and "ready" or "MISSING", f and f:GetAttribute("smq_n") or 0,
			idx and OnBar(idx) or "no action bar macro"))
	end
	Pressed = function(f)
		local cur, n = f:GetAttribute("smq_cur"), f:GetAttribute("smq_n") or 0
		if n > 0 then
			Note(("pressed: step %s of %d, %s (clock %.1f)"):format(tostring(cur), n, cur and f:GetAttribute("smq_s" .. cur) or "NOTHING", f:GetAttribute("smq_adv") or -1))
			if f:GetAttribute("smq_wait") then
				local at, long
				if f:GetAttribute("smq_page") then at, long = GetActionCooldown(watchSlot or 1) else at, long = GetShapeshiftFormCooldown(1) end
				local left = (at or 0) > 0 and at + long - GetTime() or 0
				Note(("  global cooldown: the button saw %s, sweep now %s, really %.2f left%s%s"):format(f:GetAttribute("smq_busy") and "ON" or "off",
					f:GetAttribute("smq_page") and "on slot " .. tostring(watchSlot) or sweep and sweep:IsShown() and "ON" or "off", left, f:GetAttribute("smq_stale") and ", not trusted" or "", InCombatLockdown() and ", in a fight" or ""))
			end
		else
			Note("pressed: runs the whole macro")
		end
	end
	if not eyes then
		eyes = CreateFrame("Frame")
		eyes:SetScript("OnEvent", function(_, event, a, b)
			if event == "UI_ERROR_MESSAGE" then Note("game says: " .. tostring(a))
			elseif a ~= "player" then return
			elseif event == "UNIT_SPELLCAST_SENT" then Note("cast sent: " .. tostring(b))
			elseif event == "UNIT_SPELLCAST_SUCCEEDED" then Note("cast done: " .. tostring(b)) end
		end)
	end
	eyes:RegisterEvent("UI_ERROR_MESSAGE")
	eyes:RegisterEvent("UNIT_SPELLCAST_SENT")
	eyes:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
	if not hooked then
		hooked = true
		hooksecurefunc("UseAction", function(slot)
			if not Pressed then return end
			local kind, id = GetActionInfo(slot)
			if kind ~= "macro" then return end
			local name, _, body = GetMacroInfo(id)
			Note(("bar slot %s: macro \"%s\", %s"):format(tostring(slot), tostring(name), (body or ""):match("/click [^\n]*") or "no /click"))
		end)
	end
end

SLASH_SHAGGYMACRO1 = "/smacro"
SLASH_SHAGGYMACRO2 = "/shaggymacro"
SLASH_SHAGGYMACRO3 = "/sm"
SlashCmdList.SHAGGYMACRO = function(msg)
	msg = Trim((msg or ""):lower())
	if msg == "help" or msg == "?" then Help()
	elseif msg == "import" then Import()
	elseif msg == "watch" then Watch()
	elseif msg == "gcdtest" then
		if InCombatLockdown() then Print("not in combat.") return end
		useSlot = not useSlot
		for _, m in ipairs(DB().macros) do if Mine(m) then Apply(m, true) end end
		Print(useSlot and ("#gcd now looks at an action button, as it does for warriors, rogues and the rest: " .. (watchSlot and SlotSpell(watchSlot) .. " in slot " .. watchSlot or "but there is no fitting spell on your bars") .. ". /smacro gcdtest again, or a /reload, ends it.")
			or "#gcd looks at the stance bar again.")
	elseif msg == "rotations" then
		if InCombatLockdown() then Print("not in combat.") return end
		local n = AddRotations(true)
		Print(n > 0 and (n .. " rotation(s) added.") or "all the rotations of your class are in the list.")
		if Refresh then Refresh() end
	elseif msg == "version" then Print("version " .. VERSION)
	else ShaggyMacro_Toggle() end
end
