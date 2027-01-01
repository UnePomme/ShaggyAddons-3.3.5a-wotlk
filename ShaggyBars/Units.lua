--[[
	ShaggyBars: the three unit frames the Diablo pieces did not cover (new code): your pet, your focus and your
	target's target. Each is the small Diablo target bar: the name above, life in the ornate frame and the power
	bar under it. Click one to target it, right-click for its menu. Each is a bar of its own in ShaggyBars: move
	it, size it and switch it off like any other.
	(You are the orbs, your target is the Diablo target bar, your group is the heal frames.)
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor, max, min = math.floor, math.max, math.min

local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
local BAR = MEDIA .. [[statusbars\DiabolicUI_StatusBar_512x64_Dark_Warcraft]]
local FONT = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
-- (a skin setup may have another font for all of ShaggyBars: Core.lua)
SB.OnFont(function(f) FONT = f end)
local TARGET = MEDIA .. [[textures\DiabolicUI_Target_305x15_]]

-- over the middle of the screen beside the target bar; the pet above the health orb
SB.defaults.unitfocus = { enabled = true, p = "TOP", rp = "TOP", x = -290, y = -44, scale = 1, w = 150, power = true, percent = true }
SB.defaults.unittot = { enabled = true, p = "TOP", rp = "TOP", x = 290, y = -44, scale = 1, w = 150, power = false, percent = true }
SB.defaults.unitpet = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = -571, y = 305, scale = 1, w = 130, power = true, percent = false }

local UNITS = {
	{ id = "unitpet", unit = "pet", label = "Pet frame", menu = "PetFrameDropDown" },
	{ id = "unitfocus", unit = "focus", label = "Focus frame", menu = "FocusFrameDropDown" },
	{ id = "unittot", unit = "targettarget", label = "Target's target frame" },
}
local POWER_COLOR = { [0] = { 0.20, 0.35, 0.85 }, [1] = { 0.80, 0.12, 0.10 }, [2] = { 0.85, 0.50, 0.15 }, [3] = { 0.90, 0.80, 0.15 }, [6] = { 0.15, 0.70, 0.85 } }

local function SetFont(fs, size)
	local ok = pcall(fs.SetFont, fs, FONT, size, "OUTLINE")
	if not ok or not fs:GetFont() then fs:SetFontObject(GameFontHighlightSmall) end
end

-- life in the Diablo bars' tones: a player in their class colour, a creature by how it stands to you
local function LifeColor(unit)
	if UnitIsPlayer(unit) then
		local _, class = UnitClass(unit)
		local c = class and (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[class]
		if c then return c.r * 0.9, c.g * 0.9, c.b * 0.9 end
	end
	if UnitIsTapped and UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) then return 0.5, 0.5, 0.5 end
	local r = UnitReaction(unit, "player")
	if not r then return 0.78, 0.08, 0.06 end
	if r >= 5 then return 0.20, 0.58, 0.14 end
	if r == 4 then return 0.85, 0.62, 0.10 end
	return 0.78, 0.08, 0.06
end

local function Update(f)
	local b = f.button
	local unit = f.unit
	if not UnitExists(unit) then return end
	local c = f.cfg
	local hp, hpMax = UnitHealth(unit), UnitHealthMax(unit)
	b.hp:SetMinMaxValues(0, hpMax > 0 and hpMax or 1)
	b.hp:SetValue(hp)
	b.hp:SetStatusBarColor(LifeColor(unit))
	if UnitIsDeadOrGhost(unit) then b.info:SetText("Dead")
	elseif not UnitIsConnected(unit) then b.info:SetText("Offline")
	elseif c.percent and hpMax > 0 then b.info:SetText(floor(hp / hpMax * 100 + 0.5) .. "%")
	else b.info:SetText("") end
	local name = UnitName(unit) or ""
	if name ~= b.shown then b.shown = name b.name:SetText(name) end
	if c.power then
		local pMax = UnitPowerMax(unit)
		b.power:SetMinMaxValues(0, pMax > 0 and pMax or 1)
		b.power:SetValue(UnitPower(unit))
		local pc = POWER_COLOR[UnitPowerType(unit) or 0] or POWER_COLOR[0]
		b.power:SetStatusBarColor(pc[1], pc[2], pc[3])
	end
end

local function Layout(f)
	if InCombatLockdown() then SB.Later(f, "Layout") return end
	local b, c = f.button, f.cfg
	local w = c.w or 150
	local k = w / 346
	local two = c.power and true or false
	local nameSize = max(9, min(16, floor(16 * k + 2.5)))
	local barsH = (two and 40 or 24) * k
	local h = floor(nameSize + 4 + barsH + 0.5)
	f:SetWidth(w) f:SetHeight(h)
	b:SetWidth(w) b:SetHeight(h)
	local top = -(nameSize + 4)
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
	b.back:SetTexture(TARGET .. (two and "Backdrop2Bars" or "Backdrop"))
	b.border:SetTexture(TARGET .. (two and "Border2Bars" or "Border"))
	b.high:SetTexture(TARGET .. (two and "Border2BarsHighlight" or "BorderHighlight"))
	for _, t in ipairs({ b.back, b.border, b.high }) do
		t:SetWidth(512 * k) t:SetHeight(128 * k)
		t:ClearAllPoints()
		t:SetPoint("TOP", b, "TOP", 0, top + 53 * k)
	end
	SetFont(b.name, nameSize)
	b.name:SetWidth(w) b.name:SetHeight(nameSize + 2)
	SetFont(b.info, max(8, min(13, floor(13 * k + 2.5))))
	Update(f)
end

local function Make(spec)
	local f = CreateFrame("Frame", "ShaggyBars" .. spec.id, UIParent)
	f:SetWidth(150) f:SetHeight(40)
	f.unit = spec.unit
	local b = CreateFrame("Button", "ShaggyBars" .. spec.id .. "Button", f, "SecureUnitButtonTemplate")
	f.button = b
	b:SetAllPoints()
	b:SetAttribute("unit", spec.unit)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("*type1", "target")
	local dd = spec.menu and rawget(_G, spec.menu)
	if dd then
		b:SetAttribute("*type2", "menu")
		b.menu = function() ToggleDropDownMenu(1, nil, dd, "cursor", 0, 0) end
	end
	b.back = b:CreateTexture(nil, "BACKGROUND")
	b.hp = CreateFrame("StatusBar", nil, b)
	b.hp:SetStatusBarTexture(BAR)
	b.hp:SetFrameLevel(b:GetFrameLevel() + 1)
	b.power = CreateFrame("StatusBar", nil, b)
	b.power:SetStatusBarTexture(BAR)
	b.power:SetFrameLevel(b:GetFrameLevel() + 1)
	local over = CreateFrame("Frame", nil, b)
	over:SetAllPoints()
	over:SetFrameLevel(b:GetFrameLevel() + 2)
	b.border = over:CreateTexture(nil, "BORDER")
	b.high = over:CreateTexture(nil, "ARTWORK")
	b.high:Hide()
	b.name = over:CreateFontString(nil, "OVERLAY")
	b.name:SetPoint("TOP", b, "TOP", 0, 0)
	b.name:SetJustifyH("CENTER")
	b.name:SetTextColor(1, 0.82, 0)
	b.info = over:CreateFontString(nil, "OVERLAY")
	b.info:SetPoint("CENTER", b.hp, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self)
		self.high:Show()
		if UnitExists(spec.unit) then
			GameTooltip_SetDefaultAnchor(GameTooltip, self)
			GameTooltip:SetUnit(spec.unit)
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self) self.high:Hide() GameTooltip:Hide() end)
	-- looked at a few times a second while it is there (a target's target sends no word of its own when it changes)
	b.wait = 0
	b:SetScript("OnUpdate", function(self, e)
		-- (life and power: read in every frame, and drawn again the moment a number is another)
		local unit = f.unit
		local hp, pw = UnitHealth(unit), UnitPower(unit)
		self.wait = self.wait + e
		if hp == self.sawHP and pw == self.sawPW and self.wait < 0.15 then return end
		self.sawHP, self.sawPW, self.wait = hp, pw, 0
		Update(f)
	end)
	b:SetScript("OnShow", function() b.shown = nil Update(f) end)

	SB.Register(f, spec.id, spec.label)
	f.canDisable = true
	f.Layout = Layout
	f.Enable = function(self)
		self:Show()
		RegisterUnitWatch(b)
		-- the game's own focus frame steps aside for ours (until the interface is next loaded)
		if spec.unit == "focus" and FocusFrame and not self.hidGame then
			self.hidGame = true
			FocusFrame:UnregisterAllEvents()
			FocusFrame:Hide()
		end
		Layout(self)
	end
	f.Disable = function(self)
		UnregisterUnitWatch(b)
		b:Hide()
	end
	f.ExtraOptions = function(self, w)
		local c = self.cfg
		local function Again() Layout(self) SB.UpdateMover(self) end
		w.Text("Click to target it, right-click for its menu. Unlock the bars to move it.", "|cffaaaaaa")
		w.Slider("Width", 80, 346, 2, function() return c.w or 150 end, function(v) c.w = v Again() end)
		w.Check("Power bar (mana, rage, energy)", function() return c.power end, function(v) c.power = v Again() end)
		w.Check("Life as a percentage on the bar", function() return c.percent end, function(v) c.percent = v Again() end)
		if spec.unit == "focus" then w.Text("With this frame on, the game's own focus frame is put away. Switch this one off and reload to have it back.", "|cffaaaaaa") end
	end
	Layout(f)   -- (switched off too: its box, while the bars are unlocked, has its size)
	SB.Apply(f)
	return f
end

-- ------------------------------------------------------------------------------------------------
-- combo points: five small orbs in the look of the big ones, red for each point on your target (all five: brighter). The game's
-- own sit on its target frame, which the Diablo target bar takes the place of
-- ------------------------------------------------------------------------------------------------
SB.defaults.combo = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = 0, y = 240, scale = 1, size = 26, gap = 10, empty = true }
local ORB = MEDIA .. "textures\\DiabolicUI_"
local combo

local function ComboLook()
	local c, row = combo.cfg, combo.row
	local n = 0
	if combo.try then n = 3
	elseif c.enabled ~= false and UnitExists("target") then
		n = GetComboPoints(UnitHasVehicleUI and UnitHasVehicleUI("player") and "vehicle" or "player", "target") or 0
	end
	-- (the empty places: while you live on energy, as a rogue or a cat, and have an enemy before you)
	local ready = c.enabled ~= false and c.empty and UnitPowerType("player") == 3 and UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
	if n == 0 and not ready then row:Hide() return end
	for i, o in ipairs(row) do
		if i <= n then
			if n >= #row then o.fill:SetVertexColor(1, 0.22, 0.08) else o.fill:SetVertexColor(0.80, 0.06, 0.04) end
			o.fill:Show()
		else o.fill:Hide() end
	end
	row:Show()
end

local function ComboLayout(f)
	local c = f.cfg
	local size, gap = c.size or 26, c.gap or 10
	f:SetWidth(5 * size + 4 * gap) f:SetHeight(size)
	for i, o in ipairs(f.row) do
		o:SetWidth(size) o:SetHeight(size)
		o:ClearAllPoints()
		o:SetPoint("LEFT", f, "LEFT", (i - 1) * (size + gap), 0)
		for _, t in ipairs({ o.back, o.ring }) do t:SetWidth(size * 256 / 150) t:SetHeight(size * 256 / 150) end
	end
	ComboLook()
end

local function MakeCombo()
	local f = CreateFrame("Frame", "ShaggyBarsCombo", UIParent)
	combo = f
	f.row = CreateFrame("Frame", nil, f)
	f.row:SetAllPoints()
	for i = 1, 5 do
		local o = CreateFrame("Frame", nil, f.row)
		o.back = o:CreateTexture(nil, "BACKGROUND")
		o.back:SetTexture(ORB .. "PlayerGlobes_150x150_Backdrop")
		o.back:SetVertexColor(0, 0, 0, 1)
		o.back:SetPoint("CENTER")
		o.fill = o:CreateTexture(nil, "BORDER")
		o.fill:SetTexture(ORB .. "HealthGlobe512x512_Gradient")
		o.fill:SetAllPoints()
		o.shade = o:CreateTexture(nil, "ARTWORK")
		o.shade:SetTexture(ORB .. "HealthGlobe512x512_Shade")
		o.shade:SetVertexColor(0.1, 0.1, 0.1, 0.9)
		o.shade:SetAllPoints()
		o.ring = o:CreateTexture(nil, "OVERLAY")
		o.ring:SetTexture(ORB .. "PlayerGlobes_150x150_Border")
		o.ring:SetPoint("CENTER")
		f.row[i] = o
	end
	SB.Register(f, "combo", "Combo points")
	f.canDisable, f.visOK = true, true
	f.Layout = ComboLayout
	f.Enable = function(self)
		self:Show()
		-- the game's own step aside (until the interface is next loaded)
		local game = rawget(_G, "ComboFrame")
		if game and not self.hidGame then
			self.hidGame = true
			game:UnregisterAllEvents()
			game:Hide()
		end
		ComboLook()
	end
	f.Disable = function() ComboLook() end
	f.Unlocked = function(self, on) self.try = on ComboLook() end
	f.ExtraOptions = function(self, w)
		local c = self.cfg
		local function Again() ComboLayout(self) SB.UpdateMover(self) end
		w.Text("Your combo points on the target, as a rogue or a druid in cat form. Unlock the bars to move them.", "|cffaaaaaa")
		w.Slider("Size of the orbs", 14, 60, 1, function() return c.size or 26 end, function(v) c.size = v Again() end)
		w.Slider("Space between them", 0, 40, 1, function() return c.gap or 10 end, function(v) c.gap = v Again() end)
		w.Check("Show the empty places too", function() return c.empty end, function(v) c.empty = v Again() end)
		w.Text("With this on, the game's own combo points are put away. Switch it off and reload to have them back (only with the game's target frame).", "|cffaaaaaa")
	end
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "UNIT_COMBO_POINTS", "PLAYER_COMBO_POINTS", "PLAYER_TARGET_CHANGED", "UPDATE_SHAPESHIFT_FORM", "UNIT_DISPLAYPOWER", "UNIT_FACTION", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD" }) do ev:RegisterEvent(e) end
	ev:SetScript("OnEvent", ComboLook)
	ComboLayout(f)
	SB.Apply(f)
end

function SB.BuildUnits()
	for _, spec in ipairs(UNITS) do Make(spec) end
	MakeCombo()
end

-- ------------------------------------------------------------------------------------------------
-- the right-click menu of a player of the other faction: with Invite and Whisper
-- The game leaves both out for them. A server that lets the factions play together (ChromieCraft) takes the invitation
-- all the same; one that does not says so itself.
-- ------------------------------------------------------------------------------------------------
if UnitPopup_HideButtons then
	hooksecurefunc("UnitPopup_HideButtons", function()
		local menu = UIDROPDOWNMENU_INIT_MENU
		local unit = menu and menu.unit
		if not unit or menu.which ~= "PLAYER" or not UnitIsPlayer(unit) or UnitCanCooperate("player", unit) then return end
		local mine, theirs = UnitFactionGroup("player"), UnitFactionGroup(unit)
		local _, server = UnitName(unit)
		-- (not in a battleground, where they are the enemy)
		if not mine or not theirs or mine == theirs or (server and server ~= "") or UnitInBattleground("player") then return end
		local shown = UnitPopupShown[UIDROPDOWNMENU_MENU_LEVEL]
		for i, what in ipairs(UnitPopupMenus.PLAYER) do
			if what == "WHISPER" or (what == "INVITE" and not UnitInParty(unit) and not UnitInRaid(unit)) then shown[i] = 1 end
		end
	end)
end
