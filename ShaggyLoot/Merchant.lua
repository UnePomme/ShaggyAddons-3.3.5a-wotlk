--[[
	ShaggyLoot: vendors.
	The vendor's goods as one scrolling list in the vendor window, in place of the pages of icons:
	  - name in its quality colour; red when you cannot use it; grey with "known" for a recipe, mount or pet you
	    already have; "you carry 12" when you own some; how many the vendor has left when stock is limited;
	  - the price: gold, honor, arena points and the tokens or items it costs;
	  - a search box (a name, or a kind of thing: neck, trinket, shoulder, plate, gem ...), an arrow beside it that lists
	    the kinds this vendor has, and "Usable" to leave out what you cannot use or already know.
	Click or right-click: buy one. Shift-click: link it in chat, or (with nothing to link to) pick how many.
	Alt-click: buy a full stack. A purchase paid in honor, points or tokens asks first.
	The buyback tab, repairs and the rest of the window are the game's own.
]]
local SL = ShaggyLoot
if not SL or not SL.standalone or SL.merchantLoaded then return end
SL.merchantLoaded = true

local max = math.max
local ROWS, ROW_H = 10, 29
local holder, scroll, search, usable, rows = nil, nil, nil, nil, {}
local list = {}          -- merchant item indexes that pass the search
local known = {}         -- item link -> true when its tooltip says "Already known"
local active = false
local query = ""

local scan
local function Known(index, link)
	if not link then return false end
	if known[link] ~= nil then return known[link] end
	if not scan then
		scan = CreateFrame("GameTooltip", "ShaggyLootScanTip", nil, "GameTooltipTemplate")
		scan:SetOwner(UIParent, "ANCHOR_NONE")
	end
	scan:SetOwner(UIParent, "ANCHOR_NONE")
	scan:ClearLines()
	scan:SetMerchantItem(index)
	local is = false
	for i = 2, scan:NumLines() do
		local t = _G["ShaggyLootScanTipTextLeft" .. i]
		if t and t:GetText() == ITEM_SPELL_KNOWN then is = true break end
	end
	known[link] = is
	return is
end

-- what it costs besides gold: "150 honor", "12 [icon]" ... as a list of { text, what it is: "honor", "arena" or which token }
local function Extra(index)
	local honor, arena, items = GetMerchantItemCostInfo(index)
	local out = {}
	if (honor or 0) > 0 then out[#out + 1] = { honor .. " |cffaaaaaahonor|r", "honor" } end
	if (arena or 0) > 0 then out[#out + 1] = { arena .. " |cffaaaaaaarena|r", "arena" } end
	for i = 1, items or 0 do
		local texture, value = GetMerchantItemCostItem(index, i)
		if texture and (value or 0) > 0 then out[#out + 1] = { value .. " |T" .. texture .. ":14:14:0:0|t", i } end
	end
	return out
end

-- The price is one line of text; over each currency in it lies an unseen button, so that the mouse on it shows what that is.
-- A click on it is a click on the line.
local ruler
local function Wide(text)
	ruler = ruler or holder:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	ruler:Hide()
	ruler:SetText(text)
	return ruler:GetStringWidth() or 0
end
local function CostEnter(self)
	local r = self:GetParent()
	if not r.index or not self.what then return end
	r:LockHighlight()
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if self.what == "honor" then
		GameTooltip:SetText(HONOR_POINTS or "Honor Points", 1, 1, 1)
		GameTooltip:AddLine("You have " .. (GetHonorCurrency() or 0) .. ".")
	elseif self.what == "arena" then
		GameTooltip:SetText(ARENA_POINTS or "Arena Points", 1, 1, 1)
		GameTooltip:AddLine("You have " .. (GetArenaCurrency() or 0) .. ".")
	else
		GameTooltip:SetMerchantCostItem(r.index, self.what)
	end
	GameTooltip:Show()
end
local function CostLeave(self)
	self:GetParent():UnlockHighlight()
	if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
local function CostClick(self, mouse)
	local r = self:GetParent()
	local link = r.index and type(self.what) == "number" and select(3, GetMerchantItemCostItem(r.index, self.what))
	if link and IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then ChatEdit_InsertLink(link) return end
	r:GetScript("OnClick")(r, mouse)
end
local function CostButtons(r, extra)
	local right = 4      -- where the price ends, from the right edge of the line
	local n = extra and #extra or 0
	for k = 1, max(n, #r.costs) do
		local b, part = r.costs[k], extra and extra[n - k + 1]     -- (from the right)
		if part then
			if not b then
				b = CreateFrame("Button", nil, r)
				b:SetHeight(ROW_H)
				b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				b:SetScript("OnEnter", CostEnter)
				b:SetScript("OnLeave", CostLeave)
				b:SetScript("OnHide", CostLeave)
				b:SetScript("OnClick", CostClick)
				r.costs[k] = b
			end
			local w = Wide(part[1])
			b.what = part[2]
			b:SetWidth(w + 4)
			b:SetPoint("RIGHT", r, "RIGHT", 2 - right, 0)
			b:Show()
			right = right + Wide(part[1] .. "  .") - Wide(".")
		elseif b then
			b.what = nil
			b:Hide()
		end
	end
end

local function PlainCost(index)
	local honor, arena, items = GetMerchantItemCostInfo(index)
	local out = {}
	if (honor or 0) > 0 then out[#out + 1] = honor .. " honor" end
	if (arena or 0) > 0 then out[#out + 1] = arena .. " arena points" end
	for i = 1, items or 0 do
		local _, value, link = GetMerchantItemCostItem(index, i)
		if (value or 0) > 0 then out[#out + 1] = value .. " " .. (link or "tokens") end
	end
	return table.concat(out, ", ")
end

StaticPopupDialogs["SHAGGYLOOT_BUY"] = {
	text = "Buy %s for %s?",
	button1 = YES or "Yes", button2 = NO or "No",
	OnAccept = function(self, data) if data then BuyMerchantItem(data.index, data.count) end end,
	timeout = 0, hideOnEscape = 1, whileDead = 1,
}

local function Buy(index, count)
	local name, _, _, quantity, _, _, extended = GetMerchantItemInfo(index)
	if not name then return end
	if extended then
		local link = GetMerchantItemLink(index) or name
		StaticPopup_Show("SHAGGYLOOT_BUY", link .. ((count or 1) > 1 and (" x" .. count) or ""), PlainCost(index), { index = index, count = count or 1 })
	else
		BuyMerchantItem(index, count or 1)
	end
end

-- ------------------------------------------------------------------------------------------------
-- kinds: the slot something is worn in, or for the rest what the game files it under (Gem, Recipe ...)
-- ------------------------------------------------------------------------------------------------
-- in the order of the list, head to foot; with other words people type for the same slot
local SLOTS = {
	{ "INVTYPE_HEAD", "helm helmet" }, { "INVTYPE_NECK", "necklace amulet pendant" }, { "INVTYPE_SHOULDER", "shoulders" },
	{ "INVTYPE_CLOAK", "cloak cape" }, { "INVTYPE_CHEST", "robe" }, { "INVTYPE_BODY" }, { "INVTYPE_TABARD" },
	{ "INVTYPE_WRIST", "bracers bracer wrists" }, { "INVTYPE_HAND", "gloves glove hand" }, { "INVTYPE_WAIST", "belt" },
	{ "INVTYPE_LEGS", "pants leg" }, { "INVTYPE_FEET", "boots foot" }, { "INVTYPE_FINGER", "ring rings" },
	{ "INVTYPE_TRINKET", "trinkets" }, { "INVTYPE_WEAPON", "weapon weapons" }, { "INVTYPE_WEAPONMAINHAND", "weapon weapons" },
	{ "INVTYPE_WEAPONOFFHAND", "weapon weapons" }, { "INVTYPE_2HWEAPON", "weapon weapons" }, { "INVTYPE_SHIELD", "shield shields" },
	{ "INVTYPE_HOLDABLE", "offhand" }, { "INVTYPE_RANGED", "weapon weapons" }, { "INVTYPE_THROWN", "weapon weapons" },
	{ "INVTYPE_RELIC", "relics" }, { "INVTYPE_AMMO" }, { "INVTYPE_BAG", "bags" },
}
-- the same slot under another name in the game's data
local SAME = { INVTYPE_ROBE = "INVTYPE_CHEST", INVTYPE_RANGEDRIGHT = "INVTYPE_RANGED", INVTYPE_QUIVER = "INVTYPE_BAG" }
local slotAt = {}
for i, s in ipairs(SLOTS) do slotAt[s[1]] = i end
-- the tokens traded for a tier piece have no slot of their own: it is read from the name ("Gloves of the Lost Conqueror")
local TOKEN = {
	Helm = "INVTYPE_HEAD", Crown = "INVTYPE_HEAD", Pauldrons = "INVTYPE_SHOULDER", Spaulders = "INVTYPE_SHOULDER", Mantle = "INVTYPE_SHOULDER",
	Chestguard = "INVTYPE_CHEST", Breastplate = "INVTYPE_CHEST", Bracers = "INVTYPE_WRIST", Gloves = "INVTYPE_HAND", Gauntlets = "INVTYPE_HAND",
	Belt = "INVTYPE_WAIST", Leggings = "INVTYPE_LEGS", Legplates = "INVTYPE_LEGS", Boots = "INVTYPE_FEET",
}

-- what an item is: its kind (the word in the list), where that comes in the list, and every word it can be found by
-- (" neck necklace amulet ..."). nil while the game has not loaded the item yet.
local kinds = {}
local function Kind(index)
	local link = GetMerchantItemLink(index)
	if not link then return nil end
	local k = kinds[link]
	if k then return k end
	local name, _, _, _, _, itype, subtype, _, loc = GetItemInfo(link)
	if not name then return nil end
	loc = SAME[loc] or loc
	if not slotAt[loc or ""] then
		local first = name:match("^(%a+) of the %a+ %a+$")
		loc = first and TOKEN[first]
	end
	local slot = loc and slotAt[loc]
	k = {}
	k.label = slot and _G[loc] or itype or "Other"
	k.at = slot or 100
	k.words = " " .. (k.label .. " " .. (slot and SLOTS[slot][2] or "") .. " " .. (itype or "") .. " " .. (subtype or "")):lower()
	kinds[link] = k
	return k
end
-- does one of its words begin with this?
local function IsKind(k, q) return k and k.words:find(" " .. q, 1, true) and true or false end

local function Allowed(i, isUsable)
	return not SL.DB().usableOnly or (isUsable and not Known(i, GetMerchantItemLink(i)))
end

local waiting = false       -- something here is not loaded yet, so its kind is not known
local function Build()
	wipe(list)
	waiting = false
	local q = query:lower():gsub("^%s+", ""):gsub("%s+$", "")
	-- the whole name of a kind ("Neck", or "ring" for Finger): only those, not every name with that word in it
	local exact
	for i = 1, GetMerchantNumItems() do
		local k = Kind(i)
		if not k then waiting = true
		elseif q ~= "" and not exact then
			if k.label:lower() == q then exact = k.label
			elseif k.at < 100 and SLOTS[k.at][2] and (" " .. SLOTS[k.at][2] .. " "):find(" " .. q .. " ", 1, true) then exact = q end
		end
	end
	for i = 1, GetMerchantNumItems() do
		local name, _, _, _, _, isUsable = GetMerchantItemInfo(i)
		if name then
			local k = Kind(i)
			local ok
			if q == "" then ok = true
			elseif exact == q then ok = k and k.at < 100 and (" " .. (SLOTS[k.at][2] or "") .. " "):find(" " .. q .. " ", 1, true)
			elseif exact then ok = k and k.label == exact
			else ok = name:lower():find(q, 1, true) or IsKind(k, q) end
			if ok and Allowed(i, isUsable) then list[#list + 1] = i end
		end
	end
end

-- the list behind the arrow: the kinds this vendor has, with how many of each
local menu
local function KindMenu(anchor)
	local by, order, all = {}, {}, 0
	for i = 1, GetMerchantNumItems() do
		local name, _, _, _, _, isUsable = GetMerchantItemInfo(i)
		local k = name and Kind(i)
		if name and Allowed(i, isUsable) then
			all = all + 1
			if k then
				local e = by[k.label]
				if not e then e = { label = k.label, at = k.at, n = 0 } by[k.label] = e order[#order + 1] = e end
				e.n = e.n + 1
			end
		end
	end
	table.sort(order, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.label < b.label end)
	local now = query:lower()
	local function Pick(text) search:SetText(text) search:ClearFocus() end
	local items = { { text = "Everything (" .. all .. ")", checked = now == "", func = function() Pick("") end } }
	for _, e in ipairs(order) do
		items[#items + 1] = { text = e.label .. " (" .. e.n .. ")", checked = now == e.label:lower(), func = function() Pick(e.label) end }
	end
	menu = menu or CreateFrame("Frame", "ShaggyLootMerchantMenu", holder, "UIDropDownMenuTemplate")
	EasyMenu(items, menu, anchor, 0, 0, "MENU")
end

local function Update()
	if not holder or not holder:IsShown() then return end
	local offset = FauxScrollFrame_GetOffset(scroll) or 0
	for i = 1, ROWS do
		local r, index = rows[i], list[i + offset]
		r.index = index
		if index then
			local name, texture, price, quantity, numAvailable, isUsable, extended = GetMerchantItemInfo(index)
			local link = GetMerchantItemLink(index)
			local quality = link and select(3, GetItemInfo(link)) or 1
			local isKnown = Known(index, link)
			r.icon:SetTexture(texture)
			r.count:SetText((quantity or 1) > 1 and quantity or "")
			r.name:SetText(name or "")
			if isKnown then r.name:SetTextColor(0.5, 0.5, 0.5) r.icon:SetVertexColor(0.5, 0.5, 0.5)
			elseif not isUsable then r.name:SetTextColor(1, 0.25, 0.25) r.icon:SetVertexColor(0.9, 0.3, 0.3)
			else r.name:SetTextColor(SL.QualityColor(quality)) r.icon:SetVertexColor(1, 1, 1) end
			local notes = {}
			if isKnown then notes[#notes + 1] = "known" end
			local have = link and GetItemCount(link, true) or 0
			if have > 0 then notes[#notes + 1] = "you own " .. have end
			if (numAvailable or -1) >= 0 then notes[#notes + 1] = "|cffffd100" .. numAvailable .. " left|r" end
			r.note:SetText(table.concat(notes, "   "))
			local cost = {}
			if (price or 0) > 0 then cost[#cost + 1] = SL.Money(price) end
			local extra = extended and Extra(index) or nil
			for _, part in ipairs(extra or {}) do cost[#cost + 1] = part[1] end
			r.price:SetText(table.concat(cost, "  "))
			CostButtons(r, extra)
			-- red price when you cannot pay the gold part
			if (price or 0) > GetMoney() then r.price:SetTextColor(1, 0.3, 0.3) else r.price:SetTextColor(1, 1, 1) end
			if (numAvailable or -1) == 0 then r:SetAlpha(0.45) else r:SetAlpha(1) end
			r:Show()
		else
			r:Hide()
		end
	end
	FauxScrollFrame_Update(scroll, #list, ROWS, ROW_H)
end

local function Refresh()
	Build()
	Update()
end

-- the game's own item buttons and page arrows are put away while the list is up
local function HideOwn()
	for i = 1, 12 do
		local b = _G["MerchantItem" .. i]
		if b then b:Hide() end
	end
	for _, n in ipairs({ "MerchantPrevPageButton", "MerchantNextPageButton", "MerchantPageText" }) do
		if _G[n] then _G[n]:Hide() end
	end
end

local function Create()
	holder = CreateFrame("Frame", "ShaggyLootMerchant", MerchantFrame)
	holder:SetPoint("TOPLEFT", MerchantFrame, "TOPLEFT", 20, -76)
	holder:SetWidth(324) holder:SetHeight(ROWS * ROW_H + 2)
	scroll = CreateFrame("ScrollFrame", "ShaggyLootMerchantScroll", holder, "FauxScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", -24, 0)
	scroll:SetScript("OnVerticalScroll", function(self, delta) FauxScrollFrame_OnVerticalScroll(self, delta, ROW_H, Update) end)
	for i = 1, ROWS do
		local r = CreateFrame("Button", "ShaggyLootMerchantRow" .. i, holder)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
		r:SetPoint("RIGHT", holder, "RIGHT", -24, 0)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
		local bg = r:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(0, 0, 0, i % 2 == 0 and 0.28 or 0.12)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetWidth(ROW_H - 4) r.icon:SetHeight(ROW_H - 4)
		r.icon:SetPoint("LEFT", 2, 0)
		r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		r.count = r:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
		r.count:SetPoint("BOTTOMRIGHT", r.icon, "BOTTOMRIGHT", 1, 0)
		r.costs = {}
		r.price = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		r.price:SetPoint("RIGHT", -4, 0)
		r.price:SetJustifyH("RIGHT")
		r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 5, -1)
		r.name:SetPoint("RIGHT", r.price, "LEFT", -6, 0)
		r.name:SetJustifyH("LEFT")
		r.name:SetHeight(12)
		r.note = r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		r.note:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
		r:SetScript("OnClick", function(self, mouse)
			local index = self.index
			if not index then return end
			local link = GetMerchantItemLink(index)
			local maxStack = GetMerchantItemMaxStack(index) or 1
			if IsAltKeyDown() then
				-- a full stack
				Buy(index, maxStack > 1 and maxStack or 1)
			elseif IsModifiedClick("CHATLINK") and link and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then
				ChatEdit_InsertLink(link)
			elseif IsModifiedClick("DRESSUP") and link then
				DressUpItemLink(link)
			elseif IsShiftKeyDown() and maxStack > 1 and OpenStackSplitFrame then
				self.SplitStack = function(_, split) if split and split > 0 then Buy(index, split) end end
				OpenStackSplitFrame(maxStack, self, "BOTTOMLEFT", "TOPLEFT")
			else
				Buy(index, 1)
			end
		end)
		r:SetScript("OnEnter", function(self)
			if not self.index then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetMerchantItem(self.index)
			GameTooltip:Show()
			if GameTooltip_ShowCompareItem and IsModifiedClick("COMPAREITEMS") then GameTooltip_ShowCompareItem() end
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rows[i] = r
	end
	-- goods the game had not loaded yet when the window opened: looked at again, for a few seconds
	holder:SetScript("OnShow", function(self) self.t, self.tries = 0, 0 end)
	holder:SetScript("OnUpdate", function(self, e)
		if not waiting or (self.tries or 0) >= 12 then return end
		self.t = (self.t or 0) + e
		if self.t < 0.5 then return end
		self.t, self.tries = 0, (self.tries or 0) + 1
		Refresh()
	end)
	holder:EnableMouseWheel(true)
	holder:SetScript("OnMouseWheel", function(self, delta)
		local bar = _G["ShaggyLootMerchantScrollScrollBar"]
		if bar then bar:SetValue(bar:GetValue() - delta * ROW_H * 3) end
	end)

	search = CreateFrame("EditBox", "ShaggyLootMerchantSearch", holder, "InputBoxTemplate")
	-- (clear of the portrait on the left: the word "Search" starts to the right of it)
	search:SetWidth(112) search:SetHeight(18)
	search:SetPoint("BOTTOMLEFT", holder, "TOPLEFT", 100, 6)
	search:SetAutoFocus(false)
	search:SetMaxLetters(40)
	search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	search:SetScript("OnTextChanged", function(self)
		query = self:GetText() or ""
		FauxScrollFrame_SetOffset(scroll, 0)
		local bar = _G["ShaggyLootMerchantScrollScrollBar"]
		if bar then bar:SetValue(0) end
		Refresh()
	end)
	local sl = holder:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	sl:SetPoint("RIGHT", search, "LEFT", -8, 0)
	sl:SetText("Search")
	local pick = CreateFrame("Button", "ShaggyLootMerchantKinds", holder)
	pick:SetWidth(22) pick:SetHeight(22)
	pick:SetPoint("LEFT", search, "RIGHT", 0, 0)
	pick:SetNormalTexture([[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Up]])
	pick:SetPushedTexture([[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Down]])
	pick:SetHighlightTexture([[Interface\Buttons\UI-Common-MouseHilight]], "ADD")
	pick:SetScript("OnClick", function(self) GameTooltip:Hide() KindMenu(self) end)
	pick:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Kinds")
		GameTooltip:AddLine("Pick what to show: neck, trinket, shoulder ... You can also type it in the box.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	pick:SetScript("OnLeave", function() GameTooltip:Hide() end)
	usable = CreateFrame("CheckButton", "ShaggyLootMerchantUsable", holder, "UICheckButtonTemplate")
	usable:SetWidth(22) usable:SetHeight(22)
	usable:SetPoint("LEFT", pick, "RIGHT", 6, 0)
	usable.label = usable:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	usable.label:SetPoint("LEFT", usable, "RIGHT", 0, 1)
	usable.label:SetText("Usable")
	usable:SetScript("OnClick", function(self)
		SL.DB().usableOnly = self:GetChecked() and true or false
		Refresh()
	end)
	usable:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Usable")
		GameTooltip:AddLine("Leave out what you cannot use and what you already know.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	usable:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Sync()
	if not active or not MerchantFrame:IsShown() then return end
	if not holder then Create() end
	-- the first tab is the goods; the second (buyback) is the game's own
	if (MerchantFrame.selectedTab or 1) == 1 then
		HideOwn()
		usable:SetChecked(SL.DB().usableOnly)
		holder:Show()
		Refresh()
	else
		holder:Hide()
		-- (put away for the list: the game itself shows only the last two of the twelve again)
		for i = 1, 12 do
			local b = _G["MerchantItem" .. i]
			if b then b:Show() end
		end
	end
end

tinsert(SL.onLogin, function()
	active = SL.DB().merchant and true or false
	if not active or not MerchantFrame then return end
	hooksecurefunc("MerchantFrame_Update", Sync)
	SL.On("MERCHANT_SHOW", function()
		query = ""
		if search then search:SetText("") end
		if scroll then FauxScrollFrame_SetOffset(scroll, 0) end
		if holder then holder.tries = 0 end
		Sync()
	end)
	SL.On("MERCHANT_UPDATE", Sync)
	SL.On("BAG_UPDATE", function() if holder and holder:IsShown() then Update() end end)
	SL.On("PLAYER_MONEY", function() if holder and holder:IsShown() then Update() end end)
	SL.On("MERCHANT_CLOSED", function() wipe(known) end)
end)
