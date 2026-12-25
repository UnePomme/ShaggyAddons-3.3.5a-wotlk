--[[
	ShaggyCalendar: crafting with a long cooldown (transmutes, research, Glacial Bags and the like), of every character on this
	realm: when each one is ready, as a bar in the calendar, on a page of its own, and in chat.
	The game tells it only while a profession's window is open. So open each one once on every character; after that it is
	brought up to date whenever the window is open, which it is when you craft.
	Kept in ShaggyCalendarDB.realms[realm].crafts[character][key] = { name, icon, profession, at (minute it is ready), told }
]]
local SC = ShaggyCalendar
local floor, max = math.floor, math.max
local HOUR, DAY = 60, 1440
local LONG = 2 * 3600                -- (in seconds: what is ready again sooner than that is not worth a line)

-- what has a cooldown even when it is ready right now, by the number of its spell. Those with the same word share one cooldown
local KNOWN = {}
for _, id in ipairs({ 11479, 11480, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 28566, 28567, 28568, 28569, 28580, 28581, 28582, 28583,
	28584, 28585, 53771, 53773, 53774, 53775, 53776, 53777, 53779, 53780, 53781, 53782, 53783, 53784, 54020, 66658, 66659, 66660,
	66662, 66663, 66664 }) do KNOWN[id] = "transmute" end
for id, key in pairs({ [28027] = "sphere", [28028] = "sphere", [47280] = "47280", [56005] = "56005", [60893] = "60893", [61177] = "61177", [61288] = "61288", [62242] = "62242" }) do KNOWN[id] = key end

local me
local function Me() me = me or UnitName("player") or "?" return me end
local function Store()
	local r = SC.Realm()
	if type(r.crafts) ~= "table" then r.crafts = {} end
	return r.crafts
end

-- the profession window that is open: what in it has a long cooldown
local function Scan()
	if not GetNumTradeSkills or (IsTradeSkillLinked and IsTradeSkillLinked()) then return end
	local _, minute = SC.Now()
	local prof = GetTradeSkillLine()
	if not minute or not prof or prof == "UNKNOWN" then return end
	local found = {}
	for i = 1, GetNumTradeSkills() or 0 do
		local name, kind = GetTradeSkillInfo(i)
		if name and kind ~= "header" then
			local link = GetTradeSkillRecipeLink(i)
			local id = tonumber(link and link:match("enchant:(%d+)") or "")
			local left = GetTradeSkillCooldown(i) or 0
			-- (after a restart of the computer the game can be off by the whole of its counter, 49.7 days)
			if left > 4000000 then left = max(0, left - 4294967.296) end
			local key = KNOWN[id or 0] or left >= LONG and tostring(id or name)
			if key then
				local f = found[key]
				if not f then
					f = { name = key == "transmute" and name:match("^(.-)%s*:") or name, icon = GetTradeSkillIcon(i), left = 0 }
					found[key] = f
				end
				f.left = max(f.left, left)
			end
		end
	end
	if not next(found) then return end
	local all = Store()
	local mine = all[Me()] or {}
	all[Me()] = mine
	for key, f in pairs(found) do
		local c = mine[key] or {}
		mine[key] = c
		c.name, c.icon, c.prof = f.name, f.icon, prof
		if f.left > 0 then
			local at = floor(minute + f.left / 60 + 0.99)
			-- (the same one counted again a little differently: not a new one)
			if not c.at or math.abs(c.at - at) > 5 then c.at, c.told = at, nil end
		elseif not c.at or c.at > minute then c.at, c.told = minute, true end
	end
	SC.Refresh()
end

-- every one of them, those ready first: { c, char, key, ready }
local function List()
	local _, minute = SC.Now()
	local out = {}
	for char, list in pairs(Store()) do
		for key, c in pairs(list) do out[#out + 1] = { c = c, char = char, key = key, ready = minute and c.at <= minute } end
	end
	table.sort(out, function(a, b)
		if a.ready ~= b.ready then return a.ready end
		if not a.ready and a.c.at ~= b.c.at then return a.c.at < b.c.at end
		if a.char ~= b.char then return a.char < b.char end
		return a.c.name < b.c.name
	end)
	return out
end

-- for the calendar: on the day it is ready. What is ready already stands on today, all of it as one
function SC.Crafts()
	local out, day = {}, (SC.Now())
	if not day then return out end
	local list, ready = List(), {}
	for _, l in ipairs(list) do if l.ready then ready[#ready + 1] = l.c.name .. (l.char ~= Me() and " (" .. l.char .. ")" or "") end end
	if #ready > 1 then
		local x = SC.Entry({ "craft", #ready .. " ready to craft", #ready .. " ready", "craft", [[Icons\Trade_Engineering]], "", nil, 0, 0,
			table.concat(ready, "\n") }, day * DAY, day * DAY + DAY)
		x.ready = true
		out[1] = x
	end
	for _, l in ipairs(list) do
		if not l.ready or #ready == 1 then
			local c = l.c
			local e = { "craft", c.name .. (l.char ~= Me() and " (" .. l.char .. ")" or ""), c.name, "craft",
				(c.icon or [[Interface\Icons\Trade_Engineering]]):gsub("^[Ii]nterface\\", ""), "", nil, 0, 0, l.char .. ", " .. (c.prof or "") .. "." }
			local x = l.ready and SC.Entry(e, day * DAY, day * DAY + DAY) or SC.Entry(e, c.at, c.at + 1)
			x.ready = l.ready
			out[#out + 1] = x
		end
	end
	return out
end

-- in chat: all that is ready (after logging in), or what has just become ready
function SC.TellCrafts(all)
	if not SC.DB().craftTell then return end
	local names = {}
	for _, l in ipairs(List()) do
		if l.ready and (all or not l.c.told) then
			l.c.told = true
			names[#names + 1] = "|cffffd100" .. l.c.name .. "|r" .. (l.char ~= Me() and " (" .. l.char .. ")" or "")
		end
	end
	if #names > 0 then SC.Print("ready to craft: " .. table.concat(names, ", ") .. ".") end
	return #names > 0
end

local ev, since, greeted = CreateFrame("Frame"), 0, 0
ev:RegisterEvent("TRADE_SKILL_SHOW")
ev:RegisterEvent("TRADE_SKILL_UPDATE")
ev:SetScript("OnEvent", function() SC.Later("crafts", 0.5, Scan) end)
ev:SetScript("OnUpdate", function(_, e)
	since, greeted = since + e, greeted + e
	-- (not before the lines after logging in have been said)
	if since < 20 or greeted < 30 then return end
	since = 0
	if SC.TellCrafts() then SC.Refresh() end
end)

-- ------------------------------------------------------------------------------------------------
-- the page
-- ------------------------------------------------------------------------------------------------
local page, rows, ROWS = nil, {}, 28
local function Left(minutes)
	if minutes >= DAY then return ("%d d %d h"):format(floor(minutes / DAY), floor(minutes % DAY / HOUR)) end
	return ("%d h %d m"):format(floor(minutes / HOUR), minutes % HOUR)
end

function SC.DrawCrafts(_, minute)
	local list = List()
	for i = 1, ROWS do
		local row, l = rows[i], list[i]
		row.l = l
		if l then
			row.icon:SetTexture(l.c.icon or [[Interface\Icons\Trade_Engineering]])
			row.name:SetText(l.c.name)
			row.who:SetText(l.char .. ", " .. (l.c.prof or ""))
			row.when:SetText(l.ready and "|cff4dff4dready|r" or "in " .. Left(l.c.at - minute))
			row.at:SetText(l.ready and "" or SC.WEEK[SC.Weekday(floor(l.c.at / DAY))]:sub(1, 3) .. ", " .. SC.Short(floor(l.c.at / DAY)) .. ", " .. SC.Clock(l.c.at % DAY))
			row:Show()
		else row:Hide() end
	end
	if #list == 0 then page.none:Show() else page.none:Hide() end
	page.more:SetText(#list > ROWS and ("and %d more"):format(#list - ROWS) or "")
end

function SC.BuildCrafts(p, W, H)
	page = p
	local head = SC.Text(p, 14)
	head:SetPoint("TOPLEFT", 16, -44)
	head:SetWidth(W - 40)
	head:SetText("Crafting that has a long cooldown, on all of your characters here: transmutes, research, Glacial Bags and more. Open each profession once on every character; after that it keeps itself up to date.")
	local tell = SC.Check(p, "Tell me in chat when one is ready", function() return SC.DB().craftTell end, function(on) SC.DB().craftTell = on end,
		"After you log in, and the moment one becomes ready.")
	tell:SetPoint("TOPLEFT", 14, -84)
	p.none = SC.Text(p, 16)
	p.none:SetPoint("TOPLEFT", 18, -130)
	p.none:SetTextColor(0.6, 0.56, 0.5)
	p.none:SetText("Nothing yet. Open one of your profession windows.")
	p.more = SC.Text(p, 13)
	p.more:SetPoint("BOTTOMRIGHT", -20, 12)
	for i = 1, ROWS do
		local col, line = i > ROWS / 2 and 1 or 0, (i - 1) % (ROWS / 2)
		local row = CreateFrame("Frame", nil, p)
		row:SetWidth(430) row:SetHeight(30)
		row:SetPoint("TOPLEFT", 16 + col * 440, -116 - line * 33)
		local bg = row:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(1, 1, 1, line % 2 == 0 and 0.05 or 0.02)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetWidth(26) row.icon:SetHeight(26)
		row.icon:SetPoint("LEFT", 2, 0)
		row.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
		row.name = SC.Text(row, 14)
		row.name:SetPoint("TOPLEFT", 34, -2)
		row.name:SetWidth(225) row.name:SetHeight(14)
		row.who = SC.Text(row, 11)
		row.who:SetPoint("BOTTOMLEFT", 34, 2)
		row.who:SetTextColor(0.7, 0.66, 0.6)
		row.when = SC.Text(row, 14)
		row.when:SetPoint("TOPLEFT", 266, -2)
		row.at = SC.Text(row, 11)
		row.at:SetPoint("BOTTOMLEFT", 266, 2)
		row.at:SetTextColor(0.7, 0.66, 0.6)
		local x = CreateFrame("Button", nil, row)
		x:SetWidth(16) x:SetHeight(16)
		x:SetPoint("RIGHT", -6, 0)
		x:SetNormalTexture([[Interface\Buttons\UI-MinusButton-Up]])
		x:SetPushedTexture([[Interface\Buttons\UI-MinusButton-Down]])
		x:SetHighlightTexture([[Interface\Buttons\UI-PlusButton-Hilight]], "ADD")
		x:SetScript("OnClick", function()
			local l = row.l
			local all = l and Store()
			if not all or not all[l.char] then return end
			all[l.char][l.key] = nil
			if not next(all[l.char]) then all[l.char] = nil end
			SC.Refresh()
		end)
		x:SetScript("OnEnter", function(self) SC.Tip(self, "Take it off the list", "It comes back when you open that profession on that character.") end)
		x:SetScript("OnLeave", function() GameTooltip:Hide() end)
		row:Hide()
		rows[i] = row
	end
end
