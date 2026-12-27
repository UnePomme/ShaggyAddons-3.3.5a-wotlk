-- ShaggyBags: the guild bank in a window like the others. At the guild bank it is live; away from it (/sbags guild) it
-- shows what was in it when you last looked. Its tabs above the items, the logs and the tab's text beside them, and the
-- guild's money underneath.
local SB = ShaggyBags
if not SB or not SB.parts or SB.GuildWindow then return end
local P = SB.parts
local SLOTS = 98
local Guild = setmetatable({}, { __index = P.Window })
Guild.__index = Guild
Guild.least = 420
SB.GuildWindow = Guild
SB.atGuild = false

local function Most() return rawget(_G, "MAX_GUILDBANK_TABS") or 6 end

-- ------------------------------------------------------------------------------------------------
-- which guild, which tab
-- ------------------------------------------------------------------------------------------------
function Guild:IsLive() return SB.atGuild end
function Guild:Owner() return SB.atGuild and GetGuildInfo("player") or self.viewing or GetGuildInfo("player") or next(SB.Guilds()) or "No guild" end
function Guild:Saved() return SB.Guilds()[self:Owner()] end
function Guild:NextChar(step)
	if self:IsLive() then return end
	local all = {}
	for name in pairs(SB.Guilds()) do all[#all + 1] = name end
	if #all == 0 then return end
	table.sort(all)
	local at = 1
	for k, name in ipairs(all) do if name == self:Owner() then at = k end end
	self.viewing = all[(at - 1 + step) % #all + 1]
	self:Update()
end
function Guild:Tab()
	if self:IsLive() then return GetCurrentGuildBankTab() end
	local g = self:Saved()
	if not g or not g.tabs then return 1 end
	if not g.tabs[self.tab or 0] then
		self.tab = nil
		for k in pairs(g.tabs) do if not self.tab or k < self.tab then self.tab = k end end
	end
	return self.tab or 1
end
-- how many tabs; and of one: name, picture, whether you may look into it
function Guild:Tabs()
	if self:IsLive() then return GetNumGuildBankTabs() or 0 end
	local n, g = 0, self:Saved()
	for k in pairs(g and g.tabs or {}) do n = math.max(n, k) end
	return n
end
-- (the tabs' pictures are kept here: ShaggyJournal, when it keeps the contents, does not)
local function Icons(guild)
	local db, realm = SB.DB(), GetRealmName() or "?"
	db.guildIcons = db.guildIcons or {}
	db.guildIcons[realm] = db.guildIcons[realm] or {}
	db.guildIcons[realm][guild] = db.guildIcons[realm][guild] or {}
	return db.guildIcons[realm][guild]
end
function Guild:TabInfo(k)
	local name, icon, may
	if self:IsLive() then
		name, icon, may = GetGuildBankTabInfo(k)
		Icons(self:Owner())[k] = icon
	else
		local g = self:Saved()
		local t = g and g.tabs[k]
		if t then name, icon, may = t.name, t.icon or Icons(self:Owner())[k], true end
	end
	if not name or name == "" then name = "Tab " .. k end
	return name, icon or [[Interface\Icons\INV_Box_02]], may
end
-- what is in a slot: link, how many, locked, picture
function Guild:Item(tab, slot)
	if self:IsLive() then
		local tex, n, locked = GetGuildBankItemInfo(tab, slot)
		return GetGuildBankItemLink(tab, slot), n, locked, tex
	end
	local g = self:Saved()
	local t = g and g.tabs[tab]
	local link, n = SB.Cached(t and t.items[slot])
	return link, n, nil, link and select(10, GetItemInfo(link))
end

function Guild:Choose(k)
	if self:IsLive() then
		SetCurrentGuildBankTab(k)
		self:Ask()
	else self.tab = k end
	self:Update()
end
-- the server is asked for what is looked at
function Guild:Ask()
	local tab = GetCurrentGuildBankTab()
	QueryGuildBankTab(tab)               -- (also with a log open: it says how much you may still take)
	if self.mode == "log" then QueryGuildBankLog(tab)
	elseif self.mode == "money" then QueryGuildBankLog(Most() + 1)
	elseif self.mode == "info" then QueryGuildBankText(tab) end
end

-- ------------------------------------------------------------------------------------------------
-- a slot at the guild bank: does what the game's own does
-- ------------------------------------------------------------------------------------------------
local nSlots = 0
local function Enter(b)
	if not b.link then return end
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	GameTooltip:SetGuildBankItem(b.bag, b.slot)
	GameTooltip:Show()
end
local function Click(b, mouse)
	local tab, slot = b.bag, b.slot
	if b.link and HandleModifiedItemClick(b.link) then return end
	if IsModifiedClick("SPLITSTACK") then
		local _, n, locked = GetGuildBankItemInfo(tab, slot)
		if n and n > 1 and not locked then OpenStackSplitFrame(n, b, "BOTTOMLEFT", "TOPLEFT") end
		return
	end
	local kind, money = GetCursorInfo()
	if kind == "money" then DepositGuildBankMoney(money) ClearCursor()
	elseif kind == "guildbankmoney" then DropCursorMoney() ClearCursor()
	elseif mouse == "RightButton" then AutoStoreGuildBankItem(tab, slot)
	else PickupGuildBankItem(tab, slot) end
end
local function Take(b) PickupGuildBankItem(b.bag, b.slot) end
local function NewSlot(parent)
	nSlots = nSlots + 1
	local b = CreateFrame("Button", "ShaggyBagsGuildItem" .. nSlots, parent, "ItemButtonTemplate")
	P.Decorate(b)
	b.live = true
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnClick", Click)
	b:SetScript("OnDragStart", Take)
	b:SetScript("OnReceiveDrag", Take)
	b:SetScript("OnEnter", Enter)
	b:SetScript("OnLeave", function() GameTooltip:Hide() ResetCursor() end)
	b:SetScript("OnHide", function(self) if self.hasStackSplit == 1 then StackSplitFrame:Hide() end end)
	b.SplitStack = function(self, n) SplitGuildBankItem(self.bag, self.slot, n) end
	b.UpdateTooltip = Enter
	return b
end

-- ------------------------------------------------------------------------------------------------
-- what this window has that the others do not (called while it is made)
-- ------------------------------------------------------------------------------------------------
local MODES = { { "items", "Items", 58 }, { "log", "Log", 50, "Who put in and took out what, in this tab." },
	{ "money", "Money log", 84, "Who put in and took out money." }, { "info", "Tab text", 76, "What the guild has written about this tab." } }

function Guild:Parts()
	local f = self.frame
	self.mode = "items"
	self.tabs = {}
	self.modes = {}
	for k, m in ipairs(MODES) do
		local b = P.Button(f, m[2], m[3], function()
			self.mode = m[1]
			if self:IsLive() then self:Ask() end
			self:Update()
		end, m[4])
		if k == 1 then b:SetPoint("TOPLEFT", 12, -92) else b:SetPoint("LEFT", self.modes[k - 1], "RIGHT", 4, 0) end
		b.mode = m[1]
		self.modes[k] = b
	end

	self.put = P.Button(f, "Deposit", 70, function()
		StaticPopup_Hide("GUILDBANK_WITHDRAW")
		StaticPopup_Show("GUILDBANK_DEPOSIT")
	end, "Put money in. The game asks how much.")
	self.put:SetPoint("BOTTOM", f, "BOTTOM", -38, 14)
	self.get = P.Button(f, "Withdraw", 74, function()
		StaticPopup_Hide("GUILDBANK_DEPOSIT")
		StaticPopup_Show("GUILDBANK_WITHDRAW")
	end, "Take money out, as far as your rank may. The game asks how much.")
	self.get:SetPoint("LEFT", self.put, "RIGHT", 4, 0)

	-- the logs: the newest at the bottom, the mouse wheel goes back
	local log = CreateFrame("ScrollingMessageFrame", nil, f)
	log:SetFontObject("GameFontHighlightSmall")
	log:SetJustifyH("LEFT")
	log:SetFading(false)
	log:SetMaxLines(200)
	log:EnableMouseWheel(true)
	log:SetScript("OnMouseWheel", function(self, d) if d > 0 then self:ScrollUp() self:ScrollUp() else self:ScrollDown() self:ScrollDown() end end)
	log:SetHyperlinksEnabled(true)
	log:SetScript("OnHyperlinkClick", function(_, link, text, mouse) SetItemRef(link, text, mouse) end)
	log:SetScript("OnHyperlinkEnter", function(self, link)
		GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
		GameTooltip:SetHyperlink(link)
		GameTooltip:Show()
	end)
	log:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
	log:Hide()
	self.log = log

	-- the tab's text: written in only by who may, and kept with Save
	local s = CreateFrame("ScrollFrame", "ShaggyBagsGuildText", f, "UIPanelScrollFrameTemplate")
	local e = CreateFrame("EditBox", nil, s)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetMaxLetters(500)
	e:SetFontObject("GameFontHighlightSmall")
	e:SetWidth(300) e:SetHeight(100)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnTextChanged", function(self)
		if self.may or self:GetText() == (self.was or "") then return end
		self:SetText(self.was or "")
	end)
	s:SetScrollChild(e)
	s:Hide()
	self.text, self.edit = s, e
	self.save = P.Button(f, "Save", 60, function()
		if self:IsLive() then SetGuildBankText(GetCurrentGuildBankTab(), e:GetText()) end
		e:ClearFocus()
	end)
	self.save:Hide()
end

-- closed: that also leaves the guild bank
function Guild:Closed()
	StaticPopup_Hide("GUILDBANK_WITHDRAW")
	StaticPopup_Hide("GUILDBANK_DEPOSIT")
	if self.editor then self.editor:Hide() end
	if SB.atGuild then CloseGuildBankFrame() end
end

-- ------------------------------------------------------------------------------------------------
-- a tab's name and picture (the guild master's to change): beside the window, with a search through the game's pictures
-- ------------------------------------------------------------------------------------------------
local COLS, ROWS, CELL = 8, 7, 36
local pictures                           -- { { the game's number for it, the picture, its file name in small letters }, ... }
local function Bare(path) return (path or ""):lower():gsub("/", "\\"):gsub("^interface\\icons\\", ""):gsub("%.blp$", "") .. "" end

function Guild:Edit(tab)
	if self.sort and SB.SortingGuild() then SB.SortGuild() end        -- (stops it)
	local e = self.editor
	if not e then
		e = CreateFrame("Frame", "ShaggyBagsGuildTab", self.frame)
		self.editor = e
		e:Hide()
		e:SetWidth(COLS * CELL + 44) e:SetHeight(ROWS * CELL + 142)
		e:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", 4, 0)
		e:SetClampedToScreen(true)
		e:SetToplevel(true)
		e:EnableMouse(true)
		e:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		e:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
		tinsert(UISpecialFrames, "ShaggyBagsGuildTab")
		e.title = e:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		e.title:SetPoint("TOPLEFT", 12, -12)
		CreateFrame("Button", nil, e, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
		-- the picture as it will be, and the name
		e.icon = e:CreateTexture(nil, "ARTWORK")
		e.icon:SetWidth(36) e.icon:SetHeight(36)
		e.icon:SetPoint("TOPLEFT", 12, -34)
		e.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		e.name = CreateFrame("EditBox", "ShaggyBagsGuildTabName", e, "InputBoxTemplate")
		e.name:SetHeight(20)
		e.name:SetAutoFocus(false)
		e.name:SetMaxLetters(16)                 -- (as many as the game takes)
		e.name:SetPoint("LEFT", e.icon, "RIGHT", 12, 0)
		e.name:SetWidth(COLS * CELL + 44 - 74)
		e.name:SetScript("OnEscapePressed", function() e:Hide() end)
		e.name:SetScript("OnEnterPressed", function() e.Keep() end)
		e.find = CreateFrame("EditBox", "ShaggyBagsGuildTabFind", e, "InputBoxTemplate")
		e.find:SetHeight(20)
		e.find:SetAutoFocus(false)
		e.find:SetPoint("TOPLEFT", 18, -78)
		e.find:SetWidth(COLS * CELL + 44 - 32)
		e.find:SetScript("OnEscapePressed", function(b) b:SetText("") b:ClearFocus() end)
		e.find:SetScript("OnEnterPressed", function(b) b:ClearFocus() end)
		e.hint = e.find:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		e.hint:SetPoint("LEFT", 4, 0)
		e.hint:SetText("Search pictures (sword, potion, herb...)")
		-- the pictures
		e.grid = CreateFrame("Frame", nil, e)
		e.grid:SetPoint("TOPLEFT", 12, -104)
		e.grid:SetWidth(COLS * CELL) e.grid:SetHeight(ROWS * CELL)
		e.cells, e.found, e.top = {}, {}, 0
		for k = 1, COLS * ROWS do
			local c = CreateFrame("Button", nil, e.grid)
			c:SetWidth(CELL - 3) c:SetHeight(CELL - 3)
			c:SetPoint("TOPLEFT", ((k - 1) % COLS) * CELL, -math.floor((k - 1) / COLS) * CELL)
			c.icon = c:CreateTexture(nil, "ARTWORK")
			c.icon:SetAllPoints()
			c.ring = c:CreateTexture(nil, "OVERLAY")
			c.ring:SetTexture([[Interface\Buttons\CheckButtonHilight]])
			c.ring:SetBlendMode("ADD")
			c.ring:SetAllPoints()
			c:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
			c:SetScript("OnClick", function(b) if b.p then e.chosen = b.p e.Draw() end end)
			c:SetScript("OnDoubleClick", function(b) if b.p then e.chosen = b.p e.Keep() end end)
			c:SetScript("OnEnter", function(b)
				if not b.p then return end
				GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
				GameTooltip:AddLine((b.p[3]:gsub("_", " ")), 1, 1, 1)
				GameTooltip:Show()
			end)
			c:SetScript("OnLeave", function() GameTooltip:Hide() end)
			e.cells[k] = c
		end
		local bar = CreateFrame("Slider", nil, e)
		bar:SetOrientation("VERTICAL")
		bar:SetWidth(12) bar:SetHeight(ROWS * CELL - 3)
		bar:SetPoint("TOPLEFT", e.grid, "TOPRIGHT", 4, 0)
		local back = bar:CreateTexture(nil, "BACKGROUND")
		back:SetTexture(0, 0, 0, 0.5)
		back:SetAllPoints()
		bar:SetThumbTexture([[Interface\Buttons\WHITE8X8]])
		bar:GetThumbTexture():SetWidth(12) bar:GetThumbTexture():SetHeight(36)
		bar:GetThumbTexture():SetVertexColor(0.70, 0.55, 0.25)
		bar:SetMinMaxValues(0, 0)
		bar:SetValueStep(1)
		bar:SetValue(0)
		bar:SetScript("OnValueChanged", function(b, v)
			v = math.floor(v + 0.5)
			if b.busy or v == e.top then return end
			e.top = v
			e.Draw()
		end)
		e:EnableMouseWheel(true)
		e:SetScript("OnMouseWheel", function(_, d) e.top = e.top - d * 2 e.Draw() end)

		function e.Draw()
			local most = math.max(0, math.ceil(#e.found / COLS) - ROWS)
			e.top = math.max(0, math.min(most, e.top))
			for k, c in ipairs(e.cells) do
				local p = e.found[e.top * COLS + k]
				c.p = p
				if p then
					c.icon:SetTexture(p[2])
					if e.chosen and e.chosen[1] == p[1] then c.ring:Show() else c.ring:Hide() end
					c:Show()
				else c:Hide() end
			end
			bar.busy = true
			bar:SetMinMaxValues(0, most)
			bar:SetValue(e.top)
			bar.busy = nil
			if most > 0 then bar:Show() else bar:Hide() end
			e.icon:SetTexture(e.chosen and e.chosen[2] or e.was)
		end
		function e.Find()
			local want = (e.find:GetText() or ""):lower()
			if want == "" then e.hint:Show() else e.hint:Hide() end
			local out = {}
			for _, p in ipairs(pictures) do
				local ok = true
				for word in want:gmatch("%S+") do if not p[3]:find(word, 1, true) then ok = false break end end
				if ok then out[#out + 1] = p end
			end
			e.found, e.top = out, 0
			e.Draw()
		end
		e.find:SetScript("OnTextChanged", function() if pictures then e.Find() end end)
		function e.Keep()
			local name = (e.name:GetText() or ""):match("^%s*(.-)%s*$")
			if name == "" then name = "Tab " .. e.tab end
			-- (the game wants the picture's number also when only the name changes)
			if not e.chosen then SB.Print("choose a picture as well: the game does not say which one it has now.") return end
			if SB.atGuild and IsGuildLeader() then SetGuildBankTabInfo(e.tab, name, e.chosen[1]) end
			e:Hide()
		end
		local ok = P.Button(e, "Save", 80, function() e.Keep() end)
		ok:SetPoint("BOTTOMRIGHT", e, "BOTTOM", -4, 12)
		local no = P.Button(e, "Cancel", 80, function() e:Hide() end)
		no:SetPoint("BOTTOMLEFT", e, "BOTTOM", 4, 12)
		if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(e) end
	end
	if not pictures then
		pictures = {}
		for i = 1, GetNumMacroItemIcons() or 0 do
			local path = GetMacroItemIconInfo(i)
			if path then pictures[#pictures + 1] = { i, path, Bare(path) } end
		end
	end
	local name, icon = GetGuildBankTabInfo(tab)
	e.tab, e.was, e.chosen = tab, icon, nil
	for _, p in ipairs(pictures) do if p[3] == Bare(icon) then e.chosen = p break end end
	e.title:SetText("Tab " .. tab)
	e.name:SetText(name or "")
	e.find:SetText("")
	e:Show()
	e.Find()
	-- (down to the picture it has)
	for k, p in ipairs(e.found) do if p == e.chosen then e.top = math.floor((k - 1) / COLS) - 2 end end
	e.Draw()
	e.name:SetFocus()
	e.name:HighlightText()
end

-- ------------------------------------------------------------------------------------------------
-- the tabs
-- ------------------------------------------------------------------------------------------------
local function TabButton(self, k)
	local b = self.tabs[k]
	if b then return b end
	b = CreateFrame("Button", nil, self.frame)
	b:SetWidth(28) b:SetHeight(28)
	b:SetPoint("TOPLEFT", 12 + (k - 1) * 34, -58)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.ring = b:CreateTexture(nil, "OVERLAY")
	b.ring:SetTexture([[Interface\Buttons\CheckButtonHilight]])
	b.ring:SetBlendMode("ADD")
	b.ring:SetAllPoints()
	b:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(btn, mouse)
		if btn.buy then StaticPopup_Show("CONFIRM_BUY_GUILDBANK_TAB") return end
		if mouse == "RightButton" then if self:IsLive() and IsGuildLeader() then self:Edit(btn.k) end return end
		if btn.may then self:Choose(btn.k) end
	end)
	-- (an item held over a tab for a moment: that tab, to put it there)
	b:SetScript("OnReceiveDrag", function(btn) if btn.may and not btn.buy then self:Choose(btn.k) end end)
	b:SetScript("OnEnter", function(btn)
		GameTooltip:SetOwner(btn, "ANCHOR_TOP")
		GameTooltip:AddLine(btn.name)
		if btn.buy then GameTooltip:AddLine("The game asks to confirm the price.", 1, 1, 1, true)
		elseif not btn.may then GameTooltip:AddLine("Your rank may not look into it.", 1, 0.3, 0.3, true)
		elseif self:IsLive() then
			local _, _, _, put, a, left = GetGuildBankTabInfo(btn.k)
			GameTooltip:AddLine(put and "You may put things in." or "You may not put things in.", 1, 1, 1)
			GameTooltip:AddLine(a == 0 and "You may not take things out." or left < 0 and "You may take out as much as you like." or ("You may take out %d more today."):format(left), 1, 1, 1)
			if IsGuildLeader() then GameTooltip:AddLine("Right-click: change its name and picture.", 0.6, 0.6, 0.6) end
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b.k = k
	self.tabs[k] = b
	return b
end

function Guild:PaintTabs()
	local n, now = self:Tabs(), self:Tab()
	local buy = self:IsLive() and IsGuildLeader() and n < Most() and GetGuildBankTabCost()
	local looking = self.filter and self.filter ~= ""
	for k = 1, math.max(n + (buy and 1 or 0), #self.tabs) do
		local b = TabButton(self, k)
		if k <= n then
			local name, icon, may = self:TabInfo(k)
			b.name, b.may, b.buy = name, may, nil
			b.icon:SetTexture(icon)
			b.icon:SetDesaturated(not may)
			if k == now and self.mode ~= "money" then b.ring:Show() else b.ring:Hide() end
			-- (searching: the tabs that have nothing of it are faint)
			local has = not looking
			for slot = 1, looking and may and SLOTS or 0 do
				local link = self:Item(k, slot)
				if link and P.Matches(link, self.filter) then has = true break end
			end
			b:SetAlpha(not may and 0.4 or has and 1 or 0.35)
			b:Show()
		elseif k == n + 1 and buy then
			b.name, b.may, b.buy = "Buy a tab for the guild", true, true
			b.icon:SetTexture([[Interface\GuildBankFrame\UI-GuildBankFrame-NewTab]])
			b.icon:SetDesaturated(false)
			b.ring:Hide()
			b:SetAlpha(1)
			b:Show()
		else b:Hide() end
	end
end

-- ------------------------------------------------------------------------------------------------
-- drawing
-- ------------------------------------------------------------------------------------------------
function Guild:Slots()
	local out, tab = {}, self:Tab()
	for slot = 1, SLOTS do out[slot] = { tab, slot } end
	return out
end

function Guild:Update()
	local f = self.frame
	if not f or not f:IsShown() then return end
	local db, live = SB.DB(), self:IsLive()
	if not live then self.mode = "items" end
	self.who.text:SetText(self:Owner() .. "'s bank" .. (live and "" or "  |cff999999(not here)|r"))
	self.who:SetWidth((self.who.text:GetStringWidth() or 100) + 4)
	self.bagRow:Hide()
	self.top = 120
	local size, gap = db.guildSize or db.size or 37, db.spacing or 2
	local cols = math.max(4, db.guildColumns or 14)
	local rows = math.ceil(SLOTS / cols)
	local countFont = math.max(8, math.min(14, math.floor(14 * size / 37 + 0.5)))
	self.slotsLive, self.slotsAway = self.slotsLive or {}, self.slotsAway or {}
	for _, b in ipairs(self.slotsLive) do b:Hide() end
	for _, b in ipairs(self.slotsAway) do b:Hide() end
	self.shown = {}
	local tab = self:Tab()
	local may = select(3, self:TabInfo(tab))
	if self.mode == "items" and (may or self:Tabs() == 0) then
		local set = live and self.slotsLive or self.slotsAway
		for slot = 1, self:Tabs() > 0 and SLOTS or 0 do
			local b = set[slot]
			if not b then
				b = live and NewSlot(self.grid) or P.NewCached(self.grid)
				set[slot] = b
			end
			b:ClearAllPoints()
			b:SetWidth(size) b:SetHeight(size)
			local art = live and b:GetNormalTexture()
			if art then art:SetWidth(size * 64 / 37) art:SetHeight(size * 64 / 37) end
			local ct = live and rawget(_G, b:GetName() .. "Count") or b.countText
			if ct then SB.CountLook(ct, math.min(22, math.floor(countFont * 4 / 3 + 0.5))) end
			-- (down each column first, as the guild bank counts them)
			b:SetPoint("TOPLEFT", self.grid, "TOPLEFT", math.floor((slot - 1) / rows) * (size + gap), -((slot - 1) % rows) * (size + gap))
			b.bag, b.slot = tab, slot
			b:Show()
			self.shown[slot] = b
		end
	end
	self.geo = { cols * (size + gap) - gap, rows * (size + gap) - gap, self.top }
	for _, b in ipairs(self.modes) do
		if live and b.mode ~= self.mode then b:Enable() else b:Disable() end
	end
	-- (for who may both put in and take out)
	local put, most = select(4, GetGuildBankTabInfo(tab))
	self.sort:SetText(SB.SortingGuild() and "Stop" or "Sort")
	if live and self.mode == "items" and may and put and (most or 0) ~= 0 then self.sort:Enable() else self.sort:Disable() end
	self:Fit()
	self:Words()
	self:Paint()
	self:Footer()
end

local function When(year, month, day, hour)
	return ("  |cff009999%s ago|r"):format(RecentTimeDate(year, month, day, hour))
end
-- the logs and the text, in the place of the items
function Guild:Words()
	local mode = self.mode
	local function Room(frame, right, bottom)
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 16, -124)
		frame:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -right, bottom)
	end
	if mode == "log" or mode == "money" then
		Room(self.log, 16, 46)
		self.log:Show()
		self.log:Clear()
		local n
		if mode == "log" then
			local tab = self:Tab()
			n = GetNumGuildBankTransactions(tab) or 0
			for k = 1, n do
				local kind, name, link, count, from, to, year, month, day, hour = GetGuildBankTransaction(tab, k)
				name = "|cffffd100" .. (name or UNKNOWN) .. "|r"
				local many = (count or 1) > 1 and (" x" .. count) or ""
				local said = kind == "deposit" and "put in" or kind == "withdraw" and "took out" or "moved"
				local where = kind == "move" and from and to and (" from %s to %s"):format((self:TabInfo(from)), (self:TabInfo(to))) or ""
				self.log:AddMessage(name .. " " .. said .. " " .. (link or UNKNOWN) .. many .. where .. When(year, month, day, hour))
			end
		else
			local SAID = { deposit = "put in", withdraw = "took out", repair = "repaired for", withdrawForTab = "paid for a tab with", buyTab = "bought a tab for" }
			n = GetNumGuildBankMoneyTransactions() or 0
			for k = 1, n do
				local kind, name, amount, year, month, day, hour = GetGuildBankMoneyTransaction(k)
				self.log:AddMessage("|cffffd100" .. (name or UNKNOWN) .. "|r " .. (SAID[kind] or kind or "?") .. " " .. SB.Money(amount) .. When(year, month, day, hour))
			end
		end
		if n == 0 then self.log:AddMessage("|cff999999Nothing yet.|r") end
	else self.log:Hide() end
	if mode == "info" then
		local tab = self:Tab()
		Room(self.text, 36, 46)
		self.text:Show()
		self.edit:SetWidth(math.max(100, self.frame:GetWidth() - 60))
		self.edit.may = CanEditGuildTabInfo(tab) and true or false
		if not self.edit:HasFocus() then
			self.edit.was = GetGuildBankText(tab) or ""
			self.edit:SetText(self.edit.was)
		end
		self.save:ClearAllPoints()
		self.save:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -14, -58)
		if self.edit.may then self.save:Show() else self.save:Hide() end
	else
		self.text:Hide()
		self.edit:ClearFocus()
		self.save:Hide()
	end
end

function Guild:Paint()
	if not self.shown or not self.tabs then return end
	local live = self:IsLive()
	for _, b in ipairs(self.shown) do
		local link, count, locked, tex = self:Item(b.bag, b.slot)
		b.link = link
		if link and not tex then tex = [[Interface\Icons\INV_Misc_QuestionMark]] end
		if live then
			SetItemButtonTexture(b, tex)
			SetItemButtonCount(b, count or 0)
			SetItemButtonDesaturated(b, locked)
		else
			b.count = count or 1
			b.icon:SetTexture(tex)
			b.countText:SetText((count or 1) > 1 and count or "")
		end
		if tex then b.bg:Hide() else b.bg:Show() end
		local border = math.floor((b:GetWidth() or 37) * 1.75 + 0.5)
		b.border:SetWidth(border) b.border:SetHeight(border)
		P.Marks(b, link, link and select(3, GetItemInfo(link)), nil, b.slot, live and b.bag or nil)
		if b.shaggyShade then if link then b.shaggyShade:Show() else b.shaggyShade:Hide() end end
		b:SetAlpha(P.Matches(link, self.filter) and 1 or 0.25)
		-- (what the mouse is on may just have changed)
		if live and GameTooltip:IsOwned(b) then if link then Enter(b) else GameTooltip:Hide() end end
	end
	self:PaintTabs()
end

function Guild:Footer()
	local live, tab = self:IsLive(), self:Tab()
	local words
	if self:Tabs() == 0 then words = live and "The guild has no tabs yet" or "Not seen yet: open the guild bank once"
	elseif live then
		local _, _, may, _, most, left = GetGuildBankTabInfo(tab)
		words = not may and "Your rank may not look into this tab" or most == 0 and "Nothing may be taken" or left < 0 and "Take: no limit" or ("Take: %d left today"):format(left)
	else
		local g = self:Saved()
		words = "Seen " .. date("%b %d, %H:%M", g.at or 0)
	end
	self.free:SetText(words)
	local g = not live and self:Saved()
	local money = live and GetGuildBankMoney() or g and g.money
	self.money:SetText(money and SB.Money(money) or "")
	if live then
		self.put:Show() self.get:Show()
		if CanWithdrawGuildBankMoney() then self.get:Enable() else self.get:Disable() end
	else self.put:Hide() self.get:Hide() end
end

-- ------------------------------------------------------------------------------------------------
-- at the guild bank
-- ------------------------------------------------------------------------------------------------
-- this window or the game's: the game opens its own when its frame hears of it
function SB.GuildTake()
	if SB.DB().guildWindow then
		UIParent:UnregisterEvent("GUILDBANKFRAME_OPENED")
	else
		UIParent:RegisterEvent("GUILDBANKFRAME_OPENED")
	end
end
SB.On("PLAYER_LOGIN", function() SB.GuildTake() end)
SB.On("GUILDBANKFRAME_OPENED", function()
	SB.atGuild = true
	if not SB.DB().guildWindow then return end
	local w = SB.Window("guild")
	w.mode, w.viewing = "items", nil
	-- (the tab that was open the last time, or the first one you may look into)
	local tab = GetCurrentGuildBankTab()
	if not select(3, GetGuildBankTabInfo(tab)) then
		for k = 1, GetNumGuildBankTabs() or 0 do
			if select(3, GetGuildBankTabInfo(k)) then SetCurrentGuildBankTab(k) break end
		end
	end
	w:Ask()
	SB.Open("guild")
	PlaySound("GuildVaultOpen")
end)
SB.On("GUILDBANKFRAME_CLOSED", function()
	local was = SB.atGuild
	SB.atGuild = false
	if SB.IsOpen("guild") then SB.Close("guild") end
	if was and SB.DB().guildWindow then PlaySound("GuildVaultClose") end
end)

local function Again(how)
	return function(...)
		local w = SB.windows.guild
		if SB.atGuild and w and w.frame:IsShown() then how(w, ...) end
	end
end
SB.On("GUILDBANKBAGSLOTS_CHANGED", Again(function(w) w:Paint() w:Footer() end))
SB.On("GUILDBANK_ITEM_LOCK_CHANGED", Again(function(w) w:Paint() end))
SB.On("GUILDBANK_UPDATE_TABS", Again(function(w) w:Update() end))
SB.On("GUILDBANK_UPDATE_MONEY", Again(function(w) w:Footer() end))
SB.On("GUILDBANK_UPDATE_WITHDRAWMONEY", Again(function(w) w:Footer() end))
SB.On("GUILDBANKLOG_UPDATE", Again(function(w) w:Words() end))
SB.On("GUILDBANK_UPDATE_TEXT", Again(function(w) w:Words() end))
SB.On("GUILDBANK_TEXT_CHANGED", Again(function(w, tab) if tonumber(tab) == GetCurrentGuildBankTab() then QueryGuildBankText(tab) end end))
