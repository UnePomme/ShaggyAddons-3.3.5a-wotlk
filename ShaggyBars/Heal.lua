--[[
	ShaggyBars: heal frames (new code by Shaggy; it does the job HealBot does).
	  Frames    a small bar for you, your party and their pets, or for the whole raid (by group), in the Diablo look:
	            the Diablo target bar made small (name above, life and power in the ornate frame), or a plain box.
	            Life in blood red (or class / health colours), power underneath, name, what is missing.
	  Click     every mouse button, plain or with Shift, Ctrl or Alt, casts a spell on the one you click (or targets,
	            opens the menu, sets focus, runs a macro line). Set per talent spec in the settings; drop a spell
	            from the spellbook on a box to fill it in.
	  Icons     your own heals over time, shields and the like on each frame, with the time left, and the mark that
	            stops your shield or bubble (Weakened Soul, Forbearance).
	  Cure      a little square on each frame (it does the job Decursive does): it lights up red when that one has
	            a debuff your class can take off, and a click on it casts the cure on them. A class with two cures
	            (priest, druid) has the second on the right mouse button; the square then shows an R.
	  Incoming  healing on its way to each one, drawn ahead of their life. With LibHealComm-4.0 loaded by another
	            addon its numbers are used (everyone who runs it). Without it the frames work it out themselves: who
	            in the group is casting a heal, at whom (their target), and how big theirs usually are (learned from
	            the combat log as you play).
	  Also      out of range frames fade, the one you have targeted gets a gold edge, one with aggro a red edge,
	            dead / ghost / offline are said so.
	  Groups    "Party" over you and your party, and a raid by group has "Group 1" over each group; right-click
	            one for the party and raid menu (ready check, loot, difficulty, reset instances, leave). The groups sit in a line, or in lines of as many as
	            you choose (two lines of four, four of two...), or each group is a frame of its own, moved like any
	            bar.
	  Test      "Try it out" in the settings fills the frames with a made-up party or raid of 10, 25 or 40, to see
	            how they look. It ends by itself when combat starts.
	The frames are the game's own secure unit buttons: which are shown, and what a click does, is settled out of
	combat; in combat the game shows and hides them as people come and go.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor, max, min = math.floor, math.max, math.min

local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
local BAR = MEDIA .. [[statusbars\DiabolicUI_StatusBar_512x64_Dark_Warcraft]]
local EDGE = MEDIA .. [[textures\DiabolicUI_Tooltip_Small]]
local FONT = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
-- (a skin setup may have another font for all of ShaggyBars: Core.lua)
SB.OnFont(function(f) FONT = f end)
local WHITE = [[Interface\Buttons\WHITE8X8]]
local TARGET = MEDIA .. [[textures\DiabolicUI_Target_305x15_]]     -- the art of the Diablo target bar

SB.defaults.heal = {
	-- top left of the screen, a little in from the corner
	enabled = true, p = "TOPLEFT", rp = "TOPLEFT", x = 11, y = -10, scale = 1.1,
	look = "bar",            -- "bar": the Diablo target bar, small; "box": a plain framed box
	w = 100, h = 38, gapX = 3, gapY = 3, bw = 170,
	headers = true,          -- raid: "Group 1" over each group
	perLine = 8,             -- raid: how many groups in a line before a new line starts
	split = false,           -- raid: each group in a frame of its own, to move about
	solo = true, party = true, raid = true, pets = true,
	across = false,          -- side by side instead of one under the other
	byGroup = true,          -- raid: one column (or row) per raid group
	power = true, color = "diablo", text = "deficit",
	icons = 4, iconSize = 14, longBuffs = false, blocker = true,
	incoming = true, range = true, tips = true, tipsCombat = false,
	cure = true,             -- the little square that lights up for a debuff you can take off
	hideParty = false,
	vehicle = true,          -- someone in a vehicle: their frame is the vehicle's while they are in it
}

-- each raid group can be a frame of its own (moved like any bar): where they start out
for i = 1, 8 do
	SB.defaults["healg" .. i] = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", x = 20 + ((i - 1) % 4) * 185, y = -140 - floor((i - 1) / 4) * 300, scale = 1 }
end

local bar                 -- the container (what is moved and sized)
local groupFrames = {}    -- raid group -> its own frame
local headers = {}        -- raid group -> the "Group 1" line
local partyHeader         -- "Party", over you and your party
local partyHolder, raidHolder
local buttons = {}        -- every frame
local byUnit = {}         -- unit id -> frame
local partyBtns, petBtns, raidBtns = {}, {}, {}
local guidUnit = {}       -- GUID -> unit id, for the people on the frames
local playerClass = select(2, UnitClass("player"))
local test                -- trying it out: "party", or how many in a made-up raid

local function Cfg() return bar.cfg end

-- The Diablo target bar is drawn for a frame 346 wide and 40 high (24 with no power bar), with the name above it.
-- A heal frame in that look is the same thing made smaller: everything is 346ths of its width.
local function BarLook(c) return c.look ~= "box" end
local NAME = 1.15         -- the names, against the size that goes with the frame
local function BarParts(c)
	local w = c.bw or 170
	local k = w / 346
	local nameSize = max(9, min(16, floor(16 * k + 2.5))) * NAME
	local barsH = (c.power and 40 or 24) * k
	local is = (c.icons or 0) > 0 and (c.iconSize or 14) + 2 or 0
	return w, floor(nameSize + 4 + barsH + is + 0.5), k, nameSize, barsH
end
-- how big one frame is
local function Cell(c)
	if BarLook(c) then local w, h = BarParts(c) return w, h end
	return c.w or 100, c.h or 38
end

-- ------------------------------------------------------------------------------------------------
-- clicks: what each mouse button does, per talent spec
-- ------------------------------------------------------------------------------------------------
local MODS = { { "", "" }, { "shift-", "Shift + " }, { "ctrl-", "Ctrl + " }, { "alt-", "Alt + " } }
local MOUSE = { "Left", "Right", "Middle", "Button 4", "Button 5" }
local SPECIAL = { target = true, menu = true, focus = true, assist = true }

-- the healing spells a class is offered at first (by number, so the names come in the game's language)
local CLASS_SPELLS = {
	PALADIN = { 19750, 635, 20473, 53563, 53601, 633, 1022, 1038 },
	PRIEST = { 2061, 2060, 139, 17, 33076, 47540, 32546, 596 },
	DRUID = { 774, 8936, 33763, 5185, 50464, 18562, 48438 },
	SHAMAN = { 8004, 331, 1064, 61295, 974 },
}
local FIRST_SLOTS = { "shift-1", "ctrl-1", "alt-1", "shift-2", "ctrl-2", "alt-2", "3", "shift-3", "4", "5" }
-- a spell with the reach of a heal, to tell who is in range (the first one this character knows)
local RANGE_SPELLS = { PALADIN = { 635, 19750 }, PRIEST = { 2050, 2061 }, DRUID = { 5185, 774 }, SHAMAN = { 331, 8004 } }
-- what stops your shield or bubble landing on someone
local BLOCKERS = { PRIEST = 6788, PALADIN = 25771 }

local function Known(name) return name and GetSpellInfo(name) ~= nil end

-- What each class can take off a friend, and with what: the first spell it knows of each list goes on that mouse
-- button of the cure square (1: left, 2: right).
local function Set(...) local t = {} for _, k in ipairs({ ... }) do t[k] = true end return t end
local CURE_SPELLS = {
	PALADIN = { { { 4987, Set("Magic", "Poison", "Disease") }, { 1152, Set("Poison", "Disease") } } },
	PRIEST = { { { 527, Set("Magic") } }, { { 552, Set("Disease") }, { 528, Set("Disease") } } },
	DRUID = { { { 2782, Set("Curse") } }, { { 2893, Set("Poison") }, { 8946, Set("Poison") } } },
	SHAMAN = { { { 51886, Set("Curse", "Poison", "Disease") }, { 526, Set("Poison", "Disease") } } },
	MAGE = { { { 475, Set("Curse") } } },
}
-- taking these off does more harm than good
local LEAVE_ON = {}
for _, id in ipairs({ 30108 }) do local n = GetSpellInfo(id) if n then LEAVE_ON[n] = true end end
local cure = {}           -- mouse button -> { spell = its name, types = what it takes off }

local function FindCures()
	cure = {}
	for n, list in ipairs(CURE_SPELLS[playerClass] or {}) do
		for _, e in ipairs(list) do
			local name = GetSpellInfo(e[1])
			if Known(name) then cure[n] = { spell = name, types = e[2] } break end
		end
	end
	if not cure[1] and cure[2] then cure[1], cure[2] = cure[2], nil end
end

local function DefaultBinds()
	local b = { ["1"] = "target", ["2"] = "menu" }
	local n = 0
	for _, id in ipairs(CLASS_SPELLS[playerClass] or {}) do
		local name = GetSpellInfo(id)
		if Known(name) and FIRST_SLOTS[n + 1] then
			n = n + 1
			b[FIRST_SLOTS[n]] = name
		end
	end
	return b
end

local function Spec() return GetActiveTalentGroup and GetActiveTalentGroup() or 1 end

local function Binds()
	local c = SB.Char()
	c.healBinds = type(c.healBinds) == "table" and c.healBinds or {}
	local s = Spec()
	if type(c.healBinds[s]) ~= "table" then c.healBinds[s] = DefaultBinds() end
	return c.healBinds[s]
end
SB.HealBinds = Binds

local rangeSpell
local function FindRangeSpell()
	rangeSpell = nil
	for _, id in ipairs(RANGE_SPELLS[playerClass] or {}) do
		local name = GetSpellInfo(id)
		if Known(name) then rangeSpell = name return end
	end
end

-- the unit menu (right-click by default)
local menu = CreateFrame("Frame", "ShaggyBarsHealMenu", UIParent, "UIDropDownMenuTemplate")
local function MenuInit()
	local unit = menu.unit
	if not unit or not UnitExists(unit) then return end
	local which, id
	if UnitIsUnit(unit, "player") then which = "SELF"
	elseif unit == "pet" then which = "PET"
	elseif unit:find("^raid%d") then which, id = "RAID_PLAYER", tonumber(unit:match("%d+"))
	elseif unit:find("^party%d") then which, id = "PARTY", tonumber(unit:match("%d+"))
	else return end
	UnitPopup_ShowMenu(menu, which, unit, UnitName(unit), id)
end
local function ShowMenu(self)
	if type(self) ~= "table" or not self.unit then return end
	menu.unit = self.unit
	UIDropDownMenu_Initialize(menu, MenuInit, "MENU")
	ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
end

local function ApplyBinds(b)
	local binds = Binds()
	for _, m in ipairs(MODS) do
		for n = 1, 5 do
			local key = m[1] .. n
			local v = binds[key]
			local kind, spell, text
			if type(v) == "string" and v ~= "" then
				local low = v:lower()
				if SPECIAL[low] then kind = low
				elseif v:sub(1, 1) == "/" then kind, text = "macro", (v:gsub("%%u", b.unit))
				else kind, spell = "spell", v end
			end
			b:SetAttribute(m[1] .. "type" .. n, kind)
			b:SetAttribute(m[1] .. "spell" .. n, spell)
			b:SetAttribute(m[1] .. "macrotext" .. n, text)
		end
	end
end

local UpdateCure

-- the cure square: which spell each mouse button casts, and whether there is a square at all
local function ApplyCure(b)
	local sq = b.cure
	for n = 1, 2 do
		sq:SetAttribute("*type" .. n, cure[n] and "spell" or nil)
		sq:SetAttribute("*spell" .. n, cure[n] and cure[n].spell or nil)
	end
	if bar.cfg.cure and cure[1] then sq:Show() else sq:Hide() end
end

function SB.HealApplyBinds()
	if not bar then return end
	if InCombatLockdown() then SB.Later(bar, "ApplyBinds") return end
	FindCures()
	for _, b in ipairs(buttons) do
		ApplyBinds(b)
		ApplyCure(b)
		if b:IsShown() then UpdateCure(b) end
	end
end

-- ------------------------------------------------------------------------------------------------
-- incoming heals
-- ------------------------------------------------------------------------------------------------
local HC                       -- LibHealComm-4.0, when some other addon has loaded it
local casting = {}             -- caster GUID -> { target GUID, amount or false, ends }
local usual = {}               -- caster GUID .. spell name -> the usual size of that heal (learned)
local sentTarget               -- who your own cast was sent at (a name)
local DIRECT = {}              -- names of the spells that heal at the end of a cast
for _, id in ipairs({ 635, 19750, 2050, 2054, 2060, 2061, 32546, 5185, 8936, 50464, 331, 8004, 1064 }) do
	local name = GetSpellInfo(id)
	if name then DIRECT[name] = true end
end

local function FindHealComm()
	if HC or not LibStub then return end
	local ok, lib = pcall(LibStub, "LibHealComm-4.0", true)
	if ok and type(lib) == "table" and lib.GetHealAmount then HC = lib end
end

local function UnitByName(name)
	if not name or name == "" then return nil end
	for _, b in ipairs(buttons) do
		if UnitExists(b.unit) and UnitName(b.unit) == name then return b.unit end
	end
end

-- Whose life a frame shows: its own one's, or their vehicle's while they are in one that they steer. A pet's frame, if
-- there is one, shows the one in the vehicle meanwhile. It is the swap the game's own party frames make, and the same
-- one is asked of the clicks ("toggleForVehicle", see Layout), so that a click lands on what is shown.
local function Live(b)
	local u = b.unit
	if b.fake or not Cfg().vehicle or not UnitHasVehicleUI then return u end
	local owner, other
	if b.isPet then
		owner = u == "pet" and "player" or u:gsub("pet", "")
		other = owner
	else
		owner = u
		other = u == "player" and "pet" or u:gsub("^(%a+)(%d+)$", "%1pet%2")
	end
	if UnitHasVehicleUI(owner) and UnitIsConnected(owner) and UnitExists(other) then return other end
	return u
end
-- the frame that shows a unit now
local swapped = false       -- is anyone in a vehicle?
local function FrameOf(unit)
	if swapped then
		if unit == "vehicle" then unit = "pet" end
		for _, b in ipairs(buttons) do if b.live == unit and b:IsShown() then return b end end
	end
	local b = byUnit[unit]
	if b and (b.live or b.unit) == unit then return b end
end

local function Incoming(unit)
	local guid = UnitGUID(unit)
	if not guid then return 0, false end
	if HC then
		local ok, amount = pcall(HC.GetHealAmount, HC, guid, HC.ALL_HEALS or 0x1f, GetTime() + 4)
		if ok and amount and amount > 0 then
			local ok2, mod = pcall(HC.GetHealModifier, HC, guid)
			return amount * (ok2 and mod or 1), true
		end
		return 0, true
	end
	local total, sure, now = 0, true, GetTime()
	for caster, c in pairs(casting) do
		if c[3] + 0.4 < now then
			casting[caster] = nil
		elseif c[1] == guid then
			if c[2] then total = total + c[2] else sure = false end
		end
	end
	return total, sure
end

local function CastStart(unit, spell)
	if HC or not DIRECT[spell] then return end
	local caster = UnitGUID(unit)
	if not caster or not guidUnit[caster] then return end
	local _, _, _, _, _, ends = UnitCastingInfo(unit)
	if not ends then return end
	local target
	if UnitIsUnit(unit, "player") then
		target = UnitByName(sentTarget) or (UnitExists("target") and UnitCanAssist("player", "target") and "target") or "player"
	else
		-- someone else: their target, when it is a friend (the best that can be told from here)
		local t = unit .. "target"
		if UnitExists(t) and UnitCanAssist(unit, t) then target = t end
	end
	local tg = target and UnitGUID(target)
	if not tg or not guidUnit[tg] then return end
	casting[caster] = { tg, usual[caster .. spell] or false, ends / 1000 }
end

local function CastStop(unit)
	local caster = UnitGUID(unit)
	if caster then casting[caster] = nil end
end

local function Learn(src, spell, amount, crit)
	if not guidUnit[src] or not DIRECT[spell] or not amount or amount <= 0 then return end
	if crit then amount = amount / 1.5 end
	local key = src .. spell
	local old = usual[key]
	usual[key] = old and (old * 0.7 + amount * 0.3) or amount
end

-- ------------------------------------------------------------------------------------------------
-- one frame
-- ------------------------------------------------------------------------------------------------
local BORDER = { 0.75, 0.7, 0.62 }

local function SetFont(fs, size)
	local ok = pcall(fs.SetFont, fs, FONT, size, "OUTLINE")
	if not ok or not fs:GetFont() then fs:SetFontObject(GameFontHighlightSmall) end
end

local function Short(v)
	if v >= 1000000 then return string.format("%.1fm", v / 1000000) end
	if v >= 10000 then return floor(v / 1000 + 0.5) .. "k" end
	if v >= 1000 then return string.format("%.1fk", v / 1000) end
	return tostring(floor(v + 0.5))
end

local function ClassColor(unit)
	local _, class = UnitClass(unit)
	local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
	local c = class and colors and colors[class]
	if c then return c.r, c.g, c.b end
	return 0.8, 0.8, 0.8
end

local function Edge(b)
	if BarLook(Cfg()) then
		-- the target bar's own red glow for aggro, and its bright edge for your target (or under the mouse)
		if b.aggro then b.dGlow:SetVertexColor(1, 0.15, 0.1) b.dGlow:Show() else b.dGlow:Hide() end
		if b.isTarget or b.hovering then b.dHigh:Show() else b.dHigh:Hide() end
		return
	end
	b.dGlow:Hide() b.dHigh:Hide()
	if b.aggro then b:SetBackdropBorderColor(1, 0.15, 0.1, 1)
	elseif b.isTarget then b:SetBackdropBorderColor(1, 0.82, 0.1, 1)
	else b:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1) end
end

local function UpdateIncoming(b)
	local c = Cfg()
	local inc = b.inc
	if not c.incoming or b.gone then inc:Hide() return end
	local amount, sure = 0, true
	if b.fake then amount = (b.fake.inc or 0) * (b.maxHP or 1) else amount, sure = Incoming(b.live or b.unit) end
	local hp, hpMax = b.curHP or 0, b.maxHP or 1
	if amount <= 0 and sure then inc:Hide() return end
	-- a heal of unknown size is drawn as a tenth of their life
	if amount <= 0 then amount = hpMax * 0.1 end
	local wAll = b.hp:GetWidth() or 0
	local from = wAll * hp / hpMax
	local w = min(wAll - from, wAll * amount / hpMax)
	if w < 1 then inc:Hide() return end
	inc:ClearAllPoints()
	inc:SetPoint("TOPLEFT", b.hp, "TOPLEFT", from, 0)
	inc:SetPoint("BOTTOMLEFT", b.hp, "BOTTOMLEFT", from, 0)
	inc:SetWidth(w)
	inc:Show()
end

local function UpdateHealth(b)
	if b.fake then return end
	local u = b.live or b.unit
	if not UnitExists(u) then return end
	local c = Cfg()
	local hp, hpMax = UnitHealth(u) or 0, UnitHealthMax(u) or 1
	if hpMax <= 0 then hpMax = 1 end
	local off = not UnitIsConnected(b.isPet and u or b.unit)      -- (a vehicle: whether its driver is there)
	local dead = UnitIsDeadOrGhost(u)
	b.gone = off or dead
	if b.gone then hp = 0 end
	b.curHP, b.maxHP = hp, hpMax
	b.hp:SetMinMaxValues(0, hpMax)
	b.hp:SetValue(hp)
	ShaggyBars.SetSpark(b.hp, hp, b.maxHP)
	local frac = hp / hpMax
	if c.color == "class" then
		b.hp:SetStatusBarColor(ClassColor(b.unit))
	elseif c.color == "health" then
		b.hp:SetStatusBarColor(min(1, 2 - frac * 2) * 0.85, min(1, frac * 2) * 0.75, 0.08)
	else
		b.hp:SetStatusBarColor(0.62, 0.07, 0.05)
	end
	local text = ""
	if off then text = "|cff999999OFF|r"
	elseif UnitIsGhost(u) then text = "|cff999999GHOST|r"
	elseif dead then text = "|cffff4040DEAD|r"
	elseif c.text == "deficit" then
		if hpMax - hp >= 1 and frac < 0.995 then text = "-" .. Short(hpMax - hp) end
	elseif c.text == "percent" then text = floor(frac * 100 + 0.5) .. "%"
	elseif c.text == "health" then text = Short(hp) end
	b.info:SetText(text)
	UpdateIncoming(b)
end

local function UpdatePower(b)
	if b.fake then return end
	local u = b.live or b.unit
	if not Cfg().power or not UnitExists(u) then return end
	local pMax = UnitPowerMax(u) or 0
	b.power:SetMinMaxValues(0, pMax > 0 and pMax or 1)
	b.power:SetValue(b.gone and 0 or (UnitPower(u) or 0))
	ShaggyBars.SetSpark(b.power, b.gone and 0 or (UnitPower(u) or 0), pMax)
	local t = UnitPowerType(u)
	local col = PowerBarColor and (PowerBarColor[t] or PowerBarColor[0])
	if col then b.power:SetStatusBarColor(col.r, col.g, col.b) else b.power:SetStatusBarColor(0.2, 0.35, 0.9) end
end

-- V: it is the vehicle's life, not theirs. It stands at the left end of the name's line, across from the cure square
-- (in the plain box, where the name starts at the left, the name makes room for it).
-- Zzz, in the same place and the same blue, on your own frame: you are resting (in an inn or a city, where rested
-- experience builds up). The game says so only of yourself. In a vehicle the V goes first.
local function ShowV(b, on, text)
	text = on and (text or "V") or false
	if b.vShown == text then return end
	b.vShown = text
	if text then b.vmark:SetText(text) b.vmark:Show() else b.vmark:Hide() end
	if b.nameWide then
		local room = text and (text == "V" and b.vRoom or floor((b.vmark:GetStringWidth() or 18) + 0.5) + 3) or 0
		b.name:SetPoint("TOPLEFT", 6 + room, -5)
		b.name:SetWidth(b.nameWide - room)
	end
end

local function UpdateName(b)
	if b.fake then return end
	local u = b.unit
	if not UnitExists(u) then return end
	local swap = b.live and b.live ~= u
	local name = UnitName(swap and b.isPet and b.live or u) or "?"
	b.name:SetText(name)
	local v = swap and not b.isPet
	local rest = not v and not b.isPet and IsResting and IsResting() and UnitIsUnit(u, "player")
	ShowV(b, v or rest, rest and "Zzz" or nil)
	if swap and b.isPet then b.name:SetTextColor(ClassColor(b.live))
	elseif b.isPet then b.name:SetTextColor(0.75, 0.75, 0.7) else b.name:SetTextColor(ClassColor(u)) end
end

local function SetIcon(ic, icon, count, duration, expires)
	ic.tex:SetTexture(icon)
	ic.count:SetText(count and count > 1 and count or "")
	if duration and duration > 0 and expires then
		ic.cd:SetCooldown(expires - duration, duration)
		ic.cd:Show()
	else
		ic.cd:Hide()
	end
	ic:Show()
end

local function UpdateAuras(b)
	if b.fake then return end
	local u = b.live or b.unit
	if not UnitExists(u) then return end
	local c = Cfg()
	local shown = 0
	local want = min(c.icons or 0, #b.icons)
	if want > 0 then
		for i = 1, 40 do
			local name, _, icon, count, _, duration, expires, caster = UnitBuff(u, i)
			if not name then break end
			if caster == "player" then
				local timed = duration and duration > 0
				if (timed and (duration <= 300 or c.longBuffs)) or (count and count > 0) or (not timed and c.longBuffs) then
					shown = shown + 1
					SetIcon(b.icons[shown], icon, count, duration, expires)
					if shown >= want then break end
				end
			end
		end
	end
	for i = shown + 1, #b.icons do b.icons[i]:Hide() end
	-- the mark that stops your shield or bubble
	local blocker = c.blocker and BLOCKERS[playerClass]
	local bname = blocker and GetSpellInfo(blocker)
	if bname then
		local name, _, icon, _, _, duration, expires = UnitDebuff(u, bname)
		if name then SetIcon(b.block, icon, 0, duration, expires) else b.block:Hide() end
	else
		b.block:Hide()
	end
end

-- the cure square: red when this one has something your class can take off
local function LightCure(b, n, name, kind)
	local sq = b.cure
	sq.lit, sq.what, sq.kind = n, name, kind
	if n then
		sq.fill:SetVertexColor(0.95, 0.08, 0.05, 1)
		sq.edge:SetVertexColor(1, 0.55, 0.45, 1)
		sq.mark:SetText(n == 2 and "R" or "")
	else
		sq.fill:SetVertexColor(0.06, 0.04, 0.04, 0.85)
		sq.edge:SetVertexColor(0.45, 0.4, 0.34, 0.9)
		sq.mark:SetText("")
	end
end

UpdateCure = function(b)
	if b.fake then return end
	if not cure[1] or not bar.cfg.cure then return end
	local u = b.live or b.unit
	if not UnitExists(u) then return end
	local hit, hitName, hitKind
	if not UnitIsDeadOrGhost(u) and UnitCanAssist("player", u) then
		for i = 1, 40 do
			local name, _, _, _, kind = UnitDebuff(u, i)
			if not name then break end
			if kind and not LEAVE_ON[name] then
				if cure[1].types[kind] then hit, hitName, hitKind = 1, name, kind break end
				if cure[2] and cure[2].types[kind] and not hit then hit, hitName, hitKind = 2, name, kind end
			end
		end
	end
	if hit ~= b.cure.lit or hitName ~= b.cure.what then LightCure(b, hit, hitName, hitKind) end
end

local function UpdateThreat(b)
	if b.fake then return end
	local u = b.live or b.unit
	local s = UnitExists(u) and UnitThreatSituation and UnitThreatSituation(u)
	b.aggro = s and s >= 2 or false
	Edge(b)
end

local function UpdateTarget(b)
	if b.fake then return end
	local u = b.live or b.unit
	b.isTarget = UnitExists(u) and UnitIsUnit(u, "target") or false
	Edge(b)
end

-- ------------------------------------------------------------------------------------------------
-- trying it out: made-up people, so the frames can be looked at without a group
-- ------------------------------------------------------------------------------------------------
local FAKE_NAMES = { "Aldric", "Brenna", "Corvin", "Dalia", "Edric", "Fenna", "Garrick", "Hesper", "Ivo", "Jorun",
	"Kestrel", "Lorcan", "Maeve", "Nyle", "Orla", "Perrin", "Quill", "Rowan", "Sunniva", "Tobin" }
local FAKE_CLASSES = { "WARRIOR", "PRIEST", "MAGE", "DRUID", "PALADIN", "ROGUE", "SHAMAN", "HUNTER", "WARLOCK", "DEATHKNIGHT" }
local FAKE_LIFE = { 1, 0.82, 0.55, 0.97, 0.3, 1, 0.68, 0, 0.9, 0.74, 1, 0.42 }
local FAKE_ICONS = { [[Interface\Icons\Spell_Holy_FlashHeal]], [[Interface\Icons\Spell_Nature_Rejuvenation]],
	[[Interface\Icons\Spell_Holy_PowerWordShield]], [[Interface\Icons\Spell_Holy_Renew]] }

local function Fake(i, isPet)
	local f = { name = FAKE_NAMES[(i - 1) % #FAKE_NAMES + 1], class = FAKE_CLASSES[(i - 1) % #FAKE_CLASSES + 1],
		life = FAKE_LIFE[(i - 1) % #FAKE_LIFE + 1], max = 18000 + (i * 1373) % 9000 }
	if isPet then f.name, f.class, f.life, f.max = f.name .. "'s pet", nil, i % 3 == 0 and 0.6 or 1, 9000 end
	f.dead = f.life == 0
	f.off = i % 17 == 0
	f.inc = (not f.dead and f.life < 0.9 and i % 2 == 1) and 0.18 or nil
	f.icons = (not f.dead and i % 3 ~= 0) and (i % 4 + 1) or 0
	f.aggro = i % 10 == 1
	f.target = i == 3
	f.far = i % 9 == 0
	f.block = i % 6 == 2
	f.vehicle = i == 4
	f.cure = (not f.dead and i % 4 == 2) and (i % 8 == 6 and 2 or 1) or nil
	return f
end

local function RenderFake(b)
	local f, c = b.fake, Cfg()
	local r, g, bl = 0.75, 0.75, 0.7
	local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
	local cc = f.class and colors and colors[f.class]
	if cc then r, g, bl = cc.r, cc.g, cc.b end
	b.name:SetText(f.name)
	ShowV(b, f.vehicle)
	b.name:SetTextColor(r, g, bl)
	b.gone = f.dead or f.off
	local hp = b.gone and 0 or floor(f.max * f.life)
	b.curHP, b.maxHP = hp, f.max
	b.hp:SetMinMaxValues(0, f.max)
	b.hp:SetValue(hp)
	ShaggyBars.SetSpark(b.hp, hp, b.maxHP)
	local frac = hp / f.max
	if c.color == "class" then b.hp:SetStatusBarColor(r, g, bl)
	elseif c.color == "health" then b.hp:SetStatusBarColor(min(1, 2 - frac * 2) * 0.85, min(1, frac * 2) * 0.75, 0.08)
	else b.hp:SetStatusBarColor(0.62, 0.07, 0.05) end
	local text = ""
	if f.off then text = "|cff999999OFF|r"
	elseif f.dead then text = "|cffff4040DEAD|r"
	elseif c.text == "deficit" then if frac < 0.995 then text = "-" .. Short(f.max - hp) end
	elseif c.text == "percent" then text = floor(frac * 100 + 0.5) .. "%"
	elseif c.text == "health" then text = Short(hp) end
	b.info:SetText(text)
	if c.power then
		b.power:SetMinMaxValues(0, 100)
		b.power:SetValue(b.gone and 0 or 35 + (f.max % 60))
		ShaggyBars.SetSpark(b.power, b.gone and 0 or 35 + (f.max % 60), 100)
		b.power:SetStatusBarColor(0.2, 0.35, 0.9)
	end
	local want = min(c.icons or 0, f.icons, #b.icons)
	for i, ic in ipairs(b.icons) do
		if i <= want then SetIcon(ic, FAKE_ICONS[(i - 1) % #FAKE_ICONS + 1], i == 2 and 3 or 0, 15, GetTime() + 4 + i * 3) else ic:Hide() end
	end
	if c.blocker and f.block and not f.dead then SetIcon(b.block, [[Interface\Icons\Spell_Holy_AshesToAshes]], 0, 15, GetTime() + 9) else b.block:Hide() end
	LightCure(b, cure[1] and f.cure and (cure[f.cure] and f.cure or 1) or nil, f.cure and "A made-up curse" or nil, "Curse")
	b.aggro, b.isTarget = f.aggro, f.target
	Edge(b)
	local a = (c.range and (f.far or f.off)) and 0.4 or 1
	b.alphaNow = a
	b:SetAlpha(a)
	UpdateIncoming(b)
end

local function UpdateAll(b)
	if b.fake then RenderFake(b) return end
	if not UnitExists(b.unit) then return end
	b.live = Live(b)
	UpdateName(b)
	UpdateHealth(b)
	UpdatePower(b)
	UpdateAuras(b)
	UpdateCure(b)
	UpdateThreat(b)
	UpdateTarget(b)
end

local function MakeIcon(b)
	local ic = CreateFrame("Frame", nil, b)
	ic:SetFrameLevel(b:GetFrameLevel() + 3)
	ic.tex = ic:CreateTexture(nil, "ARTWORK")
	ic.tex:SetAllPoints()
	ic.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	ic.cd = CreateFrame("Cooldown", nil, ic, "CooldownFrameTemplate")
	ic.cd:SetAllPoints()
	if ic.cd.SetReverse then ic.cd:SetReverse(true) end
	ic.count = ic:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	ic.count:SetPoint("BOTTOMRIGHT", 2, -2)
	ic:Hide()
	return ic
end

local BACKDROP = { bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = EDGE, edgeSize = 10,
	insets = { left = 2, right = 2, top = 2, bottom = 2 } }

local function Style(b)
	local c = Cfg()
	if BarLook(c) then
		local w, h, k, nameSize, barsH = BarParts(c)
		b:SetWidth(w) b:SetHeight(h)
		b:SetBackdrop(nil)
		local top = -(nameSize + 4)          -- where the bars' part starts, under the name
		local two = c.power and true or false
		b.hp:ClearAllPoints()
		b.hp:SetPoint("TOP", b, "TOP", 0, top - 3 * k)
		b.hp:SetWidth(305 * k) b.hp:SetHeight(15 * k)
		if two then
			b.power:ClearAllPoints()
			b.power:SetPoint("TOP", b, "TOP", 0, top - 28 * k)
			b.power:SetWidth(274 * k) b.power:SetHeight(10 * k)
			b.power:Show()
		else
			b.power:Hide()
		end
		b.dBack:SetTexture(TARGET .. (two and "Backdrop2Bars" or "Backdrop"))
		b.dBorder:SetTexture(TARGET .. (two and "Border2Bars" or "Border"))
		b.dHigh:SetTexture(TARGET .. (two and "Border2BarsHighlight" or "BorderHighlight"))
		b.dGlow:SetTexture(TARGET .. (two and "Glow2Bars" or "Glow"))
		for _, t in ipairs({ b.dBack, b.dBorder, b.dHigh, b.dGlow }) do
			t:SetWidth(512 * k) t:SetHeight(128 * k)
			t:ClearAllPoints()
			t:SetPoint("TOP", b, "TOP", 0, top + 53 * k)
		end
		b.dBack:Show() b.dBorder:Show()
		b.hover:Hide()
		SetFont(b.name, nameSize)
		b.name:ClearAllPoints()
		b.name:SetPoint("TOP", b, "TOP", 0, 0)
		b.name:SetWidth(w) b.name:SetHeight(nameSize + 2)
		b.name:SetJustifyH("CENTER")
		SetFont(b.info, max(8, min(13, floor(13 * k + 2.5))))
		b.info:ClearAllPoints()
		b.info:SetPoint("RIGHT", b.hp, "RIGHT", -4, 0)
		-- icons in a row under the bars, the blocking mark at the right end
		local is = c.iconSize or 14
		local left = -305 * k / 2
		for i, ic in ipairs(b.icons) do
			ic:SetWidth(is) ic:SetHeight(is)
			ic:ClearAllPoints()
			ic:SetPoint("TOPLEFT", b, "TOP", left + (i - 1) * (is + 1), top - barsH - 1)
		end
		b.block:SetWidth(is) b.block:SetHeight(is)
		b.block:ClearAllPoints()
		b.block:SetPoint("TOPRIGHT", b, "TOP", -left, top - barsH - 1)
		-- the cure square: at the right end of the name's line
		local cs = max(8, floor(nameSize / NAME + 0.5))
		b.cure:SetWidth(cs) b.cure:SetHeight(cs)
		b.cure:ClearAllPoints()
		b.cure:SetPoint("TOPRIGHT", b, "TOP", -left - max(8, floor(24 * k + 0.5)) + 3, -1)
		-- the V: at its left end
		SetFont(b.vmark, nameSize)
		b.vmark:ClearAllPoints()
		b.vmark:SetPoint("TOPLEFT", b, "TOP", left + max(8, floor(24 * k + 0.5)) - 3, 0)
		b.vmark:SetHeight(nameSize + 2)
		b.nameWide = nil
		Edge(b)
		return
	end
	-- the plain box
	local w, h = c.w or 100, c.h or 38
	b:SetWidth(w) b:SetHeight(h)
	b:SetBackdrop(BACKDROP)
	b:SetBackdropColor(0.03, 0.02, 0.02, 0.9)
	b.dBack:Hide() b.dBorder:Hide()
	local ph = c.power and max(3, floor(h * 0.1)) or 0
	b.hp:ClearAllPoints()
	b.hp:SetPoint("TOPLEFT", 3, -3)
	b.hp:SetPoint("BOTTOMRIGHT", -3, 3 + (ph > 0 and ph + 1 or 0))
	if ph > 0 then
		b.power:ClearAllPoints()
		b.power:SetPoint("BOTTOMLEFT", 3, 3)
		b.power:SetPoint("BOTTOMRIGHT", -3, 3)
		b.power:SetHeight(ph)
		b.power:Show()
	else
		b.power:Hide()
	end
	local size = max(8, min(13, floor(h * 0.3)))
	SetFont(b.name, size * NAME)
	SetFont(b.info, max(8, size - 1))
	b.name:ClearAllPoints()
	b.name:SetPoint("TOPLEFT", 6, -5)
	b.name:SetJustifyH("LEFT")
	b.name:SetWidth(w - 12)
	b.name:SetHeight(size + 2)
	SetFont(b.vmark, size * NAME)
	b.vmark:ClearAllPoints()
	b.vmark:SetPoint("TOPLEFT", 6, -5)
	b.vmark:SetHeight(size + 2)
	b.nameWide, b.vRoom = w - 12, floor(size * NAME + 0.5) + 2
	local v = b.vShown
	b.vShown = nil
	ShowV(b, v, v or nil)
	b.info:ClearAllPoints()
	b.info:SetPoint("BOTTOMRIGHT", b.hp, "BOTTOMRIGHT", -3, 2)
	local is = c.iconSize or 14
	for i, ic in ipairs(b.icons) do
		ic:SetWidth(is) ic:SetHeight(is)
		ic:ClearAllPoints()
		ic:SetPoint("BOTTOMLEFT", b.hp, "BOTTOMLEFT", 2 + (i - 1) * (is + 1), 2)
	end
	b.block:SetWidth(is) b.block:SetHeight(is)
	b.block:ClearAllPoints()
	-- the cure square in the top right corner, the blocking mark beside it
	local cs = max(8, min(14, floor(h * 0.3)))
	b.cure:SetWidth(cs) b.cure:SetHeight(cs)
	b.cure:ClearAllPoints()
	b.cure:SetPoint("TOPRIGHT", b.hp, "TOPRIGHT", -2, -2)
	b.block:SetPoint("TOPRIGHT", b.hp, "TOPRIGHT", -(cs + 5), -2)
	Edge(b)
end

local function OnEnter(self)
	self.hovering = true
	if BarLook(Cfg()) then Edge(self) else self.hover:Show() end
	local c = Cfg()
	if c.tips and (c.tipsCombat or not InCombatLockdown()) and UnitExists(self.unit) then
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.live and UnitExists(self.live) and self.live or self.unit)
		GameTooltip:Show()
	end
end
local function OnLeave(self)
	self.hovering = false
	self.hover:Hide()
	Edge(self)
	GameTooltip:Hide()
end

local count = 0
local function MakeButton(unit, holder, isPet)
	count = count + 1
	local b = CreateFrame("Button", "ShaggyBarsHealUnit" .. count, holder, "SecureUnitButtonTemplate")
	b.unit, b.isPet = unit, isPet
	b:SetAttribute("unit", unit)
	b:RegisterForClicks("AnyUp")
	b.menu, b.showmenu = ShowMenu, ShowMenu
	-- the target bar's art (the Diablo look): its dark back under the bars...
	b.dBack = b:CreateTexture(nil, "BACKGROUND")
	b.dBack:Hide()
	b.hp = CreateFrame("StatusBar", nil, b)
	b.hp:SetStatusBarTexture(BAR)
	ShaggyBars.AddSpark(b.hp)
	b.hp:SetFrameLevel(b:GetFrameLevel() + 1)
	b.inc = b.hp:CreateTexture(nil, "OVERLAY")
	b.inc:SetTexture(BAR)
	b.inc:SetVertexColor(0.25, 0.95, 0.35, 0.75)
	b.inc:Hide()
	b.power = CreateFrame("StatusBar", nil, b)
	b.power:SetStatusBarTexture(BAR)
	ShaggyBars.AddSpark(b.power)
	b.power:SetFrameLevel(b:GetFrameLevel() + 1)
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints()
	over:SetFrameLevel(b:GetFrameLevel() + 2)
	-- ...and its frame, bright edge and glow over them
	b.dGlow = over:CreateTexture(nil, "BACKGROUND")
	b.dBorder = over:CreateTexture(nil, "BORDER")
	b.dHigh = over:CreateTexture(nil, "ARTWORK")
	b.dGlow:Hide() b.dBorder:Hide() b.dHigh:Hide()
	b.name = over:CreateFontString(nil, "OVERLAY")
	b.name:SetPoint("TOPLEFT", 6, -5)
	b.name:SetJustifyH("LEFT")
	b.name:SetJustifyV("TOP")
	b.vmark = over:CreateFontString(nil, "OVERLAY")
	b.vmark:SetJustifyV("TOP")
	b.vmark:SetTextColor(0.5, 0.78, 1)
	SetFont(b.vmark, 10)
	b.vmark:SetText("V")
	b.vmark:Hide()
	b.info = over:CreateFontString(nil, "OVERLAY")
	b.info:SetPoint("BOTTOMRIGHT", b.hp, "BOTTOMRIGHT", -3, 2)
	b.info:SetJustifyH("RIGHT")
	b.hover = over:CreateTexture(nil, "OVERLAY")
	b.hover:SetTexture(WHITE)
	b.hover:SetVertexColor(1, 1, 1, 0.08)
	b.hover:SetPoint("TOPLEFT", 3, -3)
	b.hover:SetPoint("BOTTOMRIGHT", -3, 3)
	b.hover:Hide()
	b.icons = {}
	for i = 1, 6 do b.icons[i] = MakeIcon(b) end
	b.block = MakeIcon(b)
	b.block.tex:SetVertexColor(1, 0.45, 0.45)
	-- the cure square: a button of its own on top of the frame (a click on it cures, and does not reach the frame)
	local sq = CreateFrame("Button", "ShaggyBarsHealCure" .. count, b, "SecureActionButtonTemplate")
	b.cure = sq
	sq:SetAttribute("unit", unit)
	sq:RegisterForClicks("AnyUp")
	sq:SetFrameLevel(b:GetFrameLevel() + 5)
	sq:SetWidth(10) sq:SetHeight(10)
	sq.edge = sq:CreateTexture(nil, "BACKGROUND")
	sq.edge:SetTexture(WHITE)
	sq.edge:SetAllPoints()
	sq.fill = sq:CreateTexture(nil, "BORDER")
	sq.fill:SetTexture(WHITE)
	sq.fill:SetPoint("TOPLEFT", 1, -1)
	sq.fill:SetPoint("BOTTOMRIGHT", -1, 1)
	sq.mark = sq:CreateFontString(nil, "OVERLAY")
	SetFont(sq.mark, 8)
	sq.mark:SetPoint("CENTER", 0, 0)
	sq.mark:SetTextColor(1, 1, 1)
	sq:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if self.lit then
			GameTooltip:AddLine(self.what or "A debuff", 1, 0.3, 0.25)
			local c = cure[self.lit]
			GameTooltip:AddLine((self.lit == 2 and "Right-click: " or "Click: ") .. (c and c.spell or "cure"), 1, 1, 1)
		else
			GameTooltip:AddLine("Nothing to take off", 0.8, 0.8, 0.8)
			if cure[1] then GameTooltip:AddLine("Click: " .. cure[1].spell, 0.6, 0.6, 0.6) end
			if cure[2] then GameTooltip:AddLine("Right-click: " .. cure[2].spell, 0.6, 0.6, 0.6) end
		end
		GameTooltip:Show()
	end)
	sq:SetScript("OnLeave", function() GameTooltip:Hide() end)
	sq:Hide()
	LightCure(b, nil)
	b:HookScript("OnEnter", OnEnter)
	b:HookScript("OnLeave", OnLeave)
	b:HookScript("OnShow", UpdateAll)
	b:Hide()
	buttons[#buttons + 1] = b
	byUnit[unit] = b
	return b
end

-- ------------------------------------------------------------------------------------------------
-- where each frame goes (out of combat only)
-- ------------------------------------------------------------------------------------------------
local function Put(f, anchor, x, y)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", anchor, "TOPLEFT", x, -y)
end

local function Split(c) return c.split and c.byGroup and c.raid and c.enabled ~= false end

local function Watch(b, on)
	if on then
		if not b.watched then
			-- (a frame left on show by a test goes at once; the game shows it again when its unit is there)
			if not UnitExists(b.unit) then b:Hide() end
			RegisterUnitWatch(b)
			b.watched = true
		end
	elseif b.watched then
		UnregisterUnitWatch(b)
		b.watched = false
		b:Hide()
	end
end

local function Drivers()
	local c = Cfg()
	if c.enabled == false then
		UnregisterStateDriver(partyHolder, "visibility")
		UnregisterStateDriver(raidHolder, "visibility")
		partyHolder:Hide()
		raidHolder:Hide()
		return
	end
	if test then
		-- trying it out: the made-up party or raid is simply shown
		UnregisterStateDriver(partyHolder, "visibility")
		UnregisterStateDriver(raidHolder, "visibility")
		if test == "party" then partyHolder:Show() raidHolder:Hide() else partyHolder:Hide() raidHolder:Show() end
		return
	end
	RegisterStateDriver(partyHolder, "visibility", "[group:raid] hide; [group:party] " .. (c.party and "show" or "hide") .. "; " .. (c.solo and "show" or "hide"))
	RegisterStateDriver(raidHolder, "visibility", c.raid and "[group:raid] show; hide" or "hide")
end

local HEADER_H = 14

-- ------------------------------------------------------------------------------------------------
-- the line over a group ("Party", "Group 1"): right-click it for the party and raid menu
-- ------------------------------------------------------------------------------------------------
local headMenu = CreateFrame("Frame", "ShaggyBarsHealHeadMenu", UIParent, "UIDropDownMenuTemplate")

local function Word(global, plain)
	local v = rawget(_G, global)
	return type(v) == "string" and v or plain
end

local function HeaderMenu()
	local inRaid = (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0
	local inParty = (GetNumPartyMembers and GetNumPartyMembers() or 0) > 0
	local grouped = inRaid or inParty
	local leader = (IsRaidLeader and IsRaidLeader()) or (IsPartyLeader and IsPartyLeader()) or false
	local helper = leader or (IsRaidOfficer and IsRaidOfficer()) or false
	local m = { { text = inRaid and "Raid" or "Party", isTitle = true, notCheckable = true } }
	local function Add(text, func, off) m[#m + 1] = { text = text, func = func, notCheckable = true, disabled = off or nil } end
	if grouped then
		Add(Word("READY_CHECK", "Ready check"), function() DoReadyCheck() end, not helper)
		if not inRaid then Add(Word("CONVERT_TO_RAID", "Convert to raid"), function() ConvertToRaid() end, not leader) end
		-- who gets the loot
		local method = GetLootMethod and GetLootMethod()
		local loot = {}
		for _, k in ipairs({ { "freeforall", Word("LOOT_FREE_FOR_ALL", "Free for all") }, { "roundrobin", Word("LOOT_ROUND_ROBIN", "Round robin") },
			{ "group", Word("LOOT_GROUP_LOOT", "Group loot") }, { "needbeforegreed", Word("LOOT_NEED_BEFORE_GREED", "Need before greed") },
			{ "master", Word("LOOT_MASTER_LOOTER", "Master looter") } }) do
			loot[#loot + 1] = { text = k[2], checked = method == k[1], disabled = not leader or nil, func = function()
				if k[1] == "master" then SetLootMethod("master", UnitName("player")) else SetLootMethod(k[1]) end
				CloseDropDownMenus()
			end }
		end
		m[#m + 1] = { text = Word("LOOT_METHOD", "Loot method"), notCheckable = true, hasArrow = true, menuList = loot }
	end
	-- how hard: anyone alone, the leader in a group
	local may = leader or not grouped
	local dd, dl = GetDungeonDifficulty and GetDungeonDifficulty(), {}
	for i, name in ipairs({ Word("DUNGEON_DIFFICULTY1", "Normal"), Word("DUNGEON_DIFFICULTY2", "Heroic") }) do
		dl[i] = { text = name, checked = dd == i, disabled = not may or nil, func = function() SetDungeonDifficulty(i) CloseDropDownMenus() end }
	end
	m[#m + 1] = { text = Word("DUNGEON_DIFFICULTY", "Dungeon difficulty"), notCheckable = true, hasArrow = true, menuList = dl }
	local rd, rl = GetRaidDifficulty and GetRaidDifficulty(), {}
	for i, name in ipairs({ Word("RAID_DIFFICULTY1", "10 player"), Word("RAID_DIFFICULTY2", "25 player"),
		Word("RAID_DIFFICULTY3", "10 player (heroic)"), Word("RAID_DIFFICULTY4", "25 player (heroic)") }) do
		rl[i] = { text = name, checked = rd == i, disabled = not may or nil, func = function() SetRaidDifficulty(i) CloseDropDownMenus() end }
	end
	m[#m + 1] = { text = Word("RAID_DIFFICULTY", "Raid difficulty"), notCheckable = true, hasArrow = true, menuList = rl }
	Add(Word("RESET_INSTANCES", "Reset all instances"), function() ResetInstances() end, not may)
	Add("Raid window", function() if ToggleFriendsFrame then ToggleFriendsFrame(5) end end)
	if grouped then Add(inRaid and "Leave the raid" or "Leave the party", function() LeaveParty() end) end
	m[#m + 1] = { text = "Heal frames", isTitle = true, notCheckable = true }
	Add("Settings", function() if SB.OpenOptions then SB.OpenOptions() end end)
	Add(Word("CANCEL", "Cancel"), function() end)
	SB.Menu(m, headMenu)
end
SB.HealHeaderMenu = HeaderMenu

local function MakeHeader(parent)
	local hd = CreateFrame("Button", nil, parent)
	hd:SetHeight(HEADER_H - 2)
	hd:RegisterForClicks("RightButtonUp")
	hd.fs = hd:CreateFontString(nil, "OVERLAY")
	SetFont(hd.fs, 10)       -- (before any text is put in it: the game refuses text in a string with no font)
	hd.fs:SetAllPoints()
	hd.fs:SetJustifyH("CENTER")
	hd.fs:SetTextColor(1, 0.82, 0)
	hd:SetScript("OnClick", function() HeaderMenu() end)
	hd:SetScript("OnEnter", function(self) self.fs:SetTextColor(1, 1, 1) end)
	hd:SetScript("OnLeave", function(self) self.fs:SetTextColor(1, 0.82, 0) end)
	hd:Hide()
	return hd
end

local function Layout()
	if not bar then return end
	if InCombatLockdown() then SB.Later(bar, "Layout") return end
	local c = Cfg()
	local w, h = Cell(c)
	local gapX, gapY = c.gapX or c.gap or 3, c.gapY or c.gap or 3
	local cw, ch = w + gapX, h + gapY
	local on = c.enabled ~= false
	local across = c.across
	for _, b in ipairs(buttons) do
		Style(b)
		-- the clicks go where the life shown is (the game sees to it, in combat too)
		b:SetAttribute("toggleForVehicle", c.vehicle and true or nil)
		b.cure:SetAttribute("toggleForVehicle", c.vehicle and true or nil)
	end
	if not on then test = nil end
	local testRaid = type(test) == "number" and test or nil
	-- you and your party, their pets alongside
	local phdr = c.headers and HEADER_H or 0
	for i, b in ipairs(partyBtns) do
		if across then Put(b, partyHolder, (i - 1) * cw, phdr) else Put(b, partyHolder, 0, phdr + (i - 1) * ch) end
		Watch(b, on and not test)
	end
	for i, b in ipairs(petBtns) do
		if across then Put(b, partyHolder, (i - 1) * cw, phdr + ch) else Put(b, partyHolder, cw, phdr + (i - 1) * ch) end
		Watch(b, on and c.pets and not test)
	end
	if phdr > 0 and on then
		partyHeader.fs:SetText("Party")
		partyHeader:SetWidth(w)
		Put(partyHeader, partyHolder, 0, 0)
		partyHeader:Show()
	else
		partyHeader:Hide()
	end
	-- the raid: by group (in one block, or each group in a frame of its own), or simply in order
	local n = testRaid or (GetNumRaidMembers and GetNumRaidMembers() or 0)
	local split = Split(c)
	local hdr = (c.byGroup and c.headers) and HEADER_H or 0
	-- where a place in the block is: "line" is a group (or a run of five), "slot" a place in it
	-- After "perLine" groups a new line of groups starts: under the first (groups as columns), or beside it
	-- (groups as rows, with "side by side").
	local per = max(1, min(8, c.perLine or 8))
	local function Pos(line, slot)
		local a, z = line % per, floor(line / per)        -- place in its line of groups, and which line
		if across then return z * 5 * cw + slot * cw, a * (ch + hdr) + hdr end
		return a * cw, z * (hdr + 5 * ch) + hdr + slot * ch
	end
	local lines, longest = 0, 0
	local used, filled = {}, {}
	for g = 1, 8 do headers[g]:Hide() end
	if c.byGroup then
		local groups = {}
		for i = 1, n do
			local g
			if testRaid then g = math.ceil(i / 5) else g = select(3, GetRaidRosterInfo(i)) or 8 end
			if g < 1 or g > 8 then g = 8 end
			groups[g] = groups[g] or {}
			tinsert(groups[g], i)
		end
		for g = 1, 8 do
			if groups[g] then
				local anchor, hx, hy = raidHolder, Pos(lines, 0)
				if split then anchor, hx, hy = groupFrames[g], 0, hdr end
				for k, i in ipairs(groups[g]) do
					if k <= 5 then
						if split then
							if across then Put(raidBtns[i], anchor, (k - 1) * cw, hdr) else Put(raidBtns[i], anchor, 0, hdr + (k - 1) * ch) end
						else
							Put(raidBtns[i], anchor, Pos(lines, k - 1))
						end
						used[i] = true
						if k > longest then longest = k end
					end
				end
				filled[g] = min(#groups[g], 5)
				if hdr > 0 then
					headers[g].fs:SetText("Group " .. g)
					headers[g]:SetWidth(w)
					Put(headers[g], anchor, hx, hy - hdr)
					headers[g]:Show()
				end
				lines = lines + 1
			end
		end
	else
		for i = 1, n do
			Put(raidBtns[i], raidHolder, Pos(floor((i - 1) / 5), (i - 1) % 5))
			used[i] = true
		end
		lines, longest = math.ceil(n / 5), min(n, 5)
	end
	-- the rest wait in free places (someone who joins in combat turns up there)
	local k = lines * 5
	local sg, ss = 1, 0
	for i = 1, 40 do
		if not used[i] then
			if split then
				-- the next free place in a group's frame
				while sg <= 8 and max(filled[sg] or 0, ss) >= 5 do sg, ss = sg + 1, 0 end
				local at = max(filled[sg] or 0, ss)
				if sg <= 8 then
					if across then Put(raidBtns[i], groupFrames[sg], at * cw, hdr) else Put(raidBtns[i], groupFrames[sg], 0, hdr + at * ch) end
					ss = at + 1
					filled[sg] = ss
				else
					Put(raidBtns[i], groupFrames[8], 0, hdr)
				end
			else
				Put(raidBtns[i], raidHolder, Pos(floor(k / 5), k % 5))
				k = k + 1
			end
		end
		Watch(raidBtns[i], on and c.raid and not test)
	end
	-- trying it out: the made-up ones are put on show by hand
	for i, b in ipairs(partyBtns) do
		b.fake = test == "party" and Fake(i) or nil
		if test then if b.fake then b:Show() else b:Hide() end end
	end
	for i, b in ipairs(petBtns) do
		b.fake = test == "party" and c.pets and Fake(i, true) or nil
		if test then if b.fake then b:Show() else b:Hide() end end
	end
	for i, b in ipairs(raidBtns) do
		b.fake = testRaid and i <= testRaid and Fake(i) or nil
		if test then if b.fake then b:Show() else b:Hide() end end
	end
	-- the container is as big as what is on show
	local inRaid = testRaid or (n > 0 and c.raid and test ~= "party")
	local bw, bh
	if inRaid and not split then
		local nl = max(1, lines)
		local ns = max(1, c.byGroup and 5 or longest)
		local inLine, runs = min(nl, per), math.ceil(nl / per)
		if runs > 1 then ns = 5 end
		if across then bw, bh = (runs - 1) * 5 * cw + ns * cw - gapX, inLine * (ch + hdr) - gapY
		else bw, bh = inLine * cw - gapX, (runs - 1) * (hdr + 5 * ch) + hdr + ns * ch - gapY end
	else
		local nl = c.pets and 2 or 1
		if across then bw, bh = 5 * cw - gapX, phdr + nl * ch - gapY
		else bw, bh = nl * cw - gapX, phdr + 5 * ch - gapY end
	end
	bar:SetWidth(max(10, bw)) bar:SetHeight(max(10, bh))
	-- the groups' own frames: one group big, the same size as the rest
	for g = 1, 8 do
		local f = groupFrames[g]
		if across then f:SetWidth(5 * cw - gapX) f:SetHeight(hdr + h)
		else f:SetWidth(w) f:SetHeight(hdr + 5 * ch - gapY) end
		f.cfg.scale = c.scale or 1
		SB.Place(f)
		SB.UpdateMover(f)
	end
	if SB.RefreshMovers then SB.RefreshMovers() end
	Drivers()
	for _, b in ipairs(buttons) do if b:IsShown() then UpdateAll(b) end end
end

local function Roster()
	wipe(guidUnit)
	for _, b in ipairs(buttons) do
		if UnitExists(b.unit) then
			local g = UnitGUID(b.unit)
			-- in a raid you are both "player" and a raid unit: the raid one is the frame on show
			if g and (not guidUnit[g] or b.unit:find("^raid")) then guidUnit[g] = b.unit end
			local v = Live(b)
			local vg = v ~= b.unit and UnitGUID(v)
			if vg and not guidUnit[vg] then guidUnit[vg] = v end
		end
	end
	for _, b in ipairs(buttons) do if b:IsShown() then UpdateAll(b) end end
end

-- the game's own party frames, put away (until the next reload brings them back)
local partyHidden
local function HideBlizzardParty()
	if partyHidden or not Cfg().hideParty or InCombatLockdown() then return end
	partyHidden = true
	for i = 1, 4 do
		local f = _G["PartyMemberFrame" .. i]
		if f then
			f:UnregisterAllEvents()
			f:SetParent(SB.hidden)
		end
	end
end

-- trying it out: "party", 10, 25 or 40; nil ends it
function SB.HealTest(mode)
	if not bar then return end
	if InCombatLockdown() then SB.Print("not in combat.") return end
	if mode and bar.cfg.enabled == false then SB.Print("switch the heal frames on first.") return end
	if mode == test then mode = nil end       -- the same button again ends it
	test = mode
	Layout()
	Roster()
	SB.UpdateMover(bar)
end

-- ------------------------------------------------------------------------------------------------
-- events
-- ------------------------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local bindsSet = false
local HEALTH = { UNIT_HEALTH = true, UNIT_MAXHEALTH = true }
local POWER = { UNIT_MANA = true, UNIT_RAGE = true, UNIT_ENERGY = true, UNIT_FOCUS = true, UNIT_RUNIC_POWER = true,
	UNIT_MAXMANA = true, UNIT_MAXRAGE = true, UNIT_MAXENERGY = true, UNIT_MAXFOCUS = true, UNIT_MAXRUNIC_POWER = true,
	UNIT_DISPLAYPOWER = true }
local STOPS = { UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_INTERRUPTED = true,
	UNIT_SPELLCAST_SUCCEEDED = true }

ev:SetScript("OnEvent", function(self, event, a1, a2, a3, a4, ...)
	if not bar or bar.cfg.enabled == false then return end
	if HEALTH[event] then
		local b = FrameOf(a1) if b and b:IsShown() then UpdateHealth(b) end
	elseif POWER[event] then
		local b = FrameOf(a1) if b and b:IsShown() then UpdatePower(b) end
	elseif event == "UNIT_AURA" then
		local b = FrameOf(a1) if b and b:IsShown() then UpdateAuras(b) UpdateCure(b) end
	elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
		local b = FrameOf(a1) if b and b:IsShown() then UpdateThreat(b) end
	elseif event == "UNIT_NAME_UPDATE" then
		local b = byUnit[a1] if b and b:IsShown() then UpdateName(b) end
	elseif event == "PLAYER_UPDATE_RESTING" then
		-- (into an inn or a city, or out of one: the Zzz on your own frame)
		for _, b in ipairs(buttons) do if b:IsShown() and not b.fake then UpdateName(b) end end
	elseif event == "PLAYER_TARGET_CHANGED" then
		for _, b in ipairs(buttons) do if b:IsShown() or b.isTarget then UpdateTarget(b) end end
	elseif event == "UNIT_SPELLCAST_SENT" then
		if a1 == "player" then sentTarget = a4 end
	elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
		CastStart(a1, a2)
	elseif STOPS[event] then
		CastStop(a1)
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		if a2 == "SPELL_HEAL" and not HC then
			-- a3 is the caster; then name, flags, target, name, flags, spell number, spell name, school, amount, overheal, absorbed, crit
			local _, _, _, _, _, _, spell, _, amount, _, _, crit = a4, ...
			Learn(a3, spell, amount, crit)
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- combat: the made-up frames go, while the frames can still be changed
		if test then
			test = nil
			Layout()
			Roster()
			SB.Print("heal frames: the test ended (combat).")
		end
	elseif event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
		FindRangeSpell()
		-- (a cure just learned goes on the squares; in combat that waits until it ends)
		SB.HealApplyBinds()
		if event == "ACTIVE_TALENT_GROUP_CHANGED" and SB.RefreshPane then SB.RefreshPane() end
	else
		-- the group changed, a pet came or went, or we just arrived
		if not bindsSet and not InCombatLockdown() then
			-- the first time, once the spellbook can be read (the first clicks are made from the spells you know)
			bindsSet = true
			FindRangeSpell()
			SB.HealApplyBinds()
		end
		FindHealComm()
		HideBlizzardParty()
		Layout()
		Roster()
	end
end)

local EVENTS = { "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "UNIT_PET", "PLAYER_ENTERING_WORLD", "PARTY_MEMBER_ENABLE",
	"PARTY_MEMBER_DISABLE", "PLAYER_TARGET_CHANGED", "UNIT_AURA", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_NAME_UPDATE",
	"PLAYER_UPDATE_RESTING", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED", "COMBAT_LOG_EVENT_UNFILTERED",
	"ACTIVE_TALENT_GROUP_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_REGEN_DISABLED" }
local function Listen(on)
	local lists = { EVENTS }
	for _, set in ipairs({ HEALTH, POWER, STOPS }) do
		local l = {}
		for e in pairs(set) do l[#l + 1] = e end
		lists[#lists + 1] = l
	end
	for _, l in ipairs(lists) do
		for _, e in ipairs(l) do
			if on then ev:RegisterEvent(e) else ev:UnregisterEvent(e) end
		end
	end
end

-- life and power: the game's own word that they changed comes late, and not for each change. So they are looked at 30 times
-- a second as well, and only what is different is drawn again
local quick, quickGap = 0, 0
local function Quick()
	local power = bar.cfg.power
	local n = 0
	for _, b in ipairs(buttons) do
		if b:IsShown() and not b.fake and UnitExists(b.unit) then
			n = n + 1
			local u = b.live and UnitExists(b.live) and b.live or b.unit
			local hp, most, gone = UnitHealth(u), UnitHealthMax(u), (UnitIsDeadOrGhost(u) or not UnitIsConnected(b.isPet and u or b.unit)) and true or false
			if hp ~= b.sawHP or most ~= b.sawMax or gone ~= b.sawGone then
				b.sawHP, b.sawMax, b.sawGone = hp, most, gone
				UpdateHealth(b)
				b.sawPower = nil
			end
			if power then
				local p, pMost = UnitPower(u), UnitPowerMax(u)
				if p ~= b.sawPower or pMost ~= b.sawPowerMax then
					b.sawPower, b.sawPowerMax = p, pMost
					UpdatePower(b)
				end
			end
		end
	end
	return n
end

-- range, and healing on its way: looked at ten times a second
local tick = 0
ev:SetScript("OnUpdate", function(self, e)
	-- life and power: read in every frame for a party, so that a bar moves the moment the game knows; sixty times a
	-- second for a raid (forty frames in every frame would cost more than it shows)
	quick = quick + e
	if quick >= quickGap then
		quick = 0
		if bar and bar.cfg.enabled ~= false then quickGap = Quick() > 10 and 0.016 or 0 end
	end
	tick = tick + e
	if tick < 0.1 then return end
	tick = 0
	if not bar or bar.cfg.enabled == false then return end
	local c = bar.cfg
	swapped = false
	for _, b in ipairs(buttons) do
		if b:IsShown() and not b.fake then
			local u = b.unit
			-- into a vehicle, or out of it
			local live = Live(b)
			if live ~= u then swapped = true end
			if live ~= (b.live or u) then
				local g = UnitGUID(live)
				if g and not guidUnit[g] then guidUnit[g] = live end
				b.sawHP, b.sawPower = nil, nil
				UpdateAll(b)
			end
			if c.range then
				local near = true
				if live ~= u and not UnitIsUnit(u, "player") and not UnitIsUnit(live, "player") then
					-- (a vehicle that no heal can be cast on has no range to it: then theirs counts)
					local r = rangeSpell and IsSpellInRange(rangeSpell, live)
					if r then near = r == 1 else near = UnitInRange(b.isPet and live or u) and true or false end
				elseif live == u and not UnitIsUnit(u, "player") then
					if not UnitIsConnected(u) then near = false
					elseif rangeSpell and not UnitIsDeadOrGhost(u) and UnitIsVisible(u) then
						near = IsSpellInRange(rangeSpell, u) == 1
					elseif b.isPet then near = UnitIsVisible(u) and CheckInteractDistance(u, 4) and true or false
					else near = UnitInRange(u) and true or false end
				end
				local a = near and 1 or 0.4
				if b.alphaNow ~= a then b.alphaNow = a b:SetAlpha(a) end
			elseif b.alphaNow ~= 1 then
				b.alphaNow = 1 b:SetAlpha(1)
			end
			UpdateIncoming(b)
		end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- the bar (what ShaggyBars moves, sizes and lists) and its settings
-- ------------------------------------------------------------------------------------------------
local CLICK_TIP = "A spell's name (drop one here from the spellbook), or: target, menu, focus, assist. A line that starts with / is run as a macro, with %u standing for the one you clicked: /cast [target=%u] Holy Light. Empty: nothing."

function SB.BuildHeal()
	bar = CreateFrame("Frame", "ShaggyBarsHeal", UIParent)
	bar:SetWidth(100) bar:SetHeight(200)
	partyHolder = CreateFrame("Frame", "ShaggyBarsHealParty", bar, "SecureHandlerStateTemplate")
	raidHolder = CreateFrame("Frame", "ShaggyBarsHealRaid", bar, "SecureHandlerStateTemplate")
	for _, hdr in ipairs({ partyHolder, raidHolder }) do
		hdr:SetPoint("TOPLEFT")
		hdr:SetWidth(1) hdr:SetHeight(1)
	end
	SB.Register(bar, "heal", "Heal frames")
	bar.canDisable = true
	for g = 1, 8 do
		-- a raid group's own frame: only somewhere for its five to hang, and something to move
		local f = CreateFrame("Frame", "ShaggyBarsHealGroup" .. g, UIParent)
		f:SetWidth(100) f:SetHeight(200)
		SB.Register(f, "healg" .. g, "Heal frames: group " .. g)
		f.noList = true
		f.NoMover = function() return not Split(bar.cfg) end
		groupFrames[g] = f
		SB.Apply(f)
		local hd = MakeHeader(raidHolder)
		headers[g] = hd
	end
	partyHeader = MakeHeader(partyHolder)
	partyBtns[1] = MakeButton("player", partyHolder)
	petBtns[1] = MakeButton("pet", partyHolder, true)
	for i = 1, 4 do
		partyBtns[i + 1] = MakeButton("party" .. i, partyHolder)
		petBtns[i + 1] = MakeButton("partypet" .. i, partyHolder, true)
	end
	for i = 1, 40 do raidBtns[i] = MakeButton("raid" .. i, raidHolder) end
	bar.Layout = Layout
	bar.ApplyBinds = SB.HealApplyBinds
	bar.Enable = function(self)
		Listen(true)
		Layout()
		Roster()
	end
	bar.Disable = function(self)
		Listen(false)
		Layout()
	end
	bar.ExtraOptions = function(self, w)
		local c = self.cfg
		local function Again() Layout() SB.UpdateMover(self) end
		local function Paint() for _, b in ipairs(buttons) do if b:IsShown() then UpdateAll(b) end end end
		w.Text("Try it out", "|cffffd100")
		w.Text("Fills the frames with a made-up group, to see how they look. Click the same one again to end it; it also ends when combat starts.", "|cffaaaaaa")
		for _, k in ipairs({ { "party", "A party with pets" }, { 10, "A raid of 10" }, { 25, "A raid of 25" }, { 40, "A raid of 40" } }) do
			w.Button((test == k[1] and "> " or "") .. k[2] .. (test == k[1] and " <  (click to end)" or ""), function()
				SB.HealTest(k[1])
				w.Refresh()
			end, 240)
		end
		w.Text("Who gets a frame", "|cffffd100")
		w.Check("You, when you are alone", function() return c.solo end, function(v) c.solo = v Again() end)
		w.Check("Your party", function() return c.party end, function(v) c.party = v Again() end)
		w.Check("Pets (alone and in a party)", function() return c.pets end, function(v) c.pets = v Again() end)
		w.Check("The raid", function() return c.raid end, function(v) c.raid = v Again() end)
		w.Check("A name over each group (Party, Group 1...)", function() return c.headers end, function(v) c.headers = v Again() end,
			"Right-click the name for the party and raid menu: ready check, loot, difficulty, reset instances, leave.")
		-- how the raid is set out: one choice of three
		local own = c.split and c.byGroup
		w.Text("The raid is set out")
		for _, k in ipairs({
			{ "By raid group, all in one block", function() return c.byGroup and not c.split end, true, false },
			{ "By raid group, each group in a frame of its own", function() return c.split and c.byGroup end, true, true },
			{ "In raid order, five to a line", function() return not c.byGroup end, false, false } }) do
			w.Check(k[1], k[2], function() c.byGroup, c.split = k[3], k[4] Again() w.Refresh() end)
		end
		w.Slider("Groups in a line", 1, 8, 1, function() return c.perLine or 8 end, function(v) c.perLine = v Again() end)
		if own then
			w.Text("Unlock the bars (top left of this window) and drag \"Heal frames: group 1\" to 8 where you want them. The button lines them up again, as many in a line as the slider says.", "|cffaaaaaa")
			w.Button("Line the groups up", function()
				if InCombatLockdown() then SB.Print("not in combat.") return end
				local per = max(1, min(8, c.perLine or 8))
				local gx, gy = c.gapX or 3, c.gapY or 3
				for g = 1, 8 do
					local f = groupFrames[g]
					local col, row = (g - 1) % per, floor((g - 1) / per)
					f.cfg.p, f.cfg.rp = "TOPLEFT", "TOPLEFT"
					f.cfg.x = 20 + col * ((f:GetWidth() or 170) + gx)
					f.cfg.y = -140 - row * ((f:GetHeight() or 280) + gy + 6)
				end
				Again()
			end, 240)
		else
			w.Text("After that many groups a new line of groups starts (two lines of four, four of two...).", "|cffaaaaaa")
		end
		w.Check("Side by side (instead of one under the other)", function() return c.across end, function(v) c.across = v Again() end)
		w.Check("Put the game's party frames away", function() return c.hideParty end, function(v)
			c.hideParty = v
			if v then HideBlizzardParty() else SB.Print("the game's party frames come back at the next /reload.") end
		end, "The game's own party frames at the left of the screen. Bringing them back needs a /reload.")
		if InCombatLockdown() then w.Text("In combat: changes to the frames are made when combat ends.", "|cffff8040") end
		w.Text("The frames", "|cffffd100")
		w.Text("Look")
		for _, k in ipairs({ { "bar", "The Diablo target bar, small (name above, bars in the frame)" }, { "box", "A plain box (name inside)" } }) do
			w.Check(k[2], function() return (c.look ~= "box" and "bar" or "box") == k[1] end, function() c.look = k[1] Again() w.Refresh() end)
		end
		if BarLook(c) then
			w.Slider("Width", 110, 346, 2, function() return c.bw or 170 end, function(v) c.bw = v Again() end)
		else
			w.Slider("Width", 50, 220, 2, function() return c.w end, function(v) c.w = v Again() end)
			w.Slider("Height", 18, 90, 1, function() return c.h end, function(v) c.h = v Again() end)
		end
		w.Slider("Space across", 0, 60, 1, function() return c.gapX or c.gap or 3 end, function(v) c.gapX = v Again() end)
		w.Slider("Space up and down", 0, 60, 1, function() return c.gapY or c.gap or 3 end, function(v) c.gapY = v Again() end)
		w.Check("Power bar (mana, rage, energy)", function() return c.power end, function(v) c.power = v Again() end)
		w.Text("Life in")
		for _, k in ipairs({ { "diablo", "Blood red (the Diablo look)" }, { "class", "Class colours" }, { "health", "Green to red, by how much is left" } }) do
			w.Check(k[2], function() return c.color == k[1] end, function() c.color = k[1] Paint() w.Refresh() end)
		end
		w.Text("Written on the frame")
		for _, k in ipairs({ { "deficit", "What is missing (-2.4k)" }, { "percent", "Percent" }, { "health", "Life" }, { "none", "Nothing" } }) do
			w.Check(k[2], function() return c.text == k[1] end, function() c.text = k[1] Paint() w.Refresh() end)
		end
		w.Text("Heals", "|cffffd100")
		w.Check("Healing on its way", function() return c.incoming end, function(v) c.incoming = v end,
			"Drawn in green ahead of their life. " .. (HC and "LibHealComm-4.0 is loaded: its numbers are used." or
			"Worked out from who in the group is casting a heal at whom, and how big theirs usually are."))
		w.Slider("Icons for your own heals and shields", 0, 6, 1, function() return c.icons end, function(v) c.icons = v Again() end)
		w.Slider("Icon size", 8, 28, 1, function() return c.iconSize end, function(v) c.iconSize = v Again() end)
		w.Check("Also your long buffs", function() return c.longBuffs end, function(v) c.longBuffs = v Paint() end,
			"Off: only what you cast that lasts five minutes or less, or has charges.")
		if BLOCKERS[playerClass] then
			w.Check("Show " .. (GetSpellInfo(BLOCKERS[playerClass]) or "the blocking mark"), function() return c.blocker end, function(v) c.blocker = v Paint() end)
		end
		w.Check("Cure square (red when they have a debuff you can take off; click it to cure)", function() return c.cure end, function(v)
			c.cure = v
			SB.HealApplyBinds()
			if InCombatLockdown() then SB.Print("the change is made when combat ends.") end
			Paint()
		end, cure[1] and ("Click: " .. cure[1].spell .. (cure[2] and (". Right-click: " .. cure[2].spell .. " (the square shows an R).") or ".")) or "This character knows no spell that takes a debuff off a friend, so there is no square.")
		w.Check("Show the vehicle of someone who is in one", function() return c.vehicle end, function(v)
			c.vehicle = v
			Again()
			Paint()
			if InCombatLockdown() then SB.Print("the clicks change when combat ends.") end
		end, "Their frame then has the vehicle's life and power, and a V at the left of the name; your clicks go to the vehicle too. Only for one who steers a vehicle with buttons of its own: a passenger keeps their own life. Their pet's frame, if shown, has the person meanwhile.")
		w.Check("Fade who is out of range", function() return c.range end, function(v) c.range = v end)
		w.Check("Tooltips", function() return c.tips end, function(v) c.tips = v end)
		w.Check("Tooltips in combat too", function() return c.tipsCombat end, function(v) c.tipsCombat = v end)
		w.Text("Click to cast (talent spec " .. Spec() .. ")", "|cffffd100")
		w.Text(CLICK_TIP, "|cffaaaaaa")
		local binds = Binds()
		for n = 1, 5 do
			for _, m in ipairs(MODS) do
				local key = m[1] .. n
				w.Edit(m[2] .. MOUSE[n], function() return binds[key] or "" end, function(v)
					v = (v or ""):match("^%s*(.-)%s*$")
					binds[key] = v ~= "" and v or nil
					SB.HealApplyBinds()
					if InCombatLockdown() then SB.Print("the click is set when combat ends.") end
				end)
			end
		end
		w.Button("Back to this class's clicks", function()
			SB.Char().healBinds[Spec()] = DefaultBinds()
			SB.HealApplyBinds()
			w.Refresh()
		end, 220)
	end
	SB.Apply(bar)
end
