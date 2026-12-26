--[[
	ShaggyOutfits: the window (/soutfit).
]]
local SO = ShaggyOutfits
local win, rows, autos, checks, menu = nil, {}, {}, {}, nil
local ROW_H, LOW_H = 28, 204

local function Tip(owner, title, text, anchor)
	GameTooltip:SetOwner(owner, anchor or "ANCHOR_TOP")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end

local function Button(parent, text, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) Tip(self, text, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

-- a name asked for in a small box (a new outfit; another name for one)
StaticPopupDialogs["SHAGGYOUTFITS_NAME"] = {
	text = "%s", button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel",
	hasEditBox = 1, maxLetters = SO.NAME_MAX, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnShow = function(self) self.editBox:SetText(self.data and self.data.was or "") self.editBox:SetFocus() self.editBox:HighlightText() end,
	OnAccept = function(self) if self.data then self.data.done(self.editBox:GetText()) end end,
	EditBoxOnEnterPressed = function(self)
		local pop = self:GetParent()
		if pop.data then pop.data.done(self:GetText()) end
		pop:Hide()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
}
local function AskName(question, was, done)
	local pop = StaticPopup_Show("SHAGGYOUTFITS_NAME", question)
	if pop then pop.data = { was = was, done = done } pop.editBox:SetText(was or "") pop.editBox:HighlightText() end
end
SO.AskName = AskName

-- yes or no, before a look is replaced or deleted
StaticPopupDialogs["SHAGGYOUTFITS_SURE"] = {
	text = "%s", button1 = YES or "Yes", button2 = NO or "No", timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function(self) if self.data then self.data() end end,
}
function SO.AskSure(question, done)
	local pop = StaticPopup_Show("SHAGGYOUTFITS_SURE", question)
	if pop then pop.data = done end
end
function SO.AskDeleteLook(name)
	SO.AskSure(("Delete the look \"%s\"?"):format(name), function() SO.DeleteLook(name) SO.Refresh() end)
end

StaticPopupDialogs["SHAGGYOUTFITS_DELETE"] = {
	text = "Delete the outfit \"%s\"?", button1 = YES or "Yes", button2 = NO or "No", timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function(self) if self.data then SO.Delete(self.data) end end,
}

local function Say(ok, why) if not ok and why then SO.Print(why) end end

function SO.New()
	AskName("A name for the outfit (what you are wearing now):", "", function(name) Say(SO.Save(name)) end)
end

local function Menu(owner, set)
	menu = menu or CreateFrame("Frame", "ShaggyOutfitsMenu", UIParent, "UIDropDownMenuTemplate")
	local list = {
		{ text = set.name, isTitle = true, notCheckable = true },
		{ text = "Put it on", notCheckable = true, func = function() SO.Wear(set.name) end },
		-- (orange: this is the active outfit and you have changed pieces since)
		{ text = (set.active and not set.worn) and "|cffff8000Update|r" or "Update", notCheckable = true,
			func = function() Say(SO.Save(set.name)) SO.Print(("\"%s\" has been updated."):format(set.name)) end },
		{ text = "Rename", notCheckable = true, func = function()
			AskName("Another name for \"" .. set.name .. "\":", set.name, function(name) Say(SO.Rename(set.name, name)) end)
		end },
	}
	list[#list + 1] = { text = "Delete", notCheckable = true, func = function()
		local pop = StaticPopup_Show("SHAGGYOUTFITS_DELETE", set.name)
		if pop then pop.data = set.name end
	end }
	list[#list + 1] = { text = CANCEL or "Cancel", notCheckable = true }
	EasyMenu(list, menu, "cursor", 0, 0, "MENU")
end

local function LookMenu(owner, look)
	menu = menu or CreateFrame("Frame", "ShaggyOutfitsMenu", UIParent, "UIDropDownMenuTemplate")
	EasyMenu({
		{ text = look.name .. " (Transmog)", isTitle = true, notCheckable = true },
		{ text = "Try it on", notCheckable = true, func = function() SO.TryLook(look.name) end },
		{ text = "Open it in Looks", notCheckable = true, func = function() if SO.EditLook then SO.EditLook(look.name) end end },
		{ text = "Rename", notCheckable = true, func = function()
			AskName("Another name for \"" .. look.name .. "\":", look.name, function(name) Say(SO.RenameLook(look.name, name)) SO.Refresh() end)
		end },
		{ text = "Delete", notCheckable = true, func = function() SO.AskDeleteLook(look.name) end },
		{ text = CANCEL or "Cancel", notCheckable = true },
	}, menu, "cursor", 0, 0, "MENU")
end

-- a saved look: its pieces and what it costs. hint: what a click does here
function SO.LookTip(self, hint)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.look.name .. " |cffcc99ff(Transmog)|r")
	for _, part in ipairs(SO.PARTS) do
		local id = self.look.items[part]
		if id then
			local name, _, quality = GetItemInfo(id)
			local r, g, b = 1, 1, 1
			if quality and GetItemQualityColor then r, g, b = GetItemQualityColor(quality) end
			GameTooltip:AddDoubleLine(SO.PART_NAME[part], name or ("item " .. id), 0.7, 0.7, 0.7, r, g, b)
		end
	end
	if SO.Pricing() then
		local total, bare = SO.LookCost(self.look.items)
		GameTooltip:AddDoubleLine("Transmog cost", SO.Coins(total) .. (bare > 0 and (" (%d with nothing worn)"):format(bare) or ""), 1, 0.82, 0, 1, 1, 1)
	end
	GameTooltip:AddLine(hint, 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

local function SetTip(self)
	if self.look then SO.LookTip(self, "Right-click: try it on, open it in Looks, rename, delete.") return end
	local set = self.set
	if not set then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(set.name)
	if set.active and set.worn then GameTooltip:AddLine("The active outfit.", 0.25, 1, 0.25)
	elseif set.active then GameTooltip:AddLine("The active outfit, but you have changed pieces since. Right-click, Update: to keep them.", 1, 0.5, 0, true) end
	if set.missing > 0 then GameTooltip:AddLine(("%d of its pieces cannot be found (in the bank, or gone)."):format(set.missing), 1, 0.3, 0.2, true) end
	GameTooltip:AddLine("Right-click: put it on, update, rename, delete.", 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

local function SetClick(self, mouse)
	-- (an outfit is put on from its menu only: a stray click on the list changes nothing)
	if mouse ~= "RightButton" then return end
	if self.look then LookMenu(self, self.look) elseif self.set then Menu(self, self.set) end
end

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local function Paint(sets)
	if not win or not win:IsShown() then return end
	local c, db = SO.Char(), SO.DB()
	local looks = SO.Looks()
	-- (as many lines as fit on a screen: every saved look is behind "Load" in the Looks window)
	local n = math.max(#sets, math.min(#sets + #looks, 14))
	win:SetHeight(48 + math.max(4, n) * ROW_H + LOW_H)
	for i, row in ipairs(rows) do
		local set = sets[i]
		local look = (not set and i <= n) and looks[i - #sets] or nil
		row.set, row.look = set, look
		if look then
			-- a transmog set: its picture is its chest piece (or the first piece it has)
			local id = look.items.CHEST or look.items.HEAD
			if not id then for _, part in ipairs(SO.PARTS) do id = id or look.items[part] end end
			row.icon:SetTexture(id and GetItemIcon(id) or [[Interface\Icons\INV_Misc_QuestionMark]])
			row.name:SetText(look.name .. " |cffcc99ff(Transmog)|r")
			row.note:SetText("")
			row:Show()
		elseif set then
			row.icon:SetTexture(set.icon)
			-- the active outfit: "(Active)", and in orange when what you wear is no longer all of it
			if set.active then
				row.name:SetText((set.worn and "" or "|cffff8000") .. set.name .. (set.worn and "" or "|r") .. " |cff40ff40(Active)|r")
			else
				row.name:SetText(set.name)
			end
			row.note:SetText(set.missing > 0 and ("|cffff4030" .. set.missing .. " missing|r") or "")
			row:Show()
		else
			row:Hide()
		end
	end
	win.none:SetText(n == 0 and "You have no outfits yet. \"New outfit\" makes one of what you are wearing now." or "")
	win.count:SetText(("%d of %d"):format(#sets, SO.MAX))
	for _, b in ipairs(autos) do
		local name = c.auto[b.key]
		local there = name and SO.Find(name)
		b:SetText(there and there.name or "|cff999999Nothing|r")
	end
	for _, ch in ipairs(checks) do ch:SetChecked(db[ch.key] and true or false) end
end

function SO.Refresh()
	Paint(SO.Sets())
	if SO.LooksRefresh then SO.LooksRefresh() end
end

local function SpecName(n)
	local theirs = rawget(_G, "ShaggyTalentsCharDB")
	local name = type(theirs) == "table" and type(theirs.specNames) == "table" and theirs.specNames[n]
	return (name and name ~= "") and name or SO.AUTO_NAME["spec" .. n]
end

local function Create()
	win = CreateFrame("Frame", "ShaggyOutfitsWindow", UIParent)
	win:SetWidth(360) win:SetHeight(48 + 4 * ROW_H + LOW_H)
	win:SetPoint("CENTER", 0, 20)
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	win:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win:Hide()
	tinsert(UISpecialFrames, "ShaggyOutfitsWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyOutfits")
	win.count = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	win.count.skinSize = 13
	win.count:SetPoint("LEFT", title, "RIGHT", 10, -1)
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	for i = 1, math.max(SO.MAX, 14) do
		local row = CreateFrame("Button", nil, win)
		row:SetHeight(ROW_H - 2)
		row:SetPoint("TOPLEFT", 12, -44 - (i - 1) * ROW_H)
		row:SetPoint("RIGHT", -12, 0)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetWidth(ROW_H - 4) row.icon:SetHeight(ROW_H - 4)
		row.icon:SetPoint("LEFT", 0, 0)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.name.skinSize = 15
		row.name:SetPoint("LEFT", ROW_H + 4, 0)
		row.note = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		row.note.skinSize = 13
		row.note:SetPoint("RIGHT", -4, 0)
		local hi = row:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 1, 1, 0.1)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		row:SetScript("OnClick", SetClick)
		row:SetScript("OnEnter", SetTip)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rows[i] = row
	end
	win.none = win:CreateFontString(nil, "ARTWORK", "GameFontDisable")
	win.none.skinSize = 14
	win.none:SetPoint("TOPLEFT", 16, -52)
	win.none:SetPoint("RIGHT", -16, 0)
	win.none:SetJustifyH("LEFT")

	-- the lower part keeps to the window's foot (the list above it is as long as there are outfits)
	local low = CreateFrame("Frame", nil, win)
	low:SetPoint("BOTTOMLEFT", 0, 0)
	low:SetPoint("BOTTOMRIGHT", 0, 0)
	low:SetHeight(LOW_H)
	local y = -6
	local new = Button(low, "New outfit", 150, function() SO.New() end, "Makes an outfit of what you are wearing now.")
	new:SetPoint("TOPLEFT", 14, y)
	local looks = Button(low, "Looks", 150, function() if SO.ToggleLooks then SO.ToggleLooks() end end,
		"Every look there is, by where it is worn: try them on, and keep a look you like as a transmog set.")
	looks:SetPoint("TOPRIGHT", -14, y)
	y = y - 40

	local head = low:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	head.skinSize = 16
	head:SetPoint("TOPLEFT", 16, y)
	head:SetText("Put on by itself")
	y = y - 24
	for n, key in ipairs(SO.AUTO) do
		local label = low:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		label.skinSize = 14
		label:SetPoint("TOPLEFT", 20, y - 4)
		label:SetText(key == "pvp" and SO.AUTO_NAME.pvp or SpecName(n))
		local b = CreateFrame("Button", nil, low, "UIPanelButtonTemplate")
		b:SetWidth(150) b:SetHeight(22)
		b:SetPoint("TOPRIGHT", -14, y)
		b.key = key
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(self, mouse)
			local c, sets = SO.Char(), SO.Sets()
			if mouse == "RightButton" or #sets == 0 then
				c.auto[key] = nil
			else
				-- the next outfit, and after the last one "Nothing"
				local at = 0
				for i, s in ipairs(sets) do if s.name == c.auto[key] then at = i end end
				c.auto[key] = sets[at + 1] and sets[at + 1].name or nil
			end
			SO.Refresh()
		end)
		b:SetScript("OnEnter", function(self)
			Tip(self, label:GetText(), (key == "pvp") and "The outfit put on when you enter a battleground or an arena. What you wore before comes back when you leave.\n\nClick: the next outfit. Right-click: nothing."
				or "The outfit put on when you change to this spec.\n\nClick: the next outfit. Right-click: nothing.")
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		autos[#autos + 1] = b
		y = y - 26
	end
	y = y - 10
	local function Check(key, label, tip)
		local ch = CreateFrame("CheckButton", nil, low, "UICheckButtonTemplate")
		ch:SetWidth(24) ch:SetHeight(24)
		ch:SetPoint("TOPLEFT", 14, y)
		ch.label = ch:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		ch.label.skinSize = 14
		ch.label:SetPoint("LEFT", ch, "RIGHT", 2, 0)
		ch.label:SetText(label)
		ch.key = key
		ch:SetScript("OnClick", function(self) SO.DB()[key] = self:GetChecked() and true or false SO.Refresh() end)
		if tip then
			ch:SetScript("OnEnter", function(self) Tip(self, label, tip) end)
			ch:SetScript("OnLeave", function() GameTooltip:Hide() end)
		end
		checks[#checks + 1] = ch
		y = y - 26
	end
	Check("say", "Name the outfit in chat when it is put on")

	win:SetScript("OnShow", function() SO.Refresh() end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SO.ToggleWindow()
	if not win then Create() end
	if win:IsShown() then win:Hide() else win:Show() SO.Refresh() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
	SO.Refresh()
	-- two buttons on the character window, side by side and centred above the weapons: Outfits and Looks
	local doll = rawget(_G, "PaperDollFrame")
	if doll and not SO.looksButton then
		local W, GAP = 56, 3
		local function Put(text, side, click, tip)
			local b = Button(doll, text, W, click, tip)
			b:SetHeight(20)
			b:SetPoint("BOTTOM", CharacterSecondaryHandSlot, "TOP", side * (W + GAP) / 2, 10)
			b:SetFrameLevel((doll:GetFrameLevel() or 1) + 5)     -- (above the picture, which takes the mouse)
			return b
		end
		SO.outfitsButton = Put("Outfits", -1, function() SO.ToggleWindow() end, "Your outfits: put one on, make a new one, choose what each spec wears.")
		SO.looksButton = Put("Looks", 1, function() SO.ToggleLooks() end, "Try on any armour or weapon look and keep the ones you like as transmog sets.")
	end
	-- the game's equipment manager button (on the character window) opens this window instead of the game's own
	local theirs = rawget(_G, "GearManagerToggleButton")
	if theirs then
		theirs:SetScript("OnClick", function()
			local own = rawget(_G, "GearManagerDialog")
			if own and own:IsShown() then own:Hide() end
			ShaggyOutfits_Toggle()
		end)
		theirs:SetScript("OnEnter", function(self) Tip(self, "ShaggyOutfits", "Your outfits: put one on, make a new one, choose what each spec wears.", "ANCHOR_RIGHT") end)
		theirs:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
end)
