--[[
	ShaggyBuffs: the assignments window (/sbuffs). A line for each paladin in the group, a column for each class
	(and pets) and one for the aura. Click a square for the next blessing that paladin knows, right-click for the one
	before, Shift-click to give the whole line that blessing. You can change your own line; the raid leader and
	assistants (the party leader in a party) can change everyone's, and so can anyone for a paladin who allows it.
]]
local SBF = ShaggyBuffs

local ROWS, CELL, NAME_W = 8, 30, 130
local WHITE = [[Interface\Buttons\WHITE8X8]]
local win, rows, checks = nil, {}, {}
local sealCells = {}
local NC = #SBF.CLASSES

local function Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end

local function Cell(parent)
	local c = CreateFrame("Button", nil, parent)
	c:SetWidth(CELL - 2) c:SetHeight(CELL - 2)
	c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c.back = c:CreateTexture(nil, "BACKGROUND")
	c.back:SetTexture(WHITE)
	c.back:SetAllPoints()
	c.back:SetVertexColor(0.1, 0.09, 0.08, 0.9)
	c.icon = c:CreateTexture(nil, "ARTWORK")
	c.icon:SetPoint("TOPLEFT", 2, -2)
	c.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	c.hl = c:CreateTexture(nil, "HIGHLIGHT")
	c.hl:SetTexture(WHITE)
	c.hl:SetAllPoints()
	c.hl:SetVertexColor(1, 1, 1, 0.12)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return c
end

local function Update()
	if not win or not win:IsShown() then return end
	local list = SBF.PallyList()
	for i, r in ipairs(rows) do
		local name = list[i]
		if name then
			local p = SBF.pallys[name]
			local can = SBF.CanEdit(name)
			r.pally = name
			r.name:SetText(name .. ((p.symbols or 0) > 0 and ("  |cff999999" .. p.symbols .. "|r") or ""))
			if can then r.name:SetTextColor(1, 0.82, 0) else r.name:SetTextColor(0.7, 0.7, 0.7) end
			for class, c in ipairs(r.cells) do
				local b = SBF.BLESSINGS[tonumber(p.assign[class]) or 0]
				c.icon:SetTexture(b and b.icon or nil)
				-- a class nobody here plays is dimmed
				local here = SBF.roster[class] ~= nil
				c:SetAlpha((here and 1 or 0.35) * (can and 1 or 0.7))
			end
			local a = SBF.AURAS[tonumber(p.aura) or 0]
			r.aura.icon:SetTexture(a and a.icon or nil)
			r.aura:SetAlpha(can and 1 or 0.7)
			r:Show()
		else
			r.pally = nil
			r:Hide()
		end
	end
	if #list == 0 then
		win.note:SetText(SBF.isPaladin and "Nothing known about you yet." or "No paladins with PallyPower or ShaggyBuffs in your group.")
	elseif #list > ROWS then
		win.note:SetText((#list - ROWS) .. " more paladins are not shown.")
	else
		win.note:SetText(SBF.InGroup() and "Gold names: the lines you may change." or "You are alone: this is your own line.")
	end
	local db = SBF.DB()
	for _, c in ipairs(checks) do c:SetChecked(db[c.key] and true or false) end
	if win.seals then win.seals:SetText("Seals: " .. math.max(1, math.min(SBF.SealsKnown and SBF.SealsKnown() or 1, tonumber(db.sealCount) or 1))) end
	-- which seal each seal button casts
	local picks = SBF.SealPicks and SBF.SealPicks() or {}
	for i, c in ipairs(sealCells) do
		local s = db.seal and picks[i] and SBF.SEALS[picks[i]]
		if s then
			c.seal = picks[i]
			c.icon:SetTexture(s.icon)
			c:Show()
		else
			c:Hide()
		end
	end
end
SBF.WindowUpdate = Update

local function Check(x, y, key, label, tip, after)
	local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("TOPLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label.skinSize = 13
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	c.key = key
	c:SetScript("OnClick", function(self)
		SBF.DB()[key] = self:GetChecked() and true or false
		if after then after() end
	end)
	c:SetScript("OnEnter", function(self) Tip(self, label, tip) end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	checks[#checks + 1] = c
	return c
end

local function Button(text, w, x, y, click, tip)
	local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetPoint("BOTTOMLEFT", x, y)
	b:SetText(text)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) Tip(self, text, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

local function Create()
	local gridW = NAME_W + (NC + 1) * CELL + 10
	win = CreateFrame("Frame", "ShaggyBuffsWindow", UIParent)
	win:SetWidth(gridW + 28) win:SetHeight(96 + ROWS * CELL + 180)
	win:SetPoint("CENTER", 0, 40)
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
	tinsert(UISpecialFrames, "ShaggyBuffsWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyBuffs: blessings")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	-- the heads of the columns: a class each, then the aura
	local top = -46
	for class = 1, NC + 1 do
		local h = CreateFrame("Frame", nil, win)
		h:SetWidth(CELL - 2) h:SetHeight(CELL - 2)
		h:SetPoint("TOPLEFT", 14 + NAME_W + (class - 1) * CELL + (class > NC and 10 or 0), top)
		h:EnableMouse(true)
		h.icon = h:CreateTexture(nil, "ARTWORK")
		h.icon:SetAllPoints()
		if class <= NC then
			SBF.ClassIcon(h.icon, class)
			h:SetScript("OnEnter", function(self)
				local n = SBF.roster[class] and #SBF.roster[class] or 0
				Tip(self, SBF.ClassName(class), n > 0 and (n .. " here") or "none here")
			end)
		else
			h.icon:SetTexture([[Interface\Icons\Spell_Holy_DevotionAura]])
			h.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			h:SetScript("OnEnter", function(self) Tip(self, "Aura") end)
		end
		h:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, win)
		r:SetWidth(gridW) r:SetHeight(CELL)
		r:SetPoint("TOPLEFT", 14, top - CELL - (i - 1) * CELL)
		r.name = r:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		r.name.skinSize = 14
		r.name:SetPoint("LEFT", 2, 0)
		r.name:SetWidth(NAME_W - 6)
		r.name:SetJustifyH("LEFT")
		r.cells = {}
		for class = 1, NC do
			local c = Cell(r)
			c:SetPoint("LEFT", NAME_W + (class - 1) * CELL, 0)
			c:SetScript("OnClick", function(self, mouse)
				local name = r.pally
				if not name then return end
				if not SBF.CanEdit(name) then SBF.Print("only " .. name .. ", the leader or an assistant can change that.") return end
				local p = SBF.pallys[name]
				local b = SBF.NextBlessing(name, p.assign[class], mouse == "RightButton")
				if IsShiftKeyDown() then SBF.SetAll(name, b) else SBF.SetAssign(name, class, b) end
			end)
			c:SetScript("OnEnter", function(self)
				local name = r.pally
				local p = name and SBF.pallys[name]
				if not p then return end
				local b = tonumber(p.assign[class]) or 0
				local bl = SBF.BLESSINGS[b]
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:SetText(name .. ": " .. SBF.ClassName(class))
				GameTooltip:AddLine(bl and (bl.great or bl.small) or "Nothing", 1, 1, 1)
				local k = bl and p.skills[b]
				if k and k[2] > 0 then GameTooltip:AddLine("Improved by talents (" .. k[2] .. ")", 0.4, 1, 0.4) end
				local known = {}
				for n = 1, 4 do if p.skills[n] then known[#known + 1] = SBF.BLESSING_NAMES[n] end end
				GameTooltip:AddLine("Knows: " .. (#known > 0 and table.concat(known, ", ") or "nothing"), 0.6, 0.6, 0.6)
				GameTooltip:AddLine("Click: next. Right-click: the one before. Shift-click: the whole line.", 0.6, 0.6, 0.6, true)
				GameTooltip:Show()
			end)
			r.cells[class] = c
		end
		r.aura = Cell(r)
		r.aura:SetPoint("LEFT", NAME_W + NC * CELL + 10, 0)
		r.aura:SetScript("OnClick", function(self, mouse)
			local name = r.pally
			if not name then return end
			if not SBF.CanEdit(name) then SBF.Print("only " .. name .. ", the leader or an assistant can change that.") return end
			SBF.SetAura(name, mouse == "RightButton" and 0 or SBF.NextAura(name, SBF.pallys[name].aura))
		end)
		r.aura:SetScript("OnEnter", function(self)
			local p = r.pally and SBF.pallys[r.pally]
			if not p then return end
			local a = SBF.AURAS[tonumber(p.aura) or 0]
			Tip(self, r.pally .. ": aura", (a and a.name or "None") .. "\nClick: the next aura. Right-click: none.")
		end)
		rows[i] = r
	end

	win.note = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	win.note.skinSize = 13
	win.note:SetPoint("TOPLEFT", 16, top - CELL - ROWS * CELL - 6)

	-- settings
	local y = top - CELL - ROWS * CELL - 28
	Check(14, y, "free", "Others may change my line", "Anyone in the group may set your blessings (PallyPower calls it free assignment). The leader and assistants always can.", function()
		SBF.ScanSelf() SBF.SendSelf()
	end)
	Check(300, y, "bar", "The bar of buttons", "A button for each class you are to bless, and one that casts what is needed next. Drag its left end to move it.", SBF.BarLayout)
	y = y - 22
	Check(14, y, "solo", "The bar also when I am alone", nil, SBF.BarLayout)
	Check(300, y, "pets", "Pets get blessings too", "Pets count as a class of their own (the last column).", function() SBF.ScanGroup() if SBF.BarLayout then SBF.BarLayout() end Update() end)
	y = y - 22
	Check(14, y, "aura", "Aura button", "First on the bar. Red while the aura set for you is not on. Right-click it for the next aura you know.", SBF.BarLayout)
	Check(160, y, "seal", "Seal buttons", "At the end of the bar. The first is red while no seal is up. Which seals: the squares at the bottom of this window.", function() SBF.BarLayout() Update() end)
	Check(300, y, "fury", "Righteous Fury button", "Red while Righteous Fury is not on you.", SBF.BarLayout)
	y = y - 22
	Check(14, y, "classes", "A button for each class", "The buttons that bless one class each. Without them the one buff button does it all: it still casts whatever is needed next.", SBF.BarLayout)

	-- how many seal buttons: click for one more, right-click for one fewer
	local seals = Button("Seals: 1", 110, 14, 46, function() end, "How many seals have a button on the bar: the first is at the end of the row, the others stand above it. Click for one more, right-click for one fewer. Which seal each one is: the squares beside this button.")
	seals:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	seals:SetScript("OnClick", function(self, mouse)
		local db = SBF.DB()
		local most = math.max(1, SBF.SealsKnown and SBF.SealsKnown() or 1)
		local n = math.max(1, math.min(most, tonumber(db.sealCount) or 1)) + (mouse == "RightButton" and -1 or 1)
		if n > most then n = 1 elseif n < 1 then n = most end
		db.sealCount = n
		self:SetText("Seals: " .. n)
		if SBF.BarLayout then SBF.BarLayout() end
		Update()
	end)
	win.seals = seals
	-- a square for each seal button: the first is the one in the row, the next ones stand above it
	for i = 1, #SBF.SEALS do
		local c = Cell(win)
		c:SetPoint("BOTTOMLEFT", 136 + (i - 1) * CELL, 43)
		c:SetScript("OnClick", function(self, mouse) SBF.NextSeal(i, mouse == "RightButton") end)
		c:SetScript("OnEnter", function(self)
			local s = SBF.SEALS[self.seal or 0]
			Tip(self, (i == 1 and "First seal button" or ("Seal button " .. i)) .. ": " .. (s and s.name or "?"), "Click: the next seal you know. Right-click: the one before.")
		end)
		c:Hide()
		sealCells[i] = c
	end
	Button("Auto", 90, 14, 14, function() SBF.AutoAssign() end, "Shares the blessings out: each class gets what suits it best, as many as there are paladins, each from the paladin best at it. Only the lines you may change.")
	Button("Clear", 90, 110, 14, function() SBF.ClearAll() end, "Wipes the assignments: everyone's if you lead, otherwise your own.")
	Button("Refresh", 90, 206, 14, function() SBF.ScanGroup() SBF.SendSelf() SBF.Request() Update() end, "Asks every PallyPower and ShaggyBuffs in the group to say what they have.")
	Button("Report", 90, 302, 14, function() SBF.Report() end, "Says the assignments in raid or party chat.")

	win:SetScript("OnShow", Update)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SBF.ToggleWindow()
	if not win then Create() end
	if win:IsShown() then win:Hide() else
		SBF.ScanSelf()
		SBF.ScanGroup()
		win:Show()
	end
end
