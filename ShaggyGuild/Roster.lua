--[[
	ShaggyGuild: the page "Roster": everybody, narrowed down as you like; the ticks and what can be done to all who are ticked;
	and one member at the right. A click shows somebody; the box in front of the name (or Ctrl + click) ticks them, Shift + click ticks
	all from the last one to this one; a right-click is the game's own menu for a name.
]]
local SG = ShaggyGuild
if not SG or SG.MakeRoster then return end
local K = SG.Kit
local page, list, pane
local X0 = 692                          -- where the details begin, at first
local ticked, last, picked = {}, nil, nil
local shown = {}
local F = { text = "", class = nil, rank = nil, low = nil, high = nil, online = false, away = false }
local CLASSES = { "DEATHKNIGHT", "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }

local function Colour(class)
	local c = (rawget(_G, "CUSTOM_CLASS_COLORS") or RAID_CLASS_COLORS)[class or ""]
	return c and ("|cff%02x%02x%02x"):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5) or "|cffffffff"
end
SG.Colour = Colour
local function ClassName(class) return (rawget(_G, "LOCALIZED_CLASS_NAMES_MALE") or {})[class] or class end
function SG.Named(name)
	local r, g = SG.rows[name], SG.Guild()
	local m = g and g.members and g.members[name]
	return Colour(r and r.class or m and m.class) .. name .. "|r"
end
local function Ago(days)
	if days >= 365 then return ("%.1f years"):format(days / 365) end
	if days >= 60 then return ("%d months"):format(days / 30) end
	if days >= 1 then return ("%d day%s"):format(days, days < 2 and "" or "s") end
	local h = math.floor(days * 24 + 0.5)
	return h < 1 and "under 1 h" or h .. " h"
end
SG.Ago = Ago
local function Seen(r) return r.online and ("|cff40ff40Online|r" .. (r.status ~= "" and " " .. r.status or "")) or "|cff999999" .. Ago(r.days) .. "|r" end

-- ------------------------------------------------------------------------------------------------
-- who is shown
-- ------------------------------------------------------------------------------------------------
local function Fits(r)
	if F.class and r.class ~= F.class then return false end
	if F.rank and r.ri ~= F.rank then return false end
	if F.low and r.level < F.low or F.high and r.level > F.high then return false end
	if F.online and not r.online then return false end
	-- (a player who is about on another character is not away)
	if F.away and SG.Away(r.name) < SG.DB().days then return false end
	if F.text ~= "" then
		local all = (r.name .. " " .. (SG.Main(r.name) or "") .. " " .. r.zone .. " " .. r.note .. " " .. r.onote .. " " .. r.rank .. " " .. r.className):lower()
		for word in F.text:gmatch("%S+") do if not all:find(word, 1, true) then return false end end
	end
	return true
end
local function Ticked()
	local out = {}
	for name in pairs(ticked) do if SG.rows[name] then out[#out + 1] = name else ticked[name] = nil end end
	table.sort(out)
	return out
end
SG.TickedNames = Ticked

local function Details()
	local r = picked and SG.rows[picked]
	for _, x in ipairs(page.side) do if r then x:Show() else x:Hide() end end
	if not r then
		page.title:SetText("")
		page.sub:SetText("Click somebody to see more.")
		pane:Set({ { "Tick several to change them together:" }, { "the box, Ctrl + click, or Shift + click." } })
		page.who = nil
		return
	end
	page.title:SetText(Colour(r.class) .. r.name .. "|r")
	page.sub:SetText(("Level %d %s, %s"):format(r.level, r.className, r.rank))
	-- (somebody else than before: nothing half typed is kept)
	if page.who ~= r.name then page.who = r.name for _, e in ipairs({ page.note, page.onote, page.main }) do e:ClearFocus() end end
	page.note:Put(r.note, CanEditPublicNote())
	page.onote:Put(CanViewOfficerNote() and r.onote or "(your rank cannot see it)", CanEditOfficerNote())
	page.main:Put(SG.Main(r.name) or "", true)
	local function Can(b, yes) if yes then b:Enable() else b:Disable() end end
	local me, busy = r.name == SG.Me(), SG.Working()
	Can(page.whisper, r.online and not me)
	Can(page.group, r.online and not me)
	Can(page.up, not busy and SG.NewRank(r.name, "up"))
	Can(page.down, not busy and SG.NewRank(r.name, "down"))
	Can(page.out, not busy and SG.MayRemove(r.name))
	local out = {}
	out[#out + 1] = { "Where", r.zone ~= "" and r.zone or "?" }
	out[#out + 1] = { r.online and "Now" or "Last seen", r.online and Seen(r) or Ago(r.days) .. " ago" }
	local g = SG.Guild()
	local m = g.members and g.members[r.name]
	if m and m.since then out[#out + 1] = { "Joined", date("%b %d, %Y", m.since) } end
	local player = SG.Player(r.name)
	if #player > 1 then
		local days, on = SG.Away(r.name)
		out[#out + 1] = { "" }
		out[#out + 1] = { ("The same player (%d)"):format(#player), head = true }
		for k, name in ipairs(player) do
			local o = SG.rows[name]
			out[#out + 1] = { SG.Named(name) .. (k == 1 and " |cff999999main|r" or ""), o and Seen(o) or "|cff999999not in the guild|r",
				click = o and name ~= r.name and function() picked = name SG.Changed() end or nil }
		end
		if not r.online and on ~= r.name then out[#out + 1] = { "|cff999999Seen last on " .. on .. (days == 0 and ", online now" or ", " .. Ago(days) .. " ago") .. "|r" } end
	end
	local lines = {}
	for k = #g.log, 1, -1 do
		local e = g.log[k]
		if e[3] == r.name then lines[#lines + 1] = { SG.Said(e, true), "|cff999999" .. date("%b %d %y", e[1]) .. "|r" } if #lines >= 40 then break end end
	end
	if #lines > 0 then
		out[#out + 1] = { "" }
		out[#out + 1] = { "History", head = true }
		for _, l in ipairs(lines) do out[#out + 1] = l end
	end
	pane:Fill(out)
end

local function Draw()
	wipe(shown)
	for _, r in ipairs(SG.list) do if Fits(r) then shown[#shown + 1] = r end end
	list.heads[7].text:SetText(CanViewOfficerNote() and "Officer note" or "")
	list:Set(shown)
	local names = Ticked()
	local at, of = SG.Working()
	page.count:SetText(at and ("|cffffd100Working: step %d of %d|r"):format(math.min(at, of), of) or ("%d shown%s"):format(#shown, #names > 0 and (", |cffffd100%d ticked|r"):format(#names) or ""))
	page.count:SetWidth((page.X or X0) - (at and 184 or 246))
	if at then page.stop:Show() page.notes:Hide() else page.stop:Hide() page.notes:Show() end
	local some = #names > 0 and not at
	local up, down, out = CanGuildPromote(), CanGuildDemote(), CanGuildRemove()
	for b, yes in pairs({ [page.none] = #names > 0, [page.mUp] = some and up, [page.mDown] = some and down, [page.mRank] = some and (up or down), [page.mOut] = some and out, [page.mGroup] = some }) do
		if yes then b:Enable() else b:Disable() end
	end
	-- (what your rank may not do at all is not there)
	for _, x in ipairs({ { page.mUp, up }, { page.mDown, down }, { page.mRank, up or down }, { page.mOut, out }, { page.up, up }, { page.down, down }, { page.out, out } }) do x[1].may = x[2] end
	for _, b in ipairs({ page.mUp, page.mDown, page.mRank, page.mOut }) do if b.may then b:Show() else b:Hide() end end
	Details()
	for _, b in ipairs({ page.up, page.down, page.out }) do if not b.may then b:Hide() end end
	page.class:SetText(F.class and ClassName(F.class) or "All classes")
	page.rank:SetText(F.rank and SG.RankName(F.rank) or "All ranks")
end

-- somebody looked at from another page
function SG.Show(name)
	picked = name
	SG.Page(1)
end
function SG.Pick(name) picked = name end

-- ------------------------------------------------------------------------------------------------
-- the page
-- ------------------------------------------------------------------------------------------------
local menu
local function Menu(owner, items)
	menu = menu or CreateFrame("Frame", "ShaggyGuildMenu", UIParent, "UIDropDownMenuTemplate")
	EasyMenu(items, menu, owner, 0, 0, "MENU")
end
SG.Menu = Menu
local function Tick(r, on) ticked[r.name] = on and true or nil end
local function Click(r, button, row)
	local at
	for k, x in ipairs(shown) do if x == r then at = k end end
	if button == "RightButton" then
		if r.name ~= SG.Me() then FriendsFrame_ShowDropdown(r.name, r.online and 1 or nil, nil, nil, nil, not r.online and 1 or nil) end
		return
	end
	local x = GetCursorPosition() / row:GetEffectiveScale() - (row:GetLeft() or 0)
	if IsShiftKeyDown() and last then
		local from
		for k, o in ipairs(shown) do if o.name == last then from = k end end
		if from and at then for k = math.min(from, at), math.max(from, at) do Tick(shown[k], true) end end
		last = r.name
	elseif x < 24 or IsControlKeyDown() then
		Tick(r, not ticked[r.name])
		last = r.name
	else
		picked = r.name
		if not last then last = r.name end
	end
	SG.Redraw()
end
-- the box in front of a name
local function Box(row, r)
	if not row.box then
		row.box = row:CreateTexture(nil, "ARTWORK")
		row.box:SetTexture([[Interface\Buttons\UI-CheckBox-Up]])
		row.check = row:CreateTexture(nil, "OVERLAY")
		row.check:SetTexture([[Interface\Buttons\UI-CheckBox-Check]])
		for _, t in ipairs({ row.box, row.check }) do t:SetWidth(20) t:SetHeight(20) t:SetPoint("LEFT", 2, 0) end
	end
	if ticked[r.name] then row.check:Show() else row.check:Hide() end
end
local function RowTip(r, row)
	GameTooltip:SetOwner(row, "ANCHOR_TOPLEFT")
	GameTooltip:SetText(Colour(r.class) .. r.name .. "|r")
	local main = SG.Main(r.name)
	if main then GameTooltip:AddLine("Another character of " .. SG.Named(main), 1, 1, 1) end
	if r.note ~= "" then GameTooltip:AddLine("Note: " .. r.note, 1, 1, 1, true) end
	if r.onote ~= "" then GameTooltip:AddLine("Officer note: " .. r.onote, 0.6, 0.9, 1, true) end
	GameTooltip:Show()
end

function SG.MakeRoster(window)
	page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()
	page.find = K.Find(page, "ShaggyGuildFind", 108, function(words) F.text = words:lower() list.top = 0 SG.Redraw() end, "Part of a name, a main's name, a note, a zone or a rank.")
	page.find:SetPoint("TOPLEFT", 22, -43)
	page.class = K.Button(page, "All classes", 101, function(self)
		local items = { { text = "All classes", notCheckable = 1, func = function() F.class = nil SG.Redraw() end } }
		for _, c in ipairs(CLASSES) do items[#items + 1] = { text = Colour(c) .. ClassName(c) .. "|r", notCheckable = 1, func = function() F.class = c list.top = 0 SG.Redraw() end } end
		Menu(self, items)
	end)
	page.class:SetPoint("LEFT", page.find, "RIGHT", 6, 0)
	page.rank = K.Button(page, "All ranks", 101, function(self)
		local items = { { text = "All ranks", notCheckable = 1, func = function() F.rank = nil SG.Redraw() end } }
		for i = 1, GuildControlGetNumRanks() or 0 do items[#items + 1] = { text = SG.RankName(i - 1), notCheckable = 1, func = function() F.rank = i - 1 list.top = 0 SG.Redraw() end } end
		Menu(self, items)
	end)
	page.rank:SetPoint("LEFT", page.class, "RIGHT", 4, 0)
	local label = K.Text(page, 13, "Level")
	label:SetPoint("TOPLEFT", 18, -72)
	page.low = K.Find(page, "ShaggyGuildLow", 34, function(words) F.low = tonumber(words) SG.Redraw() end, "From this level on. Empty: from 1.")
	page.low:SetPoint("LEFT", label, "RIGHT", 10, 0)
	page.high = K.Find(page, "ShaggyGuildHigh", 34, function(words) F.high = tonumber(words) SG.Redraw() end, "Up to this level. Empty: up to 80.")
	page.high:SetPoint("LEFT", page.low, "RIGHT", 12, 0)
	page.low:SetMaxLetters(2) page.high:SetMaxLetters(2)
	page.online = K.Tick(page, "Online", function() return F.online end, function(v) F.online = v if v then F.away = false page.away:SetChecked(false) end list.top = 0 SG.Redraw() end, "Only those who are online.")
	page.online:SetPoint("LEFT", page.high, "RIGHT", 4, 0)
	page.away = K.Tick(page, "Away", function() return F.away end, function(v) F.away = v if v then F.online = false page.online:SetChecked(false) end list.top = 0 SG.Redraw() end,
		"Only those who have not been online for this many days, on any character you have linked to them.")
	page.away:SetPoint("LEFT", page.online, "RIGHT", 44, 0)
	page.days = K.Find(page, "ShaggyGuildDays", 40, function(words)
		local n = tonumber(words)
		if n and n > 0 and n ~= SG.DB().days then SG.DB().days = n if F.away then SG.Redraw() end end
	end, "So many days.")
	page.days:SetMaxLetters(3)
	page.days:SetText(tostring(SG.DB().days))
	page.days:SetCursorPosition(0)
	page.days:SetPoint("LEFT", page.away, "RIGHT", 40, 0)
	local label2 = K.Text(page, 13, "days")
	label2:SetPoint("LEFT", page.days, "RIGHT", 4, 0)

	list = K.List(page, {
		{ "", 24, function() return "" end, function(r) return ticked[r.name] and 0 or 1 end },
		{ "Name", 150, function(r)
			local main = SG.Main(r.name)
			return Colour(r.class) .. r.name .. "|r" .. (main and " |cff999999(" .. main .. ")|r" or "")
		end, function(r) return r.name end },
		{ "Lvl", 34, function(r) return tostring(r.level) end, function(r) return r.level end },
		{ "Rank", 96, function(r) return r.rank end, function(r) return r.ri end },
		{ "Zone", 110, function(r) return "|cff" .. (r.online and "ffffff" or "777777") .. r.zone .. "|r" end, function(r) return r.zone end },
		{ "Note", 92, function(r) return r.note end, function(r) return r.note:lower() end },
		{ "Officer note", 84, function(r) return "|cff99ddff" .. r.onote .. "|r" end, function(r) return r.onote:lower() end },
		-- (online before those who left less than an hour ago: for these the game says 0 hours, too)
		{ "Seen", 78, Seen, function(r) return r.online and -1 or r.days end },
	}, { x = 12, y = -96, rows = 15, click = Click, enter = RowTip, paint = Box, picked = function(r) return r.name == picked end })
	list.by, list.up = 8, true

	page.count = K.Text(page, 13)
	page.count:SetPoint("BOTTOMLEFT", 16, 44)
	page.count:SetHeight(16)
	page.count:SetJustifyH("LEFT")
	page.stop = K.Button(page, "Stop", 60, function() SG.StopRun() end, "No more changes. What is done stays done.")
	page.stop:SetPoint("BOTTOMLEFT", 220, 40)
	page.stop:Hide()
	page.notes = K.Button(page, "Alts from notes", 126, function()
		local found = SG.FromNotes()
		if #found == 0 then SG.Print("no note names another member that is not linked yet.") return end
		local t = {}
		for k, x in ipairs(found) do
			if k > 15 then t[#t + 1] = ("and %d more"):format(#found - 15) break end
			t[#t + 1] = x[1] .. " > " .. x[2]
		end
		local d = StaticPopup_Show("SHAGGYGUILD_NOTES", #found, table.concat(t, "\n"))
		if d then d.data = found end
	end, "Reads the notes: \"alt of Bob\", \"Bob's alt\" or just \"Bob\" links that member to Bob. It shows you what it found first.")
	page.notes:SetPoint("BOTTOMLEFT", 548, 40)

	local before
	local function Bar(words, w, click, tip)
		local b = K.Button(page, words, w, click, tip)
		if before then b:SetPoint("LEFT", before, "RIGHT", 4, 0) else b:SetPoint("BOTTOMLEFT", 12, 14) end
		before = b
		return b
	end
	page.all = Bar("Tick all shown", 116, function() for _, r in ipairs(shown) do Tick(r, true) end SG.Redraw() end, "Everybody in the list as it is narrowed down now.")
	page.none = Bar("None", 58, function() wipe(ticked) SG.Redraw() end, "Takes all ticks away, also of those not shown.")
	page.mGroup = Bar("Group", 66, function()
		local n = 0
		for _, name in ipairs(Ticked()) do
			if SG.rows[name].online and name ~= SG.Me() and n < 39 then n = n + 1 InviteUnit(name) end
		end
		if n == 0 then SG.Print("none of them is online.") end
	end, "Invites those of them who are online to your group.")
	page.mUp = Bar("Promote", 82, function() SG.ChangeRanks(Ticked(), "up") end, "Everybody who is ticked goes up by one rank. It asks first.")
	page.mDown = Bar("Demote", 80, function() SG.ChangeRanks(Ticked(), "down") end, "Everybody who is ticked goes down by one rank. It asks first.")
	page.mRank = Bar("Set rank", 86, function(self)
		local items = { { text = "Give everybody ticked the rank", isTitle = 1, notCheckable = 1 } }
		for _, ri in ipairs(SG.RanksToGive()) do items[#items + 1] = { text = SG.RankName(ri), notCheckable = 1, func = function() SG.ChangeRanks(Ticked(), ri) end } end
		Menu(self, items)
	end, "Everybody who is ticked gets the rank you choose, however many steps that is. It asks first.")
	page.mOut = K.Button(page, "Remove", 80, function() SG.Remove(Ticked()) end, "Removes everybody who is ticked from the guild. It asks first, with their names.")

	-- one member
	local X = 692
	local W = 940 - X - 24
	local back = K.Fill(page, "BACKGROUND", 0, 0, 0, 0.35)
	back:SetPoint("TOPLEFT", X - 6, -42) back:SetPoint("BOTTOMRIGHT", -12, 12)
	page.title = K.Text(page, 16)
	page.title:SetPoint("TOPLEFT", X, -50)
	page.sub = K.Text(page, 13)
	page.sub:SetPoint("TOPLEFT", X, -70)
	page.sub:SetHeight(16) page.sub:SetJustifyH("LEFT")
	local function At(name) return SG.rows[name] and SG.rows[name].i end
	-- (the place in the game's list is looked up anew: it may have changed since it was drawn)
	local function Index(name)
		local i = At(name)
		if i and GetGuildRosterInfo(i) == name then return i end
		for k = 1, GetNumGuildMembers(true) or 0 do if GetGuildRosterInfo(k) == name then return k end end
	end
	local l1 = K.Text(page, 13, "Note")
	l1:SetPoint("TOPLEFT", X, -92)
	page.note = K.Box(page, "ShaggyGuildNote", W - 8, 31, function(words)
		local i = Index(page.who)
		if i then GuildRosterSetPublicNote(i, words) SG.Ask(1) end
	end, { "Note", "Everybody in the guild can read it. Enter keeps it." })
	page.note:SetPoint("TOPLEFT", X + 6, -106)
	local l2 = K.Text(page, 13, "Officer note")
	l2:SetPoint("TOPLEFT", X, -130)
	page.onote = K.Box(page, "ShaggyGuildOfficerNote", W - 8, 31, function(words)
		local i = Index(page.who)
		if i then GuildRosterSetOfficerNote(i, words) SG.Ask(1) end
	end, { "Officer note", "Only for ranks that may read it. Enter keeps it." })
	page.onote:SetPoint("TOPLEFT", X + 6, -144)
	local l3 = K.Text(page, 13, "Another character of")
	l3:SetPoint("TOPLEFT", X, -168)
	page.main = K.Box(page, "ShaggyGuildMain", W - 8, 12, function(words)
		local name = SG.Proper(words)
		if name ~= "" and not SG.rows[name] then SG.Print(name .. " is not in the guild.") SG.Changed() return end
		SG.SetMain(page.who, name)
	end, { "Another character of", "The name of this player's main character. Enter keeps it; empty: it is a main itself. Only you see this." })
	page.main:SetPoint("TOPLEFT", X + 6, -182)
	page.whisper = K.Button(page, "Whisper", 80, function() ChatFrame_SendTell(page.who) end)
	page.whisper:SetPoint("TOPLEFT", X, -210)
	page.group = K.Button(page, "Group", 66, function() InviteUnit(page.who) end, "Invites them to your group.")
	page.group:SetPoint("LEFT", page.whisper, "RIGHT", 4, 0)
	page.up = K.Button(page, "Promote", 78, function() SG.ChangeRanks({ page.who }, "up") end, "One rank up, at once.")
	page.up:SetPoint("TOPLEFT", X, -236)
	page.down = K.Button(page, "Demote", 74, function() SG.ChangeRanks({ page.who }, "down") end, "One rank down, at once.")
	page.down:SetPoint("LEFT", page.up, "RIGHT", 3, 0)
	page.out = K.Button(page, "Remove", 72, function() SG.Remove({ page.who }) end, "Out of the guild. It asks first.")
	page.out:SetPoint("LEFT", page.down, "RIGHT", 3, 0)
	pane = K.Pane(page, X, -268, W, 10)
	page.side = { l1, page.note, l2, page.onote, l3, page.main, page.whisper, page.group, page.up, page.down, page.out }

	function page.Fit(dw, dh, w, h)
		local more = dw > 0 and math.floor(dw * 0.7) or dw
		X = 692 + more
		-- small: the buttons at the bottom get the whole width
		local under = X < 610
		back:SetPoint("BOTTOMRIGHT", -12, under and 42 or 12)
		-- the columns: the notes and the zone go first when there is no room for them
		local W8, room = { 24, 150, 34, 96, 110, 92, 84, 78 }, 668 + more
		if more > 0 then W8[6] = 92 + more
		elseif more < 0 then
			W8[2], W8[4] = 130, 84
			room = room - 24 - 130 - 34 - 84 - 74
			W8[8] = 74
			W8[5] = room >= 80 and math.min(110, room) or 0
			room = room - W8[5]
			W8[6] = room >= 50 and (room >= 120 and math.floor(room / 2) or room) or 0
			room = room - W8[6]
			W8[7] = room >= 50 and room or 0
			room = room - W8[7]
			W8[2] = W8[2] + room
		end
		list.widths = W8
		-- (Remove by itself, away from the buttons for the ranks)
		local top = X >= 580
		for _, b in ipairs({ page.mOut, page.notes, page.stop }) do b:ClearAllPoints() end
		if top then
			page.notes:SetPoint("LEFT", page.rank, "RIGHT", 8, 0)
			page.stop:SetPoint("LEFT", page.rank, "RIGHT", 8, 0)
			page.mOut:SetPoint("LEFT", page.notes, "RIGHT", 4, 0)
		else
			page.mOut:SetPoint("BOTTOMLEFT", X - 98, 40)
			page.notes:SetPoint("BOTTOMLEFT", X - 228, 40)
			page.stop:SetPoint("BOTTOMLEFT", X - 162, 40)
		end
		page.X = top and X + 200 or X
		W = window:GetWidth() - X - 24
		list:Fit(17 + math.floor(dh / 18) - 2)
		back:SetPoint("TOPLEFT", X - 6, -42)
		for _, a in ipairs({ { page.title, -50 }, { page.sub, -70 }, { l1, -92 }, { l2, -130 }, { l3, -168 }, { page.whisper, -210 }, { page.up, -236 } }) do a[1]:SetPoint("TOPLEFT", X, a[2]) end
		page.sub:SetWidth(W)
		for _, a in ipairs({ { page.note, -106 }, { page.onote, -144 }, { page.main, -182 } }) do a[1]:SetPoint("TOPLEFT", X + 6, a[2]) a[1]:SetWidth(W - 8) end
		pane:Fit(X, W, math.max(0, math.floor((h - (under and 44 or 14) - 268) / 17)))
	end
	page.Draw = Draw
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d)
		local x = GetCursorPosition() / page:GetEffectiveScale() - page:GetLeft()
		if x > X - 8 then pane:Wheel(d) else list:Wheel(d) end
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, page) end
	SG.roster, SG.rosterList, SG.rosterPane, SG.ticked, SG.filter = page, list, pane, ticked, F
	return page
end
StaticPopupDialogs["SHAGGYGUILD_NOTES"] = { text = "Link these %d members to their mains?\n\n%s", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function(self) for _, x in ipairs(self.data or {}) do SG.SetMain(x[1], x[2]) end end }
