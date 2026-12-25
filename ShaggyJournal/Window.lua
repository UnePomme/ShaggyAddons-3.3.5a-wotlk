--[[
	ShaggyJournal: the window, and the parts every page is made of: a list on the left with a search box, and the
	details of what is picked on the right.
]]
local SJ = ShaggyJournal
local WHITE8 = [[Interface\Buttons\WHITE8X8]]
local W, H, LIST_W, TOP = 820, 560, 380, 76
local win, tabs = nil, {}
SJ.LIST_W = LIST_W

function SJ.Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end

function SJ.Button(parent, label, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(label)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) SJ.Tip(self, self:GetText() or label, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

function SJ.Check(parent, label, get, set, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	c.label.skinSize = 13
	c.label:SetPoint("LEFT", c, "RIGHT", 1, 0)
	c.label:SetText(label)
	c.Sync = function(self) self:SetChecked(get() and true or false) end
	c:SetScript("OnShow", c.Sync)
	-- (made on a page that is showing already: the game does not say "shown" for it, so it is set right here)
	c:Sync()
	c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	if tip then
		c:SetScript("OnEnter", function(self) SJ.Tip(self, label, tip) end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return c
end

local boxes = 0
function SJ.Search(parent, w, changed)
	boxes = boxes + 1
	local e = CreateFrame("EditBox", "ShaggyJournalSearch" .. boxes, parent, "InputBoxTemplate")
	e:SetWidth(w) e:SetHeight(20)
	e:SetAutoFocus(false)
	e.hint = e:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	e.hint.skinSize = 12
	e.hint:SetPoint("LEFT", 4, 0)
	e.hint:SetText("Search")
	e:SetScript("OnTextChanged", function(self)
		if (self:GetText() or "") == "" then self.hint:Show() else self.hint:Hide() end
		SJ.Later("search" .. self:GetName(), 0.25, changed)
	end)
	e:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e.Want = function(self) return (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "") end
	return e
end

-- a slim bar at the right of something that scrolls
local function Bar(parent, moved)
	local s = CreateFrame("Slider", nil, parent)
	s:SetOrientation("VERTICAL")
	s:SetWidth(8)
	s:SetPoint("TOPRIGHT", -1, -2)
	s:SetPoint("BOTTOMRIGHT", -1, 2)
	local bg = s:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(0, 0, 0, 0.4)
	s:SetThumbTexture(WHITE8)
	local th = s:GetThumbTexture()
	if th then th:SetWidth(8) th:SetHeight(36) th:SetVertexColor(0.55, 0.42, 0.2, 0.9) end
	s:SetMinMaxValues(0, 0)
	s:SetValueStep(1)
	s:SetValue(0)
	s:SetScript("OnValueChanged", function(_, v) moved(math.floor(v + 0.5)) end)
	return s
end

-- ------------------------------------------------------------------------------------------------
-- a list: rows of { text, right text, icon, colour, head }. paint(row, entry) dresses a row
-- ------------------------------------------------------------------------------------------------
function SJ.List(parent, rowH, paint, click, enter)
	local f = CreateFrame("Frame", nil, parent)
	f.data, f.rows, f.at = {}, {}, 0
	-- lines with .head are headings: a click folds what is under one away, or shows it again. Kept per list (f.id), by the
	-- heading's name without its count. While something is searched for (f.search) everything is open.
	local function Key(d) return (f.id or "") .. ":" .. d.name:gsub("%s*%(%d+%)$", "") end
	local function Open() return f.search ~= nil and f.search:Want() ~= "" end
	local function Shut(d) return SJ.DB().shut[Key(d)] and not Open() end
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(0, 0, 0, 0.35)
	f:EnableMouseWheel(true)
	local function Shown() return math.max(1, math.floor((f:GetHeight() - 4) / rowH)) end
	local function Paint()
		local n = Shown()
		for i = 1, math.max(n, #f.rows) do
			local row = f.rows[i]
			local d = i <= n and f.data[i + f.at] or nil
			if row then
				row.entry = d
				if d then
					row.pick:Hide()
					if d == f.picked or (f.pickedKey ~= nil and d.key == f.pickedKey) then row.pick:Show() end
					paint(row, d)
					-- (headings look as they do in ShaggyStats: a line under each, a "+" before one that is folded away)
					if d.head then
						if Shut(d) then row.text:SetText("|cffffd100+ |r" .. (row.text:GetText() or "")) end
						row.rule:Show()
					else row.rule:Hide() end
					row:Show()
				else row:Hide() end
			end
		end
	end
	f.bar = Bar(f, function(v) if v ~= f.at then f.at = v Paint() end end)
	f:SetScript("OnMouseWheel", function(_, d) f.bar:SetValue(math.max(0, math.min(math.max(0, #f.data - Shown()), f.at - d * 3))) end)
	function f:Build()
		for i = 1, Shown() do
			local row = CreateFrame("Button", nil, f)
			row:SetHeight(rowH)
			row:SetPoint("TOPLEFT", 2, -2 - (i - 1) * rowH)
			row:SetPoint("RIGHT", -12, 0)
			row.pick = row:CreateTexture(nil, "BACKGROUND")
			row.pick:SetAllPoints()
			row.pick:SetTexture(0.55, 0.42, 0.1, 0.45)
			row.pick:Hide()
			local hi = row:CreateTexture(nil, "HIGHLIGHT")
			hi:SetAllPoints()
			hi:SetTexture(1, 1, 1, 0.08)
			row.icon = row:CreateTexture(nil, "ARTWORK")
			row.icon:SetWidth(rowH - 4) row.icon:SetHeight(rowH - 4)
			row.icon:SetPoint("LEFT", 2, 0)
			row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			row.bar = row:CreateTexture(nil, "BORDER")
			row.bar:SetTexture(WHITE8)
			row.bar:SetHeight(rowH - 6)
			row.bar:Hide()
			row.rule = row:CreateTexture(nil, "BACKGROUND")
			row.rule:SetTexture(WHITE8)
			row.rule:SetPoint("BOTTOMLEFT", 0, 1)
			row.rule:SetPoint("BOTTOMRIGHT", 0, 1)
			row.rule:SetHeight(1)
			row.rule:SetVertexColor(0.55, 0.42, 0.2, 0.6)
			row.rule:Hide()
			row.right = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.right.skinSize = 12
			row.right:SetPoint("RIGHT", -4, 0)
			row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
			row.text.skinSize = 13
			row.text:SetJustifyH("LEFT")
			row.text:SetHeight(rowH - 2)
			row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			row:SetScript("OnClick", function(self, button)
				local d = self.entry
				if not d then return end
				if d.head then
					if Open() then return end
					local shut = SJ.DB().shut
					shut[Key(d)] = not shut[Key(d)] or nil
					f:Set(f.all, true)
					return
				end
				click(d, button, self)
			end)
			row:SetScript("OnEnter", function(self)
				local d = self.entry
				if d and d.head then
					if not Open() then SJ.Tip(self, d.name, Shut(d) and "Click to open." or "Click to fold away.") end
				elseif d and enter then enter(self, d) end
			end)
			row:SetScript("OnLeave", function() GameTooltip:Hide() end)
			f.rows[i] = row
		end
	end
	-- where a row's text starts, with or without a picture, and how far it goes
	function f.Lay(row, icon, indent)
		row.text:ClearAllPoints()
		if icon then row.icon:SetTexture(icon) row.icon:Show() else row.icon:Hide() end
		row.text:SetPoint("LEFT", (icon and rowH + 2 or 4) + (indent or 0), 0)
		row.text:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
	end
	function f:Set(all, keep)
		f.all = all
		local data, shut = {}, false
		for _, d in ipairs(all) do
			if d.head then
				shut = Shut(d)
				data[#data + 1] = d
			else
				if not shut then data[#data + 1] = d end
			end
		end
		f.data = data
		local most = math.max(0, #data - Shown())
		f.at = keep and math.min(f.at, most) or 0
		f.bar:SetMinMaxValues(0, most)
		f.bar:SetValue(f.at)
		if most > 0 then f.bar:Show() else f.bar:Hide() end
		Paint()
	end
	f.Paint = Paint
	return f
end

-- ------------------------------------------------------------------------------------------------
-- the details: lines of text, one under the other, that scroll. A line: { text, size =, indent =, item =, tip =,
-- click =, gap = (room above it), mark = 1 (a tick before it) or 0 (a cross) }
-- ------------------------------------------------------------------------------------------------
function SJ.Details(parent)
	local f = CreateFrame("Frame", nil, parent)
	f.lines = {}
	local scroll = CreateFrame("ScrollFrame", nil, f)
	scroll:SetPoint("TOPLEFT", 6, -4)
	scroll:SetPoint("BOTTOMRIGHT", -14, 4)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetWidth(10) content:SetHeight(10)
	scroll:SetScrollChild(content)
	f:EnableMouseWheel(true)
	f.bar = Bar(f, function(v) scroll:SetVerticalScroll(v) end)
	f:SetScript("OnMouseWheel", function(_, d)
		local _, most = f.bar:GetMinMaxValues()
		f.bar:SetValue(math.max(0, math.min(most or 0, (f.bar:GetValue() or 0) - d * 45)))
	end)
	local function Line(i)
		local l = f.lines[i]
		if l then return l end
		l = CreateFrame("Button", nil, content)
		l.text = l:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		l.text:SetJustifyH("LEFT")
		l.text:SetJustifyV("TOP")
		-- (a picture of its own, not one inside the text: the game draws the letters after such a one with specks)
		l.mark = l:CreateTexture(nil, "ARTWORK")
		l.mark:SetWidth(14) l.mark:SetHeight(14)
		l.mark:SetPoint("TOPLEFT", 0, 0)
		-- (a heading that folds has a line under it, as in the lists)
		l.rule = l:CreateTexture(nil, "BACKGROUND")
		l.rule:SetTexture(WHITE8)
		l.rule:SetPoint("BOTTOMLEFT", 0, 0)
		l.rule:SetPoint("BOTTOMRIGHT", 0, 0)
		l.rule:SetHeight(1)
		l.rule:SetVertexColor(0.55, 0.42, 0.2, 0.6)
		l.hi = l:CreateTexture(nil, "HIGHLIGHT")
		l.hi:SetAllPoints()
		l.hi:SetTexture(1, 1, 1, 0.08)
		l:SetScript("OnClick", function(self)
			local d = self.line
			if d and d.item and IsShiftKeyDown() then
				local _, link = GetItemInfo("item:" .. d.item)
				if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
			elseif d and d.click then d.click() end
		end)
		l:SetScript("OnEnter", function(self)
			local d = self.line
			if not d then return end
			if d.item then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetHyperlink("item:" .. d.item)
				GameTooltip:Show()
			elseif d.tip then SJ.Tip(self, d.tipTitle or "", d.tip) end
		end)
		l:SetScript("OnLeave", function() GameTooltip:Hide() end)
		f.lines[i] = l
		return l
	end
	function f:Set(lines, keep)
		local wide = math.max(50, f:GetWidth() - 24)
		content:SetWidth(wide)
		local y = 0
		for i, d in ipairs(lines) do
			local l = Line(i)
			l.line = d
			local size = d.size or 13
			if ShaggySkin and ShaggySkin.Font then pcall(ShaggySkin.Font, l.text, size, true) end
			y = y + (d.gap or 0)
			l:ClearAllPoints()
			l:SetPoint("TOPLEFT", d.indent or 0, -y)
			l:SetWidth(wide - (d.indent or 0))
			local after = d.mark and 20 or 0
			if d.mark then
				l.mark:SetTexture(d.mark == 1 and [[Interface\RaidFrame\ReadyCheck-Ready]] or [[Interface\RaidFrame\ReadyCheck-NotReady]])
				l.mark:Show()
			else l.mark:Hide() end
			l.text:ClearAllPoints()
			l.text:SetPoint("TOPLEFT", after, 0)
			l.text:SetWidth(wide - (d.indent or 0) - after)
			l.text:SetText(d[1])
			local h = math.max(size + 2, (l.text:GetStringHeight() or size) + 2) + (d.rule and 4 or 0)
			if d.rule then l.rule:Show() else l.rule:Hide() end
			l:SetHeight(h)
			local live = d.item or d.click or d.tip
			l:EnableMouse(live and true or false)
			l:Show()
			y = y + h
		end
		for i = #lines + 1, #f.lines do f.lines[i]:Hide() end
		content:SetHeight(math.max(10, y))
		local most = math.max(0, math.floor(y - (scroll:GetHeight() or 0) + 1))
		local at = keep and math.min(most, f.bar:GetValue() or 0) or 0
		f.bar:SetMinMaxValues(0, most)
		f.bar:SetValue(at)
		scroll:SetVerticalScroll(at)
		if most > 0 then f.bar:Show() else f.bar:Hide() end
	end
	return f
end

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local YES, NO = "|cff4dff4d", "|cffff5a4d"
SJ.YES, SJ.NO = YES, NO

-- (SJ.them: the player whose journal is shown, when it is not your own; Theirs.lua has the pages for that)
local function Page(t) return SJ.them and t.their or t end
local function Show(n)
	SJ.DB().tab = n
	local them = SJ.them
	win.title:SetText("ShaggyJournal" .. (them and "|cffffffff:  " .. them.name .. "|r" or ""))
	if them then win.back:Show() else win.back:Hide() end
	for _, t in ipairs(SJ.tabs) do
		if t.page then t.page:Hide() end
		if t.their and t.their.page then t.their.page:Hide() end
	end
	for i, tab in ipairs(SJ.tabs) do
		if i == n then
			local t = Page(tab)
			if not t.page then
				t.page = CreateFrame("Frame", nil, win)
				t.page:SetPoint("TOPLEFT", 12, -TOP)
				t.page:SetPoint("BOTTOMRIGHT", -12, 12)
				t.page:SetWidth(W - 24) t.page:SetHeight(H - TOP - 12)
				t.Build(t.page)
				if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
			end
			t.page:Show()
			t.Refresh()
		end
		if tabs[i] then if i == n then tabs[i]:LockHighlight() else tabs[i]:UnlockHighlight() end end
		if tabs[i] then tabs[i]:SetText((i == n and "|cffffffff" or "|cffffd100") .. tab.name .. "|r") end
	end
end

local function Create()
	if win then return end
	win = CreateFrame("Frame", "ShaggyJournalWindow", UIParent)
	win:SetWidth(W) win:SetHeight(H)
	win:SetPoint("CENTER", 0, 20)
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
	tinsert(UISpecialFrames, "ShaggyJournalWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -12)
	title:SetText("ShaggyJournal")
	win.title = title
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	-- (each as wide as its name needs, one after the other)
	for i, t in ipairs(SJ.tabs) do
		local b = SJ.Button(win, t.name, 126, function() Show(i) end)
		if i == 1 then b:SetPoint("TOPLEFT", 14, -42) else b:SetPoint("LEFT", tabs[i - 1], "RIGHT", 6, 0) end
		tabs[i] = b
	end
	win.back = SJ.Button(win, "Back to mine", 120, function() SJ.Open() end, "Your own journal again.")
	win.back:SetPoint("TOPRIGHT", -40, -10)
	win:SetScript("OnHide", function() SJ.them = nil end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SJ.Refresh()
	if not win or not win:IsShown() then return end
	local t = SJ.tabs[SJ.DB().tab or 1]
	t = t and Page(t)
	if t and t.page then t.Refresh(true) end
end

-- keep: whose journal it is stays as it was (without it: yours)
function SJ.Open(n, keep)
	Create()
	if not keep then SJ.them = nil end
	win:Show()
	Show(n or SJ.DB().tab or 1)
end

-- ShaggyHub's "Open", and /sj
function ShaggyJournal_Toggle()
	if win and win:IsShown() and not SJ.them then win:Hide() else SJ.Open() end
end
