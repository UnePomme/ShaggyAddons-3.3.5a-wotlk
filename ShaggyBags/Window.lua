-- ShaggyBags: the bag window and the bank window
local SB = ShaggyBags
if not SB or SB.windows then return end
SB.windows = {}

local floor = math.floor
SB.SIZE_MIN, SB.SIZE_MAX = 20, 64
local EMPTY = [[Interface\PaperDoll\UI-Backpack-EmptySlot]]
local nButtons = 0

-- ------------------------------------------------------------------------------------------------
-- search: every word must match. Words: part of the name, type or subtype; q:rare or q:3; ilvl>200, ilvl<100
-- ------------------------------------------------------------------------------------------------
local QUALITY = { poor = 0, grey = 0, gray = 0, common = 1, white = 1, uncommon = 2, green = 2, rare = 3, blue = 3,
	epic = 4, purple = 4, legendary = 5, orange = 5, heirloom = 7 }

local function Matches(link, text)
	if not text or text == "" then return true end
	if not link then return false end
	local name, _, quality, ilvl, _, kind, sub, _, slot = GetItemInfo(link)
	if not name then return true end   -- not known yet: shown
	local hay = (name .. " " .. (kind or "") .. " " .. (sub or "") .. " " .. (slot and _G[slot] or "")):lower()
	for word in text:lower():gmatch("%S+") do
		local q = word:match("^q:(%w+)$")
		local op, n = word:match("^ilvl([<>]=?)(%d+)$")
		if q then
			local want = tonumber(q) or QUALITY[q]
			if want ~= quality then return false end
		elseif op then
			n = tonumber(n)
			local ok = (op == ">" and ilvl > n) or (op == ">=" and ilvl >= n) or (op == "<" and ilvl < n) or (op == "<=" and ilvl <= n)
			if not ok then return false end
		elseif not hay:find(word, 1, true) then
			return false
		end
	end
	return true
end

-- ------------------------------------------------------------------------------------------------
-- new items: what there was more of since the window was last closed glows until pointed at
-- ------------------------------------------------------------------------------------------------
local seen        -- itemID -> count when the bags were last closed
local glowing = {} -- "bag:slot" -> true

local function CountNow()
	local counts = {}
	for _, bag in ipairs(SB.BAGS) do
		for slot = 1, GetContainerNumSlots(bag) or 0 do
			local id = SB.ItemID(GetContainerItemLink(bag, slot))
			if id then
				local _, n = GetContainerItemInfo(bag, slot)
				counts[id] = (counts[id] or 0) + (n or 1)
			end
		end
	end
	return counts
end

local function MarkNew()
	if not seen then seen = CountNow() return end
	local now = CountNow()
	for _, bag in ipairs(SB.BAGS) do
		for slot = 1, GetContainerNumSlots(bag) or 0 do
			local id = SB.ItemID(GetContainerItemLink(bag, slot))
			if id and (now[id] or 0) > (seen[id] or 0) then glowing[bag .. ":" .. slot] = true end
		end
	end
	-- (what was counted now has been marked: the next look marks only what came after it. Without this, a glow
	-- you had pointed away came back the next time the window was drawn, such as on opening the auction house)
	seen = now
end

-- ------------------------------------------------------------------------------------------------
-- slots. Live ones are the game's bag buttons (they use, move and split items as the game's own bags do);
-- the ones for another character or a bank away from the banker only show what is there.
-- ------------------------------------------------------------------------------------------------
local function Decorate(b)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints()
	b.bg:SetTexture(EMPTY)
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture([[Interface\Buttons\UI-ActionButton-Border]])
	b.border:SetBlendMode("ADD")
	b.border:SetPoint("CENTER")
	b.border:Hide()
	b.quest = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.quest:SetPoint("TOPLEFT", 2, -2)
	b.quest:SetText("|cffffd100!|r")
	b.quest:Hide()
	b.junk = b:CreateTexture(nil, "OVERLAY")
	b.junk:SetTexture([[Interface\MoneyFrame\UI-GoldIcon]])
	b.junk:SetWidth(12) b.junk:SetHeight(12)
	b.junk:SetPoint("TOPLEFT", 2, -2)
	b.junk:Hide()
	b.level = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	b.level:SetPoint("TOPRIGHT", -1, -2)
	-- a light red wash over what this character cannot use
	b.red = b:CreateTexture(nil, "ARTWORK")
	b.red:SetAllPoints()
	b.red:SetTexture(1, 0.1, 0.1, 0.35)
	b.red:Hide()
	b.glow = b:CreateTexture(nil, "OVERLAY")
	b.glow:SetTexture([[Interface\Buttons\CheckButtonHilight]])
	b.glow:SetBlendMode("ADD")
	b.glow:SetAllPoints()
	b.glow:Hide()
end

-- ------------------------------------------------------------------------------------------------
-- what this character cannot use: the game writes the reason in red in the item's tooltip (class, level,
-- skill, "Already known"...), so a hidden tooltip is read. Remembered per item until something changes.
-- ------------------------------------------------------------------------------------------------
local scanTip = CreateFrame("GameTooltip", "ShaggyBagsScan", nil, "GameTooltipTemplate")
scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
local cannot = {}

local function IsRed(fs)
	if not fs or not fs.GetText then return false end
	local t = fs:GetText()
	if not t or t == "" then return false end
	if fs.IsShown and not fs:IsShown() then return false end
	local r, g, b = fs:GetTextColor()
	return type(r) == "number" and r > 0.9 and g < 0.2 and b < 0.2
end

local function CannotUse(bag, slot, link, tab)
	if not link then return false end
	local known = cannot[link]
	if known ~= nil then return known end
	scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
	scanTip:ClearLines()
	if tab then
		scanTip:SetGuildBankItem(tab, slot)
	elseif bag == -1 then
		scanTip:SetInventoryItem("player", BankButtonIDToInvSlotID(slot))
	else
		scanTip:SetBagItem(bag, slot)
	end
	local n = tonumber(scanTip:NumLines()) or 0
	if n == 0 then return false end      -- not filled in yet: asked again next time
	local red = false
	for i = 2, n do
		if IsRed(_G["ShaggyBagsScanTextLeft" .. i]) or IsRed(_G["ShaggyBagsScanTextRight" .. i]) then red = true break end
	end
	cannot[link] = red
	return red
end

local function ForgetUsable()
	wipe(cannot)
	if SB.Changed then SB.Changed(-99) end
end
for _, e in ipairs({ "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB", "TRADE_SKILL_UPDATE", "UPDATE_FACTION" }) do
	SB.On(e, ForgetUsable)
end

-- (tab: of the guild bank, which has no bag)
local function Marks(b, link, quality, bag, slot, tab)
	local db = SB.DB()
	local q, ilvl, kind, equip, _
	if link then _, _, q, ilvl, _, kind, _, _, equip = GetItemInfo(link) end
	q = quality or q
	if db.quality and link and q and q >= 2 then
		local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
		if c then b.border:SetVertexColor(c.r, c.g, c.b, 0.9) b.border:Show() else b.border:Hide() end
	else
		b.border:Hide()
	end
	local quest = false
	if db.quest and link and bag and GetContainerItemQuestInfo then
		local isQuest, questID = GetContainerItemQuestInfo(bag, slot)
		quest = (isQuest or questID) and true or false
	end
	if db.quest and link and not quest and kind == "Quest" then quest = true end
	if quest then b.quest:Show() b.border:SetVertexColor(1, 0.82, 0, 0.9) b.border:Show() else b.quest:Hide() end
	if db.junkMark and link and SB.IsJunk(link) then b.junk:Show() else b.junk:Hide() end
	if db.ilvl and link and equip and equip ~= "" and ilvl and ilvl > 1 and equip ~= "INVTYPE_BAG" then
		b.level:SetText(ilvl)
	else
		b.level:SetText("")
	end
	if db.newGlow and bag and glowing[bag .. ":" .. slot] and link then b.glow:Show() else b.glow:Hide() end
	if db.unusable and (bag or tab) and link and CannotUse(bag, slot, link, tab) then b.red:Show() else b.red:Hide() end
end

local function LiveEnter(self)
	local bag, slot = self:GetParent():GetID(), self:GetID()
	glowing[bag .. ":" .. slot] = nil
	self.glow:Hide()
	if bag == -1 then
		-- the bank's own slots are shown as the character's inventory slots
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(slot))
		GameTooltip:Show()
		if CursorUpdate then CursorUpdate(self) end
	else
		ContainerFrameItemButton_OnEnter(self)
	end
end

local function NewLive(holder)
	nButtons = nButtons + 1
	local b = CreateFrame("Button", "ShaggyBagsItem" .. nButtons, holder, "ContainerFrameItemButtonTemplate")
	Decorate(b)
	b:SetScript("OnEnter", LiveEnter)
	b.live = true
	return b
end

local function CachedEnter(self)
	if not self.link then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetHyperlink(self.link)
	if (self.count or 1) > 1 then GameTooltip:AddLine("x" .. self.count, 1, 1, 1) end
	GameTooltip:Show()
end

local function NewCached(parent)
	local b = CreateFrame("Button", nil, parent)
	b.icon = b:CreateTexture(nil, "BORDER")
	b.icon:SetAllPoints()
	b.count = 1
	b.countText = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.countText:SetPoint("BOTTOMRIGHT", -2, 2)
	Decorate(b)
	b:SetScript("OnEnter", CachedEnter)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", function(self)
		if self.link and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then ChatEdit_InsertLink(self.link) end
	end)
	return b
end

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local Window = {}
Window.__index = Window

local function Button(parent, text, w, onClick, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	if tip then
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

function Window:Create()
	local isBank, isGuild = self.kind == "bank", self.kind == "guild"
	local f = CreateFrame("Frame", isBank and "ShaggyBagsBank" or isGuild and "ShaggyBagsGuild" or "ShaggyBagsBags", UIParent)
	self.frame = f
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(fr)
		fr:StopMovingOrSizing()
		local db = SB.DB()
		db.pos = db.pos or {}
		db.pos[self.kind] = { fr:GetLeft(), fr:GetTop() }
		SB.KeepLayout()
	end)
	f:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	f:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	tinsert(UISpecialFrames, f:GetName())
	f:Hide()
	f:SetScript("OnShow", function() self:Update() end)
	f:SetScript("OnHide", function()
		if self.kind == "bags" then seen = CountNow() wipe(glowing) end
		if self.kind == "bank" and SB.atBank then CloseBankFrame() end
		if self.Closed then self:Closed() end
		self.viewing = nil
	end)

	-- title: whose bags (click for another character)
	self.who = CreateFrame("Button", nil, f)
	self.who:SetHeight(20)
	self.who:SetPoint("TOPLEFT", 10, -8)
	self.who.text = self.who:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	self.who.text.skinSize = 20       -- (as large as the headings of the other windows)
	self.who.text:SetPoint("LEFT")
	self.who:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	self.who:SetScript("OnClick", function(_, mouse) self:NextChar(mouse == "RightButton" and -1 or 1) end)
	self.who:SetScript("OnEnter", function(b)
		GameTooltip:SetOwner(b, "ANCHOR_TOP")
		GameTooltip:AddLine(isGuild and "Away from the guild bank: click for another guild whose bank you have seen" or "Click: your other characters' " .. (isBank and "bank" or "bags") .. " (right-click goes back)", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	self.who:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	self.gear = CreateFrame("Button", nil, f)
	self.gear:SetWidth(18) self.gear:SetHeight(18)
	self.gear:SetPoint("RIGHT", close, "LEFT", -2, 0)
	self.gear:SetNormalTexture([[Interface\Icons\INV_Misc_Gear_01]])
	self.gear:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	self.gear:SetScript("OnClick", function() ShaggyBags_Options() end)

	-- search and sort
	self.search = CreateFrame("EditBox", f:GetName() .. "Search", f, "InputBoxTemplate")
	self.search:SetHeight(20)
	self.search:SetAutoFocus(false)
	self.search:SetPoint("TOPLEFT", 14, -32)
	self.search:SetScript("OnTextChanged", function(eb) self.filter = eb:GetText() self:Paint() end)
	self.search:SetScript("OnEscapePressed", function(eb) eb:SetText("") eb:ClearFocus() end)
	self.search:SetScript("OnEnterPressed", function(eb) eb:ClearFocus() end)
	self.searchHint = self.search:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	self.searchHint:SetPoint("LEFT", 4, 0)
	self.searchHint:SetText("Search (q:rare  ilvl>200)")
	self.search:SetScript("OnEditFocusGained", function() self.searchHint:Hide() end)
	self.search:SetScript("OnEditFocusLost", function(eb) if (eb:GetText() or "") == "" then self.searchHint:Show() end end)
	self.sort = Button(f, "Sort", 60, function()
		if isGuild then SB.SortGuild(self:Tab()) elseif SB.Sort then SB.Sort(isBank and SB.BANK or SB.BAGS) end
	end, isGuild and "Sorts this tab: stacks what can be stacked, then by kind, quality, item level and name. It takes a while; click again to stop. It shows in no log and costs no withdrawals." or
		"Stack what can be stacked, then sort by kind, quality, item level and name. Special bags (soul, herb...) are left alone.")
	-- in the bank Sort sits beside the search; in your bags Keys does, and Sort is at the bottom (below)
	if isBank or isGuild then
		self.sort:SetPoint("TOPRIGHT", -12, -31)
		self.search:SetPoint("RIGHT", self.sort, "LEFT", -8, 0)
	end

	-- the bag slots
	self.bagRow = CreateFrame("Frame", nil, f)
	self.bagRow:SetHeight(30)
	self.bagRow:SetWidth(240)     -- a frame without a width is not drawn, nor is anything in it
	self.bagRow:SetPoint("TOPLEFT", 12, -58)
	self.bagButtons = {}

	self.grid = CreateFrame("Frame", nil, f)
	self.holders = {}

	-- underneath: free slots, gold, keyring / bank slot, junk
	self.free = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	self.free:SetPoint("BOTTOMLEFT", 12, 12)
	self.money = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	self.money:SetPoint("BOTTOMRIGHT", -22, 12)
	if isBank then
		self.buy = Button(f, "Buy bag slot", 110, function()
			local cost = GetBankSlotCost()
			if cost and StaticPopup_Show("CONFIRM_BUY_BANK_SLOT") then
				-- the game's own confirm window, with its price
			end
		end, "The next bank bag slot (the game asks to confirm the price).")
		self.buy:SetPoint("BOTTOM", f, "BOTTOM", 0, 14)     -- (its lower edge level with the texts beside it)
	elseif isGuild then
		self:Parts()
	else
		self.keys = Button(f, "Keys", 60, function() self.showKeys = not self.showKeys self:Update() end, "Show or hide the keyring.")
		self.keys:SetPoint("TOPRIGHT", -12, -31)
		self.search:SetPoint("RIGHT", self.keys, "LEFT", -8, 0)
		self.sort:SetPoint("BOTTOM", f, "BOTTOM", 0, 14)     -- (its lower edge level with the texts beside it)
	end
	if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(f) end

	-- the corner to drag, any way: wider gives more columns, taller fewer, and the slots take the biggest size
	-- at which every one of them fits the shape asked for. The window then closes up around them.
	local grip = CreateFrame("Button", nil, f)
	self.grip = grip
	grip.shaggyNoDress = true
	grip:SetWidth(16) grip:SetHeight(16)
	grip:SetPoint("BOTTOMRIGHT", -2, 2)
	grip:SetFrameLevel((f:GetFrameLevel() or 1) + 10)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip:SetScript("OnEnter", function(g)
		GameTooltip:SetOwner(g, "ANCHOR_TOP")
		GameTooltip:AddLine("Drag to resize: wider, taller, bigger or smaller", 1, 1, 1)
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	local function Cursor()
		local scale = f:GetEffectiveScale() or 1
		if scale <= 0 then scale = 1 end
		local x, y = GetCursorPosition()
		return (x or 0) / scale, (y or 0) / scale
	end
	local function Sizing(g)
		local left, top = f:GetLeft(), f:GetTop()
		if not (left and top) then return end
		local cx, cy = Cursor()
		local db = SB.DB()
		local gap = db.spacing or 2
		local n = math.max(1, #self:Slots())
		-- the room for the grid in the shape asked for (12 at each side; the title rows above, 44 underneath)
		local w = (cx + g.grabX - left) - 24
		local h = (top - (cy - g.grabY)) - (self.top or 58) - 44
		-- the biggest slots that fit; between equals, the columns whose width is nearest the one asked for
		local bestCols, bestSize, bestOff
		for cols = 4, math.min(30, math.max(4, n)) do
			local rows = math.ceil(n / cols)
			local size = floor(math.min((w + gap) / cols - gap, (h + gap) / rows - gap))
			if size > SB.SIZE_MAX then size = SB.SIZE_MAX end
			if size < SB.SIZE_MIN then size = SB.SIZE_MIN end
			local off = math.abs(cols * (size + gap) - gap - w)
			if not bestSize or size > bestSize or (size == bestSize and off < bestOff) then
				bestCols, bestSize, bestOff = cols, size, off
			end
		end
		local colKey = isBank and "bankColumns" or isGuild and "guildColumns" or "columns"
		local sizeKey = isBank and "bankSize" or isGuild and "guildSize" or "size"
		-- the window itself follows the mouse (the slots take the biggest size that fits, in its middle). With
		-- "follows the mouse" off it is as it was: the window is only ever as large as its slots.
		if db.freeResize ~= false then
			db.free = db.free or {}
			db.free[self.kind] = { floor(math.max(self.least or 300, w + 24)), floor(math.max(120, h + (self.top or 58) + 44)) }
		end
		if db[colKey] ~= bestCols or db[sizeKey] ~= bestSize then
			db[colKey], db[sizeKey] = bestCols, bestSize
			self:Update()
		elseif db.freeResize ~= false then
			self:Fit()
		end
	end
	grip:SetScript("OnMouseDown", function(g, mouse)
		if mouse ~= "LeftButton" or InCombatLockdown() then return end
		-- held by its top left corner while it is sized, so that corner stays put
		local left, top = f:GetLeft(), f:GetTop()
		if not (left and top) then return end
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		local cx, cy = Cursor()
		g.grabX = (f:GetRight() or left) - cx
		g.grabY = cy - (f:GetBottom() or top)
		g:SetScript("OnUpdate", Sizing)
	end)
	grip:SetScript("OnMouseUp", function(g)
		g:SetScript("OnUpdate", nil)
		local db = SB.DB()
		db.pos = db.pos or {}
		if f:GetLeft() then db.pos[self.kind] = { f:GetLeft(), f:GetTop() } end
		SB.KeepLayout()
	end)
	grip:SetScript("OnHide", function(g) g:SetScript("OnUpdate", nil) end)
end

-- whose bags are shown: this character, or another one (read-only)
function Window:Owner() return self.viewing or SB.Me() end
function Window:IsLive()
	if self.viewing and self.viewing ~= SB.Me() then return false end
	if self.kind == "bank" then return SB.atBank end
	return true
end

function Window:NextChar(step)
	local chars = SB.Chars()
	local cur = self:Owner()
	local idx = 1
	for i, n in ipairs(chars) do if n == cur then idx = i end end
	idx = ((idx - 1 + step) % #chars) + 1
	self.viewing = chars[idx]
	if self.viewing == SB.Me() then self.viewing = nil end
	self:Update()
end

local function BagList(self)
	local list = {}
	for _, bag in ipairs(self.kind == "bank" and SB.BANK or SB.BAGS) do list[#list + 1] = bag end
	if self.kind == "bags" and self.showKeys then list[#list + 1] = SB.KEYRING end
	return list
end

-- the bag buttons above the grid
local function BagButton(self, i)
	local b = self.bagButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, self.bagRow)
	b:SetWidth(26) b:SetHeight(26)
	b:SetPoint("LEFT", (i - 1) * 30, 0)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.off = b:CreateTexture(nil, "OVERLAY")
	b.off:SetAllPoints()
	b.off:SetTexture(0, 0, 0, 0.6)
	b:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnClick", function(btn)
		local live = self:IsLive()
		if live and CursorHasItem() and btn.inv then PutItemInBag(btn.inv) return end
		local hidden = SB.DB().hidden
		hidden[btn.bag] = not hidden[btn.bag] or nil
		self:Update()
	end)
	b:SetScript("OnDragStart", function(btn)
		if self:IsLive() and btn.inv and not InCombatLockdown() then PickupBagFromSlot(btn.inv) end
	end)
	b:SetScript("OnReceiveDrag", function(btn) if self:IsLive() and btn.inv then PutItemInBag(btn.inv) end end)
	b:SetScript("OnEnter", function(btn)
		GameTooltip:SetOwner(btn, "ANCHOR_TOP")
		if btn.bag == 0 then GameTooltip:AddLine(BACKPACK_TOOLTIP or "Backpack")
		elseif btn.bag == -1 then GameTooltip:AddLine("Bank")
		elseif btn.link then GameTooltip:SetHyperlink(btn.link)
		else GameTooltip:AddLine(btn.locked and "Bank bag slot not bought yet" or "Empty bag slot") end
		GameTooltip:AddLine("Click: hide or show its items", .7, .7, .7)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	self.bagButtons[i] = b
	return b
end

function Window:UpdateBagRow()
	local db = SB.DB()
	if not db.bagRow then self.bagRow:Hide() return 0 end
	self.bagRow:Show()
	local live = self:IsLive()
	local c = SB.Char(self:Owner())
	local bags = self.kind == "bank" and SB.BANK or SB.BAGS
	local bought = self.kind == "bank" and live and GetNumBankSlots() or nil
	for i, bag in ipairs(bags) do
		local b = BagButton(self, i)
		b.bag, b.inv, b.link, b.locked = bag, nil, nil, nil
		local tex
		if bag == 0 then tex = [[Interface\Buttons\Button-Backpack-Up]]
		elseif bag == -1 then tex = [[Interface\Icons\INV_Box_02]]
		elseif live then
			b.inv = ContainerIDToInventoryID(bag)
			tex = GetInventoryItemTexture("player", b.inv)
			b.link = GetInventoryItemLink("player", b.inv)
			if bought and bag - 4 > bought then b.locked = true end
		else
			local e = c.bags[bag]
			b.link = e and e.link
			tex = b.link and select(10, GetItemInfo(b.link))
		end
		b.icon:SetTexture(tex or EMPTY)
		if b.locked then b.icon:SetVertexColor(1, 0.2, 0.2) else b.icon:SetVertexColor(1, 1, 1) end
		if db.hidden[bag] then b.off:Show() else b.off:Hide() end
		b:Show()
	end
	for i = #bags + 1, #self.bagButtons do self.bagButtons[i]:Hide() end
	return 32
end

-- every slot that is shown, in order
function Window:Slots()
	local db = SB.DB()
	local live = self:IsLive()
	local c = SB.Char(self:Owner())
	local out = {}
	for _, bag in ipairs(BagList(self)) do
		if not db.hidden[bag] then
			local size
			if live then size = GetContainerNumSlots(bag) or 0
			else size = c.bags[bag] and c.bags[bag].size or 0 end
			for slot = 1, size do out[#out + 1] = { bag, slot } end
		end
	end
	if db.reverse then
		local r = {}
		for i = #out, 1, -1 do r[#r + 1] = out[i] end
		out = r
	end
	return out
end

function Window:Holder(bag)
	local h = self.holders[bag]
	if not h then
		h = CreateFrame("Frame", nil, self.grid)
		h:SetID(bag)
		h:SetAllPoints(self.grid)
		h.buttons = {}
		self.holders[bag] = h
	end
	return h
end

-- In a fight the game does not let an addon make, move, show or hide its item buttons. So the slots are made and
-- laid out ahead of time (at login and whenever a fight ends, also with the window closed: Update(true)), and in a
-- fight a slot that is already in place is left as it is.
local function Held(b)
	return InCombatLockdown() and b.IsProtected and b:IsProtected() and true or false
end

function Window:Update(ahead)
	local f = self.frame
	if not f or not (ahead or f:IsShown()) then return end
	local db = SB.DB()
	local live = self:IsLive()
	local owner = self:Owner()
	if self.kind == "bags" and f:IsShown() then MarkNew() end
	self.who.text:SetText(owner .. (self.kind == "bank" and "'s bank" or "'s bags") .. (live and "" or "  |cff999999(not here)|r"))
	self.who:SetWidth((self.who.text:GetStringWidth() or 100) + 4)
	if self.sort then if live then self.sort:Enable() else self.sort:Disable() end end
	local top = 58 + self:UpdateBagRow()
	self.top = top
	local size, gap = (self.kind == "bank" and db.bankSize) or db.size or 37, db.spacing or 2
	-- the stack count shrinks with small slots (it would cover the icon)
	local countFont = math.max(8, math.min(14, floor(14 * size / 37 + 0.5)))
	local cols = math.max(4, (self.kind == "bank" and db.bankColumns or db.columns) or 12)
	local slots = self:Slots()
	-- hide every button, then lay out the ones in use
	for _, h in pairs(self.holders) do for _, b in pairs(h.buttons) do if not Held(b) then b:Hide() end end end
	self.cached = self.cached or {}
	for _, b in ipairs(self.cached) do b:Hide() end
	self.shown = {}
	local nCached = 0
	for i, s in ipairs(slots) do
		local bag, slot = s[1], s[2]
		local b
		if live then
			local h = self:Holder(bag)
			b = h.buttons[slot]
			if not b then
				b = NewLive(h) b:SetID(slot) h.buttons[slot] = b
			end
		else
			nCached = nCached + 1
			b = self.cached[nCached]
			if not b then b = NewCached(self.grid) self.cached[nCached] = b end
		end
		if b and Held(b) then
			-- in a fight: it stays where it was put before the fight
			b.bag, b.slot = bag, slot
			self.shown[#self.shown + 1] = b
		elseif b then
			local col, row = (i - 1) % cols, floor((i - 1) / cols)
			b:ClearAllPoints()
			b:SetWidth(size) b:SetHeight(size)
			-- the game's slot art is drawn for a 37 slot: kept in step
			local art = b.live and b.GetNormalTexture and b:GetNormalTexture()
			if art and art.SetWidth then art:SetWidth(size * 64 / 37) art:SetHeight(size * 64 / 37) end
			local ct = b.live and b.GetName and b:GetName() and rawget(_G, b:GetName() .. "Count") or b.countText
			if ct and ct.SetFont then SB.CountLook(ct, math.min(22, floor(countFont * 4 / 3 + 0.5))) end
			b:SetPoint("TOPLEFT", self.grid, "TOPLEFT", col * (size + gap), -row * (size + gap))
			b.bag, b.slot = bag, slot
			b:Show()
			self.shown[#self.shown + 1] = b
		end
	end
	local rows = math.max(1, math.ceil(#slots / cols))
	self.geo = { cols * (size + gap) - gap, rows * (size + gap) - gap, top }
	self:Fit()
	self:Paint()
	self:Footer()
end

-- the window's size, and where the slots sit in it. The window is as large as its slots need; or, when its corner
-- has been pulled (and "follows the mouse" is on), the size it was pulled to, with the slots in the middle.
function Window:Fit()
	local f, geo = self.frame, self.geo
	if not f or not geo then return end
	local gw, gh, top = geo[1], geo[2], geo[3]
	local w, h = math.max(gw + 24, self.least or 300), top + gh + 44
	local db = SB.DB()
	local free = db.freeResize ~= false and db.free and db.free[self.kind]
	local ox, oy = 0, 0
	if free then
		w, h = math.max(w, free[1]), math.max(h, free[2])
		ox, oy = floor((w - 24 - gw) / 2), floor((h - top - 44 - gh) / 2)
	end
	self.grid:ClearAllPoints()
	self.grid:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + ox, -top - oy)
	self.grid:SetWidth(gw)
	self.grid:SetHeight(gh)
	f:SetWidth(w)
	f:SetHeight(h)
end

-- what is in each slot, and the marks on it
function Window:Paint()
	if not self.shown then return end
	local live = self:IsLive()
	local c = not live and SB.Char(self:Owner())
	for _, b in ipairs(self.shown) do
		local link, count, quality
		if live then
			local tex, n, locked, q, _, _, l = GetContainerItemInfo(b.bag, b.slot)
			link, count, quality = l or GetContainerItemLink(b.bag, b.slot), n, q
			SetItemButtonTexture(b, tex)
			SetItemButtonCount(b, n or 0)
			SetItemButtonDesaturated(b, locked)
			if ContainerFrame_UpdateCooldown then pcall(ContainerFrame_UpdateCooldown, b.bag, b) end
			if tex then b.bg:Hide() else b.bg:Show() end
		else
			local e = c.bags[b.bag] and c.bags[b.bag].items[b.slot]
			link, count = SB.Cached(e)
			b.link, b.count = link, count or 1
			local tex = link and select(10, GetItemInfo(link))
			b.icon:SetTexture(tex)
			if link and not tex then b.icon:SetTexture([[Interface\Icons\INV_Misc_QuestionMark]]) end
			b.countText:SetText((count or 1) > 1 and count or "")
			if link then b.bg:Hide() else b.bg:Show() end
		end
		local border = math.floor((b:GetWidth() or 37) * 1.75 + 0.5)
		b.border:SetWidth(border) b.border:SetHeight(border)
		Marks(b, link, quality, live and b.bag or nil, b.slot)
		-- the soft shade in the lower right: on every item, with a number or without, so all icons look alike
		if b.shaggyShade then if link then b.shaggyShade:Show() else b.shaggyShade:Hide() end end
		b:SetAlpha(Matches(link, self.filter) and 1 or 0.25)
	end
end

function Window:Footer()
	local live = self:IsLive()
	local c = SB.Char(self:Owner())
	local free, total = 0, 0
	for _, bag in ipairs(self.kind == "bank" and SB.BANK or SB.BAGS) do
		if live then
			local n, fam = GetContainerNumFreeSlots(bag)
			local size = GetContainerNumSlots(bag) or 0
			total = total + size
			if fam == 0 then free = free + (n or 0) end
		else
			local e = c.bags[bag]
			if e then
				total = total + (e.size or 0)
				local used = 0
				for _ in pairs(e.items or {}) do used = used + 1 end
				free = free + (e.size or 0) - used
			end
		end
	end
	local col = free == 0 and "|cffff4040" or free <= 5 and "|cffffd100" or "|cffffffff"
	self.free:SetText(string.format("%s%d|r / %d free", col, free, total))
	local money = live and GetMoney() or c.money
	self.money:SetText(self.kind == "bags" and money and SB.Money(money) or "")
	if self.buy then
		local n, full = GetNumBankSlots()
		if live and not full then
			self.buy:Show()
			self.buy:SetText("Buy bag slot (" .. math.floor((GetBankSlotCost() or 0) / 10000) .. "g)")
		else
			self.buy:Hide()
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the two windows, and opening them
-- ------------------------------------------------------------------------------------------------
-- (what the guild bank's window, Guild.lua, is made of)
SB.parts = { Window = Window, Decorate = Decorate, Marks = Marks, Matches = Matches, NewCached = NewCached, Button = Button, EMPTY = EMPTY }

local function New(kind)
	local w = setmetatable({ kind = kind }, kind == "guild" and SB.GuildWindow or Window)
	w:Create()
	local pos = SB.DB().pos and SB.DB().pos[kind]
	w.frame:ClearAllPoints()
	if pos and pos[1] then
		w.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos[1], pos[2])
	elseif kind == "bags" then
		w.frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -125, 244)
	else
		w.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -110)
	end
	SB.windows[kind] = w
	return w
end

function SB.Window(kind) return SB.windows[kind] or New(kind) end

function SB.Open(kind) local w = SB.Window(kind or "bags") w.frame:Show() w:Update() end
function SB.Close(kind) local w = SB.windows[kind or "bags"] if w then w.frame:Hide() end end
function SB.Toggle(kind)
	local w = SB.Window(kind or "bags")
	if w.frame:IsShown() then w.frame:Hide() else w.frame:Show() end
end
function SB.IsOpen(kind) local w = SB.windows[kind or "bags"] return w and w.frame:IsShown() end

function SB.Refresh()
	for _, w in pairs(SB.windows) do if w.frame:IsShown() then w:Update() end end
end

-- a bag changed: repaint (a new bag or size change lays out again)
local pending = CreateFrame("Frame")
pending:Hide()
pending:SetScript("OnUpdate", function(self)
	self:Hide()
	for _, w in pairs(SB.windows) do
		if w.frame:IsShown() then
			if self.layout then w:Update() else w:Paint() w:Footer() end
		end
	end
	self.layout = nil
end)
-- The count on a slot (its size is a setting, countSize): a little bigger than the game's, white, a one-pixel black shadow, no outline. To make it
-- readable on any icon, a soft shade on every item's icon, darkest in the lower right where the number is (shown
-- or hidden with the item when the slots are painted). The shade is a texture in the number's own layer: the game always draws text over
-- the textures of its layer.
-- Whoever sets the font afterwards (the skin does, the first time the bags open) is put right at once, so the
-- number looks the same the first time and every time after.
-- A number wider than its slot (100, say) is written smaller, so that none of it is lost.
local function CountSize(self, font)
	local size = self.shaggyWant
	if self.shaggyBusy or not size or type(font) ~= "string" then return end
	self.shaggyBusy = true
	size = size * 0.85 * (SB.DB().countSize or 100) / 100
	-- (the look's font draws its letters bigger than its size says)
	if font:lower():find("reliquary", 1, true) then size = size * (ShaggySkin and ShaggySkin.LETTER or 1) end
	self:SetFont(font, size)
	local slot = self:GetParent()
	local room = (slot and slot:GetWidth() or 0) - 5
	local wide = self:GetStringWidth() or 0
	if room > 5 and wide > room then self:SetFont(font, math.max(7, size * room / wide)) end
	self.shaggyBusy = nil
end
function SB.CountLook(ct, want)
	ct.skinSize, ct.shaggyWant = want, want
	if not ct.shaggyShade then
		local parent = ct.GetParent and ct:GetParent()
		if parent and parent.CreateTexture then
			local shade = parent:CreateTexture(nil, ct.GetDrawLayer and ct:GetDrawLayer() or "ARTWORK")
			-- media\CountShade.tga: black, a soft round cloud with no edge anywhere: darkest in the lower right
			-- behind the number, gone by the left side and by the upper half of the icon
			shade:SetTexture([[Interface\AddOns\ShaggyBags\media\CountShade]])
			shade:SetPoint("TOPLEFT", parent, "TOPLEFT", 1, -1)
			shade:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -1, 1)
			shade:Hide()
			ct.shaggyShade = shade
			parent.shaggyShade = shade
		end
	end
	if not ct.shaggyFontHook and hooksecurefunc then
		ct.shaggyFontHook = true
		-- a pixel further right and down than the game has it
		local p, rel, rp, x, y = ct:GetPoint(1)
		if p then ct:SetPoint(p, rel, rp, (x or 0) + 1, (y or 0) - 1) end
		hooksecurefunc(ct, "SetFont", function(self, font) CountSize(self, font) end)
		hooksecurefunc(ct, "SetText", function(self)
			local text = self:GetText()
			if text ~= self.shaggyText then self.shaggyText = text CountSize(self, (self:GetFont())) end
		end)
	end
	if ct.GetFont then CountSize(ct, (ct:GetFont())) end
	if ct.SetShadowColor then ct:SetShadowColor(0, 0, 0, 1) ct:SetShadowOffset(1, -1) end
	if ct.SetTextColor then ct:SetTextColor(1, 1, 1) end
end

function SB.Changed(bag)
	-- a size change (a bag put in or taken out) needs a new layout: compared on the next frame
	for _, w in pairs(SB.windows) do
		if w.frame:IsShown() and w.shown and w.kind ~= "guild" then
			local n = 0
			for _ in ipairs(w:Slots()) do n = n + 1 end
			if n ~= #w.shown then pending.layout = true end
		end
	end
	pending:Show()
end
-- the slots are got ready outside of fights: when you come into the world, and when a fight ends
local function Ready()
	if InCombatLockdown() then return end
	local w = SB.Window("bags")
	if w.frame:IsShown() then pending.layout = true pending:Show() else w:Update(true) end
	local bank = SB.windows.bank
	if bank and bank.frame:IsShown() then pending.layout = true pending:Show() end
end
SB.On("PLAYER_ENTERING_WORLD", Ready)
SB.On("PLAYER_REGEN_ENABLED", Ready)

function SB.MoneyChanged() for _, w in pairs(SB.windows) do if w.frame:IsShown() then w:Footer() end end end
SB.On("ITEM_LOCK_CHANGED", function() SB.Changed(-99) end)
SB.On("BAG_UPDATE_COOLDOWN", function() SB.Changed(-99) end)
SB.On("PLAYERBANKBAGSLOTS_CHANGED", function() pending.layout = true pending:Show() end)
SB.On("UNIT_INVENTORY_CHANGED", function(unit) if unit == "player" then pending.layout = true pending:Show() end end)
