--[[
	ShaggyBars: the other bars.
	  Pet bar, stance bar, bag bar and micro menu: the game's own buttons, moved into ShaggyBars bars (the game
	  keeps them up to date as always, and their key bindings stay the same).
	  XP bar and reputation bar: drawn here. The numbers show when the mouse is over them; the XP bar hides at
	  the top level and the reputation bar when no faction is watched.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor = math.floor

local d = SB.defaults
d.pet = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = -160, y = 164, perRow = 10, padding = 6, scale = 1 }
d.stance = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = -170, y = 200, perRow = 10, padding = 6, scale = 1 }
d.bags = { enabled = true, p = "BOTTOMRIGHT", rp = "BOTTOMRIGHT", x = -4, y = 44, perRow = 6, padding = 2, scale = 1 }
d.micro = { enabled = true, p = "BOTTOMRIGHT", rp = "BOTTOMRIGHT", x = -4, y = 4, scale = 1 }
d.xp = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = 0, y = 2, width = 1000, height = 14, scale = 1 }
d.rep = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = 0, y = 18, width = 1000, height = 12, scale = 1 }

-- a bar holding some of the game's buttons, laid out in rows
local function ButtonsLayout(bar)
	if InCombatLockdown() then SB.Later(bar, "Layout") return end
	local cfg = bar.cfg
	local list = {}
	for _, b in ipairs(bar.list) do
		if not bar.only or bar.only(b) then list[#list + 1] = b end
	end
	-- The bag bar as the game has it: the backpack at the right end and each of the others hung on its neighbour
	-- exactly as the game hangs it (bar.game: how each was fastened when the interface was loaded, before this bar
	-- took them), at the size it has by itself. So they sit in the sockets of the game's strip. One that the game
	-- fastened to something else goes 5 to the left of the one before, level with its middle.
	if cfg.flip then
		local total, prev, here = 0, nil, {}
		for _, b in ipairs(list) do here[b] = true end
		for _, b in ipairs(list) do
			local g = bar.game and bar.game[b]
			b:SetParent(bar)
			b:ClearAllPoints()
			if not prev then
				-- (the bar's corner is where the game has the backpack's: 6 in from the strip's end and 2 up; if the
				-- game has it elsewhere, by that much more)
				local corner = g and g[1] == "BOTTOMRIGHT" and g[3] == "BOTTOMRIGHT"
				b:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", corner and (g[4] or -6) + 6 or 0, corner and (g[5] or 2) - 2 or 0)
			elseif g and g[2] and here[g[2]] then
				b:SetPoint(g[1], g[2], g[3], g[4] or 0, g[5] or 0)
			else
				b:SetPoint("RIGHT", prev, "LEFT", -5, 0)
			end
			total = total + (b:GetWidth() or 30) + (prev and math.abs(g and here[g[2]] and g[4] or 5) or 0)
			prev = b
		end
		bar:SetWidth(math.max(1, total))
		bar:SetHeight(bar.bh)
		bar.perRowMax = math.max(1, #list)
		return
	end
	local n = math.max(1, #list)
	local perRow = math.max(1, math.min(n, cfg.perRow or n))
	local pad = cfg.padding or 2
	local w, h = bar.bw, bar.bh
	for i, b in ipairs(list) do
		local col, row = (i - 1) % perRow, floor((i - 1) / perRow)
		b:SetParent(bar)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", bar, "TOPLEFT", col * (w + pad), -row * (h + pad))
	end
	local rows = math.ceil(n / perRow)
	bar:SetWidth(perRow * w + (perRow - 1) * pad)
	bar:SetHeight(rows * h + (rows - 1) * pad)
	bar.perRowMax = n
end

local function ButtonsBar(id, label, list, bw, bh, template)
	local bar = CreateFrame("Frame", "ShaggyBars" .. id:gsub("^%l", string.upper) .. "Bar", UIParent, template)
	bar:SetClampedToScreen(true)
	bar.list, bar.bw, bar.bh = list, bw, bh
	SB.Register(bar, id, label)
	bar.canDisable = true
	bar.visOK = true
	bar.Layout = ButtonsLayout
	ButtonsLayout(bar)
	SB.Apply(bar)
	return bar
end

-- ------------------------------------------------------------------------------------------------
-- pet bar: shown with a pet (not in a vehicle)
-- ------------------------------------------------------------------------------------------------
local function PetBar()
	local list = {}
	for i = 1, NUM_PET_ACTION_SLOTS or 10 do list[i] = _G["PetActionButton" .. i] end
	local bar = ButtonsBar("pet", "Pet bar", list, 30, 30, "SecureHandlerStateTemplate")
	bar.visBase = "[pet,novehicleui,nobonusbar:5] show; hide"
	bar.Enable = function(self) SB.Visibility(self) end
	bar.Disable = function(self) UnregisterStateDriver(self, "visibility") self:Hide() end
	SB.Apply(bar)
end

-- ------------------------------------------------------------------------------------------------
-- stance bar: as many buttons as stances, forms, auras or presences
-- ------------------------------------------------------------------------------------------------
local stanceBar
local function StanceBar()
	local list = {}
	for i = 1, NUM_SHAPESHIFT_SLOTS or 10 do list[i] = _G["ShapeshiftButton" .. i] end
	-- the frame around each icon: the game makes it bigger (64 instead of 50) whenever its own bottom left bar is not shown,
	-- so as to fit the art it draws behind the stances then. That art is not here, so the frame keeps the size that fits:
	-- 57.5 (a little roomier than the game's own 50), or what "Frame size" in the bar's settings makes of it
	local frames = {}
	for _, b in ipairs(list) do
		local frame = _G[b:GetName() .. "NormalTexture"] or b:GetNormalTexture()
		if frame then
			local function Fit(self)
				if self.shaggyFit then return end
				self.shaggyFit = true
				local size = 57.5 * (stanceBar and stanceBar.cfg.frame or 1)
				self:SetWidth(size) self:SetHeight(size)
				self.shaggyFit = nil
			end
			hooksecurefunc(frame, "SetWidth", Fit)
			hooksecurefunc(frame, "SetHeight", Fit)
			frames[#frames + 1] = function() Fit(frame) end
		end
	end
	stanceBar = ButtonsBar("stance", "Stance bar", list, 30, 30, "SecureHandlerStateTemplate")
	stanceBar.Frames = function() for _, f in ipairs(frames) do f() end end
	stanceBar.Frames()
	stanceBar.visBase = "[novehicleui,nobonusbar:5] show; hide"
	stanceBar.only = function(b) return b:GetID() <= GetNumShapeshiftForms() end
	stanceBar.Enable = function(self)
		if GetNumShapeshiftForms() > 0 then
			self.visOK = true
			SB.Visibility(self)
		else
			self.visOK = false
			UnregisterStateDriver(self, "visibility")
			self:Hide()
		end
	end
	stanceBar.Disable = function(self) UnregisterStateDriver(self, "visibility") self:Hide() end
	ButtonsLayout(stanceBar)
	SB.Apply(stanceBar)
end

-- ------------------------------------------------------------------------------------------------
-- bag bar and micro menu
-- ------------------------------------------------------------------------------------------------
local function BagBar()
	local list = { MainMenuBarBackpackButton, CharacterBag0Slot, CharacterBag1Slot, CharacterBag2Slot, CharacterBag3Slot }
	if KeyRingButton then list[#list + 1] = KeyRingButton end
	-- how the game fastens each of them, read before this bar takes them: point, to what, its point, across, up
	local game = {}
	for _, b in ipairs(list) do
		local p, rel, rp, x, y = b:GetPoint(1)
		if p then game[b] = { p, rel, rp, x, y } end
	end
	local bar = ButtonsBar("bags", "Bag bar", list, 37, 37)
	bar.game = game
	-- the key ring is narrow and shown only when the game is set to
	bar.only = function(b) return b ~= KeyRingButton or (GetCVarBool and GetCVarBool("showKeyring")) end
	ButtonsLayout(bar)
end

local MICRO = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton",
	"QuestLogMicroButton", "SocialsMicroButton", "PVPMicroButton", "LFDMicroButton", "MainMenuMicroButton", "HelpMicroButton" }

local microBar
local function MicroLayout(bar)
	-- these are not protected: laid out any time. Each is 28 wide and drawn 58 high, with its picture in the lower part.
	local prev
	for _, name in ipairs(MICRO) do
		local b = _G[name]
		if b then
			b:SetParent(bar)
			b:ClearAllPoints()
			if prev then b:SetPoint("BOTTOMLEFT", prev, "BOTTOMRIGHT", -3, 0) else b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0) end
			prev = b
		end
	end
	bar:SetWidth(#MICRO * 25 + 3)
	bar:SetHeight(37)
end

local function MicroBar()
	microBar = CreateFrame("Frame", "ShaggyBarsMicroBar", UIParent)
	microBar:SetClampedToScreen(true)
	SB.Register(microBar, "micro", "Micro menu")
	microBar.canDisable = true
	microBar.visOK = true
	microBar.Layout = MicroLayout
	MicroLayout(microBar)
	SB.Apply(microBar)
	-- vehicles borrow the micro buttons and give them back to the game's own bar: take them back
	-- (3.3.5 does it in VehicleMenuBar_MoveMicroButtons; later clients call it MoveMicroButtons)
	local function Retake()
		if not (VehicleMenuBar and VehicleMenuBar:IsShown()) and not InCombatLockdown() then MicroLayout(microBar) end
	end
	for _, fn in ipairs({ "VehicleMenuBar_MoveMicroButtons", "MoveMicroButtons" }) do
		if type(_G[fn]) == "function" then hooksecurefunc(fn, Retake) end
	end
end

-- ------------------------------------------------------------------------------------------------
-- XP and reputation bars
-- ------------------------------------------------------------------------------------------------
-- the look of the Diablo XP groove: the dark Diablo bar texture inside a thin Diablo frame, purple XP (blue while
-- rested, with the rested part shown faintly ahead of it), the faction's colour for reputation, a spark at the end,
-- and the numbers in the Diablo font when the mouse is over it
local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
local BAR_TEXTURE = MEDIA .. [[statusbars\DiabolicUI_StatusBar_512x64_Dark_Warcraft]]
local SPARK = MEDIA .. [[statusbars\DiabolicUI_StatusBar_128x128_Spark_Warcraft]]
local EDGE = MEDIA .. [[textures\DiabolicUI_Tooltip_Small]]
local FONT = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
-- (a skin setup may have another font for all of ShaggyBars: Core.lua)
SB.OnFont(function(f) FONT = f end)

-- the Blizzard look: the game's own status bar texture and colours inside a plain tooltip-style border
local BLIZ_TEXTURE = [[Interface\TargetingFrame\UI-StatusBar]]
local BLIZ_EDGE = [[Interface\Tooltips\UI-Tooltip-Border]]

local function StatusBar(id, label)
	local bar = CreateFrame("Frame", "ShaggyBars" .. id:gsub("^%l", string.upper) .. "Bar", UIParent)
	bar:SetClampedToScreen(true)
	bar:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = EDGE, edgeSize = 8,
		insets = { left = 2, right = 2, top = 2, bottom = 2 } })
	bar:SetBackdropColor(0.03, 0.02, 0.02, 0.85)
	bar:SetBackdropBorderColor(1, 1, 1, 1)
	bar.rest = CreateFrame("StatusBar", nil, bar)
	bar.rest:SetPoint("TOPLEFT", 3, -3)
	bar.rest:SetPoint("BOTTOMRIGHT", -3, 3)
	bar.rest:SetStatusBarTexture(BAR_TEXTURE)
	bar.rest:SetStatusBarColor(.25, .4, 1, .45)
	bar.main = CreateFrame("StatusBar", nil, bar)
	bar.main:SetAllPoints(bar.rest)
	bar.main:SetStatusBarTexture(BAR_TEXTURE)
	bar.main:SetFrameLevel(bar.rest:GetFrameLevel() + 1)
	bar.spark = bar.main:CreateTexture(nil, "OVERLAY")
	bar.spark:SetTexture(SPARK)
	bar.spark:SetBlendMode("ADD")
	bar.spark:SetWidth(12)
	bar.text = bar.main:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	pcall(bar.text.SetFont, bar.text, FONT, 10, "OUTLINE")
	bar.text:SetPoint("CENTER", 0, 0)
	bar.text:Hide()
	bar:EnableMouse(true)
	bar:SetScript("OnEnter", function(self)
		self.text:Show()
		if self.Tip then self:Tip() end
	end)
	bar:SetScript("OnLeave", function(self) self.text:Hide() GameTooltip:Hide() end)
	SB.Register(bar, id, label)
	bar.canDisable = true
	bar.Layout = function(self)
		self:SetWidth(self.cfg.width or 1000)
		self:SetHeight(self.cfg.height or 12)
	end
	-- dressed as a Diablo bar or a Blizzard bar
	bar.Look = function(self, blizz)
		if self.look == blizz then return end
		self.look = blizz
		if blizz then
			self:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = BLIZ_EDGE, edgeSize = 10,
				insets = { left = 2, right = 2, top = 2, bottom = 2 } })
			self:SetBackdropColor(0, 0, 0, 0.6)
			self:SetBackdropBorderColor(.8, .8, .8, 1)
			self.rest:SetStatusBarTexture(BLIZ_TEXTURE) self.main:SetStatusBarTexture(BLIZ_TEXTURE)
			pcall(self.text.SetFont, self.text, STANDARD_TEXT_FONT, 10, "OUTLINE")
		else
			self:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = EDGE, edgeSize = 8,
				insets = { left = 2, right = 2, top = 2, bottom = 2 } })
			self:SetBackdropColor(0.03, 0.02, 0.02, 0.85)
			self:SetBackdropBorderColor(1, 1, 1, 1)
			self.rest:SetStatusBarTexture(BAR_TEXTURE) self.main:SetStatusBarTexture(BAR_TEXTURE)
			pcall(self.text.SetFont, self.text, FONT, 10, "OUTLINE")
		end
	end
	bar:Layout()
	return bar
end

-- the spark sits at the end of the filled part
local function Spark(bar, cur, max)
	local w = bar.main:GetWidth() or 0
	local f = max > 0 and math.min(1, cur / max) or 0
	if f <= 0 or f >= 1 or w <= 0 then bar.spark:Hide() return end
	bar.spark:ClearAllPoints()
	bar.spark:SetPoint("CENTER", bar.main, "LEFT", w * f, 0)
	bar.spark:SetHeight((bar.main:GetHeight() or 10) * 2.2)
	bar.spark:Show()
end

local xpBar, repBar
local function Short(n)
	if n >= 1000000 then return string.format("%.1fm", n / 1000000) end
	if n >= 10000 then return string.format("%.1fk", n / 1000) end
	return tostring(n)
end

-- each bar has a style: "diablo" = shown in the Diablo bar's XP groove, "blizzard" = its own bar with the
-- Blizzard look. The groove holds one: XP while levelling, else the watched reputation.
-- With no groove to go in (Diablo bar or its groove off), a "diablo" bar shows as its own bar, Diablo look.
local function GrooveOn()
	local BT = SB.BT
	local m = BT and BT.modules and BT.modules.DiabloArt
	return m and m:IsEnabled() and m.db and m.db.profile.xp and true or false
end

local function MaxLevel()
	return MAX_PLAYER_LEVEL_TABLE and MAX_PLAYER_LEVEL_TABLE[GetAccountExpansionLevel()] or MAX_PLAYER_LEVEL or 80
end

function SB.XPStyle(id)
	local b = SB.bars and SB.bars[id]
	local cfg = b and b.cfg
	return cfg and cfg.style == "blizzard" and "blizzard" or "diablo"
end

-- the groove is switched on the Diablo bar ("Experience bar groove"); a bar's own "On" is for its separate bar
local function Wants(bar) return bar and SB.XPStyle(bar.id) == "diablo" end

-- what the groove shows: "xp", "rep" or nil
function SB.GrooveShows()
	if Wants(xpBar) and UnitLevel("player") < MaxLevel() then return "xp" end
	if Wants(repBar) and GetWatchedFactionInfo() then return "rep" end
	return nil
end

-- a "diablo" bar is in the groove (so its own bar stays hidden) when the groove is on and shows it
local function InGroove(bar)
	if SB.XPStyle(bar.id) ~= "diablo" or not GrooveOn() then return false end
	local what = SB.GrooveShows()
	-- the reputation bar waits for max level: while levelling the groove holds XP
	return what == bar.id or (bar.id == "rep" and what == "xp")
end

local function UpdateXP()
	if not xpBar then return end
	xpBar:Look(SB.XPStyle("xp") == "blizzard")
	if xpBar.cfg.enabled == false or UnitLevel("player") >= MaxLevel() or InGroove(xpBar) then
		xpBar.hideNow = true
		if not SB.Unlocked() then xpBar:Hide() end
		return
	end
	xpBar.hideNow = nil
	xpBar:Show()
	local cur, max = UnitXP("player"), math.max(1, UnitXPMax("player"))
	local rested = GetXPExhaustion() or 0
	xpBar.main:SetMinMaxValues(0, max) xpBar.main:SetValue(cur)
	xpBar.rest:SetMinMaxValues(0, max) xpBar.rest:SetValue(math.min(max, cur + rested))
	if xpBar.look then
		-- the game's own colours: blue while rested, purple otherwise, the rested part faintly ahead
		if rested > 0 then xpBar.main:SetStatusBarColor(0, .39, .88) else xpBar.main:SetStatusBarColor(.58, 0, .55) end
		xpBar.rest:SetStatusBarColor(0, .39, .88, rested > 0 and .4 or 0)
	elseif rested > 0 then
		xpBar.main:SetStatusBarColor(.25, .4, 1)
		xpBar.rest:SetStatusBarColor(.25, .4, 1, .45)
	else
		xpBar.main:SetStatusBarColor(.58, .2, .85)
		xpBar.rest:SetStatusBarColor(0, 0, 0, 0)
	end
	Spark(xpBar, cur, max)
	xpBar.text:SetText(string.format("XP %s / %s (%d%%)%s", Short(cur), Short(max), floor(cur / max * 100),
		rested > 0 and ("  rested " .. Short(rested)) or ""))
end

local function UpdateRep()
	if not repBar then return end
	local name, standing, min, max, value = GetWatchedFactionInfo()
	repBar:Look(SB.XPStyle("rep") == "blizzard")
	if repBar.cfg.enabled == false or not name or InGroove(repBar) then
		if not SB.Unlocked() then repBar:Hide() end
		return
	end
	repBar:Show()
	local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[standing] or { r = 0, g = 0.6, b = 0.1 }
	repBar.main:SetMinMaxValues(0, math.max(1, max - min))
	repBar.main:SetValue(value - min)
	repBar.main:SetStatusBarColor(c.r, c.g, c.b)
	repBar.rest:SetStatusBarColor(0, 0, 0, 0)
	Spark(repBar, value - min, max - min)
	repBar.text:SetText(string.format("%s: %s  %s / %s", name, _G["FACTION_STANDING_LABEL" .. standing] or "",
		Short(value - min), Short(max - min)))
end

-- ------------------------------------------------------------------------------------------------
-- build
-- ------------------------------------------------------------------------------------------------
function SB.BuildMiscBars()
	PetBar()
	StanceBar()
	BagBar()
	MicroBar()
	xpBar = StatusBar("xp", "XP bar")
	xpBar.Tip = function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		local cur, max, rested = UnitXP("player"), UnitXPMax("player"), GetXPExhaustion()
		GameTooltip:AddLine("Experience")
		GameTooltip:AddDoubleLine("Level " .. UnitLevel("player"), string.format("%d / %d (%.1f%%)", cur, max, cur / math.max(max, 1) * 100), 1, 1, 1, 1, 1, 1)
		if rested then GameTooltip:AddDoubleLine("Rested", rested, .4, .6, 1, .4, .6, 1) end
		GameTooltip:Show()
	end
	xpBar.Enable, xpBar.Disable = UpdateXP, UpdateXP
	xpBar.Unlocked = function(self, on) if on then self:Show() else UpdateXP() end end
	repBar = StatusBar("rep", "Reputation bar")
	repBar.Tip = function(self)
		local name, standing, low, high, value = GetWatchedFactionInfo()
		if not name then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(name)
		GameTooltip:AddDoubleLine(_G["FACTION_STANDING_LABEL" .. standing] or "", string.format("%d / %d", value - low, high - low), 1, 1, 1, 1, 1, 1)
		GameTooltip:Show()
	end
	repBar.Enable, repBar.Disable = UpdateRep, UpdateRep
	-- these two pick where they show (Options.lua)
	xpBar.styleChoice, repBar.styleChoice = true, true
	-- before the choice existed the groove always showed them: keep it that way the first time
	for _, b in ipairs({ xpBar, repBar }) do
		if b.cfg.style == nil then b.cfg.style = "diablo" end
	end
	repBar.Unlocked = function(self, on) if on then self:Show() else UpdateRep() end end
	UpdateXP()
	UpdateRep()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "UPDATE_FACTION", "PLAYER_ENTERING_WORLD",
	"UPDATE_SHAPESHIFT_FORMS", "CVAR_UPDATE" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(self, event)
	if event == "UPDATE_SHAPESHIFT_FORMS" or event == "PLAYER_ENTERING_WORLD" then
		if stanceBar then ButtonsLayout(stanceBar) SB.Apply(stanceBar) end
	end
	if event == "CVAR_UPDATE" and SB.bars.bags then ButtonsLayout(SB.bars.bags) end
	UpdateXP()
	UpdateRep()
end)

-- the Diablo bar calls this when its groove is switched on or off
function SB.UpdateXPRep() UpdateXP() UpdateRep() end

-- a style was picked: the bars and the groove both change
function SB.XPStyleChanged()
	UpdateXP() UpdateRep()
	local m = SB.BT and SB.BT.modules and SB.BT.modules.DiabloArt
	if m and m:IsEnabled() and m.UpdateXP then pcall(m.UpdateXP, m) end
end
