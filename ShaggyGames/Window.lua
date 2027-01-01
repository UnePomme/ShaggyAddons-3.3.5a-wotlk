--[[
	ShaggyGames: the window (/sgames). On the left the players who have ShaggyGames (click one, then "Invite", or
	double-click); on the right the games to pick from and the board. Each game draws its own board (game.view).
]]
local SG = ShaggyGames

local WHITE = SG.WHITE
local LIST_W, LIST_ROWS, ROW_H = 210, 18, 20      -- (the buttons under the board and the list must fit their words)
local VIA = { guild = "guild", group = "group", friend = "friend", realm = "realm" }
local LEVELS = { "Easy", "Normal", "Hard" }

local win, room, note, status, sub, rows, checks, tabs = nil, nil, nil, nil, nil, {}, {}, {}
local selected, offset = nil, 0
local inviteBtn, giveBtn, levelBtn, emptyText, ignoredBtn, menuFrame
local Tip, Button = SG.Tip, SG.Button

-- the board ---------------------------------------------------------------------------------------------
local previews = {}
-- what is on the board: the match, or the game picked, set up and waiting
local function OnBoard()
	local m = SG.match
	if m and m.g then return m end
	local game = m and m.game or SG.games[SG.DB().game]
	if not previews[game.id] then previews[game.id] = { game = game, g = game.New(), me = 1, state = "none" } end
	return previews[game.id]
end

local function DrawBoard()
	local m = OnBoard()
	for _, game in ipairs(SG.gameList) do
		local v = game.view
		if game == m.game then
			if not v.made then
				v.made = v.Create(room)
				if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, v.made) end
			end
			v.made:Show()
			v.Draw(m)
		elseif v.made then
			v.made:Hide()
		end
	end
end

-- another game can be picked unless one is under way
local function Locked() return SG.match and (SG.match.state == "play" or SG.match.state == "asking") end
local function Tabs()
	local id = OnBoard().game.id
	for _, t in ipairs(tabs) do
		if t.id == id then t.sel:Show() t.text:SetTextColor(1, 0.82, 0)
		else
			t.sel:Hide()
			if Locked() then t.text:SetTextColor(0.45, 0.45, 0.45) else t.text:SetTextColor(0.85, 0.85, 0.85) end
		end
	end
end

-- the words above the board -----------------------------------------------------------------------------
local function Words()
	local m = SG.match
	local db = SG.DB()
	if not m then
		status:SetText(SG.games[db.game].name)
		note:SetText("")
		sub:SetText("Invite a player on the left, or play the computer.")
		giveBtn:Hide()
		return
	end
	note:SetText("")
	local them = m.opp or "The computer"
	local text
	if m.state == "asking" then
		text = "Waiting for " .. them .. " to answer..."
	elseif m.state == "play" then
		local hex = m.game.hex or { "ffffffff", "ffffffff" }
		text = m.game.Status and m.game.Status(m.g, m) or (m.g.turn == m.me and ("|c" .. hex[m.me] .. "Your turn|r")
			or ("|c" .. hex[3 - m.me] .. them .. " is thinking...|r"))
		local say = m.game.Say and m.game.Say(m.g, m)
		note:SetText(say or "")
	else
		text = (m.result == "won" and "|cff40ff40You won!|r") or (m.result == "lost" and ("|cffff5040" .. them .. " won.|r"))
			or (m.result == "draw" and "A draw.") or (m.note or "Game over.")
		if m.result and m.note then text = text .. "  |cffbbbbbb" .. m.note .. "|r" end
	end
	status:SetText(text)
	local w, l, d = SG.Record(m.opp, m.level, m.game.id)
	local line = ("You %d  -  %s %d"):format(w, m.opp or ("the computer (" .. LEVELS[m.level or db.level]:lower() .. ")"), l)
	if d > 0 then line = line .. ("  -  draws %d"):format(d) end
	if m.g and m.game.colors then line = "You are |c" .. m.game.hex[m.me] .. m.game.colors[m.me] .. "|r.   " .. line end
	sub:SetText(line)
	giveBtn:Show()
	giveBtn:SetText((m.state == "asking" and "Cancel") or (m.state == "play" and "Give up") or "Play again")
end

-- the players -------------------------------------------------------------------------------------------
local function Players()
	local list = SG.PlayerList()
	if offset > math.max(0, #list - LIST_ROWS) then offset = math.max(0, #list - LIST_ROWS) end
	local found = false
	for i, r in ipairs(rows) do
		local p = list[i + offset]
		if p then
			r.player = p.name
			r.name:SetText(p.name)
			r.via:SetText(p.busy and "playing" or (VIA[p.via] or ""))
			if p.busy then r.name:SetTextColor(0.55, 0.55, 0.55) else r.name:SetTextColor(1, 0.82, 0) end
			if p.name == selected then found = true r.sel:Show() else r.sel:Hide() end
			r:Show()
		else
			r.player = nil
			r:Hide()
		end
	end
	-- the one you picked may have scrolled out of sight; only when they have gone is the pick dropped
	if selected and not found then
		for _, p in ipairs(list) do if p.name == selected then found = true end end
		if not found then selected = nil end
	end
	if #list == 0 then emptyText:Show() else emptyText:Hide() end
	local n = #SG.IgnoredList()
	if n > 0 then
		ignoredBtn.text:SetText("ignored: " .. n)
		ignoredBtn:SetWidth(ignoredBtn.text:GetStringWidth() + 8)
		ignoredBtn:Show()
	else
		ignoredBtn:Hide()
	end
	if selected then inviteBtn:Enable() else inviteBtn:Disable() end
end

-- the count against a player, game by game
local function Tally(name)
	local out = ""
	for _, game in ipairs(SG.gameList) do
		local w, l, d = SG.Record(name, nil, game.id)
		if w + l + d > 0 then out = out .. ("%s: you %d, %s %d%s\n"):format(game.name, w, name, l, d > 0 and (", draws " .. d) or "") end
	end
	return out
end

-- right-click on a name
local function PlayerMenu(name)
	if not name then return end
	EasyMenu({
		{ text = name, isTitle = true, notCheckable = true },
		{ text = "Invite", notCheckable = true, func = function() SG.Invite(name) end },
		{ text = "Ignore", notCheckable = true, func = function()
			SG.Ignore(name, true)
			SG.Print(name .. " is ignored: off your list, and their invitations are turned away. Click \"ignored\" above the list to undo it.")
		end },
		{ text = CANCEL or "Cancel", notCheckable = true, func = function() end },
	}, menuFrame, "cursor", 0, 0, "MENU")
end

-- the ignored: click one to bring them back
local function IgnoredMenu()
	local m = { { text = "Ignored (click to bring back)", isTitle = true, notCheckable = true } }
	for _, name in ipairs(SG.IgnoredList()) do
		m[#m + 1] = { text = name, notCheckable = true, func = function() SG.Ignore(name, false) end }
	end
	m[#m + 1] = { text = CANCEL or "Cancel", notCheckable = true, func = function() end }
	EasyMenu(m, menuFrame, "cursor", 0, 0, "MENU")
end

local function Refresh()
	if not win or not win:IsShown() then return end
	local db = SG.DB()
	for _, c in ipairs(checks) do c:SetChecked(db[c.key] and true or false) end
	levelBtn:SetText(LEVELS[db.level] or LEVELS[2])
	Tabs()
	Players()
	Words()
	DrawBoard()
end

local told
function SG.OnChanged(what, a, b, c)
	local m = SG.match
	if what == "start" then
		told = nil
		if m.game.view.made then m.game.view.Reset() end
	end
	if not win or not win:IsShown() then
		-- the window is closed, and the other player waits for you
		if what == "match" and m and m.opp and SG.Waiting() and m.g.moves ~= told then
			told = m.g.moves
			if m.g.moves > 0 then
				SG.Print(m.game.name .. ": your turn against " .. m.opp .. ". |cffffd100/sgames|r")
				SG.Sound("TellMessage")
			end
		end
		return
	end
	if what == "players" then Players()
	elseif what == "moved" then if m.game.view.made then m.game.view.Moved(a, b, c) end
	elseif what ~= "start" then Words() Tabs() DrawBoard() Players() end
end

-- building it -------------------------------------------------------------------------------------------
local function Check(x, y, key, label, tip, after)
	local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("BOTTOMLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label.skinSize = 13
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	c.key = key
	c:SetScript("OnClick", function(self)
		SG.DB()[key] = self:GetChecked() and true or false
		if after then after() end
	end)
	c:SetScript("OnEnter", function(self) Tip(self, label, tip) end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	checks[#checks + 1] = c
	return c
end

local function Create()
	local boardX = 14 + LIST_W + 16
	win = CreateFrame("Frame", "ShaggyGamesWindow", UIParent)
	win:SetWidth(boardX + SG.BOARD + 14) win:SetHeight(108 + SG.BOARD + 48)
	win:SetPoint("CENTER", 0, 30)
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	win:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win:Hide()
	tinsert(UISpecialFrames, "ShaggyGamesWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyGames")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	-- the players
	local head = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	head.skinSize = 15
	head:SetPoint("TOPLEFT", 16, -46)
	head:SetText("Players")
	menuFrame = CreateFrame("Frame", "ShaggyGamesMenu", UIParent, "UIDropDownMenuTemplate")
	ignoredBtn = CreateFrame("Button", nil, win)
	ignoredBtn:SetHeight(16) ignoredBtn:SetWidth(70)
	ignoredBtn:SetPoint("TOPRIGHT", win, "TOPLEFT", 14 + LIST_W, -47)
	ignoredBtn.text = ignoredBtn:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	ignoredBtn.text.skinSize = 11
	ignoredBtn.text:SetPoint("RIGHT", -2, 0)
	ignoredBtn:SetScript("OnClick", IgnoredMenu)
	ignoredBtn:SetScript("OnEnter", function(self) Tip(self, "Ignored players", "Click to see them and bring one back.") end)
	ignoredBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	ignoredBtn:Hide()
	local listTop = -66
	local pane = CreateFrame("Frame", nil, win)
	pane:SetWidth(LIST_W) pane:SetHeight(LIST_ROWS * ROW_H + 4)
	pane:SetPoint("TOPLEFT", 14, listTop + 2)
	pane.back = pane:CreateTexture(nil, "BACKGROUND")
	pane.back:SetTexture(WHITE)
	pane.back:SetAllPoints()
	pane.back:SetVertexColor(0, 0, 0, 0.45)
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", function(self, delta)
		offset = math.max(0, offset - delta)
		Players()
	end)
	emptyText = pane:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	emptyText.skinSize = 12
	emptyText:SetPoint("TOPLEFT", 8, -10)
	emptyText:SetWidth(LIST_W - 16)
	emptyText:SetJustifyH("LEFT")
	emptyText:SetText("Nobody yet.")
	for i = 1, LIST_ROWS do
		local r = CreateFrame("Button", nil, pane)
		r:SetWidth(LIST_W - 4) r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 2, -2 - (i - 1) * ROW_H)
		r.sel = r:CreateTexture(nil, "BACKGROUND")
		r.sel:SetTexture(WHITE)
		r.sel:SetAllPoints()
		r.sel:SetVertexColor(1, 0.82, 0, 0.18)
		r.hl = r:CreateTexture(nil, "HIGHLIGHT")
		r.hl:SetTexture(WHITE)
		r.hl:SetAllPoints()
		r.hl:SetVertexColor(1, 1, 1, 0.10)
		r.name = r:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		r.name.skinSize = 13
		r.name:SetPoint("LEFT", 5, 0)
		r.name:SetJustifyH("LEFT")
		r.via = r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		r.via.skinSize = 11
		r.via:SetPoint("RIGHT", -5, 0)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r:SetScript("OnClick", function(self, mouse)
			selected = self.player
			Players()
			if mouse == "RightButton" then PlayerMenu(self.player) end
		end)
		r:SetScript("OnDoubleClick", function(self, mouse)
			if mouse == "RightButton" then return end
			selected = self.player
			Players()
			if selected then SG.Invite(selected) end
		end)
		r:SetScript("OnEnter", function(self)
			if not self.player then return end
			Tip(self, self.player, Tally(self.player) .. "Double-click to invite. Right-click for more.")
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rows[i] = r
	end
	inviteBtn = Button(win, "Invite", 100, function() if selected then SG.Invite(selected) end end,
		"Asks the player you picked for the game picked on the right.")
	inviteBtn:SetPoint("TOPLEFT", pane, "BOTTOMLEFT", 0, -6)
	local again = Button(win, "Refresh", 106, function() SG.Hello(true) end,
		"Asks who is there: your guild, your group, your friends and (if ticked below) the realm.")
	again:SetPoint("LEFT", inviteBtn, "RIGHT", 4, 0)
	Check(12, 54, "lobby", "Across the realm", "Finds players with ShaggyGames who are not in your guild, group or friends list. It joins the chat channel the Shaggy addons share, ShaggyAddons, to do it (nothing of it shows in your chat).", function() SG.Lobby() Players() end)
	Check(12, 34, "invites", "Take invitations", "Others may invite you to a game. Never while you are fighting.")
	Check(12, 14, "sound", "Sounds")

	-- the words
	status = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	status.skinSize = 17
	status:SetPoint("TOPLEFT", boardX, -66)
	status:SetWidth(SG.BOARD) status:SetJustifyH("LEFT")
	note = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	note.skinSize = 13
	note:SetPoint("TOPRIGHT", win, "TOPLEFT", boardX + SG.BOARD, -68)
	note:SetTextColor(0.85, 0.82, 0.72)
	sub = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	sub.skinSize = 12
	sub:SetPoint("TOPLEFT", boardX, -90)
	sub:SetWidth(SG.BOARD) sub:SetJustifyH("LEFT")

	-- the games
	local each = SG.BOARD / #SG.gameList
	for i, game in ipairs(SG.gameList) do
		local t = CreateFrame("Button", nil, win)
		t:SetWidth(each - 2) t:SetHeight(20)
		t:SetPoint("TOPLEFT", boardX + (i - 1) * each, -38)
		t.id = game.id
		t.back = SG.Plain(t, "BACKGROUND", 0, 0, 0, 0.45)
		t.back:SetAllPoints()
		t.sel = SG.Plain(t, "BORDER", 1, 0.82, 0, 0.20)
		t.sel:SetAllPoints()
		t.hl = t:CreateTexture(nil, "HIGHLIGHT")
		t.hl:SetTexture(WHITE)
		t.hl:SetAllPoints()
		t.hl:SetVertexColor(1, 1, 1, 0.10)
		t.text = t:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		t.text.skinSize = 12
		t.text:SetPoint("CENTER")
		t.text:SetText(game.name)
		t:SetScript("OnClick", function(self)
			if self.id == OnBoard().game.id then return end
			if Locked() then SG.Print("finish (or give up) this game first.") SG.Sound("igQuestFailed") return end
			SG.match = nil
			SG.DB().game = self.id
			SG.Sound("igMainMenuOptionCheckBoxOn")
			SG.Changed("match")
		end)
		tabs[i] = t
	end
	-- the board
	room = CreateFrame("Frame", nil, win)
	room:SetWidth(SG.BOARD) room:SetHeight(SG.BOARD)
	room:SetPoint("TOPLEFT", boardX, -108)

	-- under the board
	local comp = Button(win, "Computer", 134, function() SG.PlayComputer() end,
		"Starts a game against the computer, to practise or to pass the time. You take turns going first.")
	comp:SetPoint("BOTTOMLEFT", boardX, 14)
	levelBtn = Button(win, "Normal", 112, function()
		local db = SG.DB()
		db.level = db.level % 3 + 1
		levelBtn:SetText(LEVELS[db.level])
	end, "How well the computer plays: easy, normal or hard. It counts from the next game.")
	levelBtn:SetPoint("LEFT", comp, "RIGHT", 4, 0)
	giveBtn = Button(win, "Give up", 138, function()
		local m = SG.match
		if not m then return end
		if m.state == "over" then SG.Rematch() else SG.GiveUp() end
	end)
	giveBtn:SetPoint("LEFT", levelBtn, "RIGHT", 4, 0)

	local asked = -99
	win:SetScript("OnShow", function()
		Refresh()
		-- who is there? (not more than twice a minute)
		if GetTime() - asked > 30 then asked = GetTime() SG.Hello(true) end
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SG.ToggleWindow(open)
	if not win then Create() end
	if win:IsShown() then
		if not open then win:Hide() end
	else
		win:Show()
	end
end
