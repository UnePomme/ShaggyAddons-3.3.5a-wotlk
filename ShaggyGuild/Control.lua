--[[
	ShaggyGuild: the page "Control", for the guild master: the ranks, what each may do, and what it may take out of the bank.
	What you change is held here until Save; the game is told everything about the rank at once.
	And ShaggyGuild in place of the game's own guild window: whatever would open that one opens this one.
]]
local SG = ShaggyGuild
if not SG or SG.MakeControl then return end
local K = SG.Kit
-- the game's numbers for the rights, in the order they are shown (15 and 16: money from the bank)
local RIGHTS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 13, 10, 11, 12, 17 }
local MOST_RANKS, FEWEST_RANKS = 10, 5
local page, list
local at = 2
local small, bank                       -- no room for everything side by side: the bank tabs take turns with the rights
local edit, dirty = {}, {}

function SG.IsMaster() return IsInGuild() and IsGuildLeader() and true or false end

-- what the game has for a rank (1: the guild master)
local function Load(r)
	GuildControlSetRank(r)
	local e = { name = GuildControlGetRankName(r) or "", flags = {}, tabs = {} }
	for k, v in ipairs({ (function(...) local t = {} for i = 1, select("#", ...) do t[i] = select(i, ...) and true or false end return unpack(t) end)(GuildControlGetRankFlags()) }) do e.flags[k] = v end
	e.gold = math.max(0, GetGuildBankWithdrawLimit() or 0)
	for t = 1, GetNumGuildBankTabs() or 0 do
		local view, put, text, n = GetGuildBankTabPermissions(t)
		e.tabs[t] = { view and true or false, put and true or false, text and true or false, n = math.max(0, n or 0) }
	end
	return e
end
local function Save(r)
	local e = edit[r]
	local name = strtrim(e.name)
	if name == "" then SG.Print("a rank needs a name.") return end
	GuildControlSetRank(r)
	if r > 1 then
		for id = 1, 17 do if id ~= 14 and e.flags[id] ~= nil then GuildControlSetRankFlag(id, e.flags[id] and 1 or nil) end end
		SetGuildBankWithdrawLimit(e.gold)
		for t, x in ipairs(e.tabs) do
			for id = 1, 3 do SetGuildBankTabPermissions(t, id, x[id] and 1 or 0) end
			SetGuildBankTabWithdraw(t, x.n)
		end
	end
	GuildControlSaveRank(name)
	dirty[r] = nil
	SG.Print("the rank " .. name .. " is saved.")
	SG.Ask(1)
	SG.Changed()
end
local function Touch() dirty[at] = true SG.Redraw() end

local function Count()
	local n = {}
	for _, r in ipairs(SG.list) do n[r.ri + 1] = (n[r.ri + 1] or 0) + 1 end
	return n
end

StaticPopupDialogs["SHAGGYGUILD_ADDRANK"] = { text = "The name of the new rank:\n\nIt is added as the lowest one.", button1 = ACCEPT, button2 = CANCEL, timeout = 0, whileDead = 1, hideOnEscape = 1,
	hasEditBox = 1, maxLetters = 15,
	OnShow = function(self) self.editBox:SetText("") self.editBox:SetFocus() end,
	OnAccept = function(self) SG.AddRank(self.editBox:GetText()) end,
	EditBoxOnEnterPressed = function(self) SG.AddRank(self:GetText()) self:GetParent():Hide() end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end }
StaticPopupDialogs["SHAGGYGUILD_DELRANK"] = { text = "Remove the lowest rank, %s?", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1, showAlert = 1,
	OnAccept = function(self)
		local n = GuildControlGetNumRanks()
		-- (only the one that was asked about)
		if n <= FEWEST_RANKS or GuildControlGetRankName(n) ~= self.data or (Count()[n] or 0) > 0 then return end
		GuildControlDelRank(self.data)
		edit[n], dirty[n] = nil, nil
		SG.Ask(1)
		SG.Later("draw", 1, SG.Redraw)
	end }
function SG.AddRank(name)
	name = strtrim(name or "")
	if name == "" or not SG.IsMaster() or GuildControlGetNumRanks() >= MOST_RANKS then return end
	GuildControlAddRank(name)
	SG.Ask(1)
	SG.Later("draw", 1, SG.Redraw)
end

local function Draw()
	if not SG.IsMaster() then return end
	local n, ranks = Count(), {}
	local top = GuildControlGetNumRanks() or 0
	if at > top then at = 1 end
	for r = 1, top do ranks[r] = { r = r, name = GuildControlGetRankName(r) or "", n = n[r] or 0 } end
	for r in pairs(edit) do if r > top then edit[r], dirty[r] = nil, nil end end
	if not dirty[at] or not edit[at] then edit[at] = Load(at) end
	local e, master = edit[at], at == 1
	list:Set(ranks)
	if page.name:GetText() ~= e.name then page.name:SetText(e.name) page.name:SetCursorPosition(0) end
	local function Put(t, on, may)
		t:SetChecked(on and true or false)
		if may then t:Enable() t:SetAlpha(1) else t:Disable() t:SetAlpha(0.45) end
	end
	local function Number(b, v, may)
		b.may = may
		if tonumber(b:GetText()) ~= v and not (b:HasFocus() and b:GetText() == "") then b:SetText(tostring(v)) b:SetCursorPosition(0) end
		b:EnableMouse(may and true or false)
		b:SetAlpha(may and 1 or 0.45)
		if not may then b:ClearFocus() end
	end
	for id, t in pairs(page.ticks) do Put(t, master or e.flags[id], not master) end
	Number(page.gold, e.gold, not master and (e.flags[15] or e.flags[16]))
	for t, row in ipairs(page.tabs) do
		local x = e.tabs[t]
		for _, w in ipairs(row) do if x and (not small or bank) then w:Show() else w:Hide() end end
		if x then
			row.name:SetText(GetGuildBankTabInfo(t) or "Tab " .. t)
			for id = 1, 3 do Put(row[id], master or x[id], not master and (id == 1 or x[1])) end
			Number(row.n, x.n, not master and x[1])
		else row.name:SetText(t == 1 and "|cff999999The guild has no bank tabs.|r" or "") end
	end
	page.word:SetText(master and small and "Only the name" or master and "The guild master may always do everything. Only the name can be changed." or dirty[at] and "|cffffd100Not saved yet.|r" or "")
	if dirty[at] then page.save:Enable() page.undo:Enable() else page.save:Disable() page.undo:Disable() end
	if master then page.same:Disable() else page.same:Enable() end
	if top < MOST_RANKS then page.add:Enable() else page.add:Disable() end
	if top > FEWEST_RANKS and (n[top] or 0) == 0 then page.del:Enable() else page.del:Disable() end
end

function SG.MakeControl(window)
	page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()
	page.ticks, page.tabs = {}, {}
	list = K.List(page, {
		{ "Rank", 132, function(x) return (dirty[x.r] and "|cffffd100*|r " or "") .. x.name end },
		{ "Members", 62, function(x) return tostring(x.n) end, nil, true },
	}, { x = 14, y = -46, rows = MOST_RANKS, height = 20, click = function(x) page.name:ClearFocus() page.gold:ClearFocus() at = x.r SG.Redraw() end, picked = function(x) return x.r == at end })
	page.add = K.Button(page, "Add rank", 96, function() StaticPopup_Show("SHAGGYGUILD_ADDRANK") end, "A new lowest rank. A guild can have ten.")
	page.add:SetPoint("TOPLEFT", 14, -274)
	page.del = K.Button(page, "Remove", 88, function()
		local name = GuildControlGetRankName(GuildControlGetNumRanks())
		local d = StaticPopup_Show("SHAGGYGUILD_DELRANK", name)
		if d then d.data = name end
	end, "Removes the lowest rank. The game wants at least five, and nobody may have the rank.")
	page.del:SetPoint("LEFT", page.add, "RIGHT", 4, 0)

	local function Head(words, x, y)
		local t = K.Text(page, 15, words)
		t:SetPoint("TOPLEFT", x, y)
		t:SetTextColor(1, 0.82, 0)
		return t
	end
	local X, X2 = 240, 580
	local label = Head("Name", X, -48)
	page.name = CreateFrame("EditBox", "ShaggyGuildRankName", page, "InputBoxTemplate")
	page.name:SetWidth(170) page.name:SetHeight(20)
	page.name:SetAutoFocus(false)
	page.name:SetMaxLetters(15)
	page.name:SetFontObject("GameFontHighlightSmall")
	page.name:SetPoint("LEFT", label, "RIGHT", 14, 0)
	page.name:SetScript("OnTextChanged", function(self)
		local e = edit[at]
		if e and self:GetText() ~= e.name then e.name = self:GetText() Touch() end
	end)
	page.name:SetScript("OnEnterPressed", page.name.ClearFocus)
	page.name:SetScript("OnEscapePressed", page.name.ClearFocus)

	page.may = Head("This rank may", X, -78)
	local function Right(id, x, y)
		local t = K.Tick(page, rawget(_G, "GUILDCONTROL_OPTION" .. id) or "?", function() return edit[at] and (at == 1 or edit[at].flags[id]) end, function(v)
			edit[at].flags[id] = v
			Touch()
		end, rawget(_G, "GUILDCONTROL_OPTION" .. id .. "_TOOLTIP"))
		t:SetPoint("TOPLEFT", x, y)
		page.ticks[id] = t
	end
	for k, id in ipairs(RIGHTS) do Right(id, X - 2 + (k - 1) % 2 * 160, -98 - math.floor((k - 1) / 2) * 23) end
	page.money = Head("Money from the bank", X, -270)
	Right(16, X - 2, -290)
	Right(15, X + 158, -290)
	local function Number(name, w, most, set)
		local b = CreateFrame("EditBox", name, page, "InputBoxTemplate")
		b:SetWidth(w) b:SetHeight(20)
		b:SetAutoFocus(false)
		b:SetNumeric(true)
		b:SetMaxLetters(most)
		b:SetFontObject("GameFontHighlightSmall")
		b:SetScript("OnTextChanged", function(self)
			local v = tonumber(self:GetText())
			if self.may and v and edit[at] then set(v) end
		end)
		b:SetScript("OnEnterPressed", b.ClearFocus)
		b:SetScript("OnEscapePressed", b.ClearFocus)
		b:SetScript("OnEditFocusLost", function() SG.Changed() end)
		return b
	end
	local g = K.Text(page, 13, "Gold a day")
	page.aday = g
	page.gold = Number("ShaggyGuildRankGold", 90, 9, function(v) if edit[at].gold ~= v then edit[at].gold = v Touch() end end)
	page.gold:SetPoint("LEFT", g, "RIGHT", 14, 0)

	page.banks = Head("Bank tabs", X2, -48)
	page.heads = {}
	for k, w in ipairs({ { "See", 138 }, { "Put in", 178 }, { "Text", 230 }, { "Stacks a day", 272 } }) do
		local t = K.Text(page, 13, w[1])
		page.heads[k] = { t, w[2] }
		t:SetTextColor(0.65, 0.65, 0.65)
	end
	for t = 1, 6 do
		local row, y = {}, -98 - (t - 1) * 28
		row.name = K.Text(page, 13)
		row.name:SetWidth(134) row.name:SetHeight(16)
		row.name:SetJustifyH("LEFT")
		for id, x in ipairs({ 138, 184, 232 }) do
			row[id] = K.Tick(page, "", function() local e = edit[at] return e and e.tabs[t] and (at == 1 or e.tabs[t][id]) end, function(v)
				local tab = edit[at].tabs[t]
				tab[id] = v
				-- (who may not see a tab may not use it)
				if id == 1 and not v then tab[2], tab[3] = false, false end
				Touch()
			end)
			row[id].x = x
			K.Tip(row[id], id == 1 and "See" or id == 2 and "Put in" or "Text", id == 1 and "May look into this tab." or id == 2 and "May put items into this tab." or "May change this tab's text.")
		end
		row.n = Number("ShaggyGuildRankStacks" .. t, 60, 9, function(v) local tab = edit[at].tabs[t] if tab and tab.n ~= v then tab.n = v Touch() end end)
		row.n.x, row.y = 280, y
		row[4] = row.n
		page.tabs[t] = row
	end

	page.save = K.Button(page, "Save", 80, function() page.name:ClearFocus() Save(at) end)
	page.save:SetPoint("BOTTOMLEFT", X, 16)
	page.undo = K.Button(page, "Undo", 80, function() dirty[at] = nil page.name:ClearFocus() SG.Redraw() end, "As it was.")
	page.undo:SetPoint("LEFT", page.save, "RIGHT", 4, 0)
	page.same = K.Button(page, "Same as", 90, function(self)
		local items = { { text = "The same rights as", isTitle = 1, notCheckable = 1 } }
		for r = 2, GuildControlGetNumRanks() do
			if r ~= at then
				items[#items + 1] = { text = GuildControlGetRankName(r), notCheckable = 1, func = function()
					local e = Load(r)
					e.name = edit[at].name
					edit[at] = e
					Touch()
				end }
			end
		end
		SG.Menu(self, items)
	end, "Takes over everything another rank may do. The name stays, and nothing is done before Save.")
	page.same:SetPoint("LEFT", page.undo, "RIGHT", 4, 0)
	page.word = K.Text(page, 13)
	page.word:SetPoint("LEFT", page.same, "RIGHT", 14, 0)
	page.turn = K.Button(page, "Bank tabs", 100, function(self)
		bank = not bank
		self:SetText(bank and "Rights" or "Bank tabs")
		page.Look()
		SG.Redraw()
	end)
	page.turn:SetPoint("TOPLEFT", 496, -45)
	-- what is where, and what is shown
	local low
	function page.Look()
		local x2 = small and X or X2
		page.banks:SetPoint("TOPLEFT", x2, small and -78 or -48)
		for _, h in ipairs(page.heads) do h[1]:SetPoint("TOPLEFT", x2 + h[2], -78) end
		for _, row in ipairs(page.tabs) do
			row.name:SetPoint("TOPLEFT", x2, row.y - 4)
			for id = 1, 3 do row[id]:SetPoint("TOPLEFT", x2 + row[id].x, row.y) end
			row.n:SetPoint("TOPLEFT", x2 + row.n.x, row.y - 1)
		end
		for k, id in ipairs(RIGHTS) do page.ticks[id]:SetPoint("TOPLEFT", X - 2 + (k - 1) % 2 * 160, -98 - math.floor((k - 1) / 2) * (low and 20 or 23)) end
		page.ticks[16]:SetPoint("TOPLEFT", X - 2, low and -246 or -290)
		page.ticks[15]:SetPoint("TOPLEFT", low and X + 66 or X + 158, low and -246 or -290)
		page.aday:SetPoint("TOPLEFT", low and X + 150 or X, low and -250 or -322)
		local function Seen(on, ...) for _, o in ipairs({ ... }) do if on then o:Show() else o:Hide() end end end
		local rights, tabs = not small or not bank, not small or bank
		Seen(rights, page.may, page.aday, page.gold)
		Seen(rights and not low, page.money)
		for _, t in pairs(page.ticks) do Seen(rights, t) end
		Seen(tabs, page.banks)
		for _, h in ipairs(page.heads) do Seen(tabs, h[1]) end
		for _, row in ipairs(page.tabs) do Seen(tabs, row.name) end
		Seen(small, page.turn)
	end
	function page.Fit(dw, dh, w, h)
		small, low = w < 930, h < 385
		page.word:SetWidth(w - 526)
		page.Look()
	end
	page.word:SetHeight(16)
	page.word:SetJustifyH("LEFT")
	page.Draw = Draw
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, page) end
	SG.control, SG.controlList = page, list
	return page
end

-- ------------------------------------------------------------------------------------------------
-- in place of the game's guild window
-- The Guild tab of the social window and the key for the guild open ShaggyGuild, and the social window goes away. It is set
-- back to the page it showed before, so that Friends, Who, Chat and Raid open as they always did.
-- ------------------------------------------------------------------------------------------------
SG.On("PLAYER_LOGIN", function()
	if not (GuildFrame and FriendsFrame and HideUIPanel and PanelTemplates_SetTab) then return end
	local up, tab = false, 1
	local watch = CreateFrame("Frame", nil, FriendsFrame)
	watch:SetScript("OnUpdate", function()
		up = true
		local now = FriendsFrame.selectedTab
		if now and now ~= 3 then tab = now end
	end)
	watch:SetScript("OnHide", function() up = false end)
	local asked
	-- (the social window on another page takes its turn again: this one closes)
	FriendsFrame:HookScript("OnShow", function()
		if SG.DB().beside ~= false and not asked and FriendsFrame.selectedTab ~= 3 and SG.IsOpen() then SG.window:Hide() end
	end)
	GuildFrame:HookScript("OnShow", function()
		if SG.DB().beside == false or not IsInGuild() or asked then return end
		-- (the social window was up: its tab was clicked. If not, it was the key for the guild, which also closes)
		asked = up and "open" or "turn"
		-- (when the game is done opening it, and still before it is drawn)
		SG.Later("social", 0, function()
			local how = asked
			asked = nil
			if not GuildFrame:IsVisible() then return end
			HideUIPanel(FriendsFrame)
			PanelTemplates_SetTab(FriendsFrame, tab)
			if how == "turn" or not SG.IsOpen() then ShaggyGuild_Toggle() end
		end)
	end)
end)
