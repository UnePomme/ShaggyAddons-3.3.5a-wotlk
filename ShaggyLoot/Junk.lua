--[[
	ShaggyLoot: junk (new code by Shaggy; it does the job Scrap does).
	  What is junk   every grey item that a vendor pays for, and whatever you put on your junk list. A grey item
	                 can be put on the keep list instead: it is then never sold.
	  Marking        Ctrl + right-click an item in your bags: a normal item goes on (or off) the junk list, a grey
	                 one on (or off) the keep list. Its tooltip says so. With ShaggyBags, junk gets its coin mark.
	  Selling        a "Sell junk" button on the vendor window (its tooltip says how much there is and what it is
	                 worth; right-click it for the two lists), or by itself whenever a vendor opens (a setting).
	  Protecting     Alt + right-click an item in your bags: it goes on (or off) the protected list. Sell junk never
	                 sells a protected item; and if you sell one to a vendor yourself, it is bought back at once (an
	                 addon cannot stop the sale itself: the game lets no addon stand between your click and the
	                 item's use without breaking the use of items in a fight). A setting turns the buying back off.
	The lists are kept for the whole account (ShaggyLootDB.junk, ShaggyLootDB.keep, ShaggyLootDB.safe: item numbers).
]]
local SL = ShaggyLoot
if not SL or not SL.standalone or SL.junkLoaded then return end
SL.junkLoaded = true

local function Lists()
	local db = SL.DB()
	db.junk = type(db.junk) == "table" and db.junk or {}
	db.keep = type(db.keep) == "table" and db.keep or {}
	db.safe = type(db.safe) == "table" and db.safe or {}
	return db.junk, db.keep, db.safe
end

local function ItemID(link)
	if type(link) == "number" then return link end
	return link and tonumber(tostring(link):match("item:(%d+)"))
end

-- is this something "Sell junk" sells?
function SL.IsJunk(link)
	local id = ItemID(link)
	if not id then return false end
	local junk, keep, safe = Lists()
	if keep[id] or safe[id] then return false end
	local _, _, quality, _, _, _, _, _, _, _, price = GetItemInfo(id)
	if not price or price <= 0 then return false end       -- a vendor gives nothing for it
	return junk[id] == true or quality == 0
end

-- which list it is on: "junk", "keep" or nil
function SL.JunkMark(link)
	local id = ItemID(link)
	if not id then return nil end
	local junk, keep, safe = Lists()
	return (safe[id] and "safe") or (junk[id] and "junk") or (keep[id] and "keep") or nil
end
function SL.IsProtected(link)
	local id = ItemID(link)
	return id and select(3, Lists())[id] == true or false
end

local function Changed()
	if ShaggyBags and ShaggyBags.Refresh then pcall(ShaggyBags.Refresh) end
	if SL.JunkButtonUpdate then SL.JunkButtonUpdate() end
end

-- a normal item: on or off the junk list. A grey one: on or off the keep list.
function SL.ToggleJunk(link)
	local id = ItemID(link)
	if not id then return end
	local name, shown, quality, _, _, _, _, _, _, _, price = GetItemInfo(id)
	shown = shown or name or ("item " .. id)
	local junk, keep, safe = Lists()
	if safe[id] then
		SL.Print(shown .. " is protected: Alt + right-click it first to take the protection off.")
		return
	end
	if quality == 0 then
		if keep[id] then keep[id] = nil SL.Print(shown .. " is junk again: it is sold with the rest.")
		else keep[id] = true SL.Print(shown .. " is kept: Sell junk leaves it alone.") end
	elseif junk[id] then
		junk[id] = nil
		SL.Print(shown .. " is off your junk list.")
	else
		junk[id] = true
		SL.Print(shown .. " is on your junk list" .. ((price or 0) > 0 and ": it is sold with the rest." or " (but no vendor pays for it, so it is not sold)."))
	end
	Changed()
end

-- on or off the protected list (a protected item is on no junk list)
function SL.ToggleProtected(link)
	local id = ItemID(link)
	if not id then return end
	local name, shown = GetItemInfo(id)
	shown = shown or name or ("item " .. id)
	local junk, _, safe = Lists()
	if safe[id] then
		safe[id] = nil
		SL.Print(shown .. " is no longer protected.")
	else
		safe[id] = true
		junk[id] = nil
		SL.Print(shown .. " is protected: it is never sold as junk" .. (SL.DB().protect ~= false and ", and bought back at once if you sell it." or "."))
	end
	Changed()
end

-- ------------------------------------------------------------------------------------------------
-- selling: all of it at once. (Eighty at a time, a second apart: some servers drop a client that sends more than a hundred
-- of anything in a second.) Then a look at the bags: what is still there is tried again.
-- ------------------------------------------------------------------------------------------------
local AT_ONCE, APART, LOOK, TRIES = 80, 1.1, 0.4, 3
local atMerchant, selling
local seller = CreateFrame("Frame")
seller:Hide()

-- what "Sell junk" would sell: { bag, slot, link, count }, and what it is worth. all: also what is locked just now (on
-- its way to the vendor)
local function JunkInBags(all)
	local list, total = {}, 0
	for bag = 0, 4 do
		for slot = 1, GetContainerNumSlots(bag) or 0 do
			local link = GetContainerItemLink(bag, slot)
			if link and SL.IsJunk(link) then
				local _, count, locked = GetContainerItemInfo(bag, slot)
				if all == true or not locked then
					local price = select(11, GetItemInfo(link)) or 0
					list[#list + 1] = { bag, slot, link, count or 1 }
					total = total + price * (count or 1)
				end
			end
		end
	end
	return list, total
end
SL.JunkInBags = JunkInBags

-- the next lot goes to the vendor
local function Sell()
	local list = selling.list
	for _ = 1, AT_ONCE do
		selling.i = selling.i + 1
		local it = list[selling.i]
		if not it then break end
		-- still the same thing in that slot?
		if GetContainerItemLink(it[1], it[2]) == it[3] then UseContainerItem(it[1], it[2]) end
	end
	selling.wait = selling.i < #list and APART or LOOK
end

local function Done()
	local left, worth = JunkInBags(true)
	local sold, money = selling.n - #left, selling.worth - worth
	selling = nil
	seller:Hide()
	if sold > 0 then SL.Print(string.format("sold %d junk item%s for %s.", sold, sold == 1 and "" or "s", SL.Money(money))) end
	Changed()
end

seller:SetScript("OnUpdate", function(self, e)
	if not selling then self:Hide() return end
	if not atMerchant then Done() return end
	selling.wait = selling.wait - e
	if selling.wait > 0 then return end
	if selling.i < #selling.list then Sell() return end
	local all = JunkInBags(true)
	if #all == 0 or selling.tries >= TRIES then Done() return end
	-- (some may only be waiting for the server's answer: those are left alone)
	selling.tries = selling.tries + 1
	selling.list, selling.i = JunkInBags(), 0
	if #selling.list > 0 then Sell() else selling.wait = LOOK end
end)

-- ------------------------------------------------------------------------------------------------
-- a protected item was sold: it is bought back. What the vendor's buy-back page holds is counted when the
-- vendor opens and whenever it changes: one more of a protected item than before was just sold.
-- ------------------------------------------------------------------------------------------------
local had = {}                 -- item -> how many lots of it the buy-back page held
local asked                    -- { item, lots there were, looks since }: a buy-back the server has not answered yet
local watch = CreateFrame("Frame")
watch:Hide()
local function BuyBackCount(buy)
	local now, last = {}, {}
	for i = 1, (GetNumBuybackItems() or 0) do
		local id = ItemID(GetBuybackItemLink(i))
		if id then now[id] = (now[id] or 0) + 1 last[id] = i end
	end
	-- (never a second one before the first is through: that would take an older lot of the same item)
	if asked then
		if (now[asked[1]] or 0) >= asked[2] and asked[3] < 12 then
			asked[3] = asked[3] + 1
			watch.wait = 0.3
			watch:Show()
			return
		end
		asked = nil
	end
	if buy and SL.DB().protect ~= false then
		local _, _, safe = Lists()
		for id, n in pairs(now) do
			if safe[id] and n > (had[id] or 0) then
				local _, link = GetItemInfo(id)
				-- (one at a time: the page moves up when a lot is taken off it. The next look takes the next)
				BuybackItem(last[id])
				asked = { id, n, 0 }
				SL.Print((link or ("item " .. id)) .. " is protected: bought back.")
				watch.wait = 0.3
				watch:Show()
				return
			end
		end
	end
	had = now
end
watch:SetScript("OnUpdate", function(self, e)
	self.wait = (self.wait or 0) - e
	if self.wait > 0 then return end
	self:Hide()
	if atMerchant then BuyBackCount(true) end
end)
local function Sold() if atMerchant and not watch:IsShown() then watch.wait = 0.15 watch:Show() end end

function SL.SellJunk(quiet)
	if selling then return end
	if not atMerchant then if not quiet then SL.Print("open a vendor first.") end return end
	local list, worth = JunkInBags()
	if #list == 0 then if not quiet then SL.Print("no junk to sell.") end return end
	selling = { list = list, i = 0, n = #list, worth = worth, tries = 1 }
	Sell()
	seller:Show()
end

-- ------------------------------------------------------------------------------------------------
-- the two lists, as a menu: click a line to take it off
-- ------------------------------------------------------------------------------------------------
local menuFrame = CreateFrame("Frame", "ShaggyLootJunkMenu", UIParent, "UIDropDownMenuTemplate")
local MENU_MAX = 22

local function ListMenu(m, title, list, none)
	m[#m + 1] = { text = title, isTitle = true, notCheckable = true }
	local ids = {}
	for id in pairs(list) do ids[#ids + 1] = id end
	table.sort(ids, function(a, b)
		local na, nb = GetItemInfo(a) or "", GetItemInfo(b) or ""
		if na ~= nb then return na < nb end
		return a < b
	end)
	for i, id in ipairs(ids) do
		if i > MENU_MAX then
			m[#m + 1] = { text = "... and " .. (#ids - MENU_MAX) .. " more", notCheckable = true, disabled = true }
			break
		end
		local name, _, quality = GetItemInfo(id)
		local r, g, b = SL.QualityColor(quality or 1)
		m[#m + 1] = { text = name or ("item " .. id), notCheckable = true, colorCode = string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255),
			func = function()
				list[id] = nil
				SL.Print((name or ("item " .. id)) .. " is off the list.")
				Changed()
			end }
	end
	if #ids == 0 then m[#m + 1] = { text = none, notCheckable = true, disabled = true } end
end

function SL.JunkMenu()
	local junk, keep, safe = Lists()
	local m = {}
	ListMenu(m, "Junk list (click to take off)", junk, "(nothing: Ctrl + right-click an item in your bags)")
	ListMenu(m, "Kept grey items (click to take off)", keep, "(nothing)")
	ListMenu(m, "Protected items (click to take off)", safe, "(nothing: Alt + right-click an item in your bags)")
	m[#m + 1] = { text = CANCEL or "Cancel", notCheckable = true, func = function() end }
	EasyMenu(m, menuFrame, "cursor", 0, 0, "MENU")
end

-- ------------------------------------------------------------------------------------------------
-- the button on the vendor window
-- ------------------------------------------------------------------------------------------------
local MIDDLE, ROW_Y, STEP = 97, 89, 36   -- the middle of the panel the buttons are in, and from one button to the next
local button

-- the repair buttons first, then Sell junk: right of the guild's repair button, or where that would be without one. The
-- game puts its own back each time it draws the page, so this runs after it
local function Row()
	if not button or not button:IsShown() then return end
	if MerchantFrame.selectedTab and MerchantFrame.selectedTab ~= 1 then return end
	local repairs = CanMerchantRepair() and (CanGuildBankRepair() and 3 or 2) or 0
	-- (as many as there are, in the middle of the panel; 4: the gap between two)
	local ROW_X = MIDDLE - ((repairs + 1) * STEP - 4) / 2
	button:SetPoint("BOTTOMLEFT", MerchantFrame, "BOTTOMLEFT", ROW_X + repairs * STEP, ROW_Y)
	button.head:SetPoint("CENTER", MerchantFrame, "BOTTOMLEFT", ROW_X + repairs * STEP + 15.25, 129)
	if repairs == 0 then return end
	for _, b in ipairs({ MerchantRepairItemButton, MerchantRepairAllButton }) do b:SetWidth(32) b:SetHeight(32) end
	MerchantRepairItemButton:SetPoint("RIGHT", MerchantRepairAllButton, "LEFT", 32 - STEP, 0)
	MerchantRepairAllButton:SetPoint("BOTTOMRIGHT", MerchantFrame, "BOTTOMLEFT", ROW_X + STEP + 32, ROW_Y)
	MerchantRepairText:ClearAllPoints()
	MerchantRepairText:SetPoint("CENTER", MerchantFrame, "BOTTOMLEFT", ROW_X + (repairs * STEP - 4) / 2 - (repairs == 2 and 4 or 2), 129)   -- (a little left: clear of "Sell Junk")
end

local function MakeButton()
	if button or not MerchantFrame then return end
	button = CreateFrame("Button", "ShaggyLootJunkButton", MerchantFrame)
	button:SetWidth(32) button:SetHeight(32)
	-- (Row() puts it in its place)
	button:SetPoint("BOTTOMLEFT", MerchantFrame, "BOTTOMLEFT", MIDDLE - 16, ROW_Y)
	button:SetFrameLevel((MerchantFrame:GetFrameLevel() or 1) + 6)
	-- the frame of the game's own repair button: its hammer picture, with the hammer covered in the black behind it
	local frame = button:CreateTexture(nil, "BACKGROUND")
	frame:SetTexture([[Interface\MerchantFrame\UI-Merchant-RepairIcons]])
	frame:SetTexCoord(0, 0.28125, 0, 0.5625)
	frame:SetAllPoints()
	local black = button:CreateTexture(nil, "BORDER")
	black:SetTexture(0, 0, 0, 1)
	black:SetPoint("TOPLEFT", 4, -4) black:SetPoint("BOTTOMRIGHT", -4, 3)
	-- the moneybags: the game's "loot all" cursor
	-- (without the 2 empty dots around it, so that it fills the frame and does not lie over the gold)
	local dot = 0.9
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture([[Interface\Cursor\LootAll]])
	icon:SetTexCoord(2 / 32, 30 / 32, 2 / 32, 30 / 32)
	icon:SetWidth(28 * dot) icon:SetHeight(28 * dot)
	icon:SetPoint("CENTER")
	button.icon = icon
	-- its top left corner has the cursor's arrow point, a triangle of 10 dots: covered row by row
	for y = 0, 9 do
		local t = button:CreateTexture(nil, "OVERLAY")
		t:SetTexture(0, 0, 0, 1)
		t:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, -y * dot)
		t:SetWidth((10 - y) * dot) t:SetHeight(dot * 1.2)
	end
	-- a header like "Repair Items" beside it
	local head = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	head:SetPoint("CENTER", MerchantFrame, "BOTTOMLEFT", MIDDLE, 129)
	head:SetText("Sell Junk")
	button.head = head
	button:SetPushedTexture([[Interface\Buttons\UI-Quickslot-Depress]])
	button:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:SetScript("OnClick", function(self, mouse)
		if mouse == "RightButton" then SL.JunkMenu() else SL.SellJunk() end
	end)
	button:SetScript("OnEnter", function(self)
		local list, total = JunkInBags()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Sell junk")
		if #list > 0 then
			GameTooltip:AddLine(#list .. (#list == 1 and " item" or " items") .. ", worth " .. SL.Money(total), 1, 1, 1)
		else
			GameTooltip:AddLine("Nothing to sell.", 0.7, 0.7, 0.7)
		end
		GameTooltip:AddLine("Grey items, and what is on your junk list.", 0.7, 0.7, 0.7, true)
		GameTooltip:AddLine("Ctrl + right-click an item in your bags to put it on the list (a grey one: to keep it).", 0.7, 0.7, 0.7, true)
		GameTooltip:AddLine("Right-click: the lists.", 0.7, 0.7, 0.7)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	hooksecurefunc("MerchantFrame_Update", function() SL.JunkButtonUpdate() end)   -- also on a change of tab
end

function SL.JunkButtonUpdate()
	if not button then return end
	-- the buyback page has goods where the row is
	if SL.DB().junkButton == false or (MerchantFrame.selectedTab or 1) ~= 1 then button:Hide() return end
	button:Show()
	-- in whatever font "Repair Items" has now
	local font, size, flags = MerchantRepairText:GetFont()
	if font then button.head:SetFont(font, size, flags) end
	Row()
	local some = #JunkInBags() > 0
	if some then button:Enable() else button:Disable() end
	button.icon:SetDesaturated(not some)
	button.icon:SetAlpha(some and 1 or 0.5)
end

-- ------------------------------------------------------------------------------------------------
-- marking: Ctrl + right-click in the bags; and what the tooltip says
-- ------------------------------------------------------------------------------------------------
tinsert(SL.onLogin, function()
	local db = SL.DB()
	if db.autoSell == nil then db.autoSell = false end
	if db.junkButton == nil then db.junkButton = true end
	if db.junkTip == nil then db.junkTip = true end
	if db.protect == nil then db.protect = true end
	Lists()

	if ContainerFrameItemButton_OnModifiedClick then
		hooksecurefunc("ContainerFrameItemButton_OnModifiedClick", function(self, mouse)
			if mouse ~= "RightButton" or IsShiftKeyDown() or (IsControlKeyDown() and true or false) == (IsAltKeyDown() and true or false) then return end   -- (Ctrl or Alt, not both)
			local parent = self and self.GetParent and self:GetParent()
			local bag, slot = parent and parent:GetID(), self:GetID()
			local link = bag and slot and GetContainerItemLink(bag, slot)
			if not link then return end
			if IsAltKeyDown() then SL.ToggleProtected(link) else SL.ToggleJunk(link) end
		end)
	end

	-- the tooltip belongs to an item lying in a bag, where Ctrl + right-click works
	local function InBag(tip, link)
		local b = tip:GetOwner()
		local p = b and b.GetParent and b:GetParent()
		local bag, slot = p and p.GetID and p:GetID(), b and b.GetID and b:GetID()
		return bag and slot and bag >= 0 and bag <= 4 and slot > 0 and GetContainerItemLink(bag, slot) == link
	end
	local function Tip(tip)
		if tip.shaggyJunkLine then return end
		local _, link = tip:GetItem()
		if not link then return end
		local mark, line = SL.JunkMark(link), nil
		-- (a protected item always says so, whatever the setting for the junk lines)
		if mark == "safe" then
			tip.shaggyJunkLine = true
			tip:AddLine(InBag(tip, link) and "Protected from selling (Alt+Right Click to allow)" or "Protected from selling", 0.4, 0.8, 1)
			tip:Show()
			return
		end
		if not SL.DB().junkTip then return end
		if InBag(tip, link) then
			local _, _, quality, _, _, _, _, _, _, _, price = GetItemInfo(link)
			if mark == "junk" then line = "Ctrl+Right Click to remove item from junk list"
			elseif mark == "keep" then line = "Ctrl+Right Click to sell item as junk again"
			elseif (price or 0) <= 0 then return   -- no vendor buys it
			elseif quality == 0 then line = "Ctrl+Right Click to keep item (grey: sold as junk)"
			else line = "Ctrl+Right Click to add item to junk list" end
		elseif mark == "junk" then line = "On your junk list: sold with Sell junk"
		elseif mark == "keep" then line = "Kept: Sell junk leaves it alone"
		else return end
		tip.shaggyJunkLine = true
		tip:AddLine(line, 0.62, 0.62, 0.62)
		tip:Show()
	end
	for _, tip in ipairs({ GameTooltip, ItemRefTooltip }) do
		if tip then
			tip:HookScript("OnTooltipSetItem", Tip)
			tip:HookScript("OnTooltipCleared", function(t) t.shaggyJunkLine = nil end)
		end
	end

	SL.On("MERCHANT_SHOW", function()
		atMerchant = true
		asked = nil
		BuyBackCount()
		MakeButton()
		SL.JunkButtonUpdate()
		if SL.DB().autoSell then SL.SellJunk(true) end
	end)
	SL.On("MERCHANT_CLOSED", function() atMerchant = false end)
	SL.On("BAG_UPDATE", function() Sold() if atMerchant and not selling then SL.JunkButtonUpdate() end end)
	SL.On("MERCHANT_UPDATE", Sold)
end)
