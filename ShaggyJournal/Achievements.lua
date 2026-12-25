--[[
	ShaggyJournal: achievements. A search through all of them (name, text, what they ask for, reward), those for the
	place you are in, those nearly done, and the ones you marked; with what is still missing. And the lines in tooltips
	of creatures and items that still count for one.
	The game is asked for all of them once, a few at a time, a little after you log in.
]]
local SJ = ShaggyJournal
local list, details, search, modeButtons = nil, nil, nil, {}
local picked
local known, byId = {}, {}
local ready = false
-- what tooltips look for: creature number, name in small letters, item number -> { { achievement, which part } }
local byCreature, byName, byItem = {}, {}, {}
local KILL, USE, LOOT, EQUIP, OWN = 0, 41, 42, 57, 36
local NAMED = { [54] = true, [28] = true, [69] = true, [68] = true, [72] = true, [110] = true }     -- (emotes, spells cast on someone, objects used, pools)

local function Put(t, key, id, part)
	if not key then return end
	t[key] = t[key] or {}
	tinsert(t[key], { id, part })
end

-- (other: one of the other side's, that only another player can have)
local function AddOne(id, category, other)
	if byId[id] then return end
	local _, name, points, done, _, _, _, text, flags, icon, reward = GetAchievementInfo(id)
	if not name then return end
	local a = { key = id, id = id, name = name, points = points or 0, text = text or "", icon = icon, reward = reward or "", category = category, other = other, search = (name .. " " .. (text or "") .. " " .. (reward or "")):lower() }
	local n = GetAchievementNumCriteria(id) or 0
	for k = 1, n do
		local what, kind, _, _, _, _, _, asset = GetAchievementCriteriaInfo(id, k)
		if what and what ~= "" and n > 1 then a.search = a.search .. " " .. what:lower() end
		if other then -- (nothing you could still do for it)
		elseif kind == KILL then
			Put(byCreature, asset, id, k)
		elseif kind == USE or kind == LOOT or kind == EQUIP or kind == OWN then
			Put(byItem, asset, id, k)
		elseif NAMED[kind] and what and n > 1 then
			Put(byName, what:lower(), id, k)
		end
	end
	known[#known + 1] = a
	byId[id] = a
end

local reader
local function Work()
	for _, cat in ipairs(GetCategoryList()) do
		for i = 1, GetCategoryNumAchievements(cat) or 0 do
			local id = GetAchievementInfo(cat, i)
			-- (of a series the game lists one: the others are found from it, both ways)
			local at, guard = id, 0
			while at and guard < 30 do AddOne(at, cat) at, guard = GetPreviousAchievement(at), guard + 1 end
			at, guard = id and GetNextAchievement(id), 0
			while at and guard < 30 do AddOne(at, cat) at, guard = GetNextAchievement(at), guard + 1 end
			coroutine.yield()
		end
	end
	for _, d in pairs(SJ.DATA.inside) do for _, id in ipairs(d) do AddOne(id, 0) end end
	ready = true
end

local worker = CreateFrame("Frame")
worker:Hide()
worker:SetScript("OnUpdate", function(self)
	-- (faster while the page is waiting for it)
	for _ = 1, self.hurry and 40 or 4 do
		if coroutine.status(reader) == "dead" then
			self:Hide()
			ready = true
			SJ.Refresh()
			return
		end
		local ok, err = coroutine.resume(reader)
		if not ok then self:Hide() ready = true geterrorhandler()(err) return end
	end
end)
local function Start(hurry)
	if not reader then reader = coroutine.create(Work) worker:Show() end
	if hurry then worker.hurry = true end
end
SJ.On("PLAYER_LOGIN", function() SJ.Later("achievements", 12, Start) end)

-- whose achievements are shown: yours, or another player's (SJ.them)
local function Theirs(id) return SJ.them and SJ.them.done[id] or nil end
local function Done(id) return (select(4, GetAchievementInfo(id))) and true or false end

-- how far along one is: 0 to 1, and in words
local function Progress(id)
	local n = GetAchievementNumCriteria(id) or 0
	if n == 0 then return Done(id) and 1 or 0, "" end
	if n == 1 then
		local _, _, ok, have, need = GetAchievementCriteriaInfo(id, 1)
		if ok then return 1, "" end
		if need and need > 1 then return math.min(1, (have or 0) / need), ("%d / %d"):format(have or 0, need) end
		return 0, ""
	end
	local got, part = 0, 0
	for k = 1, n do
		local _, _, ok, have, need = GetAchievementCriteriaInfo(id, k)
		if ok then got = got + 1 elseif need and need > 1 then part = part + math.min(1, (have or 0) / need) end
	end
	return math.min(1, (got + part) / n), ("%d / %d"):format(got, n)
end

local function Here()
	local ids = {}
	local function Take(name)
		if not name or name == "" then return end
		for _, id in ipairs(SJ.DATA.inside[name] or {}) do ids[id] = true end
		local want = name:lower()
		for _, a in ipairs(known) do if a.search:find(want, 1, true) then ids[a.id] = true end end
	end
	Take(GetRealZoneText())
	if IsInInstance() then Take((GetInstanceInfo())) end
	return ids
end

-- another player's: theirs, or (with the box ticked) all of them
local function FilterTheirs()
	local them, want, out = SJ.them, search:Want(), {}
	if them.state ~= "ready" then return out end
	if not them.added and ready then
		them.added = true
		for id in pairs(them.done) do if not byId[id] then AddOne(id, 0, true) end end
	end
	local db = SJ.DB()
	local here = db.achMode == "here" and Here()
	for _, a in ipairs(known) do
		local has = Theirs(a.id) and true or false
		a.done = Done(a.id)
		if (has or them.all and not a.other) and (want == "" or a.search:find(want, 1, true)) and not (here and not here[a.id]) and not (db.achMode == "marks" and not db.marks[a.id])
			and not (db.achMode == "near" and (not has or a.done)) then out[#out + 1] = a end
	end
	table.sort(out, function(x, y)
		local tx, ty = Theirs(x.id), Theirs(y.id)
		if (tx and 1 or 0) ~= (ty and 1 or 0) then return tx ~= nil end
		if x.name ~= y.name then return x.name < y.name end
		return x.id < y.id
	end)
	return out
end

local function Filter()
	if SJ.them then return FilterTheirs() end
	local db, want, out = SJ.DB(), search:Want(), {}
	local mode = db.achMode
	local here = mode == "here" and Here()
	for _, a in ipairs(known) do
		local ok = not a.other and (want == "" or a.search:find(want, 1, true) ~= nil)
		if ok and here then ok = here[a.id] or false end
		if ok and mode == "marks" then ok = db.marks[a.id] and true or false end
		if ok then
			a.done = Done(a.id)
			if a.done and (mode == "near" or not db.achDone) then ok = false end
		end
		if ok then
			-- (all of them at once would be asked for their progress: only where it is needed to choose or to sort)
			if mode == "near" then
				a.far, a.says = Progress(a.id)
				ok = a.far >= 0.5
			else a.far = nil end
		end
		if ok then out[#out + 1] = a end
	end
	table.sort(out, function(x, y)
		if mode == "near" and x.far ~= y.far then return x.far > y.far end
		if x.done ~= y.done then return not x.done end
		if x.name ~= y.name then return x.name < y.name end
		return x.id < y.id
	end)
	return out
end

local function OpenInGame(id)
	if not AchievementFrame then AchievementFrame_LoadUI() end
	if not AchievementFrame then return end
	if not AchievementFrame:IsShown() then AchievementFrame_ToggleAchievementFrame() end
	AchievementFrame_SelectAchievement(id)
end

local function Tracked(id)
	for _, t in ipairs({ GetTrackedAchievements() }) do if t == id then return true end end
	return false
end

local buttons = {}
local function Summary()
	local lines, told = SJ.TheirLines()
	if told then
		local them = SJ.them
		local both, only, mine = 0, 0, 0
		for _, a in ipairs(known) do
			local t, m = Theirs(a.id), Done(a.id)
			if t and m then both = both + 1 elseif t then only = only + 1 elseif m then mine = mine + 1 end
		end
		if them.points then lines[#lines + 1] = { "Points: " .. them.points .. (GetTotalAchievementPoints and "|cff8c8c8c   yours: " .. GetTotalAchievementPoints() .. "|r" or ""), size = 14, gap = 10 } end
		lines[#lines + 1] = { "Achievements: " .. them.count, size = 14 }
		if ready then lines[#lines + 1] = { ("Both of you: %d,  only them: %d,  only you: %d"):format(both, only, mine), gap = 8 }
		else lines[#lines + 1] = { "|cff8c8c8cReading the achievements ...|r", gap = 8 } end
		if them.stats[98] then lines[#lines + 1] = { "Quests completed: " .. them.stats[98] } end
	end
	details:Set(lines)
end

local function Detail(a, keep)
	if SJ.them and (not a or SJ.them.state ~= "ready") then
		Summary()
		for _, b in pairs(buttons) do b:Hide() end
		return
	end
	if not a then
		details:Set({ { ready and "Pick an achievement on the left." or "Reading the achievements ...", size = 14 } })
		for _, b in pairs(buttons) do b:Hide() end
		return
	end
	local id = a.id
	local _, name, points, done, month, day, year, text, _, _, reward = GetAchievementInfo(id)
	local lines = { { "|cffffd100" .. (name or a.name) .. "|r", size = 17 }, { (text or a.text), gap = 2 } }
	local function Add(t) lines[#lines + 1] = t end
	if SJ.them then
		local t = Theirs(id)
		Add({ SJ.them.name .. ":  " .. (t and SJ.YES .. "done" .. (t[3] and (" on 20%02d-%02d-%02d"):format(t[3], t[1] or 0, t[2] or 0) or "") .. "|r" or SJ.NO .. "not done|r"), size = 14, gap = 6 })
	end
	Add({ (SJ.them and "You:  " or "") .. (done and SJ.YES .. "Done" .. (year and (" on 20%02d-%02d-%02d"):format(year, month or 0, day or 0) or "") .. "|r" or SJ.NO .. "Not done|r") .. "|cff8c8c8c   " .. (points or 0) .. " points|r", gap = 6 })
	if reward and reward ~= "" then Add({ "|cffff8040" .. reward .. "|r" }) end
	local cat = a.category ~= 0 and GetCategoryInfo and GetCategoryInfo(a.category)
	if cat then Add({ "|cff8c8c8c" .. cat .. "|r", size = 12 }) end
	local n = GetAchievementNumCriteria(id) or 0
	local open, closed = {}, {}
	for k = 1, n do
		local what, kind, ok, have, need, _, _, asset, says = GetAchievementCriteriaInfo(id, k)
		local d = { indent = 8, size = 12 }
		local count = need and need > 1 and ("   " .. (says and says ~= "" and says or (have .. " / " .. need))) or ""
		if what == "" then what = "Progress" end
		d[1] = (ok and "|cff4dff4d" or "|cffc8c8c8") .. (what or "?") .. "|r|cff8c8c8c" .. count .. "|r"
		-- (a part that is an achievement of its own)
		if kind == 8 and asset and asset > 0 then
			d.click = function() SJ.ShowAchievement(asset) end
			d.tip, d.tipTitle = (select(8, GetAchievementInfo(asset))) or "", what or ""
		elseif (kind == USE or kind == LOOT or kind == EQUIP or kind == OWN) and asset and asset > 0 then d.item = asset end
		tinsert(ok and closed or open, d)
	end
	if #open > 0 then
		Add({ ((SJ.them and "|cffffd100You still miss (%d)|r") or "|cffffd100Still missing (%d)|r"):format(#open), size = 14, gap = 10 })
		for _, d in ipairs(open) do Add(d) end
	end
	if #closed > 0 then
		Add({ ((SJ.them and "|cffffd100You have done (%d)|r") or "|cffffd100Done (%d)|r"):format(#closed), size = 14, gap = 10 })
		for _, d in ipairs(closed) do Add(d) end
	end
	local before, after = GetPreviousAchievement(id), GetNextAchievement(id)
	if before or after then
		Add({ "|cffffd100Series|r", size = 14, gap = 10 })
		if before then Add({ "Before: " .. ((select(2, GetAchievementInfo(before))) or "?"), indent = 8, click = function() SJ.ShowAchievement(before) end }) end
		if after then Add({ "Next: " .. ((select(2, GetAchievementInfo(after))) or "?"), indent = 8, click = function() SJ.ShowAchievement(after) end }) end
	end
	details:Set(lines, keep)
	for _, b in pairs(buttons) do b:Show() end
	buttons.mark:SetText(SJ.DB().marks[id] and "Unmark" or "Mark")
	buttons.track:SetText(Tracked(id) and "Stop tracking" or "Track")
	if done then buttons.track:Hide() end
end

local doneBox, shownFor
local function Refresh(keep)
	if not ready then Start(true) end
	if shownFor ~= SJ.them then
		shownFor, picked, list.picked = SJ.them, nil, nil
		doneBox.label:SetText(SJ.them and "Also not done" or "Also done ones")
		doneBox:Sync()
		modeButtons.near.name = SJ.them and "Only them" or "Suggested"
	end
	list:Set(Filter(), keep)
	Detail(picked, keep)
	local mode = SJ.DB().achMode
	for m, b in pairs(modeButtons) do b:SetText((m == mode and "|cffffffff" or "|cffffd100") .. b.name .. "|r") end
end

function SJ.ShowAchievement(id)
	SJ.Open(4, true)
	AddOne(id, 0)
	picked = byId[id]
	if not picked then return end
	list.picked = picked
	list.Paint()
	Detail(picked)
end

local MODES = { { "all", "All", "Every achievement.", 70 }, { "here", "Here", "Those for the zone, dungeon or raid you are in.", 74 }, { "near", "Suggested", "Those at least half done, the furthest first.", 100 },
	{ "marks", "Marked", "Those you marked (right-click one, or its Mark button).", 92 } }

tinsert(SJ.tabs, { name = "Achievements", Refresh = Refresh, Build = function(page)
	local db = SJ.DB()
	search = SJ.Search(page, 180, function() Refresh() end)
	search:SetPoint("TOPLEFT", 8, 0)
	local a = SJ.Check(page, "Also done ones", function() if SJ.them then return SJ.them.all end return db.achDone end,
		function(on) if SJ.them then SJ.them.all = on else db.achDone = on end Refresh() end)
	doneBox = a
	a:SetPoint("LEFT", search, "RIGHT", 8, 0)
	-- (one after the other, 4 apart: a button made wider for its text moves the rest along)
	local before
	for _, m in ipairs(MODES) do
		local b = SJ.Button(page, m[2], m[4], function() db.achMode = m[1] Refresh() end)
		b.name = m[2]
		b:SetScript("OnEnter", function(self) SJ.Tip(self, self.name, m[1] == "near" and SJ.them and "Those they have done and you have not." or m[3]) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		if before then b:SetPoint("LEFT", before, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 0, -28) end
		before = b
		modeButtons[m[1]] = b
	end
	list = SJ.List(page, 24, function(row, e)
		list.Lay(row, e.icon)
		if SJ.them then
			local t = Theirs(e.id)
			row.text:SetText((t and "|cff4dff4d" or "|cffffffff") .. e.name .. "|r")
			row.right:SetText((db.marks[e.id] and "|cffffd100*|r " or "") .. (t and (e.done and "|cff8c8c8cyou too|r" or "|cff4dff4donly them|r") or e.done and "|cffffd100only you|r" or "|cff8c8c8cneither|r"))
			return
		end
		row.text:SetText((e.done and "|cff4dff4d" or "|cffffffff") .. e.name .. "|r")
		if not e.done and not e.far then e.far, e.says = Progress(e.id) end
		row.right:SetText((db.marks[e.id] and "|cffffd100*|r " or "") .. (e.done and "" or "|cff8c8c8c" .. (e.says or "") .. "|r"))
	end, function(e, button)
		if IsShiftKeyDown() then
			local link = GetAchievementLink(e.id)
			if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
			return
		end
		if button == "RightButton" then
			db.marks[e.id] = not db.marks[e.id] or nil
			Refresh(true)
			return
		end
		picked, list.picked = e, e
		list.Paint()
		Detail(e)
	end, function(row, e) SJ.Tip(row, e.name, e.text) end)
	list:SetPoint("TOPLEFT", 0, -56)
	list:SetWidth(SJ.LIST_W) list:SetHeight(page:GetHeight() - 56)
	list:Build()
	details = SJ.Details(page)
	details:SetPoint("TOPLEFT", SJ.LIST_W + 12, 0)
	details:SetWidth(page:GetWidth() - SJ.LIST_W - 12) details:SetHeight(page:GetHeight() - 30)
	buttons.track = SJ.Button(page, "Track", 126, function()
		if not picked then return end
		if Tracked(picked.id) then RemoveTrackedAchievement(picked.id)
		elseif #{ GetTrackedAchievements() } >= (WATCHFRAME_MAXACHIEVEMENTS or 10) then SJ.Print("the game tracks no more than " .. (WATCHFRAME_MAXACHIEVEMENTS or 10) .. " at once.")
		else AddTrackedAchievement(picked.id) end
		if WatchFrame_Update then WatchFrame_Update() end
		Detail(picked, true)
	end, "Shows it under your quests, or no longer.")
	buttons.track:SetPoint("BOTTOMRIGHT", -4, 2)
	buttons.mark = SJ.Button(page, "Mark", 100, function()
		if not picked then return end
		db.marks[picked.id] = not db.marks[picked.id] or nil
		Refresh(true)
	end, "Keeps it on the Marked list.")
	buttons.mark:SetPoint("BOTTOMLEFT", SJ.LIST_W + 16, 2)
	buttons.game = SJ.Button(page, "Game window", 130, function() if picked then OpenInGame(picked.id) end end, "Opens it in the game's own achievement window.")
	buttons.game:SetPoint("LEFT", buttons.mark, "RIGHT", 6, 0)
end })

SJ.On("ACHIEVEMENT_EARNED", function() SJ.Later("refresh", 0.5, SJ.Refresh) end)
SJ.On("ZONE_CHANGED_NEW_AREA", function() if SJ.DB().tab == 4 and SJ.DB().achMode == "here" then SJ.Later("refresh", 1, SJ.Refresh) end end)

-- ------------------------------------------------------------------------------------------------
-- tooltips
-- ------------------------------------------------------------------------------------------------
local function Lines(tip, found, seen)
	if not found then return end
	for _, f in ipairs(found) do
		local id, k = f[1], f[2]
		if not seen[id] then
			local _, name, _, done = GetAchievementInfo(id)
			local _, _, ok = GetAchievementCriteriaInfo(id, k)
			if name and not done and not ok then
				seen[id] = true
				local _, says = Progress(id)
				tip:AddLine("|cffffd100Still counts for:|r " .. name .. (says ~= "" and " |cff8c8c8c(" .. says .. ")|r" or ""), 0.3, 1, 0.3, true)
			end
		end
	end
end

local function Unit(tip)
	if not SJ.DB().tips then return end
	local _, unit = tip:GetUnit()
	if not unit or UnitIsPlayer(unit) then return end
	local guid = UnitGUID(unit) or ""
	local kind = guid:sub(3, 5)
	local seen = {}
	if kind == "F13" or kind == "F53" or kind == "F15" then Lines(tip, byCreature[tonumber(guid:sub(8, 12), 16) or 0], seen) end
	local name = UnitName(unit)
	if name then Lines(tip, byName[name:lower()], seen) end
	if next(seen) then tip:Show() end
end
local function Item(tip)
	if not SJ.DB().tips then return end
	local _, link = tip:GetItem()
	local id = link and tonumber(link:match("item:(%d+)"))
	if not id or not byItem[id] then return end
	local seen = {}
	Lines(tip, byItem[id], seen)
	if next(seen) then tip:Show() end
end
GameTooltip:HookScript("OnTooltipSetUnit", function(tip) pcall(Unit, tip) end)
GameTooltip:HookScript("OnTooltipSetItem", function(tip) pcall(Item, tip) end)
if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipSetItem", function(tip) pcall(Item, tip) end) end

-- for looking into it (and for trying it out)
function SJ.AchievementState() return ready, #known, byCreature, byName, byItem end
