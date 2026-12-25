--[[
	ShaggyHub: one window for all your addons (new code by Shaggy).

	Every installed addon is listed with its version and what it does: the Shaggy addons first, then the others.
	  - The tick switches it on or off for this character (the game applies that at the next reload;
	    "Reload UI" appears when something changed).
	  - "Open" opens its own window (the same as its slash command).
	  - "All on" / "All off" tick or untick every one at once (ShaggyHub itself always stays on).
	  - "Errors" opens the error log (Errors.lua).
	  - "Speed" measures what the addons cost: memory, processor time, frame rate, stutters (Perf.lua).
	  - "Camera distance": how far the mouse wheel can zoom out (5 to 50; the game comes set to 15).
	  - "Faster loading": the tidying of memory waits until the loading screen is over (on unless unticked).
	  - /shub screen (Screen.lua): move, size and hide the parts of the screen that are not windows.
	  - "Move any window" (Windows.lua): drag a window by its top edge, or Alt-drag it, to give it a place of its own.
	Open it with /shaggyhub (also /shub when the ShaggyAIO pack's hub is not loaded), or from the
	"ShaggyHub" button in the Esc menu.
	It wears the Shaggy look (skin\ShaggySkin.lua).
]]
if ShaggyHub then return end
ShaggyHub = {}
local H = ShaggyHub
local SELF = "ShaggyHub"
local ROWS, ROW_H, WIDTH = 12, 28, 500

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyHub|r: " .. msg) end

-- ------------------------------------------------------------------------------------------------
-- camera distance: how far the mouse wheel can zoom out. The game keeps it as two settings multiplied together
-- (a distance, 15 as it comes, and a factor the game's own options slider moves between 1 and 2), and never
-- lets the camera past 50. Here it is one number: the factor is set to 1 and the distance to what was picked.
-- ------------------------------------------------------------------------------------------------
local ZOOM_MIN, ZOOM_MAX = 5, 50
function H.ZoomGet()
	local d = tonumber(GetCVar("cameraDistanceMax")) or 15
	local f = tonumber(GetCVar("cameraDistanceMaxFactor")) or 1
	return math.max(ZOOM_MIN, math.min(ZOOM_MAX, math.floor(d * f + 0.5)))
end
function H.ZoomSet(v, keep)
	v = math.max(ZOOM_MIN, math.min(ZOOM_MAX, math.floor((tonumber(v) or 15) + 0.5)))
	pcall(SetCVar, "cameraDistanceMaxFactor", 1)
	pcall(SetCVar, "cameraDistanceMax", v)
	if keep ~= false then
		ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
		ShaggyHubDB.zoom = v
	end
	return v
end

-- ------------------------------------------------------------------------------------------------
-- the hook for skins (as in ShaggyAuctions): ShaggyHub.SetSkin(fn) calls fn(kind, object, on) for every
-- "window", "panel", "button" and "text" (text carries .skinSize)
-- ------------------------------------------------------------------------------------------------
local skinList = {}
local function Skinnable(kind, obj, size)
	if kind == "text" then obj.skinSize = size or 14 end
	tinsert(skinList, { kind, obj })
	if H.skin then pcall(H.skin, kind, obj, true) end
	return obj
end

function H.SetSkin(fn)
	if H.skin == fn then return end
	local old = H.skin
	H.skin = fn
	if old then for _, e in ipairs(skinList) do pcall(old, e[1], e[2], false) end end
	if fn then for _, e in ipairs(skinList) do pcall(fn, e[1], e[2], true) end end
end

local PLAIN_WINDOW = { bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } }
local PLAIN_PANEL = { bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }

function H.Plain(kind, f)
	if kind == "window" then
		f:SetBackdrop(PLAIN_WINDOW)
		f:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
		f:SetBackdropBorderColor(1, 1, 1, 1)
	elseif kind == "panel" then
		f:SetBackdrop(PLAIN_PANEL)
		f:SetBackdropColor(0, 0, 0, 0.5)
		f:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
	end
end

local function Button(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return Skinnable("button", b)
end

-- ------------------------------------------------------------------------------------------------
-- the addons
-- ------------------------------------------------------------------------------------------------
local list = {}          -- { index, name, title, version, notes, loaded, enabledNow }
local startState = {}    -- name -> enabled when the game loaded (to tell whether a reload is needed)

local function Clean(title)
	return ((title or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s*v[%d%.]+%s*$", ""))
end

local function Enabled(i)
	local _, _, _, enabled = GetAddOnInfo(i)
	return enabled and true or false
end

local function Build()
	wipe(list)
	for i = 1, GetNumAddOns() do
		local name, title, notes, _, loadable, reason = GetAddOnInfo(i)
		-- the game's own load-on-demand parts (Blizzard_...) are not addons to switch off
		if name and not name:match("^Blizzard_") then
			local t = Clean(title)
			local e = { index = i, name = name, title = t ~= "" and t or name, notes = notes or "",
				version = GetAddOnMetadata(name, "Version") or "", loaded = IsAddOnLoaded(name),
				missing = reason == "MISSING", reason = reason, shaggy = name:match("^!?Shaggy") and true or false,
				deps = { GetAddOnDependencies(i) } }
			if startState[name] == nil then startState[name] = Enabled(i) end
			list[#list + 1] = e
		end
	end
	table.sort(list, function(a, b)
		if (a.name == SELF) ~= (b.name == SELF) then return a.name == SELF end
		if a.shaggy ~= b.shaggy then return a.shaggy end
		return a.title:lower() < b.title:lower()
	end)
	-- a heading above the other addons
	for i, e in ipairs(list) do
		if not e.shaggy then tinsert(list, i, { header = "Other addons" }) break end
	end
end

local function Changed()
	for _, e in ipairs(list) do
		if not e.header and Enabled(e.index) ~= startState[e.name] then return true end
	end
	return false
end

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local frame, rows, scroll

local function Refresh()
	if not frame or not frame:IsShown() then return end
	local offset = FauxScrollFrame_GetOffset(scroll)
	for i = 1, ROWS do
		local r, e = rows[i], list[i + offset]
		r.entry = e
		if e and e.header then
			r.check:Hide() r.open:Hide()
			r.version:SetText("")
			r.title:SetText(e.header)
			r.title:SetTextColor(0.78, 0.61, 0.43)
			r:Show()
		elseif e then
			local on = Enabled(e.index)
			r.check:Show()
			r.check:SetChecked(on)
			if e.name == SELF then r.check:Disable() else r.check:Enable() end
			r.title:SetText(e.title)
			if on then r.title:SetTextColor(1, 0.82, 0) else r.title:SetTextColor(0.5, 0.5, 0.5) end
			r.version:SetText(e.version ~= "" and ("v" .. e.version) or "")
			local toggle = _G[e.name .. "_Toggle"]
			if e.loaded and type(toggle) == "function" and e.name ~= SELF then r.open:Show() else r.open:Hide() end
			r:Show()
		else
			r:Hide()
		end
	end
	FauxScrollFrame_Update(scroll, #list, ROWS, ROW_H)
	if Changed() then
		frame.note:SetText("|cffff8040Changes take effect after a reload.|r")
		frame.reload:Enable()
	else
		local shaggy, other = 0, 0
		for _, e in ipairs(list) do
			if e.shaggy then shaggy = shaggy + 1 elseif not e.header then other = other + 1 end
		end
		frame.note:SetText(shaggy .. " Shaggy addons" .. (other > 0 and (", " .. other .. " other addon" .. (other == 1 and "" or "s")) or "") .. " installed.")
		frame.reload:Disable()
	end
	if frame.windows then frame.windows:SetChecked(H.WindowsOn()) end
	if frame.screen then frame.screen:SetText(H.ScreenUnlocked() and "Lock screen" or "Unlock screen") end
	if frame.errors then
		local n = ShaggyHubErrors and ShaggyHubErrors.Count and ShaggyHubErrors.Count() or 0
		frame.errors:SetText(n > 0 and ("Errors (" .. n .. ")") or "Errors")
	end
end
H.Refresh = Refresh

local function SetAll(on)
	for _, e in ipairs(list) do
		if not e.header and e.name ~= SELF then
			if on then EnableAddOn(e.name) else DisableAddOn(e.name) end
		end
	end
	Refresh()
end

local function Create()
	frame = CreateFrame("Frame", "ShaggyHubFrame", UIParent)
	frame:SetWidth(WIDTH) frame:SetHeight(ROWS * ROW_H + 138 + 44)
	frame:SetPoint("CENTER", 0, 40)
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	H.Plain("window", frame)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	tinsert(UISpecialFrames, "ShaggyHubFrame")

	local title = Skinnable("text", frame:CreateFontString(nil, "ARTWORK", "GameFontNormal"), 20)
	title:SetPoint("TOPLEFT", 14, -12)
	title:SetText("ShaggyHub")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	local box = CreateFrame("Frame", nil, frame)
	box:SetPoint("TOPLEFT", 10, -36)
	box:SetPoint("TOPRIGHT", -10, -36)
	box:SetHeight(ROWS * ROW_H + 10)
	H.Plain("panel", box)

	scroll = CreateFrame("ScrollFrame", "ShaggyHubScroll", box, "FauxScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -5)
	scroll:SetPoint("BOTTOMRIGHT", -26, 5)
	scroll:SetScript("OnVerticalScroll", function(self, delta)
		FauxScrollFrame_OnVerticalScroll(self, delta, ROW_H, Refresh)
	end)

	rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, box)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 6, -5 - (i - 1) * ROW_H)
		r:SetPoint("RIGHT", box, "RIGHT", -28, 0)
		r:EnableMouse(true)
		local hl = r:CreateTexture(nil, "BACKGROUND")
		hl:SetAllPoints()
		hl:SetTexture(1, 0.82, 0.55, 0.08)
		hl:Hide()
		r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
		r.check:SetWidth(24) r.check:SetHeight(24)
		r.check:SetPoint("LEFT", 0, 0)
		r.check:SetScript("OnClick", function(self)
			local e = r.entry
			if not e or e.header then return end
			if self:GetChecked() then EnableAddOn(e.name) else DisableAddOn(e.name) end
			Refresh()
		end)
		r.open = Button(r, "Open", 70, function()
			local e = r.entry
			local toggle = e and _G[e.name .. "_Toggle"]
			if type(toggle) == "function" then
				frame:Hide()
				local ok, err = pcall(toggle)
				if not ok then Print(e.title .. " could not open: " .. tostring(err)) end
			end
		end)
		r.open:SetHeight(20)
		r.open:SetPoint("RIGHT", -2, 0)
		r.version = Skinnable("text", r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"), 14)
		r.version:SetPoint("RIGHT", r.open, "LEFT", -8, 0)
		r.version:SetWidth(60)
		r.version:SetJustifyH("RIGHT")
		r.title = Skinnable("text", r:CreateFontString(nil, "ARTWORK", "GameFontNormal"), 18)
		r.title:SetPoint("LEFT", r.check, "RIGHT", 4, 0)
		r.title:SetPoint("RIGHT", r.version, "LEFT", -6, 0)
		r.title:SetJustifyH("LEFT")
		r:SetScript("OnEnter", function(self)
			hl:Show()
			local e = self.entry
			if not e or e.header then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(e.title .. (e.version ~= "" and ("  v" .. e.version) or ""))
			if e.notes ~= "" then GameTooltip:AddLine(e.notes, 1, 1, 1, true) end
			if e.name == SELF then
				GameTooltip:AddLine("This window. It always stays on.", 0.6, 0.6, 0.6, true)
			elseif not e.loaded and Enabled(e.index) then
				-- why the game did not load it (needs another addon, made for another game version...), if it says
				local why = e.reason and e.reason ~= "DISABLED" and _G["ADDON_" .. e.reason]
				if why then GameTooltip:AddLine("Not loaded: " .. why, 1, 0.4, 0.3, true)
				else GameTooltip:AddLine("Switched on: it loads after a reload (or by itself when it is needed).", 0.6, 0.6, 0.6, true) end
			end
			if e.deps and #e.deps > 0 then GameTooltip:AddLine("Needs: " .. table.concat(e.deps, ", "), 0.6, 0.6, 0.6, true) end
			if e.title ~= e.name then GameTooltip:AddLine("Folder: " .. e.name, 0.6, 0.6, 0.6) end
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() hl:Hide() GameTooltip:Hide() end)
		rows[i] = r
	end

	local allOn = Button(frame, "All on", 90, function() SetAll(true) end)
	allOn:SetPoint("BOTTOMLEFT", 12, 62)
	local allOff = Button(frame, "All off", 90, function() SetAll(false) end)
	allOff:SetPoint("LEFT", allOn, "RIGHT", 6, 0)
	frame.reload = Button(frame, "Reload UI", 120, function() ReloadUI() end)
	frame.reload:SetPoint("BOTTOMRIGHT", -12, 62)
	-- moving windows (Windows.lua, loaded after this file: looked up when the window is built)
	if H.WindowsSet then
		local c = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
		c:SetWidth(24) c:SetHeight(24)
		c:SetPoint("BOTTOMLEFT", 10, 32)
		c.label = Skinnable("text", c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 15)
		c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
		c.label:SetText("Move any window")
		c:SetScript("OnClick", function(self) H.WindowsSet(self:GetChecked() and true or false) end)
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText("Move any window")
			GameTooltip:AddLine("Drag a window by its top edge, or hold Alt and drag it from anywhere (the game's own windows and addons' windows): it opens there from then on. Alt + mouse wheel over a window makes it bigger or smaller. Alt + right-click a window puts it back.", 1, 1, 1, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		frame.windows = c
		local reset = Button(frame, "Reset windows", 130, function() H.WindowsReset() end)
		reset:SetPoint("BOTTOMRIGHT", -12, 33)
		-- (moving, sizing and hiding the parts of the screen that are not windows, Screen.lua, has no button here:
		-- /shub screen)
	end
	-- faster loading: a tick beside "Move any window"
	do
		local c = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
		c:SetWidth(24) c:SetHeight(24)
		c:SetPoint("BOTTOMLEFT", 190, 32)
		c.label = Skinnable("text", c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 15)
		c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
		c.label:SetText("Faster loading")
		c:SetScript("OnClick", function(self) H.FastLoad(self:GetChecked() and true or false) end)
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText("Faster loading")
			GameTooltip:AddLine("While the addons load, the tidying of memory is held back and done once as you come into the world. The loading screen can be a little shorter; addon memory is higher until then. Nothing changes in play. Counts from the next loading screen.", 1, 1, 1, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		frame.fast = c
	end
	if ShaggyHubErrors_Toggle then
		frame.errors = Button(frame, "Errors", 110, function() frame:Hide() ShaggyHubErrors_Toggle() end)
		frame.errors:SetPoint("RIGHT", frame.reload, "LEFT", -6, 0)
	end
	-- what the addons cost (Perf.lua)
	if H.PerfToggle then
		local b = Button(frame, "Speed", 90, function() frame:Hide() H.PerfToggle() end)
		b:SetPoint("TOPRIGHT", -40, -10)
	end

	-- the camera distance, between the list and the buttons
	local zoom = CreateFrame("Slider", "ShaggyHubZoomSlider", frame, "OptionsSliderTemplate")
	zoom:SetWidth(WIDTH - 60) zoom:SetHeight(16)
	zoom:SetPoint("BOTTOM", frame, "BOTTOM", 0, 98)
	zoom:SetMinMaxValues(ZOOM_MIN, ZOOM_MAX)
	zoom:SetValueStep(1)
	zoom.text = _G["ShaggyHubZoomSliderText"]
	if zoom.text then Skinnable("text", zoom.text, 14) end
	local low, high = _G["ShaggyHubZoomSliderLow"], _G["ShaggyHubZoomSliderHigh"]
	if low then low:SetText("") end
	if high then high:SetText("") end
	local function ZoomLabel(v) if zoom.text then zoom.text:SetText("Camera distance: " .. v) end end
	zoom:SetScript("OnValueChanged", function(self, v)
		v = math.floor(v + 0.5)
		ZoomLabel(v)
		if self.busy then return end
		H.ZoomSet(v)
	end)
	zoom:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Camera distance")
		GameTooltip:AddLine("How far the mouse wheel can zoom the camera out, from " .. ZOOM_MIN .. " (close) to " .. ZOOM_MAX
			.. " (the furthest the game allows). The game comes set to 15. Zoom in or out with the wheel after changing it.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	zoom:SetScript("OnLeave", function() GameTooltip:Hide() end)
	frame.zoom = zoom
	frame.ZoomShow = function()
		zoom.busy = true
		local v = H.ZoomGet()
		zoom:SetValue(v)
		ZoomLabel(v)
		zoom.busy = nil
	end

	frame.note = Skinnable("text", frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 15)
	frame.note:SetPoint("BOTTOMLEFT", 14, 14)
	frame.note:SetPoint("RIGHT", -14, 0)
	frame.note:SetJustifyH("LEFT")

	Skinnable("window", frame)
	Skinnable("panel", box)
	frame:SetScript("OnShow", function() Build() Refresh() frame.ZoomShow() frame.fast:SetChecked(H.FastLoad()) end)
end

function ShaggyHub_Toggle()
	if not frame then Create() end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end

-- ------------------------------------------------------------------------------------------------
-- the Esc menu button
-- ------------------------------------------------------------------------------------------------
local function AddGameMenuButton()
	if GameMenuButtonShaggyAddons or not GameMenuFrame or not GameMenuButtonLogout then return end
	local btn = CreateFrame("Button", "GameMenuButtonShaggyAddons", GameMenuFrame, "GameMenuButtonTemplate")
	btn:SetText("ShaggyHub")
	local p, rel, rp, x, y = GameMenuButtonLogout:GetPoint(1)
	btn:SetPoint(p, rel, rp, x, y)
	GameMenuButtonLogout:ClearAllPoints()
	GameMenuButtonLogout:SetPoint("TOP", btn, "BOTTOM", 0, -1)
	GameMenuFrame:SetHeight(GameMenuFrame:GetHeight() + btn:GetHeight() + 1)
	btn:SetScript("OnClick", function()
		PlaySound("igMainMenuOption")
		HideUIPanel(GameMenuFrame)
		ShaggyHub_Toggle()
	end)
end

-- ------------------------------------------------------------------------------------------------
-- faster loading (on unless unticked): while the addons load, the game's tidying of memory no longer in use is
-- held back, and done once when you come into the world. Many small tidyings during the loading screen cost time;
-- one at the end costs less. The setting is known once ShaggyHub's saved settings are in, so the addons that load
-- after ShaggyHub (by name) are the ones that gain. Nothing of the game's own is replaced.
-- ------------------------------------------------------------------------------------------------
local held = false
local fast = CreateFrame("Frame")
fast:RegisterEvent("ADDON_LOADED")
fast:RegisterEvent("PLAYER_ENTERING_WORLD")
fast:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" then
		if name ~= SELF then return end
		self:UnregisterEvent("ADDON_LOADED")
		-- (on unless it was unticked)
		if not (type(ShaggyHubDB) == "table" and ShaggyHubDB.fastLoad == false) then
			held = true
			collectgarbage("stop")
		end
		return
	end
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	if held then
		held = false
		collectgarbage("restart")
		collectgarbage("collect")
	end
end)
function H.FastLoad(on)
	ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
	if on ~= nil then ShaggyHubDB.fastLoad = on and true or false end
	return ShaggyHubDB.fastLoad ~= false
end

-- the hardware cursor: in this version of the game it can cause spikes of lag. The first time it is found on it is
-- switched off, and a line in the chat says so. Found on again at a later login (somebody wanted it, or the game's settings
-- were reset): asked. /shub cursor switches it off, and undoes "Don't ask again".
local function CursorDB()
	ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
	if type(ShaggyHubDB.cursor) ~= "table" then ShaggyHubDB.cursor = {} end      -- { done (once by itself), never (ask) }
	return ShaggyHubDB.cursor
end
local function CursorOn() return GetCVar("gxCursor") == "1" end
local function CursorOff()
	SetCVar("gxCursor", "0")
	-- (the game takes this one only when its picture is started anew: the screen blinks once)
	if RestartGx then RestartGx() end
end
StaticPopupDialogs["SHAGGYHUB_CURSOR"] = {
	text = "The hardware cursor is switched on. In this version of the game it is known to cause lag spikes.\n\nIs it OK to switch it off? (The screen blinks once.)",
	button1 = "Switch it off", button2 = "Not now", button3 = "Don't ask again",
	OnAccept = function() CursorOff() Print("hardware cursor switched off.") end,
	OnAlt = function() CursorDB().never = true Print("OK, it stays on. /shub cursor switches it off, should you change your mind.") end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
local cursorClock = CreateFrame("Frame")
cursorClock:Hide()
cursorClock.left = 6
cursorClock:SetScript("OnUpdate", function(self, e)
	self.left = self.left - e
	-- (not in a fight: the screen blinks)
	if self.left > 0 or InCombatLockdown() then return end
	self:Hide()
	local c = CursorDB()
	if not CursorOn() then c.done = true return end
	if c.never then return end
	if not c.done then
		c.done = true
		CursorOff()
		Print("switched off the hardware cursor: in this version of the game it can cause lag spikes. (Video options, \"Hardware Cursor\", if you want it back.)")
	else StaticPopup_Show("SHAGGYHUB_CURSOR") end
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
	Build()
	cursorClock:Show()
	AddGameMenuButton()
	-- the camera distance picked here is set again at each login (the game does not always keep it)
	-- (nothing picked yet: as far as it goes)
	H.ZoomSet(type(ShaggyHubDB) == "table" and ShaggyHubDB.zoom or ZOOM_MAX, false)
end)

-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
if ShaggySkin then ShaggySkin.Attach(H) end

SLASH_SHAGGYHUBSTANDALONE1 = "/shaggyhub"
-- /shub belongs to the ShaggyAIO pack's hub when that is loaded
if not SlashCmdList["SHAGGYHUB"] then SLASH_SHAGGYHUBSTANDALONE2 = "/shub" end
SlashCmdList["SHAGGYHUBSTANDALONE"] = function(msg)
	local rest
	msg, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.*)$")
	if (msg == "errors" or msg == "error" or msg == "log") and ShaggyHubErrors_Toggle then ShaggyHubErrors_Toggle() return end
	if (msg == "screen" or msg == "frames") and H.ScreenToggle then
		if (rest or ""):find("reset") then H.ScreenReset() else H.ScreenToggle() end
		return
	end
	if msg == "zoom" or msg == "camera" then
		local v = tonumber((rest or ""):match("%d+"))
		if v then Print("camera distance " .. H.ZoomSet(v) .. ".") else Print("camera distance " .. H.ZoomGet() .. ". /shub zoom 5 to 50 sets it.") end
		return
	end
	if msg == "cursor" then
		CursorDB().never = nil
		if CursorOn() then CursorOff() Print("hardware cursor switched off.") else Print("the hardware cursor is off already.") end
		return
	end
	if msg == "perf" and H.PerfLogin and rest == "" then H.PerfLogin() return end
	if (msg == "perf" or msg == "speed" or msg == "performance") and H.PerfToggle then H.PerfCommand(rest) return end
	if msg == "windows" or msg == "window" then
		if H.WindowsReset and (rest or ""):find("reset") then H.WindowsReset()
		else Print("drag a window by its top edge, or hold Alt and drag it from anywhere; Alt + wheel sizes it; Alt + right-click puts it back. /shub windows reset puts all of them back.") end
		return
	end
	ShaggyHub_Toggle()
end
