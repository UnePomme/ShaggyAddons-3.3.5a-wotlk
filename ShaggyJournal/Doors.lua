--[[
	ShaggyJournal: attunements. Every dungeon and raid with what it asks at its door on this server (level, gear, quests,
	keys, achievements), what of it you have, and the quests that lead there, step by step. And the keys and passes that
	open a door inside or save a long way round.
]]
local SJ = ShaggyJournal
local list, details, search
local picked
local TBC = { [269] = true, [532] = true, [534] = true, [540] = true, [542] = true, [543] = true, [544] = true, [545] = true, [546] = true, [547] = true, [548] = true, [550] = true,
	[552] = true, [553] = true, [554] = true, [555] = true, [556] = true, [557] = true, [558] = true, [560] = true, [564] = true, [565] = true, [568] = true, [580] = true, [585] = true }
local FOUR = { [631] = true, [649] = true, [724] = true }
local TWO = { [249] = true, [533] = true, [603] = true, [615] = true, [616] = true, [624] = true }
local RAID = { [309] = true, [409] = true, [469] = true, [509] = true, [531] = true, [532] = true, [534] = true, [544] = true, [548] = true, [550] = true, [564] = true, [565] = true, [568] = true, [580] = true,
	[249] = true, [533] = true, [603] = true, [615] = true, [616] = true, [624] = true, [631] = true, [649] = true, [724] = true }

local function Mode(map, diff, alone)
	if FOUR[map] then return ({ [0] = "10 players", "25 players", "10 players, heroic", "25 players, heroic" })[diff] end
	if TWO[map] then return diff == 0 and "10 players" or "25 players" end
	if diff == 1 then return "Heroic" end
	return alone and "" or "Normal"
end

local all
local function Everything()
	if all then return all end
	all = {}
	local by = {}
	for _, d in ipairs(SJ.DATA.doors) do
		local e = by[d[2]]
		if not e then
			e = { key = "map" .. d[2], map = d[2], full = d[1], name = d[1]:gsub("^Hellfire Citadel: ", ""):gsub("^Auchindoun: ", ""):gsub("^Coilfang: ", ""):gsub("^Tempest Keep: ", ""), modes = {},
				age = TBC[d[2]] and 2 or (TWO[d[2]] or FOUR[d[2]] or d[2] >= 574) and 3 or 1 }
			by[d[2]] = e
			all[#all + 1] = e
		end
		e.modes[#e.modes + 1] = { diff = d[3], level = d[4], gear = d[5], asks = d[6] }
	end
	for _, e in ipairs(all) do table.sort(e.modes, function(a, b) return a.diff < b.diff end) end
	table.sort(all, function(a, b)
		if a.age ~= b.age then return a.age > b.age end
		local ra, rb = RAID[a.map] and 1 or 0, RAID[b.map] and 1 or 0
		if ra ~= rb then return ra > rb end
		if a.modes[1].level ~= b.modes[1].level then return a.modes[1].level > b.modes[1].level end
		return a.name < b.name
	end)
	for i, k in ipairs(SJ.DATA.keys) do all[#all + 1] = { key = "key" .. i, name = k[1], pass = k, age = 0 } end
	return all
end

SJ.AllDoors, SJ.DoorMode = Everything, Mode        -- (for the page about another player)

-- the average item level of what you wear (the way the server counts it: shirt and tabard left out)
local function Gear()
	local sum, n = 0, 0
	for slot = 1, 18 do
		if slot ~= 4 then
			local link = GetInventoryItemLink("player", slot)
			local lvl = link and select(4, GetItemInfo(link))
			if lvl then sum, n = sum + lvl, n + 1 end
		end
	end
	return n > 0 and sum / n or 0
end

local function Meets(ask)
	local kind, id = ask[1], ask[2]
	if kind == "q" then return SJ.done[id] and true or false
	elseif kind == "i" then return (GetItemCount(id, true) or 0) > 0
	else return (select(4, GetAchievementInfo(id))) and true or false end
end

local function Ready(mode, side, gear)
	if UnitLevel("player") < mode.level then return false end
	if mode.gear > 0 and gear < mode.gear then return false end
	for _, a in ipairs(mode.asks) do
		if (a[3] == "" or a[3] == side) and a[4] == 0 and not Meets(a) then return false end
	end
	return true
end

local function PassReady(k)
	if k[2] == "q" then return SJ.done[k[3]] and true or false end
	if (GetItemCount(k[3], true) or 0) > 0 then return true end
	if HasKey and HasKey() and GetContainerNumSlots(KEYRING_CONTAINER or -2) then
		for s = 1, GetContainerNumSlots(KEYRING_CONTAINER or -2) or 0 do
			if GetContainerItemID and GetContainerItemID(KEYRING_CONTAINER or -2, s) == k[3] then return true end
		end
	end
	return false
end

-- what this character may enter is noted, so your other characters can see it
function SJ.NoteDoors()
	local db, side, gear = SJ.DB(), SJ.Side(), Gear()
	local realm = GetRealmName() or "?"
	db.chars[realm] = db.chars[realm] or {}
	local me = {}
	for _, e in ipairs(Everything()) do
		if e.pass then me[e.key] = PassReady(e.pass) or nil else
			local bits = ""
			for _, m in ipairs(e.modes) do bits = bits .. (Ready(m, side, gear) and "1" or "0") end
			me[e.key] = bits
		end
	end
	me.class = SJ.Class()
	db.chars[realm][UnitName("player")] = me
end

local function Detail(e, keep)
	if not e then details:Set({ { "Pick a dungeon, a raid or a key on the left.", size = 14 } }) return end
	local lines = { { "|cffffd100" .. e.name .. "|r", size = 17 } }
	local function Add(t) lines[#lines + 1] = t end
	local side, gear, level, log = SJ.Side(), Gear(), UnitLevel("player"), SJ.QuestLog()

	local function Chain(q, indent)
		local chain = SJ.DATA.chains[q .. side]
		if not chain or (#chain < 2 and SJ.done[q]) then return end
		for i, id in ipairs(chain) do
			local d = SJ.DATA.quests[id]
			if d then
				local done, at = SJ.done[id], log[id]
				Add({ (done and "|cff4dff4d" or at and "|cffffd100" or "|cffc8c8c8") .. i .. ". " .. d[1] .. "|r" .. (done and "" or at == "ready" and " |cff4dff4d(ready to hand in)|r" or at and " |cffffd100(in your log)|r" or "")
					.. (not done and d[2] > level and SJ.NO .. "  level " .. d[2] .. "|r" or "") .. (not done and d[3] ~= "" and "|cff8c8c8c   " .. d[3] .. (d[4] ~= "" and ", " .. d[4] or "") .. "|r" or ""),
					indent = indent, size = 12 })
			end
		end
	end
	local function Item(id, indent)
		local d = SJ.DATA.items[id]
		if not d then return end
		for _, l in ipairs(d[2]) do Add({ "|cff8c8c8c" .. l .. "|r", indent = indent, size = 12 }) end
		for _, q in ipairs(d[3]) do Chain(q, indent) end
	end

	if e.pass then
		local k = e.pass
		local ok = PassReady(k)
		Add({ k[4], gap = 4 })
		local name = k[2] == "i" and ((SJ.DATA.items[k[3]] or {})[1] or "?") or ((SJ.DATA.quests[k[3]] or {})[1] or "?")
		Add({ mark = (ok) and 1 or 0, (k[2] == "i" and "Key: " or "Quest: ") .. name, gap = 8, item = k[2] == "i" and k[3] or nil, size = 14 })
		if k[2] == "i" then Item(k[3], 20) else Chain(k[3], 20) end
	else
		for _, m in ipairs(e.modes) do
			local mode = Mode(e.map, m.diff, #e.modes == 1)
			local ok = Ready(m, side, gear)
			Add({ (mode ~= "" and "|cffffd100" .. mode .. "|r   " or "") .. (ok and SJ.YES .. "you can go in|r" or SJ.NO .. "not yet|r"), size = 14, gap = 10 })
			Add({ mark = (level >= m.level) and 1 or 0, "Level " .. m.level, indent = 8 })
			if m.gear > 0 then Add({ mark = (gear >= m.gear) and 1 or 0, "Average item level " .. m.gear .. ("|cff8c8c8c   yours: %d|r"):format(gear), indent = 8 }) end
			for _, a in ipairs(m.asks) do
				if a[3] == "" or a[3] == side then
					local has = Meets(a)
					local who = a[4] == 1 and "|cff8c8c8c   (only the group's leader needs it)|r" or ""
					if a[1] == "q" then
						Add({ mark = (has) and 1 or 0, "Quest: " .. ((SJ.DATA.quests[a[2]] or {})[1] or ("number " .. a[2])) .. who, indent = 8 })
						if not has then Chain(a[2], 28) end
					elseif a[1] == "i" then
						Add({ mark = (has) and 1 or 0, "Item: " .. ((SJ.DATA.items[a[2]] or {})[1] or ("number " .. a[2])) .. who, indent = 8, item = a[2] })
						if not has then Item(a[2], 28) end
					else
						Add({ mark = (has) and 1 or 0, "Achievement: " .. ((select(2, GetAchievementInfo(a[2]))) or "?") .. who, indent = 8, click = function() SJ.ShowAchievement(a[2]) end, tip = "Click: shows it on the Achievements page.", tipTitle = "Achievement" })
					end
				end
			end
		end
	end

	-- your other characters on this realm
	local others = {}
	for name, c in pairs(SJ.DB().chars[GetRealmName() or "?"] or {}) do
		if name ~= UnitName("player") and type(c) == "table" then
			local has = c[e.key]
			local text
			if e.pass then text = has and SJ.YES .. "has it|r" or "|cff8c8c8cdoes not have it|r"
			elseif type(has) == "string" then
				local open = {}
				for i, m in ipairs(e.modes) do if has:sub(i, i) == "1" then open[#open + 1] = Mode(e.map, m.diff, #e.modes == 1) end end
				text = #open == 0 and "|cff8c8c8cnot yet|r" or SJ.YES .. (#e.modes == 1 and "can go in" or table.concat(open, "; ")) .. "|r"
			end
			if text then others[#others + 1] = { name, text } end
		end
	end
	if #others > 0 then
		table.sort(others, function(a, b) return a[1] < b[1] end)
		Add({ "|cffffd100Your other characters|r", size = 14, gap = 12 })
		for _, o in ipairs(others) do Add({ o[1] .. ":  " .. o[2], indent = 8 }) end
	end
	details:Set(lines, keep)
end

local AGE = { [3] = "Wrath of the Lich King", [2] = "The Burning Crusade", [1] = "Classic", [0] = "Keys and passes" }
local function Refresh(keep)
	local want, db, side, gear = search:Want(), SJ.DB(), SJ.Side(), Gear()
	local out, age = {}, nil
	for _, e in ipairs(Everything()) do
		local open, some = 0, 0
		if e.pass then
			some, open = 1, PassReady(e.pass) and 1 or 0
		else
			for _, m in ipairs(e.modes) do some = some + 1 if Ready(m, side, gear) then open = open + 1 end end
		end
		e.open, e.some = open, some
		if (want == "" or e.name:lower():find(want, 1, true)) and not (db.doorsOpen and open == some) then
			if e.age ~= age then age = e.age out[#out + 1] = { head = true, name = AGE[age] } end
			out[#out + 1] = e
		end
	end
	list:Set(out, keep)
	Detail(picked, keep)
	if SJ.doneKnown then SJ.NoteDoors() end
end

tinsert(SJ.tabs, { name = "Attunements", Refresh = Refresh, Build = function(page)
	local db = SJ.DB()
	search = SJ.Search(page, 150, function() Refresh() end)
	search:SetPoint("TOPLEFT", 8, 0)
	local a = SJ.Check(page, "Only what is still closed", function() return db.doorsOpen end, function(on) db.doorsOpen = on Refresh() end, "Leaves out what you can already enter in every way.")
	a:SetPoint("LEFT", search, "RIGHT", 8, 0)
	list = SJ.List(page, 21, function(row, e)
		list.Lay(row, nil, e.head and 0 or 8)
		if e.head then row.text:SetText("|cffffd100" .. e.name .. "|r") row.right:SetText("") return end
		row.text:SetText(e.name)
		if e.pass then row.right:SetText(e.open == 1 and SJ.YES .. "have it|r" or "|cff8c8c8cmissing|r")
		elseif e.open == e.some then row.right:SetText(SJ.YES .. "open|r")
		elseif e.open == 0 then row.right:SetText(SJ.NO .. "closed|r")
		else row.right:SetText(("|cffffd100%d of %d|r"):format(e.open, e.some)) end
	end, function(e)
		if e.head then return end
		picked, list.picked = e, e
		list.Paint()
		Detail(e)
	end)
	list.id, list.search = "att", search
	list:SetPoint("TOPLEFT", 0, -28)
	list:SetWidth(SJ.LIST_W) list:SetHeight(page:GetHeight() - 28)
	list:Build()
	details = SJ.Details(page)
	details:SetPoint("TOPLEFT", SJ.LIST_W + 12, 0)
	details:SetWidth(page:GetWidth() - SJ.LIST_W - 12) details:SetHeight(page:GetHeight())
end })
