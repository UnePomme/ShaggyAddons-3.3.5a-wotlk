--[[
	ShaggyJournal: another player's journal, opened with the button on the inspect window. The game tells one player
	about another: their achievements (and when), their statistics, gear, level and buffs. It never tells which mounts
	and pets they own, their standings, their quests or what is in their bags. So the first three pages show what follows
	from what is known, and say so where something cannot be known.
]]
local SJ = ShaggyJournal
local GREY, GOLD, YES, NO = "|cff8c8c8c", "|cffffd100", SJ.YES, SJ.NO
local MOUNTS, PETS, EXALTED, QUESTS = 339, 338, 377, 98        -- (the game's statistics)
local LAST = 5000                                              -- (no achievement has a higher number)

local function Number(text)
	text = text and tostring(text):gsub(",", ""):match("^%s*(%d+)")
	return text and tonumber(text) or nil
end
local function Stat(read, id)
	local ok, text = pcall(read, id)
	return ok and Number(text) or nil
end

-- ------------------------------------------------------------------------------------------------
-- asking, and keeping the answer (the player may walk away, or be let go of, a moment later)
-- ------------------------------------------------------------------------------------------------
-- The game's statistics are made for counting things. Whether it also gives the points of a reputation that way (for the
-- achievement that asks for it exalted) is tried on your own reputations first: only when they agree is it used.
local function StandingsReadable()
	local good = 0
	for _, e in ipairs((SJ.ReadReps())) do
		local first = not e.head and SJ.DATA.repach[e.name] and SJ.DATA.repach[e.name][1]
		if first and first[4] == 1 and (e.now or 0) > 0 then
			local n = Stat(GetStatistic, first[1])
			if n and n > 0 then
				if math.min(n, 42000) ~= math.min(e.now, 42000) then return false end
				good = good + 1
			end
		end
	end
	return good >= 2
end

-- The game's own window for comparing achievements hears the answer as well, and stumbles over it when it was never opened.
-- So it does not listen while the question is ours (unless it is open).
local deaf
local function Deafen()
	local f = rawget(_G, "AchievementFrameComparison")
	if f and not deaf and not f:IsVisible() then deaf = f f:UnregisterEvent("INSPECT_ACHIEVEMENT_READY") end
end
local function Hear()
	if deaf then deaf:RegisterEvent("INSPECT_ACHIEVEMENT_READY") deaf = nil end
end

local function Take(them)
	for id = 1, LAST do
		local ok, done, month, day, year = pcall(GetAchievementComparisonInfo, id)
		if ok and done then them.done[id] = { month, day, year } them.count = them.count + 1 end
	end
	local function Read(id) them.stats[id] = Stat(GetComparisonStatistic, id) end
	for _, id in ipairs({ MOUNTS, PETS, EXALTED, QUESTS }) do Read(id) end
	for _, ids in pairs(SJ.DATA.kills) do for _, id in ipairs(ids) do Read(id) end end
	them.points = GetComparisonAchievementPoints and GetComparisonAchievementPoints() or nil
	local ok, readable = pcall(StandingsReadable)
	them.readable = ok and readable or false
	if them.readable then
		for _, all in pairs(SJ.DATA.repach) do if all[1][4] == 1 then Read(all[1][1]) end end
	end
	if ClearAchievementComparisonUnit then ClearAchievementComparisonUnit() end
	them.state = "ready"
end

function SJ.OpenTheirs(unit)
	if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then return end
	if UnitIsUnit(unit, "player") then SJ.Open() return end
	local them = { name = UnitName(unit) or "?", level = UnitLevel(unit) or 0, side = UnitFactionGroup(unit) == "Horde" and "H" or "A",
		guild = (GetGuildInfo(unit)), done = {}, stats = {}, buffs = {}, count = 0, state = "asking" }
	them.className, them.class = UnitClass(unit)
	local sum, n = 0, 0
	for slot = 1, 18 do
		local link = slot ~= 4 and GetInventoryItemLink(unit, slot)
		local lvl = link and select(4, GetItemInfo(link))
		if lvl then sum, n = sum + lvl, n + 1 end
	end
	them.gear = n > 0 and sum / n or 0
	for i = 1, 40 do
		local name, _, _, _, _, _, _, _, _, _, spell = UnitBuff(unit, i)
		if not name then break end
		if spell then them.buffs[spell] = true end
	end
	SJ.them = them
	if ClearAchievementComparisonUnit then ClearAchievementComparisonUnit() end
	Deafen()
	SetAchievementComparisonUnit(unit)
	SJ.Later("theirs", 6, function()
		Hear()
		if SJ.them == them and them.state == "asking" then them.state = "silent" SJ.Refresh() end
	end)
	SJ.Open(4, true)
end

SJ.On("INSPECT_ACHIEVEMENT_READY", function()
	local them = SJ.them
	if not them or them.state == "ready" then return end
	Take(them)
	SJ.Refresh()
end)

-- the first lines of a page: who it is, and how the asking stands
function SJ.TheirLines()
	local them = SJ.them
	local lines = { { GOLD .. them.name .. "|r", size = 17 },
		{ "Level " .. (them.level > 0 and them.level or "??") .. " " .. (them.className or "") .. (them.guild and "   " .. GREY .. "<" .. them.guild .. ">|r" or "") } }
	if them.state == "asking" then lines[#lines + 1] = { GREY .. "Asking for their achievements ...|r", gap = 8 }
	elseif them.state == "silent" then lines[#lines + 1] = { NO .. "No answer. Stand closer to them and press Journal on the inspect window again.|r", gap = 8 } end
	return lines, them.state == "ready"
end

local function Achieved(lines, id, indent)
	local d = SJ.them.done[id]
	local _, name, _, mine = GetAchievementInfo(id)
	lines[#lines + 1] = { mark = d and 1 or 0, (name or "?") .. (d and d[3] and (GREY .. "   20%02d-%02d-%02d|r"):format(d[3], d[1] or 0, d[2] or 0) or "") .. (mine and GREY .. "   (you have it)|r" or ""),
		indent = indent or 8, click = function() SJ.ShowAchievement(id) end, tip = "Click: shows it on the Achievements page.", tipTitle = name or "" }
end

-- a page of theirs: a search box, a list, the details
local function Page(tab, rowH, fill, paint, detail)
	local p = { name = tab.name }
	local list, details, search, picked
	local function Detail(keep)
		local lines, ready = SJ.TheirLines()
		if picked and ready then lines = detail.one(picked) elseif ready then detail.none(lines) end
		details:Set(lines, keep)
	end
	function p.Refresh(keep)
		if p.them ~= SJ.them then p.them, picked, list.pickedKey = SJ.them, nil, nil end
		list:Set(SJ.them.state == "ready" and fill(search:Want()) or {}, keep)
		Detail(keep)
	end
	function p.Build(page)
		search = SJ.Search(page, 180, function() if SJ.them then p.Refresh() end end)
		search:SetPoint("TOPLEFT", 8, 0)
		list = SJ.List(page, rowH, function(row, e)
			list.Lay(row, not e.head and e.icon or nil, e.head and 0 or 6)
			row.bar:Hide()
			if e.head then row.text:SetText(GOLD .. e.name .. "|r") row.right:SetText("") else paint(row, e) end
		end, function(e)
			if e.head then return end
			picked, list.pickedKey = e, e.key
			list.Paint()
			Detail()
		end)
		list.id, list.search = "their " .. tab.name, search
		list:SetPoint("TOPLEFT", 0, -28)
		list:SetWidth(SJ.LIST_W) list:SetHeight(page:GetHeight() - 28)
		list:Build()
		details = SJ.Details(page)
		details:SetPoint("TOPLEFT", SJ.LIST_W + 12, 0)
		details:SetWidth(page:GetWidth() - SJ.LIST_W - 12) details:SetHeight(page:GetHeight())
	end
	tab.their = p
	return p
end

local function Join(groups)
	local out = {}
	for _, g in ipairs(groups) do
		if #g > 0 then
			out[#out + 1] = { head = true, name = g.name .. " (" .. #g .. ")" }
			for _, e in ipairs(g) do out[#out + 1] = e end
		end
	end
	return out
end
local function Both(theirs, mine)
	if theirs then return mine and GREY .. "you too|r" or YES .. "only them|r" end
	return mine and GOLD .. "only you|r" or GREY .. "neither|r"
end

-- ------------------------------------------------------------------------------------------------
-- mounts and pets
-- ------------------------------------------------------------------------------------------------
Page(SJ.tabs[1], 24, function(want)
	local them, own = SJ.them, SJ.OwnCompanions()
	local riding, sure, not_ = { name = "They ride it now" }, { name = "Theirs, going by an achievement" }, { name = "Not theirs, going by an achievement" }
	for _, c in ipairs(SJ.AllCompanions()) do
		if (want == "" or c.name:lower():find(want, 1, true)) and (c.side == "" or c.side == them.side) and (c.class == "" or c.class == them.class) then
			local e = { key = c.spell, name = c.name, icon = c.icon, c = c, mine = own[c.spell] ~= nil }
			local ids = SJ.DATA.companionach[c.spell]
			if them.buffs[c.spell] then
				e.has, e.now = true, true
				tinsert(riding, e)
			elseif ids then
				for _, id in ipairs(ids) do if them.done[id] then e.has = true end end
				tinsert(e.has and sure or not_, e)
			end
		end
	end
	for _, g in ipairs({ riding, sure, not_ }) do table.sort(g, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.key < b.key end) end
	return Join({ riding, sure, not_ })
end, function(row, e)
	row.text:SetText((e.has and "|cff4dff4d" or "|cffc8c8c8") .. e.name .. "|r")
	row.right:SetText(Both(e.has, e.mine))
end, { none = function(lines)
	local them, m, p = SJ.them, 0, 0
	for _, o in pairs(SJ.OwnCompanions()) do if o.kind == "MOUNT" then m = m + 1 else p = p + 1 end end
	lines[#lines + 1] = { "Mounts: " .. (them.stats[MOUNTS] or GREY .. "not told|r") .. GREY .. "   yours: " .. m .. "|r", size = 14, gap = 10 }
	lines[#lines + 1] = { "Pets: " .. (them.stats[PETS] or GREY .. "not told|r") .. GREY .. "   yours: " .. p .. "|r", size = 14 }
	lines[#lines + 1] = { GREY .. "The game tells how many another player has, but not which. The list holds those that an achievement gives away, and the one they sit on.|r", size = 12, gap = 10 }
end, one = function(e)
	local lines = { { GOLD .. e.name .. "|r", size = 17 }, { e.has and YES .. SJ.them.name .. " has it.|r" or NO .. SJ.them.name .. " does not have it.|r" },
		{ e.mine and YES .. "You have it.|r" or NO .. "You do not have it.|r" } }
	if e.now then lines[#lines + 1] = { GREY .. "They were riding it when you opened this.|r" } end
	local shown
	for _, id in ipairs(SJ.DATA.companionach[e.key] or {}) do
		if GetAchievementInfo(id) and (SJ.them.done[id] or not e.has) then
			if not shown then shown = true lines[#lines + 1] = { GOLD .. "What says so|r", size = 14, gap = 8 } end
			Achieved(lines, id)
		end
	end
	lines[#lines + 1] = { GOLD .. "Where it comes from|r", size = 14, gap = 8 }
	for _, l in ipairs(e.c.from) do lines[#lines + 1] = { l, indent = 8 } end
	if #e.c.from == 0 then lines[#lines + 1] = { GREY .. "Not known.|r", indent = 8 } end
	return lines
end })

-- ------------------------------------------------------------------------------------------------
-- reputations
-- ------------------------------------------------------------------------------------------------
local COLOR = { "cc2222", "ff4400", "ee6622", "ffd100", "4dff4d", "00e08c", "00d0d0", "4aa8ff" }
local ROOM = { [4] = 3000, [5] = 6000, [6] = 12000, [7] = 21000, [8] = 1000 }   -- (from one standing to the next)
local FROM = { { 42000, 8 }, { 21000, 7 }, { 9000, 6 }, { 3000, 5 }, { 0, 4 } }
local function Standing(i) return "|cff" .. COLOR[i] .. (_G["FACTION_STANDING_LABEL" .. i] or tostring(i)) .. "|r" end

-- what is known of one: at least this standing (sure: exactly), how far into it, or only that it is not exalted
local function Rep(them, all)
	local first = all[1]
	local n = them.readable and first[4] == 1 and them.stats[first[1]]
	if n then
		for _, f in ipairs(FROM) do if n >= f[1] then return { at = f[2], sure = true, into = n - f[1] } end end
	end
	local best, below
	for _, a in ipairs(all) do
		if them.done[a[1]] then best = math.max(best or 0, a[2]) elseif a[4] == 1 and a[2] == 8 then below = true end
	end
	return { at = best, sure = best == 8, below = below and best ~= 8 }
end

Page(SJ.tabs[2], 22, function(want)
	local them = SJ.them
	local mine = {}
	for _, r in ipairs((SJ.ReadReps())) do if not r.head then mine[r.name] = r.standing end end
	local high, some, low, dark = { name = "Exalted" }, { name = "On the way" }, { name = "Not exalted" }, { name = "Cannot be told" }
	for name, all in pairs(SJ.DATA.repach) do
		local fits = false
		for _, a in ipairs(all) do if a[3] == "" or a[3] == them.side then fits = true end end
		if fits and (want == "" or name:lower():find(want, 1, true)) then
			local r = Rep(them, all)
			local e = { key = name, name = name, rep = r, all = all, mine = mine[name] }
			tinsert(r.at == 8 and high or r.at and some or r.below and low or dark, e)
		end
	end
	for _, g in ipairs({ high, some, low, dark }) do
		table.sort(g, function(a, b)
			local x, y = a.rep, b.rep
			if (x.at or 0) ~= (y.at or 0) then return (x.at or 0) > (y.at or 0) end
			if (x.into or 0) ~= (y.into or 0) and x.at ~= 8 then return (x.into or 0) > (y.into or 0) end
			return a.name < b.name
		end)
	end
	return Join({ high, some, low, dark })
end, function(row, e)
	local r = e.rep
	row.text:SetText(e.name)
	-- (known to the point, or exalted: the same bar as on your own page)
	if r.at and r.sure then
		SJ.RepBar(row, r.at, r.at < 8 and (r.into or 0) or (r.into or 0) > 0 and r.into or nil, ROOM[r.at])
		return
	end
	row.right:SetText((r.at and (Standing(r.at) .. GREY .. " or more|r") or r.below and GREY .. "not exalted|r" or GREY .. "?|r"))
end, { none = function(lines)
	local them = SJ.them
	if them.stats[EXALTED] then lines[#lines + 1] = { "Exalted with " .. them.stats[EXALTED], size = 14, gap = 10 } end
	lines[#lines + 1] = { GREY .. (them.readable and "Standings come from the progress of the achievement that asks for each one exalted. Where there is none, the game does not tell."
		or "The game does not tell another player's standings. What is here follows from their achievements: who has the one for a reputation is exalted, who has not is not.") .. "|r", size = 12, gap = 10 }
end, one = function(e)
	local r = e.rep
	local lines = { { GOLD .. e.name .. "|r", size = 17 },
		{ SJ.them.name .. ": " .. (r.at and Standing(r.at) .. (r.sure and r.at < 8 and "  " .. r.into .. " points into it" or not r.sure and " or more" or "") or r.below and "not exalted" or GREY .. "cannot be told|r"), size = 14 },
		{ "You: " .. (e.mine and Standing(e.mine) or GREY .. "not met yet, or not for your side|r"), size = 14 },
		{ GOLD .. "The achievements that ask for it|r", size = 14, gap = 10 } }
	for _, a in ipairs(e.all) do
		if (a[3] == "" or a[3] == SJ.them.side) and GetAchievementInfo(a[1]) then
			Achieved(lines, a[1])
			lines[#lines + 1] = { GREY .. "asks for " .. Standing(a[2]) .. GREY .. (a[4] == 1 and "" or ", and for other things too") .. "|r", indent = 28, size = 12 }
		end
	end
	return lines
end })

-- ------------------------------------------------------------------------------------------------
-- attunements: level, gear and achievements are known. Quests, keys and items are not; but who has killed something
-- inside has been let in.
-- ------------------------------------------------------------------------------------------------
local function Been(them, d)
	local kills, done, total = 0, 0, 0
	for _, id in ipairs(SJ.DATA.kills[d.map] or {}) do kills = kills + (them.stats[id] or 0) end
	for _, id in ipairs(SJ.DATA.inside[d.full] or {}) do
		total = total + 1
		if them.done[id] then done = done + 1 end
	end
	return kills, done, total
end

-- 1 they can, 0 they cannot, nil: it cannot be told
local function May(them, d, m, been)
	if them.level > 0 and them.level < m.level then return 0 end
	if m.gear > 0 and them.gear < m.gear then return 0 end
	local dark = false
	for _, a in ipairs(m.asks) do
		if (a[3] == "" or a[3] == them.side) and a[4] == 0 then
			if a[1] == "a" then if not them.done[a[2]] then return 0 end
			elseif not (been and (m.diff == 0 or #d.modes == 1)) then dark = true end
		end
	end
	if dark then return nil end
	return 1
end

local AGE = { [3] = "Wrath of the Lich King", [2] = "The Burning Crusade", [1] = "Classic" }
Page(SJ.tabs[3], 22, function(want)
	local them = SJ.them
	local out, age = {}, nil
	for _, d in ipairs(SJ.AllDoors()) do
		if not d.pass and (want == "" or d.name:lower():find(want, 1, true)) then
			if d.age ~= age then age = d.age out[#out + 1] = { head = true, name = AGE[age] or "" } end
			local e = { key = d.key, name = d.name, d = d }
			e.kills, e.done, e.total = Been(them, d)
			e.been = e.kills > 0 or e.done > 0
			local yes, no = 0, 0
			for _, m in ipairs(d.modes) do
				local may = May(them, d, m, e.been)
				if may == 1 then yes = yes + 1 elseif may == 0 then no = no + 1 end
			end
			e.says = yes == #d.modes and YES .. "can go in|r" or yes > 0 and GOLD .. yes .. " of " .. #d.modes .. "|r" or no == #d.modes and NO .. "not yet|r" or GREY .. "?|r"
			out[#out + 1] = e
		end
	end
	return out
end, function(row, e)
	row.text:SetText((e.been and "|cff4dff4d" or "|cffffffff") .. e.name .. "|r")
	row.right:SetText((e.kills > 0 and GREY .. e.kills .. (e.kills == 1 and " kill   |r" or " kills   |r") or "") .. e.says)
end, { none = function(lines)
	lines[#lines + 1] = { ("Average item level %d"):format(SJ.them.gear), size = 14, gap = 10 }
	lines[#lines + 1] = { GREY .. "Green: they have been in there. The kills are the bosses the game counts.|r", size = 12, gap = 10 }
	lines[#lines + 1] = { GREY .. "Level, gear and achievements are known. The game does not tell another player's quests, keys and items: where a door asks for one, it says ?.|r", size = 12, gap = 4 }
end, one = function(e)
	local them, d = SJ.them, e.d
	local lines = { { GOLD .. e.name .. "|r", size = 17 }, { e.been and YES .. them.name .. " has been in there.|r" or GREY .. "Nothing says that " .. them.name .. " has been in there.|r" } }
	local function Add(t) lines[#lines + 1] = t end
	for _, m in ipairs(d.modes) do
		local mode, may = SJ.DoorMode(d.map, m.diff, #d.modes == 1), May(them, d, m, e.been)
		Add({ (mode ~= "" and GOLD .. mode .. "|r   " or "") .. (may == 1 and YES .. "can go in|r" or may == 0 and NO .. "not yet|r" or GREY .. "cannot be told|r"), size = 14, gap = 10 })
		Add({ mark = them.level >= m.level and 1 or 0, "Level " .. m.level, indent = 8 })
		if m.gear > 0 then Add({ mark = them.gear >= m.gear and 1 or 0, "Average item level " .. m.gear .. (GREY .. "   theirs: %d|r"):format(them.gear), indent = 8 }) end
		for _, a in ipairs(m.asks) do
			if a[3] == "" or a[3] == them.side then
				if a[1] == "a" then Achieved(lines, a[2]) else
					local what = a[1] == "q" and "Quest: " .. ((SJ.DATA.quests[a[2]] or {})[1] or ("number " .. a[2])) or "Item: " .. ((SJ.DATA.items[a[2]] or {})[1] or ("number " .. a[2]))
					Add({ GREY .. "?  |r" .. what .. (a[4] == 1 and GREY .. "   (only the group's leader needs it)|r" or ""), indent = 8, item = a[1] == "i" and a[2] or nil })
				end
			end
		end
	end
	local first = true
	for _, id in ipairs(SJ.DATA.kills[d.map] or {}) do
		local n = them.stats[id]
		if n and n > 0 then
			if first then first = false Add({ GOLD .. "Kills|r", size = 14, gap = 12 }) end
			Add({ n .. " x  " .. ((select(2, GetAchievementInfo(id))) or "?"), indent = 8, size = 12 })
		end
	end
	if e.total > 0 then
		Add({ GOLD .. ("Achievements there: %d of %d|r"):format(e.done, e.total), size = 14, gap = 12 })
		for want = 1, 0, -1 do
			for _, id in ipairs(SJ.DATA.inside[d.full]) do
				if (them.done[id] and 1 or 0) == want and GetAchievementInfo(id) then Achieved(lines, id) end
			end
		end
	end
	return lines
end })

-- ------------------------------------------------------------------------------------------------
-- the button on the inspect window, where the one on your own character page is
-- ------------------------------------------------------------------------------------------------
local function BuildButton()
	if SJ.theirButton or not rawget(_G, "InspectPaperDollFrame") or not rawget(_G, "InspectFrame") then return end
	local b = SJ.Button(InspectPaperDollFrame, "Journal", 64, function() SJ.OpenTheirs(InspectFrame.unit) end, "Their achievements, and what those tell of their mounts, pets, reputations and attunements.")
	b:SetHeight(20)
	b:SetPoint("TOPLEFT", InspectFrame, "TOPLEFT", 50, -405)
	b:SetFrameLevel((InspectPaperDollFrame:GetFrameLevel() or 1) + 5)
	SJ.theirButton = b
end
SJ.On("PLAYER_LOGIN", BuildButton)
SJ.On("ADDON_LOADED", function(name) if name == "Blizzard_InspectUI" then BuildButton() end end)
