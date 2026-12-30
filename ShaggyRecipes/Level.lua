--[[
	ShaggyRecipes: help with levelling a profession, in a panel at the side of the profession window.
	  What to make next      the few recipes you know that raise your skill most cheaply: what the reagents cost
	                         (a vendor's price for what vendors always have, auction prices from the Shaggy price store
	                         for the rest, else about a vendor's price) for each
	                         point of skill, as it is expected to go. Click one to pick it in the profession window;
	                         "Make" makes as many as you can (Shift: one)
	  What to learn          recipes you could learn now that would teach better: from your trainer, or a recipe a
	                         vendor sells ("Map" shows the vendor)
	  Favorites              the second page: the recipes with a gold star (click the star beside a recipe in the profession
	                         window's list), what they take and what that costs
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

-- what one takes, a line each, from the profession window: green what you have of it, orange what you still need. (Of a
-- reagent you have some of, but not enough: a line for each)
local function ReagentList(i)
	local out = {}
	for r = 1, GetTradeSkillNumReagents(i) or 0 do
		local name, _, need, have = GetTradeSkillReagentInfo(i, r)
		if name then
			need = need or 1
			have = min(have or 0, need)
			if have > 0 then out[#out + 1] = ("|cff40ff40%dx %s|r"):format(have, name) end
			if have < need then out[#out + 1] = ("|cffff7030%dx %s|r"):format(need - have, name) end
		end
	end
	return out
end

-- what one of an item costs, in copper: the vendor's price when a vendor always has it (Data.lua), else what it goes for at the auction house when the Shaggy price store knows
-- (ShaggyTooltips, ShaggyAuctions), else about what a vendor asks (four times what a vendor pays); nil if not known
local function Price(link)
	local id = link and tonumber(link:match("item:(%d+)"))
	if not id then return nil end
	local mine = D.sideGoods and D.sideGoods[UnitFactionGroup("player") == "Horde" and "H" or "A"]
	local vendor = (D.goods and D.goods[id]) or (mine and mine[id])
	if vendor then return vendor end
	if ShaggyPrices and ShaggyPrices.Get then
		local market, low = ShaggyPrices.Get(id)
		if (market or 0) > 0 then return market end
		if (low or 0) > 0 then return low end
	end
	local sell = select(11, GetItemInfo(id))
	if (sell or 0) > 0 then return sell * 4 end
	return nil
end

SR.Price = Price

-- a price in few letters, for a line that has to stay one line: its two biggest coins ("62g 11s", "3s 20c")
local function Brief(c)
	c = floor(c + 0.5)
	if c >= 10000 then c = floor(c / 100 + 0.5) * 100 end
	local g, s, k = floor(c / 10000), floor(c / 100) % 100, c % 100
	local text = ""
	if g > 0 then text = "|cffffd700" .. g .. "g|r " end
	if s > 0 or g > 0 then text = text .. "|cffc7c7cf" .. s .. "s|r " end
	if g == 0 then text = text .. "|cffeda55f" .. k .. "c|r " end
	return text
end

-- what the reagents for one cost; nil if the price of any of them is not known. And how many reagents that is
local function Cost(i)
	local count, gold, priced = 0, 0, true
	for r = 1, GetTradeSkillNumReagents(i) or 0 do
		local _, _, need = GetTradeSkillReagentInfo(i, r)
		need = need or 0
		count = count + need
		local each = Price(GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(i, r))
		if each then gold = gold + each * need else priced = false end
	end
	return priced and gold or nil, count
end

local BEST = 6          -- only the cheapest few are suggested

-- ------------------------------------------------------------------------------------------------
-- what to make, what to learn
-- ------------------------------------------------------------------------------------------------
-- the recipes of yours that were seen in the window. (With a heading folded, a filter or a search it shows only some of
-- them: the others are not to be learned for that)
local seen = {}

-- can your class and your side learn this at all? (engineering goggles are for the classes that wear their armor)
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local function ForMe(spell)
	local mask = D.only and D.only[spell]
	if not mask then return true end
	local classes, sides = mask % 4096, mask - mask % 4096
	if classes > 0 and bit.band(classes, CLASS_BIT[select(2, UnitClass("player")) or ""] or 0) == 0 then return false end
	return sides == 0 or sides == (UnitFactionGroup("player") == "Horde" and 8192 or 4096)
end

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
				local gold, reagents = Cost(i)
				make[#make + 1] = { index = i, spell = spell, name = name, kind = kind, avail = avail or 0, c = c, chance = chance,
					cost = max(1, reagents) / chance, gold = gold and (gold / chance) or nil }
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
		if not known[spell] and not (mine and seen[spell]) and ForMe(spell) then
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

-- the favorites of the profession shown, by name: those in the window's list, and those that are not (not learned yet, or
-- under a folded heading)
local function Favorites()
	local skillName, rank, top = GetTradeSkillLine()
	local skill = bySkillName[skillName or ""]
	local list, have = {}, {}
	local mine = not (IsTradeSkillLinked and IsTradeSkillLinked())
	for i = 1, GetNumTradeSkills() or 0 do
		local name, kind, avail = GetTradeSkillInfo(i)
		local spell = name and kind ~= "header" and SpellOf(i)
		if spell and mine then seen[spell] = true end
		if spell and SR.IsFav(spell) then
			have[spell] = true
			list[#list + 1] = { index = i, spell = spell, name = name, kind = kind, avail = avail or 0, gold = Cost(i), fav = true }
		end
	end
	local crafts = skill and Crafts(skill) or {}
	local sold = {}
	for _, r in ipairs(D.recipes or {}) do if r[SR.SKILL] == skill then sold[SR.FavKey(r)] = r end end
	for key in pairs(SR.DB().fav) do
		if not have[key] and (crafts[key] or sold[key]) then
			local r = sold[key]
			local name, _, icon
			if type(key) == "number" then name, _, icon = GetSpellInfo(key) end
			list[#list + 1] = { spell = key, name = name or r and r[SR.NAME] or "?", icon = icon or r and SR.Icon(r), avail = 0, fav = true, recipe = r,
				note = mine and seen[key] and "|cff999999not in the list now: unfold its heading,\nor clear the search|r"
					or r and "|cffffd100not learned yet: a vendor sells the recipe|r" or "|cffffd100not learned yet|r" }
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return { skill = skill, name = skillName, rank = rank or 0, top = top or 0, make = list, learn = {}, crafts = crafts }
end
-- how many there are, for the button
local function CountFavs(skill)
	local n, crafts, keys = 0, skill and Crafts(skill) or {}, {}
	for _, r in ipairs(D.recipes or {}) do if r[SR.SKILL] == skill then keys[SR.FavKey(r)] = true end end
	for key in pairs(SR.DB().fav) do if crafts[key] or keys[key] then n = n + 1 end end
	return n
end

local function ToVendor(rec)
	for _, v in ipairs(SR.Vendors(rec)) do
		local spot = v[2][3]
		if spot and spot[2] and SR.ShowOnMap(spot[1], spot[2], spot[3], v[2][1]) then return end
	end
	SR.Print("no vendor with a place on a map sells " .. rec[SR.NAME] .. ". /srecipes has the whole list.")
end
SR.ToVendor = ToVendor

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

-- a tracked recipe that was seen in the window is learned
local function Learned()
	for _, t in ipairs(SR.TrackList()) do
		if not t[3] and seen[t[1]] then t[3] = true if SR.TrackerSoon then SR.TrackerSoon() end end
	end
end

-- the recipe asked for from the tracker: picked, once its profession's window is there
local function PickSpell(spell)
	for turn = 1, 2 do
		for i = 1, GetNumTradeSkills() or 0 do
			local _, kind = GetTradeSkillInfo(i)
			if kind and kind ~= "header" and SpellOf(i) == spell then Pick(i) return end
		end
		-- (not in the list: under a folded heading?)
		if turn == 1 and ExpandTradeSkillSubClass then ExpandTradeSkillSubClass(0) end
	end
	SR.Print((GetSpellInfo(spell) or "it") .. " is not in the list of your profession window.")
end
function SR.OpenRecipe(spell)
	local skill = SR.Needs(spell)
	local name = skill and D.skills[skill]
	if not name or not SR.Me().skills[skill] then SR.Print("this character does not have " .. (name or "that profession") .. ".") return end
	if rawget(_G, "TradeSkillFrame") and TradeSkillFrame:IsShown() and GetTradeSkillLine() == name and not (IsTradeSkillLinked and IsTradeSkillLinked()) then
		PickSpell(spell)
	else
		SR.want = spell
		-- (the window of mining is the smelting spell's)
		CastSpellByName(skill == 186 and GetSpellInfo(2656) or name)
	end
end

local function Paint()
	if not panel or not panel:IsShown() then return end
	local favs = SR.DB().page == "fav"
	local t = favs and Favorites() or Think()
	Learned()
	local count = CountFavs(t.skill)
	panel.tabs[2]:SetText(count > 0 and "Favorites (" .. count .. ")" or "Favorites")
	for k, b in ipairs(panel.tabs) do
		b:SetWidth(b:GetTextWidth() + 40)
		if (k == 2) == favs then b.line:Show() b:SetAlpha(1) else b.line:Hide() b:SetAlpha(0.6) end
	end
	-- what to make: the name with its chance beside it, and under it what is missing, a line each. The lines
	-- are as tall as they need to be, and as many are shown as there is room for.
	local LINE = 17
	local y = panel.makeY
	local room = panel.makeY - (-(H - 48 - ((#t.learn > 0) and (24 + min(#t.learn, LEARN_ROWS) * ROW_H) or 0)))
	-- each suggestion's words and how tall they stand
	for _, m in ipairs(t.make) do
		local text, lines
		if m.note then
			text, lines = m.note, select(2, m.note:gsub("\n", "")) + 1
		elseif m.avail > 0 then
			-- what one takes, all of it in your bags
			local list = ReagentList(m.index)
			tinsert(list, 1, ("|cffffffffyou can make %d|r"):format(m.avail))
			text, lines = table.concat(list, "\n"), #list
		else
			local list = ReagentList(m.index)
			if not list[1] then list[1] = "|cffff7030cannot be made now|r" end
			text, lines = table.concat(list, "\n"), max(1, #list)
		end
		-- under the name: the chance and what a point costs, then the reagents
		local first
		if m.fav then first = m.gold and "|cff999999costs|r " .. Brief(m.gold) .. "|cff999999to make|r"
		else
			first = ("|cffcccccc%d%% to level|r"):format(m.chance * 100 + 0.5)
			if m.gold then first = first .. "  " .. Brief(m.gold) .. "|cff999999a point|r" end
		end
		m.text = (first and first .. "\n" or "") .. text
		m.tall = 28 + (lines + (first and 1 or 0)) * LINE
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
			row.icon:SetTexture(m.index and GetTradeSkillIcon(m.index) or m.icon or [[Interface\Icons\INV_Misc_QuestionMark]])
			row.star:Put(m.spell)
			row.glass:Put(m.spell, m.index and true)
			row.name:SetText((TYPE_COLOR[m.kind] or "") .. m.name .. "|r")
			row.info:SetHeight(m.tall - 28)
			row.info:SetText(m.text)
			row:SetHeight(m.tall)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 8, y - used)
			row:SetPoint("RIGHT", -20, 0)
			-- (one that is not learned: the way to who sells it)
			row.make:SetText(m.index and "Make" or "Map")
			if m.index or m.recipe then row.make:Show() else row.make:Hide() end
			if m.avail > 0 or (not m.index and m.recipe) then row.make:Enable() else row.make:Disable() end
			row:Show()
			used = used + m.tall + 4
		else
			if m then full = true end
			row.entry = nil
			row:Hide()
		end
	end
	panel.none:SetText(favs and "No favorites in this profession yet. Click the star beside a recipe in the list on the left."
		or "Nothing you know teaches you any more. See \"learn\" below, or your trainer.")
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
	if favs then wipe(lines) end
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
	-- the two pages
	panel.tabs = {}
	for k, words in ipairs({ "Raise your skill", "Favorites" }) do
		local b = Button(panel, words, 120, function()
			SR.DB().page = k == 2 and "fav" or nil
			makeOffset = 0
			Paint()
		end)
		b:SetHeight(22)
		if k == 1 then b:SetPoint("TOPLEFT", 10, y - 1) else b:SetPoint("LEFT", panel.tabs[k - 1], "RIGHT", 2, 0) end
		b.line = b:CreateTexture(nil, "OVERLAY")
		b.line:SetTexture(WHITE)
		b.line:SetVertexColor(1, 0.82, 0, 1)
		b.line:SetHeight(2)
		b.line:SetPoint("BOTTOMLEFT", 12, -2) b.line:SetPoint("BOTTOMRIGHT", -12, -2)
		panel.tabs[k] = b
	end
	y = y - 30
	panel.makeY = y
	panel.none = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	panel.none.skinSize = 15
	panel.none:SetPoint("TOPLEFT", 14, y - 4)
	panel.none:SetPoint("RIGHT", -12, 0)
	panel.none:SetJustifyH("LEFT")
	for k = 1, MAKE_ROWS do
		local r = Row(panel, y - (k - 1) * ROW_H)
		r:SetScript("OnClick", function(self) if self.entry and self.entry.index then Pick(self.entry.index) end end)
		r:SetScript("OnEnter", function(self)
			local m = self.entry
			if not m then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not m.index then
				if not (type(m.spell) == "number" and pcall(GameTooltip.SetHyperlink, GameTooltip, "enchant:" .. m.spell)) then GameTooltip:SetText(m.name) end
				GameTooltip:Show()
				return
			end
			if not pcall(GameTooltip.SetTradeSkillItem, GameTooltip, m.index) then GameTooltip:SetText(m.name) end
			if m.c then GameTooltip:AddLine(Colors(m.c), 1, 1, 1) end
			GameTooltip:AddLine("Click to pick it in the profession window.", 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r.make = Button(r, "Make", 74, function()
			local m = r.entry
			if m and not m.index and m.recipe then ToVendor(m.recipe) return end
			if not m or m.avail <= 0 then return end
			Pick(m.index)
			DoTradeSkill(m.index, IsShiftKeyDown() and 1 or m.avail)
		end, "Makes as many as you have the reagents for. With Shift: just one. Moving stops it.")
		r.make:SetScript("OnEnter", function(self)
			local make = r.entry and r.entry.index
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(make and "Make" or "Map")
			GameTooltip:AddLine(make and "Makes as many as you have the reagents for. With Shift: just one. Moving stops it." or "Opens the world map at a vendor who sells the recipe.", 1, 1, 1, true)
			GameTooltip:Show()
		end)
		r.star = SR.Star(r, 16)
		r.star:SetPoint("TOPRIGHT", r.make, "BOTTOMRIGHT", -4, -4)
		r.glass = SR.Glass(r, 17)
		r.glass:SetPoint("RIGHT", r.star, "LEFT", -5, 0)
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
			ToVendor(rec)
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

-- the star and the glass (favorite, tracked) at the end of each line of the profession window's list
local stars, glasses = {}, {}
local function ListStars()
	local linked = IsTradeSkillLinked and IsTradeSkillLinked()
	for i = 1, TRADE_SKILLS_DISPLAYED or 8 do
		local b = _G["TradeSkillSkill" .. i]
		if b then
			local s = stars[i]
			if not s then
				s = SR.Star(b, 13)
				s:SetPoint("LEFT", b, "LEFT", 279, 0)
				s:SetFrameLevel(b:GetFrameLevel() + 2)
				stars[i] = s
				local g = SR.Glass(b, 14)
				g:SetPoint("RIGHT", s, "LEFT", -3, 0)
				g:SetFrameLevel(b:GetFrameLevel() + 2)
				glasses[i] = g
			end
			local _, kind = GetTradeSkillInfo(b:GetID() or 0)
			local spell = not linked and b:IsShown() and kind and kind ~= "header" and SpellOf(b:GetID()) or nil
			s:Put(spell)
			glasses[i]:Put(spell, true)
			-- a long name ends before them
			local text, count = _G["TradeSkillSkill" .. i .. "Text"], _G["TradeSkillSkill" .. i .. "Count"]
			if spell and text and text:GetLeft() and b:GetLeft() then
				local room = 258 - (text:GetLeft() - b:GetLeft())
				if count and (count:GetText() or "") ~= "" then room = room - (count:GetStringWidth() or 0) - 4 end
				if (text:GetWidth() or 0) > room then text:SetWidth(room) end
			end
		end
	end
end
SR.ListStars = function() if rawget(_G, "TradeSkillFrame") and TradeSkillFrame:IsShown() then ListStars() end end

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
	hooksecurefunc("TradeSkillFrame_Update", ListStars)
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
		if ticks then pcall(ListAgain) pcall(ListStars) end
		makeOffset = 0
		panel.Set(true)
	end
	-- (from the tracker: the recipe that was clicked, a moment after the window came up)
	if not panel or not (panel:IsShown() or SR.want) then return end
	-- (many of these come at once: painted once, a moment later)
	self.t = 0
	self:SetScript("OnUpdate", function(s, e)
		s.t = s.t + e
		if s.t < 0.15 then return end
		s:SetScript("OnUpdate", nil)
		local want = SR.want
		SR.want = nil
		if want and TradeSkillFrame:IsShown() then PickSpell(want) end
		Paint()
	end)
end)
