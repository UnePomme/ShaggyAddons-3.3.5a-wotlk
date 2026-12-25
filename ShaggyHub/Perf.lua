--[[
	ShaggyHub: what the addons cost (/shub speed).
	  Memory      what each addon holds now, and how much it takes up a second. Memory that is taken up and thrown away has to be
	              tidied by the game, and that can be felt as a stutter
	  Processor   the time each addon takes. The game measures it only when it is told to, from the next loading on, and is a
	              little slower for it: "Test" sees to that, and to switching it off again
	  Test        a minute of play, best in the thick of it: the frame rate, the slowest frames with what the game was
	              telling the addons just then, and all of the above. Chat says when it is finished. The interface is
	              loaded again first, so that processor time is in it. The last ten are kept, to compare and to read later
	  Login       /shub perf: which addons took longest to start this time, and which hold most memory, in chat
	  Stutters    outside a recording too, a frame that took longer than a tenth of a second is noted (time, zone, fighting or not)
	Kept in ShaggyHubDB.perf (written by the game when you reload or leave). No names of characters are kept.
]]
local H = ShaggyHub
if not H then return end
local floor, max, min = math.floor, math.max, math.min
local LONG = 60                        -- how many seconds a test takes
local KEEP, STUTTERS, SLOW, EVERY = 10, 40, 0.1, 10      -- recordings kept, stutters kept, what a stutter is (seconds), how often memory is read

local function DB()
	ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
	if type(ShaggyHubDB.perf) ~= "table" then ShaggyHubDB.perf = {} end
	local db = ShaggyHubDB.perf
	db.runs = type(db.runs) == "table" and db.runs or {}
	db.stutters = type(db.stutters) == "table" and db.stutters or {}
	return db
end
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyHub|r: " .. msg) end
-- (the game measures from the loading on: a switch set since then counts only after the next one)
local measuring = GetCVar("scriptProfile") == "1"
function H.PerfCPU() return measuring end

-- ------------------------------------------------------------------------------------------------
-- reading what the game knows
-- ------------------------------------------------------------------------------------------------
local loaded, loadedN = {}, 0          -- the addons that are loaded: { index, name }
local function Loaded()
	if loadedN ~= GetNumAddOns() or #loaded == 0 then wipe(loaded) loadedN = GetNumAddOns() end
	wipe(loaded)
	for i = 1, loadedN do if IsAddOnLoaded(i) then loaded[#loaded + 1] = { i, (GetAddOnInfo(i)) } end end
	return loaded
end

local run                              -- the recording going on
local fresh = 0                        -- (frames that are not to be counted: our own reading makes one longer)
local function ReadMemory(r)
	UpdateAddOnMemoryUsage()
	fresh = 2
	for _, a in ipairs(Loaded()) do
		local kb, name = GetAddOnMemoryUsage(a[1]) or 0, a[2]
		local m = r.mem[name]
		if not m then r.mem[name] = { first = kb, last = kb, took = 0 }
		else
			-- (what is tidied away in between makes it smaller: only what was added counts)
			if kb > m.last then m.took = m.took + kb - m.last end
			m.last = kb
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- frames and events
-- ------------------------------------------------------------------------------------------------
local quiet = GetTime() + 15           -- (loading screens, and the first moments after one, do not count)
local thisFrame, lastFrame = {}, {}    -- event -> how often
local ear = CreateFrame("Frame")
ear:SetScript("OnEvent", function(_, event)
	thisFrame[event] = (thisFrame[event] or 0) + 1
	run.events[event] = (run.events[event] or 0) + 1
end)

local function Busiest(t, n)
	local list = {}
	for e, k in pairs(t) do list[#list + 1] = { e, k } end
	table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	for i = #list, n + 1, -1 do list[i] = nil end
	return list
end

local clock = CreateFrame("Frame")
clock:RegisterEvent("PLAYER_ENTERING_WORLD")
clock:RegisterEvent("PLAYER_LEAVING_WORLD")
-- Once, as you come into the world: what each addon has cost so far. (The time is only known while the game measures it.)
local login
local function NoteLogin()
	login = { at = time(), cpu = H.PerfCPU() or nil, addons = {}, ms = 0, kb = 0 }
	UpdateAddOnMemoryUsage()
	if login.cpu then UpdateAddOnCPUUsage() end
	for _, a in ipairs(Loaded()) do
		local kb, ms = GetAddOnMemoryUsage(a[1]) or 0, login.cpu and GetAddOnCPUUsage(a[1]) or nil
		login.addons[#login.addons + 1] = { name = a[2], kb = floor(kb + 0.5), ms = ms and floor(ms * 10 + 0.5) / 10 or nil }
		login.kb, login.ms = login.kb + kb, login.ms + (ms or 0)
	end
	DB().login = login
	fresh = 2
end
local inWorld
local soon                             -- when the test starts
-- a test switched the measuring on: off again (the game goes on with it until the interface is next loaded)
local function MeasureOff()
	if DB().ours then DB().ours = nil SetCVar("scriptProfile", "0") end
end
clock:SetScript("OnEvent", function(_, event) quiet = GetTime() + 12 if event == "PLAYER_ENTERING_WORLD" then inWorld = true end end)
clock:SetScript("OnUpdate", function(_, e)
	if inWorld and not login then
		NoteLogin()
		-- a test loaded the interface again: it starts in a few seconds, when the addons have settled
		local db = DB()
		local asked = db.full
		db.full, db.reopen = nil, nil
		if asked and time() - asked < 600 and H.PerfCPU() then
			soon = GetTime() + 5
			Print(("test: it starts in 5 seconds. Play on for %d seconds; chat says when it is finished."):format(LONG))
		else
			MeasureOff()
		end
	end
	if soon and GetTime() >= soon then soon = nil H.PerfStart(LONG) end
	if fresh > 0 then
		fresh = fresh - 1
		if run then thisFrame, lastFrame = lastFrame, thisFrame wipe(thisFrame) end
		return
	end
	local now
	if e >= SLOW then
		now = GetTime()
		if now > quiet then
			local s = DB().stutters
			tinsert(s, { at = time(), ms = floor(e * 1000 + 0.5), zone = GetRealZoneText() or "?", fight = InCombatLockdown() and true or nil })
			while #s > STUTTERS do tremove(s, 1) end
		end
	end
	local r = run
	if not r then return end
	now = now or GetTime()
	if now > quiet then
		-- (how many frames took how many milliseconds: 1 to 250)
		local ms = max(1, min(250, floor(e * 1000 + 0.5)))
		r.frames[ms] = (r.frames[ms] or 0) + 1
		r.n, r.time = r.n + 1, r.time + e
		local worst = r.worst
		if #worst < 12 or e * 1000 > worst[#worst].ms then
			-- (the time told now is that of the frame before: so are the events)
			tinsert(worst, { ms = floor(e * 1000 + 0.5), at = floor(now - r.from + 0.5), fight = InCombatLockdown() and true or nil, events = Busiest(lastFrame, 3) })
			table.sort(worst, function(a, b) return a.ms > b.ms end)
			worst[13] = nil
		end
	end
	thisFrame, lastFrame = lastFrame, thisFrame
	wipe(thisFrame)
	if now >= r.next then r.next = now + EVERY ReadMemory(r) end
	if r.till and now >= r.till then H.PerfStop() end
end)

-- the frame rate that all but one frame in a hundred reach
local function OneInHundred(r)
	local left = max(1, floor(r.n / 100))
	for ms = 250, 1, -1 do
		left = left - (r.frames[ms] or 0)
		if left <= 0 then return 1000 / ms end
	end
	return 0
end

-- ------------------------------------------------------------------------------------------------
-- a recording
-- ------------------------------------------------------------------------------------------------
local win, Fill
function H.PerfStart(seconds)
	if run then return end
	soon = nil
	local now = GetTime()
	run = { from = now, till = seconds and now + seconds or nil, next = now + EVERY, mem = {}, events = {}, frames = {}, n = 0, time = 0, worst = {},
		group = max(GetNumRaidMembers(), GetNumPartyMembers() > 0 and GetNumPartyMembers() + 1 or 0), zone = GetRealZoneText() or "?" }
	if H.PerfCPU() then ResetCPUUsage() end
	run.lua = collectgarbage("count")
	ReadMemory(run)
	wipe(thisFrame) wipe(lastFrame)
	ear:RegisterAllEvents()
	Print("testing" .. (seconds and (" for " .. seconds .. " seconds.") or ". /shub speed stop ends it."))
	if Fill then Fill() end
end
function H.PerfStop()
	local r = run
	if not r then return end
	ear:UnregisterAllEvents()
	ReadMemory(r)
	local cpu = H.PerfCPU()
	if cpu then UpdateAddOnCPUUsage() end
	local long = max(0.1, GetTime() - r.from)
	run = nil
	local out = { at = time(), long = floor(long + 0.5), zone = r.zone, group = r.group, cpu = cpu or nil, fps = r.time > 0 and floor(r.n / r.time * 10 + 0.5) / 10 or 0,
		low = floor(OneInHundred(r) * 10 + 0.5) / 10, slow = 0, lua = floor(collectgarbage("count") + 0.5), addons = {}, events = {}, worst = r.worst }
	for ms, n in pairs(r.frames) do if ms >= 50 then out.slow = out.slow + n end end
	for _, a in ipairs(Loaded()) do
		local m = r.mem[a[2]]
		if m then
			out.addons[#out.addons + 1] = { name = a[2], kb = floor(m.last + 0.5), rate = floor(m.took / long * 100 + 0.5) / 100,
				ms = cpu and floor((GetAddOnCPUUsage(a[1]) or 0) / long * 100 + 0.5) / 100 or nil }
		end
	end
	for i, e in ipairs(Busiest(r.events, 20)) do out.events[i] = { e[1], floor(e[2] / long * 100 + 0.5) / 100 } end
	local runs = DB().runs
	tinsert(runs, out)
	while #runs > KEEP do tremove(runs, 1) end
	Print(("test finished. Type /shub speed to view the results. (%d seconds: %.0f frames a second, %.0f in the slowest hundredth, %d frames over 50 ms.)"):format(out.long, out.fps, out.low, out.slow))
	MeasureOff()
	if Fill then Fill() end
end
function H.PerfRunning() return run and true or false end

-- ------------------------------------------------------------------------------------------------
-- a recording in words, to copy
-- ------------------------------------------------------------------------------------------------
local function Size(kb) return kb >= 1024 and ("%.1f MB"):format(kb / 1024) or ("%.0f KB"):format(kb) end
local function Sorted(r, by)
	local list = {}
	for i, a in ipairs(r.addons) do list[i] = a end
	table.sort(list, function(a, b)
		local x, y = a[by] or 0, b[by] or 0
		if by == "name" then return a.name:lower() < b.name:lower() end
		if x ~= y then return x > y end
		return a.name < b.name
	end)
	return list
end
-- all of them together (rate and ms: nil when none of them has one)
local function Total(r)
	local t = { kb = 0 }
	for _, a in ipairs(r.addons) do
		t.kb = t.kb + (a.kb or 0)
		if a.rate then t.rate = (t.rate or 0) + a.rate end
		if a.ms then t.ms = (t.ms or 0) + a.ms end
	end
	return t
end
function H.PerfReport(r)
	local out = {}
	local function L(...) out[#out + 1] = (...):format(select(2, ...)) end
	L("ShaggyHub speed, %s, %s, %d seconds, group of %d", date("%Y-%m-%d %H:%M", r.at), r.zone, r.long, max(1, r.group or 1))
	L("frames a second: %.1f, slowest hundredth %.1f, frames over 50 ms: %d, whole interface memory %s", r.fps, r.low, r.slow, Size(r.lua))
	L("")
	L("addon; memory; taken up KB a second%s", r.cpu and "; processor ms a second" or "  (processor time was not measured)")
	for _, a in ipairs(Sorted(r, r.cpu and "ms" or "rate")) do
		if a.kb >= 1 or (a.ms or 0) > 0 then L("%s; %s; %.2f%s", a.name, Size(a.kb), a.rate, a.ms and ("; %.2f"):format(a.ms) or "") end
	end
	local t = Total(r)
	L("Total; %s; %.2f%s", Size(t.kb), t.rate or 0, t.ms and ("; %.2f"):format(t.ms) or "")
	L("") L("events a second")
	for _, e in ipairs(r.events) do L("%s; %.2f", e[1], e[2]) end
	L("") L("slowest frames")
	for _, w in ipairs(r.worst) do
		local ev = {}
		for _, e in ipairs(w.events or {}) do ev[#ev + 1] = e[1] .. " x" .. e[2] end
		L("%d ms at %d s%s; %s", w.ms, w.at, w.fight and ", fighting" or "", #ev > 0 and table.concat(ev, ", ") or "no events")
	end
	local s = DB().stutters
	if #s > 0 then
		L("") L("stutters noted (over %d ms)", SLOW * 1000)
		for i = #s, 1, -1 do L("%s; %d ms; %s%s", date("%m-%d %H:%M:%S", s[i].at), s[i].ms, s[i].zone, s[i].fight and ", fighting" or "") end
	end
	return table.concat(out, "\n")
end

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local ROWS, WIDE = 15, 640
local rows, heads, offset, by = {}, {}, 0, nil
local COLS = { { "name", "Addon", 14, 240, "LEFT" }, { "kb", "Memory", 254, 100, "RIGHT" }, { "rate", "KB a second", 360, 110, "RIGHT" }, { "ms", "ms a second", 476, 120, "RIGHT" } }

-- what is shown when nothing was recorded yet: the memory as it is now
local function Now()
	UpdateAddOnMemoryUsage()
	fresh = 2
	local cpu = H.PerfCPU()
	if cpu then UpdateAddOnCPUUsage() end
	local r = { addons = {}, now = true, cpu = cpu or nil }
	for _, a in ipairs(Loaded()) do r.addons[#r.addons + 1] = { name = a[2], kb = GetAddOnMemoryUsage(a[1]) or 0 } end
	return r
end
local live
local function Shown()
	local runs = DB().runs
	local n = #runs
	if n < 1 then
		if not live then live = Now() end
		return live, 0
	end
	return runs[n], n
end

local function Heat(v, warn, bad) if v >= bad then return 1, 0.35, 0.25 elseif v >= warn then return 1, 0.82, 0.2 end return 0.75, 0.9, 0.75 end
local function Paint()
	local r, n = Shown()
	local key = by or (r.cpu and not r.now and "ms") or (r.now and "kb") or "rate"
	local list = Sorted(r, key)
	local over = max(0, #list - ROWS)
	offset = max(0, min(offset, over))
	win.bar.busy = true
	win.bar:SetMinMaxValues(0, over)
	win.bar:SetValue(offset)
	win.bar.busy = nil
	win.bar.thumb:SetHeight(max(28, ROWS * 20 * ROWS / max(ROWS, #list)))
	if over > 0 then win.bar:Show() else win.bar:Hide() end
	for i, w in ipairs(rows) do
		local a = list[i + offset]
		if a then
			w.name:SetText(a.name)
			if a.name:find("^!?Shaggy") then w.name:SetTextColor(1, 0.82, 0) else w.name:SetTextColor(0.75, 0.75, 0.75) end
			w.kb:SetText(Size(a.kb))
			w.kb:SetTextColor(Heat(a.kb, 3072, 10240))
			w.rate:SetText(a.rate and ("%.1f"):format(a.rate) or "")
			w.rate:SetTextColor(Heat(a.rate or 0, 10, 50))
			w.ms:SetText(a.ms and ("%.1f"):format(a.ms) or "")
			w.ms:SetTextColor(Heat(a.ms or 0, 5, 20))
			w:Show()
		else
			w:Hide()
		end
	end
	local t = Total(r)
	win.total.kb:SetText(Size(t.kb))
	win.total.rate:SetText(t.rate and ("%.1f"):format(t.rate) or "")
	win.total.ms:SetText(t.ms and ("%.1f"):format(t.ms) or "")
	for k, h in pairs(heads) do if k == key then h.text:SetTextColor(1, 0.82, 0) else h.text:SetTextColor(0.7, 0.7, 0.7) end end
	if run then win.head:SetText("Testing: play on, chat says when it is finished. What is shown below is not yet of this test.")
	elseif r.now then win.head:SetText(("Memory as it is now. Press Test and play for %d seconds."):format(LONG))
	else
		win.head:SetText(("%s, %s, %d seconds, group of %d"):format(date("%d %b %H:%M", r.at), r.zone, r.long, max(1, r.group or 1)))
	end
	win.sum:SetText(r.now and "" or ("Frames a second: %.0f    Slowest hundredth: %.0f    Frames over 50 ms: %d"):format(r.fps, r.low, r.slow))
	win.foot:SetText((H.PerfCPU() and (GetCVar("scriptProfile") == "1" and "Processor time is measured (the game is a little slower)." or "Processor time is measured until your next /reload (the game is a little slower until then).") or "Processor time is not measured.")
		.. "   Stutters noted: " .. #DB().stutters)
	win.rec:SetText(run and "Stop" or "Test")
	if soon then win.rec:Disable() else win.rec:Enable() end
	if n >= 1 then win.copy:Enable() else win.copy:Disable() end
	win.clear.sure = nil
	win.clear:SetText("Clear")
	if n >= 1 or #DB().stutters > 0 then win.clear:Enable() else win.clear:Disable() end
end
Fill = function() if win and win:IsShown() then Paint() end end

local paper
local function Copy()
	local r, n = Shown()
	if n < 1 then return end
	if not paper then
		paper = CreateFrame("Frame", "ShaggyHubPerfCopy", UIParent)
		paper:SetWidth(560) paper:SetHeight(420)
		paper:SetPoint("CENTER")
		paper:SetFrameStrata("DIALOG")
		paper:EnableMouse(true)
		H.Plain("window", paper)
		tinsert(UISpecialFrames, "ShaggyHubPerfCopy")
		paper.head = paper:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		paper.head:SetPoint("TOPLEFT", 14, -12)
		paper.head:SetText("Ctrl+C copies it.")
		CreateFrame("Button", nil, paper, "UIPanelCloseButton"):SetPoint("TOPRIGHT")
		local sf = CreateFrame("ScrollFrame", "ShaggyHubPerfCopyScroll", paper, "UIPanelScrollFrameTemplate")
		sf:SetPoint("TOPLEFT", 14, -36) sf:SetPoint("BOTTOMRIGHT", -34, 14)
		sf.shaggyNoDress = true
		local eb = CreateFrame("EditBox", nil, sf)
		eb:SetMultiLine(true)
		eb:SetFontObject(ChatFontNormal)
		eb:SetWidth(500)
		eb:SetAutoFocus(false)
		eb:SetScript("OnEscapePressed", function() paper:Hide() end)
		sf:SetScrollChild(eb)
		paper.box = eb
		if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, paper) end
	end
	paper:Show()
	paper.box:SetText(H.PerfReport(r))
	paper.box:SetFocus()
	paper.box:HighlightText()
end

StaticPopupDialogs["SHAGGYHUB_CPU"] = {
	text = "The interface is loaded again, then play on for " .. LONG .. " seconds. Chat says when it is finished.\n\nStart?",
	button1 = "Start", button2 = CANCEL or "Cancel",
	OnAccept = function() DB().full, DB().ours = time(), true SetCVar("scriptProfile", "1") ReloadUI() end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function Create()
	win = CreateFrame("Frame", "ShaggyHubPerf", UIParent)
	win:SetWidth(WIDE) win:SetHeight(504)
	win:SetPoint("CENTER")
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win:Hide()
	H.Plain("window", win)
	tinsert(UISpecialFrames, "ShaggyHubPerf")
	local function Words(size, x, yy, template)
		local fs = win:CreateFontString(nil, "ARTWORK", template or "GameFontHighlightSmall")
		fs.skinSize = size
		fs:SetPoint("TOPLEFT", x, yy)
		return fs
	end
	Words(20, 16, -14, "GameFontNormalLarge"):SetText("Speed")
	CreateFrame("Button", nil, win, "UIPanelCloseButton"):SetPoint("TOPRIGHT")
	win.head = Words(13, 16, -42)
	win.sum = Words(13, 16, -60)
	for _, c in ipairs(COLS) do
		local h = CreateFrame("Button", nil, win)
		h:SetWidth(c[4]) h:SetHeight(18)
		h:SetPoint("TOPLEFT", c[3], -82)
		h.text = h:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		h.text.skinSize = 13
		h.text:SetPoint(c[5])
		h.text:SetText(c[2])
		h:SetScript("OnClick", function() by, offset = c[1], 0 Paint() end)
		h:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(c[2])
			GameTooltip:AddLine(({ name = "Click to put them in order of name.", kb = "What the addon holds. Large lists (quests, loot, creatures) are here: they cost room, not speed.",
				rate = "How much memory it takes up anew each second. What it throws away the game has to tidy up: high numbers can be felt as short stutters.",
				ms = "Of each second (1000 ms), the time this addon takes. Under 5 is nothing; at 60 frames a second a frame lasts 17 ms." })[c[1]], 1, 1, 1, true)
			GameTooltip:Show()
		end)
		h:SetScript("OnLeave", function() GameTooltip:Hide() end)
		heads[c[1]] = h
	end
	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, win)
		r:SetWidth(WIDE - 28) r:SetHeight(20)
		r:SetPoint("TOPLEFT", 14, -102 - (i - 1) * 20)
		if i % 2 == 1 then
			local b = r:CreateTexture(nil, "BACKGROUND")
			b:SetTexture(1, 1, 1, 0.04)
			b:SetAllPoints()
		end
		for _, c in ipairs(COLS) do
			local fs = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			fs.skinSize = 13
			fs:SetPoint("TOPLEFT", c[3] - 14 + (c[1] == "name" and 4 or 0), -3)
			fs:SetWidth(c[4] - 4) fs:SetJustifyH(c[5])
			r[c[1]] = fs
		end
		rows[i] = r
	end
	-- the totals, under the list: they stay when it scrolls
	local t = CreateFrame("Frame", nil, win)
	t:SetWidth(WIDE - 28) t:SetHeight(20)
	t:SetPoint("TOPLEFT", 14, -106 - ROWS * 20)
	local line = t:CreateTexture(nil, "ARTWORK")
	line:SetTexture(0.62, 0.47, 0.2, 0.9)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", 0, 1) line:SetPoint("TOPRIGHT", 0, 1)
	for _, c in ipairs(COLS) do
		local fs = t:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		fs.skinSize = 13
		fs:SetPoint("TOPLEFT", c[3] - 14 + (c[1] == "name" and 4 or 0), -4)
		fs:SetWidth(c[4] - 4) fs:SetJustifyH(c[5])
		t[c[1]] = fs
	end
	t.name:SetText("Total")
	win.total = t
	win:EnableMouseWheel(true)
	win:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3 Paint() end)
	-- the bar beside the list
	local bar = CreateFrame("Slider", nil, win)
	win.bar = bar
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(12) bar:SetHeight(ROWS * 20)
	bar:SetPoint("TOPRIGHT", -14, -102)
	local track = bar:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	track:SetTexture(0, 0, 0, 0.5)
	bar.thumb = bar:CreateTexture(nil, "ARTWORK")
	bar.thumb:SetTexture(0.62, 0.47, 0.2, 0.9)
	bar.thumb:SetWidth(12)
	bar:SetThumbTexture(bar.thumb)
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	bar:SetScript("OnValueChanged", function(self, v)
		v = floor(v + 0.5)
		if self.busy or v == offset then return end
		offset = v
		Paint()
	end)
	bar:SetScript("OnEnter", function(self) self.thumb:SetTexture(0.85, 0.66, 0.3, 1) end)
	bar:SetScript("OnLeave", function(self) self.thumb:SetTexture(0.62, 0.47, 0.2, 0.9) end)
	local function B(words, w, click, tip)
		local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
		b:SetWidth(w) b:SetHeight(22)
		b:SetText(words)
		b:SetScript("OnClick", click)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(self:GetText())
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return b
	end
	win.rec = B("Test", 100, function()
		if run then H.PerfStop()
		elseif H.PerfCPU() then H.PerfStart(LONG) win:Hide()
		else StaticPopup_Show("SHAGGYHUB_CPU") end
	end, "Loads the interface again, then measures for " .. LONG .. " seconds while you play: frame rate, slow frames, memory, and the time each addon takes. Chat says when it is finished. The game is a little slower while time is measured; that ends by itself with your next /reload. For another length, without the time of each addon: /shub speed 120.")
	win.rec:SetPoint("BOTTOMLEFT", 14, 34)
	win.copy = B("Copy", 80, Copy, "The whole recording as text: every addon, the busiest events and the slowest frames.")
	win.copy:SetPoint("LEFT", win.rec, "RIGHT", 6, 0)
	win.clear = B("Clear", 80, function(self)
		if not self.sure then self.sure = true self:SetText("Really?") return end
		local db = DB()
		db.runs, db.stutters = {}, {}
		live, offset = nil, 0
		Paint()   -- (also puts the button back)
	end, "Forgets the saved tests and the noted stutters. The list then shows the memory as it is now. It asks once more before it does.")
	win.clear:SetPoint("BOTTOMRIGHT", -14, 34)
	win.foot = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	win.foot.skinSize = 12
	win.foot:SetPoint("BOTTOMLEFT", 16, 14)
	win:SetScript("OnShow", function() live = nil Paint() end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
	H.perfWin = win
end

function H.PerfToggle()
	if not win then Create() end
	if win:IsShown() then win:Hide() else win:Show() end
end
-- /shub perf: the start of this session, in chat
function H.PerfLogin()
	if not login then Print("not yet: a moment after you are in the world.") return end
	local by = login.cpu and "ms" or "kb"
	Print(login.cpu and ("Start-up, measured this session: %.0f ms in all, %s of memory."):format(login.ms, Size(login.kb))
		or ("Memory after login: %s in all. For start-up times: Test in /shub speed, then this again."):format(Size(login.kb)))
	for i, a in ipairs(Sorted(login, by)) do
		if i > 15 then break end
		DEFAULT_CHAT_FRAME:AddMessage(("  %2d. %s: %s"):format(i, a.name, a.ms and ("%.1f ms, %s"):format(a.ms, Size(a.kb)) or Size(a.kb)))
	end
	DEFAULT_CHAT_FRAME:AddMessage("  /shub speed: recordings while you play (frame rate, slow frames, cost of each addon).")
end
function H.PerfCommand(rest)
	rest = (rest or ""):lower()
	if rest == "stop" then if run then H.PerfStop() else Print("nothing is being recorded.") end
	elseif rest == "start" or rest == "record" then if run then Print("already recording.") else H.PerfStart() end
	elseif rest == "clear" then DB().runs, DB().stutters = {}, {} Print("the recordings and the noted stutters are gone.") Fill()
	elseif tonumber(rest) then if run then Print("already recording.") else H.PerfStart(max(5, min(3600, tonumber(rest)))) end
	else H.PerfToggle() end
end
-- (left or reloaded in the middle of a recording: what there is of it is kept)
clock:RegisterEvent("PLAYER_LOGOUT")
clock:HookScript("OnEvent", function(_, event) if event == "PLAYER_LOGOUT" and run then H.PerfStop() end end)
