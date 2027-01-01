--[[
	ShaggyHub: move any window (new code by Shaggy).

	Two ways, and the window opens where you left it from then on:
	  - drag it by its top edge (the title strip), as you would any window;
	  - hold Alt and drag it from anywhere on it.
	That works for the game's own windows (character, spellbook, talents, quest log, mail, auction house, merchant,
	bank, the Esc menu, options...) and for the windows of addons. Alt + right-click a window puts it back where
	the game opens it.

	  - "Window" means: one of the game's panels, anything Esc closes, or any other named frame of window size that
	    sits on the screen by itself and takes the mouse. Bars, unit frames, the minimap, chat, tooltips and the
	    full-screen map are left alone.
	  - A window that already drags by itself keeps doing so; where it was left is remembered here as well.
	  - A drag by the top edge only starts on the window's own surface (not on a button, tab or box there), and once
	    the mouse has moved a little, so clicks are not taken for drags.
	  - Size: hold Alt and turn the mouse wheel over a window to make it bigger or smaller (50% to 200%). Its top
	    left corner stays where it is. Alt + right-click also puts the size back.
	  - In combat the game's protected windows cannot be moved (the game does not allow it): try again after.

	The tick "Move any window" and "Reset windows" are in the ShaggyHub window. /shub windows reset forgets every
	place.
]]
local H = ShaggyHub
if not H or H.windows then return end
H.windows = true

local db
local function DB()
	ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
	local d = type(ShaggyHubDB.windows) == "table" and ShaggyHubDB.windows or {}
	ShaggyHubDB.windows = d
	if d.on == nil then d.on = true end
	d.pos = type(d.pos) == "table" and d.pos or {}
	d.size = type(d.size) == "table" and d.size or {}     -- window name -> how much bigger or smaller (1 = as made)
	return d
end

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyHub|r: " .. msg) end

-- never these, whatever they look like
local NEVER = {
	UIParent = true, WorldFrame = true, WorldMapFrame = true, Minimap = true, MinimapCluster = true, GameTooltip = true,
	ShaggyHubMinimapList = true, MainMenuBar = true, PlayerFrame = true, TargetFrame = true, FocusFrame = true,
	PartyMemberBackground = true, BuffFrame = true, WatchFrame = true, DurabilityFrame = true,
}
local NEVER_LIKE = { "^ShaggyBars", "^ChatFrame", "^DropDownList", "Tooltip", "^ContainerFrame%d", "^StaticPopup", "^MultiBar",
	"ActionBar", "^CompactRaid", "^PartyMemberFrame", "^Boss%dTargetFrame", "^BT4", "^GroupLootFrame", "AlertFrame",
	"^VehicleSeat", "Mover$" }
-- ... except these, which are windows
local ALWAYS = { ShaggyBarsOptions = true }

local function IsWindow(f)
	local name = f:GetName()
	if not name or NEVER[name] then return false end
	if not ALWAYS[name] then
		for _, p in ipairs(NEVER_LIKE) do if name:find(p) then return false end end
	end
	if UIPanelWindows and UIPanelWindows[name] then return true end
	for _, n in ipairs(UISpecialFrames) do if n == name then return true end end
	-- an addon window that drags by itself
	if f:IsMovable() and f:IsMouseEnabled() and f:GetScript("OnDragStart") then return true end
	-- anything else of window size that takes the mouse (the Esc menu, options windows, popups of addons...):
	-- not the game's protected frames (bars, unit frames), and not something as wide as the screen
	if not f:IsMouseEnabled() or f:IsProtected() then return false end
	local w, h = f:GetWidth() or 0, f:GetHeight() or 0
	if w < 120 or h < 80 then return false end
	if w * f:GetEffectiveScale() > GetScreenWidth() * UIParent:GetEffectiveScale() * 0.9 then return false end
	return true
end

-- the window the mouse is over: from the frame under it up to the one that sits on the screen itself.
-- Also returns the frame the mouse is on (a button, a box, or the window's own surface)
local function WindowUnderMouse()
	local focus = GetMouseFocus()
	local f = focus
	local guard = 0
	while f and f ~= UIParent and f ~= WorldFrame and guard < 30 do
		guard = guard + 1
		local parent = f:GetParent()
		if (parent == UIParent or parent == nil) then
			return f.GetName and IsWindow(f) and f or nil, focus
		end
		f = parent
	end
	return nil
end

-- ------------------------------------------------------------------------------------------------
-- putting a window where it was left
-- ------------------------------------------------------------------------------------------------
local hooked = {}
local applying

-- size: a window's own scale (the look of the Shaggy addons, the Esc menu's size setting...) times the saved factor.
-- Its own scale is taken down whenever something else has set it since.
local natural, lastSet = {}, {}
local function ApplySize(f)
	local m = db.size[f:GetName() or ""]
	if not m then return end
	local cur = f:GetScale()
	if not lastSet[f] or math.abs(cur - lastSet[f]) > 0.001 then natural[f] = cur end
	f:SetScale((natural[f] or 1) * m)
	lastSet[f] = f:GetScale()
end

local function Apply(f)
	if not db or not db.on or applying then return end
	local name = f:GetName() or ""
	if InCombatLockdown() and f:IsProtected() then return end
	-- a window that is part of another one just now (the options of ShaggyAuctions stand beside the auction house, and are a
	-- window of their own elsewhere) stays where that one puts it
	local parent = f:GetParent()
	if parent and parent ~= UIParent then
		if lastSet[f] and natural[f] then f:SetScale(natural[f]) lastSet[f] = nil end
		return
	end
	applying = true
	ApplySize(f)
	applying = nil
	-- (a window that remembers its place by itself says so: two memories would pull it to and fro. Its size is still done here)
	if f.shaggyOwnPlace then db.pos[name] = nil return end
	local p = db.pos[name]
	if not p then return end
	-- the place is kept in screen units: p[3] is the window's scale when it was saved (older ones have none)
	local s = f:GetEffectiveScale()
	local k = p[3] and (p[3] / s) or 1
	local x, y = p[1] * k, p[2] * k
	-- a place off the screen (another screen size since) is no use: forget it
	local sw, sh = GetScreenWidth() * UIParent:GetEffectiveScale(), GetScreenHeight() * UIParent:GetEffectiveScale()
	if x * s > sw - 40 or y * s < 40 or x * s + (f:GetWidth() or 0) * s < 40 or y * s > sh + 10 then
		db.pos[name] = nil
		return
	end
	applying = true
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	applying = nil
end

local function Hook(f)
	if hooked[f] then return end
	hooked[f] = true
	f:HookScript("OnShow", Apply)
end

local function Save(f)
	local left, top = f:GetLeft(), f:GetTop()
	if not left or not top then return end
	if f.shaggyOwnPlace then Hook(f) return end
	db.pos[f:GetName()] = { floor(left + 0.5), floor(top + 0.5), f:GetEffectiveScale() }
	Hook(f)
end

-- windows with a remembered place that exist by now
-- (this runs in every frame: it makes nothing that the game would have to tidy up afterwards)
local function HookIn(list)
	for name in pairs(list) do
		local f = _G[name]
		if type(f) == "table" and f.HookScript and not hooked[f] then
			Hook(f)
			if f:IsShown() then Apply(f) end
		end
	end
end
local function HookKnown()
	if not db then return end
	HookIn(db.pos)
	HookIn(db.size)
end

local function ApplyShown()
	if not db or not db.on then return end
	for f in pairs(hooked) do
		if f:IsShown() then Apply(f) end
	end
end

-- ------------------------------------------------------------------------------------------------
-- Alt + drag
-- ------------------------------------------------------------------------------------------------
local moving          -- { f, x, y, left, top, own, pending }
local wasLeft, wasRight
local toldOnce
local STRIP = 70      -- how far down from a window's top edge a plain drag may start (screen pixels)
local SLACK = 6       -- how far the mouse has to move before a plain drag starts

-- what the mouse is on can be dragged from: the window's own surface, not a button, tab, box, slider or model
local function Surface(focus)
	local t = focus and focus.GetObjectType and focus:GetObjectType()
	return t == "Frame" or t == "ScrollFrame"
end

-- another addon can ask whether a window has a place of its own here (so it does not put it back itself)
function H.WindowPlaced(name)
	if not db or not db.on then return false end
	if moving and moving.f:GetName() == name then return true end
	return db.pos[name] ~= nil
end

-- Alt + wheel over a window: its size. The window is given a wheel handler the first time Alt is held over it;
-- without Alt the wheel does what it did before over that window (zoom the camera, if nothing else took it).
local wheeled = {}
local function WindowWheel(self, delta)
	if not (db and db.on and IsAltKeyDown()) then
		if not self.shaggyHadWheel then
			if delta > 0 then CameraZoomIn(1) else CameraZoomOut(1) end
		end
		return
	end
	if InCombatLockdown() and self:IsProtected() then return end
	local name = self:GetName()
	local old = db.size[name] or 1
	local m = math.max(0.5, math.min(2, floor((old + (delta > 0 and 0.05 or -0.05)) * 100 + 0.5) / 100))
	if m == old then return end
	-- the top left corner stays where it is
	local eff = self:GetEffectiveScale()
	local left, top = (self:GetLeft() or 0) * eff, (self:GetTop() or 0) * eff
	db.size[name] = m
	applying = true
	ApplySize(self)
	local now = self:GetEffectiveScale()
	self:ClearAllPoints()
	self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / now, top / now)
	applying = nil
	if m == 1 then db.size[name] = nil end
	Save(self)
	if UIErrorsFrame then UIErrorsFrame:AddMessage(name .. ": " .. floor(m * 100 + 0.5) .. "%", 1, 0.82, 0) end
end

local function GiveWheel(f)
	if wheeled[f] or (InCombatLockdown() and f:IsProtected()) then return end
	wheeled[f] = true
	f.shaggyHadWheel = f:GetScript("OnMouseWheel") and true or false
	f:EnableMouseWheel(true)
	if f.shaggyHadWheel then f:HookScript("OnMouseWheel", WindowWheel) else f:SetScript("OnMouseWheel", WindowWheel) end
end

local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function(self, elapsed)
	if not db then return end
	-- Windows made later (an addon's window is often built the first time it opens): looked for on every frame,
	-- so one with a remembered place is put there before it is first drawn, instead of jumping there a moment
	-- after it opened. (Only the few names with a remembered place or size are looked up.)
	HookKnown()
	if not db.on then moving = nil return end

	local left = IsMouseButtonDown("LeftButton")
	local right = IsMouseButtonDown("RightButton")
	if not moving and IsAltKeyDown() then
		local f = WindowUnderMouse()
		if f then GiveWheel(f) end
	end
	if moving then
		local m = moving
		local x, y = GetCursorPosition()
		if not left then
			moving = nil
			-- a click that never became a drag leaves everything as it was
			if not m.pending and (not m.own or m.f:GetLeft() ~= m.left or m.f:GetTop() ~= m.top) then
				Save(m.f)
				if not toldOnce then
					toldOnce = true
					Print("window moved: it opens there from now on. Alt + right-click it to put it back.")
				end
			end
		elseif m.pending then
			-- a plain drag starts once the mouse has really moved
			if math.abs(x - m.x) > SLACK or math.abs(y - m.y) > SLACK then m.pending = nil end
		elseif not m.own then
			if InCombatLockdown() and m.f:IsProtected() then moving = nil return end
			local s = m.f:GetEffectiveScale()
			applying = true
			m.f:ClearAllPoints()
			m.f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", m.left + (x - m.x) / s, m.top + (y - m.y) / s)
			applying = nil
		end
	elseif left and not wasLeft then
		local f, focus = WindowUnderMouse()
		if f and f:GetLeft() then
			local x, y = GetCursorPosition()
			local alt = IsAltKeyDown()
			-- a window that drags by itself does the moving; its place is taken down when the button is let go
			local own = f:IsMovable() and f:GetScript("OnDragStart") and true or false
			local inStrip = (f:GetTop() * f:GetEffectiveScale() - y) <= STRIP
			if alt or own or (inStrip and Surface(focus)) then
				if InCombatLockdown() and f:IsProtected() then
					if alt then Print("that window cannot be moved in combat.") end
				else
					moving = { f = f, x = x, y = y, left = f:GetLeft(), top = f:GetTop(), own = own,
						pending = not alt and not own or nil }
				end
			end
		end
	elseif right and not wasRight and IsAltKeyDown() then
		local f = WindowUnderMouse()
		local name = f and f:GetName()
		if name and (db.pos[name] or db.size[name]) then
			db.pos[name] = nil
			if db.size[name] then
				db.size[name] = nil
				if natural[f] and not (InCombatLockdown() and f:IsProtected()) then f:SetScale(natural[f]) lastSet[f] = nil end
			end
			Print(name .. " goes back to its own place and size the next time it opens.")
		end
	end
	wasLeft, wasRight = left, right
end)

-- ------------------------------------------------------------------------------------------------
-- for the ShaggyHub window and the slash command
-- ------------------------------------------------------------------------------------------------
function H.WindowsOn() return db and db.on and true or false end

function H.WindowsSet(on)
	db = db or DB()
	db.on = on and true or false
	if on then ApplyShown() end
end

function H.WindowsCount()
	local n = 0
	if db then
		local seen = {}
		for _, list in ipairs({ db.pos, db.size }) do
			for name in pairs(list) do if not seen[name] then seen[name] = true n = n + 1 end end
		end
	end
	return n
end

function H.WindowsReset()
	db = db or DB()
	local n = H.WindowsCount()
	for name in pairs(db.size) do
		local f = _G[name]
		if type(f) == "table" and natural[f] and not (InCombatLockdown() and f:IsProtected()) then f:SetScale(natural[f]) lastSet[f] = nil end
	end
	wipe(db.pos)
	wipe(db.size)
	Print(n == 0 and "no window had been moved or sized." or (n .. " window" .. (n == 1 and "" or "s") .. " put back: each opens in its own place and size again (a /reload does it at once)."))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		db = DB()
		-- the game lays its own panels out again whenever one opens or closes: ours go back after it has
		if type(UpdateUIPanelPositions) == "function" then hooksecurefunc("UpdateUIPanelPositions", ApplyShown) end
	end
	if not db then return end
	HookKnown()
	if event == "PLAYER_REGEN_ENABLED" then ApplyShown() end
end)
