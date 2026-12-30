--[[
	ShaggyRecipes: the window (/srecipes). On the left the recipes, on the right the one you picked: what it needs,
	what it costs, who of your characters could learn it, and its vendors, each with a "Map" button.
]]
local SR = ShaggyRecipes
local D = SR.data
local floor, max, min = math.floor, math.max, math.min

local WHITE = [[Interface\Buttons\WHITE8X8]]
local LIST_W, ROW_H, ROWS = 356, 20, 19
local WIN_W = 14 + LIST_W + 10 + LIST_W + 14       -- the two frames are the same width
local BAR_W = 16            -- the scroll bar at the right of the list
local VENDOR_ROWS = 8

local win, rows, vrows, detail = nil, {}, {}, {}
local shown, offset, picked = {}, 0, nil
local skillBtn, search, countText, checks, menuFrame = nil, nil, nil, {}, nil
local scrollBar
local only                  -- one profession, while the window was opened for it from the profession window

local COLOR = { can = "|cff40ff40", skill = "|cffff7030", rep = "|cffffd100", known = "|cff808080" }
local SIDE = { A = "|cff5599ffAlliance|r", H = "|cffff4040Horde|r", N = "|cffcccccceither side|r" }

local function Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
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
		b:SetScript("OnEnter", function(self) Tip(self, self:GetText() or text, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

local function QualityHex(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	return c and c.hex or "|cffffffff"
end

local function Money(copper)
	if GetCoinTextureString then return GetCoinTextureString(copper) end
	return ("%dg %ds %dc"):format(floor(copper / 10000), floor(copper / 100) % 100, copper % 100)
end

-- ------------------------------------------------------------------------------------------------
-- which recipes show
-- ------------------------------------------------------------------------------------------------
local function Here() return (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "" end

local function Filter()
	local db, me = SR.DB(), SR.Me()
	local text = (search and search:GetText() or ""):lower()
	local here = db.here and Here()
	local skill = only or db.skill
	shown = {}
	for _, r in ipairs(D.recipes) do
		local ok = (skill == "all") or (skill == "mine" and me.skills[r[SR.SKILL]] ~= nil) or (skill == r[SR.SKILL])
		if ok and text ~= "" and not r[SR.NAME]:lower():find(text, 1, true) then ok = false end
		local st
		if ok then
			st = SR.Status(r)
			-- (a favorite is shown whether it can be learned or not)
			if db.favOnly then ok = SR.IsFav(SR.FavKey(r))
			elseif (db.hideKnown and st == "known") or (db.canOnly and st ~= "can") then ok = false end
		end
		if ok then
			local vendors = SR.Vendors(r, not db.mySide)
			if #vendors == 0 then ok = false end
			if ok and here then
				ok = false
				for _, v in ipairs(vendors) do
					for i = 3, #v[2] do if v[2][i][1] == here then ok = true end end
				end
			end
		end
		if ok then shown[#shown + 1] = r end
	end
end

local function SkillLabel()
	local s = only or SR.DB().skill
	if s == "mine" then return "My professions" elseif s == "all" then return "All professions" end
	return D.skills[s] or "?"
end

-- ------------------------------------------------------------------------------------------------
-- painting
-- ------------------------------------------------------------------------------------------------
local function PaintDetail()
	local r = picked
	for _, v in ipairs(vrows) do v:Hide() end
	if not r then
		detail.name:SetText("")
		detail.icon:Hide()
		detail.text:SetText("Pick a recipe on the left.")
		detail.vhead:SetText("")
		return
	end
	local me = SR.Me()
	detail.name:SetText(QualityHex(r[SR.QUALITY]) .. r[SR.NAME] .. "|r")
	local icon = SR.Icon(r)
	if icon then detail.icon:SetTexture(icon) detail.icon:Show() else detail.icon:Hide() end
	local lines = {}
	local st = SR.Status(r)
	local rank = me.skills[r[SR.SKILL]]
	local need = ("%s %d"):format(D.skills[r[SR.SKILL]] or "?", r[SR.RANK])
	if st == "known" then lines[#lines + 1] = need .. "   |cff808080you know it|r"
	elseif st == "can" then lines[#lines + 1] = need .. "   |cff40ff40you can learn it|r"
	elseif st == "skill" then lines[#lines + 1] = need .. ("   |cffff7030your skill is %d|r"):format(rank)
	elseif st == "rep" then lines[#lines + 1] = need .. "   |cffffd100your standing is too low|r"
	else lines[#lines + 1] = need .. "   |cff999999not one of your professions|r" end
	if r[SR.REP] then
		lines[#lines + 1] = ("Needs %s with %s"):format(_G["FACTION_STANDING_LABEL" .. r[SR.STANDING]] or ("standing " .. r[SR.STANDING]), r[SR.REP])
	end
	if r[SR.PRICE] > 0 then lines[#lines + 1] = "Price: " .. Money(r[SR.PRICE]) end
	local others = SR.Others(r)
	if #others > 0 then
		local t = {}
		for _, o in ipairs(others) do
			t[#t + 1] = (o[2] == "can") and ("|cff40ff40" .. o[1] .. "|r") or (("|cffff7030%s (%d)|r"):format(o[1], o[3] or 0))
		end
		lines[#lines + 1] = "Your other characters: " .. table.concat(t, ", ")
	end
	detail.text:SetText(table.concat(lines, "\n"))
	local vendors = SR.Vendors(r, not SR.DB().mySide)
	detail.vhead:SetText(#vendors == 1 and "Sold by" or ("Sold by (" .. #vendors .. ")"))
	-- one line for each place a vendor stands (the nearest kind first: this zone)
	local list = {}
	local here = Here()
	for _, v in ipairs(vendors) do
		local npc = v[2]
		if #npc < 3 then list[#list + 1] = { v = v } end
		for i = 3, #npc do list[#list + 1] = { v = v, spot = npc[i], here = npc[i][1] == here } end
	end
	table.sort(list, function(a, b)
		if (a.here and 1 or 0) ~= (b.here and 1 or 0) then return a.here end
		return a.v[2][1] < b.v[2][1]
	end)
	for i, row in ipairs(vrows) do
		local e = list[i]
		if e then
			local npc, spot = e.v[2], e.spot
			row.entry = e
			local where = "|cff999999place not known|r"
			if spot then
				where = spot[2] and ("%s  %.1f, %.1f"):format(spot[1], spot[2], spot[3]) or spot[1]
				if e.here then where = "|cff40ff40" .. where .. "|r" end
			end
			row.name:SetText(npc[1])
			local extra = SIDE[npc[2]] or ""
			if e.v[3] and e.v[3] > 0 then extra = extra .. "   |cffffd100limited stock|r" end
			if e.v[4] then extra = extra .. "   |cffffffffcosts " .. e.v[4] .. "|r" end
			row.where:SetText(where .. "   " .. extra)
			if spot and spot[2] and SR.FindZone(spot[1]) then row.map:Enable() else row.map:Disable() end
			row:Show()
		end
	end
	if #list > #vrows then detail.more:SetText(("... and %d more"):format(#list - #vrows)) else detail.more:SetText("") end
end

local function PaintList()
	offset = max(0, min(offset, #shown - ROWS))
	-- the scroll bar: as long as the list is longer than what shows
	if scrollBar then
		local most = max(0, #shown - ROWS)
		scrollBar.busy = true
		scrollBar:SetMinMaxValues(0, most)
		scrollBar:SetValue(offset)
		scrollBar.busy = nil
		if most > 0 then scrollBar:Show() else scrollBar:Hide() end
	end
	local db = SR.DB()
	for i, row in ipairs(rows) do
		local r = shown[i + offset]
		row.recipe = r
		if r then
			local st = SR.Status(r)
			local right = (COLOR[st] or "|cffcccccc") .. r[SR.RANK] .. "|r"
			-- (the profession's name too, unless one profession was picked)
			if type(db.skill) ~= "number" then
				right = "|cff999999" .. (D.skills[r[SR.SKILL]] or "") .. "|r  " .. right
			end
			row.right:SetText(right)
			row.star:Put(SR.FavKey(r))
			row.glass:Put(SR.FavKey(r), st == "known")
			-- the picture of what it makes, then the name
			row.name:SetText(QualityHex(r[SR.QUALITY]) .. r[SR.NAME] .. "|r")
			local icon = SR.Icon(r)
			if icon then row.icon:SetTexture(icon) row.icon:Show() else row.icon:Hide() end
			if r == picked then row.sel:Show() else row.sel:Hide() end
			row:Show()
		else
			row:Hide()
		end
	end
	countText:SetText(#shown .. (#shown == 1 and " recipe" or " recipes") .. (SR.Scanning() and "   |cff999999(reading what you know...)|r" or ""))
end

local function Update()
	if not win or not win:IsShown() then return end
	Filter()
	local still = false
	for _, r in ipairs(shown) do if r == picked then still = true break end end
	if not still then picked = nil end
	skillBtn:SetText(SkillLabel())
	for _, c in ipairs(checks) do c:SetChecked(SR.DB()[c.key] and true or false) end
	PaintList()
	PaintDetail()
end
SR.Refresh = function() if win and win:IsShown() then Update() end end
function SR.IsOpen() return win and win:IsShown() end

local function SkillMenu()
	menuFrame = menuFrame or CreateFrame("Frame", "ShaggyRecipesMenu", UIParent, "UIDropDownMenuTemplate")
	local db = SR.DB()
	local now = only or db.skill
	local function Pick(v) db.skill = v only = nil offset = 0 Update() end
	local m = {
		{ text = "My professions", checked = now == "mine", func = function() Pick("mine") end },
		{ text = "All professions", checked = now == "all", func = function() Pick("all") end },
		{ text = "", disabled = true, notCheckable = true },
	}
	local names = {}
	for id, name in pairs(D.skills) do names[#names + 1] = { name, id } end
	table.sort(names, function(a, b) return a[1] < b[1] end)
	for _, n in ipairs(names) do
		m[#m + 1] = { text = n[1], checked = now == n[2], func = function() Pick(n[2]) end }
	end
	EasyMenu(m, menuFrame, "cursor", 0, 0, "MENU")
end

local function Check(x, y, key, label, tip)
	local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("TOPLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label.skinSize = 12
	c.label:SetPoint("LEFT", c, "RIGHT", 1, 0)
	c.label:SetText(label)
	c.key = key
	c:SetScript("OnClick", function(self) SR.DB()[key] = self:GetChecked() and true or false offset = 0 Update() end)
	c:SetScript("OnEnter", function(self) Tip(self, label, tip) end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	checks[#checks + 1] = c
	return c
end

local function Panel(parent, w, h)
	local f = CreateFrame("Frame", nil, parent)
	f:SetWidth(w) f:SetHeight(h)
	f:SetBackdrop({ bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	f:SetBackdropColor(0, 0, 0, 0.5)
	return f
end

local function Create()
	win = CreateFrame("Frame", "ShaggyRecipesWindow", UIParent)
	win:SetWidth(WIN_W) win:SetHeight(520)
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
	tinsert(UISpecialFrames, "ShaggyRecipesWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyRecipes")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	-- which recipes
	skillBtn = Button(win, "My professions", 170, SkillMenu, "Which professions' recipes are listed.")
	skillBtn:SetPoint("TOPLEFT", 14, -44)
	search = CreateFrame("EditBox", "ShaggyRecipesSearch", win, "InputBoxTemplate")
	search:SetWidth(150) search:SetHeight(20)
	search:SetPoint("LEFT", skillBtn, "RIGHT", 14, 0)
	search:SetAutoFocus(false)
	search:SetScript("OnTextChanged", function() offset = 0 Update() end)
	search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	search:SetScript("OnEnter", function(self) Tip(self, "Search", "Part of a recipe's name.") end)
	search:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Check(372, -44, "favOnly", "Favorites only", "Only the recipes with a gold star, also those you know or cannot learn yet. Click the star of a recipe to make it a favorite.")
	Check(14, -70, "hideKnown", "Hide what I know", "Recipes this character has already learned are left out.")
	Check(150, -70, "canOnly", "Only what I can learn now", "Only recipes this character has the skill (and the standing) for, and does not know yet.")
	Check(340, -70, "here", "Sold in this zone", "Only recipes a vendor in the zone you are in sells.")
	Check(480, -70, "mySide", "My side's vendors only", "Vendors of the other side are left out.")

	-- the list
	local list = Panel(win, LIST_W, ROWS * ROW_H + 6)
	list:SetPoint("TOPLEFT", 14, -98)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(self, delta) offset = max(0, offset - delta * 3) PaintList() end)
	scrollBar = CreateFrame("Slider", nil, list)
	scrollBar:SetOrientation("VERTICAL")
	scrollBar:SetWidth(BAR_W - 4)
	scrollBar:SetPoint("TOPRIGHT", -4, -5)
	scrollBar:SetPoint("BOTTOMRIGHT", -4, 5)
	scrollBar.track = scrollBar:CreateTexture(nil, "BACKGROUND")
	scrollBar.track:SetTexture(WHITE)
	scrollBar.track:SetAllPoints()
	scrollBar.track:SetVertexColor(0, 0, 0, 0.45)
	local knob = scrollBar:CreateTexture(nil, "ARTWORK")
	knob:SetTexture(WHITE)
	knob:SetVertexColor(0.78, 0.6, 0.25, 0.9)
	knob:SetWidth(BAR_W - 4) knob:SetHeight(36)
	scrollBar:SetThumbTexture(knob)
	scrollBar:SetMinMaxValues(0, 0)
	scrollBar:SetValueStep(1)
	scrollBar:SetValue(0)
	scrollBar:SetScript("OnValueChanged", function(self, v)
		if self.busy then return end
		offset = floor(v + 0.5)
		PaintList()
	end)
	scrollBar.shaggyNoDress = true
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, list)
		r:SetWidth(LIST_W - 6 - BAR_W) r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 3, -3 - (i - 1) * ROW_H)
		r.sel = r:CreateTexture(nil, "BACKGROUND")
		r.sel:SetTexture(WHITE)
		r.sel:SetAllPoints()
		r.sel:SetVertexColor(1, 0.82, 0, 0.18)
		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetTexture(WHITE)
		hl:SetAllPoints()
		hl:SetVertexColor(1, 1, 1, 0.10)
		r.right = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		r.right.skinSize = 11
		r.right:SetPoint("RIGHT", -42, 0)
		r.star = SR.Star(r, 14)
		r.star:SetPoint("RIGHT", -3, 0)
		r.glass = SR.Glass(r, 15)
		r.glass:SetPoint("RIGHT", -20, 0)
		r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		r.name.skinSize = 12
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetWidth(16) r.icon:SetHeight(16)
		r.icon:SetPoint("LEFT", 4, 0)
		r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		r.name:SetPoint("LEFT", 24, 0)
		r.name:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
		r.name:SetJustifyH("LEFT")
		r.name:SetHeight(ROW_H - 4)
		r:SetScript("OnClick", function(self)
			local rec = self.recipe
			if not rec then return end
			-- Shift-click: the recipe as a link in chat
			if IsShiftKeyDown() then
				local _, link = GetItemInfo(rec[SR.ID])
				if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) return end
			end
			picked = rec
			PaintList()
			PaintDetail()
		end)
		r:SetScript("OnEnter", function(self)
			if not self.recipe then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetHyperlink("item:" .. self.recipe[SR.ID])
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rows[i] = r
	end
	countText = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	countText.skinSize = 12
	countText:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 4, -6)

	-- the recipe picked
	local box = Panel(win, WIN_W - 14 - LIST_W - 10 - 14, ROWS * ROW_H + 6)
	box:SetPoint("TOPLEFT", list, "TOPRIGHT", 10, 0)
	detail.name = box:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	detail.name.skinSize = 16
	detail.icon = box:CreateTexture(nil, "ARTWORK")
	detail.icon:SetWidth(22) detail.icon:SetHeight(22)
	detail.icon:SetPoint("TOPLEFT", 10, -8)
	detail.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	detail.name:SetPoint("TOPLEFT", 38, -10)
	detail.name:SetPoint("RIGHT", -10, 0)
	detail.name:SetJustifyH("LEFT")
	detail.name:SetHeight(18)
	-- point at the picture or the name: the recipe's own tooltip
	local over = CreateFrame("Button", nil, box)
	over:SetPoint("TOPLEFT", 8, -6)
	over:SetPoint("RIGHT", -8, 0)
	over:SetHeight(26)
	over:SetScript("OnEnter", function(self)
		if not picked then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		GameTooltip:SetHyperlink("item:" .. picked[SR.ID])
		GameTooltip:Show()
	end)
	over:SetScript("OnLeave", function() GameTooltip:Hide() end)
	over:SetScript("OnClick", function()
		-- Shift-click: the recipe as a link in chat
		if picked and IsShiftKeyDown() then
			local _, link = GetItemInfo(picked[SR.ID])
			if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
		end
	end)
	detail.over = over
	detail.text = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	detail.text.skinSize = 13
	detail.text:SetPoint("TOPLEFT", 10, -34)
	detail.text:SetPoint("RIGHT", -10, 0)
	detail.text:SetJustifyH("LEFT")
	detail.text:SetJustifyV("TOP")
	detail.vhead = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	detail.vhead.skinSize = 14
	detail.vhead:SetPoint("TOPLEFT", 10, -122)
	for i = 1, VENDOR_ROWS do
		local v = CreateFrame("Frame", nil, box)
		v:SetHeight(30)
		v:SetPoint("TOPLEFT", 8, -142 - (i - 1) * 30)
		v:SetPoint("RIGHT", -8, 0)
		v.map = Button(v, "Map", 54, function(self)
			local e = v.entry
			if e and e.spot and e.spot[2] and SR.ShowOnMap(e.spot[1], e.spot[2], e.spot[3], e.v[2][1]) then
				-- the window steps aside for the map (a small map would open behind it) and comes back when the map closes
				if not win.mapHook then
					win.mapHook = true
					WorldMapFrame:HookScript("OnHide", function() if win.back then win.back = nil win:Show() end end)
				end
				win.back = true
				win:Hide()
			end
		end, "Opens the world map at the vendor's zone, with a pin where they stand. Right-click a pin to remove it.")
		v.map:SetPoint("RIGHT", 0, 0)
		v.name = v:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		v.name.skinSize = 13
		v.name:SetPoint("TOPLEFT", 2, -1)
		v.name:SetPoint("RIGHT", v.map, "LEFT", -6, 0)
		v.name:SetJustifyH("LEFT")
		v.where = v:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		v.where.skinSize = 11
		v.where:SetPoint("TOPLEFT", 2, -15)
		v.where:SetPoint("RIGHT", v.map, "LEFT", -6, 0)
		v.where:SetJustifyH("LEFT")
		v.where:SetHeight(12)
		vrows[i] = v
	end
	detail.more = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	detail.more.skinSize = 11
	detail.more:SetPoint("BOTTOMLEFT", 10, 8)

	local clear = Button(win, "Clear all recipe pins", 200, function()
		if #SR.pins == 0 then SR.Print("there are no recipe pins on the map.") return end
		StaticPopupDialogs["SHAGGYRECIPES_PINS"] = StaticPopupDialogs["SHAGGYRECIPES_PINS"] or {
			text = "%s", button1 = YES or "Yes", button2 = NO or "No",
			OnAccept = function() SR.ClearPins() end,
			timeout = 0, whileDead = 1, hideOnEscape = 1,
		}
		StaticPopup_Show("SHAGGYRECIPES_PINS", ("Take all %d recipe %s off the map?"):format(#SR.pins, #SR.pins == 1 and "pin" or "pins"))
	end, "Takes every recipe pin off the world map. (One pin: right-click it on the map.)")
	clear:SetPoint("BOTTOMRIGHT", -14, 12)

	win:SetScript("OnShow", function()
		SR.ReadSkills()
		SR.Scan()
		Update()
	end)
	win:SetScript("OnHide", function() only = nil end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SR.ToggleWindow()
	if not win then Create() end
	if win:IsShown() then win:Hide() else win:Show() end
end

-- the window for one profession, by its name (a second time closes it). Your own choice of professions is kept:
-- it is back the next time the window is opened by itself.
function SR.FindFor(name)
	if not win then Create() end
	local id
	for k, n in pairs(D.skills) do if n == name then id = k end end
	if win:IsShown() and only == id then win:Hide() return end
	only, offset = id, 0
	if win:IsShown() then Update() else win:Show() end
end
