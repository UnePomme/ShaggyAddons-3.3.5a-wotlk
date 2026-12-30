-- ShaggyAnalytics: small parts the pages Speed and Events are put together from: words, buttons, lists that scroll, and a
-- pane of lines that can be clicked.
local SA = ShaggyAnalytics
if not SA then return end
local K = {}
SA.Kit = K
local WHITE = [[Interface\Buttons\WHITE8X8]]

function K.Say(m) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyAnalytics|r: " .. m) end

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

-- a frame around a part of a page, behind what is in it. From x, y (from the top left) to right, bottom (from the bottom right)
function K.Frame(parent, x, y, right, bottom)
	local f = CreateFrame("Frame", nil, parent)
	f:SetFrameLevel(parent:GetFrameLevel())
	f:SetPoint("TOPLEFT", x, y)
	f:SetPoint("BOTTOMRIGHT", right, bottom)
	f:SetBackdrop({ bgFile = WHITE, edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]], edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	f:SetBackdropColor(0, 0, 0, 0.5)
	return f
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
	o: x, y, rows, height, click(row, mouse button), enter(row, frame), picked(row) -> true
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
		row:SetScript("OnClick", function(self, button) if self.r and o.click then o.click(self.r, button) end end)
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
			wide[c] = cols[c][2] + (c == which and extra or 0)
			h:SetWidth(wide[c])
			h:SetPoint("TOPLEFT", at, o.y)
			at = at + wide[c]
			all = all + wide[c]
		end
		for k = 1, math.max(n, #self.rows) do
			local row = self.rows[k] or Row(k)
			row:SetWidth(all)
			local from = 0
			for c, fs in ipairs(row.cells) do
				fs:SetPoint("LEFT", from + 4, 0)
				fs:SetWidth(wide[c] - 8)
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
		self.bar:SetHeight(n * H)
		self:Draw()
	end
	P:Fit(x, w, rows)
	function P:Set(lines) self.data, self.top = lines, 0 self:Draw() end
	function P:Fill(lines) self.data = lines self:Draw() end
	function P:Wheel(d) self.top = self.top - d * 3 self:Draw() end
	return P
end

-- long words cut into lines of about n letters
function K.Wrap(words, n, out, make)
	local line = ""
	for word in words:gmatch("%S+") do
		if #line + #word + 1 > n and line ~= "" then out[#out + 1] = make(line) line = word
		else line = line == "" and word or line .. " " .. word end
	end
	if line ~= "" then out[#out + 1] = make(line) end
end

