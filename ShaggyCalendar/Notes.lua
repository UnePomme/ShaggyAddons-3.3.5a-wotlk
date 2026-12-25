--[[
	ShaggyCalendar: notes of your own, for one day or for several in a row. The first line is what the calendar shows.
	They are the same for all of your characters. Kept in ShaggyCalendarDB.notes: { text, from, to } (days).
]]
local SC = ShaggyCalendar
local max, min = math.max, math.min
local page, edit            -- edit: { note = the one that is changed (nil: a new one), from, to }
local add

local function Clean(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

function SC.Notes()
	local out = {}
	for _, n in ipairs(SC.DB().notes) do
		local first, rest = n.text:match("^([^\n]*)\n?(.*)$")
		local x = SC.Entry({ "note", first, first, "note", [[Icons\INV_Misc_Note_01]], "", nil, 0, (n.to - n.from + 1) * 24, Clean(rest) }, n.from * 1440, (n.to + 1) * 1440)
		x.note = n
		out[#out + 1] = x
	end
	return out
end

local function Draw()
	if not edit then page:Hide() add:Show() return end
	page.head:SetText(edit.note and "Change the note" or "New note")
	for _, k in ipairs({ "from", "to" }) do
		page[k]:SetText(SC.WEEK[SC.Weekday(edit[k])]:sub(1, 3) .. ", " .. SC.Short(edit[k]))
	end
	local n = edit.to - edit.from + 1
	page.days:SetText(n == 1 and "one day" or n .. " days")
	if edit.note then page.del:Show() else page.del:Hide() end
	page:Show()
	add:Hide()
end

local function Start(e, text)
	edit = e
	Draw()
	page.box:SetText(text)
	page.box:SetFocus()
end
function SC.EditNote(n) Start({ note = n, from = n.from, to = n.to }, n.text) end
function SC.NewNote(from, to) Start({ from = min(from, to), to = max(from, to) }, "") end

local function Close()
	edit = nil
	page.box:ClearFocus()
	Draw()
end
local function Save()
	local text = Clean(page.box:GetText() or "")
	if text == "" then
		page.days:SetText("|cffff8a4dWrite something first.|r")
		page.box:SetFocus()
		return
	end
	local n = edit.note
	if not n then n = {} table.insert(SC.DB().notes, n) end
	n.text, n.from, n.to = text, edit.from, edit.to
	SC.DB().hide.note = nil
	Close()
	SC.Shown()
	SC.Refresh()
end
local function Delete()
	for i, n in ipairs(SC.DB().notes) do if n == edit.note then table.remove(SC.DB().notes, i) break end end
	Close()
	SC.Refresh()
end

-- a day was clicked. While a note is written it is a day for the note: the first one, or with Shift the last one.
-- Else Shift and a click begin a note from the day that is picked to this one. Returns true when that was all
function SC.NoteDay(day, picked)
	local shift = IsShiftKeyDown()
	if edit then
		if shift then
			if day >= edit.from then edit.to = day else edit.from, edit.to = day, edit.from end
		else
			edit.to = day + edit.to - edit.from
			edit.from = day
		end
		Draw()
		return true
	elseif shift and picked then
		SC.NewNote(picked, day)
		return true
	end
end

local function Step(k, by)
	if not edit then return end
	by = by * (IsShiftKeyDown() and 7 or 1)
	edit[k] = edit[k] + by
	if edit.to < edit.from then if k == "from" then edit.to = edit.from else edit.from = edit.to end end
	Draw()
end

function SC.BuildNotes(main, x, w)
	add = SC.Button(main, "Add note", 110, function() SC.NewNote(SC.Picked(), SC.Picked()) end,
		"A note for the day you picked. For several days: hold Shift and click the last one.")
	add:SetPoint("TOPLEFT", x, -272)

	page = CreateFrame("Frame", nil, main)
	page:SetPoint("TOPLEFT", x - 6, -44)
	page:SetWidth(w + 10) page:SetHeight(254)
	page:SetFrameLevel((main:GetFrameLevel() or 1) + 12)
	page:EnableMouse(true)
	page:Hide()
	local bg = page:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(0.05, 0.04, 0.035, 1)
	page.head = SC.Text(page, 17, true)
	page.head:SetPoint("TOPLEFT", 6, -6)

	local field = CreateFrame("Button", nil, page)
	field:SetPoint("TOPLEFT", 4, -30)
	field:SetWidth(w + 2) field:SetHeight(82)
	local edge = field:CreateTexture(nil, "BACKGROUND")
	edge:SetAllPoints()
	edge:SetTexture(0.43, 0.33, 0.20, 0.9)
	local inside = field:CreateTexture(nil, "BORDER")
	inside:SetPoint("TOPLEFT", 1, -1) inside:SetPoint("BOTTOMRIGHT", -1, 1)
	inside:SetTexture(0.13, 0.10, 0.08, 1)
	local box = CreateFrame("EditBox", nil, field)
	box:SetPoint("TOPLEFT", 7, -6)
	box:SetWidth(w - 12) box:SetHeight(70)
	box:SetMultiLine(true)
	box:SetAutoFocus(false)
	box:SetMaxLetters(160)
	box:SetFontObject(GameFontHighlight)
	if ShaggySkin and ShaggySkin.Font then pcall(ShaggySkin.Font, box, 14, true) end
	box:SetScript("OnEscapePressed", Close)
	field:SetScript("OnClick", function() box:SetFocus() end)
	page.box = box

	for i, k in ipairs({ "from", "to" }) do
		local y = -122 - (i - 1) * 25
		local lab = SC.Text(page, 14, true)
		lab:SetPoint("TOPLEFT", 6, y)
		lab:SetText(i == 1 and "From" or "To")
		page[k] = SC.Text(page, 14)
		page[k]:SetWidth(110) page[k]:SetJustifyH("CENTER")
		page[k]:SetPoint("TOPLEFT", 78, y)
		for _, s in ipairs({ { "Minus", -1, 56 }, { "Plus", 1, 192 } }) do
			local b = CreateFrame("Button", nil, page)
			b:SetWidth(18) b:SetHeight(18)
			b:SetPoint("TOPLEFT", s[3], y + 2)
			b:SetNormalTexture([[Interface\Buttons\UI-]] .. s[1] .. "Button-Up")
			b:SetPushedTexture([[Interface\Buttons\UI-]] .. s[1] .. "Button-Down")
			b:SetHighlightTexture([[Interface\Buttons\UI-PlusButton-Hilight]], "ADD")
			b:SetScript("OnClick", function() Step(k, s[2]) end)
		end
	end
	page.days = SC.Text(page, 13)
	page.days:SetPoint("TOPLEFT", 6, -172)
	local hint = SC.Text(page, 12)
	hint:SetPoint("TOPLEFT", 6, -188)
	hint:SetWidth(w)
	hint:SetTextColor(0.6, 0.56, 0.5)
	hint:SetText("Or click the first day in the calendar, and the last one with Shift.")
	local save = SC.Button(page, "Save", 70, Save)
	save:SetPoint("BOTTOMLEFT", 4, 4)
	local no = SC.Button(page, "Cancel", 74, Close)
	no:SetPoint("LEFT", save, "RIGHT", 3, 0)
	page.del = SC.Button(page, "Delete", 74, Delete)
	page.del:SetPoint("LEFT", no, "RIGHT", 3, 0)
	main:HookScript("OnHide", function() if edit then Close() end end)
end
