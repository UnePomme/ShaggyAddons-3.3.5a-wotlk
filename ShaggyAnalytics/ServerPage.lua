-- ShaggyAnalytics: the page with the players on this server, as a chart. What it shows comes from Server.lua.
local SA = ShaggyAnalytics
if not (SA and SA.Server) then return end
local V = SA.Server
local WHITE = [[Interface\Buttons\WHITE8X8]]
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local DAY = 86400
-- button, days, in words, from the days (and not from the minutes)
local RANGES = { { "1H", 1 / 24, "Past hour" }, { "1D", 1, "Past day" }, { "1W", 7, "Past week" }, { "1M", 30, "Past month", true },
	{ "3M", 91, "Past 3 months", true }, { "1Y", 365, "Past year", true }, { "All", nil, "All time", true } }
local UP, DOWN = { 0, 0.78, 0.02 }, { 1, 0.31, 0 }
local STEP = 2                            -- the line is drawn in slices this many pixels wide

local function Number(n)
	local s = tostring(floor((n or 0) + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return s
end

-- { { t =, v =, label = }, ... } the oldest first; and how long two of them may lie apart with nothing missing between
local function Series(range)
	local d, out, now = V.Data(), {}, time()
	local from = range[2] and now - range[2] * DAY or 0
	if range[4] then
		for day, text in pairs(d.days) do
			local y, m, dd = day:match("^(%d+)-(%d+)-(%d+)$")
			local lo, hi, sum, n = V.Day(text)
			local t = y and time({ year = tonumber(y), month = tonumber(m), day = tonumber(dd), hour = 12 })
			if t and hi and t >= from - DAY / 2 then
				out[#out + 1] = { t = t, v = hi, lo = lo, label = ("%s: %s to %s, %s on average"):format(date("%b %d, %Y", t), Number(lo), Number(hi), Number(sum / n)) }
			end
		end
		table.sort(out, function(a, b) return a.t < b.t end)
		return out, DAY * 1.5
	end
	for _, line in ipairs(d.ticks) do
		local minute, v, world = line:match("^(%d+);(%d+);(%d*)$")
		local t = minute and tonumber(minute) * 60
		if t and t >= from then
			out[#out + 1] = { t = t, v = tonumber(v), label = date(range[2] < 1 and "%I:%M %p" or "%b %d, %I:%M %p", t) .. (world ~= "" and ", " .. Number(tonumber(world)) .. " in the world" or "") }
		end
	end
	return out, V.EVERY * 3
end
V.Series, V.RANGES = Series, RANGES

local function Change(from, to, words)
	local by = to - from
	local sign = by >= 0 and "+" or "-"
	local out = (by >= 0 and "|cff00c805" or "|cffff5000") .. sign .. Number(abs(by))
	if from > 0 then out = out .. (" (%s%.1f%%)"):format(sign, abs(by) / from * 100) end
	return out .. "|r  |cff999999" .. words .. "|r"
end

function SA.MakeServerPage(window)
	local p = CreateFrame("Frame", nil, window)
	p:SetPoint("TOPLEFT", 0, -28) p:SetPoint("BOTTOMRIGHT")
	p:Hide()
	local function Text(parent, size, template)
		local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
		fs.skinSize = size
		return fs
	end
	local box = CreateFrame("Frame", nil, p)
	box:SetPoint("TOPLEFT", 14, -14) box:SetPoint("BOTTOMRIGHT", -14, 44)
	box:SetBackdrop({ bgFile = WHITE, edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]], edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	box:SetBackdropColor(0, 0, 0, 0.5)
	p.big = Text(box, 30, "GameFontHighlightLarge")
	p.big:SetPoint("TOPLEFT", 16, -14)
	p.change = Text(box, 16)
	p.change:SetPoint("TOPLEFT", p.big, "BOTTOMLEFT", 0, -6)
	-- the range, and the rest of the last answer
	p.span = Text(box, 14)
	p.span:SetPoint("TOPRIGHT", -16, -16) p.span:SetJustifyH("RIGHT")
	p.now = Text(box, 14)
	p.now:SetPoint("TOPRIGHT", p.span, "BOTTOMRIGHT", 0, -5) p.now:SetJustifyH("RIGHT")
	p.empty = Text(box, 16)
	p.empty:SetPoint("CENTER") p.empty:SetWidth(620)

	local plot = CreateFrame("Frame", nil, box)
	plot:SetPoint("TOPLEFT", 16, -86) plot:SetPoint("BOTTOMRIGHT", -16, 14)
	plot:EnableMouse(true)
	p.plot, p.slices, p.dots, p.points, p.marks = plot, {}, {}, {}, {}
	p.base = Text(plot, 13)
	p.base:SetTextColor(0.6, 0.6, 0.6)
	for i = 1, 120 do
		local t = plot:CreateTexture(nil, "BACKGROUND")
		t:SetTexture(WHITE)
		t:SetVertexColor(0.6, 0.6, 0.6, 0.5)
		t:SetWidth(2) t:SetHeight(1)
		p.dots[i] = t
	end
	p.cursor = plot:CreateTexture(nil, "OVERLAY")
	p.cursor:SetTexture(WHITE)
	p.cursor:SetVertexColor(0.7, 0.7, 0.7, 0.6)
	p.cursor:SetWidth(1)
	p.dot = plot:CreateTexture(nil, "OVERLAY")
	p.dot:SetTexture(WHITE)
	p.dot:SetWidth(7) p.dot:SetHeight(7)
	p.when = Text(plot, 13)
	p.when:SetTextColor(0.7, 0.7, 0.7)
	p.note = Text(p, 13)
	p.note:SetPoint("BOTTOMRIGHT", -26, 20) p.note:SetJustifyH("RIGHT")

	local function Value(e)
		local s = p.series
		if not s or #s == 0 then return end
		local v = e and e.v or s[#s].v
		p.big:SetText(Number(v))
		p.change:SetText(Change(s[1].v, v, e and "since the start" or RANGES[p.range][3]))
	end
	local function Off()
		p.over, p.mark = nil, nil
		p.cursor:Hide() p.dot:Hide() p.when:Hide()
	end
	-- the point the mouse is nearest to
	plot:SetScript("OnUpdate", function(self)
		local pts = p.points
		if #pts == 0 or not MouseIsOver(self) then
			if p.over then Off() Value() end
			return
		end
		local x = GetCursorPosition() / self:GetEffectiveScale() - (self:GetLeft() or 0)
		if x == p.lastX and p.over then return end
		p.lastX = x
		local best
		for _, pt in ipairs(pts) do if not best or abs(pt.x - x) < abs(best.x - x) then best = pt end end
		-- (a line for an update of the server, right at the mouse)
		local mark
		for _, m in ipairs(p.marks) do if m.x and abs(m.x - x) <= 5 and (not mark or abs(m.x - x) < abs(mark.x - x)) then mark = m end end
		if p.over == best and p.mark == mark then return end
		p.over, p.mark = best, mark
		p.cursor:ClearAllPoints()
		p.cursor:SetPoint("TOP", self, "TOPLEFT", best.x, 0)
		p.cursor:SetPoint("BOTTOM", self, "BOTTOMLEFT", best.x, 0)
		p.cursor:Show()
		p.dot:ClearAllPoints()
		p.dot:SetPoint("CENTER", self, "BOTTOMLEFT", best.x, best.y)
		p.dot:Show()
		p.when:SetText(mark and "|cffffd100" .. mark.words .. "|r" or best.e.label)
		local half = (p.when:GetStringWidth() or 0) / 2
		p.when:ClearAllPoints()
		p.when:SetPoint("BOTTOM", self, "TOPLEFT", max(half, min(self:GetWidth() - half, best.x)), 4)
		p.when:Show()
		Value(best.e)
	end)

	local function Draw()
		local range = RANGES[p.range]
		local series, near = Series(range)
		p.series = series
		local d, n = V.Data(), #series
		for _, t in ipairs(p.slices) do t:Hide() end
		for _, t in ipairs(p.dots) do t:Hide() end
		for _, m in ipairs(p.marks) do m:Hide() m.x = nil end
		p.updates:SetText("Updates: " .. #d.revs)
		wipe(p.points)
		Off()
		for i, b in ipairs(p.ranges) do if i == p.range then b:Disable() else b:Enable() end end
		p.note:SetText(range[4] and "Highest number of each day." or "Asked every 5 minutes.")
		local words, now = {}, d.now
		if now.world then words[#words + 1] = Number(now.world) .. " in the world" end
		if now.queue then words[#words + 1] = Number(now.queue) .. " waiting" end
		if now.up then
			-- (days, hours and minutes are enough)
			local up = now.up:gsub("%s*%d+ second%(s%)", ""):gsub(" day%(s%)", "d"):gsub(" hour%(s%)", "h"):gsub(" minute%(s%)", "m")
			words[#words + 1] = "up " .. (up ~= "" and up or "since just now")
		end
		if now.diff then words[#words + 1] = "update " .. now.diff .. " ms" end
		p.now:SetText(table.concat(words, "   "))
		if n == 0 then
			p.big:SetText("") p.change:SetText("") p.span:SetText("") p.base:SetText("")
			p.empty:SetText(#d.ticks > 0 and "Nothing recorded in this time." or (V.missed >= 3 or V.missed > 0 and not V.answered) and
				"Asking the server. If no number comes, it does not answer addons: type .server info in the chat, and the answer is recorded here too." or "Asking the server...")
			return
		end
		p.empty:SetText("")
		local w, h = plot:GetWidth(), plot:GetHeight()
		if not w or w <= 0 then w, h = 820, 300 end
		local lo, hi, least = series[1].v, series[1].v, series[1].lo or series[1].v
		for _, e in ipairs(series) do lo, hi, least = min(lo, e.v), max(hi, e.v), min(least, e.lo or e.v) end
		p.span:SetText(("Highest %s   Lowest %s%s"):format(Number(hi), Number(least), now.most and "   Most ever " .. Number(now.most) or ""))
		if hi == lo then lo, hi = lo - 1, hi + 1 end
		local pad = (hi - lo) * 0.08
		lo, hi = lo - pad, hi + pad
		local first, last = series[1], series[n]
		local col = last.v >= first.v and UP or DOWN
		for i, e in ipairs(series) do
			p.points[i] = { x = n > 1 and (e.t - first.t) / (last.t - first.t) * w or w / 2, y = (e.v - lo) / (hi - lo) * h, e = e }
		end
		p.dot:SetVertexColor(col[1], col[2], col[3], 1)
		if n == 1 then
			p.dot:ClearAllPoints()
			p.dot:SetPoint("CENTER", plot, "BOTTOMLEFT", p.points[1].x, p.points[1].y)
			p.dot:Show()
		end
		-- the line. Where nothing was recorded between two points (you were not on), it is faint
		local at, k, x = 1, 0, 0
		local function High(x)
			while at < n - 1 and p.points[at + 1].x < x do at = at + 1 end
			local a, b = p.points[at], p.points[at + 1]
			return a.y + (b.y - a.y) * max(0, min(1, (x - a.x) / max(0.001, b.x - a.x))), b.e.t - a.e.t > near
		end
		while n > 1 and x < w do
			local y1 = High(x)
			-- (all of the points in this slice: a peak narrower than it is not lost)
			local top, low, i = y1, y1, at + 1
			while p.points[i] and p.points[i].x < x + STEP do top, low = max(top, p.points[i].y), min(low, p.points[i].y) i = i + 1 end
			local y2, gap = High(min(w, x + STEP))
			top, low = max(top, y2), min(low, y2)
			k = k + 1
			local t = p.slices[k]
			if not t then
				t = plot:CreateTexture(nil, "ARTWORK")
				t:SetTexture(WHITE)
				p.slices[k] = t
			end
			t:SetVertexColor(col[1], col[2], col[3], gap and 0.25 or 1)
			t:ClearAllPoints()
			t:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", x, low - 1)
			t:SetWidth(STEP) t:SetHeight(top - low + 2)
			t:Show()
			x = x + STEP
		end
		-- the updates of the server in this time
		k = 0
		for _, line in ipairs(d.revs) do
			local t, rev, made = V.Rev(line)
			if t and n > 1 and t >= first.t and t <= last.t then
				k = k + 1
				local m = p.marks[k]
				if not m then
					m = plot:CreateTexture(nil, "BORDER")
					m:SetTexture(WHITE)
					m:SetVertexColor(1, 0.82, 0, 0.45)
					m:SetWidth(1)
					p.marks[k] = m
				end
				m.x = (t - first.t) / (last.t - first.t) * w
				m.words = ("Updated %s: revision %s, made %s"):format(date("%b %d, %I:%M %p", t), rev, made)
				m:ClearAllPoints()
				m:SetPoint("TOP", plot, "TOPLEFT", m.x, 0) m:SetPoint("BOTTOM", plot, "BOTTOMLEFT", m.x, 0)
				m:Show()
			end
		end
		-- what it was at the start: a dotted line across
		local by = p.points[1].y
		for i, t in ipairs(p.dots) do
			t:ClearAllPoints()
			t:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", (i - 1) * w / #p.dots, by)
			t:Show()
		end
		p.base:SetText("Started at " .. Number(first.v))
		p.base:ClearAllPoints()
		if p.points[min(n, 2)].y > by and by > 18 then p.base:SetPoint("TOPLEFT", plot, "BOTTOMLEFT", 2, by - 4) else p.base:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 2, by + 4) end
		Value()
	end
	p.Draw = Draw

	p.range = ShaggyAnalyticsDB.serverRange
	if not RANGES[p.range or 0] then p.range = 2 end
	p.ranges = {}
	for i, r in ipairs(RANGES) do
		local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
		b:SetWidth(66) b:SetHeight(22)
		b:SetText(r[1])
		if i == 1 then b:SetPoint("BOTTOMLEFT", 16, 14) else b:SetPoint("LEFT", p.ranges[i - 1], "RIGHT", 4, 0) end
		b:SetScript("OnClick", function() p.range = i ShaggyAnalyticsDB.serverRange = i Draw() end)
		p.ranges[i] = b
	end
	-- the revisions, the newest first: a few when pointed at, all of them (to copy) with a click
	local function Revs(most)
		local out, revs = {}, V.Data().revs
		for i = #revs, 1, -1 do
			local t, rev, made = V.Rev(revs[i])
			if t and #out < most then out[#out + 1] = { date("%Y-%m-%d %H:%M", t), rev, made } end
		end
		return out
	end
	local up = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
	up:SetWidth(110) up:SetHeight(22)
	up:SetText("Updates: 0")
	up:SetPoint("LEFT", p.ranges[#p.ranges], "RIGHT", 14, 0)
	up:SetScript("OnClick", function()
		local out = { "Updates of " .. (GetRealmName() or "the server"), "running since; revision; made (server's time)" }
		for _, r in ipairs(Revs(10000)) do out[#out + 1] = table.concat(r, "; ") end
		SA.CopyText(table.concat(out, "\n"))
	end)
	up:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Updates of the server")
		for _, r in ipairs(Revs(10)) do GameTooltip:AddDoubleLine(r[1], r[2], 1, 1, 1, 1, 0.82, 0) end
		GameTooltip:AddLine("Since when each revision has been running, the newest first. On the chart: the yellow lines. Click for all of them, to copy.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	up:SetScript("OnLeave", function() GameTooltip:Hide() end)
	p.updates = up
	-- asks at once. Until the answer is there (or for five seconds) it cannot be pressed again
	local ask = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
	ask:SetWidth(120) ask:SetHeight(22)
	ask:SetText("Update Now")
	ask:SetPoint("TOPRIGHT", window, "TOPRIGHT", -42, -12)
	local function Ready(words)
		ask.left = nil
		ask:SetScript("OnUpdate", nil)
		ask:SetText("Update Now")
		ask:Enable()
		if words then p.note:SetText(words) end
	end
	ask:SetScript("OnClick", function(self)
		if self.left then return end
		self:Disable()
		self:SetText("Asking...")
		self.left = 5
		self:SetScript("OnUpdate", function(_, e) self.left = self.left - e if self.left <= 0 then Ready("The server did not answer.") end end)
		V.missed = 0
		V.Ask()
	end)
	p.ask = ask
	function p.Fit() if p:IsVisible() then Draw() end end
	p:SetScript("OnShow", function() V.Look(true) Draw() end)
	p:SetScript("OnHide", function() V.Look(false) Ready() end)
	V.heard[#V.heard + 1] = function() if ask.left then Ready() end if p:IsVisible() and not p.over then Draw() end end
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, p) end
	return p
end
