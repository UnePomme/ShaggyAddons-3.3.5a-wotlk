--[[
	ShaggyHub: the error log (new code by Shaggy).

	Every Lua error an addon runs into is caught and kept, also across reloads and sessions:
	  - the message, when it happened, how often, which addon it came from, the call stack and the local values;
	  - the same error again only raises its count;
	  - blocked and forbidden actions (an addon tried something only the game's own interface may do) are kept too.
	A line in chat tells you when a new one was caught. Nothing pops up in the middle of a fight, unless
	"Also show the game's error window" is ticked.

	Open the log with /shub errors (or /shaggyhub errors), the "Errors" button in the ShaggyHub window, or the
	"Errors" line in the minimap menu. Click an error on the left; its report on the right can be copied
	(Select all, then Ctrl+C).

	This file is loaded first, so errors in the rest of ShaggyHub are caught too. Addons the game loads before
	ShaggyHub (it goes by name) can run into errors before the log is listening: those still go to the game's
	own error window.
]]
ShaggyHubErrors = ShaggyHubErrors or {}
local E = ShaggyHubErrors
if E.loaded then return end
E.loaded = true

local KEEP = 150            -- errors kept
local MAX_STACK = 3000      -- characters of stack and of local values kept for one error
local MAX_PER_SECOND = 20   -- an error in an OnUpdate can fire every frame: no more than this are looked at

local db                    -- ShaggyHubDB.errors once the saved settings are in
local early = {}            -- caught before that
local session               -- number of this session
local busy                  -- an error inside the log itself must not loop
local burstAt, burst = 0, 0
local told = {}             -- messages already announced in chat this session
local Refresh

local function Print(msg)
	if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyHub|r: " .. msg) end
end

-- "Interface\AddOns\Name\File.lua:12: ..." -> Name
local function AddonOf(msg, stack)
	local a = tostring(msg):match("[Aa]dd[Oo]ns[\\/]([^\\/]+)[\\/]")
	if not a and stack then
		for line in tostring(stack):gmatch("[^\n]+") do
			local n = line:match("[Aa]dd[Oo]ns[\\/]([^\\/]+)[\\/]")
			if n and n ~= "ShaggyHub" then a = n break end
		end
	end
	return a or "?"
end

local function Store(e)
	local list = db.list
	-- the same error again: count it, and move it to the top
	for i, o in ipairs(list) do
		if o.msg == e.msg and o.session == e.session then
			o.count = (o.count or 1) + 1
			o.time = e.time
			tremove(list, i)
			tinsert(list, 1, o)
			return o, false
		end
	end
	tinsert(list, 1, e)
	while #list > KEEP do tremove(list) end
	return e, true
end

local function Record(msg, stack, locals, kind, addon)
	local e = {
		msg = tostring(msg or "?"), kind = kind,
		stack = stack and tostring(stack):sub(1, MAX_STACK) or "",
		locals = locals and tostring(locals):sub(1, MAX_STACK) or "",
		time = date("%m/%d/%y %H:%M:%S"), count = 1,
	}
	e.addon = addon or AddonOf(e.msg, e.stack)
	if not db then early[#early + 1] = e return end
	e.session = session
	local kept, new = Store(e)
	if new and not told[kept.msg] and db.chat ~= false then
		told[kept.msg] = true
		Print("|cffff6060error caught|r in " .. kept.addon .. ". |cffffd100/shub errors|r shows it.")
	end
	if Refresh then Refresh() end
end

-- ------------------------------------------------------------------------------------------------
-- catching
-- ------------------------------------------------------------------------------------------------
local gameHandler = geterrorhandler()

local function Handler(msg)
	if busy then return end
	local now = GetTime and GetTime() or 0
	if now - burstAt >= 1 then burstAt, burst = now, 0 end
	burst = burst + 1
	if burst <= MAX_PER_SECOND then
		busy = true
		-- level 2: the code that ran into the error (level 1 is this handler)
		local stack = debugstack and debugstack(2) or ""
		local locals = debuglocals and debuglocals(2) or ""
		local ok = pcall(Record, msg, stack, locals)
		busy = nil
		if not ok then return gameHandler and gameHandler(msg) end
	end
	-- the game's own error window as well, when asked for (and always until the saved settings are in)
	if (not db or db.popup) and gameHandler and burst <= MAX_PER_SECOND then return gameHandler(msg) end
end
seterrorhandler(Handler)

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("ADDON_ACTION_BLOCKED")
ev:RegisterEvent("ADDON_ACTION_FORBIDDEN")
ev:SetScript("OnEvent", function(self, event, a, b)
	if event == "ADDON_LOADED" then
		if a ~= "ShaggyHub" then return end
		ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
		local d = type(ShaggyHubDB.errors) == "table" and ShaggyHubDB.errors or {}
		ShaggyHubDB.errors = d
		d.list = type(d.list) == "table" and d.list or {}
		d.session = (tonumber(d.session) or 0) + 1
		if d.popup == nil then d.popup = false end
		if d.chat == nil then d.chat = true end
		session = d.session
		db = d
		-- another addon may have put its own handler in since: ours goes back on top, and passes on to the game
		if geterrorhandler() ~= Handler then seterrorhandler(Handler) end
		for _, e in ipairs(early) do e.session = session Store(e) end
		if #early > 0 then Print("|cffff6060" .. #early .. " error" .. (#early == 1 and "" or "s") .. " caught|r while loading. |cffffd100/shub errors|r shows them.") end
		early = {}
	elseif (event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN") and db then
		Record(string.format("%s: %s tried to call %s", event == "ADDON_ACTION_BLOCKED" and "Blocked action" or "Forbidden action",
			tostring(a), tostring(b)), debugstack and debugstack(2) or "", "", "blocked", tostring(a))
	end
end)

-- ------------------------------------------------------------------------------------------------
-- for the rest of ShaggyHub
-- ------------------------------------------------------------------------------------------------
-- errors caught this session (counting repeats once)
function E.Count()
	if not db then return #early end
	local n = 0
	for _, e in ipairs(db.list) do if e.session == session then n = n + 1 end end
	return n
end

function E.Total() return db and #db.list or #early end

function E.Report(e)
	local t = {
		"Message: " .. e.msg,
		"Addon: " .. (e.addon or "?"),
		"Time: " .. (e.time or "?"),
		"Count: " .. (e.count or 1),
	}
	if e.stack and e.stack ~= "" then t[#t + 1] = "Stack: " .. e.stack end
	if e.locals and e.locals ~= "" then t[#t + 1] = "Locals: " .. e.locals end
	return table.concat(t, "\n")
end

-- ------------------------------------------------------------------------------------------------
-- the window
-- ------------------------------------------------------------------------------------------------
local ROWS, ROW_H = 14, 22
local frame, rows, scroll, edit, selected
local showAll = false
local shown = {}

local function Skin(kind, obj, size)
	if kind == "text" then obj.skinSize = size or 14 end
	return obj
end

local function Short(msg)
	-- the file and line, then what went wrong
	local s = tostring(msg):gsub("^Interface[\\/]AddOns[\\/]", "")
	return s
end

Refresh = function()
	if not frame or not frame:IsShown() or not db then return end
	wipe(shown)
	for _, e in ipairs(db.list) do
		if showAll or e.session == session then shown[#shown + 1] = e end
	end
	local found
	for _, e in ipairs(shown) do if e == selected then found = true end end
	if not found then selected = shown[1] end
	local offset = FauxScrollFrame_GetOffset(scroll) or 0
	for i = 1, ROWS do
		local r, e = rows[i], shown[i + offset]
		r.entry = e
		if e then
			r.count:SetText((e.count or 1) > 1 and ("x" .. e.count) or "")
			r.text:SetText(Short(e.msg))
			if e.kind == "blocked" then r.text:SetTextColor(1, 0.7, 0.3)
			elseif e.session == session then r.text:SetTextColor(1, 0.45, 0.4)
			else r.text:SetTextColor(0.6, 0.6, 0.6) end
			if e == selected then r.sel:Show() else r.sel:Hide() end
			r:Show()
		else
			r:Hide()
		end
	end
	FauxScrollFrame_Update(scroll, #shown, ROWS, ROW_H)
	local text = selected and E.Report(selected) or (showAll and "No errors kept." or "No errors this session.")
	if edit.shownText ~= text then
		edit.shownText = text
		edit:SetText(text)
		edit:SetCursorPosition(0)
		edit:ClearFocus()
	end
	frame.which:SetText(showAll and "Showing: all kept" or "Showing: this session")
	frame.note:SetText(string.format("%d this session, %d kept in all.", E.Count(), E.Total()))
	frame.popup:SetChecked(db.popup and true or false)
	frame.chat:SetChecked(db.chat ~= false)
end

local function Button(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

local function Check(parent, text, onClick, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(24) c:SetHeight(24)
	c.label = Skin("text", c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 14)
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(text)
	c:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(text)
		GameTooltip:AddLine(tip, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return c
end

local PANEL = { bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }

local function Create()
	frame = CreateFrame("Frame", "ShaggyHubErrorsFrame", UIParent)
	frame:SetWidth(860) frame:SetHeight(ROWS * ROW_H + 150)
	frame:SetPoint("CENTER", 0, 20)
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	frame:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	tinsert(UISpecialFrames, "ShaggyHubErrorsFrame")

	local title = Skin("text", frame:CreateFontString(nil, "ARTWORK", "GameFontNormal"), 20)
	title:SetPoint("TOPLEFT", 14, -12)
	title:SetText("ShaggyHub: error log")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	-- left: the errors
	local box = CreateFrame("Frame", nil, frame)
	box:SetPoint("TOPLEFT", 10, -36)
	box:SetWidth(360) box:SetHeight(ROWS * ROW_H + 10)
	box:SetBackdrop(PANEL)
	box:SetBackdropColor(0, 0, 0, 0.5)
	box:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
	scroll = CreateFrame("ScrollFrame", "ShaggyHubErrorsScroll", box, "FauxScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -5)
	scroll:SetPoint("BOTTOMRIGHT", -26, 5)
	scroll:SetScript("OnVerticalScroll", function(self, delta) FauxScrollFrame_OnVerticalScroll(self, delta, ROW_H, Refresh) end)
	rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, box)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 6, -5 - (i - 1) * ROW_H)
		r:SetPoint("RIGHT", box, "RIGHT", -28, 0)
		r:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
		r.sel = r:CreateTexture(nil, "BACKGROUND")
		r.sel:SetAllPoints()
		r.sel:SetTexture(1, 0.82, 0.55, 0.15)
		r.sel:Hide()
		r.count = Skin("text", r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"), 13)
		r.count:SetPoint("RIGHT", -2, 0)
		r.count:SetWidth(34)
		r.count:SetJustifyH("RIGHT")
		r.text = Skin("text", r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 13)
		r.text:SetPoint("LEFT", 2, 0)
		r.text:SetPoint("RIGHT", r.count, "LEFT", -4, 0)
		r.text:SetJustifyH("LEFT")
		r.text:SetHeight(ROW_H)
		if r.text.SetWordWrap then r.text:SetWordWrap(false) end
		r:SetScript("OnClick", function(self) if self.entry then selected = self.entry Refresh() end end)
		r:SetScript("OnEnter", function(self)
			local e = self.entry
			if not e then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
			GameTooltip:SetText(e.addon or "?")
			GameTooltip:AddLine(e.msg, 1, 1, 1, true)
			GameTooltip:AddLine((e.time or "") .. ((e.count or 1) > 1 and ("   " .. e.count .. " times") or ""), 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rows[i] = r
	end

	-- right: the report, plain so it can be copied as it is
	local rbox = CreateFrame("Frame", nil, frame)
	rbox:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, 0)
	rbox:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 6, 0)
	rbox:SetPoint("RIGHT", frame, "RIGHT", -10, 0)
	rbox:SetBackdrop(PANEL)
	rbox:SetBackdropColor(0, 0, 0, 0.5)
	rbox:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
	local es = CreateFrame("ScrollFrame", "ShaggyHubErrorsReportScroll", rbox, "UIPanelScrollFrameTemplate")
	es:SetPoint("TOPLEFT", 8, -8)
	es:SetPoint("BOTTOMRIGHT", -28, 8)
	edit = CreateFrame("EditBox", "ShaggyHubErrorsReport", es)
	edit:SetMultiLine(true)
	edit:SetAutoFocus(false)
	edit:SetFontObject(ChatFontNormal)
	edit:SetWidth(430)
	edit:SetScript("OnEscapePressed", edit.ClearFocus)
	-- the report is for reading and copying: typing puts it back
	edit:SetScript("OnTextChanged", function(self, user)
		if user and self.shownText then self:SetText(self.shownText) self:HighlightText() end
	end)
	edit.noSkin = true
	es:SetScrollChild(edit)
	es:EnableMouse(true)
	es:SetScript("OnMouseDown", function() edit:SetFocus() end)

	-- bottom
	local selectAll = Button(frame, "Select all", 100, function() edit:SetFocus() edit:HighlightText() end)
	selectAll:SetPoint("BOTTOMRIGHT", -12, 62)
	local hint = Skin("text", frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"), 13)
	hint:SetPoint("RIGHT", selectAll, "LEFT", -8, 0)
	hint:SetText("then Ctrl+C to copy")
	local which = Button(frame, "", 190, function() showAll = not showAll FauxScrollFrame_SetOffset(scroll, 0) Refresh() end)
	which:SetPoint("BOTTOMLEFT", 12, 62)
	frame.which = which
	local del = Button(frame, "Forget this one", 130, function()
		if not selected then return end
		for i, e in ipairs(db.list) do if e == selected then tremove(db.list, i) break end end
		selected = nil
		Refresh()
	end)
	del:SetPoint("LEFT", which, "RIGHT", 6, 0)
	local clear = Button(frame, "Forget all", 100, function()
		wipe(db.list)
		selected = nil
		Refresh()
		if ShaggyHub and ShaggyHub.Refresh then ShaggyHub.Refresh() end
	end)
	clear:SetPoint("LEFT", del, "RIGHT", 6, 0)

	frame.popup = Check(frame, "Also show the game's error window", function(v) db.popup = v end,
		"The game's own window pops up for each error, as it does without the log (when \"Display Lua Errors\" is on in the game's Help options). Off: errors are only kept here.")
	frame.popup:SetPoint("BOTTOMLEFT", 10, 32)
	frame.chat = Check(frame, "Say so in chat", function(v) db.chat = v end,
		"One line in chat the first time an error is caught.")
	frame.chat:SetPoint("LEFT", frame.popup, "RIGHT", 280, 0)

	frame.note = Skin("text", frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 14)
	frame.note:SetPoint("BOTTOMLEFT", 14, 14)

	frame:SetScript("OnShow", function() selected = nil Refresh() end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, frame) end
end

function ShaggyHubErrors_Toggle()
	if not db then return end
	if not frame then Create() end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end
