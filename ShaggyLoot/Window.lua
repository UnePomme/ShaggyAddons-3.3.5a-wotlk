--[[
	ShaggyLoot: the loot window.
	A compact list in place of the game's loot window: one line per thing on the corpse, with its icon in a
	quality-coloured border, its name in its quality colour, how many there are, how many you already carry, and a
	mark on quest items.
	  Click: take it (the master looter gets the game's own "give to" menu).  Shift-click: link it in chat.
	  Ctrl-click: try it on.  Esc or the X: close.
	When auto-loot is taking everything anyway, the window waits a moment and only opens for what was left
	behind (a locked slot, full bags, a bind-on-pickup question).
]]
local SL = ShaggyLoot
if not SL or not SL.standalone or SL.windowLoaded then return end
SL.windowLoaded = true

local ROW_H, WIDTH = 30, 250
local frame, rows = nil, {}
local active = false   -- our window is in charge (decided at login)
local openAt

-- In a fight the game lets only its own loot window take money: an addon that tries is refused ("action blocked"). So while
-- you fight, the game's window is in charge again and this one stays away; after the fight it is this one once more.
local GAME_EVENTS = { "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_SLOT_CHANGED", "LOOT_CLOSED", "OPEN_MASTER_LOOT_LIST", "UPDATE_MASTER_LOOT_LIST" }
local theirs, backSoon = false, false
local function Theirs(on)
	if not LootFrame then return end
	if on then
		backSoon = false
		if theirs then return end
		theirs = true
		for _, e in ipairs(GAME_EVENTS) do LootFrame:RegisterEvent(e) end
	elseif theirs then
		-- (a corpse is open in the game's window: that stays in charge until it is closed)
		if LootFrame:IsShown() then backSoon = true return end
		theirs, backSoon = false, false
		LootFrame:UnregisterAllEvents()
	end
end

local function QuestItem(link)
	if not link then return false end
	local _, _, _, _, _, kind = GetItemInfo(link)
	return kind ~= nil and kind == (select(12, GetAuctionItemClasses()))
end

local function Row(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", "ShaggyLootRow" .. i, frame)
	r:SetHeight(ROW_H)
	r:SetPoint("TOPLEFT", 8, -26 - (i - 1) * ROW_H)
	r:SetPoint("RIGHT", frame, "RIGHT", -8, 0)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
	r.border = r:CreateTexture(nil, "BACKGROUND")
	r.border:SetTexture([[Interface\Buttons\WHITE8X8]])
	r.border:SetWidth(ROW_H - 2) r.border:SetHeight(ROW_H - 2)
	r.border:SetPoint("LEFT", 0, 0)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetWidth(ROW_H - 6) r.icon:SetHeight(ROW_H - 6)
	r.icon:SetPoint("CENTER", r.border, "CENTER")
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.count = r:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	r.count:SetPoint("BOTTOMRIGHT", r.icon, "BOTTOMRIGHT", 1, 0)
	r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	r.name:SetPoint("TOPLEFT", r.border, "TOPRIGHT", 6, -1)
	r.name:SetPoint("RIGHT", -2, 0)
	r.name:SetJustifyH("LEFT")
	r.name:SetHeight(14)
	r.note = r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	r.note:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
	r:SetScript("OnClick", function(self, mouse)
		local slot = self.slot
		if not slot then return end
		local link = LootSlotIsItem(slot) and GetLootSlotLink(slot)
		if link and IsModifiedClick() and HandleModifiedItemClick(link) then return end
		-- (this window was open when the fight began: money has to wait for the game's own window, which the next look gets)
		if InCombatLockdown() and not LootSlotIsItem(slot) then
			if UIErrorsFrame then UIErrorsFrame:AddMessage("In a fight the game hands out money only from its own loot window: open this once more.", 1, 0.82, 0) end
			CloseLoot()
			return
		end
		-- what the game's "give to" menu (master looter) reads
		LootFrame.selectedLootButton = self
		LootFrame.selectedSlot = slot
		LootFrame.selectedQuality = self.quality
		LootFrame.selectedItemName = self.itemName
		LootSlot(slot)
	end)
	r:SetScript("OnEnter", function(self)
		if not self.slot then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if LootSlotIsItem(self.slot) then GameTooltip:SetLootItem(self.slot) else GameTooltip:SetText(self.itemName or "", 1, 1, 1) end
		GameTooltip:Show()
		CursorUpdate(self)
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() ResetCursor() end)
	rows[i] = r
	return r
end

local function Create()
	frame = CreateFrame("Frame", "ShaggyLootFrame", UIParent)
	frame:SetWidth(WIDTH) frame:SetHeight(60)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	frame:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if self:GetLeft() then SL.DB().pos.window = { math.floor(self:GetLeft() + 0.5), math.floor(self:GetTop() + 0.5) } end
	end)
	frame:Hide()
	tinsert(UISpecialFrames, "ShaggyLootFrame")
	frame.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	frame.title.skinSize = 15
	frame.title:SetPoint("TOPLEFT", 10, -8)
	frame.title:SetText("Loot")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function() CloseLoot() end)
	-- closed by Esc: the corpse is let go of as well
	frame:SetScript("OnHide", function() if frame.open then frame.open = nil CloseLoot() end end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, frame) end
end

local function Place()
	local db = SL.DB()
	frame:ClearAllPoints()
	if db.atCursor then
		local x, y = GetCursorPosition()
		local s = frame:GetEffectiveScale()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 40, y / s + 30)
	elseif db.pos.window then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.pos.window[1], db.pos.window[2])
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", -200, 0)
	end
end

local function Fill()
	if not frame then Create() end
	local db = SL.DB()
	local n, shown, widest = GetNumLootItems(), 0, 120
	for slot = 1, n do
		local texture, name, quantity, quality, locked = GetLootSlotInfo(slot)
		if texture then
			shown = shown + 1
			local r = Row(shown)
			r.slot, r.quality = slot, quality
			local isItem = LootSlotIsItem(slot)
			name = (name or ""):gsub("\n", " ")
			r.itemName = name
			r.icon:SetTexture(texture)
			r.count:SetText((quantity or 0) > 1 and quantity or "")
			local qr, qg, qb = SL.QualityColor(isItem and quality or 1)
			r.border:SetVertexColor(qr, qg, qb, isItem and 0.9 or 0.3)
			r.name:SetText(name)
			if locked then r.name:SetTextColor(0.6, 0.6, 0.6) r.icon:SetVertexColor(0.5, 0.5, 0.5)
			else r.name:SetTextColor(qr, qg, qb) r.icon:SetVertexColor(1, 1, 1) end
			local notes = {}
			local link = isItem and GetLootSlotLink(slot)
			if link then
				if QuestItem(link) then notes[#notes + 1] = "|cffffd100quest item|r" end
				if db.have then
					local have = GetItemCount(link) or 0
					if have > 0 then notes[#notes + 1] = "you carry " .. have end
				end
			end
			if locked then notes[#notes + 1] = "|cffff6060not yours to take|r" end
			r.note:SetText(table.concat(notes, "  "))
			widest = math.max(widest, (r.name:GetStringWidth() or 0) + ROW_H + 30, (r.note:GetStringWidth() or 0) + ROW_H + 30)
			r:Show()
		end
	end
	for i = shown + 1, #rows do rows[i].slot = nil rows[i]:Hide() end
	frame:SetWidth(math.min(420, math.max(WIDTH, widest)))
	frame:SetHeight(34 + shown * ROW_H)
	return shown
end

local function Open()
	if Fill() == 0 then return end
	if not frame:IsShown() then Place() end
	frame.open = true
	frame:Show()
end

SL.On("LOOT_OPENED", function()
	if not active or theirs then return end
	openAt = GetTime()
	-- fast loot is emptying it: look again in a moment, and show only what is still there
	if SL.DB().fast and SL.AutoLootApplies() then
		local mine = openAt
		SL.After(0.35, function() if openAt == mine and GetNumLootItems() > 0 then Open() end end)
	else
		Open()
	end
end)

SL.On("LOOT_SLOT_CLEARED", function()
	if not active or not frame or not frame:IsShown() then return end
	if Fill() == 0 then frame.open = nil frame:Hide() end
end)
SL.On("LOOT_SLOT_CHANGED", function() if active and frame and frame:IsShown() then Fill() end end)

SL.On("LOOT_CLOSED", function()
	openAt = nil
	-- (the fight is over, and the game's window has closed: this one is in charge again)
	if backSoon then SL.After(0.1, function() if backSoon and not InCombatLockdown() then Theirs(false) end end) end
	if not active or not frame then return end
	if theirs and not frame.open then return end
	frame.open = nil
	frame:Hide()
	StaticPopup_Hide("LOOT_BIND")
	if GroupLootDropDown and CloseDropDownMenus then CloseDropDownMenus() end
end)

-- the master looter's "give to" menu, which the game's own loot window used to open
SL.On("OPEN_MASTER_LOOT_LIST", function()
	if not active or not GroupLootDropDown then return end
	if theirs and not (frame and frame.open) then return end
	ToggleDropDownMenu(1, nil, GroupLootDropDown, LootFrame.selectedLootButton or frame, 0, 0)
end)
SL.On("UPDATE_MASTER_LOOT_LIST", function()
	if active and GroupLootDropDown and UIDropDownMenu_Refresh then UIDropDownMenu_Refresh(GroupLootDropDown) end
end)

tinsert(SL.onLogin, function()
	active = SL.DB().window and true or false
	if active and LootFrame then
		-- the game's loot window steps aside (until the next /reload if the setting is switched off)
		LootFrame:UnregisterAllEvents()
		LootFrame:Hide()
		-- (the interface was loaded again in the middle of a fight)
		if InCombatLockdown() then Theirs(true) end
	end
end)
SL.On("PLAYER_REGEN_DISABLED", function() if active then Theirs(true) end end)
SL.On("PLAYER_REGEN_ENABLED", function() if active then Theirs(false) end end)
