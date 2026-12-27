--[[
	ShaggyRecipes: help with levelling a profession, in a panel at the side of the profession window.
	  What to make next      the few recipes you know that raise your skill most cheaply: what the reagents cost
	                         (auction prices from the Shaggy price store, else about a vendor's price) for each
	                         point of skill, as it is expected to go. Click one to pick it in the profession window;
	                         "Make" makes one (Shift: as many as you can)
	  What to learn          recipes you could learn now that would teach better: from your trainer, or a recipe a
	                         vendor sells ("Map" shows the vendor)
	  What comes next        the skill at which your trainer has the next recipe, and a word when your skill is at
	                         its cap
	The numbers come from the list in Data.lua (crafts). The X closes the panel; it is back the next time the
	profession window is opened.
]]
local SR = ShaggyRecipes
local D = SR.data
local floor, max, min = math.floor, math.max, math.min

local WHITE = [[Interface\Buttons\WHITE8X8]]
local W, H, ROW_H, MAKE_ROWS, LEARN_ROWS = 320, 424, 38, 7, 2      -- (as tall as the profession window beside it)
local panel, rows, lrows, foot = nil, {}, {}, nil
local makeOffset, bar = 0, nil

local TYPE_COLOR = { optimal = "|cffff8040", medium = "|cffffff00", easy = "|cff40c040", trivial = "|cff808080" }

-- the list by spell, for the profession shown
local bySkillName, craftsOf = {}, {}
for id, name in pairs(D.skills or {}) do bySkillName[name] = id end
local function Crafts(skill)
	local t = craftsOf[skill]
	if not t then
		t = {}
		for _, c in ipairs((D.crafts and D.crafts[skill]) or {}) do t[c[1]] = c end
		craftsOf[skill] = t
	end
	return t
end

-- how likely one more teaches a point: sure while orange, then less and less until grey
local function Chance(rank, yellow, grey)
	if rank < yellow then return 1 end
	if rank >= grey then return 0 end
	return (grey - rank) / max(1, grey - yellow)
end
local GUESS = { optimal = 1, medium = 0.6, easy = 0.25, trivial = 0 }

local function Colors(c)
	local green = floor((c[3] + c[4]) / 2)
	return ("|cffff8040orange|r to %d   |cffffff00yellow|r to %d   |cff40c040green|r to %d"):format(c[3], green, c[4])
end

local function SpellOf(i)
	local link = GetTradeSkillRecipeLink and GetTradeSkillRecipeLink(i)
	return link and tonumber(link:match("enchant:(%d+)"))
end

-- what is missing to make one, from the profession window: a list ("6x Saronite Bar", ...)
local function MissingList(i)
	local out = {}
	for r = 1, GetTradeSkillNumReagents(i) or 0 do
		local name, _, need, have = GetTradeSkillReagentInfo(i, r)
		if name and (have or 0) < (need or 0) then out[#out + 1] = (need - have) .. "x " .. name end
	end
	return out
end

-- what one of an item costs, in copper: what it goes for at the auction house when the Shaggy price store knows
-- (ShaggyTooltips, ShaggyAuctions), else about what a vendor asks (four times what a vendor pays); nil if not known
local function Price(link)
	local id = link and tonumber(link:match("item:(%d+)"))
	if not id then return nil end
	if ShaggyPrices and ShaggyPrices.Get then
		local market, low = ShaggyPrices.Get(id)
		if (market or 0) > 0 then return market end
		if (low or 0) > 0 then return low end
	end
	local sell = select(11, GetItemInfo(id))
	if (sell or 0) > 0 then return sell * 4 end
	return nil
end

local function Money(c)
	c = floor(c + 0.5)
	if ShaggyPrices and ShaggyPrices.Money then return ShaggyPrices.Money(c) end
	if GetCoinTextureString then return GetCoinTextureString(c) end
	return ("%dg %ds"):format(floor(c / 10000), floor(c / 100) % 100)
end

local BEST = 6          -- only the cheapest few are suggested

-- ------------------------------------------------------------------------------------------------
-- what to make, what to learn
-- ------------------------------------------------------------------------------------------------
-- the recipes of yours that were seen in the window. (With a heading folded, a filter or a search it shows only some of
-- them: the others are not to be learned for that)
local seen = {}
local function Think()
	local skillName, rank, top = GetTradeSkillLine()
	local skill = bySkillName[skillName or ""]
	local crafts = skill and Crafts(skill) or {}
	local known, make = {}, {}
	local mine = not (IsTradeSkillLinked and IsTradeSkillLinked())
	for i = 1, GetNumTradeSkills() or 0 do
		local name, kind, avail = GetTradeSkillInfo(i)
		if name and kind ~= "header" then
			local spell = SpellOf(i)
			if spell then
				known[spell] = true
				if mine then seen[spell] = true end
			end
			local c = spell and crafts[spell]
			local chance = c and Chance(rank, c[3], c[4]) or GUESS[kind] or 0
			if chance > 0 then
				-- what its reagents cost, and so what a point of skill costs as it is expected to go
				local reagents, gold, priced = 0, 0, true
				for r = 1, GetTradeSkillNumReagents(i) or 0 do
					local _, _, need = GetTradeSkillReagentInfo(i, r)
					need = need or 0
					reagents = reagents + need
					local each = Price(GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(i, r))
					if each then gold = gold + each * need else priced = false end
				end
				make[#make + 1] = { index = i, name = name, kind = kind, avail = avail or 0, c = c, chance = chance,
					cost = max(1, reagents) / chance, gold = priced and (gold / chance) or nil }
			end
		end
	end
	-- the cheapest point of skill first (in gold, where every reagent has a known price; the ones without a price
	-- after those, by how many reagents a point takes). Only the best few are kept.
	table.sort(make, function(a, b)
		if (a.gold ~= nil) ~= (b.gold ~= nil) then return a.gold ~= nil end
		if a.gold and a.gold ~= b.gold then return a.gold < b.gold end
		if a.cost ~= b.cost then return a.cost < b.cost end
		if a.chance ~= b.chance then return a.chance > b.chance end
		return a.name < b.name
	end)
	for k = #make, BEST + 1, -1 do make[k] = nil end
	-- to learn: not known, can be learned at this skill, and still orange or well into yellow
	local learn, nextAt, nextSpell = {}, nil, nil
	local vendorRecipe = {}
	for _, r in ipairs(D.recipes or {}) do vendorRecipe[r[SR.ID]] = r end
	for spell, c in pairs(crafts) do
		if not known[spell] and not (mine and seen[spell]) then
			if c[2] <= rank then
				local chance = Chance(rank, c[3], c[4])
				local r = c[5] > 0 and vendorRecipe[c[5]]
				if chance >= 0.5 and (c[5] == 0 or (r and #SR.Vendors(r) > 0)) then
					learn[#learn + 1] = { spell = spell, c = c, chance = chance, recipe = r or nil, cost = max(1, c[7]) / chance }
				end
			elseif c[5] == 0 and (not nextAt or c[2] < nextAt) then
				nextAt, nextSpell = c[2], spell
			end
		end
	end
	table.sort(learn, function(a, b)
		if a.cost ~= b.cost then return a.cost < b.cost end
		return a.spell < b.spell
	end)
	return { skill = skill, name = skillName, rank = rank or 0, top = top or 0, make = make, learn = learn, nextAt = nextAt, nextSpell = nextSpell, crafts = crafts }
end

-- ------------------------------------------------------------------------------------------------
-- the panel
-- ------------------------------------------------------------------------------------------------
local function Pick(index)
	if TradeSkillFrame_SetSelection then
		TradeSkillFrame_SetSelection(index)
		if TradeSkillFrame_Update then TradeSkillFrame_Update() end
	else
		SelectTradeSkill(index)
	end
end

local function Paint()
	if not panel or not panel:IsShown() then return end
	local t = Think()
	-- what to make: the name with its chance beside it, and under it what is missing, a line each. The lines
	-- are as tall as they need to be, and as many are shown as there is room for.
	local LINE = 17
	local y = panel.makeY
	local room = panel.makeY - (-(H - 48 - ((#t.learn > 0) and (24 + min(#t.learn, LEARN_ROWS) * ROW_H) or 0)))
	-- each suggestion's words and how tall they stand
	for _, m in ipairs(t.make) do
		local text, lines
		if m.avail > 0 then text, lines = ("|cff40ff40you can make %d|r"):format(m.avail), 1
		else
			local list = MissingList(m.index)
			for n, item in ipairs(list) do list[n] = "|cffff7030" .. item .. "|r" end
			if not list[1] then list[1] = "|cffff7030cannot be made now|r" end
			text, lines = table.concat(list, "\n"), max(1, #list)
		end
		-- under the name: the chance and what a point costs, then the reagents
		local first = ("|cffcccccc%d%% chance to level|r"):format(m.chance * 100 + 0.5)
		if m.gold then first = first .. "   " .. Money(m.gold) .. "|cff999999 a point|r" end
		m.text = first .. "\n" .. text
		m.tall = 28 + (lines + 1) * LINE
	end
	-- scrolling stops when the last suggestion is in view: the furthest start from which everything to the end fits
	local most, sum = #t.make, 0
	for k = #t.make, 1, -1 do
		sum = sum + t.make[k].tall + ((k < #t.make) and 4 or 0)
		if sum > room then break end
		most = k
	end
	most = max(0, most - 1)
	makeOffset = max(0, min(makeOffset, most))
	if bar then
		bar.busy = true
		bar:SetMinMaxValues(0, most)
		bar:SetValue(makeOffset)
		bar.busy = nil
		if most > 0 then bar:Show() else bar:Hide() end
	end
	local used, full = 0, false
	for k, row in ipairs(rows) do
		local m = t.make[k + makeOffset]
		if m and not full and (used == 0 or used + m.tall <= room) then
			row.entry = m
			row.icon:SetTexture(GetTradeSkillIcon(m.index))
			row.name:SetText((TYPE_COLOR[m.kind] or "") .. m.name .. "|r")
			row.info:SetHeight(m.tall - 28)
			row.info:SetText(m.text)
			row:SetHeight(m.tall)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 8, y - used)
			row:SetPoint("RIGHT", -20, 0)
			if m.avail > 0 then row.make:Enable() else row.make:Disable() end
			row:Show()
			used = used + m.tall + 4
		else
			if m then full = true end
			row.entry = nil
			row:Hide()
		end
	end
	if #t.make == 0 then panel.none:Show() else panel.none:Hide() end
	-- what to learn (under what to make)
	local ly = y - max(used, (#t.make == 0) and 40 or 0) - 4
	panel.lhead:ClearAllPoints()
	panel.lhead:SetPoint("TOPLEFT", 12, ly)
	local shown = 0
	for k, row in ipairs(lrows) do
		local l = t.learn[k]
		row.entry = l
		if l then
			shown = shown + 1
			local sname, _, icon = GetSpellInfo(l.spell)
			row.icon:SetTexture(icon)
			row.name:SetText(sname or ("spell " .. l.spell))
			if l.recipe then
				row.info:SetText("|cffffd100a vendor sells the recipe|r")
				row.map:Show()
			else
				row.info:SetText("|cff40ff40your trainer teaches it|r")
				row.map:Hide()
			end
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 8, ly - 20 - (k - 1) * ROW_H)
			row:SetPoint("RIGHT", -20, 0)
			row:Show()
		else
			row:Hide()
		end
	end
	if shown > 0 then panel.lhead:Show() else panel.lhead:Hide() end
	-- what comes next
	local lines = {}
	if t.top > 0 and t.rank >= t.top and t.top < 450 then
		lines[#lines + 1] = ("|cffff4030Your skill is at its cap (%d): see a trainer for the next rank.|r"):format(t.top)
	end
	if t.nextAt then
		local sname = GetSpellInfo(t.nextSpell)
		lines[#lines + 1] = ("At %d your trainer teaches %s."):format(t.nextAt, sname or "the next recipe")
	end
	if not t.skill then lines[#lines + 1] = "|cff999999Nothing is known here about this profession.|r" end
	foot:SetText(table.concat(lines, "\n"))
end
SR.LevelPaint = Paint

local function Button(parent, text, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(20)
	b:SetText(text)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(text)
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

local function Row(parent, y)
	local r = CreateFrame("Button", nil, parent)
	r:SetHeight(ROW_H - 2)
	r:SetPoint("TOPLEFT", 8, y)
	r:SetPoint("RIGHT", -8, 0)
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture(WHITE)
	hl:SetAllPoints()
	hl:SetVertexColor(1, 1, 1, 0.08)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetWidth(28) r.icon:SetHeight(28)
	r.icon:SetPoint("TOPLEFT", 2, -3)
	r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	r.name.skinSize = 17
	r.name:SetPoint("TOPLEFT", 34, -2)
	r.name:SetPoint("RIGHT", -84, 0)
	r.name:SetJustifyH("LEFT")
	r.name:SetHeight(18)
	r.info = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	r.info.skinSize = 14
	r.info:SetPoint("TOPLEFT", 34, -21)
	r.info:SetPoint("RIGHT", -84, 0)
	r.info:SetJustifyH("LEFT")
	r.info:SetJustifyV("TOP")
	r.info:SetHeight(14)
	return r
end

local function Create()
	panel = CreateFrame("Frame", "ShaggyRecipesLevel", TradeSkillFrame)
	panel:SetWidth(W)
	panel:SetHeight(H)
	panel:SetPoint("TOPLEFT", TradeSkillFrame, "TOPRIGHT", -34, -12)
	panel:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	panel:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	panel:EnableMouse(true)
	local y = -12
	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 22
	title:SetPoint("TOPLEFT", 12, y)
	title:SetText("ShaggyRecipes")
	y = y - 25
	local head = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	head.skinSize = 18
	head:SetPoint("TOPLEFT", 12, y)
	head:SetText("To raise your skill, make")
	y = y - 20
	panel.makeY = y
	panel.none = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	panel.none.skinSize = 15
	panel.none:SetPoint("TOPLEFT", 14, y - 4)
	panel.none:SetPoint("RIGHT", -12, 0)
	panel.none:SetJustifyH("LEFT")
	panel.none:SetText("Nothing you know teaches you any more. See \"learn\" below, or your trainer.")
	for k = 1, MAKE_ROWS do
		local r = Row(panel, y - (k - 1) * ROW_H)
		r:SetScript("OnClick", function(self) if self.entry then Pick(self.entry.index) end end)
		r:SetScript("OnEnter", function(self)
			local m = self.entry
			if not m then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not pcall(GameTooltip.SetTradeSkillItem, GameTooltip, m.index) then GameTooltip:SetText(m.name) end
			if m.c then GameTooltip:AddLine(Colors(m.c), 1, 1, 1) end
			GameTooltip:AddLine("Click to pick it in the profession window.", 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r.make = Button(r, "Make", 74, function()
			local m = r.entry
			if not m or m.avail <= 0 then return end
			Pick(m.index)
			DoTradeSkill(m.index, IsShiftKeyDown() and m.avail or 1)
		end, "Makes one. With Shift: as many as you have the reagents for.")
		r.make:SetPoint("TOPRIGHT", -2, -6)
		r.name:SetPoint("RIGHT", r.make, "LEFT", -6, 0)
		-- (the lines under the name start below the button, and so have the whole width)
		r.info:ClearAllPoints()
		r.info:SetPoint("TOPLEFT", 34, -27)
		r.info:SetPoint("RIGHT", -2, 0)
		rows[k] = r
	end
	y = y - MAKE_ROWS * ROW_H - 4
	panel.lhead = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	panel.lhead.skinSize = 18
	panel.lhead:SetPoint("TOPLEFT", 12, y)
	panel.lhead:SetText("Worth learning now")
	y = y - 20
	for k = 1, LEARN_ROWS do
		local r = Row(panel, y - (k - 1) * ROW_H)
		r:SetScript("OnEnter", function(self)
			local l = self.entry
			if not l then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not pcall(GameTooltip.SetHyperlink, GameTooltip, "enchant:" .. l.spell) then GameTooltip:SetText(GetSpellInfo(l.spell) or "?") end
			GameTooltip:AddLine(Colors(l.c), 1, 1, 1)
			if l.recipe then GameTooltip:AddLine("Sold as: " .. l.recipe[SR.NAME], 1, 0.82, 0) end
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r.map = Button(r, "Map", 74, function()
			local l = r.entry
			local rec = l and l.recipe
			if not rec then return end
			for _, v in ipairs(SR.Vendors(rec)) do
				local spot = v[2][3]
				if spot and spot[2] and SR.ShowOnMap(spot[1], spot[2], spot[3], v[2][1]) then return end
			end
			SR.Print("no vendor with a place on a map sells " .. rec[SR.NAME] .. ". /srecipes has the whole list.")
		end, "Opens the world map at a vendor who sells the recipe.")
		r.map:SetPoint("TOPRIGHT", -2, -6)
		r.name:SetPoint("RIGHT", r.map, "LEFT", -6, 0)
		r.info:SetPoint("RIGHT", r.map, "LEFT", -6, 0)
		lrows[k] = r
	end
	-- more suggestions than fit: the mouse wheel, or the bar at the right
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(self, delta) makeOffset = max(0, makeOffset - delta) Paint() end)
	bar = CreateFrame("Slider", nil, panel)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(10)
	bar:SetPoint("TOPRIGHT", -7, panel.makeY - 2)
	bar:SetHeight(H + panel.makeY - 56)
	bar.track = bar:CreateTexture(nil, "BACKGROUND")
	bar.track:SetTexture(WHITE)
	bar.track:SetAllPoints()
	bar.track:SetVertexColor(0, 0, 0, 0.45)
	local knob = bar:CreateTexture(nil, "ARTWORK")
	knob:SetTexture(WHITE)
	knob:SetVertexColor(0.78, 0.6, 0.25, 0.9)
	knob:SetWidth(10) knob:SetHeight(30)
	bar:SetThumbTexture(knob)
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	bar:SetScript("OnValueChanged", function(self, v)
		if self.busy then return end
		makeOffset = floor(v + 0.5)
		Paint()
	end)
	bar.shaggyNoDress = true
	foot = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	foot.skinSize = 15
	foot:SetPoint("BOTTOMLEFT", 12, 10)
	foot:SetPoint("RIGHT", -12, 0)
	foot:SetJustifyH("LEFT")
	foot:SetJustifyV("BOTTOM")
	foot:SetHeight(34)

	-- closing it: the X on the panel. It is back the next time the profession window is opened.
	local function Set(on)
		if on then panel:Show() Paint() else panel:Hide() end
	end
	panel.Set = Set
	local x = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	x:SetPoint("TOPRIGHT", 2, 2)
	x:SetScript("OnClick", function() Set(false) end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, panel) end
	-- the recipe picked changes: the top of the panel follows
	if TradeSkillFrame_SetSelection then hooksecurefunc("TradeSkillFrame_SetSelection", function() Paint() end) end
end

-- ------------------------------------------------------------------------------------------------
-- the profession window's own list: a tick "Has level ranks" where the game has its "Have Materials" tick. Ticked,
-- the grey recipes (which can no longer raise your skill) are left out: the lines of the list are written again
-- after the game has written them, without those (a heading stays while it has a recipe under it, or is folded).
-- ------------------------------------------------------------------------------------------------
local ticks, ShowTicks
local find

-- "Find Recipes", in the frame at the bottom left of the profession window. The game has "Create All" and the
-- number to make there; for enchants and tinkers, which are made one at a time, it leaves that frame empty.
local function ShowFind()
	if not find then return end
	local all = rawget(_G, "TradeSkillCreateAllButton")
	if all and all:IsShown() then find:Hide() else find:Show() end
end
local function MakeFind()
	if find or not rawget(_G, "TradeSkillCreateButton") then return end
	find = CreateFrame("Button", "ShaggyRecipesFindButton", TradeSkillFrame, "UIPanelButtonTemplate")
	find:SetWidth(165) find:SetHeight(TradeSkillCreateButton:GetHeight() or 22)
	-- (over the empty frame, on one line with the button beside it)
	find:SetPoint("CENTER", TradeSkillCreateButton, "CENTER", -125, 0)
	-- the top line of that frame would show above the button: dark instead
	local dark = find:CreateTexture(nil, "BACKGROUND")
	dark:SetTexture(WHITE)
	dark:SetVertexColor(0.03, 0.02, 0.02, 1)
	dark:SetPoint("TOPLEFT", 4, 0.5)
	dark:SetPoint("BOTTOMRIGHT", find, "TOPRIGHT", -4, -6)
	find:SetText("Find Recipes")
	find:SetScript("OnClick", function() SR.FindFor((GetTradeSkillLine())) end)
	find:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Find Recipes")
		GameTooltip:AddLine("The recipes vendors sell for this profession, and where to buy them.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	find:SetScript("OnLeave", function() GameTooltip:Hide() end)
	find.shaggyNoDress = true
	if TradeSkillFrame_SetSelection then hooksecurefunc("TradeSkillFrame_SetSelection", ShowFind) end
	if TradeSkillFrame_Update then hooksecurefunc("TradeSkillFrame_Update", ShowFind) end
end

local function ColorsOn()
	local grey = not SR.DB().noGrey
	return { optimal = true, medium = true, easy = true, trivial = grey }, grey
end

local function Filtered()
	local want = ColorsOn()
	local out, head, headHas = {}, nil, false
	local function Close()
		-- a heading with nothing under it goes (unless it is folded: then what is under it is not known)
		if head and not headHas then
			local _, _, _, open = GetTradeSkillInfo(out[head])
			if open then tremove(out, head) end
		end
	end
	for i = 1, GetNumTradeSkills() or 0 do
		local name, kind = GetTradeSkillInfo(i)
		if name then
			if kind == "header" then
				Close()
				out[#out + 1] = i
				head, headHas = #out, false
			elseif want[kind] or want[kind] == nil then
				out[#out + 1] = i
				headHas = true
			end
		end
	end
	Close()
	return out
end

local function ListAgain()
	if not ticks then return end
	local _, all = ColorsOn()
	if all or IsTradeSkillLinked and IsTradeSkillLinked() then return end
	local list = Filtered()
	local shown = TRADE_SKILLS_DISPLAYED or 8
	local textW = TRADE_SKILL_TEXT_WIDTH or 275
	FauxScrollFrame_Update(TradeSkillListScrollFrame, #list, shown, TRADE_SKILL_HEIGHT or 16, nil, nil, nil, TradeSkillHighlightFrame, 293, 316)
	local offset = max(0, min(FauxScrollFrame_GetOffset(TradeSkillListScrollFrame) or 0, max(0, #list - shown)))
	TradeSkillHighlightFrame:Hide()
	local picked = GetTradeSkillSelectionIndex()
	for i = 1, shown do
		local b = _G["TradeSkillSkill" .. i]
		local text, count, hl = _G["TradeSkillSkill" .. i .. "Text"], _G["TradeSkillSkill" .. i .. "Count"], _G["TradeSkillSkill" .. i .. "Highlight"]
		local index = list[i + offset]
		if b and index then
			local name, kind, avail, open = GetTradeSkillInfo(index)
			b:SetWidth(TradeSkillListScrollFrame:IsShown() and 293 or 323)
			local color = TradeSkillTypeColor and TradeSkillTypeColor[kind]
			if color then
				b:SetNormalFontObject(color.font)
				count:SetVertexColor(color.r, color.g, color.b)
				b.r, b.g, b.b = color.r, color.g, color.b
			end
			b:SetID(index)
			b:Show()
			if kind == "header" then
				b:SetText(name)
				text:SetWidth(textW)
				count:SetText("")
				b:SetNormalTexture(open and [[Interface\Buttons\UI-MinusButton-Up]] or [[Interface\Buttons\UI-PlusButton-Up]])
				hl:SetTexture([[Interface\Buttons\UI-PlusButton-Hilight]])
				b:UnlockHighlight()
			else
				b:SetNormalTexture("")
				hl:SetTexture("")
				if (avail or 0) <= 0 then
					b:SetText(" " .. name)
					text:SetWidth(textW)
					count:SetText("")
				else
					count:SetText("[" .. avail .. "]")
					b:SetText(" " .. name)
					text:SetWidth(textW - 2 - (count:GetWidth() or 30))
				end
				if picked == index then
					TradeSkillHighlightFrame:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
					TradeSkillHighlightFrame:Show()
					count:SetVertexColor(1, 1, 1)
					b:LockHighlight()
					b.isHighlighted = true
				else
					b:UnlockHighlight()
					b.isHighlighted = false
				end
			end
		elseif b then
			b:Hide()
		end
	end
end

local function MakeTicks()
	if ticks or not rawget(_G, "TradeSkillFrame") then return end
	ticks = {}
	-- exactly where the game's "Have Materials" tick is (the window's top left, 70, -46), and of its size
	local c = CreateFrame("CheckButton", "ShaggyRecipesRanksCheck", TradeSkillFrame, "UICheckButtonTemplate")
	c:SetWidth(24) c:SetHeight(24)
	c:SetPoint("TOPLEFT", TradeSkillFrame, "TOPLEFT", 70, -46)
	local label = rawget(_G, "ShaggyRecipesRanksCheckText")
	if label then
		local theirs = rawget(_G, "TradeSkillFrameAvailableFilterCheckButtonText")
		if theirs and theirs.GetFontObject and theirs:GetFontObject() then label:SetFontObject(theirs:GetFontObject()) end
		label:SetText("Has level ranks")
	end
	c:SetScript("OnClick", function(self)
		SR.DB().noGrey = self:GetChecked() and true or false
		FauxScrollFrame_SetOffset(TradeSkillListScrollFrame, 0)
		if TradeSkillListScrollFrameScrollBar then TradeSkillListScrollFrameScrollBar:SetValue(0) end
		TradeSkillFrame_Update()
	end)
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Has level ranks")
		GameTooltip:AddLine("Only recipes that can still raise your skill (orange, yellow and green). The grey ones are left out.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	c.shaggyNoDress = true
	ticks.check = c
	hooksecurefunc("TradeSkillFrame_Update", ListAgain)
end

ShowTicks = function()
	if not ticks then return end
	-- the game's "Have Materials" tick goes (unticked: it is a filter of its own)
	local gone = rawget(_G, "TradeSkillFrameAvailableFilterCheckButton")
	if gone then
		if gone:GetChecked() then
			gone:SetChecked(false)
			if TradeSkillOnlyShowMakeable then TradeSkillOnlyShowMakeable(false) end
		end
		gone:Hide()
	end
	ticks.check:SetChecked(SR.DB().noGrey and true or false)
	-- (someone else's profession, opened from a link: the game's own list)
	if IsTradeSkillLinked and IsTradeSkillLinked() then ticks.check:Hide() else ticks.check:Show() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("TRADE_SKILL_SHOW")
ev:RegisterEvent("TRADE_SKILL_UPDATE")
ev:RegisterEvent("BAG_UPDATE")
ev:SetScript("OnEvent", function(self, event)
	if not rawget(_G, "TradeSkillFrame") then return end
	if event == "TRADE_SKILL_SHOW" then
		if not panel then Create() end
		MakeTicks()
		ShowTicks()
		MakeFind()
		ShowFind()
		if ticks then pcall(ListAgain) end
		makeOffset = 0
		panel.Set(true)
	end
	if not panel or not panel:IsShown() then return end
	-- (many of these come at once: painted once, a moment later)
	self.t = 0
	self:SetScript("OnUpdate", function(s, e)
		s.t = s.t + e
		if s.t < 0.15 then return end
		s:SetScript("OnUpdate", nil)
		Paint()
	end)
end)
