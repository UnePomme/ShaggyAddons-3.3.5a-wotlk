--[[
	ShaggyBars: the ten action bars and their buttons.

	Bars are numbered as in Bartender4, by the game's action slots they show:
	  bar 1: slots 1-12, and it changes page with stance, stealth, shadowform, possess and vehicles (as the game's
	         main bar does), and with the page keys (Shift+1..6 by default)
	  bar 2: 13-24   bar 3: 25-36 (the game's right bar)   bar 4: 37-48 (right bar 2)
	  bar 5: 49-60 (bottom right)   bar 6: 61-72 (bottom left)   bars 7-10: 73-120 (the stance pages)
	The game's own keys for its bars (Action Button 1, Bottom Left Action Button 1, ...) press the matching
	ShaggyBars buttons, so nothing has to be bound again. Other keys: /sbars bind, then point at a button
	and press a key (Esc leaves, Backspace clears the button's keys).

	Extras: cooldown numbers on the buttons (off when OmniCC is loaded, /sbars cd), range and power colouring of
	the icon, and the button you press lights up for a moment.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor = math.floor

local BUTTON = 36
-- page of bar 1: vehicle and possess first, then the page keys, then the stance / stealth pages
local PAGING = "[vehicleui] 11; [bonusbar:5] 11; [bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; "
	.. "[bonusbar:1] 7; [bonusbar:2] 8; [bonusbar:3] 9; [bonusbar:4] 10; 1"

-- defaults, close to the game's own layout
local d = SB.defaults
d[1] = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = -2, y = 42, perRow = 12, padding = 2, buttons = 12 }
d[2] = { enabled = false, p = "BOTTOM", rp = "BOTTOM", x = -2, y = 162, perRow = 12, padding = 2, buttons = 12 }
d[3] = { enabled = true, p = "RIGHT", rp = "RIGHT", x = -6, y = 60, perRow = 1, padding = 2, buttons = 12 }
d[4] = { enabled = true, p = "RIGHT", rp = "RIGHT", x = -46, y = 60, perRow = 1, padding = 2, buttons = 12 }
d[5] = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = -2, y = 122, perRow = 12, padding = 2, buttons = 12 }
d[6] = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = -2, y = 82, perRow = 12, padding = 2, buttons = 12 }
-- the vehicle bar (the game's own, made movable); hideBars puts the action bars away while you are in one
d.vehicle = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = 0, y = 0, scale = 1, hideBars = true }
for i = 7, 10 do d[i] = { enabled = false, p = "CENTER", rp = "CENTER", x = 0, y = -40 * (i - 6), perRow = 12, padding = 2, buttons = 12 } end

local buttons = {}      -- every action button
local Keys
local bySlot = {}       -- action slot -> buttons showing it now
SB.buttons = buttons

-- ------------------------------------------------------------------------------------------------
-- key text: short ("s-1" for Shift-1, "M4" for mouse button 4, "WU" for wheel up)
-- ------------------------------------------------------------------------------------------------
local function ShortKey(key)
	if not key then return "" end
	key = key:gsub("SHIFT%-", "s-"):gsub("CTRL%-", "c-"):gsub("ALT%-", "a-")
	key = key:gsub("MOUSEWHEELUP", "WU"):gsub("MOUSEWHEELDOWN", "WD"):gsub("MIDDLEMOUSE", "M3"):gsub("BUTTON", "M")
	key = key:gsub("NUMPADPLUS", "N+"):gsub("NUMPADMINUS", "N-"):gsub("NUMPADMULTIPLY", "N*"):gsub("NUMPADDIVIDE", "N/")
	key = key:gsub("NUMPAD", "N"):gsub("SPACE", "Sp"):gsub("PAGEUP", "PU"):gsub("PAGEDOWN", "PD"):gsub("INSERT", "Ins")
	key = key:gsub("DELETE", "Del"):gsub("HOME", "Hm"):gsub("END", "End"):gsub("BACKSPACE", "BS"):gsub("CAPSLOCK", "Caps")
	return key
end
SB.ShortKey = ShortKey

-- the game's own commands for its bars, and the ShaggyBars button each one presses
local COMMANDS = {}
for i = 1, 12 do
	COMMANDS["ACTIONBUTTON" .. i] = i
	COMMANDS["MULTIACTIONBAR1BUTTON" .. i] = 60 + i -- bottom left: slots 61-72
	COMMANDS["MULTIACTIONBAR2BUTTON" .. i] = 48 + i -- bottom right: 49-60
	COMMANDS["MULTIACTIONBAR3BUTTON" .. i] = 24 + i -- right: 25-36
	COMMANDS["MULTIACTIONBAR4BUTTON" .. i] = 36 + i -- right 2: 37-48
end
local COMMAND_OF = {}
for cmd, n in pairs(COMMANDS) do COMMAND_OF[n] = cmd end

Keys = function(b)
	local keys = {}
	for _, k in ipairs({ GetBindingKey("CLICK " .. b:GetName() .. ":LeftButton") }) do keys[#keys + 1] = k end
	local cmd = COMMAND_OF[b.index]
	if cmd and b.bar.cfg.enabled ~= false then
		for _, k in ipairs({ GetBindingKey(cmd) }) do keys[#keys + 1] = k end
	end
	return keys
end
SB.Keys = Keys

-- ------------------------------------------------------------------------------------------------
-- one button
-- ------------------------------------------------------------------------------------------------
local gridShown = false

local function UpdateHotkey(b)
	local key = Keys(b)[1]
	if key and SB.DB().hotkeyText then
		b.hotkey:SetText(ShortKey(key))
		b.hotkey:Show()
	else
		b.hotkey:SetText(RANGE_INDICATOR or "")
		b.hotkey:Hide()
	end
end

local function UpdateUsable(b)
	local a = b.action
	local usable, noMana = IsUsableAction(a)
	local r, g, bl = 1, 1, 1
	if b.outOfRange then r, g, bl = 0.8, 0.15, 0.15
	elseif usable then r, g, bl = 1, 1, 1
	elseif noMana then r, g, bl = 0.45, 0.45, 1
	else r, g, bl = 0.4, 0.4, 0.4 end
	b.icon:SetVertexColor(r, g, bl)
	b.normal:SetVertexColor(1, 1, 1)
end

-- cooldown numbers: one ticker for all of them
local cooling = {}
local function CooldownText(b, start, duration, enable)
	if not b.cdText then
		b.cdText = b.cooldown:CreateFontString(nil, "OVERLAY")
		b.cdText:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
		b.cdText:SetPoint("CENTER", 0, 1)
	end
	if SB.DB().cooldownText and not SB.omnicc and not (SB.CDActive and SB.CDActive()) and enable == 1 and start > 0 and duration > 2.5 then
		b.cdEnd = (SB.RealStart and SB.RealStart(start) or start) + duration
		cooling[b] = true
	else
		cooling[b] = nil
		b.cdText:SetText("")
		b.cdKey = nil
	end
end

local cdTicker = CreateFrame("Frame")
cdTicker.t = 0
cdTicker:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if self.t < 0.1 then return end
	self.t = 0
	local now = GetTime()
	for b in pairs(cooling) do
		local left = b.cdEnd - now
		-- (the words are made anew only when what they say has changed)
		local key
		if left <= 0 then key = nil
		elseif left >= 3600 then key = 3e6 + floor(left / 3600 + 0.5)
		elseif left >= 60 then key = 2e6 + floor(left / 60 + 0.5)
		elseif left >= 5 then key = 1e6 + floor(left + 0.5)
		else key = floor(left * 10 + 0.5) end
		if left <= 0 then
			cooling[b] = nil
			b.cdText:SetText("")
			b.cdKey = nil
		elseif key == b.cdKey then
		elseif left >= 3600 then b.cdKey = key b.cdText:SetText(floor(left / 3600 + 0.5) .. "h") b.cdText:SetTextColor(0.7, 0.7, 0.7)
		elseif left >= 60 then b.cdKey = key b.cdText:SetText(floor(left / 60 + 0.5) .. "m") b.cdText:SetTextColor(1, 1, 1)
		elseif left >= 5 then b.cdKey = key b.cdText:SetText(floor(left + 0.5)) b.cdText:SetTextColor(1, 0.9, 0.3)
		else b.cdKey = key b.cdText:SetText(string.format("%.1f", left)) b.cdText:SetTextColor(1, 0.25, 0.2) end
	end
end)

local function UpdateCooldown(b)
	local start, duration, enable = GetActionCooldown(b.action)
	CooldownFrame_SetTimer(b.cooldown, start, duration, enable)
	CooldownText(b, start or 0, duration or 0, enable)
end

local function UpdateState(b)
	local a = b.action
	b:SetChecked((IsCurrentAction(a) or IsAutoRepeatAction(a)) and 1 or 0)
end

local function UpdateCount(b)
	local a = b.action
	if IsConsumableAction(a) or IsStackableAction(a) then
		local n = GetActionCount(a)
		b.count:SetText(n > 9999 and "*" or n)
	else
		b.count:SetText("")
	end
end

local function Update(b)
	local a = b.action
	if not a then return end
	if HasAction(a) then
		b.icon:SetTexture(GetActionTexture(a))
		b.icon:Show()
		b:SetNormalTexture([[Interface\Buttons\UI-Quickslot2]])
		b.cooldown:Show()
		UpdateUsable(b)
		UpdateCooldown(b)
		UpdateState(b)
		UpdateCount(b)
		if IsEquippedAction(a) then
			b.border:SetVertexColor(0, 1, 0, 0.35)
			b.border:Show()
		else
			b.border:Hide()
		end
		if not IsConsumableAction(a) and not IsStackableAction(a) and SB.DB().macroText then
			b.name:SetText(GetActionText(a) or "")
		else
			b.name:SetText("")
		end
		b.hasRange = ActionHasRange(a)
		b:SetAlpha(1)
	else
		b.icon:Hide()
		b.cooldown:Hide()
		cooling[b] = nil
		if b.cdText then b.cdText:SetText("") b.cdKey = nil end
		b:SetNormalTexture([[Interface\Buttons\UI-Quickslot]])
		b.border:Hide()
		b.name:SetText("")
		b.count:SetText("")
		b:SetChecked(0)
		b.hasRange = false
		-- empty slots show while something is being dragged (or the bar is unlocked or set to show them)
		b:SetAlpha((gridShown or b.bar.cfg.showgrid or SB.Unlocked()) and 1 or 0)
	end
	b.outOfRange = false
	UpdateHotkey(b)
end
SB.UpdateButton = Update

-- the slot a button shows changed (paging): keep the slot -> buttons index up to date
local function SetAction(b, a)
	if b.action == a then return end
	if b.action and bySlot[b.action] then bySlot[b.action][b] = nil end
	b.action = a
	if a then
		bySlot[a] = bySlot[a] or {}
		bySlot[a][b] = true
	end
	Update(b)
end

local function OnEnter(self)
	if SB.binding then SB.BindTarget(self) return end
	if GetCVar("UberTooltips") == "1" then GameTooltip_SetDefaultAnchor(GameTooltip, self)
	else GameTooltip:SetOwner(self, "ANCHOR_RIGHT") end
	if HasAction(self.action) then
		GameTooltip:SetAction(self.action)
		GameTooltip:Show()
	end
end

-- In a fight only the game's secure code may lift and drop spells, so these two run before the button's own scripts
-- and do it there. Attributes of the bar: "combatdrag" = allowed in a fight, "draglock" = the game's "Lock ActionBars".
-- returning nothing: go on with the button's own script; false: do nothing
local DRAG = [[
	if not PlayerInCombat() then return end
	if not owner:GetAttribute("combatdrag") then return false end
	if owner:GetAttribute("draglock") and not IsModifiedClick("PICKUPACTION") then return false end
	return "action", self:GetAttribute("action")
]]
local DROP = [[
	if not PlayerInCombat() then return end
	if not kind or not owner:GetAttribute("combatdrag") then return false end
	return "action", self:GetAttribute("action")
]]
-- (also called as a fight starts, which is the last moment it can be set)
-- The keys of whole bars go over to other bars, button for button. moves: { [the bar that gets them] = the bar that
-- has them now }, each bar in it once on either side. Every key a button answers to is taken (its own, and the game's
-- key for that place on its bars) and bound to the button that gets it; the keys are saved as the game saves them.
-- game: for the game's own bars, which take ShaggyBars' place: each key is bound to the game's command for the place
-- it goes to (also on a bar that stays where it is, whose keys may be ShaggyBars' own).
-- Returns how many keys went over.
function SB.MoveKeys(moves, game)
	if InCombatLockdown() then return 0 end
	local take, n = {}, 0
	for to, from in pairs(moves) do
		local a, b = SB.bars[from], SB.bars[to]
		if a and b and (a ~= b or game) then
			for i = 1, 12 do
				if a.buttons[i] and b.buttons[i] then
					take[#take + 1] = { keys = Keys(a.buttons[i]), to = b.buttons[i]:GetName(), command = game and COMMAND_OF[(to - 1) * 12 + i] or nil }
				end
			end
		end
	end
	-- (all of them off first: a key may be on its way from one bar while another is on its way to it)
	for _, t in ipairs(take) do
		for _, key in ipairs(t.keys) do SetBinding(key) end
	end
	for _, t in ipairs(take) do
		for _, key in ipairs(t.keys) do
			local ok
			if t.command then ok = SetBinding(key, t.command) else ok = SetBindingClick(key, t.to, "LeftButton") end
			if ok then n = n + 1 end
		end
	end
	if n > 0 and SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
	return n
end

function SB.CombatDrag()
	if InCombatLockdown() then return end
	local on = SB.DB().combatLock == false
	for _, bar in ipairs(SB.order) do
		if bar.isAction then
			bar:SetAttribute("combatdrag", on)
			bar:SetAttribute("draglock", LOCK_ACTIONBAR == "1")
		end
	end
end

local function CreateButton(bar, index, i)
	local name = "ShaggyBarsButton" .. index
	local b = CreateFrame("CheckButton", name, bar, "SecureActionButtonTemplate, ActionButtonTemplate")
	b.index, b.bar = index, bar
	b.icon = _G[name .. "Icon"]
	b.count = _G[name .. "Count"]
	b.hotkey = _G[name .. "HotKey"]
	b.name = _G[name .. "Name"]
	b.border = _G[name .. "Border"]
	b.flash = _G[name .. "Flash"]
	b.cooldown = _G[name .. "Cooldown"]
	b.normal = b:GetNormalTexture()
	b:SetAttribute("type", "action")
	b:SetAttribute("index", i)
	b:SetAttribute("action", index)
	b:SetAttribute("checkselfcast", true)
	b:SetAttribute("checkfocuscast", true)
	b:SetAttribute("useparent-unit", true)
	b:RegisterForClicks("AnyUp")
	b:RegisterForDrag("LeftButton", "RightButton")
	-- bar 1 turns its pages here, in the game's secure code (works in combat)
	b:SetAttribute("_childupdate-page", [[
		local page = tonumber(message) or 1
		self:SetAttribute("action", (page - 1) * 12 + self:GetAttribute("index"))
	]])
	b:SetScript("OnAttributeChanged", function(self, attr, value)
		if attr == "action" then SetAction(self, tonumber(value)) end
	end)
	b:SetScript("OnDragStart", function(self)
		if not InCombatLockdown() and (LOCK_ACTIONBAR ~= "1" or IsModifiedClick("PICKUPACTION")) then
			PickupAction(self.action)
			Update(self)
		end
	end)
	b:SetScript("OnReceiveDrag", function(self)
		if not InCombatLockdown() then
			PlaceAction(self.action)
			Update(self)
		end
	end)
	SecureHandlerWrapScript(b, "OnDragStart", bar, DRAG)
	SecureHandlerWrapScript(b, "OnReceiveDrag", bar, DROP)
	b:SetScript("OnEnter", OnEnter)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:HookScript("PostClick", function(self) UpdateState(self) end)
	buttons[#buttons + 1] = b
	SetAction(b, index)
	return b
end

-- ------------------------------------------------------------------------------------------------
-- a bar of action buttons
-- ------------------------------------------------------------------------------------------------
local function Layout(bar)
	if InCombatLockdown() then SB.Later(bar, "Layout") return end
	local cfg = bar.cfg
	local n = math.max(1, math.min(12, cfg.buttons or 12))
	local perRow = math.max(1, math.min(n, cfg.perRow or 12))
	local pad = cfg.padding or 2
	for i, b in ipairs(bar.buttons) do
		if i <= n then
			local col, row = (i - 1) % perRow, floor((i - 1) / perRow)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", bar, "TOPLEFT", col * (BUTTON + pad), -row * (BUTTON + pad))
			b:Show()
		else
			b:Hide()
		end
	end
	local rows = math.ceil(n / perRow)
	bar:SetWidth(perRow * BUTTON + (perRow - 1) * pad)
	bar:SetHeight(rows * BUTTON + (rows - 1) * pad)
	bar.perRowMax = n
end

local function CreateBar(id)
	local bar = CreateFrame("Frame", "ShaggyBarsBar" .. id, UIParent, "SecureHandlerStateTemplate")
	bar:SetWidth(BUTTON) bar:SetHeight(BUTTON)
	bar:SetClampedToScreen(true)
	SB.Register(bar, id, "Action bar " .. id)
	bar.canDisable = true
	bar.visOK = true
	bar.isAction = true
	bar:SetAttribute("combatdrag", SB.DB().combatLock == false)   -- (a /reload in a fight)
	bar.Layout = Layout
	bar.buttons = {}
	for i = 1, 12 do bar.buttons[i] = CreateButton(bar, (id - 1) * 12 + i, i) end
	if id == 1 then
		bar:SetAttribute("_onstate-page", [[
			self:SetAttribute("page", newstate)
			control:ChildUpdate("page", newstate)
		]])
		RegisterStateDriver(bar, "page", PAGING)
	end
	bar.Unlocked = function(self, on) for _, b in ipairs(self.buttons) do Update(b) end end
	Layout(bar)
	SB.Apply(bar)
	return bar
end

-- ------------------------------------------------------------------------------------------------
-- the vehicle bar: the game's own (its art, the vehicle's buttons, the way out), made a bar of ours so that it can
-- be moved and sized. The game puts its bar back at the bottom of the screen whenever you board; each time it does,
-- the bar is put back on ours. (In a fight the game does not let an addon move it: it is moved when the fight ends.)
-- ------------------------------------------------------------------------------------------------
local vehicleBar

local function VehicleHold()
	local bar, game = vehicleBar, rawget(_G, "VehicleMenuBar")
	if not bar or not game or bar.cfg.enabled == false then return end
	if InCombatLockdown() then
		if not bar.holdWaits then bar.holdWaits = true SB.Later(bar, "Hold") end
		return
	end
	bar.holdWaits = nil
	bar.holding = true
	if game:GetParent() ~= bar then game:SetParent(bar) end
	game:ClearAllPoints()
	game:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
	bar.holding = nil
end

-- do the action bars go while in a vehicle? (asked by SB.Visibility for each of them)
function SB.VehicleHides()
	return vehicleBar and vehicleBar.cfg.enabled ~= false and vehicleBar.cfg.hideBars and true or false
end

local function AllVisibility()
	for id = 1, 10 do
		local bar = SB.bars[id]
		if bar then SB.Visibility(bar) end
	end
end

local function CreateVehicleBar()
	local bar = CreateFrame("Frame", "ShaggyBarsVehicleBar", UIParent)
	bar:SetWidth(970) bar:SetHeight(90)
	bar:SetClampedToScreen(true)
	vehicleBar = bar
	SB.Register(bar, "vehicle", "Vehicle bar")
	-- settings left by the first vehicle bar (a row of buttons of our own): start again where the game has its bar
	if bar.cfg.perRow or bar.cfg.padding then
		local c = bar.cfg
		c.perRow, c.padding = nil, nil
		c.p, c.rp, c.x, c.y, c.scale = "BOTTOM", "BOTTOM", 0, 0, 1
		SB.Place(bar)
	end
	bar.canDisable = true
	bar.Hold = VehicleHold
	local game = rawget(_G, "VehicleMenuBar")
	if game then
		hooksecurefunc(game, "SetPoint", function() if not bar.holding then VehicleHold() end end)
	end
	bar.Enable = function(self) self:Show() VehicleHold() AllVisibility() end
	bar.Disable = function(self)
		-- the game's bar goes back to where the game keeps it
		local g = rawget(_G, "VehicleMenuBar")
		if g and g:GetParent() == self then
			g:SetParent(UIParent)
			g:ClearAllPoints()
			g:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
		end
		self:Hide()
		AllVisibility()
	end
	bar.ExtraOptions = function(self, w)
		w.Text("The game's vehicle bar: its art, the vehicle's buttons and the way out. Unlock the bars to move or size it.", "|cffaaaaaa")
		w.Check("Hide the action bars while in a vehicle", function() return self.cfg.hideBars end, function(v)
			self.cfg.hideBars = v and true or false
			AllVisibility()
		end, "The ten action bars go away while you are in a vehicle and come back when you leave it. Turned into something else, bar 1 stays and shows what you can do.")
	end
	SB.Apply(bar)
	return bar
end

-- ------------------------------------------------------------------------------------------------
-- keys: the game's own bar keys press ShaggyBars buttons (override bindings, set out of combat)
-- ------------------------------------------------------------------------------------------------
local owner = CreateFrame("Frame")
local function Overrides()
	if InCombatLockdown() then SB.Later(owner, "Overrides") return end
	ClearOverrideBindings(owner)
	for cmd, n in pairs(COMMANDS) do
		local b = _G["ShaggyBarsButton" .. n]
		if b and b.bar.cfg.enabled ~= false then
			for _, key in ipairs({ GetBindingKey(cmd) }) do
				SetOverrideBindingClick(owner, false, key, b:GetName(), "LeftButton")
			end
		end
	end
end
owner.Overrides = Overrides
SB.Overrides = Overrides

-- key binding mode: point at a button and press a key
local binder = CreateFrame("Button", nil, UIParent)
binder:SetFrameStrata("TOOLTIP")
binder:EnableKeyboard(false)
binder:EnableMouse(true)
binder:EnableMouseWheel(true)
binder:RegisterForClicks("AnyUp")
binder:Hide()
local hl = binder:CreateTexture(nil, "OVERLAY")
hl:SetAllPoints()
hl:SetTexture(0.3, 0.6, 1, 0.35)

local function BindTip(b)
	GameTooltip:SetOwner(binder, "ANCHOR_RIGHT")
	GameTooltip:SetText("Bind: button " .. b.index)
	local keys = Keys(b)
	GameTooltip:AddLine(#keys > 0 and table.concat(keys, ", ") or "no key", 1, 1, 1)
	GameTooltip:AddLine("Press a key to bind it. Backspace: clear this button's keys. Esc: done.", 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

function SB.BindTarget(b)
	binder.target = b
	binder:ClearAllPoints()
	binder:SetAllPoints(b)
	binder:Show()
	BindTip(b)
end

local function Bind(key)
	local b = binder.target
	if not b or InCombatLockdown() then return end
	if key == "ESCAPE" then SB.BindMode() return end
	if key == "BACKSPACE" or key == "DELETE" then
		for _, k in ipairs({ GetBindingKey("CLICK " .. b:GetName() .. ":LeftButton") }) do SetBinding(k) end
		local cmd = COMMAND_OF[b.index]
		if cmd then for _, k in ipairs({ GetBindingKey(cmd) }) do SetBinding(k) end end
	else
		if key:find("SHIFT") or key:find("CTRL") or key:find("ALT") then return end -- the modifier alone
		local full = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
		local was = GetBindingAction(full)
		SetBinding(full, "CLICK " .. b:GetName() .. ":LeftButton")
		if was and was ~= "" and not was:find(b:GetName(), 1, true) then
			SB.Print(full .. " was " .. (GetBindingText(was, "BINDING_NAME_") or was) .. "; now button " .. b.index .. ".")
		end
	end
	SaveBindings(GetCurrentBindingSet())
	BindTip(b)
end

binder:SetScript("OnKeyDown", function(self, key) Bind(key) end)
binder:SetScript("OnMouseWheel", function(self, delta) Bind(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
binder:SetScript("OnClick", function(self, button)
	if button == "LeftButton" or button == "RightButton" then return end
	Bind(button == "MiddleButton" and "BUTTON3" or button:upper())
end)
binder:SetScript("OnLeave", function(self) self:Hide() GameTooltip:Hide() end)

function SB.BindMode()
	if InCombatLockdown() then SB.Print("not in combat.") return end
	SB.binding = not SB.binding
	binder:EnableKeyboard(SB.binding)
	if not SB.binding then binder:Hide() GameTooltip:Hide() end
	SB.Print(SB.binding and "key binding: point at a button and press a key (Esc when done)." or "key binding done.")
end

-- ------------------------------------------------------------------------------------------------
-- the pressed button lights up for a moment
-- ------------------------------------------------------------------------------------------------
local lit = {}          -- the buttons lit up now
local function Pressed(b)
	if not b.press then
		b.press = b:CreateTexture(nil, "OVERLAY")
		b.press:SetAllPoints(b.icon)
		b.press:SetTexture([[Interface\Buttons\ButtonHilight-Square]])
		b.press:SetBlendMode("ADD")
		b.press:Hide()
	end
	b.press:Show()
	b.pressUntil = GetTime() + 0.18
	lit[b] = true
end

-- ------------------------------------------------------------------------------------------------
-- events
-- ------------------------------------------------------------------------------------------------
function SB.RefreshAll()
	for _, b in ipairs(buttons) do Update(b) end
end

local function ForSlot(slot, fn)
	local set = bySlot[slot]
	if set then for b in pairs(set) do fn(b) end end
end

local todo = {}         -- what to look at again on every button: cool, usable, state, count
local function Again(what) todo[what], todo.any = true, true end
local range = CreateFrame("Frame")
range.t = 0
range:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if next(lit) then
		local now = GetTime()
		for b in pairs(lit) do
			if now > b.pressUntil then b.press:Hide() b.pressUntil = nil lit[b] = nil end
		end
	end
	-- (the game says the same thing many times over in one frame: it is done once, before the frame is drawn)
	if todo.any then
		local cool, usable, state, count = todo.cool, todo.usable, todo.state, todo.count
		wipe(todo)
		for _, b in ipairs(buttons) do
			if HasAction(b.action) then
				if cool then UpdateCooldown(b) end
				if usable then UpdateUsable(b) end
				if state then UpdateState(b) end
				if count then UpdateCount(b) end
			end
		end
	end
	if self.t < 0.2 then return end
	self.t = 0
	if not SB.DB().rangeColor then return end
	for _, b in ipairs(buttons) do
		if b.hasRange and b:IsVisible() then
			local out = IsActionInRange(b.action) == 0
			if out ~= b.outOfRange then
				b.outOfRange = out
				UpdateUsable(b)
			end
		end
	end
end)

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_UPDATE_STATE", "ACTIONBAR_UPDATE_USABLE",
	"ACTIONBAR_UPDATE_COOLDOWN", "ACTIONBAR_SHOWGRID", "ACTIONBAR_HIDEGRID", "UPDATE_BINDINGS", "SPELL_UPDATE_USABLE",
	"PLAYER_TARGET_CHANGED", "UNIT_INVENTORY_CHANGED", "BAG_UPDATE", "UPDATE_SHAPESHIFT_FORM", "START_AUTOREPEAT_SPELL",
	"STOP_AUTOREPEAT_SPELL", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT",
	"UPDATE_MACROS", "UPDATE_BONUS_ACTIONBAR", "COMPANION_UPDATE", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "PLAYER_REGEN_ENABLED" }) do
	ev:RegisterEvent(e)
end
ev:SetScript("OnEvent", function(self, event, arg1)
	if event == "ACTIONBAR_SLOT_CHANGED" then
		if arg1 == 0 then SB.RefreshAll() else ForSlot(arg1, Update) end
	elseif event == "ACTIONBAR_UPDATE_COOLDOWN" then
		Again("cool")
	elseif event == "ACTIONBAR_UPDATE_USABLE" or event == "SPELL_UPDATE_USABLE" then
		Again("usable")
	elseif event == "ACTIONBAR_UPDATE_STATE" or event == "START_AUTOREPEAT_SPELL" or event == "STOP_AUTOREPEAT_SPELL"
		or event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_CLOSE" or event == "PLAYER_ENTER_COMBAT" or event == "PLAYER_LEAVE_COMBAT"
		or event == "COMPANION_UPDATE" then
		Again("state")
	elseif event == "ACTIONBAR_SHOWGRID" then
		gridShown = true
		SB.RefreshAll()
	elseif event == "ACTIONBAR_HIDEGRID" then
		gridShown = false
		SB.RefreshAll()
	elseif event == "UPDATE_BINDINGS" then
		Overrides()
		for _, b in ipairs(buttons) do UpdateHotkey(b) end
	elseif event == "UNIT_INVENTORY_CHANGED" or event == "BAG_UPDATE" then
		if event == "BAG_UPDATE" or arg1 == "player" then Again("count") end
	elseif event == "PLAYER_TARGET_CHANGED" then
		for _, b in ipairs(buttons) do b.outOfRange = false if HasAction(b.action) then UpdateUsable(b) end end
	elseif event == "PLAYER_REGEN_ENABLED" then
		-- nothing here: Core runs what waited for combat to end
	else
		SB.RefreshAll()
	end
end)

-- light up the button a key pressed (the game calls these for its own bar keys too)
hooksecurefunc("UseAction", function(slot)
	ForSlot(slot, function(b) if b:IsVisible() then Pressed(b) end end)
end)

-- ------------------------------------------------------------------------------------------------
-- build
-- ------------------------------------------------------------------------------------------------
function SB.BuildActionBars()
	SB.omnicc = OmniCC ~= nil or IsAddOnLoaded("OmniCC")
	for id = 1, 10 do CreateBar(id) end
	CreateVehicleBar()
	AllVisibility()
	Overrides()
end
