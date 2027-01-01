--[[
	ShaggyBars: Setup (new code by Shaggy). /sbars setup, or "Setup" at the bottom of the settings list.
	A small guide through the big choices: which art goes behind the action bars, orbs or the game's own player frame,
	the target bar, nameplates, group frames, cast bars, the look of the game's windows, and the extras. Every choice
	has a picture, drawn here from the same art the real thing uses, so there are no picture files of its own.
	Nothing changes until the last page: "Finish" writes the choices into the settings and reloads the interface.
	Only what was chosen differently is written, so bars you have moved stay where they are. (With other art behind
	the bars, the action bars are fitted into it once after the reload, and what stands over them moves along.)
	"Default" puts everything back to the layout a new character starts with (Layout.lua); the spells set for clicks
	on the heal frames and the key bindings stay.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor, max, min = math.floor, math.max, math.min

local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
local TEX = MEDIA .. [[textures\DiabolicUI_]]
local BAR = MEDIA .. [[statusbars\DiabolicUI_StatusBar_512x64_Dark_Warcraft]]
local FONT = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
local TITLE = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
local GAMEFONT = [[Fonts\FRIZQT__.TTF]]
local EDGE = TEX .. "Tooltip_Small"
local GAMEBAR = [[Interface\TargetingFrame\UI-StatusBar]]
local ICON = [[Interface\Icons\]]
local ICONS = { "Spell_Holy_HolyBolt", "Spell_Fire_FlameBolt", "Ability_Warrior_Charge", "Spell_Nature_Lightning", "Ability_Rogue_Eviscerate",
	"Spell_Frost_FrostBolt02", "Spell_Holy_FlashHeal", "Ability_Hunter_AimedShot", "Spell_Shadow_ShadowBolt", "Spell_Nature_Rejuvenation",
	"Ability_Warrior_Sunder", "Spell_Holy_PowerWordShield" }

-- ------------------------------------------------------------------------------------------------
-- a pen: draws into a frame, in units of its own (from the top left corner, down and to the right)
-- ------------------------------------------------------------------------------------------------
local Pen = {}
Pen.__index = Pen
local function NewPen(parent, x, y, s, level)
	local f = CreateFrame("Frame", nil, parent)
	f:SetAllPoints(parent)
	f:SetFrameLevel(parent:GetFrameLevel() + (level or 1))
	return setmetatable({ f = f, x = x or 0, y = y or 0, s = s or 1 }, Pen)
end
-- the same frame, from another corner (and size)
function Pen:At(x, y, k)
	return setmetatable({ f = self.f, x = self.x + x * self.s, y = self.y + y * self.s, s = self.s * (k or 1) }, Pen)
end
-- a frame over this one, for what has to lie on top
function Pen:Over(level) return NewPen(self.f, self.x, self.y, self.s, level or 1) end
function Pen:Tex(layer, file, x, y, w, h, tc, c)
	local t = self.f:CreateTexture(nil, layer)
	if file then
		t:SetTexture(file)
		if tc then t:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
		if c then t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
	else
		t:SetTexture(c[1], c[2], c[3], c[4] or 1)
	end
	t:SetPoint("TOPLEFT", self.f, "TOPLEFT", self.x + x * self.s, -(self.y + y * self.s))
	t:SetWidth(max(0.5, w * self.s)) t:SetHeight(max(0.5, h * self.s))
	return t
end
-- text with its middle at x (or its left side there, just = "LEFT"); y: its top
function Pen:Text(text, x, y, size, c, just, font, plain)
	-- (too small to read: left out)
	size = size * self.s
	if size < 5 then return end
	local t = self.f:CreateFontString(nil, "OVERLAY")
	size = max(7, size)
	local ok = pcall(t.SetFont, t, font or FONT, size, plain and "" or "OUTLINE")
	if not ok or not t:GetFont() then t:SetFontObject(GameFontHighlightSmall) end
	local p = just == "LEFT" and "TOPLEFT" or just == "RIGHT" and "TOPRIGHT" or "TOP"
	t:SetPoint(p, self.f, "TOPLEFT", self.x + x * self.s, -(self.y + y * self.s))
	t:SetText(text)
	c = c or { 1, 0.82, 0 }
	t:SetTextColor(c[1], c[2], c[3])
	return t
end
-- a framed box; what is drawn with the pen it gives back lies in it
function Pen:Box(x, y, w, h, edge, file, back)
	local f = CreateFrame("Frame", nil, self.f)
	f:SetPoint("TOPLEFT", self.f, "TOPLEFT", self.x + x * self.s, -(self.y + y * self.s))
	f:SetWidth(w * self.s) f:SetHeight(h * self.s)
	local e = max(4, (edge or 10) * self.s)
	f:SetBackdrop({ bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = file or EDGE, edgeSize = e,
		insets = { left = e / 5, right = e / 5, top = e / 5, bottom = e / 5 } })
	back = back or { 0.03, 0.02, 0.02, 0.9 }
	f:SetBackdropColor(back[1], back[2], back[3], back[4])
	f:SetBackdropBorderColor(1, 1, 1, 1)
	return setmetatable({ f = f, x = 0, y = 0, s = self.s }, Pen)
end

-- ------------------------------------------------------------------------------------------------
-- the parts, each at its real size (the pen's scale makes it small)
-- ------------------------------------------------------------------------------------------------
local RED, GREEN, BLUE, YELLOW = { 0.70, 0.08, 0.06 }, { 0.15, 0.62, 0.12 }, { 0.16, 0.24, 0.80 }, { 0.90, 0.75, 0.10 }
local WHITE, GREY = { 1, 1, 1 }, { 0.7, 0.7, 0.7 }

-- a row (or column) of action buttons
local function Buttons(pen, x, y, n, size, gap, down, from)
	for i = 0, n - 1 do
		local bx, by = down and x or x + i * (size + gap), down and y + i * (size + gap) or y
		pen:Tex("ARTWORK", ICON .. ICONS[(i + (from or 0)) % #ICONS + 1], bx, by, size, size, { 0.08, 0.92, 0.08, 0.92 })
	end
end

-- The Diablo bars. size: a button; rows; n: buttons in a row; wide: made of two copies (as DiabloArt.lua does it).
-- base: the size of a button in the art; groove: how high the XP groove is in it. top: how high the whole stands
-- over the bottom of the screen; bars: how many action bars go in.
local ART = {
	WIDE2 = { size = 36, rows = 2, n = 24, wide = true, base = 44, file = "2Bars", groove = 122.5, bars = 4, top = 100 },
	WIDE1 = { size = 40, rows = 1, n = 24, wide = true, base = 50, file = "1Bar", groove = 80.5, bars = 2, top = 65 },
	THREE = { size = 36, rows = 3, n = 12, base = 36, file = "3Bars", groove = 145.5, bars = 3, top = 144 },
	TWO = { size = 44, rows = 2, n = 12, base = 44, file = "2Bars", groove = 122.5, bars = 2, top = 121 },
	ONE = { size = 50, rows = 1, n = 12, base = 50, file = "1Bar", groove = 80.5, bars = 1, top = 80 },
	GRYPHON = { game = true, bars = 2 }, LION = { game = true, bars = 2 },
}
local STRIP = { { 0, 1, 0.83203125, 1 }, { 0, 1, 0.58203125, 0.75 } }
local function Statue(pen, which, x, y, s, left)
	if which == "NONE" then return end
	local natural = (which == "DEMON") == left
	pen:Tex("OVERLAY", TEX .. (which == "ANGEL" and "Artwork_Angel" or "Artwork_Demon"), x, y, s, s, natural and { 0, 1, 0, 1 } or { 1, 0, 0, 1 })
end
-- (0, 0 of the pen: the middle of the bottom edge of the screen)
local function DrawArt(pen, art, xp, statues, skull)
	local A = ART[art]
	if not A then
		-- no art: just the bars
		for r = 0, 1 do Buttons(pen, -478, -40 - r * 40, 12, 36, 4, nil, r * 5) Buttons(pen, 2, -40 - r * 40, 12, 36, 4, nil, r * 5 + 3) end
		return
	end
	if A.game then
		for r = 0, 1 do
			for i = 1, 2 do pen:Tex("BACKGROUND", [[Interface\MainMenuBar\UI-MainMenuBar-Dwarf]], -256 + (i - 1) * 256, -43 * (r + 1), 256, 43, STRIP[i]) end
			Buttons(pen, -248, -40 - r * 43, 12, 36, 6, nil, r * 5)
		end
		local cap = [[Interface\MainMenuBar\UI-MainMenuBar-EndCap-]] .. (art == "LION" and "Human" or "Dwarf")
		pen:Tex("OVERLAY", cap, -256 - 96, -128, 128, 128)
		pen:Tex("OVERLAY", cap, 256 - 32, -128, 128, 128, { 1, 0, 0, 1 })
		return
	end
	local k = A.wide and (A.size + 4) / (A.base + 4) or 1
	local w, h = A.size * A.n + 4 * (A.n - 1), A.size * A.rows + 4 * (A.rows - 1)
	local bottom = -12 * k                                    -- the bottom of the buttons, over the edge of the screen
	local over = pen:Over(1)
	local file = TEX .. "ActionBarArt" .. A.file .. (xp and "XP" or "")
	local back = TEX .. "XPBackdrop" .. A.file
	local gy = bottom - (A.groove - 21) * k                   -- the middle of the groove
	if A.wide then
		local bw = A.base * 12 + 44
		local margin = (1024 - bw) / 2
		local half, piece = margin * k + w / 2 + 1, (margin + bw) / 1024
		local L, R = { 0, piece, 0, 1 }, { margin / 1024, 1, 0, 1 }
		over:Tex("BORDER", file, -w / 2 - margin * k, bottom + 21 * k - 256 * k, half, 256 * k, L)
		over:Tex("BORDER", file, -1, bottom + 21 * k - 256 * k, half, 256 * k, R)
		if xp then
			pen:Tex("BACKGROUND", back, -w / 2 - margin * k, gy - 16 * k, half, 32 * k, L)
			pen:Tex("BACKGROUND", back, -1, gy - 16 * k, half, 32 * k, R)
		end
	else
		over:Tex("BORDER", file, -512, bottom + 21 - 256, 1024, 256)
		if xp then pen:Tex("BACKGROUND", back, -512, gy - 16, 1024, 32) end
	end
	if xp then pen:Tex("ARTWORK", BAR, -w / 2, gy - 4 * k, w * 0.62, 8 * k, nil, { 0.58, 0.20, 0.85 }) end
	for r = 0, A.rows - 1 do Buttons(over, -w / 2, bottom - A.size - r * (A.size + 4), A.n, A.size, 4, nil, r * 5) end
	-- the statues beside it
	local s = 184
	local off = s / 2 + 78 - (A.wide and (1 - k) * 190 or 0)
	local sy = bottom + 21 * k - s
	Statue(over, statues == "DEMONS" and "DEMON" or statues == "ANGELS" and "ANGEL" or statues == "NONE" and "NONE" or "DEMON", -(w / 2 + off) - s / 2, sy, s, true)
	Statue(over, statues == "DEMONS" and "DEMON" or statues == "ANGELS" and "ANGEL" or statues == "NONE" and "NONE" or "ANGEL", w / 2 + off + 4 - s / 2, sy, s, false)
	if skull then over:Tex("OVERLAY", TEX .. "Artwork_Skull", -256, bottom - h - (10 + (xp and 11 or 0)) * k - 128, 512, 128) end
end

local function DrawOrb(pen, x, y, size, c, frac, text)
	local ring = size * 256 / 150
	local r = (ring - size) / 2
	pen:Tex("BACKGROUND", TEX .. "PlayerGlobes_150x150_Backdrop", x - r, y - r, ring, ring, nil, { 0, 0, 0 })
	local tc = { 0, 1, 1 - frac, 1 }
	local ty, th = y + size * (1 - frac), size * frac
	pen:Tex("BORDER", TEX .. "HealthGlobe512x512_Gradient", x, ty, size, th, tc, { c[1], c[2], c[3], 0.85 })
	pen:Tex("ARTWORK", TEX .. "HealthGlobe512x512_Smoke", x, ty, size, th, tc, { c[1], c[2], c[3], 0.5 })
	pen:Tex("OVERLAY", TEX .. "HealthGlobe512x512_Shade", x, ty, size, th, tc, { 0.1, 0.1, 0.1, 0.9 })
	local over = pen:Over(1)
	over:Tex("ARTWORK", TEX .. "PlayerGlobes_150x150_Border", x - r, y - r, ring, ring)
	if text then over:Text(text, x + size / 2, y + size * 0.14, min(15, max(8, size * 0.15)), { 0.9, 0.7, 0.1 }) end
end

-- the small Diablo target bar: a name, life in the ornate frame, power under it. x: its middle, y: the top of the name
local function DrawDiablo(pen, x, y, w, name, frac, c, two, info, nameColor)
	local k = w / 346
	local ns = max(9, min(16, floor(16 * k + 2.5)))
	local top = y + (name and ns + 4 or 0)
	if name then pen:Over(3):Text(name, x, y, ns, nameColor) end
	pen:Tex("BACKGROUND", TEX .. "Target_305x15_Backdrop" .. (two and "2Bars" or ""), x - 256 * k, top - 53 * k, 512 * k, 128 * k)
	pen:Tex("ARTWORK", BAR, x - 152.5 * k, top + 3 * k, 305 * k * frac, 15 * k, nil, c)
	if two then pen:Tex("ARTWORK", BAR, x - 137 * k, top + 28 * k, 274 * k * 0.8, 10 * k, nil, BLUE) end
	local over = pen:Over(1)
	over:Tex("BORDER", TEX .. "Target_305x15_Border" .. (two and "2Bars" or ""), x - 256 * k, top - 53 * k, 512 * k, 128 * k)
	if info then pen:Over(3):Text(info, x, top + 10.5 * k - max(8, 13 * k + 2) / 2, max(8, 13 * k + 2), WHITE) end
end

-- the game's own player (or target) frame
local function DrawGameUnit(pen, x, y, target, name)
	local bx = target and 7 or 106
	pen:Tex("BACKGROUND", nil, x + bx, y + 22, 119, 41, nil, { 0, 0, 0, 0.6 })
	pen:Tex("BORDER", GAMEBAR, x + bx, y + 41, 119 * (target and 0.7 or 0.9), 12, nil, { 0, 0.85, 0 })
	pen:Tex("BORDER", GAMEBAR, x + bx, y + 52, 119 * 0.8, 12, nil, { 0.1, 0.1, 1 })
	pen:Tex("BORDER", ICON .. (target and "Ability_Mount_WhiteDireWolf" or "INV_Helmet_06"), x + (target and 128 or 44), y + 14, 60, 60)
	local over = pen:Over(1)
	over:Tex("ARTWORK", [[Interface\TargetingFrame\UI-TargetingFrame]], x, y, 232, 100, target and { 0.09375, 1, 0, 0.78125 } or { 1, 0.09375, 0, 0.78125 })
	over:Text(name, x + bx + 59, y + 26, 11, nil, nil, GAMEFONT, true)
end

local function DrawGameParty(pen, x, y, name, icon, frac)
	pen:Tex("BACKGROUND", nil, x + 46, y + 10, 72, 20, nil, { 0, 0, 0, 0.6 })
	pen:Tex("BORDER", ICON .. icon, x + 8, y + 7, 35, 35)
	pen:Tex("BORDER", GAMEBAR, x + 47, y + 12, 70 * frac, 7, nil, { 0, 0.85, 0 })
	pen:Tex("BORDER", GAMEBAR, x + 47, y + 21, 74 * 0.8, 7, nil, { 0.1, 0.1, 1 })
	local over = pen:Over(1)
	over:Tex("ARTWORK", [[Interface\TargetingFrame\UI-PartyFrame]], x, y + 2, 128, 64)
	over:Text(name, x + 50, y - 1, 10, nil, "LEFT", GAMEFONT, true)
end

-- a group: { name, life, class colour }
local GROUP = { { "Aldren", 0.95, { 0.96, 0.55, 0.73 } }, { "Miriel", 0.60, { 0.95, 0.95, 0.95 } }, { "Tovash", 0.82, { 0.67, 0.83, 0.45 } }, { "Keth", 0.35, { 0.78, 0.61, 0.43 } } }
local function LifeColour(how, m)
	if how == "class" then return { m[3][1] * 0.9, m[3][2] * 0.9, m[3][3] * 0.9 } end
	if how == "health" then return { min(1, 2 - m[2] * 2) * 0.85, min(1, m[2] * 2) * 0.75, 0.08 } end
	return { 0.62, 0.07, 0.05 }
end
local function DrawGroup(pen, x, y, look, colour, n, w)
	for i = 1, n or 4 do
		local m = GROUP[i]
		local c = LifeColour(colour, m)
		if look == "game" then DrawGameParty(pen, x, y + (i - 1) * 60, m[1], ({ "INV_Helmet_06", "Spell_Holy_PowerWordShield", "Ability_Hunter_AimedShot", "Ability_Warrior_Sunder" })[i], m[2])
		elseif look == "box" then
			local b = pen:Box(x, y + (i - 1) * 42, w or 100, 38, 10)
			b:Tex("BORDER", BAR, 3, 3, ((w or 100) - 6) * m[2], 24, nil, c)
			b:Tex("BORDER", BAR, 3, 28, ((w or 100) - 6) * 0.8, 7, nil, BLUE)
			b:Over(1):Text(m[1], (w or 100) / 2, 8, 12, WHITE)
		else
			DrawDiablo(pen, x + (w or 130) / 2, y + (i - 1) * 36, w or 130, m[1], m[2], c, true, nil, m[3])
		end
	end
end

-- a nameplate: x its middle
local function DrawPlate(pen, x, y, look, c, name, friend, level)
	if look == "game" then
		pen:Tex("BORDER", GAMEBAR, x - 60, y + 17, 102 * 0.7, 10, nil, c)
		pen:Over(1):Tex("ARTWORK", [[Interface\Tooltips\Nameplate-Border]], x - 64, y, 128, 32)
		pen:Over(2):Text(name, x, y, 12, WHITE, nil, GAMEFONT)
		pen:Over(2):Text(level or "80", x + 51, y + 17, 9, YELLOW, nil, GAMEFONT)
	else
		DrawDiablo(pen, x, y, 150, name, 0.7, c, false, "70%", friend and { 0.4, 0.9, 0.4 } or { 1, 0.4, 0.3 })
		pen:Over(3):Text(level or "80", x + 80, y + 16, 10, YELLOW)
	end
end
local function DrawName(pen, x, y, name, guild, diablo)
	pen:Text(name, x, y, 13, { 0.4, 0.9, 0.4 }, nil, not diablo and GAMEFONT or nil)
	pen:Text("<" .. guild .. ">", x, y + 14, 10, { 0.4, 0.8, 0.4 }, nil, not diablo and GAMEFONT or nil)
end

local function DrawCast(pen, x, y, look, w, h)
	w, h = w or 260, h or 22
	if look == "game" then
		pen:Tex("BACKGROUND", nil, x - 97, y, 195, 13, nil, { 0, 0, 0, 0.5 })
		pen:Tex("BORDER", GAMEBAR, x - 97, y, 195 * 0.6, 13, nil, { 1, 0.7, 0 })
		pen:Over(1):Tex("ARTWORK", [[Interface\CastingBar\UI-CastingBar-Border]], x - 128, y - 28, 256, 64)
		pen:Over(2):Text("Holy Light", x, y + 1, 12, WHITE, nil, GAMEFONT)
	else
		pen:Tex("ARTWORK", ICON .. "Spell_Holy_HolyBolt", x - w / 2 - h - 4, y - 1, h + 2, h + 2, { 0.08, 0.92, 0.08, 0.92 })
		local b = pen:Box(x - w / 2, y, w, h, 12)
		b:Tex("BORDER", BAR, 3, 3, (w - 6) * 0.6, h - 6, nil, { 1, 0.68, 0.1 })
		local o = b:Over(1)
		o:Text("Holy Light", 7, h / 2 - 7, 13, WHITE, "LEFT")
		o:Text("1.0 / 2.5", w - 7, h / 2 - 7, 13, WHITE, "RIGHT")
	end
end

local function DrawSwing(pen, x, y)
	local b = pen:Box(x - 130, y, 260, 10, 8)
	b:Tex("BORDER", BAR, 3, 3, 254 * 0.45, 4, nil, { 0.75, 0.3, 0.15 })
end

local METER = { { "Tovash", 1, "3412", { 0.67, 0.83, 0.45 } }, { "Aldren", 0.78, "2660", { 0.96, 0.55, 0.73 } }, { "Keth", 0.61, "2087", { 0.78, 0.61, 0.43 } }, { "Miriel", 0.2, "655", { 0.95, 0.95, 0.95 } } }
local function DrawMeter(pen, x, y, w, rows)
	pen:Text("Damage", x + 4, y, 13, nil, "LEFT")
	for i = 1, rows or 4 do
		local m = METER[i]
		pen:Tex("BORDER", BAR, x, y + 2 + i * 17, w * m[2], 15, nil, m[4])
		pen:Text(m[1], x + 4, y + 3 + i * 17, 12, WHITE, "LEFT")
		pen:Text(m[3], x + w - 3, y + 3 + i * 17, 12, WHITE, "RIGHT")
	end
end

-- the art of one menu button, with its icon out of the grid
local function DrawMenu(pen, x, y)
	for i = 0, 1 do
		pen:Tex("BACKGROUND", TEX .. "UIButton_61x55_Normal", x + i * 66 - 33, y - 36, 128, 128)
		pen:Tex("ARTWORK", ICON .. (i == 0 and "INV_Misc_Bag_08" or "INV_Misc_Eye_01"), x + i * 66 + 17, y + 13, 28, 28, { 0.08, 0.92, 0.08, 0.92 })
	end
end

-- the top half of one of the game's windows, in a tone
local function DrawWindow(pen, x, y, tone)
	local c = tone and SB.OverlayToneColour and SB.OverlayToneColour(tone)
	local grey = c and c[1]
	c = c and { c[2], c[3], c[4] } or nil
	local P = [[Interface\PaperDollInfoFrame\UI-Character-General-]]
	local a = pen:Tex("BORDER", P .. "TopLeft", x, y, 256, 224, { 0, 1, 0, 0.875 }, c)
	local b = pen:Tex("BORDER", P .. "TopRight", x + 256, y, 128, 224, { 0, 1, 0, 0.875 }, c)
	if grey then a:SetDesaturated(true) b:SetDesaturated(true) end
	pen:Tex("BACKGROUND", ICON .. "INV_Misc_Book_09", x + 9, y + 7, 58, 58)
end

local function DrawTip(pen, x, y, diablo)
	local b = diablo and pen:Box(x, y, 170, 74, 16) or pen:Box(x, y, 170, 74, 16, [[Interface\Tooltips\UI-Tooltip-Border]], { 0.09, 0.09, 0.19, 0.9 })
	b:Text("Helm of the Watch", 10, 9, 14, { 0, 0.44, 0.87 }, "LEFT", GAMEFONT, true)
	b:Text("Head", 10, 26, 12, WHITE, "LEFT", GAMEFONT, true)
	b:Text("+42 Stamina", 10, 40, 12, WHITE, "LEFT", GAMEFONT, true)
	b:Text("Requires Level 70", 10, 54, 12, WHITE, "LEFT", GAMEFONT, true)
end

-- ------------------------------------------------------------------------------------------------
-- the choices: read out of the settings (yours, or the default ones), and written back into them
-- A set: { bars = { id -> settings }, mods = { name -> settings }, db = the account's, char = this character's }
-- ------------------------------------------------------------------------------------------------
local function Mine()
	local c = SB.Char()
	return { bars = c.bars, mods = c.mods or {}, db = SB.DB(), char = c }
end

local MODS = { "BlizzardArt", "DiabloArt", "DiabloMenu", "DiabloNPC", "DiabloOrbHealth", "DiabloOrbPower", "DiabloOrbs", "ShaggyPerf" }
local function Defaults()
	local set = { bars = {}, mods = {}, db = SB.LayoutAccountNew(), char = {} }
	for id, bar in pairs(SB.bars) do
		if not bar.module then
			local cfg = SB.LayoutBar(id) or {}
			for k, v in pairs(SB.defaults[id] or {}) do if cfg[k] == nil then cfg[k] = SB.Copy(v) end end
			set.bars[id] = cfg
		end
	end
	for _, name in ipairs(MODS) do set.mods[name] = SB.LayoutMod(name) end
	return set
end

local function On(t) return t and t.enabled ~= false and true or false end
local function Read(set)
	local b, m, db, ch = set.bars, set.mods, set.db, {}
	local art, bliz = m.DiabloArt or {}, m.BlizzardArt or {}
	ch.art = art.enabled and (art.layout or "ONE") or bliz.enabled and (bliz.leftCap == "LION" and "LION" or "GRYPHON") or "NONE"
	local l, r = art.leftArt or "DEMON", art.rightArt or "ANGEL"
	ch.statues = l == "NONE" and r == "NONE" and "NONE" or l == "DEMON" and r == "ANGEL" and "BOTH" or l == "DEMON" and r == "DEMON" and "DEMONS" or l == "ANGEL" and r == "ANGEL" and "ANGELS" or "OWN"
	ch.skull = art.skull and true or false
	if art.enabled then ch.xp = art.xp and true or false else ch.xp = On(b.xp) end
	local orbs = m.DiabloOrbs or {}
	ch.player = orbs.enabled and "orbs" or "game"
	ch.numbers = orbs.text or "COMBAT"
	ch.target = m.DiabloNPC and m.DiabloNPC.enabled and "diablo" or "game"
	ch.pet, ch.focus, ch.tot = On(b.unitpet), On(b.unitfocus), On(b.unittot)
	ch.plates = not On(b.plates) and "game" or b.plates.namesOnly and "names" or "diablo"
	ch.threat = b.plates and b.plates.threat or "aggro"
	ch.group = not On(b.heal) and "game" or b.heal.look == "box" and "box" or "bar"
	ch.life = b.heal and b.heal.color or "class"
	ch.cast = On(b.castplayer) and "diablo" or "game"
	ch.swing, ch.meter = On(b.swing), On(b.meter)
	ch.side = On(b[5]) or On(b[6])
	ch.menu = m.DiabloMenu and m.DiabloMenu.enabled and true or false
	ch.perf = m.ShaggyPerf and m.ShaggyPerf.enabled and true or false
	local o = db.overlay or {}
	ch.windows = o.windows and (o.tone or "bronze") or "off"
	ch.tips, ch.titles = o.tooltips and true or false, o.fonts and true or false
	ch.buttons = o.buttons == "dark" and "dark" or "stone"
	ch.escape = art.gameMenu and true or false
	ch.numbersCD, ch.macro, ch.keys = db.cooldownText and true or false, db.macroText and true or false, db.hotkeyText and true or false
	return ch
end

-- what stands over the action bars goes up or down with the art
local ABOVE = { "castplayer", "castpet", "castfocus", "casttarget", "swing", "combo", "stance", "pet", 9 }
local function Lift(set, by)
	if by == 0 then return end
	for _, id in ipairs(ABOVE) do
		local c = set.bars[id]
		if c and c.y and type(c.rp) == "string" and c.rp:find("^BOTTOM") then c.y = c.y + by / (c.scale or 1) end
	end
end

-- the choices in `ch` that differ from `old` go into the set
local function Write(set, ch, old)
	local b, m, db = set.bars, set.mods, set.db
	local function New(k) return ch[k] ~= old[k] end
	local function Bar(id, on) b[id] = b[id] or {} b[id].enabled = on and true or false end
	local function Mod(name) m[name] = m[name] or {} return m[name] end
	local art = Mod("DiabloArt")
	db.overlay = db.overlay or {}
	local o = db.overlay
	local A, W = ART[ch.art], ART[old.art]
	if New("art") then
		local bliz = Mod("BlizzardArt")
		art.enabled = A and not A.game or false
		bliz.enabled = A and A.game or false
		if art.enabled then
			art.layout = ch.art
			set.char.setupFit = "DiabloArt"
		elseif bliz.enabled then
			bliz.layout, bliz.leftCap, bliz.rightCap = "TWOBAR", ch.art, ch.art
			bliz.position = { growHorizontal = "RIGHT", growVertical = "DOWN", scale = 1 }       -- (no place: centred at the bottom)
			set.char.setupFit = "BlizzardArt"
		end
		-- the action bars that go into the art are on, the others of the first four off
		if A then for i = 1, 4 do Bar(i, i <= A.bars) end end
		Lift(set, (A and A.top or 100) - (W and W.top or 100))
	end
	if New("art") or New("xp") then
		if art.enabled then art.xp = ch.xp else Bar("xp", ch.xp) end
	end
	if New("statues") and ch.statues ~= "OWN" then
		art.leftArt = ch.statues == "ANGELS" and "ANGEL" or ch.statues == "NONE" and "NONE" or "DEMON"
		art.rightArt = ch.statues == "DEMONS" and "DEMON" or ch.statues == "NONE" and "NONE" or "ANGEL"
	end
	if New("skull") then art.skull = ch.skull end
	if New("escape") then art.gameMenu = ch.escape end
	if New("player") then
		local orbs = Mod("DiabloOrbs")
		orbs.enabled, orbs.hideBlizzard = ch.player == "orbs", true
	end
	if New("numbers") then Mod("DiabloOrbs").text = ch.numbers end
	if New("target") then
		local npc = Mod("DiabloNPC")
		npc.enabled, npc.hideBlizzard = ch.target == "diablo", true
	end
	-- the game's player and target frames sit in the top left corner, where the group frames are: those make room
	local now, was = ch.player == "game" or ch.target == "game", old.player == "game" or old.target == "game"
	if now ~= was and b.heal and b.heal.y then b.heal.y = b.heal.y + (now and -110 or 110) / (b.heal.scale or 1) end
	if New("pet") then Bar("unitpet", ch.pet) end
	if New("focus") then Bar("unitfocus", ch.focus) end
	if New("tot") then Bar("unittot", ch.tot) end
	if New("plates") then
		Bar("plates", ch.plates ~= "game")
		if ch.plates ~= "game" then b.plates.namesOnly = ch.plates == "names" end
	end
	if New("threat") then b.plates = b.plates or {} b.plates.threat, b.plates.threatNew = ch.threat, true end
	if New("group") then
		Bar("heal", ch.group ~= "game")
		b.heal.hideParty = ch.group ~= "game"
		if ch.group ~= "game" then b.heal.look = ch.group end
	end
	if New("life") then b.heal = b.heal or {} b.heal.color = ch.life end
	if New("cast") then
		for _, id in ipairs({ "castplayer", "casttarget", "castfocus", "castpet" }) do Bar(id, ch.cast == "diablo") end
		set.char.gameCast = ch.cast == "game" or nil
	end
	if New("swing") then Bar("swing", ch.swing) end
	if New("meter") then Bar("meter", ch.meter) end
	if New("side") then Bar(5, ch.side) Bar(6, ch.side) end
	if New("menu") then Mod("DiabloMenu").enabled = ch.menu end
	if New("perf") then Mod("ShaggyPerf").enabled = ch.perf end
	if New("windows") then
		o.windows = ch.windows ~= "off"
		if o.windows then o.tone = ch.windows end
	end
	if New("tips") then o.tooltips = ch.tips end
	if New("titles") then o.fonts = ch.titles end
	if New("buttons") then o.buttons = ch.buttons end
	if New("numbersCD") then db.cooldownText = ch.numbersCD end
	if New("macro") then db.macroText = ch.macro end
	if New("keys") then db.hotkeyText = ch.keys end
end

-- ------------------------------------------------------------------------------------------------
-- What is on the action buttons (all 120 places, also those of stances and forms), so that they are after
-- the setup as they were before it, also when some were dragged about in between. Spells are kept by name, so a new rank is no matter.
-- ------------------------------------------------------------------------------------------------
local SLOTS = 120
local function Book()
	local b = { id = {}, rank = {}, top = {} }
	for tab = 1, GetNumSpellTabs() do
		local _, _, offset, n = GetSpellTabInfo(tab)
		for i = offset + 1, offset + n do
			local name, rank = GetSpellName(i, "spell")
			if name and not IsPassiveSpell(i, "spell") then
				local id = tonumber((GetSpellLink(i, "spell") or ""):match("spell:(%d+)") or "")
				if id then b.id[id] = i end
				b.rank[name .. ";" .. (rank or "")] = i
				b.top[name] = i
			end
		end
	end
	return b
end
local function ReadButton(slot, book)
	local kind, id, sub, spell = GetActionInfo(slot)
	if kind == "spell" then
		local i = spell and book.id[spell] or id and id > 0 and id or nil
		local name, rank
		if i then name, rank = GetSpellName(i, sub or "spell") end
		return name and { kind = kind, name = name, rank = rank or "", top = book.top[name] == i or nil } or nil
	elseif kind == "item" and id then
		return { kind = kind, name = GetItemInfo(id) or "item " .. id, id = id }
	elseif kind == "macro" and id then
		local name, _, body = GetMacroInfo(id)
		return name and { kind = kind, name = name, body = body or "" } or nil
	elseif kind == "companion" and id then
		local _, name, own = GetCompanionInfo(sub, id)
		return own and { kind = kind, name = name, sub = sub, id = own } or nil
	elseif kind == "equipmentset" and id then
		return { kind = "set", name = tostring(id) }
	end
end
local function ReadButtons()
	local out, book, n = {}, Book(), 0
	for slot = 1, SLOTS do
		local d = ReadButton(slot, book)
		-- (something there that cannot be told what it is: known as such, so that it is left alone later)
		if not d and GetActionInfo(slot) then d = { kind = "?" } end
		if d then out[slot] = d n = n + 1 end
	end
	return out, n
end
-- where the thing is now: a key that is the same for the same thing, and how to take it on the cursor
local function Find(d, book)
	if d.kind == "spell" then
		local i = d.top and book.top[d.name] or book.rank[d.name .. ";" .. d.rank]
		if i then return "spell" .. i, function() PickupSpell(i, "spell") end end
	elseif d.kind == "item" then
		return "item" .. d.id, function() PickupItem(d.id) end
	elseif d.kind == "macro" then
		local account, own = GetNumMacros()
		local found
		for _, r in ipairs({ { 1, account or 0 }, { 37, 36 + (own or 0) } }) do
			for i = r[1], r[2] do
				local name, _, body = GetMacroInfo(i)
				if name == d.name and (not found or body == d.body) then found = i end
			end
		end
		if found then return "macro" .. found, function() PickupMacro(found) end end
	elseif d.kind == "companion" then
		for i = 1, GetNumCompanions(d.sub) do
			if select(3, GetCompanionInfo(d.sub, i)) == d.id then return d.sub .. i, function() PickupCompanion(d.sub, i) end end
		end
	elseif d.kind == "set" then
		for i = 1, GetNumEquipmentSets() do
			if GetEquipmentSetInfo(i) == d.name then return "set" .. d.name, function() PickupEquipmentSetByName(d.name) end end
		end
	end
end
local function Group() return GetActiveTalentGroup and GetActiveTalentGroup() or 1 end
-- puts them on the buttons again. Returns how many changed, and the names of what could not be put back
local function Put(want)
	local before = ReadButtons()
	local book, changed, missing, told = Book(), 0, {}, {}
	ClearCursor()
	for slot = 1, SLOTS do
		local d, now = want[slot], before[slot]
		if not d then
			if now then PickupAction(slot) ClearCursor() changed = changed + 1 end
		elseif d.kind ~= "?" then
			local key, take = Find(d, book)
			if not key or not now or key ~= (Find(now, book)) then
				if take then take() end
				if take and GetCursorInfo() then
					PlaceAction(slot)
					changed = changed + 1
				elseif not told[d.name] then
					told[d.name] = true
					missing[#missing + 1] = d.name
				end
				ClearCursor()
			end
		end
	end
	return changed, missing
end
local function SayMissing(missing)
	if #missing > 0 then SB.Print("could not be put back (not known, or gone): " .. table.concat(missing, ", ")) end
end

-- The setup: "Next" on the first page takes the buttons as they are, "Finish" puts them on again
local kept, keptFor
local function TakeButtons(on)
	kept, keptFor = nil, nil
	if not on then return end
	local slots, n = ReadButtons()
	if n == 0 then return end
	kept, keptFor = slots, Group()
end
local function ApplyButtons()
	-- (other talents since then have buttons of their own)
	if not kept or keptFor ~= Group() then return end
	local _, missing = Put(kept)
	SayMissing(missing)
	kept = nil
end

-- everything as a new character has it. The spells for clicks on the heal frames (healBinds) are left alone
local function ToDefaults()
	local c, db, set = SB.Char(), SB.DB(), Defaults()
	c.bars, c.mods, c.gameCast, c.setupFit = set.bars, set.mods, nil, nil
	c.font = nil          -- (a font a skin setup named: back to the one ShaggyBars is written with)
	c.imported, c.quartzImported = true, true
	for k, v in pairs(set.db) do db[k] = v end
end

local choice, base, start            -- what is picked; what it is compared with; "mine" or "default"
local function StartFrom(from)
	-- (a tick about the setup itself, not a setting: it stays as it is)
	local keep = not choice or choice.keep
	start = from
	base = Read(from == "default" and Defaults() or Mine())
	choice = SB.Copy(base)
	choice.keep = keep
end

local function Finish()
	if InCombatLockdown() then SB.Print("not while you are fighting.") return end
	if choice.keep then ApplyButtons() end
	if start == "default" then ToDefaults() end
	Write(Mine(), choice, base)
	ReloadUI()
end

function SB.SetupDefault()
	if InCombatLockdown() then SB.Print("not while you are fighting.") return end
	StaticPopup_Show("SHAGGYBARS_DEFAULT")
end
StaticPopupDialogs["SHAGGYBARS_DEFAULT"] = {
	text = "Set everything in ShaggyBars back to the default?\n\nBars, art, frames, nameplates and looks go back to how a new character has them. Your key bindings, the spells for clicks on the heal frames and what is on your action buttons stay. The interface reloads.",
	button1 = YES or "Yes", button2 = NO or "No",
	OnAccept = function()
		if InCombatLockdown() then SB.Print("not while you are fighting.") return end
		ToDefaults()
		ReloadUI()
	end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-- ------------------------------------------------------------------------------------------------
-- (Cut for now: the settings have no buttons for these any more. The code is kept as it was, to come back to:
-- SB.SetupUse("blizzard"), SB.SetupUse("diablo") or SB.SetupUse("clean") still asks and then puts the setup on.)
-- Skin setups: one press gives all of ShaggyBars one of three looks - its art, frames, nameplates, cast bars, font,
-- and where every bar and frame stands and how big it is - and puts the frames of the other Shaggy addons that are
-- always on the screen (the quest tracker, the blessings bar) where they go with it. Nothing is switched off.
--   blizzard  "Blizzard Skin Setup": the game's own strip with its gryphons, bar 1 on it with the menu and the bags,
--             the experience bar across it, bars 6 and 5 above. The game's player and target frames, nameplates,
--             cast bar and tooltips; plain boxes for the group; the game's font.
--   diablo    "Diablo Skin Setup": the long Diablo frame with the orbs and the target bar. Bar 1 and, beside it, the
--             damage meter and three buttons of the Diablo button bar; bars 6 and 5 in the row above. The Diablo font.
--   clean     "Clean Skin Setup": no art. Bars 1, 6 and 5 stacked in the middle, nothing at the right edge, plain
--             boxes for the group, a narrow plain font.
-- In all of them bar 2 (the main bar's second page) and bars 7 to 10 are off, and a bar that comes to stand where
-- another stood takes over its buttons and its keys. Everything starts from the layout a new character has
-- (Layout.lua), as "Default" does, and the setup's own choices and places go over it.
-- ------------------------------------------------------------------------------------------------
local MENU_W, MENU_H, MENU_GAP = 61, 55, 3          -- (the Diablo button bar's measures: DiabloUnits.lua)
local SETUPS = {
	blizzard = { name = "Blizzard Skin Setup", font = [[Fonts\FRIZQT__.TTF]], ch = { art = "GRYPHON", xp = true, player = "game", target = "game",
		pet = false, focus = false, tot = false, plates = "game", group = "box", cast = "game", swing = false, meter = true, side = true,
		menu = false, perf = true, windows = "off", tips = false, titles = false, escape = false, numbersCD = true } },
	diablo = { name = "Diablo Skin Setup", ch = { art = "WIDE2", xp = true, player = "orbs", target = "diablo", pet = true, focus = true, tot = true,
		plates = "diablo", group = "bar", cast = "diablo", swing = true, meter = true, side = true, menu = true, perf = true,
		windows = "bronze", tips = true, titles = true, escape = true, numbersCD = true } },
	clean = { name = "Clean Skin Setup", font = [[Fonts\ARIALN.TTF]], ch = { art = "NONE", xp = false, player = "game", target = "game",
		pet = false, focus = false, tot = false, plates = "diablo", group = "box", cast = "diablo", swing = false, meter = true, side = false,
		menu = false, perf = true, windows = "off", tips = false, titles = false, escape = false, numbersCD = true } },
}
function SB.SetupName() return SB.DB().setup end

-- where the bars and frames go in a setup (by their number or name), the settings of the modules that change with
-- them, and the places of the other Shaggy addons' frames (others: tracker = the quest tracker's top right corner,
-- from the bottom left corner of the screen; false: where it is at first)
local function Places(key)
	local out, modules, others = {}, {}, { tracker = false }
	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	-- (the performance bar: small, in the bottom left corner; a module's place is that of its top left corner)
	local function Perf() modules.ShaggyPerf = { enabled = true, position = { point = "BOTTOMLEFT", x = 8, y = 22, scale = 0.75 } } end
	-- (beside the columns at the right edge, under the minimap)
	local function TrackerBesideColumns() others.tracker = { W - 96, H - 215 } end
	-- (the bag bar at its widest, as the game has it: the backpack 37, four bags of 30, the key ring 18, 5 between)
	local BAGS_W = 37 + 4 * 35 + 23
	-- the bag bar as the game has it: the backpack at the right end, which is where it is counted from
	local function Bags(right, y, scale)
		out.bags = { enabled = true, flip = true, perRow = 6, padding = 2, p = "BOTTOMRIGHT", rp = "BOTTOMLEFT", x = right / scale, y = y / scale, scale = scale }
	end
	-- x, y: the bottom left corner, from the bottom left corner of the screen
	local function At(id, x, y, scale, more)
		local t = { enabled = true, p = "BOTTOMLEFT", rp = "BOTTOMLEFT", x = x / scale, y = y / scale, scale = scale }
		for k, v in pairs(more or {}) do t[k] = v end
		out[id] = t
	end
	local function Row(pad) return { perRow = 12, padding = pad, buttons = 12 } end
	out[2] = { enabled = false }
	for id = 7, 10 do out[id] = { enabled = false } end
	for k, id in ipairs({ 3, 4 }) do
		out[id] = { enabled = key ~= "clean", p = "BOTTOMRIGHT", rp = "BOTTOMRIGHT", x = -7 - (k - 1) * 42, y = 98, perRow = 1, padding = 6, buttons = 12, scale = 1 }
	end
	if key == "diablo" then
		-- the long frame of two rows: 24 buttons of 36 with 4 between, in the middle of the bottom edge
		local left, bottom, cell = W / 2 - 478, 10, 480
		At(1, left, bottom, 1, Row(4))
		At(6, left, bottom + 40, 1, Row(4))
		At(5, left + cell, bottom + 40, 1, Row(4))
		-- beside bar 1: the damage meter, and at the right end three buttons of the Diablo button bar (which is
		-- counted from the top left corner of its row); the game's menu and bag bar are not needed with them
		local m, w = 36 / MENU_H, 3 * MENU_W + 2 * MENU_GAP
		local menuX = left + cell + 476 - w * m
		modules.DiabloMenu = { enabled = true, perRow = 12, buttons = { bag = true, lfg = true, pvp = true },
			position = { point = "BOTTOMLEFT", x = menuX, y = bottom + 36, scale = m } }
		out.micro, out.bags = { enabled = false }, { enabled = false }
		local ms = 0.8
		At("meter", left + cell + 2, bottom, ms, { rows = 1, rowH = 16, w = math.floor((menuX - 8 - (left + cell + 2)) / ms), frame = false })
		At("stance", left, bottom + 76 + 34, 1)
		At("pet", left + cell, bottom + 76 + 34, 1)
		TrackerBesideColumns()
		return out, modules, others
	end
	modules.DiabloMenu = { enabled = false }
	if key == "clean" then
		local left = W / 2 - 238
		At(1, left, 6, 1, Row(4))
		At(6, left, 46, 1, Row(4))
		At(5, left, 86, 1, Row(4))
		At("stance", left, 128, 1)
		At("pet", left + 240, 128, 1)
		Bags(W - 4, 2, 0.8)
		At("micro", W - 12 - (BAGS_W + 253) * 0.8, 2, 0.8)
		out.meter = { enabled = true, p = "BOTTOMRIGHT", rp = "BOTTOMRIGHT", x = -6, y = 44, scale = 1, rows = 5, w = 172 }
		-- (the cast bars over the three bars and what stands on them)
		out.castplayer = { p = "BOTTOM", rp = "BOTTOM", x = 0, y = 176 }
		out.castpet = { p = "BOTTOM", rp = "BOTTOM", x = 0, y = 206 }
		out.combo = { p = "BOTTOM", rp = "BOTTOM", x = 0, y = 240 }
		Perf()
		return out, modules, others
	end
	-- on the game's strip (1024 wide, buttons 36 with 6 between), counted from its corner; with the experience bar
	-- across its top the row above stands higher, as in the game
	local left, over = W / 2 - 512, 57
	At(1, left + 8, 4, 1, Row(6))
	At(6, left + 8, over, 1, Row(6))
	At(5, left + 549, over, 1, Row(6))
	At("stance", left + 30, over + 42, 1)
	At("pet", left + 549, over + 42, 1)
	At("micro", left + 552, 2, 1)
	Bags(left + 1018, 2, 1)
	At("xp", left, 43, 1, { style = "blizzard", width = 1024, height = 11 })
	-- (in the bottom right corner, between the strip and the columns)
	out.meter = { enabled = true, p = "BOTTOMRIGHT", rp = "BOTTOMRIGHT", x = -96, y = 6, scale = 1, rows = 5, w = 172 }
	Perf()
	TrackerBesideColumns()
	return out, modules, others
end

-- Which bar comes to stand where which bar stood: so that the screen looks and plays as before, its buttons and its
-- keys go with the place. places: where the bars go (GamePlaces). Each new place takes the nearest bar that is shown
-- now, the nearest pairs first. Returns { [the bar that gets them] = the bar that has them now }, with every bar in
-- it once on either side (a bar that gets another's buttons hands its own on), so that nothing is lost.
local function Successors(places)
	local ui, W = UIParent:GetEffectiveScale(), UIParent:GetWidth()
	local pairsByGap, old, new = {}, {}, {}
	for id = 1, 10 do
		local bar = SB.bars[id]
		if bar and bar.cfg.enabled ~= false and bar:IsShown() and bar:GetCenter() then
			local x, y = bar:GetCenter()
			local k = bar:GetEffectiveScale() / ui
			old[id] = { x * k, y * k }
		end
	end
	for id, p in pairs(places) do
		if type(id) == "number" and p.enabled and p.x then
			local s, pad, per = p.scale or 1, p.padding or 2, p.perRow or 12
			local w, h = (per * 36 + (per - 1) * pad) * s, (12 / per * 36 + (12 / per - 1) * pad) * s
			if p.rp == "BOTTOMRIGHT" then new[id] = { W + p.x * s - w / 2, p.y * s + h / 2 }
			else new[id] = { p.x * s + w / 2, p.y * s + h / 2 } end
		end
	end
	for to, at in pairs(new) do
		for from, was in pairs(old) do
			pairsByGap[#pairsByGap + 1] = { to = to, from = from, gap = (at[1] - was[1]) ^ 2 + (at[2] - was[2]) ^ 2 }
		end
	end
	table.sort(pairsByGap, function(a, b) if a.gap ~= b.gap then return a.gap < b.gap end if a.to ~= b.to then return a.to < b.to end return a.from < b.from end)
	local moves, given = {}, {}
	for _, p in ipairs(pairsByGap) do
		if not moves[p.to] and not given[p.from] then moves[p.to], given[p.from] = p.from, true end
	end
	-- (a bar that gets buttons, and whose own nobody takes: they go to a bar that gave its away and got none)
	local spare, empty = {}, {}
	for to in pairs(moves) do if not given[to] then spare[#spare + 1] = to end end
	for from in pairs(given) do if not moves[from] then empty[#empty + 1] = from end end
	table.sort(spare) table.sort(empty)
	for k, to in ipairs(empty) do moves[to] = spare[k] end
	for to, from in pairs(moves) do if to == from then moves[to] = nil end end
	return moves
end
-- the buttons of whole bars go over to other bars (moves: as Successors gives them)
local function MoveButtons(moves)
	if not next(moves) then return end
	local before = ReadButtons()
	local want = {}
	for slot, d in pairs(before) do want[slot] = d end
	for to, from in pairs(moves) do
		for i = 1, 12 do want[(to - 1) * 12 + i] = before[(from - 1) * 12 + i] end
	end
	local _, missing = Put(want)
	SayMissing(missing)
end

-- the setup is put on: the buttons and keys go with their places, everything starts from the default layout, the
-- setup's choices and places are written over it, and the interface is loaded again
local asked
local function UseSetup(key)
	local S = SETUPS[key]
	if not S then return end
	if InCombatLockdown() then SB.Print("not while you are fighting.") return end
	local places, modules, others = Places(key)
	local moves = Successors(places)
	MoveButtons(moves)
	SB.MoveKeys(moves)
	SB.Char().gameUI = nil
	ToDefaults()
	local mine = Mine()
	local base = Read(mine)
	local ch = SB.Copy(base)
	for k, v in pairs(S.ch) do ch[k] = v end
	Write(mine, ch, base)
	-- (the game's strip whole, with room for the menu and the bags; the setup places the bars itself, so nothing is
	-- fitted into the art after the reload)
	local c = SB.Char()
	c.setupFit = nil
	if ch.art == "GRYPHON" then
		-- (its place is said outright: in the middle of the bottom edge, standing on it. A bar's place is that of
		-- its top left corner, so the strip, 43 high, is 43 up)
		c.mods = type(c.mods) == "table" and c.mods or {}
		local strip = type(c.mods.BlizzardArt) == "table" and c.mods.BlizzardArt or {}
		c.mods.BlizzardArt = strip
		strip.enabled, strip.layout, strip.leftCap, strip.rightCap = true, "CLASSIC", "GRYPHON", "GRYPHON"
		strip.alpha, strip.fadeout = 1, false
		strip.position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "BOTTOMLEFT", scale = 1, x = UIParent:GetWidth() / 2 - 512, y = 43 }
	end
	for id, place in pairs(places) do
		local cfg = SB.Config(id)
		for k, v in pairs(place) do cfg[k] = v end
	end
	c.mods = type(c.mods) == "table" and c.mods or {}
	for name, set in pairs(modules) do
		local cfg = type(c.mods[name]) == "table" and c.mods[name] or {}
		c.mods[name] = cfg
		for k, v in pairs(set) do
			if k == "position" and type(cfg.position) == "table" then
				for pk, pv in pairs(v) do cfg.position[pk] = pv end
			elseif k == "buttons" then
				-- (said outright for each one: a button that is not named would come back as the module has it at first)
				local buttons = type(cfg.buttons) == "table" and cfg.buttons or {}
				cfg.buttons = buttons
				for name2 in pairs(buttons) do buttons[name2] = false end
				buttons.bartender, buttons.mainmenu = false, false
				for name2, on in pairs(v) do buttons[name2] = on end
			else
				cfg[k] = v
			end
		end
	end
	-- the font of all of ShaggyBars' own text (nothing named: the Diablo one it is written with)
	c.font = S.font
	-- The other Shaggy addons' frames that are always on the screen: put where they go with this setup, straight in
	-- their own saved settings (they read them when the interface is loaded). One that is not installed is left out.
	local maps = rawget(_G, "ShaggyMapsDB")
	if type(maps) == "table" then maps.trackPos = others.tracker or nil end
	local buffs = rawget(_G, "ShaggyBuffsDB")
	if type(buffs) == "table" and type(buffs.pos) == "table" then buffs.pos.bar = nil end
	SB.DB().setup = key
	ReloadUI()
end
function SB.SetupUse(key)
	if not SETUPS[key] then return end
	if InCombatLockdown() then SB.Print("not while you are fighting.") return end
	asked = key
	StaticPopup_Show("SHAGGYBARS_SETUP", SETUPS[key].name)
end
StaticPopupDialogs["SHAGGYBARS_SETUP"] = {
	text = "%s?\n\nEverything in ShaggyBars is set for this look, as \"Default\" would: bars, art, frames, nameplates, font, and where everything stands. The quest tracker and the blessings bar of the other Shaggy addons are put in their places too. A bar that comes to stand where another stood takes over its buttons and its keys. Your other key bindings and the spells for clicks on the heal frames stay. The interface is loaded again.",
	button1 = YES or "Yes", button2 = NO or "No",
	OnAccept = function() if asked then UseSetup(asked) end end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-- ------------------------------------------------------------------------------------------------
-- a small screen with what is picked on it. Each part is drawn once for each way it can look, then shown or hidden
-- ------------------------------------------------------------------------------------------------
local SCREEN_W, SCREEN_H = 1686, 948
local function MakeScreen(parent, w)
	local f = CreateFrame("Frame", nil, parent)
	local s = w / SCREEN_W
	f:SetWidth(w) f:SetHeight(SCREEN_H * s)
	f.parts = {}
	local pen = NewPen(f, 0, 0, s)
	-- sky and ground
	pen:Tex("BACKGROUND", nil, 0, 0, SCREEN_W, SCREEN_H, nil, { 0.13, 0.15, 0.18 })
	pen:Tex("BORDER", nil, 0, SCREEN_H * 0.45, SCREEN_W, SCREEN_H * 0.55, nil, { 0.15, 0.13, 0.10 })
	local function Part(key, draw)
		if not f.parts[key] then
			local p = NewPen(f, 0, 0, s, 3)
			f.parts[key] = p.f
			draw(p)
		end
		f.parts[key]:Show()
	end
	function f.Paint(ch)
		for _, p in pairs(f.parts) do p:Hide() end
		local A = ART[ch.art]
		local top = A and A.top or 100
		local mid = SCREEN_W / 2
		Part("art" .. ch.art .. tostring(ch.xp) .. ch.statues .. tostring(ch.skull), function(p) DrawArt(p:At(mid, SCREEN_H), ch.art, ch.xp, ch.statues, ch.skull) end)
		if ch.player == "orbs" then
			local half = SB.SetupOrbs(ch.art)
			Part("orbs" .. half .. ch.numbers, function(p)
				local n = ch.numbers == "ALWAYS"
				DrawOrb(p, mid - half - 75, SCREEN_H - 147, 150, { 0.69, 0.07, 0.11 }, 0.8, n and "18.4k")
				DrawOrb(p, mid + half - 75, SCREEN_H - 147, 150, { 0.15, 0.15, 0.78 }, 0.65, n and "7210")
			end)
		else
			Part("player", function(p) DrawGameUnit(p, 0, 4, false, "You") end)
		end
		if ch.target == "diablo" then
			Part("target", function(p) DrawDiablo(p, mid, 14, 346, "Frost Wolf", 0.7, RED, true, "8.8k / 12.6k   70%") end)
		else
			Part("gametarget", function(p) DrawGameUnit(p, 250, 4, true, "Frost Wolf") end)
		end
		if ch.pet then Part("pet", function(p) DrawDiablo(p, mid - 571, SCREEN_H - 342, 130, "Pet", 0.9, GREEN, true) end) end
		if ch.focus then Part("focus", function(p) DrawDiablo(p, mid - 290, 44, 150, "Focus", 0.5, RED, true, "50%") end) end
		if ch.tot then Part("tot", function(p) DrawDiablo(p, mid + 290, 44, 150, "Aldren", 0.9, { 0.86, 0.50, 0.66 }, false, "90%") end) end
		local down = (ch.player == "game" or ch.target == "game") and 110 or 0
		Part("group" .. ch.group .. ch.life .. down, function(p) DrawGroup(p:At(14, 14 + (ch.group == "game" and 120 or down), ch.group == "game" and 1 or 1.1), 0, 0, ch.group, ch.life) end)
		local c = ch.threat == "off" and RED or ch.threat == "aggro" and { 0.85, 0.10, 0.08 } or GREEN
		Part("plate" .. (ch.plates == "game" and "game" or ch.threat), function(p) DrawPlate(p:At(mid + 130, 330, 1.2), 0, 0, ch.plates, ch.plates == "game" and { 1, 0, 0 } or c, "Frost Wolf") end)
		Part("cast" .. ch.cast .. top, function(p) DrawCast(p, mid + (ch.cast == "game" and 0 or 5), SCREEN_H - top - (ch.cast == "game" and 45 or 48), ch.cast) end)
		if ch.swing then Part("swing" .. top, function(p) DrawSwing(p, mid, SCREEN_H - top - 120) end) end
		if ch.meter then Part("meter", function(p) DrawMeter(p, 1513, SCREEN_H - 190, 172, 4) end) end
		if ch.side then Part("side", function(p) for i = 0, 1 do Buttons(p, SCREEN_W - 77 + i * 40, 300, 12, 36, 2, true, i * 4) end end) end
		if ch.menu then Part("menu", function(p) DrawMenu(p:At(SCREEN_W - 100, SCREEN_H - 62, 0.75), 0, 0) end) end
		if ch.perf then Part("perf", function(p) p:Text("60 fps  45 ms", SCREEN_W - 175, SCREEN_H - 40, 11, WHITE) end) end
	end
	return f
end

-- how far the middle of each orb is from the middle of the screen, for an art (beside its ends)
function SB.SetupOrbs(art)
	local A = ART[art]
	if not A then return 561 end
	if A.game then return 256 + 96 + 60 end
	local w = A.size * A.n + 4 * (A.n - 1)
	return w / 2 + 107 - (A.wide and (1 - (A.size + 4) / (A.base + 4)) * 190 or 0)
end

-- ------------------------------------------------------------------------------------------------
-- the pages. A group of cards: key; pick (one of them) or tick (each on its own); cols; h: how high its pictures are.
-- A card: { value or key, label, draw(pen, w, h) } (the pen starts in the picture's top left corner)
-- ------------------------------------------------------------------------------------------------
local function ArtCard(id, label)
	return { id, label, function(p, w, h) DrawArt(p:At(w / 2, h - 3, w / 1590), id, id ~= "NONE", "BOTH") end }
end
local function StatueCard(id, label)
	return { id, label, function(p, w, h)
		local s = min(h, w * 0.48)
		local l = id == "ANGELS" and "ANGEL" or id == "NONE" and "NONE" or "DEMON"
		local r = id == "DEMONS" and "DEMON" or id == "NONE" and "NONE" or "ANGEL"
		if id == "NONE" then p:Text("None", w / 2, h / 2 - 8, 16, GREY) return end
		Statue(p, l, w / 2 - s, h - s, s, true) Statue(p, r, w / 2, h - s, s, false)
	end }
end
local function OrbPair(n)
	return function(p, w, h)
		local s = h * 0.62
		DrawOrb(p, w / 2 - s * 1.35, (h - s) / 2, s, { 0.69, 0.07, 0.11 }, 0.8, n and "18.4k")
		DrawOrb(p, w / 2 + s * 0.35, (h - s) / 2, s, { 0.15, 0.15, 0.78 }, 0.65, n and "7210")
	end
end
local function WindowCard(id, label)
	return { id, label, function(p, w, h) local k = h / 230 DrawWindow(p:At(w / 2 - 180 * k, 4, k), 0, 0, id ~= "off" and id or nil) end }
end
local function IconCard(draw) return function(p, w, h) local s = min(44, h - 8) p:Tex("ARTWORK", ICON .. "Spell_Holy_FlashHeal", (w - s) / 2, (h - s) / 2, s, s, { 0.08, 0.92, 0.08, 0.92 }) draw(p:Over(1), w / 2, h / 2, s) end end
local function LifeCard(id, label)
	return { id, label, function(p, w, h) local k = min(1, w / 190) DrawGroup(p:At(w / 2 - 65 * k, h / 2 - 36 * k, k), 0, 0, "bar", id, 2) end }
end
local function ButtonCard(id, label)
	return { id, label, function(p, w, h)
		local b = CreateFrame("Button", nil, p.f, "UIPanelButtonTemplate")
		b:SetWidth(120) b:SetHeight(24)
		b:SetPoint("CENTER", p.f, "CENTER", 0, 0)
		b:SetText("Button")
		b:EnableMouse(false)
		if ShaggySkin and ShaggySkin.ButtonLook then ShaggySkin.ButtonLook(b, id) end
		SB.Skin.SetupButton(b)
	end }
end

local function IsDiablo() local A = ART[choice.art] return A and not A.game end
local PAGES = {
	{ title = "Where to start", text = "This guide goes through the big choices, one page at a time. Nothing changes until you press Finish on the last page.",
		{ key = "start", cols = 2, h = 178, pick = { { "mine", "What I have now" }, { "default", "The default" } } },
		{ title = "Remembered when you press Next, put back when you press Finish", cols = 1, h = 46, tick = { { "keep", "Keep my current action bar button placement", function(p, w, h) Buttons(p, w / 2 - 12 * 17, h / 2 - 12, 12, 32, 2) end } } } },
	{ title = "Action bars", text = "The art behind your action bars. Bars 1 to 4 that do not fit in the one you pick are switched off; the list in the settings brings them back.",
		{ key = "art", cols = 2, h = 58, pick = { ArtCard("WIDE2", "Diablo, four bars"), ArtCard("WIDE1", "Diablo, two bars side by side"), ArtCard("THREE", "Diablo, three bars"), ArtCard("TWO", "Diablo, two bars"),
			ArtCard("ONE", "Diablo, one bar"), ArtCard("GRYPHON", "The game's, with gryphons"), ArtCard("LION", "The game's, with lions"), ArtCard("NONE", "No art") } } },
	{ title = "Around the action bars", text = "The statues at the ends, and what goes along the top.",
		{ key = "statues", show = IsDiablo, cols = 4, h = 112, pick = { StatueCard("BOTH", "Demon and angel"), StatueCard("DEMONS", "Two demons"), StatueCard("ANGELS", "Two angels"), StatueCard("NONE", "No statues") } },
		{ cols = 2, h = 80, tick = {
			{ "xp", "Experience bar", function(p, w, h) p:Box(w * 0.08, h / 2 - 7, w * 0.84, 14, 8):Tex("BORDER", BAR, 3, 3, w * 0.5, 8, nil, { 0.58, 0.20, 0.85 }) end },
			{ "skull", "Skull crest (Diablo art)", function(p, w, h) p:Tex("ARTWORK", TEX .. "Artwork_Skull", w / 2 - 150, h / 2 - 37, 300, 75) end } } } },
	{ title = "Your life and power", text = "Two orbs beside the action bars, or the game's own frame in the top left corner.",
		{ key = "player", cols = 2, h = 118, pick = { { "orbs", "Diablo orbs", OrbPair(true) }, { "game", "The game's player frame", function(p, w, h) DrawGameUnit(p:At(w / 2 - 120, h / 2 - 45), 0, 0, false, "You") end } } },
		{ key = "numbers", show = function() return choice.player == "orbs" end, title = "Numbers on the orbs", cols = 3, h = 62, pick = { { "ALWAYS", "Always", OrbPair(true) }, { "COMBAT", "Only in combat", OrbPair(true) }, { "NEVER", "Never", OrbPair(false) } } } },
	{ title = "Target, pet and focus", text = "How your target is shown, and which small frames you want as well.",
		{ key = "target", cols = 2, h = 110, pick = { { "diablo", "Diablo target bar", function(p, w, h) DrawDiablo(p:At(w / 2, h / 2 - 26, 0.78), 0, 0, 346, "Frost Wolf", 0.7, RED, true, "8.8k / 12.6k   70%") end },
			{ "game", "The game's target frame", function(p, w, h) DrawGameUnit(p:At(w / 2 - 112, h / 2 - 45), 0, 0, true, "Frost Wolf") end } } },
		{ title = "Small frames", cols = 3, h = 66, tick = { { "pet", "Your pet", function(p, w, h) DrawDiablo(p, w / 2, h / 2 - 18, 140, "Pet", 0.9, GREEN, true) end },
			{ "focus", "Your focus", function(p, w, h) DrawDiablo(p, w / 2, h / 2 - 18, 150, "Focus", 0.5, RED, true, "50%") end },
			{ "tot", "Your target's target", function(p, w, h) DrawDiablo(p, w / 2, h / 2 - 14, 150, "Aldren", 0.9, { 0.86, 0.50, 0.66 }, false, "90%") end } } } },
	{ title = "Nameplates", text = "The bars over the heads of enemies and friends (V and Shift+V switch them on and off).",
		{ key = "plates", cols = 3, h = 112, pick = {
			{ "diablo", "Diablo", function(p, w, h) DrawPlate(p, w / 2 - 6, 16, "diablo", RED, "Frost Wolf") DrawPlate(p, w / 2 - 6, 64, "diablo", GREEN, "Aldren", true, "74") end },
			{ "names", "Diablo, friends as names", function(p, w, h) DrawPlate(p, w / 2 - 6, 16, "diablo", RED, "Frost Wolf") DrawName(p, w / 2, 66, "Aldren", "The Lantern Watch", true) end },
			{ "game", "The game's", function(p, w, h) DrawPlate(p, w / 2, 16, "game", { 1, 0, 0 }, "Frost Wolf") DrawPlate(p, w / 2, 64, "game", { 0, 1, 0 }, "Aldren", true, "74") end } } },
		{ key = "threat", show = function() return choice.plates ~= "game" end, title = "Colours in a fight", cols = 3, h = 78, pick = {
			{ "aggro", "Red: it is on you", function(p, w, h) DrawPlate(p, w / 2 - 6, 4, "diablo", { 0.85, 0.10, 0.08 }, "On you") DrawPlate(p, w / 2 - 6, 40, "diablo", GREEN, "On someone else") end },
			{ "auto", "Green: as it should be", function(p, w, h) DrawPlate(p, w / 2 - 6, 4, "diablo", GREEN, "All is well") DrawPlate(p, w / 2 - 6, 40, "diablo", { 0.85, 0.10, 0.08 }, "Act now") end },
			{ "off", "No threat colours", function(p, w, h) DrawPlate(p, w / 2 - 6, 4, "diablo", RED, "Enemy") DrawPlate(p, w / 2 - 6, 40, "diablo", YELLOW, "Neutral") end } } } },
	{ title = "Group health bars", text = "Your party and raid. The ShaggyBars frames can be clicked to heal: set the spells under Heal frames in the settings.",
		{ key = "group", cols = 3, h = 118, pick = {
			{ "bar", "Diablo bars", function(p, w, h) DrawGroup(p, w / 2 - 65, 8, "bar", "class", 3) end },
			{ "box", "Plain boxes", function(p, w, h) DrawGroup(p:At(w / 2 - 42, 5, 0.85), 0, 0, "box", "class", 3) end },
			{ "game", "The game's party frames", function(p, w, h) DrawGroup(p:At(w / 2 - 60, 6, 0.95), 0, 0, "game", "class", 2) end } } },
		{ key = "life", show = function() return choice.group ~= "game" end, title = "Life in", cols = 3, h = 74, pick = { LifeCard("class", "Class colours"), LifeCard("diablo", "Blood red"), LifeCard("health", "Green to red") } } },
	{ title = "Cast bars", text = "For you, your target, your focus and your pet.",
		{ key = "cast", cols = 2, h = 90, pick = { { "diablo", "Diablo", function(p, w, h) DrawCast(p, w / 2 + 12, h / 2 - 11, "diablo", 240) end }, { "game", "The game's", function(p, w, h) DrawCast(p, w / 2, h / 2 - 6, "game") end } } },
		{ cols = 2, h = 60, tick = { { "swing", "Swing timer", function(p, w, h) DrawSwing(p, w / 2, h / 2 - 5) end } } } },
	{ title = "Game windows", text = "The colour of the game's own windows: character, spellbook, quests, vendors and the rest.",
		{ key = "windows", cols = 3, h = 114, pick = { WindowCard("bronze", "Bronze"), WindowCard("ember", "Ember"), WindowCard("dark", "Dark"), WindowCard("blood", "Blood"), WindowCard("stone", "Stone"), WindowCard("off", "The game's own") } } },
	{ title = "Tooltips, titles and buttons", text = "More of the overlay. Tick what you want.",
		{ cols = 3, h = 108, tick = {
			{ "tips", "Diablo tooltips", function(p, w, h) DrawTip(p:At(w / 2 - 85, h / 2 - 37), 0, 0, true) end },
			{ "titles", "Diablo titles", function(p, w, h) p:Text("Stormwind City", w / 2, h / 2 - 20, 16, nil, nil, TITLE) p:Text("Spellbook", w / 2, h / 2 + 6, 12, nil, nil, TITLE) end },
			{ "escape", "Diablo Escape menu", function(p, w, h)
				for i = 0, 1 do p:Tex("ARTWORK", TEX .. "UIButton_300x51_Normal", w / 2 - 128, h / 2 - 48 + i * 32, 256, 64) p:Text(i == 0 and "Options" or "Return to Game", w / 2, h / 2 - 22 + i * 32, 11, { 1, 0.92, 0.54 }) end
			end } } },
		{ key = "buttons", title = "Buttons of the Shaggy windows", cols = 2, h = 60, pick = { ButtonCard("stone", "Grey stone"), ButtonCard("dark", "Dark") } } },
	{ title = "Extras", text = "Tick what you want on the screen.",
		{ cols = 4, h = 100, tick = {
			{ "side", "Bars at the right side", function(p, w, h) for i = 0, 1 do Buttons(p, w / 2 - 20 + i * 21, 6, 4, 19, 2, true, i * 4) end end },
			{ "menu", "Menu buttons", function(p, w, h) DrawMenu(p:At(w / 2 - 63, h / 2 - 27), 0, 0) end },
			{ "meter", "Damage meter", function(p, w, h) DrawMeter(p, w / 2 - 62, 6, 124, 4) end },
			{ "perf", "Frame rate and delay", function(p, w, h) p:Text("60 fps  45 ms", w / 2, h / 2 - 7, 14, WHITE) end },
			{ "numbersCD", "Cooldown numbers", IconCard(function(p, x, y, s) p:Tex("ARTWORK", nil, x - s / 2, y - s / 2, s, s, nil, { 0, 0, 0, 0.55 }) p:Text("8", x, y - 12, 22, { 1, 0.9, 0.2 }) end) },
			{ "macro", "Macro names", IconCard(function(p, x, y, s) p:Text("Heal", x, y + s / 2 - 13, 11, WHITE) end) },
			{ "keys", "Key text", IconCard(function(p, x, y, s) p:Text("S4", x + s / 2 - 2, y - s / 2 + 2, 11, WHITE, "RIGHT") end) } } } },
	{ title = "Ready", text = "This is about how it will look. Finish saves it and reloads the interface; Back changes something.", last = true },
}

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local HELLO = "Welcome to ShaggyBars. This guide goes through the big choices, one page at a time. Nothing changes until you press Finish; close it to keep what you have. /sbars setup opens it again."
local hello          -- it opened by itself
local win, page, screens, usual       -- usual: the choices as they come, to mark them in the list
local WIDE, GAP = 640, 8
local Show

local function Button(parent, text, w, click)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(24)
	b:SetText(text)
	b:SetScript("OnClick", click)
	SB.Skin.SetupButton(b)
	return b
end
local function Label(parent, size, c)
	local t = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	SB.Skin.SetupText(t, size)
	if c then t:SetTextColor(c[1], c[2], c[3]) end
	return t
end

local function CardLook(card)
	local on
	if card.tick then on = choice[card.value] else on = (card.key == "start" and start or choice[card.key]) == card.value end
	if on then card:SetBackdropBorderColor(1, 0.82, 0, 1) card:SetBackdropColor(0.20, 0.14, 0.03, 0.75)
	else card:SetBackdropBorderColor(0.35, 0.30, 0.25, 0.9) card:SetBackdropColor(0, 0, 0, 0.55) end
	if on then card.label:SetTextColor(1, 0.82, 0) else card.label:SetTextColor(0.8, 0.8, 0.8) end
	if card.mark then if on then card.mark:Show() else card.mark:Hide() end end
end

local function Card(parent, g, spec, w, h)
	local c = CreateFrame("Button", nil, parent)
	c:SetWidth(w) c:SetHeight(h + 22)
	c:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1.5 })
	c.key, c.value, c.tick = g.key, spec[1], g.tick and true or false
	c.label = Label(c, w < 170 and 12 or 14)
	c.label:SetPoint("BOTTOM", c.tick and 10 or 0, 4)     -- (beside the box of a tick)
	usual = usual or Read(Defaults())
	local isUsual
	if c.tick then isUsual = c.value ~= "keep" and usual[c.value] elseif c.key ~= "start" then isUsual = usual[c.key] == c.value end
	c.label:SetText(spec[2] .. (isUsual and " (Default)" or ""))
	if c.tick then
		local box = c:CreateTexture(nil, "ARTWORK")
		box:SetTexture([[Interface\Buttons\UI-CheckBox-Up]])
		box:SetWidth(20) box:SetHeight(20)
		box:SetPoint("BOTTOMLEFT", 2, 1)
		c.mark = c:CreateTexture(nil, "OVERLAY")
		c.mark:SetTexture([[Interface\Buttons\UI-CheckBox-Check]])
		c.mark:SetAllPoints(box)
	end
	c:SetHighlightTexture([[Interface\Buttons\WHITE8X8]], "ADD")
	local hl = c:GetHighlightTexture()
	if hl then hl:SetVertexColor(1, 0.85, 0.5, 0.07) end
	if g.key == "start" then
		local s = MakeScreen(c, w - 8)
		s:SetPoint("TOP", 0, -4)
		s.from = spec[1]
		screens[#screens + 1] = s
	else
		spec[3](NewPen(c, 0, 0, 1), w, h)
	end
	c:SetScript("OnClick", function(self)
		if self.key == "start" then StartFrom(self.value)
		elseif self.tick then choice[self.value] = not choice[self.value]
		else choice[self.key] = self.value end
		if PlaySound then PlaySound("igMainMenuOptionCheckBoxOn") end
		Show(page)
	end)
	return c
end

local function Build(n)
	local P = PAGES[n]
	local f = CreateFrame("Frame", nil, win)
	P.frame = f
	f:SetPoint("TOPLEFT", 16, -78)
	f:SetWidth(WIDE) f:SetHeight(350)
	f.groups = {}
	for i, g in ipairs(P) do
		local box = CreateFrame("Frame", nil, f)
		box:SetWidth(WIDE)
		local top = 0
		if g.title then
			local t = Label(box, 15, { 1, 0.82, 0 })
			t:SetPoint("TOPLEFT", 2, 0)
			t:SetText(g.title)
			top = 20
		end
		local w = (WIDE - GAP * (g.cols - 1)) / g.cols
		box.cards = {}
		for j, spec in ipairs(g.pick or g.tick) do
			local c = Card(box, g, spec, w, g.h)
			local col, row = (j - 1) % g.cols, floor((j - 1) / g.cols)
			c:SetPoint("TOPLEFT", col * (w + GAP), -top - row * (g.h + 22 + GAP))
			box.cards[j] = c
		end
		box:SetHeight(top + math.ceil(#box.cards / g.cols) * (g.h + 22 + GAP))
		f.groups[i] = box
	end
	if P.last then
		f.screen = MakeScreen(f, 604)
		f.screen:SetPoint("TOP", 0, 0)
	end
end

function Show(n)
	page = n
	local P = PAGES[n]
	for _, o in ipairs(PAGES) do if o.frame then o.frame:Hide() end end
	if not P.frame then Build(n) end
	win.title:SetText(P.title)
	win.text:SetText(n == 1 and hello and HELLO or P.text)
	win.count:SetText(n .. " of " .. #PAGES)
	local y = 0
	for i, g in ipairs(P) do
		local box = P.frame.groups[i]
		if g.show and not g.show() then box:Hide()
		else
			box:ClearAllPoints()
			box:SetPoint("TOPLEFT", 0, -y)
			box:Show()
			y = y + box:GetHeight() + 8
			for _, c in ipairs(box.cards) do CardLook(c) end
		end
	end
	if n == 1 then for _, s in ipairs(screens) do if s.from == "default" then s.Paint(Read(Defaults())) else s.Paint(Read(Mine())) end end end
	if P.last then P.frame.screen.Paint(choice) end
	if n == 1 then win.back:Hide() else win.back:Show() end
	win.next:SetText(P.last and "Finish" or "Next")
	P.frame:Show()
end

local function Create()
	screens = {}
	win = CreateFrame("Frame", "ShaggyBarsSetup", UIParent)
	win:SetWidth(WIDE + 32) win:SetHeight(476)
	win:SetPoint("CENTER", 0, 20)
	win:SetFrameStrata("DIALOG")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	SB.Skin.SetupWindow(win)
	tinsert(UISpecialFrames, "ShaggyBarsSetup")
	win.title = Label(win, 20, { 1, 0.82, 0 })
	win.title:SetPoint("TOPLEFT", 16, -14)
	win.text = Label(win, 14, { 0.85, 0.85, 0.85 })
	win.text:SetPoint("TOPLEFT", 16, -40)
	win.text:SetWidth(WIDE)
	win.text:SetJustifyH("LEFT")
	win.count = Label(win, 14, { 0.6, 0.6, 0.6 })
	win.count:SetPoint("BOTTOM", 0, 18)
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	win.back = Button(win, "Back", 110, function() Show(page - 1) end)
	win.back:SetPoint("BOTTOMLEFT", 16, 12)
	win.next = Button(win, "Next", 110, function() 
		if PAGES[page].last then Finish() return end
		if page == 1 then TakeButtons(choice.keep) end
		Show(page + 1)
	end)
	win.next:SetPoint("BOTTOMRIGHT", -16, 12)
	win:Hide()
end

-- from: "default", or "mine" (what is there now). first: it opens by itself, for someone new
function SB.SetupOpen(from, first)
	if not win then Create() end
	choice = nil
	hello = first
	StartFrom(from or "default")
	Show(1)
	win:Show()
end

-- ------------------------------------------------------------------------------------------------
-- after the reload, once: the action bars into the new art, and the orbs beside it
-- ------------------------------------------------------------------------------------------------
local function FitNow()
	local c = SB.Char()
	local name = c.setupFit
	local m = name and SB.BT and SB.BT.modules[name]
	c.setupFit = nil
	if not m or not m:IsEnabled() then return end
	if m.FitActionBars then m:FitActionBars(true) end
	local orbs = SB.BT.modules.DiabloOrbs
	if orbs and orbs.health and orbs:IsEnabled() then
		local prof = m.db.profile
		local half = SB.SetupOrbs(name == "DiabloArt" and prof.layout or prof.leftCap)
		local size = orbs.db.profile.size or 150
		for _, bar in ipairs({ orbs.health, orbs.power }) do
			local s = bar:GetScale() or 1
			bar:ClearAllPoints()
			bar:SetPoint("TOPLEFT", UIParent, "BOTTOM", (bar == orbs.health and -half or half) / s - size / 2, (72 + size * s / 2) / s)
			bar:SavePosition()
		end
	end
end
-- the first time ShaggyBars is used on an account: the guide opens by itself, a little after coming into the world,
-- once. (Not in a fight, and not over the film a new character starts with)
local greet = CreateFrame("Frame")
greet:Hide()
greet.t = 0
greet:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if self.t < 8 then return end
	local db, film = SB.DB(), rawget(_G, "CinematicFrame")
	if not db.setupNew then self:Hide() return end
	if InCombatLockdown() or film and film:IsShown() then self.t = 5 return end
	self:Hide()
	db.setupNew = nil
	if not (win and win:IsShown()) then SB.SetupOpen(SB.Char().took and "mine" or "default", true) end
end)

local ev = CreateFrame("Frame")
ev:Hide()
ev.t = 0
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	if not SB.off then SB.Char().savedButtons = nil end      -- (a copy that 0.109 to 0.112 kept)
	if not SB.off and SB.Char().setupFit then self:Show() end
	if not SB.off and SB.DB().setupNew then greet:Show() end
end)
ev:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if self.t < 0.5 or InCombatLockdown() then return end
	self:Hide()
	FitNow()
end)
