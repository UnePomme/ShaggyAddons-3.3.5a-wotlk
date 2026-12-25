--[[
	ShaggyCalendar: "Adjust dates", for servers that hold the holidays on other days than ChromieCraft. Every one can be moved
	by a number of days, and all of them together. "Read from server" looks into the game's own calendar, where the server
	itself says when they are, and sets the numbers by that.
]]
local SC = ShaggyCalendar
local floor, abs = math.floor, math.abs
local page, rows = nil, {}
local MOST = 366

local function Sign(n) return n == 0 and "|cff9088780|r" or (n > 0 and "|cff4dff4d+" or "|cffff8a4d") .. n .. "|r" end

local function Change(key, by)
	local r = SC.Realm()
	if key == "all" then r.all = math.max(-MOST, math.min(MOST, r.all + by))
	else
		local n = math.max(-MOST, math.min(MOST, (r.off[key] or 0) + by))
		r.off[key] = n ~= 0 and n or nil
	end
	SC.Refresh()
end

-- "-", the number, "+". Shift: a week. Held down: goes on by itself. The wheel over the number; a right click on it: 0
local function Stepper(parent, key)
	local f = CreateFrame("Button", nil, parent)
	f:SetWidth(44) f:SetHeight(20)
	f.num = SC.Text(f, 15)
	f.num:SetPoint("CENTER")
	f:RegisterForClicks("RightButtonUp")
	f:SetScript("OnClick", function() local r = SC.Realm() if key == "all" then r.all = 0 else r.off[key] = nil end SC.Refresh() end)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, d) Change(key, d * (IsShiftKeyDown() and 7 or 1)) end)
	f:SetScript("OnEnter", function(self) SC.Tip(self, "Days earlier (-) or later (+)", "Click - or +, with Shift for a week. The mouse wheel does it too. Right click: back to 0.") end)
	f:SetScript("OnLeave", function() GameTooltip:Hide() end)
	for _, s in ipairs({ { "Minus", -1, "RIGHT", "LEFT" }, { "Plus", 1, "LEFT", "RIGHT" } }) do
		local b = CreateFrame("Button", nil, f)
		b:SetWidth(18) b:SetHeight(18)
		b:SetPoint(s[3], f, s[4], 0, 0)
		b:SetNormalTexture([[Interface\Buttons\UI-]] .. s[1] .. "Button-Up")
		b:SetPushedTexture([[Interface\Buttons\UI-]] .. s[1] .. "Button-Down")
		b:SetHighlightTexture([[Interface\Buttons\UI-PlusButton-Hilight]], "ADD")
		local left
		local function Step() Change(key, s[2] * (IsShiftKeyDown() and 7 or 1)) end
		b:SetScript("OnMouseDown", function(self, button) if button == "LeftButton" then Step() left = 0.45 end end)
		b:SetScript("OnMouseUp", function() left = nil end)
		b:SetScript("OnHide", function() left = nil end)
		b:SetScript("OnUpdate", function(_, e)
			if not left then return end
			left = left - e
			if left <= 0 then left = 0.09 Step() end
		end)
	end
	return f
end

-- the one that is on, or the next one
local function Next(key, today, minute)
	for _, x in ipairs(SC.Between(today, today + 400, true, key)) do if x.stop > minute then return x end end
end

function SC.DrawDates(today, minute)
	local r = SC.Realm()
	page.all.num:SetText(Sign(r.all))
	for _, row in ipairs(rows) do
		local x = Next(row.key, today, minute)
		row.step.num:SetText(Sign(r.off[row.key] or 0))
		row.on:Sync()
		local gone = r.gone[row.key]
		row.name:SetTextColor(gone and 0.5 or 1, gone and 0.5 or 1, gone and 0.5 or 1)
		row.when:SetText(gone and "|cff807868not here|r" or x and (x.from == x.to and SC.WEEK[SC.Weekday(x.from)]:sub(1, 3) .. ", " .. SC.Short(x.from) or SC.Short(x.from) .. " - " .. SC.Short(x.to)) or "")
	end
end

-- ------------------------------------------------------------------------------------------------
-- the game's own calendar
-- ------------------------------------------------------------------------------------------------
local FILTERS = { "calendarShowBattlegrounds", "calendarShowDarkmoon", "calendarShowWeeklyHolidays" }

-- every start the game's calendar has in a year from here: { [title] = { days }, [picture] = { days } }
local function ReadGame(today)
	local shownM, shownY = CalendarGetMonth()
	local had = {}
	for _, v in ipairs(FILTERS) do
		local ok, old = pcall(GetCVar, v)
		if ok and old then had[v] = old pcall(SetCVar, v, "1") end
	end
	local found = {}
	local function Note(name, day)
		if not name or name == "" then return end
		found[name] = found[name] or {}
		table.insert(found[name], day)
	end
	local y, m = SC.Date(today)
	for _ = 1, 13 do
		CalendarSetAbsMonth(m, y)
		for d = 1, SC.MonthDays(y, m) do
			for i = 1, CalendarGetNumDayEvents(0, d) or 0 do
				local title, _, _, kind, part, _, picture = CalendarGetDayEvent(0, d, i)
				if kind == "HOLIDAY" and part ~= "ONGOING" and part ~= "END" then
					Note(title, SC.Day(y, m, d))
					Note(type(picture) == "string" and picture:lower():gsub("^.*calendar_", ""), SC.Day(y, m, d))
				end
			end
		end
		m = m + 1
		if m > 12 then y, m = y + 1, 1 end
	end
	if shownM and shownY and shownM > 0 then CalendarSetAbsMonth(shownM, shownY) end
	for v, old in pairs(had) do pcall(SetCVar, v, old) end
	return found
end

function SC.ReadServer()
	local today = SC.Now()
	if not today or not CalendarSetAbsMonth or not CalendarGetNumDayEvents then return end
	local found, r = ReadGame(today), SC.Realm()
	local set, same, missing = 0, 0, {}
	-- (the number for all of them goes into each one, so that afterwards every number says what it is)
	if r.all ~= 0 then
		local each = {}
		for _, e in ipairs(SC.EVENTS) do each[e[1]] = SC.Offset(e[1]) end
		r.all = 0
		for key, by in pairs(each) do r.off[key] = by ~= 0 and by or nil end
	end
	for _, e in ipairs(SC.EVENTS) do
		local key = e[1]
		if e[6] ~= "" or e[4] == "darkmoon" then
			local days = e[6] ~= "" and found[e[6]]
			-- (a game in another language: by the picture, where only one has it)
			if not days and not e[5]:find("[\\!]") then days = found[e[5]:lower()] end
			local best
			if days then
				-- how far each of them is from the nearest of ours (without any offset)
				local near = (e[4] == "holiday" and 60) or (e[4] == "darkmoon" and 45) or (e[4] == "pvp" and 21) or 3
				for _, day in ipairs(days) do
					e[7](day - near, day + near, function(n)
						local by = day - n
						if abs(by) <= near and (not best or abs(by) < abs(best)) then best = by end
					end)
				end
			end
			if best then
				if best == SC.Offset(key) then same = same + 1 else
					set = set + 1
					r.off[key] = best ~= 0 and best or nil
				end
			else missing[#missing + 1] = e[3] end
		end
	end
	if set + same == 0 then SC.Print("the game's calendar has no holidays yet. Try again in a moment.")
	else
		SC.Print(("%d changed, %d were right already."):format(set, same) .. (#missing > 0 and " Not in the game's calendar: " .. table.concat(missing, ", ") .. "." or ""))
	end
	SC.Refresh()
end

-- ------------------------------------------------------------------------------------------------
function SC.BuildDates(p, W, H)
	page = p
	local lab = SC.Text(p, 15, true)
	lab:SetPoint("TOPLEFT", 18, -56)
	lab:SetText("All of them together")
	page.all = Stepper(p, "all")
	page.all:SetPoint("TOPLEFT", 210, -54)
	local read = SC.Button(p, "Read from server", 160, function()
		if OpenCalendar then OpenCalendar() end
		SC.Print("asking the server ...")
		SC.Later("read", 2, SC.ReadServer)
	end, "Sets the numbers by what your server tells the game's own calendar. Presents, New Year's Eve and Zul'Gurub are not in there.")
	read:SetPoint("TOPLEFT", 320, -54)

	local seen, n = {}, 0
	local list = {}
	for _, e in ipairs(SC.EVENTS) do if not seen[e[1]] then seen[e[1]] = true list[#list + 1] = e end end
	local half = math.ceil(#list / 2)
	for i, e in ipairs(list) do
		local col, line = i > half and 1 or 0, (i - 1) % half
		local row = CreateFrame("Frame", nil, p)
		row:SetWidth(430) row:SetHeight(28)
		row:SetPoint("TOPLEFT", 16 + col * 440, -96 - line * 34)
		local bg = row:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(1, 1, 1, line % 2 == 0 and 0.05 or 0.02)
		row.key = e[1]
		row.on = SC.Check(row, nil, function() return not SC.Realm().gone[e[1]] end, function(on) SC.Realm().gone[e[1]] = not on or nil SC.Refresh() end)
		row.on:SetPoint("LEFT", 0, 0)
		row.on:SetScript("OnEnter", function(self) SC.Tip(self, "Held on this server", "Untick one your server does not have. Kept for this realm only.") end)
		row.on:SetScript("OnLeave", function() GameTooltip:Hide() end)
		local icon = row:CreateTexture(nil, "ARTWORK")
		icon:SetWidth(24) icon:SetHeight(24)
		icon:SetPoint("LEFT", 24, 0)
		SC.Picture(icon, e, "Start")
		row.name = SC.Text(row, 13)
		row.name:SetPoint("LEFT", 53, 0)
		row.name:SetWidth(182) row.name:SetHeight(14)
		row.name:SetText(e[1] == "edge" and "Zul'Gurub: Edge of Madness" or (e[2]:gsub("^Battleground: ", "")))
		row.when = SC.Text(row, 12)
		row.when:SetPoint("LEFT", 238, 0)
		row.when:SetTextColor(0.78, 0.74, 0.66)
		row.step = Stepper(row, e[1])
		row.step:SetPoint("RIGHT", -22, 0)
		rows[i] = row
	end
end
