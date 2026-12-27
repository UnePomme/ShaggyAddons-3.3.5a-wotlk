--[[
	ShaggyMaps: the quest finder (new code by Shaggy). The "Quests" button on the map, or /smaps quests.
	  left      the zones, by continent and level (a click on a heading folds it), and how many quests each still has for you. (Quests that can be done again and again, dailies
	            and those of a holiday that is not on are not counted)
	  middle    the quests given in the zone: in your log, to take now, later (and what is missing), done. Or, with something
	            typed in the box, every quest whose name has it
	  right     the quest picked: who gives it, what it asks, what is missing, and the whole chain it is in
	Click a quest to pick it, right-click it for the arrow.
]]
local SM = ShaggyMaps
local Q, A, D = SM.Q, SM.Arrow, ShaggyMapsQuests
if not Q or not A or not D then return end
local floor, max, min = math.floor, math.max, math.min
local GREY = "|cff9c9c9c"
local win, zoneList, questList, chainList, search, info
local zone, picked, chain                     -- what is looked at
-- the headings folded (kept): heading -> true
local function Folded(k)
	local db = SM.DB()
	if type(db.finderFold) ~= "table" then db.finderFold = { done = true, never = true, season = true } end
	return db.finderFold[k]
end
local finding                                 -- (what is typed; its headings fold for themselves, and start open)
local foldedFound = {}
local function IsFolded(k) if finding then return foldedFound[k] end return Folded(k) end
local function Fold(k)
	Folded(k)
	local t = finding and foldedFound or SM.DB().finderFold
	t[k] = not t[k] or nil
end

-- ------------------------------------------------------------------------------------------------
-- which quests are given where, and how you stand with each: worked out a little at a time
-- ------------------------------------------------------------------------------------------------
local inZone                                  -- zone -> { quest ... } (never changes)
local state, left = {}, {}                    -- quest -> state;  zone -> how many are left for you
local worker, again

-- the places where a quest is given. A thing that starts one: where the thing comes from
local function Givers(q)
	local out = {}
	for _, w in ipairs(q.from) do
		if w[1] == "i" then
			for _, s in ipairs(Q.SourcesOf(w[2])) do
				if s[1] ~= "i" then
					for _, p in ipairs(Q.PlacesOf(s[1], s[2])) do out[#out + 1] = { p[1], p[2], p[3], p[4], who = Q.NameOf("i", w[2]) .. " (" .. Q.NameOf(s[1], s[2]) .. ")" } end
				end
				if #out > 0 then break end
			end
		else
			for _, p in ipairs(Q.PlacesOf(w[1], w[2])) do out[#out + 1] = { p[1], p[2], p[3], p[4], who = Q.NameOf(w[1], w[2]) } end
		end
	end
	return out
end

local steps = 0
local function Breathe() steps = steps + 1 if steps % 5 == 0 then coroutine.yield() end end
local function Work()
	if not inZone then
		local z = {}
		for id in pairs(D.quest) do
			local seen = {}
			for _, p in ipairs(Givers(Q.Get(id))) do
				if p[1] and not seen[p[1]] then
					seen[p[1]] = true
					z[p[1]] = z[p[1]] or {}
					tinsert(z[p[1]], id)
				end
			end
			Breathe()
		end
		inZone = z
	end
	local s, l = {}, {}
	for id in pairs(D.quest) do s[id] = Q.State(id) Breathe() end
	for name, list in pairs(inZone) do
		local n = 0
		for _, id in ipairs(list) do
			if s[id] ~= "done" and s[id] ~= "never" then
				local q = Q.Get(id)
				if q.how == "" and not (q.rest.H and not Q.Holiday(q.rest.H)) then n = n + 1 end
			end
		end
		l[name] = n
		Breathe()
	end
	state, left = s, l
end

-- ------------------------------------------------------------------------------------------------
-- a list with rows, the wheel and a bar
-- ------------------------------------------------------------------------------------------------
local function List(x, y, w, rows, tall, make, fill)
	local l = CreateFrame("Frame", nil, win)
	l:SetPoint("TOPLEFT", x, y)
	l:SetWidth(w) l:SetHeight(rows * tall)
	l.items, l.at, l.rows = {}, 0, {}
	local bar = CreateFrame("Slider", nil, l)
	bar:SetOrientation("VERTICAL")
	bar:SetPoint("TOPRIGHT", 0, 0) bar:SetPoint("BOTTOMRIGHT", 0, 0)
	bar:SetWidth(8)
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetTexture(0, 0, 0, 0.45)
	local thumb = bar:CreateTexture(nil, "ARTWORK")
	thumb:SetTexture(0.62, 0.47, 0.2, 0.9)
	thumb:SetWidth(8) thumb:SetHeight(36)
	bar:SetThumbTexture(thumb)
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	for i = 1, rows do
		local r = CreateFrame("Button", nil, l)
		r:SetPoint("TOPLEFT", 0, -(i - 1) * tall)
		r:SetWidth(w - 12) r:SetHeight(tall)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r.pick = r:CreateTexture(nil, "BACKGROUND")
		r.pick:SetAllPoints()
		r.pick:SetTexture(0.8, 0.6, 0.15, 0.22)
		local hi = r:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 1, 1, 0.08)
		make(r, w - 12)
		l.rows[i] = r
	end
	function l:Draw()
		local over = max(0, #self.items - rows)
		self.at = max(0, min(self.at, over))
		self.busy = true
		bar:SetMinMaxValues(0, over)
		bar:SetValue(self.at)
		self.busy = nil
		if over > 0 then bar:Show() else bar:Hide() end
		for i, r in ipairs(self.rows) do
			local item = self.items[self.at + i]
			r.item = item
			if item then fill(r, item) r:Show() else r:Hide() end
		end
	end
	function l:Set(items, keep)
		self.items = items
		if not keep then self.at = 0 end
		self:Draw()
	end
	bar:SetScript("OnValueChanged", function(_, v)
		if l.busy then return end
		l.at = floor(v + 0.5)
		l:Draw()
	end)
	l:EnableMouseWheel(true)
	l:SetScript("OnMouseWheel", function(self, d) self.at = self.at - d * 3 self:Draw() end)
	return l
end
local function Text(parent, size, justify)
	local t = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	t.skinSize = size
	t:SetJustifyH(justify or "LEFT")
	return t
end

-- ------------------------------------------------------------------------------------------------
-- the quests of the zone, or those found
-- ------------------------------------------------------------------------------------------------
local HEAD = { log = "In your log", take = "To take now", inside = "To take now: dungeons and raids", daily = "To take now: dailies and weeklies", later = "Later", season = "In another season", done = "Done", never = "Not for you" }
local ORDER = { "log", "take", "inside", "daily", "later", "season", "done", "never" }
local TICK, NO = [[Interface\Buttons\UI-CheckBox-Check]], [[Interface\Buttons\UI-GroupLoot-Pass-Up]]
local DONE, NEVER = { TICK, 0, 1, 0, 1, { r = 0.5, g = 1, b = 0.5 } }, { NO, 0, 1, 0, 1, { r = 0.6, g = 0.6, b = 0.6 } }
local function Mark(f, id)
	local s = state[id] or "later"
	local q = Q.Get(id)
	local again = q.how ~= ""
	if s == "done" then SM.Paint(f, DONE, 15)
	elseif s == "never" then SM.Paint(f, NEVER, 15)
	elseif s == "ready" then SM.Paint(f, again and Q.ICON.again or Q.ICON.hand, 15)
	elseif s == "log" then SM.Paint(f, again and Q.ICON.again or Q.ICON.hand, 15, 0.55)
	else SM.Paint(f, q.how == "r" and Q.ICON.again or again and Q.ICON.daily or Q.ICON.take, 15, s ~= "take" and 0.45 or 1) end
end

local function FillQuests(keep)
	local text = (search:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	finding = #text >= 2
	local by, n = { log = {}, take = {}, inside = {}, daily = {}, later = {}, season = {}, done = {}, never = {} }, 0
	local function Add(id)
		local s = state[id]
		if not s then return end
		local q = Q.Get(id)
		-- (hand-ins without an end: only when the settings ask for them, or by name)
		if q.how == "r" and not finding and not SM.DB().qRepeat then return end
		n = n + 1
		if s == "later" and q.rest.H and not Q.Holiday(q.rest.H) then s = "season" end
		if s == "take" then
			local t = q.rest.t
			if q.how == "d" or q.how == "w" then s = "daily" elseif t == 62 or t == 81 or t == 85 or t == 88 or t == 89 then s = "inside" end
		end
		tinsert(by[s == "ready" and "log" or s], id)
	end
	if finding then
		for id, s in pairs(D.quest) do if n < 400 and s:match("^[^|]*"):lower():find(text, 1, true) then Add(id) end end
	else
		for _, id in ipairs(inZone and inZone[zone or ""] or {}) do if state[id] ~= "never" then Add(id) end end
	end
	local items = {}
	for _, k in ipairs(ORDER) do
		local list = by[k]
		if #list > 0 then
			table.sort(list, function(a, b)
				local x, y = Q.Get(a), Q.Get(b)
				local lx, ly = max(x.level, x.min), max(y.level, y.min)
				if lx ~= ly then return lx < ly end
				if x.title ~= y.title then return x.title < y.title end
				return a < b
			end)
			items[#items + 1] = { head = k, n = #list }
			if not IsFolded(k) then for _, id in ipairs(list) do items[#items + 1] = { id = id } end end
		end
	end
	questList:Set(items, keep)
	info.where:SetText(finding and ("Quests with \"%s\""):format(text) or zone or "")
	if not Q.told then info.note:SetText("The server has not yet told which quests you have done.")
	elseif #items > 0 then info.note:SetText("")
	else info.note:SetText(worker and "One moment ..." or finding and "No quest is called that." or "Nobody gives a quest here.") end
end

-- ------------------------------------------------------------------------------------------------
-- the quest picked
-- ------------------------------------------------------------------------------------------------
-- the giver nearest to you: { zone, x, y, inside, who = }
local function Near(list)
	local land, w, n = A.Here()
	local best, far
	for _, p in ipairs(list) do
		local l, pw, pn = A.Yards(p[1], p[2], p[3])
		if l then
			local d = l == land and (pw - w) ^ 2 + (pn - n) ^ 2 or 1e12
			if not far or d < far then best, far = p, d end
		end
	end
	return best
end
local function NearGiver(q) return Near(Givers(q)) end
-- (on a line of its own, under who it is)
local function At(p) return "\n" .. GREY .. p[1] .. (p[4] and " (in " .. p[4] .. ")" or "") .. "|r" .. (" %.1f, %.1f"):format(p[2] * 100, p[3] * 100) end
local function OnMap(id)
	if Q.log[id] then win:Hide() A.ShowQuest(id) return end
	local p = NearGiver(Q.Get(id))
	if not p then SM.Print("nobody is known to give " .. Q.Get(id).title .. ".") return end
	win:Hide()
	A.ShowPlace({ p[1], p[2], p[3], Q.Get(id).title, text = p.who }, id)
end
local function ArrowTo(id)
	if Q.log[id] then A.Follow({ quest = id }) SM.Print("the arrow points to " .. Q.Get(id).title .. ".") return end
	local p = NearGiver(Q.Get(id))
	if not p then SM.Print("nobody is known to give " .. Q.Get(id).title .. ".") return end
	A.Follow({ p[1], p[2], p[3], Q.Get(id).title, text = p.who, icon = Q.ICON.take })
	SM.Print(("the arrow points to %s, %s."):format(p.who, p[1]))
end

local function Asked(q)
	local out = {}
	for _, o in ipairs(q.objs) do
		if o.n then
			local name = o.text and o.text ~= "" and o.text or Q.NameOf(o.kind, o.n)
			out[#out + 1] = (o.count or 0) > 1 and o.count .. " " .. name or name
		end
	end
	return out
end
local function Pick(id, keep)
	picked = id
	local q = id and Q.Get(id)
	if not q then
		info.title:SetText("") info.text:SetText(GREY .. "Click a quest: who gives it, what is missing, and its chain.|r")
		chainList:Set({}) info.chain:SetText("") info.map:Hide() info.arrow:Hide()
		return
	end
	info.map:Show() info.arrow:Show()
	info.title:SetText(Q.Title(id))
	local s, why = Q.State(id)
	local t = {}
	local p = NearGiver(q)
	if p then t[#t + 1] = GREY .. "From:|r " .. p.who .. At(p) end
	local to = q.to[1]
	if to then
		local at = Near(Q.PlacesOf(to[1], to[2]))
		t[#t + 1] = GREY .. "Hand in:|r " .. Q.NameOf(to[1], to[2]) .. (at and At(at) or "")
	end
	if q.min > 1 then t[#t + 1] = GREY .. "From level|r " .. q.min end
	local asked = Asked(q)
	for i = 1, min(3, #asked) do t[#t + 1] = (i == 1 and GREY .. "Asks:|r " or "          ") .. asked[i] end
	if #asked > 3 then t[#t + 1] = "          " .. GREY .. "and " .. (#asked - 3) .. " more|r" end
	if s == "done" then t[#t + 1] = "|cff55ff55Done" .. (q.how ~= "" and " for now" or "") .. "|r"
	elseif s == "ready" then t[#t + 1] = "|cff55ff55Ready to hand in|r"
	elseif s == "log" then t[#t + 1] = "|cffffd100In your log|r"
	elseif s == "take" then t[#t + 1] = "|cffffd100You can take it now|r" end
	for _, r in ipairs(why or {}) do t[#t + 1] = (s == "never" and "|cff9c9c9c" or "|cffff7050") .. r .. "|r" end
	info.text:SetText(table.concat(t, "\n"))
	-- the chain stays as it is while you pick among its quests
	local inIt = false
	for _, c in ipairs(chain or {}) do if c.id == id then inIt = true end end
	if not inIt then chain = Q.Chain(id) keep = nil end
	info.chain:SetText(#chain > 1 and ("The chain (%d)"):format(#chain) or "Not part of a chain")
	chainList:Set(#chain > 1 and chain or {}, true)
	if not keep and #chain > 1 then
		-- (the picked one in sight)
		for i, c in ipairs(chain) do if c.id == id then chainList.at = i - 4 end end
		chainList:Draw()
	end
	questList:Draw()
end

-- ------------------------------------------------------------------------------------------------
-- the zones
-- ------------------------------------------------------------------------------------------------
local CITY = { ["Stormwind City"] = true, Ironforge = true, Darnassus = true, ["The Exodar"] = true, Orgrimmar = true, ["Thunder Bluff"] = true,
	Undercity = true, ["Silvermoon City"] = true, ["Shattrath City"] = true, Dalaran = true }
-- (by the land in A.EDGE; the blood elves' and the draenei's zones are on the old continents' maps)
local LAND = { [0] = "Eastern Kingdoms", [5300] = "Eastern Kingdoms", [1] = "Kalimdor", [5301] = "Kalimdor", [530] = "Outland", [571] = "Northrend" }
local PARTS = { "Cities", "Eastern Kingdoms", "Kalimdor", "Outland", "Northrend" }
local function FillZones(keep)
	local by = {}
	for _, part in ipairs(PARTS) do by[part] = { left = 0 } end
	for name in pairs(A.EDGE) do
		local z = SM.data.zones[name]
		if inZone and inZone[name] then
			local any
			for _, id in ipairs(inZone[name]) do if state[id] ~= "never" then any = true break end end
			local part = by[CITY[name] and "Cities" or LAND[A.EDGE[name][2]] or "Eastern Kingdoms"]
			if any then part.left = part.left + (left[name] or 0) part[#part + 1] = { name = name, low = z and z[1] or 0, high = z and z[2] or 0, left = left[name] or 0 } end
		end
	end
	local items = {}
	local function ByLevel(a, b)
		if a.low ~= b.low then return a.low < b.low end
		if a.high ~= b.high then return a.high < b.high end
		return a.name < b.name
	end
	for _, name in ipairs(PARTS) do
		local part = by[name]
		if #part > 0 then
			table.sort(part, ByLevel)
			items[#items + 1] = { head = name, left = part.left }
			Folded(name)
			if not SM.DB().finderFold[name] then for _, z in ipairs(part) do items[#items + 1] = z end end
		end
	end
	zoneList:Set(items, true)
	if not keep then
		for i, z in ipairs(items) do if z.name == zone then zoneList.at = i - 10 end end
		zoneList:Draw()
	end
end

local function QuestTip(self)
	local id = self.item and self.item.id
	if not id then return end
	local t = SM.Tip()
	t:SetOwner(self, "ANCHOR_RIGHT")
	t:SetText(Q.Title(id))
	local p = NearGiver(Q.Get(id))
	if p then t:AddLine(p.who .. ", " .. p[1], 1, 1, 1) end
	local _, why = Q.State(id)
	for _, r in ipairs(why or {}) do t:AddLine(r, 1, 0.45, 0.3) end
	t:AddLine("Click: more, and its chain. Right-click: the arrow.", 0.6, 0.6, 0.6)
	t:Show()
end
local function QuestRow(r, w, chainRow)
	-- (a heading that folds is underlined)
	r.rule = r:CreateTexture(nil, "ARTWORK")
	r.rule:SetTexture(0.85, 0.65, 0.2, 0.55)
	r.rule:SetHeight(1)
	r.rule:SetPoint("BOTTOMLEFT", 2, 1) r.rule:SetPoint("BOTTOMRIGHT", -2, 1)
	r.icon = CreateFrame("Frame", nil, r)
	r.icon.tex = r.icon:CreateTexture(nil, "ARTWORK")
	r.icon.tex:SetAllPoints()
	r.icon:SetWidth(15) r.icon:SetHeight(15)
	r.icon:SetPoint("LEFT", 2, 0)
	r.text = Text(r, 13)
	r.text:SetPoint("LEFT", 20, 0)
	r.text:SetHeight(15)
	r.why = Text(r, 11, "RIGHT")
	r.why:SetPoint("RIGHT", -2, 0)
	r.why:SetHeight(14)
	r.why:SetTextColor(0.62, 0.55, 0.48)
	r:SetScript("OnClick", function(self, mouse)
		local i = self.item
		if not i then return end
		if i.head then Fold(i.head) FillQuests(true)
		elseif mouse == "RightButton" then ArrowTo(i.id)
		else Pick(i.id, chainRow) end
	end)
	r:SetScript("OnEnter", QuestTip)
	r:SetScript("OnLeave", function() SM.Tip():Hide() end)
end
local function FillRow(r, i, w)
	if i.id == picked and picked then r.pick:Show() else r.pick:Hide() end
	if i.head then
		r.icon:Hide()
		r.rule:Show()
		r.text:ClearAllPoints() r.text:SetPoint("LEFT", 2, 0)
		r.text:SetWidth(w - 10)
		r.text:SetText("|cffffd100" .. (IsFolded(i.head) and "+ " or "- ") .. HEAD[i.head] .. "|r  " .. GREY .. i.n .. "|r")
		r.why:SetText("")
		return
	end
	r.icon:Show()
	r.rule:Hide()
	Mark(r.icon, i.id)
	r.text:ClearAllPoints() r.text:SetPoint("LEFT", 20, 0)
	if i.step then
		r.text:SetWidth(w - 24)
		r.text:SetText(GREY .. i.step .. ".|r " .. ((state[i.id] == "done" or state[i.id] == "never") and GREY .. Q.Get(i.id).title .. "|r" or Q.Get(i.id).title))
		r.why:SetText("")
		return
	end
	local s, why = Q.State(i.id)
	local reason = (s == "later" or s == "never") and why and why[1]
	r.text:SetWidth(reason and w * 0.62 - 20 or w - 24)
	r.why:SetWidth(w * 0.38 - 6)
	r.text:SetText(Q.Title(i.id))
	r.why:SetText(reason or "")
end

-- ------------------------------------------------------------------------------------------------
-- (worked out while the window is open, a part in each frame, more of it when there is nothing to show yet. Closed, it costs nothing)
local clock = CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self)
	if not (win and win:IsVisible()) then self:Hide() return end
	if not worker then
		if not again or not Q.ready then self:Hide() return end
		again = nil
		worker = coroutine.create(Work)
	end
	-- (without the game's stopwatch: one step in each frame)
	local Clock = debugprofilestop or function() return 0 end
	local from, share = Clock(), next(state) and 6 or 12
	repeat
		local ok, err = coroutine.resume(worker)
		if not ok then worker = nil self:Hide() geterrorhandler()(err) return end
	until coroutine.status(worker) == "dead" or not debugprofilestop or Clock() - from > share
	if coroutine.status(worker) == "dead" then
		worker = nil
		local was = next(zoneList.items)
		FillZones(was)
		FillQuests(was)
		Pick(picked, true)
	end
end)
-- (something about your quests has changed)
function SM.FinderSoon()
	again = true
	if win and win:IsVisible() then clock:Show() end
end

local function Create()
	win = CreateFrame("Frame", "ShaggyMapsFinder", UIParent)
	win:SetWidth(880) win:SetHeight(520)
	win:SetPoint("CENTER", 0, 20)
	win:SetFrameStrata("FULLSCREEN_DIALOG")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	win:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win:Hide()
	tinsert(UISpecialFrames, "ShaggyMapsFinder")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	info = {}
	local title = Text(win, 20)
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetTextColor(1, 0.82, 0)
	title:SetText("Quests")
	info.where = Text(win, 17)
	info.where:SetPoint("TOPLEFT", 236, -16)
	info.where:SetTextColor(1, 0.82, 0)

	search = CreateFrame("EditBox", "ShaggyMapsFinderSearch", win, "InputBoxTemplate")
	search:SetWidth(180) search:SetHeight(20)
	search:SetPoint("TOPRIGHT", win, "TOPLEFT", 592, -14)
	search:SetAutoFocus(false)
	search.hint = Text(search, 12)
	search.hint:SetPoint("LEFT", 6, 0)
	search.hint:SetTextColor(0.6, 0.57, 0.5)
	search.hint:SetText("Find a quest")
	local due
	search:SetScript("OnTextChanged", function(self)
		if (self:GetText() or "") == "" then self.hint:Show() else self.hint:Hide() end
		due = 0.25
	end)
	search:SetScript("OnUpdate", function(_, e)
		if not due then return end
		due = due - e
		if due <= 0 then due = nil FillQuests() end
	end)
	search:SetScript("OnEscapePressed", function(self) if self:GetText() == "" then self:ClearFocus() else self:SetText("") end end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

	zoneList = List(14, -46, 208, 25, 18, function(r, w)
		r.name = Text(r, 13)
		r.name:SetPoint("LEFT", 4, 0)
		r.name:SetWidth(w - 70) r.name:SetHeight(15)
		r.level = Text(r, 11, "RIGHT")
		r.level:SetPoint("RIGHT", -28, 0)
		r.level:SetTextColor(0.6, 0.57, 0.5)
		r.n = Text(r, 13, "RIGHT")
		r.n:SetPoint("RIGHT", -2, 0)
		r.rule = r:CreateTexture(nil, "ARTWORK")
		r.rule:SetTexture(0.85, 0.65, 0.2, 0.55)
		r.rule:SetHeight(1)
		r.rule:SetPoint("BOTTOMLEFT", 2, 1) r.rule:SetPoint("BOTTOMRIGHT", -2, 1)
		r:SetScript("OnClick", function(self)
			local head = self.item.head
			if head then
				local f = SM.DB().finderFold
				f[head] = not f[head] or nil
				FillZones(true)
				return
			end
			zone = self.item.name
			search:SetText("") search:ClearFocus()
			zoneList:Draw()
			FillQuests()
		end)
	end, function(r, z)
		if z.head then
			r.pick:Hide() r.rule:Show()
			r.name:SetText((SM.DB().finderFold[z.head] and "+ " or "- ") .. z.head)
			r.name:SetTextColor(1, 0.82, 0)
			r.level:SetText("")
			r.n:SetText(z.left)
			r.n:SetTextColor(0.61, 0.61, 0.61)
			return
		end
		r.rule:Hide()
		if z.name == zone then r.pick:Show() else r.pick:Hide() end
		r.name:SetText(z.name)
		r.level:SetText(z.high > z.low and z.low .. "-" .. z.high or "")
		r.n:SetText(z.left)
		if z.left == 0 then r.n:SetTextColor(0.35, 0.9, 0.35) r.name:SetTextColor(0.55, 0.55, 0.55)
		else r.n:SetTextColor(1, 0.82, 0) r.name:SetTextColor(1, 1, 1) end
	end)
	questList = List(236, -46, 360, 25, 18, QuestRow, function(r, i) FillRow(r, i, 348) end)
	info.note = Text(win, 13)
	info.note:SetPoint("BOTTOMLEFT", 236, 14)
	info.note:SetWidth(350)
	info.note:SetTextColor(0.7, 0.65, 0.55)

	local head = Text(win, 17)
	head:SetPoint("TOPLEFT", 612, -16)
	head:SetTextColor(1, 0.82, 0)
	head:SetText("Info")
	info.title = Text(win, 16)
	info.title:SetPoint("TOPLEFT", 612, -46)
	info.title:SetWidth(252)
	info.text = Text(win, 13)
	info.text:SetPoint("TOPLEFT", info.title, "BOTTOMLEFT", 0, -6)
	info.text:SetWidth(252)
	info.text:SetSpacing(2)
	info.chain = Text(win, 15)
	info.chain:SetPoint("TOPLEFT", 612, -300)
	info.chain:SetTextColor(1, 0.82, 0)
	chainList = List(610, -322, 256, 8, 18, function(r, w) QuestRow(r, w, true) end, function(r, i) FillRow(r, i, 244) end)
	local function Button(text, w, x, click)
		local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
		b:SetWidth(w) b:SetHeight(22)
		b:SetPoint("BOTTOMLEFT", x, 14)
		b:SetText(text)
		b:SetScript("OnClick", click)
		return b
	end
	info.map = Button("On the map", 124, 612, function() if picked then OnMap(picked) end end)
	info.arrow = Button("Arrow", 100, 758, function() if picked then ArrowTo(picked) end end)

	local map = rawget(_G, "WorldMapFrame")
	if map then map:HookScript("OnHide", function() if win:GetParent() == map then win:Hide() end end) end
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SM.ToggleFinder()
	if not win then Create() end
	if win:IsVisible() then win:Hide() return end
	local map = rawget(_G, "WorldMapFrame")
	local over = map and map:IsShown()
	local host = over and map or UIParent
	if win:GetParent() ~= host then
		win:SetParent(host)
		win:ClearAllPoints()
		win:SetPoint("CENTER", host, "CENTER", 0, 20)
	end
	-- (over the open map; else in the layer of the other windows)
	win:SetFrameStrata(over and "FULLSCREEN_DIALOG" or "HIGH")
	-- (the zone the map shows; else the one you are in)
	local here = over and SM.MapZone() or GetRealZoneText()
	if A.EDGE[here or ""] then zone = here end
	win:Show()
	-- (this zone at once, should something have changed a moment ago)
	if next(state) then for _, id in ipairs(inZone and inZone[zone or ""] or {}) do state[id] = Q.State(id) end end
	FillZones()
	FillQuests()
	Pick(picked, true)
	-- (switched off, quests are not looked at: once, for this window)
	if not Q.ready then Q.Again(true) end
	if not next(state) then again = true end
	if again or worker then clock:Show() end
end
