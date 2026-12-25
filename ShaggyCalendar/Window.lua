--[[
	ShaggyCalendar: the window. The month on the left, with a bar for everything that is on; the day you pick and what comes
	next on the right. The frame, the paper and the holiday pictures are those of the game's own calendar.
]]
local SC = ShaggyCalendar
local floor, max, min = math.floor, math.max, math.min
local W, H = 914, 610
local FX, FY = 10, 34                        -- where the game's calendar frame starts
local CW, CH = 88, 76                        -- the size of a day
local FW = 7 * CW + 23                       -- how wide that frame is
local X, Y = FX + 12, FY + 46 + 28           -- where the days start
local LANES = 4                              -- how many bars fit under each other in a day
local SIDE = FX + FW + 12                    -- where the right side starts
local BRONZE = { 0.80, 0.62, 0.42 }          -- the tone laid over the game's art, to go with the rest
local win, cells, bars, over = nil, {}, {}, nil
local PAGES = { { "dates", "Adjust dates", 130 }, { "craft", "Crafting", 100 } }
local year, month, picked

function SC.Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end
function SC.Text(parent, size, gold)
	local fs = parent:CreateFontString(nil, "OVERLAY", gold and "GameFontNormal" or "GameFontHighlight")
	fs.skinSize = size
	fs:SetJustifyH("LEFT")
	if ShaggySkin and ShaggySkin.Apply then pcall(ShaggySkin.Apply, nil, "text", fs, true) end
	return fs
end
function SC.Button(parent, label, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(label)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) SC.Tip(self, self:GetText() or label, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end
function SC.Check(parent, label, get, set, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	if label then
		c.label = SC.Text(c, 13)
		c.label:SetPoint("LEFT", c, "RIGHT", 1, 0)
		c.label:SetText(label)
	end
	c.Sync = function(self) self:SetChecked(get() and true or false) end
	c:SetScript("OnShow", c.Sync)
	c:Sync()
	c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	if tip then
		c:SetScript("OnEnter", function(self) SC.Tip(self, label or "", tip) end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return c
end

-- the picture of an event. part: "Start", "Ongoing" or "End" of it
local HOLIDAYS = [[Interface\Calendar\Holidays\Calendar_]]
local SHORT = { WinterVeilStart = 69, WinterVeilEnd = 69, BrewfestStart = 66 }      -- these end before the bottom of the day
function SC.Picture(tex, e, part)
	local t = e[5]
	if t:find("\\", 1, true) then
		tex:SetTexture([[Interface\]] .. t)
		tex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
	else
		tex:SetTexture(HOLIDAYS .. (t:find("!") and t:sub(1, -2) or t .. part))
		-- (the game leaves the rest of these pictures empty)
		tex:SetTexCoord(0, 0.7109375, 0, (SHORT[t .. part] or 91) / 128)
	end
end

local function Colored(x)
	local g = SC.GROUP[x.e[4]]
	return ("|cff%02x%02x%02x"):format(min(255, g.r * 200 + 95), min(255, g.g * 200 + 95), min(255, g.b * 200 + 95))
end

-- ------------------------------------------------------------------------------------------------
-- the month
-- ------------------------------------------------------------------------------------------------
local function FirstWeekday() return ((CALENDAR_FIRST_WEEKDAY or 1) - 1) % 7 end

local function CellTip(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local _, m, d = SC.Date(self.day)
	GameTooltip:SetText(SC.WEEK[SC.Weekday(self.day)] .. ", " .. SC.MONTHS[m] .. " " .. d)
	for _, x in ipairs(SC.Between(self.day, self.day)) do
		GameTooltip:AddDoubleLine(Colored(x) .. x.e[2] .. "|r", SC.When(x), 1, 1, 1, 0.8, 0.8, 0.8)
	end
	GameTooltip:Show()
end

local function Cell(i)
	local b = CreateFrame("Button", nil, win.grid)
	b:SetWidth(CW) b:SetHeight(CH)
	b:SetPoint("TOPLEFT", ((i - 1) % 7) * CW, -floor((i - 1) / 7) * CH)
	-- a sheet of paper, one of the four in the game's picture
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetPoint("TOPLEFT")
	b.bg:SetWidth(CW) b.bg:SetHeight(CH)
	b.bg:SetTexture([[Interface\Calendar\CalendarBackground]])
	local u, v = (i * 5 + floor(i / 3)) % 2 * 0.3505, floor(i * 7 / 4) % 2 * 0.3505
	b.bg:SetTexCoord(u, u + 0.3505, v, v + 0.3505)
	b.art = b:CreateTexture(nil, "BORDER")
	b.art:SetAllPoints()
	b.top = b:CreateTexture(nil, "ARTWORK")
	b.top:SetAllPoints()
	b.num = SC.Text(b, 17)
	b.num:SetPoint("TOPLEFT", 6, -5)
	b.more = SC.Text(b, 13)
	b.more:SetPoint("TOPRIGHT", -5, -6)
	for _, t in ipairs({ b.num, b.more }) do t:SetShadowColor(0, 0, 0, 1) t:SetShadowOffset(1.5, -1.5) end
	-- the game's golden light: on the day you picked, and fainter on the one the mouse is over
	for n = 1, 2 do
		local t = b:CreateTexture(nil, n == 1 and "ARTWORK" or "HIGHLIGHT")
		t:SetPoint("TOPLEFT", 1, -1) t:SetPoint("BOTTOMRIGHT", -1, 1)
		t:SetTexture([[Interface\Calendar\Highlights]])
		t:SetTexCoord(0, 0.34375, 0, 0.6875)
		t:SetBlendMode("ADD")
		if n == 1 then b.pick = t t:Hide() else t:SetAlpha(0.35) end
	end
	b:SetScript("OnClick", function(self)
		if SC.NoteDay(self.day, picked) then return end
		picked = self.day
		local y, m = SC.Date(self.day)
		if m ~= month then year, month = y, m end
		SC.Refresh()
	end)
	b:SetScript("OnEnter", CellTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

local used = 0
local function Bar()
	used = used + 1
	local b = bars[used]
	if not b then
		b = CreateFrame("Frame", nil, over)
		b:SetHeight(13)
		b.tex = b:CreateTexture(nil, "ARTWORK")
		b.tex:SetAllPoints()
		b.start = b:CreateTexture(nil, "OVERLAY")
		b.start:SetPoint("TOPLEFT", 1, -1) b.start:SetPoint("BOTTOMLEFT", 1, 1)
		b.start:SetWidth(3)
		-- a little shadow going in from above and from below
		for n = 1, 2 do
			local t, at = b:CreateTexture(nil, "OVERLAY"), n == 1 and "TOP" or "BOTTOM"
			t:SetTexture([[Interface\Buttons\WHITE8X8]])
			t:SetHeight(4)
			t:SetPoint(at .. "LEFT") t:SetPoint(at .. "RIGHT")
			t:SetGradientAlpha("VERTICAL", 0, 0, 0, n == 1 and 0 or 0.55, 0, 0, 0, n == 1 and 0.55 or 0)
		end
		-- a thin dark line around it: above, below, left, right
		b.line = {}
		for n = 1, 4 do
			local t = b:CreateTexture(nil, "OVERLAY")
			t:SetTexture(0, 0, 0, 0.9)
			if n < 3 then
				local at = n == 1 and "TOP" or "BOTTOM"
				t:SetHeight(1) t:SetPoint(at .. "LEFT") t:SetPoint(at .. "RIGHT")
			else
				local at = n == 3 and "LEFT" or "RIGHT"
				t:SetWidth(1) t:SetPoint("TOP" .. at) t:SetPoint("BOTTOM" .. at)
			end
			b.line[n] = t
		end
		b.text = SC.Text(win.words, 12)
		b.text:SetPoint("LEFT", b, "LEFT", 8, 1.5)      -- (this font stands a little low in its line)
		b.text:SetHeight(13)
		bars[used] = b
	end
	b:Show()
	b.text:Show()
	return b
end

local function DrawMonth(today)
	local first = SC.Day(year, month, 1)
	local start = first - (SC.Weekday(first) - FirstWeekday()) % 7
	local last = first + SC.MonthDays(year, month) - 1
	win.month:SetText(SC.MONTHS[month])
	win.year:SetText(year)
	local list = SC.Between(start, start + 41, nil, nil, true)
	-- the more important ones first, and of those the longer ones: they get the upper lanes and the picture
	table.sort(list, function(a, b)
		local x, y = SC.GROUP[a.e[4]].rank, SC.GROUP[b.e[4]].rank
		if x ~= y then return x < y end
		if a.stop - a.start ~= b.stop - b.start then return a.stop - a.start > b.stop - b.start end
		return a.start < b.start
	end)
	local ring
	for i = 1, 42 do
		local c, day = cells[i], start + i - 1
		local inside = day >= first and day <= last
		c.day = day
		local shade = inside and 1 or 0.32
		c.bg:SetVertexColor(BRONZE[1] * shade, BRONZE[2] * shade, BRONZE[3] * shade)
		c.num:SetText(select(3, SC.Date(day)))
		c.num:SetTextColor(inside and 1 or 0.5, inside and (day == today and 0.82 or 1) or 0.5, inside and (day == today and 0 or 1) or 0.5)
		local art, top
		for _, x in ipairs(list) do
			if x.from <= day and x.to >= day and (x.e[4] == "holiday" or x.e[4] == "darkmoon" or x.e[4] == "fishing") then
				if x.from == day or x.to == day then
					if not art or (art.from ~= day and x.from == day) then art = x end
				else
					if not top and not x.e[5]:find("[\\!]") then top = x end
				end
			end
		end
		if art then
			SC.Picture(c.art, art.e, art.from == day and "Start" or "End")
			c.art:SetAlpha((inside and 1 or 0.35) * (art.e[5]:find("\\", 1, true) and 0.6 or 1))
			c.art:Show()
		else c.art:Hide() end
		if top and not (art and art.e[4] ~= "fishing") then
			SC.Picture(c.top, top.e, "Ongoing")
			c.top:SetAlpha(inside and 1 or 0.35)
			c.top:Show()
		else c.top:Hide() end
		c.pick:SetAlpha(day == today and 0.3 or 0.6)
		if day == picked then c.pick:Show() else c.pick:Hide() end
		if day == today then ring = c end
	end
	if ring then
		win.ring:ClearAllPoints()
		win.ring:SetPoint("CENTER", ring, "CENTER", 0, 0)
		win.ring:Show()
	else win.ring:Hide() end
	-- the bars, week by week
	for i = 1, used do bars[i]:Hide() bars[i].text:Hide() end
	used = 0
	for w = 0, 5 do
		local a = start + w * 7
		local taken, extra, put, most = {}, {}, {}, 0
		for l = 1, LANES do taken[l] = {} end
		for _, x in ipairs(list) do
			if not x.bare and x.from <= a + 6 and x.to >= a then
				local s, e = max(x.from, a) - a, min(x.to, a + 6) - a
				local lane
				for l = 1, LANES do
					local free = true
					for d = s, e do if taken[l][d] then free = false end end
					if free then lane = l break end
				end
				if lane then
					for d = s, e do taken[lane][d] = true end
					put[#put + 1] = { x, s, e, lane }
					most = max(most, lane)
				else
					for d = s, e do extra[d] = (extra[d] or 0) + 1 end
				end
			end
		end
		-- (a week with four of them starts higher up and stands a little closer)
		local from, step = 34, 14
		if most > 3 then from, step = 23, 13 end
		for _, p in ipairs(put) do
			local x, s, e, lane = p[1], p[2], p[3], p[4]
			local b, g = Bar(), SC.GROUP[x.e[4]]
			local width = (e - s + 1) * CW - 1
			b:SetHeight(step - 1)
			b:SetWidth(width)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", s * CW, -(w * CH + from + (lane - 1) * step))
			b.tex:SetTexture(g.r, g.g, g.b, 0.88)
			if x.from >= a then
				b.start:SetTexture(min(1, g.r + 0.35), min(1, g.g + 0.35), min(1, g.b + 0.35), 1)
				b.start:Show()
			else b.start:Hide() end
			-- (open at an end where it goes on in another week)
			if x.from >= a then b.line[3]:Show() else b.line[3]:Hide() end
			if x.to <= a + 6 then b.line[4]:Show() else b.line[4]:Hide() end
			b.text:SetWidth(width - 10)
			b.text:SetText(e - s < 2 and x.e[3] or x.e[2])
			b:SetAlpha((a + s > last or a + e < first) and 0.4 or 1)
			b.text:SetAlpha((a + s > last or a + e < first) and 0.4 or 1)
		end
		for d = 0, 6 do cells[w * 7 + d + 1].more:SetText(extra[d] and "+" .. extra[d] or "") end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the right side
-- ------------------------------------------------------------------------------------------------
-- what is on that day: a block for each, one under the other. Those of notes and crafting can be clicked
local blocks = {}
local function Block(i)
	local b = blocks[i]
	if b then return b end
	b = CreateFrame("Button", nil, win.inner)
	b:SetWidth(W - SIDE - 18)
	b.text = SC.Text(b, 13)
	b.text:SetPoint("TOPLEFT")
	b.text:SetWidth(W - SIDE - 18)
	local hi = b:CreateTexture(nil, "HIGHLIGHT")
	hi:SetAllPoints()
	hi:SetTexture(1, 1, 1, 0.08)
	b:SetScript("OnClick", function(self)
		if not self.x then return end
		if self.x.note then SC.EditNote(self.x.note) elseif self.x.e[4] == "craft" then SC.Pages("craft") end
	end)
	b:SetScript("OnEnter", function(self)
		if self.x and self.x.note then SC.Tip(self, "Your note", "Click to change or delete it.")
		elseif self.x and self.x.e[4] == "craft" then SC.Tip(self, "Crafting", "Click for all of your cooldowns.") end
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	blocks[i] = b
	return b
end
local shownDay
local function DrawDay(today, minute)
	local y, m, d = SC.Date(picked)
	win.day:SetText((picked == today and "Today, " or SC.WEEK[SC.Weekday(picked)] .. ", ") .. SC.MONTHS[m]:sub(1, 3) .. " " .. d .. (y ~= SC.Date(today) and ", " .. y or ""))
	local list, at = SC.Between(picked, picked), 0
	for i = 1, max(#list, #blocks, 1) do
		local x = list[i]
		if x or i == 1 then
			local b = Block(i)
			b.x = x
			if x then
				local away = SC.Away(x, today, minute)
				if away:find("^today") then away = "today" end
				b.text:SetText(Colored(x) .. x.e[2] .. "|r\n|cffc0b8a8" .. SC.When(x) .. (away ~= "over" and not x.ready and "  (" .. away .. "|cffc0b8a8)" or "") .. "|r"
					.. (x.e[10] ~= "" and "\n" .. x.e[10] or ""))
			else b.text:SetText("|cff908878Nothing on this day.|r") end
			local h = b.text:GetStringHeight() or 14
			b:SetHeight(h)
			b:EnableMouse(x and (x.note or x.e[4] == "craft") and true or false)
			b:SetPoint("TOPLEFT", 0, -at)
			b:Show()
			at = at + h + 13
		else blocks[i]:Hide() end
	end
	win.inner:SetHeight(max(10, at))
	if shownDay ~= picked then shownDay = picked win.scroll:SetVerticalScroll(0) end
end

local NEXT = 9
local function DrawNext(today, minute)
	local list, seen = {}, {}
	for _, x in ipairs(SC.Between(today, today + 370)) do
		-- (of each only the nearest: the weekly ones would fill it otherwise)
		if x.stop > minute and not seen[x.e[2]] then
			seen[x.e[2]] = true
			list[#list + 1] = x
			if #list == NEXT then break end
		end
	end
	for i = 1, NEXT do
		local r, x = win.next[i], list[i]
		r.x = x
		if x then
			SC.Picture(r.icon, x.e, "Start")
			r.name:SetText(Colored(x) .. x.e[2] .. "|r")
			r.when:SetText((SC.Away(x, today, minute)))
			r:Show()
		else r:Hide() end
	end
end

function SC.Refresh()
	if not win or not win:IsShown() then return end
	local today, minute = SC.Now()
	if not today then SC.Later("refresh", 1, SC.Refresh) return end
	if not year then year, month = SC.Date(today) end
	picked = picked or today
	if win.dates:IsShown() then SC.DrawDates(today, minute) return end
	if win.craft:IsShown() then SC.DrawCrafts(today, minute) return end
	DrawMonth(today)
	DrawDay(today, minute)
	DrawNext(today, minute)
end

-- (for the notes: the day that is picked, and the boxes below the month after one was switched on from there)
function SC.Picked() return picked end
function SC.Shown() for _, c in ipairs(win.groups) do c:Sync() end end

local function Move(n)
	month = month + n
	if month > 12 then year, month = year + 1, 1 elseif month < 1 then year, month = year - 1, 12 end
	SC.Refresh()
end
local function Go(day)
	picked = day
	year, month = SC.Date(day)
	SC.Refresh()
end

-- which: "dates", "craft", or nil for the calendar
function SC.Pages(which)
	win.main:Hide() win.dates:Hide() win.craft:Hide()
	win[which or "main"]:Show()
	for _, p in ipairs(PAGES) do win.swap[p[1]]:SetText(which == p[1] and "Calendar" or p[2]) end
	SC.Refresh()
end

-- ------------------------------------------------------------------------------------------------
local function Create()
	if win then return end
	win = CreateFrame("Frame", "ShaggyCalendarWindow", UIParent)
	win:Hide()
	win:SetWidth(W) win:SetHeight(H)
	win:SetPoint("CENTER", 0, 10)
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
	tinsert(UISpecialFrames, "ShaggyCalendarWindow")
	local title = SC.Text(win, 20, true)
	title:SetPoint("TOPLEFT", 16, -12)
	title:SetText("ShaggyCalendar")
	CreateFrame("Button", nil, win, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
	win.swap = {}
	for i, p in ipairs(PAGES) do
		local b = SC.Button(win, p[2], p[3], function() SC.Pages(not win[p[1]]:IsShown() and p[1] or nil) end)
		if i == 1 then b:SetPoint("TOPRIGHT", -40, -10) else b:SetPoint("RIGHT", win.swap[PAGES[i - 1][1]], "LEFT", -8, 0) end
		win.swap[p[1]] = b
	end

	local main = CreateFrame("Frame", nil, win)
	main:SetAllPoints()
	win.main = main
	win.dates = CreateFrame("Frame", nil, win)
	win.dates:SetAllPoints()
	win.dates:Hide()
	win.craft = CreateFrame("Frame", nil, win)
	win.craft:SetAllPoints()
	win.craft:Hide()

	-- the frame of the game's calendar, put together from its pieces: a bar along the top with a tab in the middle for the
	-- month (the left end, a stretch of the tab, and the left end again, mirrored), the sides, and the bottom
	local frame = CreateFrame("Frame", nil, main)
	frame:SetPoint("TOPLEFT", FX, -FY)
	frame:SetWidth(FW) frame:SetHeight(46 + 28 + 6 * CH + 9)
	win.frame = frame
	local function Piece(file, x, y, w, h, l, r, t, b, layer)
		local p = frame:CreateTexture(nil, layer or "BORDER")
		p:SetTexture([[Interface\Calendar\]] .. file)
		p:SetTexCoord(l, r, t, b)
		p:SetWidth(w) p:SetHeight(h)
		p:SetPoint("TOPLEFT", x, -y)
		p:SetVertexColor(BRONZE[1], BRONZE[2], BRONZE[3])
		return p
	end
	local TB, SI, BG = "CalendarFrame_TopAndBottom", "CalendarFrame_Sides", "CalendarBackground"
	local tall = 28 + 6 * CH
	Piece(TB, 0, 0, 256, 46, 0, 1, 0.00390625, 0.16015625)
	Piece(TB, 256, 0, FW - 512, 46, 0, (FW - 512) / 256, 0.16796875, 0.32421875)
	Piece(TB, FW - 256, 0, 256, 46, 1, 0, 0.00390625, 0.16015625)
	Piece(SI, 0, 46, 12, 256, 0, 0.09375, 0, 1)
	Piece(SI, 0, 302, 12, tall - 256, 0.09375, 0.1875, 0, (tall - 256) / 256)
	Piece(SI, FW - 13, 46, 13, 256, 0.296875, 0.3984375, 0, 1)
	Piece(SI, FW - 11, 302, 11, tall - 256, 0.3984375, 0.484375, 0, (tall - 256) / 256)
	Piece(TB, 2, 46 + tall, 256, 9, 0, 1, 0.43359375, 0.46875)
	Piece(TB, 258, 46 + tall, 256, 9, 0, 1, 0.46875, 0.50390625)
	Piece(TB, 514, 46 + tall, FW - 514, 9, 0.56640625 - (FW - 514) / 256, 0.56640625, 0.50390625, 0.5390625)
	-- the plates of the month and, under it, the year
	Piece(BG, FW / 2 - 71, 1, 142, 36, 0, 0.5546875, 0.828125, 0.96875, "OVERLAY")
	Piece(BG, FW / 2 - 26, 25, 52, 24, 0, 0.5546875, 0.828125, 0.96875, "ARTWORK")
	win.month = SC.Text(frame, 18)
	win.month:SetWidth(136) win.month:SetJustifyH("CENTER")
	win.month:SetPoint("CENTER", frame, "TOP", 0, -18)
	win.year = SC.Text(frame, 12, true)
	win.year:SetPoint("CENTER", frame, "TOP", 0, -37)
	for i, a in ipairs({ { "Prev", -1, "RIGHT", "LEFT" }, { "Next", 1, "LEFT", "RIGHT" } }) do
		local b = CreateFrame("Button", nil, main)
		b:SetWidth(28) b:SetHeight(28)
		b:SetNormalTexture([[Interface\Buttons\UI-SpellbookIcon-]] .. a[1] .. "Page-Up")
		b:SetPushedTexture([[Interface\Buttons\UI-SpellbookIcon-]] .. a[1] .. "Page-Down")
		b:SetHighlightTexture([[Interface\Buttons\UI-Common-MouseHilight]], "ADD")
		b:SetPoint(a[3], win.month, a[4], a[2] * 2, 0)
		b:SetScript("OnClick", function() Move(a[2]) end)
	end
	local now = SC.Button(main, "Today", 80, function() local t = SC.Now() if t then Go(t) end end)
	now:SetPoint("TOPLEFT", FX + 10, -(FY + 20))
	local theirs = SC.Button(main, "Game's calendar", 130, function() if ToggleCalendar then ToggleCalendar() end end,
		"The game's own calendar, with your invitations and guild events.")
	theirs:SetPoint("TOPRIGHT", main, "TOPLEFT", FX + FW - 10, -(FY + 20))
	-- (in front of the frame they stand on)
	now:SetFrameLevel((frame:GetFrameLevel() or 1) + 3)
	theirs:SetFrameLevel((frame:GetFrameLevel() or 1) + 3)
	for i = 0, 6 do
		local u = (i + 1) % 2 * 0.3505
		local bg = Piece(BG, 12 + i * CW, 46, CW, 28, u, u + 0.3505, 0.703125, 0.8115, "BACKGROUND")
		local t = SC.Text(frame, 14)
		t:SetTextColor(1, 1, 0.6)
		t:SetPoint("CENTER", bg, "CENTER", 0, -1)
		t:SetText(SC.WEEK[(FirstWeekday() + i) % 7])
	end
	local grid = CreateFrame("Frame", nil, main)
	grid:SetPoint("TOPLEFT", X, -Y)
	grid:SetWidth(7 * CW) grid:SetHeight(6 * CH)
	win.grid = grid
	for i = 1, 42 do cells[i] = Cell(i) end
	-- (above the days, but the mouse goes through to them)
	over = CreateFrame("Frame", nil, grid)
	over:SetAllPoints()
	over:SetFrameLevel((grid:GetFrameLevel() or 1) + 5)

	-- the frame around today: over the day and its bars, but under what is written on them, so that it stays readable
	local above = CreateFrame("Frame", nil, grid)
	above:SetAllPoints()
	above:SetFrameLevel((grid:GetFrameLevel() or 1) + 8)
	win.words = CreateFrame("Frame", nil, grid)
	win.words:SetAllPoints()
	win.words:SetFrameLevel((grid:GetFrameLevel() or 1) + 10)
	-- (the game's frame in eight pieces, corners and sides, each drawn at less than half its size: that makes it thin.
	-- In its picture the metal starts at 25, 30 and ends at 124, 127; 40 of a corner hold the metal and its shadows)
	local ring = CreateFrame("Frame", nil, above)
	win.ring = ring
	ring:SetWidth(CW - 2) ring:SetHeight(CH - 2)
	local S, C = 0.435, 40
	local cut = { x = { 2, 2 + C, 145 - C, 145 }, y = { 7, 7 + C, 150 - C, 150 } }
	local put = { x = { -23 * S, (C - 23) * S, CW - 2 - (C - 21) * S, CW - 2 + 21 * S }, y = { -23 * S, (C - 23) * S, CH - 2 - (C - 23) * S, CH - 2 + 23 * S } }
	for _, p in pairs(put) do for n = 1, 4 do p[n] = floor(p[n] + 0.5) end end
	for col = 1, 3 do
		for line = 1, 3 do
			if col ~= 2 or line ~= 2 then
				local t = ring:CreateTexture(nil, "OVERLAY")
				t:SetTexture([[Interface\Calendar\CurrentDay]])
				t:SetTexCoord(cut.x[col] / 256, cut.x[col + 1] / 256, cut.y[line] / 256, cut.y[line + 1] / 256)
				t:SetVertexColor(1, 0.9, 0.7)
				t:SetWidth(put.x[col + 1] - put.x[col]) t:SetHeight(put.y[line + 1] - put.y[line])
				t:SetPoint("TOPLEFT", put.x[col], -put.y[line])
			end
		end
	end

	-- what to show: a box for each group, each as wide as its name needs
	local at
	win.groups = {}
	for _, g in ipairs(SC.GROUPS) do
		local c = SC.Check(main, g[2], function() return not SC.DB().hide[g[1]] end, function(on) SC.DB().hide[g[1]] = not on or nil SC.Refresh() end)
		if at then c:SetPoint("LEFT", at.label, "RIGHT", 7, 0) else c:SetPoint("TOPLEFT", FX, -(Y + 6 * CH + 13)) end
		c.label:SetTextColor(min(1, g[3] * 0.8 + 0.37), min(1, g[4] * 0.8 + 0.37), min(1, g[5] * 0.8 + 0.37))
		at = c
		win.groups[#win.groups + 1] = c
	end
	local hello = SC.Check(main, "Tell me in chat at login", function() return SC.DB().login end, function(on) SC.DB().login = on end,
		"A line in chat after you log in: what is on today, and what begins tomorrow.")
	hello:SetPoint("TOPLEFT", SIDE - 2, -(Y + 6 * CH + 13))

	-- the day you picked
	win.day = SC.Text(main, 17, true)
	win.day:SetPoint("TOPLEFT", SIDE, -50)
	local scroll = CreateFrame("ScrollFrame", nil, main)
	scroll:SetPoint("TOPLEFT", SIDE, -76)
	scroll:SetWidth(W - SIDE - 16) scroll:SetHeight(190)
	local inner = CreateFrame("Frame", nil, scroll)
	inner:SetWidth(W - SIDE - 16) inner:SetHeight(10)
	scroll:SetScrollChild(inner)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, d)
		self:SetVerticalScroll(max(0, min(max(0, inner:GetHeight() - self:GetHeight()), (self:GetVerticalScroll() or 0) - d * 30)))
	end)
	win.scroll, win.inner = scroll, inner
	-- (Notes.lua: the button, and the page to write on, which lies over all this)
	SC.BuildNotes(main, SIDE, W - SIDE - 16)

	-- what comes next
	local head = SC.Text(main, 17, true)
	head:SetPoint("TOPLEFT", SIDE, -304)
	head:SetText("Now and next")
	win.next = {}
	for i = 1, NEXT do
		local r = CreateFrame("Button", nil, main)
		r:SetWidth(W - SIDE - 14) r:SetHeight(24)
		r:SetPoint("TOPLEFT", SIDE, -328 - (i - 1) * 24.5)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetWidth(22) r.icon:SetHeight(22)
		r.icon:SetPoint("LEFT")
		r.name = SC.Text(r, 13)
		r.name:SetPoint("TOPLEFT", 27, 0)
		r.name:SetWidth(W - SIDE - 42) r.name:SetHeight(13)
		r.when = SC.Text(r, 11)
		r.when:SetPoint("BOTTOMLEFT", 27, 0)
		r.when:SetTextColor(0.75, 0.72, 0.66)
		local hi = r:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 1, 1, 0.08)
		r:SetScript("OnClick", function(self)
			local t = SC.Now()
			if self.x and t then Go(max(t, self.x.from)) end
		end)
		r:SetScript("OnEnter", function(self) if self.x then SC.Tip(self, self.x.e[2], SC.When(self.x) .. "\n" .. self.x.e[10]) end end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		win.next[i] = r
	end

	SC.BuildDates(win.dates, W, H)
	SC.BuildCrafts(win.craft, W, H)
	-- a new day while it is open
	local since, seen = 0, nil
	win:SetScript("OnUpdate", function(_, e)
		since = since + e
		if since < 20 then return end
		since = 0
		local t = SC.Now()
		if t ~= seen then
			if picked == seen then picked = t end
			seen = t
			SC.Refresh()
		end
	end)
	win:SetScript("OnShow", function() seen = SC.Now() SC.Refresh() end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SC.Open(which)
	Create()
	if not win:IsShown() then
		local t = SC.Now()
		if t then picked = t year, month = SC.Date(t) end
		if RequestRaidInfo then RequestRaidInfo() end
	end
	win:Show()
	SC.Pages(which)
end

-- ShaggyHub's "Open", and /scal
function ShaggyCalendar_Toggle()
	if win and win:IsShown() then win:Hide() else SC.Open() end
end
