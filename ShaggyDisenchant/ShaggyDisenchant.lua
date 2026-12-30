-- ShaggyDisenchant (standalone): when the ShaggyAIO pack is loaded with its own ShaggyDisenchant module switched on, this copy
-- stays off (switch that module off in Shaggy_Hub to use this one)
if Shaggy_ModuleIsOn and Shaggy_ModuleIsOn("ShaggyDisenchant") then return end
--[[
	ShaggyDisenchant: disenchant, mill and prospect from one list (new code by Shaggy).

	The window lists everything in your bags that you can break down with the professions you know:
	  - Disenchant: green, blue (and, when ticked, purple) weapons and armour
	  - Mill: herbs in stacks of 5 or more
	  - Prospect: ore in stacks of 5 or more
	The button at the bottom works on the highlighted line (the first one, unless you click another).
	It is a secure button, so one click is one cast, the way the game wants it.

	Safety: items in an equipment set are never listed; soulbound items, items not bound yet (BoE) and epics only when ticked.
	Right-click a line to skip that item until you log out; Shift-right-click to skip it for good
	(the "Skipped" button lists those and lets you bring them back).
	Items that cannot be disenchanted are never listed: they are known beforehand (NoDisenchant.lua).

	In combat the button is put away (the game does not allow it to be used or hidden then) and the window
	can be closed as usual; the button comes back when combat ends.

	/sde or /shaggydisenchant opens it. In a macro, /click ShaggyDisenchantButton does the next item.
	Settings live in ShaggyDisenchantDB.disenchant.
	It wears the Shaggy look (skin\ShaggySkin.lua); other skins can restyle it through ShaggyDisenchant.SetSkin.
]]
if ShaggyDisenchant then return end
ShaggyDisenchant = {}
local SD = ShaggyDisenchant

local ROWS, ROW_H = 7, 20      -- (how many lines there is room for: follows the size of the window)
local WIDTH, HEIGHT = 255, 7 * 20 + 126
local MIN_ROWS, MAX_ROWS, MAX_WIDTH, REST = 4, 30, 700, 126     -- REST: what is above and below the list
local MIN_WIDTH = 230           -- (narrower than this never; the window's own least width goes by its ticks, see Narrowest)
local SPELL_DE, SPELL_MILL, SPELL_PROSPECT = 13262, 51005, 31252

local function DB()
	ShaggyDisenchantDB = ShaggyDisenchantDB or {}
	local db = ShaggyDisenchantDB.disenchant
	if type(db) ~= "table" then
		db = {}
		ShaggyDisenchantDB.disenchant = db
	end
	db.skip = type(db.skip) == "table" and db.skip or {}
	db.cant = nil     -- (an older list, made as the game refused items: NoDisenchant.lua does that job now)
	if db.soulbound == nil then db.soulbound = true end
	if db.boe == nil then db.boe = true end
	if db.epics == nil then db.epics = true end
	if db.mill == nil then db.mill = true end
	if db.prospect == nil then db.prospect = true end
	if db.autoOpen == nil then db.autoOpen = true end
	return db
end

local function Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffa335eeShaggyDisenchant|r: " .. msg)
end

-- the spells, by name, but only the ones this character knows
local function Known(id)
	local name = GetSpellInfo(id)
	return name and GetSpellInfo(name) and name or nil
end

-- ------------------------------------------------------------------------------------------------
-- reading the bags
-- ------------------------------------------------------------------------------------------------
local scan = CreateFrame("GameTooltip", "ShaggyDisenchantScan", nil, "GameTooltipTemplate")
scan:SetOwner(WorldFrame, "ANCHOR_NONE")

local function TooltipHas(bag, slot, ...)
	scan:ClearLines()
	scan:SetBagItem(bag, slot)
	local found = {}
	for i = 1, scan:NumLines() do
		local fs = _G["ShaggyDisenchantScanTextLeft" .. i]
		local t = fs and fs:GetText()
		if t then
			for n = 1, select("#", ...) do
				local want = select(n, ...)
				if want and t == want then found[want] = true end
			end
		end
	end
	return found
end

local function ItemID(link)
	return link and tonumber(link:match("item:(%d+)"))
end

-- item IDs that are part of any equipment set (and of which): not offered, unless you say so in the Skipped menu
local function SetItems()
	local ids = {}
	if GetNumEquipmentSets and GetEquipmentSetInfo and GetEquipmentSetItemIDs then
		for i = 1, GetNumEquipmentSets() do
			local name = GetEquipmentSetInfo(i)
			local list = name and GetEquipmentSetItemIDs(name)
			if list then
				for _, id in pairs(list) do
					if type(id) == "number" and id > 1 then ids[id] = name end
				end
			end
		end
	end
	return ids
end

local WEAPON, ARMOR = GetAuctionItemClasses()
local NO_DE_SLOT = { INVTYPE_BODY = true, INVTYPE_TABARD = true }

local list, skipSession = {}, {}
local held, freed = {}, {}   -- in an outfit: item ID -> { link, outfit }; and those to be listed all the same (until you log out)
local selected            -- item ID picked by clicking a line

local function Build()
	wipe(list)
	wipe(held)
	local db = DB()
	local de, mill, prospect = Known(SPELL_DE), db.mill and Known(SPELL_MILL), db.prospect and Known(SPELL_PROSPECT)
	if not (de or mill or prospect) then return end
	local inSets = SetItems()
	for bag = 0, 4 do
		for slot = 1, GetContainerNumSlots(bag) do
			local link = GetContainerItemLink(bag, slot)
			local id = ItemID(link)
			if id and not skipSession[id] and not db.skip[id] then
				local _, count, locked = GetContainerItemInfo(bag, slot)
				local name, _, quality, _, _, class, _, _, equipLoc, icon = GetItemInfo(link)
				if name and not locked then
					local action, spell
					if de and not (ShaggyNoDisenchant and ShaggyNoDisenchant[id]) and (class == WEAPON or class == ARMOR) and quality and quality >= 2
						and (quality <= 3 or (quality == 4 and db.epics)) and not NO_DE_SLOT[equipLoc] then
						action, spell = "Disenchant", de
					elseif (mill or prospect) and (count or 0) >= 5 then
						local f = TooltipHas(bag, slot, ITEM_MILLABLE, ITEM_PROSPECTABLE)
						if mill and ITEM_MILLABLE and f[ITEM_MILLABLE] then
							action, spell = "Mill", mill
						elseif prospect and ITEM_PROSPECTABLE and f[ITEM_PROSPECTABLE] then
							action, spell = "Prospect", prospect
						end
					end
					-- (yours for good, or one that could still be sold: each has its tick)
					if action == "Disenchant" and ITEM_SOULBOUND and not (db.soulbound and db.boe) then
						local bound = TooltipHas(bag, slot, ITEM_SOULBOUND)[ITEM_SOULBOUND]
						if (bound and not db.soulbound) or (not bound and not db.boe) then action = nil end
					end
					if action and inSets[id] and not freed[id] then
						held[id] = { link, inSets[id] }
						action = nil
					end
					if action then
						list[#list + 1] = { id = id, bag = bag, slot = slot, link = link, name = name, icon = icon,
							count = count or 1, quality = quality or 1, action = action, spell = spell }
					end
				end
			end
		end
	end
	-- disenchanting first, then milling and prospecting; same item stays together
	local order = { Disenchant = 1, Mill = 2, Prospect = 3 }
	table.sort(list, function(a, b)
		if a.action ~= b.action then return order[a.action] < order[b.action] end
		if a.name ~= b.name then return a.name < b.name end
		if a.bag ~= b.bag then return a.bag < b.bag end
		return a.slot < b.slot
	end)
end

local function Target()
	if selected then
		for _, e in ipairs(list) do if e.id == selected then return e end end
	end
	return list[1]
end

-- ------------------------------------------------------------------------------------------------
-- the hook for skins: every window, panel, button and text is listed, and a skin set with
-- ShaggyDisenchant.SetSkin(fn) is called as fn(kind, object, on) for each ("window", "panel", "button", "text";
-- text carries .skinSize). Switching a skin off calls it with on = false; ShaggyDisenchant.Plain(kind, object)
-- puts the plain look back. Not changed in combat (the action button is protected then): done when combat ends.
-- ------------------------------------------------------------------------------------------------
local skinList, skinPending = {}, false

local function Skinnable(kind, obj, size)
	if kind == "text" then obj.skinSize = size or 14 end
	tinsert(skinList, { kind, obj })
	if SD.skin and not InCombatLockdown() then pcall(SD.skin, kind, obj, true) end
	return obj
end

local function ApplySkin(old, new)
	if old then for _, e in ipairs(skinList) do pcall(old, e[1], e[2], false) end end
	if new then for _, e in ipairs(skinList) do pcall(new, e[1], e[2], true) end end
end

function SD.SetSkin(fn)
	if SD.skin == fn then return end
	local old = SD.skin
	SD.skin = fn
	if InCombatLockdown() then
		skinPending = skinPending or { old = old }
		return
	end
	ApplySkin(old, fn)
end

local PLAIN_WINDOW = { bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } }
local PLAIN_PANEL = { bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }

function SD.Plain(kind, f)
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

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local frame, button, rows, scroll
local MakeRow             -- makes a line of the list, the first time there is room for it
local lastCast            -- the item the button is set to now
local castItem            -- the item the last click worked on (for the game's error messages)

-- the button's tooltip: the item the next click works on (drawn again whenever the button changes, so it
-- never shows the item just done while the mouse stays on the button)
local function ButtonTip()
	if not button or not GameTooltip:IsOwned(button) then return end
	local e = lastCast
	if e then
		GameTooltip:SetText(e.action .. ": " .. e.link)
	else
		GameTooltip:SetText("Nothing to do")
	end
	GameTooltip:Show()
end

-- its text: a tenth larger than on the other buttons, and in the middle of the button
local function ButtonText(b)
	b = b or button
	local fs = b:GetFontString()
	if not fs then return end
	local file, _, flags = fs:GetFont()
	if SD.skin and file then fs:SetFont(file, 17.6 * (ShaggySkin and ShaggySkin.LETTER or 1), flags) end
	fs:ClearAllPoints()
	fs:SetPoint("CENTER", b, "CENTER", 0, fs.shaggyUp and 1 or 0)     -- (as high as the words of the other framed buttons)
end

-- the secure button: parented to UIParent (not to the window), so the window stays a plain frame that
-- can be closed in combat
local function SetButton()
	if not button or InCombatLockdown() then return end
	local e = Target()
	if e then
		-- (the game hands the item over only while the spell waits for one. A macro with /use would use the item even when
		-- the spell cannot start, because one is being cast already: that puts it on)
		button:SetAttribute("type", "spell")
		button:SetAttribute("spell", e.spell)
		button:SetAttribute("target-bag", e.bag)
		button:SetAttribute("target-slot", e.slot)
		button:SetText(e.action)
		button:Enable()
		lastCast = e
	else
		button:SetAttribute("type", nil)
		button:SetAttribute("spell", nil)
		button:SetAttribute("target-bag", nil)
		button:SetAttribute("target-slot", nil)
		button:SetText("Disenchant")
		button:Disable()
		lastCast = nil
	end
	ButtonText()
	ButtonTip()
end

local function Refresh()
	if not frame or not frame:IsShown() then return end
	local offset = FauxScrollFrame_GetOffset(scroll)
	local t = Target()
	for i = 1, math.max(ROWS, #rows) do
		local r = rows[i] or MakeRow(i)
		local e = i <= ROWS and list[i + offset] or nil
		r.entry = e
		if e then
			r.icon:SetTexture(e.icon)
			local c = ITEM_QUALITY_COLORS[e.quality] or ITEM_QUALITY_COLORS[1]
			r.name:SetText(e.name)
			r.name:SetTextColor(c.r, c.g, c.b)
			r.count:SetText(e.count > 1 and e.count or "")
			r.action:SetText(e.action)
			if t and e.bag == t.bag and e.slot == t.slot then r.sel:Show() else r.sel:Hide() end
			r:Show()
		else
			r:Hide()
		end
	end
	FauxScrollFrame_Update(scroll, #list, ROWS, ROW_H)
	if #list == 0 then
		local known = Known(SPELL_DE) or Known(SPELL_MILL) or Known(SPELL_PROSPECT)
		frame.empty:SetText(known and "Nothing to disenchant, mill or prospect in your bags."
			.. (next(held) and "\nWhat is part of an outfit is left out: see Skipped." or "") or
			"This character knows none of Disenchant, Milling or Prospecting.")
		frame.empty:Show()
	else
		frame.empty:Hide()
	end
	if InCombatLockdown() then frame.combat:Show() else frame.combat:Hide() end
	SetButton()
end

local function Update()
	Build()
	if selected and not Target() then selected = nil end
	Refresh()
end

local function Check(parent, label, key, after, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	if after then c:SetPoint("LEFT", after.label, "RIGHT", 6, -1) else c:SetPoint("BOTTOMLEFT", 10, 40) end
	local t = Skinnable("text", c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 13)
	t:SetPoint("LEFT", c, "RIGHT", 0, 1)
	t:SetText(label)
	c.label = t
	-- the label is clickable too (measured when shown: a skin can change its font)
	c:SetScript("OnShow", function(self)
		self:SetChecked(DB()[key])
		self:SetHitRectInsets(0, -t:GetStringWidth(), 0, 0)
	end)
	c:SetScript("OnClick", function(self)
		DB()[key] = self:GetChecked() and true or false
		Update()
	end)
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(label)
		GameTooltip:AddLine(tip, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return c
end

local skipMenu = CreateFrame("Frame", "ShaggyDisenchantSkipMenu", UIParent, "UIDropDownMenuTemplate")
-- a click anywhere else closes the list of the skipped (and still does what it does there). The "Skipped" button is left
-- out: its own click closes the list
local skipWatch = CreateFrame("Frame")
skipWatch:Hide()
skipWatch:SetScript("OnShow", function(self) self.down = true end)
skipWatch:SetScript("OnUpdate", function(self)
	local open, list = rawget(_G, "UIDROPDOWNMENU_OPEN_MENU"), rawget(_G, "DropDownList1")
	if not (list and list:IsShown()) or (open ~= skipMenu and open ~= "ShaggyDisenchantSkipMenu") then self:Hide() return end
	local down = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
	if down and not self.down then
		local on = self.button:IsMouseOver()
		for i = 1, UIDROPDOWNMENU_MAXLEVELS or 2 do
			local l = rawget(_G, "DropDownList" .. i)
			if l and l:IsShown() and l:IsMouseOver() then on = true end
		end
		if not on then CloseDropDownMenus() self:Hide() end
	end
	self.down = down
end)

local MENU_MAX = 25      -- a longer list would run off the screen

local function ItemText(id)
	local name, _, quality = GetItemInfo(id)
	local c = ITEM_QUALITY_COLORS[quality or 1] or ITEM_QUALITY_COLORS[1]
	return (c.hex or "") .. (name or ("item " .. id)) .. "|r", name or ("item " .. id)
end

-- one list in the menu: every item, click to bring it back
local function MenuList(tbl, level)
	local ids = {}
	for id in pairs(tbl) do ids[#ids + 1] = id end
	table.sort(ids, function(a, b)
		local na, nb = GetItemInfo(a) or "", GetItemInfo(b) or ""
		if na ~= nb then return na < nb end
		return a < b
	end)
	local info
	for i, id in ipairs(ids) do
		if i > MENU_MAX then
			info = UIDropDownMenu_CreateInfo()
			info.notCheckable, info.disabled = true, true
			info.text = "... and " .. (#ids - MENU_MAX) .. " more"
			UIDropDownMenu_AddButton(info, level)
			break
		end
		info = UIDropDownMenu_CreateInfo()
		info.notCheckable = true
		local text, plain = ItemText(id)
		info.text = text
		info.func = function()
			tbl[id] = nil
			Print("bringing back " .. plain .. ".")
			CloseDropDownMenus()
			Update()
		end
		UIDropDownMenu_AddButton(info, level)
	end
	if #ids == 0 then
		info = UIDropDownMenu_CreateInfo()
		info.notCheckable, info.disabled, info.text = true, true, "(none)"
		UIDropDownMenu_AddButton(info, level)
	end
	return #ids
end

local function SkipMenu(_, level)
	local db = DB()
	local info
	info = UIDropDownMenu_CreateInfo()
	info.isTitle, info.notCheckable, info.text = true, true, "Skipped for good (click to bring back)"
	UIDropDownMenu_AddButton(info, level)
	MenuList(db.skip, level)
	if next(held) then
		info = UIDropDownMenu_CreateInfo()
		info.isTitle, info.notCheckable, info.text = true, true, "In your outfits (click to list it anyway)"
		UIDropDownMenu_AddButton(info, level)
		for id, h in pairs(held) do
			info = UIDropDownMenu_CreateInfo()
			info.notCheckable = true
			info.text = h[1]:gsub("|H.-|h%[(.-)%]|h", "%1") .. "  |cff999999" .. h[2] .. "|r"
			info.func = function()
				freed[id] = true
				-- (what was next stays next: this one is only done when it is picked, or when it is its turn)
				local now = Target()
				if now and not selected then selected = now.id end
				Print(h[1] .. " is part of your outfit \"" .. h[2] .. "\". It is on the list now, until you log out.")
				Update()
			end
			UIDropDownMenu_AddButton(info, level)
		end
	end
	if next(skipSession) then
		info = UIDropDownMenu_CreateInfo()
		info.notCheckable = true
		info.text = "Bring back the ones skipped this session"
		info.func = function() wipe(skipSession) Update() end
		UIDropDownMenu_AddButton(info, level)
	end
end

-- as many lines as fit in the window. (The game may also call this over and over while the window is only moved: the
-- list is drawn again only when there is room for more lines, or fewer)
local function Fit()
	local n = math.max(1, math.min(MAX_ROWS, math.floor((frame:GetHeight() - REST) / ROW_H + 0.01)))
	if n == ROWS then return end
	ROWS = n
	Refresh()
end

local function Create()
	frame = CreateFrame("Frame", "ShaggyDisenchantFrame", UIParent)
	frame:SetWidth(math.max(MIN_WIDTH, math.min(MAX_WIDTH, DB().width or WIDTH)))
	frame:SetHeight(math.max(MIN_ROWS * ROW_H + REST, math.min(MAX_ROWS * ROW_H + REST, DB().height or HEIGHT)))
	frame:SetResizable(true)
	frame:SetMinResize(MIN_WIDTH, MIN_ROWS * ROW_H + REST)
	frame:SetMaxResize(MAX_WIDTH, MAX_ROWS * ROW_H + REST)
	if DB().x and DB().y then frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", DB().x, DB().y) else frame:SetPoint("RIGHT", UIParent, "RIGHT", -260, 60) end
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	SD.Plain("window", frame)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	-- not moved in combat: the secure button is anchored to the window
	-- Moved from here, once for each picture on the screen. (The game's own way moves it with every word from the mouse, many
	-- times as often, and lays out all that is on it, and the secure button that stands on it, each time.) While it
	-- moves, a picture of the button (a plain one, part of the window) is in its place
	local double = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	double:SetPoint("BOTTOM", frame, "BOTTOM", 0, 74)
	double:SetWidth(150) double:SetHeight(24)
	double:EnableMouse(false)
	double:SetText("Disenchant")
	double:Hide()
	Skinnable("button", double)
	local drag = CreateFrame("Frame")
	drag:Hide()
	local function Drop(fight)
		if not frame.moving then return end
		frame.moving = nil
		drag:Hide()
		double:Hide()
		local left, top = frame:GetLeft(), frame:GetTop()
		if left and top then DB().x, DB().y = math.floor(left + 0.5), math.floor(top + 0.5) end
		if InCombatLockdown() then return end
		if fight ~= true then
			button:ClearAllPoints()
			button:SetPoint("BOTTOM", frame, "BOTTOM", 0, 74)
		end
		if frame:IsShown() and fight ~= true then button:Show() end
	end
	drag:SetScript("OnUpdate", function(self)
		if not IsMouseButtonDown("LeftButton") then Drop() return end
		local x, y = GetCursorPosition()
		if x == self.x and y == self.y then return end
		self.x, self.y = x, y
		local s = frame:GetEffectiveScale()
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", self.left + (x - self.fromX) / s, self.top + (y - self.fromY) / s)
	end)
	-- (the last moment before a fight in which the button may be put back)
	drag:RegisterEvent("PLAYER_REGEN_DISABLED")
	drag:SetScript("OnEvent", function() Drop(true) end)
	frame.Drop = Drop
	frame:SetScript("OnDragStart", function(self)
		local left, top = self:GetLeft(), self:GetTop()
		if InCombatLockdown() or not left or not top then return end
		self.moving = true
		drag.left, drag.top = left, top
		drag.fromX, drag.fromY = GetCursorPosition()
		drag.x, drag.y = drag.fromX, drag.fromY
		if button:IsShown() then
			-- (the window is drawn bigger than the button on it: this one as big as the button)
			double:SetScale(button:GetEffectiveScale() / frame:GetEffectiveScale())
			double:SetWidth(button:GetWidth()) double:SetHeight(button:GetHeight())
			double:SetText(lastCast and lastCast.action or "Disenchant")
			if lastCast then double:Enable() else double:Disable() end
			ButtonText(double)
			double:Show()
		end
		button:Hide()
		button:ClearAllPoints()
		button:SetPoint("CENTER", UIParent, "CENTER")
		drag:Show()
	end)
	frame:SetScript("OnDragStop", Drop)
	frame:Hide()
	tinsert(UISpecialFrames, "ShaggyDisenchantFrame")

	local title = Skinnable("text", frame:CreateFontString(nil, "ARTWORK", "GameFontNormal"), 16)
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("ShaggyDisenchant")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	local box = CreateFrame("Frame", nil, frame)
	box:SetPoint("TOPLEFT", 8, -28)
	box:SetPoint("BOTTOMRIGHT", -8, 90)
	SD.Plain("panel", box)

	scroll = CreateFrame("ScrollFrame", "ShaggyDisenchantScroll", box, "FauxScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -4)
	scroll:SetPoint("BOTTOMRIGHT", -26, 4)
	scroll:SetScript("OnVerticalScroll", function(self, delta)
		FauxScrollFrame_OnVerticalScroll(self, delta, ROW_H, Refresh)
	end)

	rows = {}
	-- (only as many as are seen: every one more is work for the game when the window moves)
	MakeRow = function(i)
		local r = CreateFrame("Button", nil, box)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 6, -4 - (i - 1) * ROW_H)
		r:SetPoint("TOPRIGHT", -26, -4 - (i - 1) * ROW_H)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r.sel = r:CreateTexture(nil, "BACKGROUND")
		r.sel:SetAllPoints()
		r.sel:SetTexture(1, 0.82, 0, 0.18)
		r:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetWidth(ROW_H - 4) r.icon:SetHeight(ROW_H - 4)
		r.icon:SetPoint("LEFT", 2, 0)
		r.count = r:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
		r.count:SetPoint("BOTTOMRIGHT", r.icon, "BOTTOMRIGHT", 2, -1)
		r.action = Skinnable("text", r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"), 13)
		r.action:SetPoint("RIGHT", -4, 0)
		r.name = Skinnable("text", r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 14)
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
		r.name:SetPoint("RIGHT", r.action, "LEFT", -4, 0)
		r.name:SetJustifyH("LEFT")
		r.name:SetHeight(ROW_H - 4)      -- (one line: what does not fit ends in "...")
		r:SetScript("OnClick", function(self, mouse)
			local e = self.entry
			if not e then return end
			if mouse == "RightButton" then
				if IsShiftKeyDown() then
					DB().skip[e.id] = true
					Print("skipping " .. e.link .. " for good (the Skipped button brings it back).")
				else
					skipSession[e.id] = true
					Print("skipping " .. e.link .. " until you log out.")
				end
				if selected == e.id then selected = nil end
				Update()
			else
				selected = e.id
				Refresh()
			end
		end)
		r:SetScript("OnEnter", function(self)
			if not self.entry then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetBagItem(self.entry.bag, self.entry.slot)
			GameTooltip:AddLine("Click: do this one next. Right-click: skip until you log out. Shift-right-click: skip for good.", 0.6, 0.6, 0.6, true)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rows[i] = r
		return r
	end

	frame.empty = Skinnable("text", box:CreateFontString(nil, "ARTWORK", "GameFontDisable"), 14)
	frame.empty:SetPoint("TOPLEFT", 10, -10)
	frame.empty:SetPoint("RIGHT", -10, 0)
	frame.empty:SetJustifyH("LEFT")

	local c1 = Check(frame, "Soulbound", "soulbound", nil, "Also list soulbound items for disenchanting.")
	local cb = Check(frame, "BoE", "boe", c1, "Also list items that are not soulbound yet: you could still sell or trade these.")
	local c2 = Check(frame, "Epics", "epics", cb, "Also list epic (purple) items for disenchanting.")
	local c3 = Check(frame, "Mill", "mill", c2, "List herbs you can mill (stacks of 5 or more).")
	local c4 = Check(frame, "Prospect", "prospect", c3, "List ore you can prospect (stacks of 5 or more).")

	local skipped = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	skipped:SetWidth(74) skipped:SetHeight(20)
	skipped:SetPoint("BOTTOMRIGHT", -22, 12)
	skipped:SetText("Skipped")
	Skinnable("button", skipped)
	skipped:SetScript("OnClick", function(self)
		UIDropDownMenu_Initialize(skipMenu, SkipMenu, "MENU")
		ToggleDropDownMenu(1, nil, skipMenu, self, 0, 0)
		skipWatch.button = self
		skipWatch:Show()
	end)

	local auto = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
	auto:SetWidth(20) auto:SetHeight(20)
	auto:SetPoint("BOTTOMLEFT", 10, 12)
	local at = Skinnable("text", auto:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"), 13)
	at:SetPoint("LEFT", auto, "RIGHT", 0, 1)
	at:SetText("Open by itself")
	auto:SetScript("OnShow", function(self)
		self:SetChecked(DB().autoOpen)
		self:SetHitRectInsets(0, -at:GetStringWidth(), 0, 0)
	end)
	auto:SetScript("OnClick", function(self) DB().autoOpen = self:GetChecked() and true or false end)
	auto:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Open by itself")
		GameTooltip:AddLine("Opens the window when something you can disenchant, mill or prospect lands in your bags (not in combat).", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	auto:SetScript("OnLeave", function() GameTooltip:Hide() end)

	frame.combat = Skinnable("text", frame:CreateFontString(nil, "OVERLAY", "GameFontRed"), 13)
	frame.combat:SetPoint("BOTTOMLEFT", 10, 78)
	frame.combat:SetPoint("BOTTOMRIGHT", -10, 78)
	frame.combat:SetText("In combat: the button comes back when combat ends.")

	-- the action button
	button = CreateFrame("Button", "ShaggyDisenchantButton", UIParent, "SecureActionButtonTemplate,UIPanelButtonTemplate")
	button:SetWidth(150) button:SetHeight(24)
	button:SetPoint("BOTTOM", frame, "BOTTOM", 0, 74)
	-- in the window's own layer and always just above it: it goes to the front and to the back with the window (it is no
	-- part of the window, so this is looked after here), and never lies over another window that is in front
	button:SetFrameStrata("HIGH")
	local follow = CreateFrame("Frame", nil, frame)
	local ABOVE = { DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true }
	local function Box(f)
		local s = f:GetEffectiveScale()
		local l, b, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
		if l and b then return l * s, b * s, (l + w) * s, (b + h) * s end
	end
	-- does a window in front of this one lie over most of the button? (the windows that close with Escape are looked at)
	local function Covered()
		local l, b, r, t = Box(button)
		if not l then return false end
		local level = frame:GetFrameLevel() or 1
		for _, name in ipairs(UISpecialFrames) do
			local f = _G[name]
			if type(f) == "table" and f ~= frame and f.IsVisible and f:IsVisible() then
				local layer = f:GetFrameStrata()
				if ABOVE[layer] or (layer == "HIGH" and (f:GetFrameLevel() or 0) > level) then
					local l2, b2, r2, t2 = Box(f)
					if l2 then
						local w, h = math.min(r, r2) - math.max(l, l2), math.min(t, t2) - math.max(b, b2)
						if w > 0 and h > 0 and w * h > (r - l) * (t - b) / 2 then return true end
					end
				end
			end
		end
		return false
	end
	local wait = 0
	follow:SetScript("OnUpdate", function(_, s)
		if InCombatLockdown() or frame.moving then return end          -- (the button is away in a fight, and while the window moves)
		local level = (frame:GetFrameLevel() or 1) + 1
		if button:GetFrameLevel() ~= level then button:SetFrameLevel(level) end
		-- (what lies over it is looked at ten times a second)
		wait = wait + s
		if wait < 0.1 then return end
		wait = 0
		if Covered() then
			if button:IsShown() then button:Hide() end
		elseif not button:IsShown() then button:Show() end
	end)
	button:HookScript("OnMouseDown", function() if not InCombatLockdown() then frame:Raise() end end)
	button:RegisterForClicks("LeftButtonUp")
	button:SetText("Disenchant")
	button:Hide()
	Skinnable("window", frame)
	Skinnable("panel", box)
	Skinnable("button", button)
	button:SetScript("PreClick", function()
		local casting = UnitCastingInfo("player")
		if not InCombatLockdown() then
			Build()
			SetButton()
			-- (still busy with the last one: this click does nothing)
			if casting then button:SetAttribute("type", nil) end
		end
		if not casting then castItem = lastCast end
	end)
	button:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		ButtonTip()
	end)
	button:HookScript("OnLeave", function() GameTooltip:Hide() end)

	-- the corner: pull it for more lines and longer names. (Not in combat: the secure button stands on the window)
	local grip = CreateFrame("Button", nil, frame)
	grip:SetWidth(13.5) grip:SetHeight(13.5)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip.shaggyNoDress = true
	local pulled = false
	-- held by its top left corner, so that a change of size never moves it
	local function Pin()
		local left, top = frame:GetLeft(), frame:GetTop()
		if not left or not top then return end
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
	-- as narrow as the row of ticks
	local function Narrowest()
		local right, left = c4.label:GetRight(), frame:GetLeft()
		return right and left and math.max(MIN_WIDTH, math.ceil(right - left + 10)) or WIDTH
	end
	local function Release()
		if not pulled then return end
		pulled = false
		frame:StopMovingOrSizing()
		Pin()
		-- (no half lines)
		frame:SetHeight(ROWS * ROW_H + REST)
		DB().width, DB().height = math.floor(frame:GetWidth() + 0.5), ROWS * ROW_H + REST
		Fit()
	end
	grip:SetScript("OnMouseDown", function(self, mouse)
		if InCombatLockdown() then return end
		Pin()
		if mouse == "RightButton" then
			frame:SetWidth(math.max(WIDTH, Narrowest())) frame:SetHeight(HEIGHT)
			DB().width, DB().height = nil, nil
			Fit()
			return
		end
		pulled = true
		frame:SetMinResize(Narrowest(), MIN_ROWS * ROW_H + REST)
		frame:StartSizing("BOTTOMRIGHT")
	end)
	grip:SetScript("OnMouseUp", Release)
	grip:SetScript("OnHide", Release)
	grip:RegisterEvent("PLAYER_REGEN_DISABLED")
	grip:SetScript("OnEvent", Release)
	grip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Size of the window")
		GameTooltip:AddLine("Drag for more lines and longer names. Right-click: the size it came with.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- (never narrower than its ticks, whatever size was saved: looked at once the letters have their size)
	local wide = CreateFrame("Frame", nil, frame)
	wide:SetScript("OnShow", function(self) self.t = 0 end)
	wide:SetScript("OnUpdate", function(self, e)
		self.t = (self.t or 0) + e
		if self.t < 0.05 or pulled then return end
		self.t = -1
		local need = Narrowest()
		if frame:GetWidth() < need - 0.5 and not InCombatLockdown() then Pin() frame:SetWidth(need) Fit() end
	end)
	frame:SetScript("OnSizeChanged", Fit)
	Fit()

	frame:SetScript("OnShow", function()
		if InCombatLockdown() then frame.combat:Show() else frame.combat:Hide() button:Show() end
		Update()
	end)
	frame:SetScript("OnHide", function()
		frame.Drop()
		if not InCombatLockdown() then button:Hide() end
		selected = nil
	end)
end

-- ------------------------------------------------------------------------------------------------
-- events
-- ------------------------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local pending, wait, hadSome = false, 0, false

local SKIP_ERRORS = {}
for _, k in ipairs({ "SPELL_FAILED_CANT_BE_DISENCHANTED", "SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL",
	"SPELL_FAILED_LOW_CASTLEVEL", "SPELL_FAILED_CANT_BE_MILLED", "SPELL_FAILED_CANT_BE_PROSPECTED",
	"ERR_INVALID_ITEM_TARGET" }) do
	if _G[k] then SKIP_ERRORS[_G[k]] = true end
end

ev:SetScript("OnUpdate", function(self, elapsed)
	if not pending then return end
	wait = wait - elapsed
	if wait > 0 then return end
	pending = false
	if frame and frame:IsShown() then
		Update()
	elseif DB().autoOpen and not InCombatLockdown() then
		Build()
		if #list > 0 and not hadSome then SD.Show() end
		hadSome = #list > 0
	end
end)

ev:SetScript("OnEvent", function(self, event, arg1)
	if event == "BAG_UPDATE" or event == "EQUIPMENT_SETS_CHANGED" or event == "SKILL_LINES_CHANGED"
		or event == "ITEM_LOCK_CHANGED" then
		pending, wait = true, 0.2
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- the last moment the secure button may be hidden
		-- (and taken off the window: with it on, the window itself could not be opened or closed in a fight)
		if button then
			button:Hide()
			button:ClearAllPoints()
			button:SetPoint("CENTER", UIParent, "CENTER")
		end
		if frame and frame:IsShown() then frame.combat:Show() end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if skinPending then
			local old = skinPending.old
			skinPending = false
			ApplySkin(old, SD.skin)
		end
		if button and frame then
			button:ClearAllPoints()
			button:SetPoint("BOTTOM", frame, "BOTTOM", 0, 74)
		end
		if frame and frame:IsShown() then
			button:Show()
			Update()
		end
	elseif event == "UI_ERROR_MESSAGE" then
		if arg1 and SKIP_ERRORS[arg1] and castItem then
			-- (one the list of items that cannot be disenchanted does not have: left alone until you log out)
			skipSession[castItem.id] = true
			Print(arg1 .. " Skipping " .. castItem.link .. " until you log out.")
			pending, wait = true, 0.1
		end
	elseif event == "PLAYER_LOGIN" then
		DB()
		hadSome = false
	end
end)
for _, e in ipairs({ "BAG_UPDATE", "ITEM_LOCK_CHANGED", "EQUIPMENT_SETS_CHANGED", "SKILL_LINES_CHANGED", "PLAYER_REGEN_DISABLED",
	"PLAYER_REGEN_ENABLED", "UI_ERROR_MESSAGE", "PLAYER_LOGIN" }) do
	ev:RegisterEvent(e)
end

-- ------------------------------------------------------------------------------------------------
-- opening
-- ------------------------------------------------------------------------------------------------
function SD.Show()
	if not frame then Create() end
	frame:Show()
end

function ShaggyDisenchant_Toggle()
	if not frame then
		if InCombatLockdown() then Print("the window cannot be made in a fight: open it once before one.") return end
		Create()
	end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end

-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
if ShaggySkin then ShaggySkin.Attach(SD) end

SLASH_SHAGGYDISENCHANT1 = "/sde"
SLASH_SHAGGYDISENCHANT2 = "/shaggydisenchant"
SlashCmdList["SHAGGYDISENCHANT"] = function() ShaggyDisenchant_Toggle() end
