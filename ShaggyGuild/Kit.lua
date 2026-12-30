--[[
	ShaggyGuild: small parts the pages are put together from: words, buttons, boxes to type in, lists that scroll, and a
	pane of lines that can be clicked.
]]
local SG = ShaggyGuild
if not SG or SG.Kit then return end
local K = {}
SG.Kit = K
local WHITE = [[Interface\Buttons\WHITE8X8]]

function K.Text(parent, size, words)
	local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	fs.skinSize = size
	if words then fs:SetText(words) end
	return fs
end

function K.Fill(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(WHITE)
	t:SetVertexColor(r, g, b, a)
	return t
end

function K.Tip(frame, title, words)
	frame:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(title)
		if words then GameTooltip:AddLine(words, 1, 1, 1, true) end
		GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function K.Button(parent, words, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(words)
	b:SetScript("OnClick", click)
	if tip then K.Tip(b, words, tip) end
	return b
end

function K.Tick(parent, words, get, set, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c.label = K.Text(c, 13, words)
	c.label:SetPoint("LEFT", c, "RIGHT", 1, 0)
	c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	c:SetScript("OnShow", function(self) self:SetChecked(get()) end)
	c:SetChecked(get())
	if tip then K.Tip(c, words, tip) end
	return c
end

-- a box to type in; changed(words) is called a moment after the last key
function K.Find(parent, name, w, changed, tip)
	local e = CreateFrame("EditBox", name, parent, "InputBoxTemplate")
	e:SetWidth(w) e:SetHeight(20)
	e:SetAutoFocus(false)
	e:SetFontObject("GameFontHighlightSmall")
	local wait = CreateFrame("Frame", nil, parent)
	wait:Hide()
	wait:SetScript("OnUpdate", function(self, s)
		self.left = self.left - s
		if self.left <= 0 then self:Hide() changed(strtrim(e:GetText() or "")) end
	end)
	e:SetScript("OnTextChanged", function() wait.left = 0.25 wait:Show() end)
	e:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	e:SetScript("OnEnterPressed", e.ClearFocus)
	if tip then K.Tip(e, "Find", tip) end
	return e
end

-- the look for the words of a line that was made after its page
function K.Dress(f)
	if f.shaggyWords then return end
	f.shaggyWords = true
	if not (ShaggySkin and ShaggySkin.Apply) then return end
	for _, r in ipairs({ f:GetRegions() }) do
		if r.IsObjectType and r:IsObjectType("FontString") and r.skinSize then pcall(ShaggySkin.Apply, nil, "text", r, true) end
	end
end

-- a line to change: keep(words) when Enter is pressed. Put(words, may) shows what it is, and whether it may be changed
function K.Box(parent, name, w, most, keep, tip)
	local e = CreateFrame("EditBox", name, parent, "InputBoxTemplate")
	e:SetWidth(w) e:SetHeight(20)
	e:SetAutoFocus(false)
	e:SetMaxLetters(most)
	e:SetFontObject("GameFontHighlightSmall")
	function e:Put(words, may)
		self.was, self.may = words or "", may
		if not self:HasFocus() or not may then self:SetText(self.was) self:SetCursorPosition(0) end
		self:EnableMouse(may and true or false)
		if may then self:SetTextColor(1, 1, 1) else self:SetTextColor(0.6, 0.6, 0.6) self:ClearFocus() end
	end
	e:SetScript("OnEscapePressed", function(self) self:SetText(self.was or "") self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self)
		local words = strtrim(self:GetText() or "")
		self.was = words
		self:ClearFocus()
		if self.may then keep(words) end
	end)
	-- (left without Enter: as it was)
	e:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) self:SetText(self.was or "") end)
	if tip then K.Tip(e, tip[1], tip[2]) end
	return e
end

local function Slider(parent, x, y, h, moved)
	local bar = CreateFrame("Slider", nil, parent)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(10) bar:SetHeight(h)
	bar:SetPoint("TOPLEFT", x, y)
	K.Fill(bar, "BACKGROUND", 0, 0, 0, 0.5):SetAllPoints()
	bar:SetThumbTexture(WHITE)
	bar:GetThumbTexture():SetWidth(10) bar:GetThumbTexture():SetHeight(36)
	bar:GetThumbTexture():SetVertexColor(0.70, 0.55, 0.25)
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	bar:SetScript("OnValueChanged", function(self, v) if not self.busy then moved(math.floor(v + 0.5)) end end)
	function bar:Put(most, at)
		self.busy = true
		self:SetMinMaxValues(0, most)
		self:SetValue(at)
		self.busy = nil
		if most > 0 then self:Show() else self:Hide() end
	end
	return bar
end

--[[
	a list: cols = { { title, width, text(row), sortby(row) or nil, right-aligned }, ... }
	o: x, y, rows, height, click(row, mouse button), enter(row, frame), picked(row) -> true, paint(frame, row)
	list:Set(rows) shows them, list:Draw() again, list.top is the first one shown
]]
function K.List(parent, cols, o)
	local L = { data = {}, top = 0, rows = {}, heads = {}, n = o.rows }
	local H = o.height or 18
	local wide = {}
	for k, c in ipairs(cols) do wide[k] = c[2] end
	local w = 0
	for _, c in ipairs(cols) do w = w + c[2] end
	local x = o.x
	for k, c in ipairs(cols) do
		local h = CreateFrame("Button", nil, parent)
		h:SetWidth(c[2]) h:SetHeight(16)
		h:SetPoint("TOPLEFT", x, o.y)
		h.text = K.Text(h, 13, c[1])
		if c[5] then h.text:SetPoint("RIGHT", -4, 0) else h.text:SetPoint("LEFT", 4, 0) end
		if c[4] then
			h:SetScript("OnClick", function()
				if L.by == k then L.up = not L.up else L.by, L.up = k, not c[5] end
				L.top = 0
				L:Sort()
				L:Draw()
			end)
		end
		L.heads[k] = h
		x = x + c[2]
	end
	function L:Sort()
		local by = self.by and cols[self.by][4]
		for k, h in ipairs(self.heads) do if k == self.by then h.text:SetTextColor(1, 0.82, 0) else h.text:SetTextColor(0.65, 0.65, 0.65) end end
		if not by then return end
		local up, at = self.up, {}
		for k, r in ipairs(self.data) do at[r] = k end
		table.sort(self.data, function(a, b)
			local p, q = by(a), by(b)
			if p ~= q then if up then return p < q end return p > q end
			return at[a] < at[b]
		end)
	end
	function L:Set(data) self.data = data self:Sort() self:Draw() end
	local function Row(k)
		local row = CreateFrame("Button", nil, parent)
		row:SetHeight(H)
		row:SetPoint("TOPLEFT", o.x, o.y - 18 - (k - 1) * H)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		if k % 2 == 1 then K.Fill(row, "BACKGROUND", 1, 1, 1, 0.04):SetAllPoints() end
		row.sel = K.Fill(row, "BORDER", 1, 0.82, 0, 0.18)
		row.sel:SetAllPoints()
		K.Fill(row, "HIGHLIGHT", 1, 1, 1, 0.08):SetAllPoints()
		row.cells = {}
		for c, col in ipairs(cols) do
			local fs = K.Text(row, 13)
			fs:SetHeight(H - 2)
			fs:SetJustifyH(col[5] and "RIGHT" or "LEFT")
			row.cells[c] = fs
		end
		row:SetScript("OnClick", function(self, button) if self.r and o.click then o.click(self.r, button, self) end end)
		row:SetScript("OnEnter", function(self) if self.r and o.enter then o.enter(self.r, self) end end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() if o.leave then o.leave() end end)
		L.rows[k] = row
		return row
	end
	L.bar = Slider(parent, o.x + w + 2, o.y - 18, o.rows * H, function(v) if v ~= L.top then L.top = v L:Draw() end end)
	function L:Draw()
		local most = math.max(0, #self.data - self.n)
		self.top = math.max(0, math.min(self.top, most))
		for k, row in ipairs(self.rows) do
			local r = k <= self.n and self.data[self.top + k]
			row.r = r
			if r then
				for c, col in ipairs(cols) do row.cells[c]:SetText(col[3](r)) end
				if o.paint then o.paint(row, r) end
				if o.picked and o.picked(r) then row.sel:Show() else row.sel:Hide() end
				row:Show()
			else row:Hide() end
		end
		self.bar:Put(most, self.top)
	end
	function L:Wheel(d) self.top = self.top - d * 3 self:Draw() end
	-- so many lines, and column `which` wider by `extra`
	function L:Fit(n, which, extra)
		self.n = n
		local at, all = o.x, 0
		for c, h in ipairs(self.heads) do
			wide[c] = self.widths and self.widths[c] or cols[c][2] + (c == which and extra or 0)
			-- (a width of 0: not shown)
			if wide[c] > 0 then h:Show() else h:Hide() end
			h:SetWidth(wide[c])
			h:SetPoint("TOPLEFT", at, o.y)
			at = at + wide[c]
			all = all + wide[c]
		end
		for k = 1, math.max(n, #self.rows) do
			local row = self.rows[k] or Row(k)
			row:SetWidth(all)
			row:SetPoint("TOPLEFT", o.x, o.y - 18 - (k - 1) * H)
			local from = 0
			for c, fs in ipairs(row.cells) do
				fs:SetPoint("LEFT", from + 4, 0)
				fs:SetWidth(math.max(1, wide[c] - 8))
				if wide[c] > 0 then fs:Show() else fs:Hide() end
				from = from + wide[c]
			end
			K.Dress(row)
		end
		self.width = all
		self.bar:SetPoint("TOPLEFT", o.x + all + 2, o.y - 18)
		self.bar:SetHeight(n * H)
		if not self.away then self:Draw() else for _, row in ipairs(self.rows) do row:Hide() end end
	end
	L:Fit(o.rows)
	L:Sort()
	return L
end

--[[
	a pane of lines: { left, right, icon =, click = function, tip = function(owner), head = true, indent = }
	pane:Set(lines) shows them from the top; pane:Fill(lines) keeps the place
]]
function K.Pane(parent, x, y, w, rows, H)
	local P = { data = {}, top = 0, rows = {} }
	H = H or 17
	local function Row(k)
		local row = CreateFrame("Button", nil, parent)
		row:SetHeight(H)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetWidth(H - 2) row.icon:SetHeight(H - 2)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.left = K.Text(row, 13)
		row.left:SetJustifyH("LEFT") row.left:SetHeight(H - 2)
		row.right = K.Text(row, 13)
		row.right:SetPoint("RIGHT", -2, 0)
		row.right:SetJustifyH("RIGHT") row.right:SetHeight(H - 2)
		row.hl = K.Fill(row, "HIGHLIGHT", 1, 1, 1, 0.10)
		row.hl:SetAllPoints()
		row:SetScript("OnClick", function(self, button) if self.d and self.d.click then self.d.click(button) end end)
		row:SetScript("OnEnter", function(self) if self.d and self.d.tip then self.d.tip(self) end end)
		row:SetScript("OnLeave", function(self) GameTooltip:Hide() if self.d and self.d.untip then self.d.untip() end end)
		P.rows[k] = row
		return row
	end
	P.bar = Slider(parent, x + w - 10, y, rows * H, function(v) if v ~= P.top then P.top = v P:Draw() end end)
	function P:Draw()
		local most = math.max(0, #self.data - rows)
		self.top = math.max(0, math.min(self.top, most))
		for k, row in ipairs(self.rows) do
			local d = k <= rows and self.data[self.top + k]
			row.d = d
			if d then
				local at = (d.indent or 0) * 12
				if d.icon then
					row.icon:SetTexture(d.icon)
					row.icon:ClearAllPoints()
					row.icon:SetPoint("LEFT", at, 0)
					row.icon:Show()
					at = at + H + 2
				else row.icon:Hide() end
				-- (measured at its full width: what was cut off before would be measured as cut, and shrink with every line scrolled)
				row.right:SetWidth(0)
				row.right:SetText(d[2] or "")
				local r = d[2] and d[2] ~= "" and math.min(row.right:GetStringWidth() + 8, w * 0.62) or 0
				row.right:SetWidth(math.max(1, r))
				row.left:ClearAllPoints()
				row.left:SetPoint("LEFT", at, 0)
				row.left:SetWidth(math.max(20, w - 18 - at - r))
				row.left:SetText(d[1] or "")
				if d.head then row.left:SetTextColor(1, 0.82, 0) else row.left:SetTextColor(1, 1, 1) end
				if d.click then row.hl:SetAlpha(0.10) else row.hl:SetAlpha(0) end
				row:Show()
			else row:Hide() end
		end
		self.bar:Put(most, self.top)
	end
	-- from x on, so wide, so many lines
	function P:Fit(x2, w2, n)
		x, w, rows = x2, w2, n
		for k = 1, math.max(n, #self.rows) do
			local row = self.rows[k] or Row(k)
			row:SetWidth(w - 14)
			row:SetPoint("TOPLEFT", x, y - (k - 1) * H)
			K.Dress(row)
		end
		self.bar:SetPoint("TOPLEFT", x + w - 10, y)
		self.bar:SetHeight(math.max(1, n * H))
		self:Draw()
	end
	P:Fit(x, w, rows)
	function P:Set(lines) self.data, self.top = lines, 0 self:Draw() end
	function P:Fill(lines) self.data = lines self:Draw() end
	function P:Wheel(d) self.top = self.top - d * 3 self:Draw() end
	return P
end

-- a window with words to copy
local copy
function K.Copy(words)
	if not copy then
		copy = CreateFrame("Frame", "ShaggyGuildCopy", UIParent)
		copy:SetWidth(560) copy:SetHeight(360)
		copy:SetPoint("CENTER")
		copy:SetFrameStrata("FULLSCREEN_DIALOG")
		copy:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		copy:SetBackdropColor(0.05, 0.05, 0.05, 0.98)
		copy:EnableMouse(true)
		tinsert(UISpecialFrames, "ShaggyGuildCopy")
		local t = K.Text(copy, 14, "Ctrl+C copies it, Escape closes this.")
		t:SetPoint("TOPLEFT", 14, -12)
		CreateFrame("Button", nil, copy, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
		local s = CreateFrame("ScrollFrame", "ShaggyGuildCopyScroll", copy, "UIPanelScrollFrameTemplate")
		s:SetPoint("TOPLEFT", 14, -34) s:SetPoint("BOTTOMRIGHT", -34, 14)
		local e = CreateFrame("EditBox", nil, s)
		e:SetMultiLine(true)
		e:SetAutoFocus(false)
		e:SetFontObject("GameFontHighlightSmall")
		e:SetWidth(506) e:SetHeight(300)
		e:SetScript("OnEscapePressed", function() copy:Hide() end)
		s:SetScrollChild(e)
		copy.edit = e
		if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, copy) end
	end
	copy:Show()
	copy.edit:SetText(words)
	copy.edit:SetFocus()
	copy.edit:HighlightText()
end
