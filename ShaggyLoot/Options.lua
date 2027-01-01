-- ShaggyLoot: the settings window (/sloot) and the slash command
local SL = ShaggyLoot
if not SL or not SL.standalone or SL.optionsLoaded then return end
SL.optionsLoaded = true

local win
local checks, rules, boxes = {}, {}, {}
local RULES = { { "ask", "Ask me" }, { "greed", "Greed" }, { "de", "Disenchant" }, { "pass", "Pass" } }
local QUALITY = { { 2, "Uncommon (green)" }, { 3, "Rare (blue)" }, { 4, "Epic (purple)" } }

local function Check(parent, x, y, key, label, tip, reload)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("TOPLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label.skinSize = 14
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	c:SetScript("OnClick", function(self)
		SL.DB()[key] = self:GetChecked() and true or false
		if reload then win.note:SetText("|cffff8040This one takes effect after a /reload.|r") end
	end)
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:SetText(label)
		if tip then GameTooltip:AddLine(tip, 1, 1, 1, true) end
		if reload then GameTooltip:AddLine("Takes effect after a /reload.", 1, 0.5, 0.25, true) end
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	c.key = key
	checks[#checks + 1] = c
end

local function Head(parent, x, y, text)
	local h = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	h.skinSize = 16
	h:SetPoint("TOPLEFT", x, y)
	h:SetText(text)
end

local function RuleLabel(key)
	for _, r in ipairs(RULES) do if r[1] == key then return r[2] end end
	return "Ask me"
end

-- a button that steps through: ask, greed, disenchant, pass
local function Rule(parent, x, y, quality, label)
	local t = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	t.skinSize = 14
	t:SetPoint("TOPLEFT", x, y - 4)
	t:SetText(label)
	local r, g, b = SL.QualityColor(quality)
	t:SetTextColor(r, g, b)
	local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	btn:SetWidth(120) btn:SetHeight(20)
	btn:SetPoint("TOPLEFT", x + 160, y)
	btn:SetScript("OnClick", function(self)
		local db = SL.DB()
		local at = 1
		for i, r in ipairs(RULES) do if r[1] == db.rule[quality] then at = i end end
		at = at % #RULES + 1
		db.rule[quality] = RULES[at][1]
		self:SetText(RULES[at][2])
	end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(label)
		GameTooltip:AddLine("What to roll on items of this quality without asking. Click to change. Disenchant becomes Greed when nobody in the group can disenchant.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	btn.quality = quality
	rules[#rules + 1] = btn
end

local function NameBox(parent, x, y, key, label)
	local t = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	t.skinSize = 14
	t:SetPoint("TOPLEFT", x, y - 4)
	t:SetText(label)
	local e = CreateFrame("EditBox", "ShaggyLootBox" .. key, parent, "InputBoxTemplate")
	e:SetPoint("TOPLEFT", x + 104, y)
	e:SetWidth(210) e:SetHeight(20)
	e:SetAutoFocus(false)
	e:SetMaxLetters(400)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self, user) if user then SL.DB()[key] = self:GetText() end end)
	e:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(label)
		GameTooltip:AddLine("Item names, with commas between them. Example: Frozen Orb, Abyss Crystal", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	e:SetScript("OnLeave", function() GameTooltip:Hide() end)
	e.key = key
	boxes[#boxes + 1] = e
end

local function Create()
	win = CreateFrame("Frame", "ShaggyLootOptions", UIParent)
	win:SetWidth(740) win:SetHeight(574)
	win:SetPoint("CENTER", 0, 30)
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
	tinsert(UISpecialFrames, "ShaggyLootOptions")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyLoot settings")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	local x, y, step = 18, -46, -23
	Head(win, x, y, "Looting") y = y - 22
	Check(win, x, y, "fast", "Fast loot", "With the game's auto-loot on (Interface > Controls, or its key held), everything is taken the moment the loot window opens.") y = y + step
	Check(win, x, y, "window", "ShaggyLoot's loot window", "A compact list in place of the game's loot window. With fast loot it only opens for what was left behind.", true) y = y + step
	Check(win, x, y, "atCursor", "Open it where the mouse is", "Off: it opens where you last dragged it.") y = y + step
	Check(win, x, y, "have", "Show how many I already carry", nil) y = y + step
	Check(win, x, y, "bopSolo", "Alone: take bind-on-pickup items without asking", "When you are not in a group, the \"this item will bind to you\" question is answered for you.") y = y + step

	y = y - 10
	Head(win, x, y, "Loot feed") y = y - 22
	Check(win, x, y, "feed", "A floating list of what I receive", "A short list that fades: the item, how many, and how many you carry now. Place it with the button below.") y = y + step
	Check(win, x, y, "feedGroup", "Also rare and better items my group receives", nil) y = y + step
	Check(win, x, y, "feedMoney", "Also money picked up", nil) y = y + step

	y = y - 10
	Head(win, x, y, "Vendors") y = y - 22
	Check(win, x, y, "merchant", "Vendor goods as a list with search", "One scrolling list in the vendor window in place of the pages of icons.", true) y = y + step

	y = y - 10
	Head(win, x, y, "Junk") y = y - 22
	Check(win, x, y, "autoSell", "Sell junk whenever a vendor opens", "Every grey item a vendor pays for, and what is on your junk list. Off: use the Sell junk button on the vendor window.") y = y + step
	Check(win, x, y, "junkTip", "Junk list line in item tooltips", nil) y = y + step
	Check(win, x, y, "protect", "Buy back protected items I sell", "Alt + right-click an item in your bags to protect it (again to allow it). Sell junk never sells a protected item. With this on, one you sell to a vendor yourself is bought back at once.") y = y + step
	local jl = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	jl:SetWidth(150) jl:SetHeight(20)
	jl:SetPoint("TOPLEFT", x + 2, y - 2)
	jl:SetText("The junk lists")
	jl:SetScript("OnClick", function() if SL.JunkMenu then SL.JunkMenu() end end)
	jl:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:SetText("The junk lists")
		GameTooltip:AddLine("Ctrl + right-click an item in your bags to put it on your junk list (a grey item: to keep it instead). Alt + right-click to protect it from selling. This shows the lists; click a line to take it off.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	jl:SetScript("OnLeave", function() GameTooltip:Hide() end)

	x, y = 390, -46
	Head(win, x, y, "Loot rolls") y = y - 22
	Check(win, x, y, "rolls", "ShaggyLoot's roll bars", "Slim bars in place of the game's roll frames, showing who has picked what. Place them with the button below.", true) y = y + step
	y = y - 4
	local l = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	l.skinSize = 13
	l:SetPoint("TOPLEFT", x + 4, y)
	l:SetText("Roll for me, by quality:")
	y = y - 18
	for _, q in ipairs(QUALITY) do
		Rule(win, x + 6, y, q[1], q[2])
		y = y - 23
	end
	Check(win, x, y, "ruleBoP", "... also on bind-on-pickup items", "Off: the quality rules leave bind-on-pickup items to you.") y = y + step
	y = y - 4
	local l2 = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	l2.skinSize = 13
	l2:SetPoint("TOPLEFT", x + 4, y)
	l2:SetText("Roll for me, by name (these come first):")
	y = y - 18
	NameBox(win, x + 6, y, "need", "Always need") y = y - 24
	NameBox(win, x + 6, y, "greed", "Always greed") y = y - 24
	NameBox(win, x + 6, y, "pass", "Always pass") y = y - 26
	Check(win, x, y, "confirmAuto", "Answer the bind question for my automatic rolls", "A roll made by a rule on an item that binds when picked up is confirmed without the game asking.") y = y + step
	Check(win, x, y, "sayAuto", "Say automatic rolls in chat", nil) y = y + step

	y = y - 24
	win.sizes = {}
	for i, k in ipairs({ { "rollWide", "Width of the roll bars" }, { "rollTall", "Height of the roll bars" }, { "rollIcon", "Size of the roll buttons" },
		{ "rollText", "Size of the roll text" } }) do
		local size = CreateFrame("Slider", "ShaggyLoot" .. k[1], win, "OptionsSliderTemplate")
		size:SetWidth(190) size:SetHeight(16)
		size:SetPoint("TOPLEFT", x + 6, y - (i - 1) * 38)
		size:SetMinMaxValues(0.6, 2)
		size:SetValueStep(0.05)
		local words = _G["ShaggyLoot" .. k[1] .. "Text"]
		words.skinSize = 14
		_G["ShaggyLoot" .. k[1] .. "Low"]:SetText("") _G["ShaggyLoot" .. k[1] .. "High"]:SetText("")
		size:SetScript("OnValueChanged", function(self, v)
			v = math.floor(v * 20 + 0.5) / 20
			words:SetText(k[2] .. ": " .. math.floor(v * 100 + 0.5) .. "%")
			if self.busy then return end
			SL.RollSize(i == 1 and v or nil, i == 2 and v or nil, i == 3 and v or nil, i == 4 and v or nil)
		end)
		size.key = k[1]
		win.sizes[i] = size
	end
	local test = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	test:SetWidth(120) test:SetHeight(22)
	test:SetPoint("LEFT", win.sizes[1], "RIGHT", 14, -57)
	test:SetText("Test rolls")
	test:SetScript("OnClick", function() SL.TestRolls() end)
	test:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Test rolls")
		GameTooltip:AddLine("Shows four made-up rolls, some with a choice you would not have. Nothing is really rolled. Click again to end it. Also: /sloot test", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	test:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local place = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	place:SetWidth(230) place:SetHeight(22)
	place:SetPoint("BOTTOMLEFT", 16, 14)
	place:SetText("Place the rolls and the feed")
	place:SetScript("OnClick", function() win:Hide() SL.ToggleAnchors() end)
	win.note = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	win.note.skinSize = 13
	win.note:SetPoint("LEFT", place, "RIGHT", 12, 0)

	win:SetScript("OnShow", function()
		local db = SL.DB()
		for _, c in ipairs(checks) do c:SetChecked(db[c.key] and true or false) end
		for _, b in ipairs(rules) do b:SetText(RuleLabel(db.rule[b.quality])) end
		for _, e in ipairs(boxes) do e:SetText(db[e.key] or "") end
		for _, size in ipairs(win.sizes) do
			size.busy = true
			size:SetValue(2) size:SetValue(db[size.key] or 1)
			size.busy = nil
		end
		win.note:SetText("/sloot: this window.   /sloot anchors: place the rolls and the feed.")
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function ShaggyLoot_Toggle()
	if not win then Create() end
	if win:IsShown() then win:Hide() else win:Show() end
end

SLASH_SHAGGYLOOT1 = "/sloot"
SLASH_SHAGGYLOOT2 = "/shaggyloot"
SlashCmdList["SHAGGYLOOT"] = function(msg)
	msg = (msg or ""):lower():match("^%s*(%S*)")
	if msg == "anchors" or msg == "move" or msg == "place" then
		SL.ToggleAnchors()
	elseif msg == "test" then
		SL.TestRolls()
	elseif msg == "junk" then
		if SL.JunkMenu then SL.JunkMenu() end
	elseif msg == "sell" then
		if SL.SellJunk then SL.SellJunk() end
	elseif msg == "fast" then
		local db = SL.DB()
		db.fast = not db.fast
		SL.Print("fast loot is " .. (db.fast and "on" or "off") .. ".")
	else
		ShaggyLoot_Toggle()
	end
end
