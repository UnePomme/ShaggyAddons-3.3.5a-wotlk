--[[
	ShaggyJournal: reputations. On the left all of yours as the game groups them, on the right what is missing to the
	next standing and what raises it: hand-ins and daily quests, kills, quests not done yet; and what is sold for it.
]]
local SJ = ShaggyJournal
local list, details, search
local picked
local COLOR = { "cc2222", "ff4400", "ee6622", "ffd100", "4dff4d", "00e08c", "00d0d0", "4aa8ff" }
local RGB = { { .8, .13, .13 }, { .8, .25, .1 }, { .75, .4, .15 }, { .6, .5, .1 }, { .1, .5, .1 }, { .05, .48, .3 }, { .05, .45, .45 }, { .15, .35, .65 } }
local function Standing(i) return _G["FACTION_STANDING_LABEL" .. i] or ({ "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" })[i] end
-- how much there is from one standing to the next
local ROOM = { 36000, 3000, 3000, 3000, 6000, 12000, 21000, 999 }

-- everything the game's own list holds, folded parts too (they are folded again afterwards)
local reading = false
local function Read()
	reading = true
	local folded = {}
	local i = 1
	while i <= GetNumFactions() do
		local name, _, _, _, _, _, _, _, header, collapsed = GetFactionInfo(i)
		if header and collapsed then
			folded[name] = true
			ExpandFactionHeader(i)
		end
		i = i + 1
	end
	local out, met = {}, {}
	for k = 1, GetNumFactions() do
		local name, about, standing, low, high, now, war, _, header, _, has, watched = GetFactionInfo(k)
		if name then
			if header and not has then
				out[#out + 1] = { head = true, name = name }
			else
				out[#out + 1] = { key = name, name = name, about = about, standing = standing, low = low, high = high, now = now, war = war, watched = watched, index = k }
				met[name] = true
			end
		end
	end
	for k = GetNumFactions(), 1, -1 do
		local name, _, _, _, _, _, _, _, header, collapsed = GetFactionInfo(k)
		if header and not collapsed and folded[name] then CollapseFactionHeader(k) end
	end
	reading = false
	return out, met
end
SJ.ReadReps = Read

local function Filter()
	local want, db = search:Want(), SJ.DB()
	local read, met = Read()
	local out, head = {}, nil
	for _, e in ipairs(read) do
		if e.head then head = e
		elseif (want == "" or e.name:lower():find(want, 1, true)) and not (db.repOpen and e.standing == 8) then
			if head then out[#out + 1] = head head = nil end
			out[#out + 1] = e
		end
		if picked and e.key == picked.key then picked = e end
	end
	if db.repAll or (want ~= "" and #out < 6) then
		local more = {}
		for name in pairs(SJ.DATA.rep) do
			if not met[name] and (want == "" or name:lower():find(want, 1, true)) then more[#more + 1] = { key = name, name = name, unmet = true } end
		end
		table.sort(more, function(a, b) return a.name < b.name end)
		if #more > 0 then out[#out + 1] = { head = true, name = "Not met yet" } end
		for _, e in ipairs(more) do out[#out + 1] = e end
	end
	return out
end

local function Mine(n)          -- (humans get a tenth more)
	if select(2, UnitRace("player")) == "Human" then return math.floor(n * 1.1 + 0.001) end
	return n
end
local function Comma(n)
	local s = tostring(math.floor(n + 0.5))
	while true do
		local k
		s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		if k == 0 then return s end
	end
end

local parsed = {}
local function Quests(name)
	if parsed[name] then return parsed[name] end
	local out = {}
	local d = SJ.DATA.rep[name]
	for line in ((d and d.quests) or ""):gmatch("[^\n]+") do
		local id, title, rep, kind, side, min, zone, event, need = line:match("^(%d+);([^;]*);(%d+);(%a*);(%a*);(%d+);([^;]*);([^;]*);(.*)$")
		if id then
			local q = { id = tonumber(id), name = title, rep = tonumber(rep), kind = kind, side = side, min = tonumber(min), zone = zone, event = event }
			if need ~= "" then
				q.need = {}
				for i, n in need:gmatch("(%d+)x(%d+)") do q.need[#q.need + 1] = { tonumber(i), tonumber(n) } end
			end
			out[#out + 1] = q
		end
	end
	parsed[name] = out
	return out
end

-- reputation won by wearing a tabard in Northrend's dungeons
local TABARD = { ["Argent Crusade"] = true, ["Kirin Tor"] = true, ["Knights of the Ebon Blade"] = true, ["The Wyrmrest Accord"] = true, ["Wyrmrest Accord"] = true,
	["Alliance Vanguard"] = true, ["Horde Expedition"] = true }

local function Detail(e, keep)
	if not e then details:Set({ { "Pick a reputation on the left.", size = 14 } }) return end
	local d = SJ.DATA.rep[e.name]
	local lines = { { "|cffffd100" .. e.name .. "|r", size = 17 } }
	local function Add(t) lines[#lines + 1] = t end
	local left
	if e.unmet then
		Add({ "|cff8c8c8cYou have not met them yet.|r" })
	else
		Add({ "|cff" .. COLOR[e.standing] .. Standing(e.standing) .. "|r  " .. Comma(e.now - e.low) .. " / " .. Comma(e.high - e.low) })
		if e.standing < 8 then
			left = e.high - e.now
			local exalted = left
			for s = e.standing + 1, 7 do exalted = exalted + ROOM[s] end
			Add({ Comma(left) .. " to " .. Standing(e.standing + 1) .. (exalted > left and "|cff8c8c8c,  " .. Comma(exalted) .. " to " .. Standing(8) .. "|r" or "") })
		end
	end
	if e.about and e.about ~= "" then Add({ "|cff8c8c8c" .. e.about .. "|r", gap = 4, size = 12 }) end
	if not d then
		Add({ "|cff8c8c8cNothing is known that raises it.|r", gap = 10 })
		details:Set(lines, keep)
		return
	end

	local side, level, log = SJ.Side(), UnitLevel("player"), SJ.QuestLog()
	local again, daily, once, done, doneRep, higher = {}, {}, {}, 0, 0, 0
	local onceRep = 0
	for _, q in ipairs(Quests(e.name)) do
		if q.side == "" or q.side == side then
			if q.kind == "r" then again[#again + 1] = q
			elseif q.kind == "d" or q.kind == "w" then daily[#daily + 1] = q
			elseif SJ.done[q.id] then done, doneRep = done + 1, doneRep + q.rep
			else once[#once + 1] = q onceRep = onceRep + q.rep end
		end
	end
	local function Times(rep)
		if not left then return "" end
		return "|cff8c8c8c   x " .. Comma(math.ceil(left / Mine(rep))) .. "|r"
	end
	local function Event(q) return q.event ~= "" and "|cffff8040  (" .. q.event .. ")|r" or "" end
	local function Where(q) return q.zone ~= "" and "|cff8c8c8c  " .. q.zone .. "|r" or "" end

	if TABARD[e.name] then
		Add({ "|cffffd100Tabard|r", size = 14, gap = 10 })
		Add({ "Wear their tabard in Northrend dungeons that are level 80 for you (heroic, or the last few): every kill in there counts for them.", indent = 8 })
	end
	if #again > 0 then
		table.sort(again, function(a, b) return a.rep > b.rep end)
		Add({ "|cffffd100Hand in, again and again|r", size = 14, gap = 10 })
		for i, q in ipairs(again) do
			if i > 25 then Add({ "|cff8c8c8cand " .. (#again - 25) .. " more|r", indent = 8 }) break end
			local text, first = "+" .. Mine(q.rep) .. "  " .. q.name .. Times(q.rep) .. Where(q) .. Event(q), nil
			if q.need then
				local bits = {}
				for _, n in ipairs(q.need) do
					local have = GetItemCount(n[1], true) or 0
					bits[#bits + 1] = (have >= n[2] and SJ.YES or "|cffc8c8c8") .. n[2] .. " x|r " .. SJ.ItemName(n[1]) .. " |cff8c8c8c(you have " .. have .. ")|r"
					first = first or n[1]
				end
				Add({ text, indent = 8 })
				Add({ table.concat(bits, ", "), indent = 24, size = 12, item = first })
			else Add({ text, indent = 8 }) end
		end
	end
	if #daily > 0 then
		table.sort(daily, function(a, b) if a.rep ~= b.rep then return a.rep > b.rep end return a.name < b.name end)
		local sum = 0
		for _, q in ipairs(daily) do sum = sum + q.rep end
		Add({ "|cffffd100Daily and weekly quests|r", size = 14, gap = 10 })
		for _, q in ipairs(daily) do
			Add({ "+" .. Mine(q.rep) .. "  " .. q.name .. (q.kind == "w" and " (weekly)" or "") .. (q.min > level and SJ.NO .. "  level " .. q.min .. "|r" or "") .. Where(q) .. Event(q), indent = 8 })
		end
	end
	if d.kills then
		Add({ "|cffffd100Kills|r", size = 14, gap = 10 })
		for _, k in ipairs(d.kills) do
			-- ({ place, reputation, the standing it stops at, who })
			local over = k[3] and e.standing and e.standing > k[3] + 1
			Add({ (over and "|cff666666" or "") .. "+" .. Mine(k[2]) .. "  " .. k[1] .. (over and "" or Times(k[2])) .. (k[3] and "|cff8c8c8c   to the end of " .. Standing(k[3] + 1) .. "|r" or "") .. (over and "|r" or ""), indent = 8,
				tip = k[4], tipTitle = k[1] ~= "" and k[1] or "Creatures" })
			Add({ (over and "|cff666666" or "|cff8c8c8c") .. k[4] .. "|r", indent = 24, size = 11 })
		end
	end
	if #once > 0 or done > 0 then
		Add({ "|cffffd100Quests|r", size = 14, gap = 10 })
		if SJ.doneKnown then
			Add({ ("%d done, %d left: +%s"):format(done, #once, Comma(Mine(onceRep))), indent = 8 })
		else
			Add({ "|cff8c8c8cStill asking the server which quests you have done.|r", indent = 8 })
		end
		local zones, order = {}, {}
		for _, q in ipairs(once) do
			local z = q.zone ~= "" and q.zone or "Elsewhere"
			if not zones[z] then zones[z] = { rep = 0 } order[#order + 1] = z end
			zones[z][#zones[z] + 1] = q
			zones[z].rep = zones[z].rep + q.rep
		end
		table.sort(order, function(a, b) if zones[a].rep ~= zones[b].rep then return zones[a].rep > zones[b].rep end return a < b end)
		local folded = SJ.DB().folded
		for _, z in ipairs(order) do
			local key = e.name .. "/" .. z
			-- (a long list starts folded, a short one open; what you fold or open is kept)
			local open = folded[key]
			if open == nil then open = #once <= 25 end
			Add({ (open and "- " or "+ ") .. z .. "|cff8c8c8c   " .. #zones[z] .. " quests, +" .. Comma(Mine(zones[z].rep)) .. "|r", indent = 8, gap = 3,
				click = function() folded[key] = not open Detail(picked, true) end })
			if open then
				for _, q in ipairs(zones[z]) do
					local at = log[q.id]
					Add({ "+" .. Mine(q.rep) .. "  " .. (at and "|cffffd100" or "") .. q.name .. (at and (at == "ready" and "|r |cff4dff4d(ready to hand in)|r" or "|r |cffffd100(in your log)|r") or "")
						.. (q.min > level and SJ.NO .. "  level " .. q.min .. "|r" or "") .. Event(q), indent = 24, size = 12 })
				end
			end
		end
	end
	if d.rewards then
		Add({ "|cffffd100Sold for it|r", size = 14, gap = 10 })
		for s = 4, 8 do
			if d.rewards[s] then
				Add({ (e.standing and e.standing >= s and SJ.YES or "|cff" .. COLOR[s]) .. Standing(s) .. "|r", indent = 8, gap = 2 })
				for _, i in ipairs(d.rewards[s]) do
					Add({ SJ.ItemName(i), indent = 24, size = 12, item = i })
				end
			end
		end
	end
	details:Set(lines, keep)
end

local function Refresh(keep)
	list:Set(Filter(), keep)
	Detail(picked, keep)
end

-- the coloured bar of a reputation's line, and the standing with its numbers at the right (into nil: a full bar, no numbers)
function SJ.RepBar(row, standing, into, room)
	local c = RGB[standing] or RGB[4]
	room = math.max(1, room or 1)
	row.bar:ClearAllPoints()
	row.bar:SetPoint("LEFT", 6, 0)
	row.bar:SetWidth(math.max(1, (SJ.LIST_W - 26) * math.min(1, (into or room) / room)))
	row.bar:SetVertexColor(c[1], c[2], c[3], 0.55)
	row.bar:Show()
	row.right:SetText("|cff" .. COLOR[standing] .. Standing(standing) .. "|r" .. (into and "  " .. Comma(into) .. " / " .. Comma(room) or ""))
end

tinsert(SJ.tabs, { name = "Reputation", Refresh = Refresh, Build = function(page)
	local db = SJ.DB()
	search = SJ.Search(page, 150, function() Refresh() end)
	search:SetPoint("TOPLEFT", 8, 0)
	local a = SJ.Check(page, "Hide exalted", function() return db.repOpen end, function(on) db.repOpen = on Refresh() end)
	a:SetPoint("LEFT", search, "RIGHT", 8, 0)
	local b = SJ.Check(page, "Not met", function() return db.repAll end, function(on) db.repAll = on Refresh() end, "Also the reputations you have not met yet.")
	b:SetPoint("LEFT", a, "RIGHT", 92, 0)
	list = SJ.List(page, 22, function(row, e)
		list.Lay(row, nil, e.head and 0 or 8)
		if e.head or e.unmet then
			row.bar:Hide()
			row.text:SetText(e.head and "|cffffd100" .. e.name .. "|r" or "|cff8c8c8c" .. e.name .. "|r")
			row.right:SetText("")
			return
		end
		SJ.RepBar(row, e.standing, e.now - e.low, (e.high or 1) - (e.low or 0))
		row.text:SetText(e.name .. (e.watched and " |cffffd100*|r" or "") .. (e.war and " |cffff5a4d(at war)|r" or ""))
	end, function(e, button)
		if e.head then return end
		if button == "RightButton" and e.index then
			-- (the bar above the action bars; the place in the game's list is looked for by name, folded parts move it)
			for i = 1, GetNumFactions() do if GetFactionInfo(i) == e.name then SetWatchedFactionIndex(e.watched and 0 or i) break end end
			SJ.Later("refresh", 0.2, SJ.Refresh)
			return
		end
		picked, list.pickedKey = e, e.key
		list.Paint()
		Detail(e)
	end, function(row, e)
		if e.head or e.unmet then return end
		SJ.Tip(row, e.name, "Right-click: " .. (e.watched and "no longer watch it." or "watch it (the bar above your action bars)."))
	end)
	list.id, list.search = "rep", search
	list:SetPoint("TOPLEFT", 0, -28)
	list:SetWidth(SJ.LIST_W) list:SetHeight(page:GetHeight() - 28)
	list:Build()
	details = SJ.Details(page)
	details:SetPoint("TOPLEFT", SJ.LIST_W + 12, 0)
	details:SetWidth(page:GetWidth() - SJ.LIST_W - 12) details:SetHeight(page:GetHeight())
end })

SJ.On("UPDATE_FACTION", function() if not reading and SJ.DB().tab == 2 then SJ.Later("refresh", 0.5, SJ.Refresh) end end)
