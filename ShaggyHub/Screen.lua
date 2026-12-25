--[[
	ShaggyHub: move, size and hide the parts of the screen (new code by Shaggy; the job MoveAnything does).

	The parts of the game's own interface that are not windows: player, target, focus, pet and party frames, buffs,
	the minimap and its buttons, the quest tracker, the cast bar, the red error text, the armour figure and so on.

	"Unlock screen" in the ShaggyHub window (or /shub screen) puts a labelled box over each of them:
	  - drag a box: that part goes where you drop it;
	  - mouse wheel over a box: bigger or smaller (50% to 200%);
	  - right-click a box: hide that part, or show it again (a hidden part's box is red);
	  - Alt + right-click a box: back to how the game has it (place, size, shown).
	"Lock screen" (or /shub screen again) takes the boxes away. /shub screen reset puts everything back.

	The game does not let addons move, size or hide its protected frames (player, target, party...) during combat:
	the screen cannot be unlocked in combat, and what is set is put in place again when combat ends.
	Action bars are not in the list: ShaggyBars (or the bar addon you use) moves those.
]]
-- a part's scale on the screen. Some parts are not frames (a text, a picture) and have no scale of their own:
-- theirs is that of the frame they sit in
local function Eff(f)
	while f do
		if f.GetEffectiveScale then return f:GetEffectiveScale() end
		f = f.GetParent and f:GetParent() or nil
	end
	return UIParent:GetEffectiveScale()
end
-- (and such a part cannot be made bigger or smaller: only moved and hidden)
local function GetS(f) return f.GetScale and f:GetScale() or 1 end
local function SetS(f, v) if f.SetScale then f:SetScale(v) end end

local H = ShaggyHub
if not H or H.screen then return end
H.screen = true

-- frame name, label
local PARTS = {
	{ "PlayerFrame", "Player" }, { "TargetFrame", "Target" }, { "TargetFrameToT", "Target of target" },
	{ "FocusFrame", "Focus" }, { "PetFrame", "Pet" },
	{ "PartyMemberFrame1", "Party 1" }, { "PartyMemberFrame2", "Party 2" }, { "PartyMemberFrame3", "Party 3" }, { "PartyMemberFrame4", "Party 4" },
	{ "BuffFrame", "Buffs" }, { "TemporaryEnchantFrame", "Weapon enchants" },
	{ "CastingBarFrame", "Cast bar" }, { "MirrorTimer1", "Breath bar" },
	{ "ComboFrame", "Combo points" }, { "RuneFrame", "Runes" }, { "TotemFrame", "Totem timers" },
	{ "MinimapCluster", "Minimap" }, { "MinimapZoneTextButton", "Minimap zone name" }, { "MinimapBorderTop", "Minimap top border" },
	{ "MinimapZoomIn", "Zoom in" }, { "MinimapZoomOut", "Zoom out" }, { "MiniMapTracking", "Tracking" },
	{ "MiniMapWorldMapButton", "World map button" }, { "GameTimeFrame", "Calendar" }, { "TimeManagerClockButton", "Clock" },
	{ "MiniMapMailFrame", "Mail icon" }, { "MiniMapBattlefieldFrame", "Battleground icon" }, { "MiniMapLFGFrame", "Dungeon finder icon" },
	{ "WatchFrame", "Quest tracker" }, { "DurabilityFrame", "Armour figure" }, { "VehicleSeatIndicator", "Vehicle seats" },
	{ "UIErrorsFrame", "Red error text" }, { "ZoneTextFrame", "Zone name (big)" }, { "SubZoneTextFrame", "Area name (big)" },
	{ "RaidWarningFrame", "Raid warnings" }, { "RaidBossEmoteFrame", "Boss emotes" },
	{ "WorldStateAlwaysUpFrame", "Battleground score" }, { "TicketStatusFrame", "GM ticket" },
	{ "ChatFrameMenuButton", "Chat menu button" }, { "GroupLootFrame1", "Loot roll 1" }, { "GroupLootFrame2", "Loot roll 2" },
	{ "GroupLootFrame3", "Loot roll 3" }, { "GroupLootFrame4", "Loot roll 4" },
	{ "Boss1TargetFrame", "Boss 1" }, { "Boss2TargetFrame", "Boss 2" }, { "Boss3TargetFrame", "Boss 3" }, { "Boss4TargetFrame", "Boss 4" },
}

local db
local function DB()
	ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
	local d = type(ShaggyHubDB.screen) == "table" and ShaggyHubDB.screen or {}
	ShaggyHubDB.screen = d   -- name -> { x, y, es (scale they were saved at), size, hide }
	return d
end

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyHub|r: " .. msg) end

local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()
local state = {}       -- frame -> { parent (before hiding), natural (own scale), lastSet, points (before moving) }
local movers = {}
local unlocked = false
local pending = false  -- something could not be done in combat: again when it ends

local function State(f)
	if not state[f] then state[f] = {} end
	return state[f]
end

local function Blocked(f) return InCombatLockdown() and f:IsProtected() end

-- how the game had it, taken down before the first change
local function Remember(f)
	local st = State(f)
	if st.points then return end
	st.points = {}
	for i = 1, f:GetNumPoints() do st.points[i] = { f:GetPoint(i) } end
	st.natural = GetS(f)
end

local function Apply(name)
	local f = _G[name]
	local e = db and db[name]
	if type(f) ~= "table" or not f.GetScale then return end
	if not e then return end
	if Blocked(f) then pending = true return end
	Remember(f)
	local st = State(f)
	-- size
	if e.size then
		local cur = GetS(f)
		if not st.lastSet or math.abs(cur - st.lastSet) > 0.001 then st.natural = cur end
		SetS(f, (st.natural or 1) * e.size)
		st.lastSet = GetS(f)
	end
	-- place (kept in screen units)
	if e.x then
		local eff = Eff(f)
		local k = (e.es or eff) / eff
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", e.x * k, e.y * k)
	end
	-- hidden: put under a hidden frame, so nothing shows it again
	if e.hide then
		if f:GetParent() ~= hiddenParent then
			st.parent = f:GetParent()
			f:SetParent(hiddenParent)
		end
	elseif st.parent and f:GetParent() == hiddenParent then
		f:SetParent(st.parent)
		st.parent = nil
		-- under a new parent the size counts from that parent again
		if e.size and st.natural then SetS(f, st.natural * e.size) st.lastSet = GetS(f) end
	end
end

local function ApplyAll()
	if not db then return end
	pending = false
	for name in pairs(db) do Apply(name) end
end

-- back to how the game has it
local function Restore(name)
	local f = _G[name]
	db[name] = nil
	if type(f) ~= "table" then return true end
	if Blocked(f) then pending = true return false end
	local st = state[f]
	if not st then return true end
	if st.parent and f:GetParent() == hiddenParent then f:SetParent(st.parent) end
	st.parent = nil
	if st.natural then SetS(f, st.natural) end
	if st.points and #st.points > 0 then
		f:ClearAllPoints()
		for _, p in ipairs(st.points) do f:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
	end
	st.lastSet = nil
	-- the game lays these out itself: let it
	if UIParent_ManageFramePositions and not InCombatLockdown() then pcall(UIParent_ManageFramePositions) end
	return true
end

-- ------------------------------------------------------------------------------------------------
-- the boxes
-- ------------------------------------------------------------------------------------------------
local BOX = { bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 }

local function Label(m)
	local e = db[m.part] or {}
	local text = m.label
	if e.size and e.size ~= 1 then text = text .. "  " .. floor(e.size * 100 + 0.5) .. "%" end
	if e.hide then text = text .. "\n|cffff6060hidden|r" end
	m.text:SetText(text)
	if e.hide then
		m:SetBackdropColor(0.45, 0.05, 0.05, 0.6)
		m:SetBackdropBorderColor(1, 0.3, 0.3, 0.9)
	elseif e.x or e.size then
		m:SetBackdropColor(0.35, 0.22, 0.05, 0.55)
		m:SetBackdropBorderColor(1, 0.8, 0.35, 0.9)
	else
		m:SetBackdropColor(0.05, 0.2, 0.35, 0.5)
		m:SetBackdropBorderColor(0.4, 0.75, 1, 0.9)
	end
end

local function Entry(name)
	db[name] = db[name] or {}
	return db[name]
end

-- an entry that says nothing any more is dropped
local function Tidy(name)
	local e = db[name]
	if e and not e.x and not e.hide and (not e.size or e.size == 1) then db[name] = nil end
end

local function SavePlace(f, name)
	local left, top = f:GetLeft(), f:GetTop()
	if not left or not top then return end
	local e = Entry(name)
	e.x, e.y, e.es = floor(left + 0.5), floor(top + 0.5), Eff(f)
end

local function Mover(name, label)
	local f = _G[name]
	local m = CreateFrame("Frame", nil, UIParent)
	m:SetFrameStrata("HIGH")
	m:SetBackdrop(BOX)
	m.part, m.label = name, label
	m.text = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	m.text:SetPoint("CENTER")
	m:EnableMouse(true)
	m:EnableMouseWheel(true)
	m:SetClampedToScreen(true)
	-- the box covers the part; a very small or empty part still gets a box big enough to grab
	m.Fit = function(self)
		self:ClearAllPoints()
		local w, h = (f:GetWidth() or 0) * Eff(f), (f:GetHeight() or 0) * Eff(f)
		local us = UIParent:GetEffectiveScale()
		if f:GetLeft() and w >= 24 * us and h >= 16 * us then
			self:SetAllPoints(f)
		elseif f:GetLeft() then
			local cx, cy = f:GetCenter()
			local eff = Eff(f)
			self:SetWidth(math.max(w / us, 70)) self:SetHeight(math.max(h / us, 22))
			self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * eff / us, cy * eff / us)
		else
			-- a part the game has not placed yet
			self:SetWidth(90) self:SetHeight(24)
			self:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		end
	end
	m:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" or InCombatLockdown() then return end
		if not f:GetLeft() then return end
		Remember(f)
		local x, y = GetCursorPosition()
		self.drag = { x = x, y = y, left = f:GetLeft(), top = f:GetTop() }
	end)
	m:SetScript("OnMouseUp", function(self, button)
		if button == "LeftButton" then
			local d = self.drag
			self.drag = nil
			if d and d.moved then SavePlace(f, name) end
			self:Fit()
			Label(self)
		elseif button == "RightButton" and not InCombatLockdown() then
			if IsAltKeyDown() then
				Restore(name)
			else
				Remember(f)
				local e = Entry(name)
				e.hide = not e.hide or nil
				Apply(name)
				Tidy(name)
			end
			self:Fit()
			Label(self)
		end
	end)
	m:SetScript("OnUpdate", function(self)
		local d = self.drag
		if not d then return end
		if InCombatLockdown() then self.drag = nil return end
		local x, y = GetCursorPosition()
		if not d.moved and math.abs(x - d.x) < 3 and math.abs(y - d.y) < 3 then return end
		d.moved = true
		local eff = Eff(f)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", d.left + (x - d.x) / eff, d.top + (y - d.y) / eff)
	end)
	m:SetScript("OnMouseWheel", function(self, delta)
		if InCombatLockdown() or not f:GetLeft() then return end
		Remember(f)
		local e = Entry(name)
		local old = e.size or 1
		local size = math.max(0.5, math.min(2, floor((old + (delta > 0 and 0.05 or -0.05)) * 100 + 0.5) / 100))
		if size == old then return end
		-- the top left corner stays where it is
		local eff = Eff(f)
		local left, top = f:GetLeft() * eff, f:GetTop() * eff
		e.size = size
		local st = State(f)
		local cur = GetS(f)
		if not st.lastSet or math.abs(cur - st.lastSet) > 0.001 then st.natural = cur end
		SetS(f, (st.natural or 1) * size)
		st.lastSet = GetS(f)
		local now = Eff(f)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / now, top / now)
		SavePlace(f, name)
		self:Fit()
		Label(self)
	end)
	m:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(label)
		GameTooltip:AddLine("Drag: move.  Wheel: size.  Right-click: hide or show.", 1, 1, 1, true)
		GameTooltip:AddLine("Alt + right-click: back to how the game has it.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	m:SetScript("OnLeave", function() GameTooltip:Hide() end)
	m:Hide()
	return m
end

local function ShowMovers()
	for _, p in ipairs(PARTS) do
		local f = _G[p[1]]
		if type(f) == "table" and f.GetLeft then
			local m = movers[p[1]]
			if not m then m = Mover(p[1], p[2]) movers[p[1]] = m end
			m:Fit()
			Label(m)
			m:Show()
		end
	end
end

local function HideMovers()
	for _, m in pairs(movers) do m.drag = nil m:Hide() end
end

-- ------------------------------------------------------------------------------------------------
-- for the ShaggyHub window and the slash command
-- ------------------------------------------------------------------------------------------------
function H.ScreenUnlocked() return unlocked end

function H.ScreenToggle()
	db = db or DB()
	if not unlocked and InCombatLockdown() then Print("the screen cannot be unlocked in combat.") return end
	unlocked = not unlocked
	if unlocked then
		ShowMovers()
		Print("screen unlocked. Drag a box to move that part, wheel to size it, right-click to hide or show it. /shub screen locks it again.")
	else
		HideMovers()
	end
	if H.Refresh then H.Refresh() end
end

function H.ScreenReset()
	db = db or DB()
	local n, left = 0, 0
	local names = {}
	for name in pairs(db) do names[#names + 1] = name end
	for _, name in ipairs(names) do
		n = n + 1
		if not Restore(name) then left = left + 1 end
	end
	for _, m in pairs(movers) do if m:IsShown() then m:Fit() Label(m) end end
	Print(n == 0 and "no part of the screen had been changed."
		or (n .. " part" .. (n == 1 and "" or "s") .. " of the screen put back" .. (left > 0 and " (the rest when combat ends, or after a /reload)." or ".")))
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "ADDON_LOADED" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		db = DB()
		-- the game lays several of these out again on its own (the tracker, the armour figure...): ours go back after
		if type(UIParent_ManageFramePositions) == "function" then
			hooksecurefunc("UIParent_ManageFramePositions", function()
				if not db or not next(db) then return end
				for name, e in pairs(db) do
					if e.x then
						local f = _G[name]
						if type(f) == "table" and not Blocked(f) then
							local eff = Eff(f)
							local k = (e.es or eff) / eff
							f:ClearAllPoints()
							f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", e.x * k, e.y * k)
						end
					end
				end
			end)
		end
	end
	if not db then return end
	if event == "PLAYER_REGEN_DISABLED" then
		if unlocked then
			unlocked = false
			HideMovers()
			Print("screen locked (combat).")
			if H.Refresh then H.Refresh() end
		end
		return
	end
	if event == "PLAYER_REGEN_ENABLED" and not pending then return end
	ApplyAll()
end)
