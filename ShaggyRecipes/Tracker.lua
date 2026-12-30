--[[
	ShaggyRecipes: the recipe tracker (new code by Shaggy): a list on the screen of the recipes you track, with what each takes and
	how much of that you have. It has nothing to do with the quest tracker.
	  A recipe     click: its profession opens at it. Right-click: how many to make, and more. Shift-click: no longer tracked
	  A reagent    point: its tooltip. Shift-click: into chat, or into a search box
	Each one you make is counted off; when the last is made the recipe leaves the list.
	Drag the heading to move the list, click it to fold it, right-click it for a menu. A corner at its foot makes it wider or
	higher; what does not fit scrolls. What is tracked is kept for each character (Core.lua: SR.TrackList).
]]
local SR = ShaggyRecipes
local D = SR.data
local floor, max, min = math.floor, math.max, math.min
local WIDE, GAP = 227, 6
local frame, head, scroll, inner, bar, grip, menuFrame
local titles, lines = {}, {}
local usedTitles, usedLines = 0, 0
local off, over = 0, 0                    -- how far the list is scrolled, and how far it can be
local dirty = true
function SR.TrackerSoon() dirty = true end

local function Text(size, parent)
	local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	t.skinSize = size
	t:SetJustifyH("LEFT")
	t:SetShadowColor(0, 0, 0, 1)
	t:SetShadowOffset(1, -1)
	return t
end
local function Dress(f) if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, f) end end
local function Side(f) return (f:GetCenter() or 0) * f:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT" end

-- ------------------------------------------------------------------------------------------------
-- what is tracked
-- ------------------------------------------------------------------------------------------------
local sold                                -- spell -> the recipe a vendor sells for it
local function Sold(spell)
	if not sold then
		sold = {}
		for _, r in ipairs(D.recipes) do sold[SR.FavKey(r)] = r end
	end
	return sold[spell]
end
local function IsLearned(t)
	local r = Sold(t[1])
	return t[3] or (r and SR.Me().known[r[SR.ID]]) or false
end
-- a vendor always has it: its price, else nil
local function AtVendor(item)
	local mine = D.sideGoods and D.sideGoods[SR.Me().side]
	return (D.goods and D.goods[item]) or (mine and mine[item])
end
local function Money(c)
	if GetCoinTextureString then return GetCoinTextureString(floor(c + 0.5)) end
	return ("%dg %ds %dc"):format(floor(c / 10000), floor(c / 100) % 100, c % 100)
end
-- what is still missing for it, in copper, and whether every price is known
local function Missing(t)
	local gold, all, any = 0, true, false
	local _, list = SR.Needs(t[1])
	for _, n in ipairs(list or {}) do
		local lack = n[2] * t[2] - (GetItemCount(n[1], true) or 0)
		if lack > 0 then
			any = true
			local each = SR.Price and SR.Price("item:" .. n[1])
			if each then gold = gold + each * lack else all = false end
		end
	end
	return any, gold, all
end

local function SetCount(t, n)
	t[2] = max(1, min(999, floor(n or 1)))
	dirty = true
end

StaticPopupDialogs["SHAGGYRECIPES_HOWMANY"] = {
	text = "How many do you want to make?", button1 = ACCEPT, button2 = CANCEL, hasEditBox = 1, maxLetters = 3,
	OnShow = function(self)
		local box = self.editBox or _G[self:GetName() .. "EditBox"]
		box:SetText(tostring(SR.asked and SR.asked[2] or 1)) box:HighlightText() box:SetFocus()
	end,
	OnAccept = function(self)
		local n = tonumber((self.editBox or _G[self:GetName() .. "EditBox"]):GetText())
		if n and SR.asked then SetCount(SR.asked, n) end
	end,
	EditBoxOnEnterPressed = function(self)
		local n = tonumber(self:GetText())
		if n and SR.asked then SetCount(SR.asked, n) end
		self:GetParent():Hide()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function Menu(m)
	menuFrame = menuFrame or CreateFrame("Frame", "ShaggyRecipesTrackMenu", UIParent, "UIDropDownMenuTemplate")
	EasyMenu(m, menuFrame, "cursor", 0, 0, "MENU")
end
local function TitleMenu(t)
	local m = { { text = GetSpellInfo(t[1]) or "Recipe", isTitle = true, notCheckable = true } }
	for _, n in ipairs({ 1, 2, 5, 10, 20 }) do
		m[#m + 1] = { text = "Make " .. n, checked = t[2] == n, func = function() SetCount(t, n) end }
	end
	m[#m + 1] = { text = "Another number...", notCheckable = true, func = function() SR.asked = t StaticPopup_Show("SHAGGYRECIPES_HOWMANY") end }
	local r = Sold(t[1])
	if r and not IsLearned(t) then m[#m + 1] = { text = "Who sells the recipe", notCheckable = true, func = function() SR.ToVendor(r) end } end
	m[#m + 1] = { text = "Stop tracking", notCheckable = true, func = function() SR.Track(t[1], false) end }
	Menu(m)
end
local function HeadMenu()
	Menu({
		{ text = "Recipe tracker", isTitle = true, notCheckable = true },
		{ text = "Lock its place and size", checked = SR.DB().trackLock and true or false, func = function() SR.DB().trackLock = not SR.DB().trackLock or nil dirty = true end },
		{ text = "Its own place and size", notCheckable = true, func = function() SR.TrackerHome() end },
		{ text = "Stop tracking all", notCheckable = true, func = function() wipe(SR.TrackList()) SR.TrackChanged() end },
	})
end

-- ------------------------------------------------------------------------------------------------
-- the lines
-- ------------------------------------------------------------------------------------------------
local function Light(b)
	local l = b:CreateTexture(nil, "HIGHLIGHT")
	l:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
	l:SetBlendMode("ADD")
	l:SetAllPoints()
end
local function Title(n)
	local b = titles[n]
	if b then return b end
	b = CreateFrame("Button", nil, inner)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetWidth(16) b.icon:SetHeight(16)
	b.icon:SetPoint("TOPLEFT", 0, 0)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.text = Text(15, b)
	b.text:SetPoint("TOPLEFT", 21, -1)
	b.text:SetTextColor(1, 0.82, 0)
	Light(b)
	b:SetScript("OnClick", function(self, mouse)
		local t = self.entry
		if not t then return end
		if IsShiftKeyDown() then GameTooltip:Hide() SR.Track(t[1], false)
		elseif mouse == "RightButton" then GameTooltip:Hide() TitleMenu(t)
		elseif IsLearned(t) then SR.OpenRecipe(t[1])
		elseif Sold(t[1]) then SR.ToVendor(Sold(t[1]))
		else SR.OpenRecipe(t[1]) end
	end)
	b:SetScript("OnEnter", function(self)
		local t = self.entry
		if not t then return end
		GameTooltip:SetOwner(self, Side(self))
		if not pcall(GameTooltip.SetHyperlink, GameTooltip, "enchant:" .. t[1]) then GameTooltip:SetText(GetSpellInfo(t[1]) or "?") end
		local any, gold, all = Missing(t)
		if any and gold > 0 then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine((all and "What is missing costs about " or "What is missing costs at least ") .. Money(gold), 1, 1, 1, true)
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine((not IsLearned(t) and Sold(t[1])) and "Click: who sells the recipe. Right-click: how many." or "Click: open the profession. Right-click: how many.", 0.6, 0.6, 0.6)
		GameTooltip:AddLine("Shift-click: stop tracking.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	titles[n] = b
	return b
end
local function Line(n)
	local b = lines[n]
	if b then return b end
	b = CreateFrame("Button", nil, inner)
	b.text = Text(13, b)
	b.text:SetPoint("TOPLEFT", 0, 0)
	Light(b)
	b:SetScript("OnClick", function(self)
		if not self.item or not IsShiftKeyDown() then return end
		local _, link = GetItemInfo(self.item)
		if link and HandleModifiedItemClick then HandleModifiedItemClick(link) end
	end)
	b:SetScript("OnEnter", function(self)
		if not self.item then return end
		GameTooltip:SetOwner(self, Side(self))
		GameTooltip:SetHyperlink("item:" .. self.item)
		local price = AtVendor(self.item)
		if price then GameTooltip:AddLine("Vendors always have it: " .. Money(price) .. " each", 1, 0.82, 0) end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	lines[n] = b
	return b
end

-- (none yet: pale; the nearer to enough, the greener)
local function Shade(share) return 0.88 - 0.5 * share, 0.84 + 0.12 * share, 0.76 - 0.46 * share end
local function Tall(t) return max(t:GetHeight() or 0, 10) end

local function Place()
	local p = SR.DB().trackPos
	frame:ClearAllPoints()
	-- (its own place: left of where quests are listed)
	if p then frame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", p[1], p[2])
	else frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -310, -170) end
end
local function Keep()
	local x, y = frame:GetRight(), frame:GetTop()
	if x then SR.DB().trackPos = { x, y } end
end
function SR.TrackerHome()
	local db = SR.DB()
	db.trackPos, db.trackW, db.trackH, db.trackShut = nil, nil, nil, nil
	off, dirty = 0, true
	if frame then Place() end
	if #SR.TrackList() == 0 then SR.Print("no recipe is tracked. Click the magnifying glass beside one.") end
end

local function Scroll(by)
	off = max(0, min(over, off + by))
	scroll:SetVerticalScroll(off)
	bar.busy = true
	if over > 0 then
		bar:SetMinMaxValues(0, over)
		bar:SetValue(off)
		bar:Show()
	else bar:Hide() end
	bar.busy = nil
end

local function Draw()
	dirty = false
	local list, db = SR.TrackList(), SR.DB()
	if #list == 0 then frame:Hide() return end
	frame:Show()
	head.text:SetText(("Recipes  |cffb8a888%d|r"):format(#list))
	local shut = db.trackShut
	WIDE = db.trackW or 227
	frame:SetWidth(WIDE)
	inner:SetWidth(WIDE)
	usedTitles, usedLines = 0, 0
	local y, made = 0, false
	for i = shut and #list + 1 or 1, #list do
		local t = list[i]
		local name, _, icon = GetSpellInfo(t[1])
		if not titles[usedTitles + 1] then made = true end
		usedTitles = usedTitles + 1
		local b = Title(usedTitles)
		b.entry = t
		b.icon:SetTexture(icon or [[Interface\Icons\INV_Misc_QuestionMark]])
		b.text:SetWidth(WIDE - 24)
		b.text:SetText((name or "?") .. (t[2] > 1 and "  |cffffffffx" .. t[2] .. "|r" or ""))
		local top = y
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, y)
		b:SetWidth(WIDE)
		b:Show()
		b:SetHeight(max(17, Tall(b.text) + 3))
		y = top - b:GetHeight()
		local function Put(text, r, g, bl, item)
			if not lines[usedLines + 1] then made = true end
			usedLines = usedLines + 1
			local l = Line(usedLines)
			l.item = item
			l:EnableMouse(item and true or false)
			l.text:SetWidth(WIDE - 24)
			l.text:SetText(text)
			l.text:SetTextColor(r, g, bl)
			l:ClearAllPoints()
			l:SetPoint("TOPLEFT", inner, "TOPLEFT", 21, y)
			l:SetWidth(WIDE - 21)
			l:Show()
			l:SetHeight(Tall(l.text) + 1)
			y = y - l:GetHeight()
		end
		local _, needs = SR.Needs(t[1])
		local ready = true
		if not IsLearned(t) then ready = false Put(Sold(t[1]) and "Not learned yet: a vendor sells the recipe" or "Not learned yet", 1, 0.5, 0.2) end
		for _, n in ipairs(needs or {}) do
			local need = n[2] * t[2]
			local have = GetItemCount(n[1]) or 0
			local bank = max(0, (GetItemCount(n[1], true) or 0) - have)
			local words = ("%d/%d %s"):format(have, need, (GetItemInfo(n[1])) or D.names and D.names[n[1]] or "?")
			if have >= need then Put(words, 0.3, 0.85, 0.3, n[1])
			else
				ready = false
				if bank > 0 then words = words .. "  |cff80b0ff+" .. bank .. " in the bank|r"
				elseif AtVendor(n[1]) then words = words .. "  |cffa09070(vendor)|r" end
				local r, g, bl = Shade(have / need)
				Put(words, r, g, bl, n[1])
			end
		end
		if ready then Put("Ready to make", 0.3, 1, 0.3) end
		y = y - GAP
	end
	for i = usedTitles + 1, #titles do titles[i]:Hide() titles[i].entry = nil end
	for i = usedLines + 1, #lines do lines[i]:Hide() lines[i].item = nil end
	-- new lines get the look of the others, which changes how high they stand: drawn once more
	if made then Dress(inner) dirty = true end
	local room = db.trackH or 260
	local tall = max(1, -y)
	local seen = shut and 1 or max(20, min(tall, room - 24))
	-- (while the corner is dragged: as high as it would be with a list long enough)
	if grip.from then seen = max(20, room - 24) end
	inner:SetHeight(tall)
	scroll:SetHeight(seen)
	frame:SetHeight(shut and 24 or 24 + seen)
	over = shut and 0 or max(0, tall - seen)
	Scroll(0)
	scroll:EnableMouseWheel(over > 0)
	grip.may = not shut and not db.trackLock
	if not grip.may then grip:Hide() end
	scroll:UpdateScrollChildRect()
	head.fold:SetText(shut and "+" or "-")
end

-- ------------------------------------------------------------------------------------------------
local function Create()
	frame = CreateFrame("Frame", "ShaggyRecipesTracker", UIParent)
	frame:SetWidth(WIDE) frame:SetHeight(24)
	frame:SetFrameStrata("LOW")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	head = CreateFrame("Button", nil, frame)
	head:SetPoint("TOPLEFT") head:SetPoint("TOPRIGHT")
	head:SetHeight(20)
	head.text = Text(17, head)
	head.text:SetPoint("LEFT", 0, 0)
	head.text:SetTextColor(1, 0.82, 0)
	head.fold = Text(17, head)
	head.fold:SetPoint("RIGHT", -2, 0)
	head.fold:SetTextColor(1, 0.82, 0)
	local rule = head:CreateTexture(nil, "ARTWORK")
	rule:SetTexture(0.85, 0.65, 0.2, 0.55)
	rule:SetHeight(1)
	rule:SetPoint("BOTTOMLEFT") rule:SetPoint("BOTTOMRIGHT")
	head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then HeadMenu() return end
		SR.DB().trackShut = not SR.DB().trackShut or nil
		dirty = true
	end)
	head:SetScript("OnDragStart", function() if not SR.DB().trackLock then frame:StartMoving() end end)
	head:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		Keep()
		Place()
	end)
	head:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Recipe tracker")
		GameTooltip:AddLine((SR.DB().trackLock and "" or "Drag to move. ") .. "Click: fold. Right-click: menu.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	head:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- the list itself, seen through a window: the wheel or the bar moves it
	scroll = CreateFrame("ScrollFrame", nil, frame)
	scroll:SetPoint("TOPLEFT", 0, -24) scroll:SetPoint("RIGHT", 0, 0)
	scroll:SetHeight(20)
	inner = CreateFrame("Frame", nil, scroll)
	inner:SetWidth(WIDE) inner:SetHeight(20)
	scroll:SetScrollChild(inner)
	scroll:SetScript("OnMouseWheel", function(_, d) Scroll(-d * 36) end)
	bar = CreateFrame("Slider", nil, frame)
	bar.shaggyNoDress = true
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(6)
	bar:SetPoint("TOPLEFT", frame, "TOPRIGHT", 4, -26) bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 4, 0)
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetTexture(0, 0, 0, 0.4)
	local thumb = bar:CreateTexture(nil, "ARTWORK")
	thumb:SetTexture(0.62, 0.47, 0.2, 0.9)
	thumb:SetWidth(6) thumb:SetHeight(24)
	bar:SetThumbTexture(thumb)
	bar:SetMinMaxValues(0, 1)
	bar:SetValueStep(1)
	bar:SetValue(0)
	bar:Hide()
	bar:SetScript("OnValueChanged", function(self, v) if not self.busy then off = v Scroll(0) end end)
	-- the corner, at the bottom right
	local shade = frame:CreateTexture(nil, "BACKGROUND")
	shade:SetAllPoints()
	shade:SetTexture(0, 0, 0, 0.35)
	shade:Hide()
	grip = CreateFrame("Button", nil, frame)
	grip:SetWidth(16) grip:SetHeight(16)
	grip:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 2, 4)
	grip:SetFrameLevel(frame:GetFrameLevel() + 6)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip:SetAlpha(0.7)
	grip:Hide()
	local function Let(self)
		if not self.from then return end
		self.from = nil
		shade:Hide()
		dirty = true
	end
	grip:SetScript("OnMouseDown", function(self, mouse)
		if mouse ~= "LeftButton" then return end
		local x, y = GetCursorPosition()
		self.from = { x, y, WIDE, frame:GetHeight(), frame:GetRight() }
		shade:Show()
	end)
	grip:SetScript("OnMouseUp", function(self, mouse)
		if mouse == "RightButton" then
			SR.DB().trackW, SR.DB().trackH = nil, nil
			off, dirty = 0, true
		end
		Let(self)
	end)
	grip:SetScript("OnHide", Let)
	grip:SetScript("OnUpdate", function(self)
		local f = self.from
		if not f then return end
		local x, y = GetCursorPosition()
		if x == f.x and y == f.y then return end
		f.x, f.y = x, y
		local s = frame:GetEffectiveScale()
		local db = SR.DB()
		db.trackW = floor(max(170, min(520, f[3] + (x - f[1]) / s)) + 0.5)
		db.trackH = floor(max(70, min((frame:GetTop() or 700) - 8, f[4] - (y - f[2]) / s)) + 0.5)
		-- (the list hangs on its right edge, which moves with the corner. At the edge of the screen it stays, and the list
		-- grows to the left instead)
		db.trackPos = { min(f[5] + db.trackW - f[3], UIParent:GetWidth() - 14), frame:GetTop() or 0 }
		Place()
		Draw()
	end)
	grip:SetScript("OnEnter", function(self)
		self:SetAlpha(1)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Size of the list")
		GameTooltip:AddLine("Drag: wider, narrower, higher, lower. What does not fit scrolls with the wheel.", 1, 1, 1, true)
		GameTooltip:AddLine("Right-click: its own size.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function(self) self:SetAlpha(0.7) GameTooltip:Hide() end)
	Dress(frame)
	Place()
end

-- one was made: counted off, and the last one leaves the list
local function Made(name)
	for _, t in ipairs(SR.TrackList()) do
		if GetSpellInfo(t[1]) == name then
			if t[2] > 1 then t[2] = t[2] - 1 dirty = true
			else
				SR.Track(t[1], false)
				SR.Print(name .. " is made: no longer tracked.")
			end
			return
		end
	end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
	"UNIT_SPELLCAST_SUCCEEDED", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, event, unit, name)
	if event == "PLAYER_LOGIN" then Create()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit == "player" then Made(name) end
		return
	end
	dirty = true
end)
local wait = 0
ev:SetScript("OnUpdate", function(_, e)
	wait = wait + e
	if wait < 0.1 or not frame then return end
	wait = 0
	if dirty then Draw() end
	-- the corner is seen only while the mouse is in the list (or pulls it)
	if frame:IsShown() then
		if grip.may and (grip.from or frame:IsMouseOver(4, -18, -4, 14)) then grip:Show() else grip:Hide() end
	end
end)
