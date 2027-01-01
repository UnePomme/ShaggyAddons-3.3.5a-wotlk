--[[
	ShaggyBars: action bars for World of Warcraft 3.3.5a (new code by Shaggy).

	Core: saved settings, the bar frame every bar is built on (position, scale, moving, fading), hiding the
	game's own bars, and the slash commands.

	While Bartender4 is loaded (the ShaggyAIO pack's module), ShaggyBars stays off and says so once in chat:
	switch Bartender4 off in Shaggy_Hub to use ShaggyBars. The first time ShaggyBars runs on a character it takes
	that character's Bartender4 layout and key bindings, so the bars come up where they were.

	Settings: ShaggyBarsDB (shared), ShaggyBarsCharDB (this character's layout).
]]
if ShaggyBars then return end
ShaggyBars = { bars = {}, order = {} }
local SB = ShaggyBars
local floor = math.floor

-- the pack's Bartender4 has the action buttons: two sets of bars would fight over them
SB.off = Bartender4 ~= nil

-- The font of ShaggyBars' own text. Each file keeps the Diablo font it was written with; a skin setup may name
-- another one for this character (SB.Char().font), which is handed to every file before anything is built.
SB.fontSetters = {}
function SB.OnFont(set) SB.fontSetters[#SB.fontSetters + 1] = set end
function SB.UseFont()
	local font = SB.Char().font
	if type(font) ~= "string" or font == "" then return end
	SB.fontNow = font
	for _, set in ipairs(SB.fontSetters) do pcall(set, font) end
end

function SB.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyBars|r: " .. msg) end

-- ------------------------------------------------------------------------------------------------
-- settings
-- ------------------------------------------------------------------------------------------------
SB.defaults = {} -- [bar id] = { enabled, p, rp, x, y, scale, ... } filled in by each bar file

local function Copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = Copy(v) end
	return c
end
SB.Copy = Copy

function SB.DB()
	ShaggyBarsDB = type(ShaggyBarsDB) == "table" and ShaggyBarsDB or {}
	local db = ShaggyBarsDB
	-- (no settings at all: the first time here. The guide opens by itself, once; Setup.lua)
	if next(db) == nil then db.setupNew = true end
	-- (what has never been chosen starts as the layout has it: Layout.lua)
	if not db.layout and SB.LayoutAccount then
		db.layout = 1
		SB.LayoutAccount(db)
	end
	if db.cooldownText == nil then db.cooldownText = true end
	if db.rangeColor == nil then db.rangeColor = true end
	if db.snap == nil then db.snap = true end
	if db.combatLock == nil then db.combatLock = true end
	if db.macroText == nil then db.macroText = true end
	if db.hotkeyText == nil then db.hotkeyText = true end
	return db
end

-- this character's layout: one table per bar, defaults filled in for anything missing
function SB.Char()
	ShaggyBarsCharDB = type(ShaggyBarsCharDB) == "table" and ShaggyBarsCharDB or {}
	local c = ShaggyBarsCharDB
	c.bars = type(c.bars) == "table" and c.bars or {}
	return c
end

function SB.Config(id)
	local bars = SB.Char().bars
	local cfg = bars[id]
	-- a bar this character has no settings for yet starts as the layout has it (Layout.lua)
	if type(cfg) ~= "table" then cfg = (SB.LayoutBar and SB.LayoutBar(id)) or {} bars[id] = cfg end
	for k, v in pairs(SB.defaults[id] or {}) do
		if cfg[k] == nil then cfg[k] = Copy(v) end
	end
	return cfg
end

-- ------------------------------------------------------------------------------------------------
-- the game's own bars: kept out of sight (their buttons stop listening, so they cost nothing)
-- ------------------------------------------------------------------------------------------------
local hidden = CreateFrame("Frame")
hidden:Hide()
SB.hidden = hidden

function SB.HideBlizzard()
	-- the totem bar (shaman) lives on the main bar: keep it on screen
	if MultiCastActionBarFrame and MultiCastActionBarFrame:GetParent() == MainMenuBar then
		MultiCastActionBarFrame:SetParent(UIParent)
	end
	MainMenuBar:SetParent(hidden)
	MainMenuBar:EnableMouse(false)
	for _, f in ipairs({ MultiBarLeft, MultiBarRight, MultiBarBottomLeft, MultiBarBottomRight }) do
		if f then f:SetParent(hidden) end
	end
	-- the game's own XP and reputation bars (the reputation one is not part of the main bar): the Diablo bar's
	-- groove and ShaggyBars' own bars do their job
	for _, f in ipairs({ ReputationWatchBar, MainMenuExpBar, MainMenuBarMaxLevelBar, ExhaustionTick }) do
		if f then f:SetParent(hidden) end
	end
	local function Mute(prefix)
		for i = 1, 12 do
			local b = _G[prefix .. i]
			if b then b:UnregisterAllEvents() end
		end
	end
	Mute("ActionButton") Mute("BonusActionButton")
	Mute("MultiBarBottomLeftButton") Mute("MultiBarBottomRightButton") Mute("MultiBarLeftButton") Mute("MultiBarRightButton")
	-- the game tidies its own bars on these: nothing to tidy any more
	if MainMenuBarArtFrame then
		MainMenuBarArtFrame:UnregisterEvent("ACTIONBAR_PAGE_CHANGED")
		MainMenuBarArtFrame:UnregisterEvent("ADDON_LOADED")
	end
	if BonusActionBarFrame then BonusActionBarFrame:UnregisterAllEvents() end
end

-- ------------------------------------------------------------------------------------------------
-- the bar frame: every bar has one. Unlocked, it shows a frame with its name that can be dragged
-- (snaps to a 4-pixel grid; hold Shift for free placing). Size, buttons per row, spacing and fade are in the options.
-- Fade: out of combat the bar is drawn that see-through, and comes back when the mouse is over it.
-- ------------------------------------------------------------------------------------------------
local unlocked = false
SB.Unlocked = function() return unlocked end

local MOVER_BACKDROP = { bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 }

function SB.Place(bar)
	local cfg = bar.cfg
	if InCombatLockdown() then SB.Later(bar, "Place") return end
	bar:SetScale(cfg.scale or 1)
	bar:ClearAllPoints()
	bar:SetPoint(cfg.p or "CENTER", UIParent, cfg.rp or cfg.p or "CENTER", cfg.x or 0, cfg.y or 0)
end

-- the bar's top-left corner, saved against the bottom-left of the screen (in the bar's own scale)
local function SavePosition(bar, snap)
	local left, top = bar:GetLeft(), bar:GetTop()
	if not left or not top then return end
	if snap then left, top = floor(left / 4 + 0.5) * 4, floor(top / 4 + 0.5) * 4 end
	local cfg = bar.cfg
	cfg.p, cfg.rp, cfg.x, cfg.y = "TOPLEFT", "BOTTOMLEFT", left, top
	SB.Place(bar)
end
SB.SavePosition = SavePosition

-- a menu at the mouse that also closes on a click anywhere outside of it (the game's menus only close by themselves
-- after a while): an unseen sheet over the whole screen, under the menu, takes that click
local sheet
function SB.Menu(list, frame)
	if not sheet then
		sheet = CreateFrame("Button", nil, UIParent)
		sheet:SetAllPoints(UIParent)
		sheet:SetFrameStrata("FULLSCREEN")
		sheet:RegisterForClicks("AnyUp")
		sheet:SetScript("OnClick", function(self) self:Hide() CloseDropDownMenus() end)
		sheet:Hide()
		local drop = rawget(_G, "DropDownList1")
		if drop and drop.HookScript then drop:HookScript("OnHide", function() sheet:Hide() end) end
	end
	EasyMenu(list, frame, "cursor", 0, 0, "MENU")
	sheet:Show()
end

function SB.UpdateMover(bar)
	local m = bar.mover
	if not m then return end
	local cfg = bar.cfg
	local scale = bar.module and (bar.config.position.scale or 1) or (cfg.scale or 1)
	local off = cfg.enabled == false or (bar.module and not bar.module:IsEnabled())
	-- orange: on; grey: off
	if off then
		m:SetBackdropColor(0.25, 0.25, 0.25, 0.6)
		m:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.9)
		m.text:SetTextColor(0.7, 0.7, 0.7)
	else
		m:SetBackdropColor(0.85, 0.40, 0.05, 0.5)
		m:SetBackdropBorderColor(1, 0.6, 0.15, 0.9)
		m.text:SetTextColor(1, 0.82, 0)
	end
	m.text:SetText(bar.label .. (off and " |cff999999(off)|r" or "")
		.. "\n|cffaaaaaa" .. floor(scale * 100 + 0.5) .. "%" .. ((cfg.fade or 1) < 1 and ("  fade " .. floor(cfg.fade * 100 + 0.5) .. "%") or "") .. "|r")
end

-- ------------------------------------------------------------------------------------------------
-- snapping: a bar dropped close to another bar, or to the screen's edges or middle, lines up with it.
-- Edges meet edges (side by side, or flush), middles meet middles. "Snapping" in the options; Shift places freely.
-- ------------------------------------------------------------------------------------------------
local SNAP = 10   -- how close (in screen units) counts

local function SnapOffset(mover)
	local l, r, t, b = mover:GetLeft(), mover:GetRight(), mover:GetTop(), mover:GetBottom()
	if not (l and r and t and b) then return 0, 0 end
	local bestX, bestY
	local function TryX(mine, theirs) local d = theirs - mine if math.abs(d) <= SNAP and (not bestX or math.abs(d) < math.abs(bestX)) then bestX = d end end
	local function TryY(mine, theirs) local d = theirs - mine if math.abs(d) <= SNAP and (not bestY or math.abs(d) < math.abs(bestY)) then bestY = d end end
	-- the screen
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	TryX(l, 0) TryX(r, sw) TryX((l + r) / 2, sw / 2)
	TryY(b, 0) TryY(t, sh) TryY((t + b) / 2, sh / 2)
	-- the other bars that are switched on
	for _, other in ipairs(SB.order) do
		local o = other.mover
		local on = other.cfg and other.cfg.enabled ~= false and (not other.module or not other.module.IsEnabled or other.module:IsEnabled())
		if on and other.NoMover and other:NoMover() then on = false end
		if o and o ~= mover and on and o:GetLeft() then
			local ol, orr, ot, ob = o:GetLeft(), o:GetRight(), o:GetTop(), o:GetBottom()
			-- only bars that are near: within reach across, or up and down
			local nearX = l <= orr + SNAP and r >= ol - SNAP
			local nearY = b <= ot + SNAP and t >= ob - SNAP
			if nearY then
				TryX(l, orr) TryX(r, ol)   -- side by side
			end
			if nearX then
				TryY(b, ot) TryY(t, ob)    -- one above the other
			end
			if nearX or nearY then
				TryX(l, ol) TryX(r, orr) TryX((l + r) / 2, (ol + orr) / 2)   -- lined up
				TryY(t, ot) TryY(b, ob) TryY((t + b) / 2, (ot + ob) / 2)
			end
		end
	end
	return bestX or 0, bestY or 0, bestX ~= nil, bestY ~= nil
end

-- move a just-dropped bar onto what it snapped to. Returns whether it lined up with something across / up-down
local function SnapBar(bar)
	local dx, dy, hitX, hitY = SnapOffset(bar.mover)
	if dx == 0 and dy == 0 then return hitX, hitY end
	local s = bar:GetScale() or 1
	local left, top = bar:GetLeft(), bar:GetTop()
	if not left or not top then return false, false end
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + dx / s, top + dy / s)
	return hitX, hitY
end

function SB.MakeMover(bar)
	local m = CreateFrame("Frame", nil, UIParent)
	m:SetFrameStrata("HIGH")
	m:SetAllPoints(bar.overlay or bar)
	m:SetBackdrop(MOVER_BACKDROP)
	m.text = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	m.text:SetPoint("CENTER")
	m.bar = bar
	m:EnableMouse(true)
	m:RegisterForDrag("LeftButton")
	m:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return end
		bar:SetMovable(true)
		bar:StartMoving()
	end)
	m:SetScript("OnDragStop", function(self)
		bar:StopMovingOrSizing()
		local snap = SB.DB().snap and not IsShiftKeyDown()
		local hitX, hitY
		if snap then hitX, hitY = SnapBar(bar) end
		if bar.module then
			bar:SavePosition()
			if bar.module.ApplyConfig then bar.module:ApplyConfig() end
		else
			-- what did not line up with anything goes to the 4-pixel grid
			SavePosition(bar, snap and not hitX and not hitY)
		end
		SB.UpdateMover(bar)
	end)
	m:SetScript("OnMouseUp", function(self, button)
		-- right-click: switch the bar off or on
		if button == "RightButton" and not InCombatLockdown() and bar.module then
			local m = bar.module
			m:ToggleModule(nil, not m:IsEnabled())
			SB.UpdateMover(bar)
		elseif button == "RightButton" and not InCombatLockdown() and bar.canDisable then
			bar.cfg.enabled = bar.cfg.enabled == false
			SB.Apply(bar)
			SB.UpdateMover(bar)
		end
	end)
	m:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(bar.label)
		GameTooltip:AddLine(SB.DB().snap and "Drag to move. It snaps to other bars and to the screen's edges and middle; hold Shift to place freely."
			or "Drag to move (snapping is off: tick \"Snapping\" in the ShaggyBars options to line bars up).", 1, 1, 1, true)
		GameTooltip:AddLine("Size, spacing and the rest: /sbars.", 0.8, 0.8, 0.8, true)
		if bar.canDisable or bar.module then GameTooltip:AddLine("Right-click: switch this bar off or on.", 0.8, 0.8, 0.8, true) end
		GameTooltip:Show()
	end)
	m:SetScript("OnLeave", function() GameTooltip:Hide() end)
	m:Hide()
	bar.mover = m
	SB.UpdateMover(bar)
end

-- a bar that is switched off is hidden, but shown while unlocked (so it can be switched back on)
function SB.Apply(bar)
	if InCombatLockdown() then SB.Later(bar, "Apply") return end
	if bar.cfg.enabled == false then
		if bar.visOK then UnregisterStateDriver(bar, "visibility") end
		if bar.Disable then bar:Disable() else bar:Hide() end
	else
		if bar.Enable then bar:Enable() else bar:Show() end
		SB.Visibility(bar)
	end
	SB.Fade(bar)
end

-- ------------------------------------------------------------------------------------------------
-- show / hide rules (as Bartender4's Visibility tab): a bar can hide in combat, out of combat, in a vehicle...
-- Kept in the bar's settings as cfg.hide = { combat = true, ... }; the game applies them, also in combat.
-- ------------------------------------------------------------------------------------------------
SB.HIDES = {
	{ "combat", "[combat]", "In combat" },
	{ "nocombat", "[nocombat]", "Out of combat" },
	{ "vehicle", "[vehicleui]", "In a vehicle" },
	{ "possess", "[bonusbar:5]", "While controlling another (possess)" },
	{ "stealth", "[stealth]", "While stealthed" },
	{ "mounted", "[mounted]", "While mounted" },
	{ "pet", "[pet]", "With a pet out" },
	{ "nopet", "[nopet]", "Without a pet" },
	{ "group", "[group]", "In a group" },
	{ "solo", "[nogroup]", "When not in a group" },
	{ "always", "", "Always (hidden, but still set up)" },
}

local function BarOn(bar)
	if bar.module then return bar.module:IsEnabled() end
	return bar.cfg.enabled ~= false
end

function SB.Visibility(bar)
	if not bar.visOK then return end
	if InCombatLockdown() then SB.Later(bar, "Visibility") return end
	if not BarOn(bar) then UnregisterStateDriver(bar, "visibility") return end
	local h = bar.cfg.hide
	local parts = {}
	if type(h) == "table" then
		if h.always then parts[1] = "hide" end
		for _, d in ipairs(SB.HIDES) do
			if h[d[1]] and d[2] ~= "" then parts[#parts + 1] = d[2] .. " hide" end
		end
	end
	-- the action bars go while in a vehicle, when the vehicle bar is set to do so
	if bar.isAction and SB.VehicleHides and SB.VehicleHides() then
		parts[#parts + 1] = "[vehicleui] hide"
		-- (turned into something, or in charge of another, without a vehicle's own bar: what you can do then is on bar 1,
		-- which turns to that page, and the game shows no other bar for it. So bar 1 stays; the others are of no use)
		if bar.id ~= 1 then parts[#parts + 1] = "[bonusbar:5] hide" end
	end
	if #parts == 0 and not bar.visBase then
		UnregisterStateDriver(bar, "visibility")
		bar:Show()
		return
	end
	parts[#parts + 1] = bar.visBase or "show"
	RegisterStateDriver(bar, "visibility", table.concat(parts, "; "))
end

-- a Diablo part's bar (Modules.lua): its settings are the module's own
function SB.RegisterModuleBar(bar, id, label)
	bar.id, bar.label = id, label
	bar.cfg = bar.config
	-- show / hide rules for the Diablo parts that are always on screen (not the target bar, which comes and goes)
	bar.visOK = id ~= "DiabloNPC"
	for _, m in pairs(SB.BT.modules) do
		if m.db and (m.db.profile == bar.config) then bar.module = m end
		-- the orbs: one module, a bar (and settings) for each orb
		if type(m.barDB) == "table" then
			for _, d in pairs(m.barDB) do if d.profile == bar.config then bar.module = m end end
		end
	end
	bar.module = bar.module or { IsEnabled = function() return true end, ToggleModule = function() end }
	SB.bars[id] = bar
	tinsert(SB.order, bar)
	SB.MakeMover(bar)
end

function SB.Register(bar, id, label)
	bar.id, bar.label = id, label
	bar.cfg = SB.Config(id)
	SB.bars[id] = bar
	tinsert(SB.order, bar)
	SB.MakeMover(bar)
	SB.Place(bar)
end

-- ------------------------------------------------------------------------------------------------
-- fading: out of combat a bar with a fade below 100% is drawn see-through, until the mouse comes over it
-- ------------------------------------------------------------------------------------------------
local inCombat = false
function SB.Fade(bar)
	local fade = bar.cfg.fade or 1
	local a = 1
	if fade < 1 and not inCombat and not unlocked and not bar.hover then a = fade end
	-- the bar's own opacity on top of that
	bar:SetAlpha(a * (bar.cfg.alpha or 1))
end

local fader = CreateFrame("Frame")
fader.t = 0
fader:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if self.t < 0.15 then return end
	self.t = 0
	for _, bar in ipairs(SB.order) do
		if (bar.cfg.fade or 1) < 1 then
			local over = bar:IsVisible() and MouseIsOver(bar) and true or false
			if over ~= (bar.hover or false) then
				bar.hover = over
				SB.Fade(bar)
			end
		end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- things that cannot be done in combat wait for it to end
-- ------------------------------------------------------------------------------------------------
local later = {}
function SB.Later(obj, method)
	later[#later + 1] = { obj, method }
end

local again   -- the bars were unlocked when the fight started, and are to be unlocked again after it
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
		-- (the bars themselves cannot be moved in a fight, whatever is chosen)
		if unlocked then again = SB.DB().combatLock == false SB.Lock() end
		if SB.CombatDrag then SB.CombatDrag() end
		for _, bar in ipairs(SB.order) do SB.Fade(bar) end
	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
		local list = later
		later = {}
		for _, job in ipairs(list) do
			local obj, method = job[1], job[2]
			if method == "Place" then SB.Place(obj)
			elseif method == "Apply" then SB.Apply(obj)
			elseif method == "Visibility" then SB.Visibility(obj)
			elseif type(obj[method]) == "function" then obj[method](obj) end
		end
		for _, bar in ipairs(SB.order) do SB.Fade(bar) end
		if again then again = nil SB.Unlock() end
	elseif event == "PLAYER_LOGIN" and SB.gameUI then
		SB.Print("off: the game's own interface is in use (the \"Blizzard Default\" setup). /sbars switches ShaggyBars and the other Shaggy addons back on.")
	elseif event == "PLAYER_LOGIN" and SB.off then
		SB.Print("Bartender4 is on, so ShaggyBars stays off. Switch Bartender4 off in Shaggy_Hub (/shub) to use ShaggyBars.")
	end
end)

-- ------------------------------------------------------------------------------------------------
-- the spark: a glow where the filled part of a bar ends (target, name plates, heal frames)
-- ------------------------------------------------------------------------------------------------
-- The picture is faint (about half strength at its middle), so it is laid on twice.
function SB.AddSpark(s)
	s.sparks = {}
	for i = 1, 2 do
		local t = s:CreateTexture(nil, "OVERLAY")
		t:SetTexture([[Interface\AddOns\ShaggyBars\media\statusbars\DiabolicUI_StatusBar_128x128_Spark_Warcraft]])
		t:SetBlendMode("ADD")
		t:Hide()
		s.sparks[i] = t
	end
end
-- v of m is filled. None on a full or an empty bar; near an end it is cut off there, so it never sticks out
function SB.SetSpark(s, v, m)
	if not s.sparks then return end
	local w, h = s:GetWidth() or 0, s:GetHeight() or 0
	local at = m and m > 0 and v and v > 0 and v < m and w > 0 and h > 0 and w * v / m or nil
	if at == s.sparkAt and w == s.sparkW and h == s.sparkH then return end
	s.sparkAt, s.sparkW, s.sparkH = at, w, h
	local a, b = s.sparks[1], s.sparks[2]
	if not at then a:Hide() b:Hide() return end
	local half = math.max(4, h * 0.6)      -- how far the glow reaches to either side
	local left, right = math.max(0, at - half), math.min(w, at + half)
	for i = 1, 2 do
		local t = s.sparks[i]
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", s, "TOPLEFT", left, 0)
		t:SetPoint("BOTTOMRIGHT", s, "BOTTOMLEFT", right, 0)
		-- (the glow is the middle 32 of the picture's 128 dots)
		t:SetTexCoord((64 + (left - at) / half * 16) / 128, (64 + (right - at) / half * 16) / 128, 0, 1)
		t:Show()
	end
end

-- ------------------------------------------------------------------------------------------------
-- lock / unlock
-- ------------------------------------------------------------------------------------------------
function SB.Unlock()
	if SB.off then return end
	if InCombatLockdown() then SB.Print("not in combat.") return end
	unlocked = true
	for _, bar in ipairs(SB.order) do
		-- (a part can keep its mover away while it is not in use: the heal frames' raid groups)
		if bar.NoMover and bar:NoMover() then bar.mover:Hide() else bar.mover:Show() end
		SB.UpdateMover(bar)
		if bar.Unlocked then bar:Unlocked(true) end
		SB.Fade(bar)
	end
	SB.Print("bars unlocked: drag them, /sbars lock when done.")
end

-- movers that come and go with a setting are looked at again
function SB.RefreshMovers()
	if not unlocked then return end
	for _, bar in ipairs(SB.order) do
		if bar.NoMover then
			if bar:NoMover() then bar.mover:Hide() else bar.mover:Show() end
		end
	end
end

function SB.Lock()
	unlocked = false
	for _, bar in ipairs(SB.order) do
		bar.mover:Hide()
		if bar.Unlocked then bar:Unlocked(false) end
		SB.Fade(bar)
	end
end

function SB.ToggleLock()
	if unlocked then SB.Lock() SB.Print("bars locked.") else SB.Unlock() end
end

-- ShaggyHub's "Open", and /sbars: the settings window
-- with the "Blizzard Default" setup ShaggyBars is off: asked for, it offers to come back as it was before
StaticPopupDialogs["SHAGGYBARS_BACK"] = {
	text = "ShaggyBars is off: the game's own interface is in use (the \"Blizzard Default\" setup).\n\nSwitch ShaggyBars back on, as it was set up before, with the other Shaggy addons that were switched off with it? The interface is loaded again.",
	button1 = YES or "Yes", button2 = NO or "No",
	OnAccept = function()
		if InCombatLockdown() then SB.Print("not while you are fighting.") return end
		local c = SB.Char()
		c.gameUI = nil
		-- (the Shaggy addons that were switched off with it come back too)
		if type(c.gameOff) == "table" and EnableAddOn then
			for _, name in ipairs(c.gameOff) do EnableAddOn(name) end
		end
		c.gameOff = nil
		ReloadUI()
	end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
function ShaggyBars_Toggle()
	if SB.gameUI then StaticPopup_Show("SHAGGYBARS_BACK") return end
	if SB.off then SB.Print("off while Bartender4 is on (switch it off in Shaggy_Hub).") return end
	if SB.OpenOptions then SB.OpenOptions() else SB.ToggleLock() end
end

SLASH_SHAGGYBARS1 = "/sbars"
SLASH_SHAGGYBARS2 = "/shaggybars"
SlashCmdList["SHAGGYBARS"] = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if SB.gameUI then StaticPopup_Show("SHAGGYBARS_BACK") return end
	if SB.off then SB.Print("off while Bartender4 is on (switch it off in Shaggy_Hub).") return end
	if msg == "lock" then SB.Lock() SB.Print("bars locked.")
	elseif msg == "unlock" or msg == "move" then SB.Unlock()
	elseif msg == "bind" or msg == "kb" then if SB.BindMode then SB.BindMode() end
	elseif msg == "cd" then
		local db = SB.DB()
		db.cooldownText = not db.cooldownText
		SB.Print("cooldown numbers " .. (db.cooldownText and "on" or "off") .. ".")
		if SB.RefreshAll then SB.RefreshAll() end
	elseif msg == "macro" then
		local db = SB.DB()
		db.macroText = not db.macroText
		SB.Print("macro names " .. (db.macroText and "on" or "off") .. ".")
		if SB.RefreshAll then SB.RefreshAll() end
	elseif msg == "import" then
		if InCombatLockdown() then SB.Print("not in combat.") return end
		SB.Char().imported = nil
		if SB.Import and SB.Import(true) then ReloadUI() else SB.Print("no Bartender4 layout found for this character.") end
	elseif msg == "reset" then
		if InCombatLockdown() then SB.Print("not in combat.") return end
		ShaggyBarsCharDB = { imported = true }
		ReloadUI()
	elseif msg == "" or msg == "config" or msg == "options" then ShaggyBars_Toggle()
	elseif msg == "setup" then if SB.SetupOpen then SB.SetupOpen() end
	elseif msg == "damage" or msg == "meter" or msg == "dps" then if SB.MeterToggle then SB.MeterToggle() end
	elseif msg == "toggle" then SB.ToggleLock()
	else
		SB.Print("/sbars: settings.  /sbars setup: the guide.  /sbars unlock, /sbars lock: move the bars.  /sbars bind: key binding mode.  /sbars cd: cooldown numbers on/off.")
		SB.Print("/sbars macro: macro names on/off.  /sbars import: take Bartender4's layout again.  /sbars reset: default layout.")
	end
end
