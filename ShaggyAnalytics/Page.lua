-- ShaggyAnalytics: the window, which shows what Stats.lua has gathered. /sanalytics
local SA = ShaggyAnalytics
if not SA then return end
local S = SA.Stats
local WHITE = [[Interface\Buttons\WHITE8X8]]
local ROWS, ROW_H, LEFT, SIDE = 23, 18, 14, 618
local PERIODS = { { "today", "Today", 86 }, { "week", "7 days", 90 }, { "all", "All time", 104 } }
-- heading, width, what is sorted by, what is shown
local COLS = {
	{ "Addon", 152, function(r) return r.name end, function(r) return r.name end },
	{ "Opened", 66, function(r) return r.d.o or 0 end, function(r) return r.d.o or "-" end, "How often its windows were opened." },
	{ "Open for", 86, function(r) return r.d.t or 0 end, function(r) return r.d.t and S.Time(r.d.t) or "-" end, "How long its windows were open, all together." },
	{ "Typed", 58, function(r) return r.d.c or 0 end, function(r) return r.d.c or "-" end, "How often one of its commands was typed." },
	{ "Settings", 74, function(r) return r.d.s or 0 end, function(r) return r.d.s or "-" end, "How many settings were changed." },
	{ "Errors", 62, function(r) return r.d.e or 0 end, function(r) return r.d.e or "-" end, "Errors caught by ShaggyHub's log. Without ShaggyHub none are counted." },
	{ "Memory", 78, function(r) return r.d.kb or 0 end, function(r) return r.d.kb and S.Size(r.d.kb) or "-" end, "The most it has held in this time." },
}
local window, page, copy, menu
local rows, heads, periodButtons, list = {}, {}, {}, {}
local top = 0

local function DB()
	if type(ShaggyAnalyticsDB) ~= "table" then ShaggyAnalyticsDB = {} end
	local d = ShaggyAnalyticsDB
	d.statsPeriod, d.statsSort, d.statsPick = d.statsPeriod or "today", d.statsSort or 2, d.statsPick or "ShaggyAnalytics"
	return d
end

local function Details(r)
	local d, out = r.d, {}
	local function Line(s) out[#out + 1] = s end
	local v = GetAddOnMetadata(r.name, "Version")
	Line("|cffffd100" .. r.name .. "|r" .. (v and " " .. v or ""))
	if S.mem[r.name] then Line("Memory now: " .. S.Size(S.mem[r.name])) end
	Line("Processor: " .. ((d.msFor or 0) > 0 and ("%.2f ms a second"):format(d.ms / d.msFor) or "not measured"))
	local function Part(title, t, most, say)
		local all = S.Sorted(t)
		if #all == 0 then return end
		Line(" ")
		Line("|cffffd100" .. title .. "|r")
		for i = 1, math.min(#all, most) do Line(say(all[i][1], all[i][2])) end
		if #all > most then Line(("|cff999999and %d more (Copy shows all)|r"):format(#all - most)) end
	end
	Part("Windows", d.w, 5, function(k, n) return ("%s: %d, %s"):format(S.WindowName(k), n, S.Time(d.wt and d.wt[k])) end)
	Part("Typed", d.cmd, 5, function(k, n) return ("%s: %d"):format(k, n) end)
	Part("Settings changed", d.set, 6, function(k, n) return ("%s: %d"):format(k, n) end)
	Part("Errors", d.err, 2, function(k, n) return ("%d x %s"):format(n, #k > 90 and k:sub(1, 90) .. "..." or k):gsub("|", "||") end)
	if not (d.o or d.c or d.s or d.e) then Line(" ") Line("|cff999999Not used in this time.|r") end
	return table.concat(out, "\n")
end

local function Draw()
	local db = DB()
	local data = S.Get(db.statsPeriod, db.statsChar)
	page.who:SetText(db.statsChar or "All characters")
	wipe(list)
	for _, a in ipairs(S.Addons()) do list[#list + 1] = { name = a, d = data.a[a] or {} } end
	if data.a.Others then list[#list + 1] = { name = "Others", d = data.a.Others } end
	local by = (COLS[db.statsSort] or COLS[2])[3]
	local up = db.statsSort == 1
	table.sort(list, function(a, b)
		local x, y = by(a), by(b)
		if x ~= y then if up then return x < y end return x > y end
		return a.name < b.name
	end)
	top = math.max(0, math.min(top, #list - ROWS))
	local picked
	for _, r in ipairs(list) do if r.name == db.statsPick then picked = r end end
	picked = picked or list[1]
	for k, row in ipairs(rows) do
		local r = k <= ROWS and list[top + k]
		row.r = r
		if r then
			local used = r.d.o or r.d.c or r.d.s or r.d.e
			for c, col in ipairs(COLS) do
				local fs = row.cells[c]
				fs:SetText(col[4](r))
				if c == 6 and r.d.e then fs:SetTextColor(1, 0.4, 0.3) elseif not used then fs:SetTextColor(0.5, 0.5, 0.5)
				elseif c == 1 then fs:SetTextColor(1, 0.82, 0) else fs:SetTextColor(1, 1, 1) end
			end
			if r == picked then row.sel:Show() else row.sel:Hide() end
			row:Show()
		else row:Hide() end
	end
	for k, h in ipairs(heads) do if k == db.statsSort then h.text:SetTextColor(1, 0.82, 0) else h.text:SetTextColor(0.65, 0.65, 0.65) end end
	for _, b in ipairs(periodButtons) do if b.period == db.statsPeriod then b:Disable() else b:Enable() end end
	page.sum:SetText(("Played %s    Logins %d    Frames a second %s    Slow frames %d"):format(S.Time(data.play), data.logins,
		data.play > 0 and ("%.0f"):format(data.frames / data.play) or "-", data.slow))
	page.details:SetText(picked and Details(picked) or "")
end
S.heard[#S.heard + 1] = function() if page and page:IsVisible() then Draw() end end

local function Text(parent, size, words)
	local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	fs.skinSize = size
	if words then fs:SetText(words) end
	return fs
end
local function Fill(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(WHITE)
	t:SetVertexColor(r, g, b, a)
	return t
end
local function Button(words, w, click, tip, parent)
	local b = CreateFrame("Button", nil, parent or page, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(words)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText(words) GameTooltip:AddLine(tip, 1, 1, 1, true) GameTooltip:Show() end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

-- the look for the words of a line that was made after the window
local function Dress(f)
	if f.shaggyWords then return end
	f.shaggyWords = true
	if not (ShaggySkin and ShaggySkin.Apply) then return end
	for _, r in ipairs({ f:GetRegions() }) do
		if r.IsObjectType and r:IsObjectType("FontString") and r.skinSize then pcall(ShaggySkin.Apply, nil, "text", r, true) end
	end
end

-- the report, to copy
local function Copy(words)
	if not copy then
		copy = CreateFrame("Frame", "ShaggyAnalyticsReport", UIParent)
		copy:SetWidth(640) copy:SetHeight(420)
		copy:SetPoint("CENTER")
		copy:SetFrameStrata("DIALOG")
		copy:SetToplevel(true)
		copy:EnableMouse(true)
		copy:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		copy:SetBackdropColor(0.05, 0.05, 0.05, 0.98)
		tinsert(UISpecialFrames, "ShaggyAnalyticsReport")
		Text(copy, 14, "Press Ctrl+C to copy, then Escape."):SetPoint("TOPLEFT", 16, -14)
		CreateFrame("Button", nil, copy, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
		local scroll = CreateFrame("ScrollFrame", "ShaggyAnalyticsReportScroll", copy, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 16, -40) scroll:SetPoint("BOTTOMRIGHT", -34, 14)
		local e = CreateFrame("EditBox", nil, scroll)
		e:SetMultiLine(true)
		e:SetAutoFocus(false)
		e:SetFontObject("ChatFontNormal")
		e:SetWidth(580) e:SetHeight(340)
		e:SetScript("OnEscapePressed", function() copy:Hide() end)
		e:SetScript("OnTextChanged", function(self, typed) if typed and self.words then self:SetText(self.words) self:HighlightText() end end)
		scroll:SetScrollChild(e)
		copy.edit = e
		if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, copy) end
	end
	local e = copy.edit
	e.words = type(words) == "string" and words or S.Report(DB().statsPeriod, DB().statsChar)
	copy:Show()
	e:SetText(e.words)
	e:SetFocus()
	e:HighlightText()
end

SA.CopyText = Copy

-- /sanalytics clear
StaticPopupDialogs["SHAGGYANALYTICS_CLEAR"] = {
	text = "Clear all the analytics, for every day? This cannot be undone.", button1 = YES, button2 = NO,
	OnAccept = function() S.Clear() DB().statsChar = nil if page then Draw() end end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function MakePage()
	page = CreateFrame("Frame", nil, window)
	page:SetPoint("TOPLEFT", 0, -28) page:SetPoint("BOTTOMRIGHT")
	for k, p in ipairs(PERIODS) do
		local b = Button(p[2], p[3], function() DB().statsPeriod = p[1] S.Flush() Draw() end)
		if k == 1 then b:SetPoint("TOPLEFT", LEFT, -12) else b:SetPoint("LEFT", periodButtons[k - 1], "RIGHT", 4, 0) end
		b.period = p[1]
		periodButtons[k] = b
	end
	page.who = Button("All characters", 190, function(self)
		local db = DB()
		menu = menu or CreateFrame("Frame", "ShaggyAnalyticsCharMenu", UIParent, "UIDropDownMenuTemplate")
		local items = { { text = "All characters", checked = not db.statsChar, func = function() db.statsChar = nil Draw() end } }
		for _, c in ipairs(S.Chars("all")) do
			local name = c[1]
			items[#items + 1] = { text = S.CharName(name) .. "  " .. S.Time(c[2]), checked = db.statsChar == name, func = function() db.statsChar = name Draw() end }
		end
		EasyMenu(items, menu, self, 0, 0, "MENU")
	end)
	page.who:SetPoint("LEFT", periodButtons[#periodButtons], "RIGHT", 12, 0)
	page.who:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Characters")
		for _, c in ipairs(S.Chars(DB().statsPeriod)) do GameTooltip:AddDoubleLine(S.CharName(c[1]), S.Time(c[2]), 1, 1, 1, 1, 1, 1) end
		GameTooltip:AddLine("Time played in the time picked. Click to look at one.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	page.who:SetScript("OnLeave", function() GameTooltip:Hide() end)
	local copy = Button("Copy", 90, function() Copy() end, "All of it as text, for the time picked.")
	copy:SetPoint("TOPRIGHT", -16, -12)
	Button("Clear errors", 110, function()
		S.ClearErrors()
		Draw()
	end, "Forgets every error that was counted, of all addons, days and characters, and ShaggyHub's log of them. Nothing else is cleared."):SetPoint("RIGHT", copy, "LEFT", -6, 0)
	page.sum = Text(page, 13)
	page.sum:SetPoint("TOPLEFT", LEFT + 4, -45)
	-- the headings: click to sort
	local x = LEFT
	for k, col in ipairs(COLS) do
		local h = CreateFrame("Button", nil, page)
		h:SetWidth(col[2]) h:SetHeight(18)
		h:SetPoint("TOPLEFT", x, -64)
		h.text = Text(h, 13, col[1])
		if k == 1 then h.text:SetPoint("LEFT", 4, 0) else h.text:SetPoint("RIGHT", -4, 0) end
		h:SetScript("OnClick", function() DB().statsSort = k Draw() end)
		if col[5] then
			h:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText(col[1]) GameTooltip:AddLine(col[5] .. " Click to sort.", 1, 1, 1, true) GameTooltip:Show() end)
			h:SetScript("OnLeave", function() GameTooltip:Hide() end)
		end
		heads[k] = h
		x = x + col[2]
	end
	local function Row(k)
		local row = CreateFrame("Button", nil, page)
		row:SetHeight(ROW_H)
		row:SetPoint("TOPLEFT", LEFT, -84 - (k - 1) * ROW_H)
		if k % 2 == 1 then Fill(row, "BACKGROUND", 1, 1, 1, 0.04):SetAllPoints() end
		row.sel = Fill(row, "BORDER", 1, 0.82, 0, 0.18)
		row.sel:SetAllPoints()
		Fill(row, "HIGHLIGHT", 1, 1, 1, 0.08):SetAllPoints()
		row.cells = {}
		local at = 0
		for c, col in ipairs(COLS) do
			local fs = Text(row, 13)
			-- (from the right: the names get what the window is wider by)
			if c == 1 then fs:SetPoint("LEFT", 4, 0) else fs:SetPoint("RIGHT", row, "RIGHT", at + col[2] - (x - LEFT) - 4, 0) end
			row.cells[c] = fs
			at = at + col[2]
		end
		row:SetScript("OnClick", function(self) if self.r then DB().statsPick = self.r.name Draw() end end)
		rows[k] = row
		return row
	end
	for k = 1, ROWS do Row(k) end
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d) top = top - d * 3 Draw() end)
	-- the one picked
	local side = SA.Kit.Frame(page, SIDE - 13, -60, -9, 9)
	local box = SA.Kit.Frame(page, 8, -60, 0, 9)
	box:SetPoint("BOTTOMRIGHT", page, "BOTTOMLEFT", SIDE - 16, 9)
	page.details = Text(page, 13)
	page.details:SetPoint("TOPLEFT", SIDE, -72)
	page.details:SetWidth(window:GetWidth() - SIDE - 24) page.details:SetHeight(416)
	page.details:SetJustifyH("LEFT") page.details:SetJustifyV("TOP")
	-- sending: off until it is ticked (Share.lua)
	local send = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
	send:SetWidth(22) send:SetHeight(22)
	send:SetPoint("TOPLEFT", SIDE - 12, -39)
	send.label = Text(send, 13, "Send Analytics")
	send.label:SetPoint("LEFT", send, "RIGHT", 2, 0)
	send.say = Text(send, 13)
	send.say:SetPoint("LEFT", send.label, "RIGHT", 10, 0)
	send:SetHitRectInsets(0, -100, 0, 0)
	send:SetScript("OnClick", function(self) SA.Send(self:GetChecked() and true or false) page.Sending() end)
	send:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText("Send Analytics")
		GameTooltip:AddLine("Helps to make these addons better: this character's numbers on this page go to the maker of the addons, by addon whispers inside the game, when both of you are online.", 1, 1, 1, true)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Sent: time played, logins, frames a second, and for each Shaggy addon its version, windows opened, commands, names of settings changed, errors, memory and processor time.", 1, 1, 1, true)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("While it is ticked you are in a quiet chat channel named " .. SA.CHANNEL .. ", which is how you are found. Others in that channel could see that you are there. Untick it to stop and leave.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	send:SetScript("OnLeave", function() GameTooltip:Hide() end)
	page.send = send
	function page.Sending()
		send:SetChecked(SA.Sends())
		send.say:SetText(SA.Sends() and "|cff40ff40on|r" or "|cff999999off|r")
	end
	function page.Fit(dw, dh)
		local more = math.floor(dw * 0.5)
		send:SetPoint("TOPLEFT", SIDE - 12 + more, -39)
		ROWS = 23 + math.floor(dh / ROW_H)
		local at = LEFT
		for k, h in ipairs(heads) do
			local w = COLS[k][2] + (k == 1 and more or 0)
			h:SetWidth(w)
			h:SetPoint("TOPLEFT", at, -64)
			at = at + w
		end
		for k = 1, math.max(ROWS, #rows) do
			local row = rows[k] or Row(k)
			row:SetWidth(at - LEFT)
			Dress(row)
		end
		side:SetPoint("TOPLEFT", SIDE - 13 + more, -60)
		box:SetPoint("BOTTOMRIGHT", page, "BOTTOMLEFT", SIDE - 16 + more, 9)
		page.details:SetPoint("TOPLEFT", SIDE + more, -72)
		page.details:SetWidth(window:GetWidth() - SIDE - more - 24) page.details:SetHeight(416 + dh)
		Draw()
	end
	page:SetScript("OnShow", function()
		if not InCombatLockdown() then S.Load() end
		S.Flush()
		page.Sending()
		Draw()
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, page) end
	S.Flush()
	page.Sending()
	Draw()
end

-- ------------------------------------------------------------------------------------------------
-- the window, and its corner: pull it for more lines and more room
-- ------------------------------------------------------------------------------------------------
local W0, H0, MOST_W, MOST_H = 888, 540, 1500, 1000
local floor, min, max = math.floor, math.min, math.max
local pages, tabs = {}, nil
-- (the first one is made with the window, the others when they are first looked at)
local TABS = { { "addons", "Addons", 90, "How you use the Shaggy addons." }, { "server", "Server", 90, "How many play on this server, over time.", "MakeServerPage" },
	{ "speed", "Speed", 84, "What your addons cost: memory, processor time, frame rate, stutters.", "MakeSpeedPage" },
	{ "events", "Events", 90, "What the game tells the addons, the combat log, and when creatures cast their spells.", "MakeEventsPage" } }
local function Fit()
	local dw, dh = max(0, floor(window:GetWidth() + 0.5) - W0), max(0, floor(window:GetHeight() + 0.5) - H0)
	for _, p in pairs(pages) do p.Fit(dw, dh) end
end
-- which: the first word of one of TABS
local function Show(which)
	local make
	for _, t in ipairs(TABS) do if t[1] == which then make = t[5] and SA[t[5]] end end
	if not pages[which] then
		if make then pages[which] = make(window) Fit() else which = "addons" end
	end
	DB().page = which
	for k, p in pairs(pages) do if k ~= which then p:Hide() end end
	pages[which]:Show()
	SA.serverPage = pages.server
	for k, b in pairs(tabs) do if k == which then b:Disable() else b:Enable() end end
end
local function Size(w, h)
	w, h = floor(max(W0, min(MOST_W, w)) + 0.5), floor(max(H0, min(MOST_H, h)) + 0.5)
	if w == floor(window:GetWidth() + 0.5) and h == floor(window:GetHeight() + 0.5) then return end
	window:SetWidth(w) window:SetHeight(h)
	Fit()
end
local function Corner()
	local grip = CreateFrame("Button", nil, window)
	grip:SetWidth(14) grip:SetHeight(14)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip:SetFrameLevel(window:GetFrameLevel() + 40)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip.shaggyNoDress = true
	local function Release(self)
		if not self.from then return end
		self.from = nil
		self:SetScript("OnUpdate", nil)
		-- (no half lines)
		Size(window:GetWidth(), H0 + floor((window:GetHeight() - H0) / ROW_H + 0.5) * ROW_H)
		DB().wide, DB().high = window:GetWidth(), window:GetHeight()
	end
	local function Pull(self)
		if not IsMouseButtonDown("LeftButton") then Release(self) return end
		local x, y = GetCursorPosition()
		local s = window:GetEffectiveScale()
		Size(self.from[1] + (x - self.from[3]) / s, self.from[2] - (y - self.from[4]) / s)
	end
	grip:SetScript("OnMouseDown", function(self, mouse)
		-- (held by its top left corner, so that a change of size never moves it)
		local left, high = window:GetLeft(), window:GetTop()
		if left and high then
			window:ClearAllPoints()
			window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, high)
		end
		if mouse == "RightButton" then Size(W0, H0) DB().wide, DB().high = nil, nil return end
		self.from = { window:GetWidth(), window:GetHeight(), GetCursorPosition() }
		self:SetScript("OnUpdate", Pull)
	end)
	grip:SetScript("OnMouseUp", Release)
	grip:SetScript("OnHide", Release)
	grip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Size of the window")
		GameTooltip:AddLine("Drag for more lines and more room. Right-click: the size it came with.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	window.grip = grip
end

local function Create()
	window = CreateFrame("Frame", "ShaggyAnalyticsWindow", UIParent)
	window:SetWidth(max(W0, min(MOST_W, DB().wide or W0))) window:SetHeight(max(H0, min(MOST_H, DB().high or H0)))
	window:SetPoint("CENTER")
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	window:SetClampedToScreen(true)
	window:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	window:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	window:Hide()
	tinsert(UISpecialFrames, "ShaggyAnalyticsWindow")
	local title = window:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyAnalytics")
	CreateFrame("Button", nil, window, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
	MakePage()
	pages.addons = page
	tabs = {}
	for k, t in ipairs(TABS) do
		local b = Button(t[2], t[3], function() Show(t[1]) end, t[4], window)
		if k == 1 then b:SetPoint("LEFT", title, "RIGHT", 24, 0) else b:SetPoint("LEFT", tabs[TABS[k - 1][1]], "RIGHT", 4, 0) end
		tabs[t[1]] = b
	end
	SA.tabs = tabs
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, window) end
	Corner()
	Fit()
	Show(DB().page or "addons")
	SA.window, SA.page, SA.rows, SA.list, SA.Copy = window, page, rows, list, function() Copy() return copy.edit.words end
end

function ShaggyAnalytics_Toggle()
	if not window then Create() end
	if window:IsShown() then window:Hide() else window:Show() end
end

function SA.Open(which)
	if not window then Create() end
	Show(which)
	window:Show()
end

SLASH_SHAGGYANALYTICS1 = "/sanalytics"
SLASH_SHAGGYANALYTICS2 = "/shaggyanalytics"
SLASH_SHAGGYANALYTICS3 = "/san"
SlashCmdList["SHAGGYANALYTICS"] = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "clear" then StaticPopup_Show("SHAGGYANALYTICS_CLEAR") return end
	if msg == "send on" or msg == "send off" then
		SA.Send(msg == "send on")
		if page then page.Sending() end
		DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyAnalytics|r: " .. (SA.Sends() and "sending is on. What is sent: point at \"Send Analytics\" in the window." or "sending is off. Nothing leaves this computer."))
		return
	end
	local first, rest = msg:match("^(%S*)%s*(.*)$")
	if first == "server" then SA.Open("server") return end
	if first == "perf" and rest == "" and SA.Perf then SA.Perf.Login() return end
	if (first == "speed" or first == "perf") and SA.Perf then SA.Perf.Command(rest) return end
	if (first == "events" or first == "timers") and SA.EventsCommand then SA.EventsCommand(rest) return end
	ShaggyAnalytics_Toggle()
end
