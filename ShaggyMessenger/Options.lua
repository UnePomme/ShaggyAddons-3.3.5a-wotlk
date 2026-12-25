-- ShaggyMessenger: the settings window (/sme options, or the gear in the messenger) and the slash command
local SME = ShaggyMessenger
if not SME or SME.optionsLoaded then return end
SME.optionsLoaded = true

local win
local checks, pickers = {}, {}

local function Apply()
	local db = SME.DB()
	SME.messengerOn = db.messenger and not _G.WIM
	SME.chatOn = db.chat and not _G.Prat
	if SME.ApplyChat then SME.ApplyChat() end
	if SME.RefreshWindow then SME.RefreshWindow() end
end

local function Check(parent, x, y, key, label, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("TOPLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label.skinSize = 14
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	c:SetScript("OnClick", function(self)
		SME.DB()[key] = self:GetChecked() and true or false
		Apply()
	end)
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:SetText(label)
		if tip then GameTooltip:AddLine(tip, 1, 1, 1, true) end
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	c.key = key
	checks[#checks + 1] = c
	return c
end

local function Head(parent, x, y, text)
	local h = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	h.skinSize = 16
	h:SetPoint("TOPLEFT", x, y)
	h:SetText(text)
	return h
end

local function SoundLabel(key)
	for _, s in ipairs(SME.SOUNDS) do if s[1] == key then return s[2] end end
	return "None"
end

-- a button that opens the list of sounds; the one picked is played, also when it is the one already set
local soundMenu
local function Picker(parent, x, y, kind, label)
	local t = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	t.skinSize = 14
	t:SetPoint("TOPLEFT", x, y - 4)
	t:SetText(label)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(176) b:SetHeight(20)      -- wide enough for the longest name, so no button changes size
	b:SetPoint("TOPLEFT", x + 150, y)
	b:SetScript("OnClick", function(self)
		local db = SME.DB()
		soundMenu = soundMenu or CreateFrame("Frame", "ShaggyMessengerSoundMenu", UIParent, "UIDropDownMenuTemplate")
		local m = { { text = label, isTitle = true, notCheckable = true } }
		for _, s in ipairs(SME.SOUNDS) do
			m[#m + 1] = { text = s[2], checked = (db.sound[kind] or "none") == s[1], func = function()
				db.sound[kind] = s[1]
				self:SetText(s[2])
				SME.PlaySound(s[1], true)
			end }
		end
		EasyMenu(m, soundMenu, self, 0, 0, "MENU")
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(label)
		GameTooltip:AddLine("Click for the list of sounds. The one you pick is played.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b.kind = kind
	pickers[#pickers + 1] = b
	return b
end

StaticPopupDialogs["SHAGGYMESSENGER_FORGETALL"] = {
	text = "Forget every conversation of this character?",
	button1 = YES or "Yes", button2 = NO or "No",
	OnAccept = function() SME.ForgetAll() end,
	timeout = 0, hideOnEscape = 1, whileDead = 1, showAlert = 1,
}

local function Create()
	win = CreateFrame("Frame", "ShaggyMessengerOptions", UIParent)
	win:SetWidth(760) win:SetHeight(778)
	win:SetPoint("CENTER", 0, 20)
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
	tinsert(UISpecialFrames, "ShaggyMessengerOptions")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyMessenger settings")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	local x, y, step = 18, -46, -21
	Head(win, x, y, "Messenger") y = y - 22
	Check(win, x, y, "messenger", "Whispers go to the messenger window", "Off: whispers stay in the chat windows as the game shows them.") y = y + step
	Check(win, x, y, "popup", "Open the window when someone whispers", "Off: only the small SME button shows that something is unread.") y = y + step
	Check(win, x, y, "popupCombat", "... also while in combat", "Off: in combat the window stays closed and the SME button shows what is unread.") y = y + step
	Check(win, x, y, "hideInChat", "Hide whispers in the chat windows", "Whispers are shown in the messenger only. Off: in both.") y = y + step
	Check(win, x, y, "takeReply", "Reply key and name clicks open the messenger", "The reply key (R) and \"Whisper\" on a name open the messenger with the cursor in its box. Off: the game's chat box, as usual.") y = y + step
	Check(win, x, y, "history", "Keep conversations between sessions", "The last 200 lines with each person are kept for this character. Off: they are gone when you log out (what is already kept stays until you forget it).") y = y + step
	Check(win, x, y, "stamp", "Time in front of each line", nil) y = y + step
	Check(win, x, y, "gemShow", "Chat gem under the box", "A gem to click, as every proper chat has. It lights up, it goes dark, it says so.") y = y + step
	Check(win, x, y, "diabloFont", "Messages in the Diablo font", "What was said is written in the same font as the rest of the window. Off: the game's chat font.") y = y + step
	do
		-- how big what was said is written
		y = y - 14
		local fs = CreateFrame("Slider", "ShaggyMessengerFontSlider", win, "OptionsSliderTemplate")
		fs:SetPoint("TOPLEFT", x + 8, y)
		fs:SetWidth(250) fs:SetHeight(16)
		fs:SetMinMaxValues(10, 20)
		fs:SetValueStep(1)
		if _G["ShaggyMessengerFontSliderLow"] then _G["ShaggyMessengerFontSliderLow"]:SetText("10") end
		if _G["ShaggyMessengerFontSliderHigh"] then _G["ShaggyMessengerFontSliderHigh"]:SetText("20") end
		local function FontText(v)
			local t = _G["ShaggyMessengerFontSliderText"]
			if t then t:SetText("Size of the messages: " .. v) end
		end
		fs:SetScript("OnValueChanged", function(self, v)
			v = math.floor((v or 14) + 0.5)
			FontText(v)
			if SME.DB().fontSize ~= v then
				SME.DB().fontSize = v
				if SME.RefreshWindow then SME.RefreshWindow() end
			end
		end)
		win.font = fs
		win.fontText = FontText
		y = y - 30
	end
	Check(win, x, y, "tabs", "Tabs for guild, group and channels", "Tabs next to Whispers for guild, party or raid, and each numbered channel you are in: what was said there since you logged in, and a box to answer.") y = y + step
	Check(win, x, y, "levels", "Levels with names", "The level before the name in the chat windows and the messenger, and in the lists of who is there (with the class colour). The game does not send it along with chat: it is asked of the server, a quiet /who every few seconds, for whoever is not known yet. So it can take a moment, and the first line of someone new is without.") y = y + step
	Check(win, x, y, "folderTabs", "Folder tabs that share the room", "The more there are, the narrower they get, with long names cut off (...). Off: the tabs are buttons, and those that do not fit are under \"More\".") y = y + step
	local g = Check(win, x, y, "gamesTab", "ShaggyGames channel, with who is in it", "A tab for the channel where players look for someone to play a game with (ShaggyGames), and at its left everyone who is in it. The channel is joined by itself. Off: no tab, and without ShaggyGames the channel is left.") y = y + step
	g:HookScript("OnClick", function() if SME.GamesTab then SME.GamesTab(SME.DB().gamesTab) end end)
	local w5 = Check(win, x, y, "channelOrder", "Keep my channels in order", "1 General, 2 Trade, 3 LocalDefense, 4 ShaggyGames, 5 World. Channels on another number are left and joined again. The first time on a character the missing ones are joined too; one you leave after that stays left. LookingForGroup and GuildRecruitment go behind these, if you are in them.") y = y + step
	w5:HookScript("OnClick", function() if SME.Order then SME.Order(true) end end)
	Check(win, x, y, "chatButton", "Messenger button on the chat window", "A round button above the chat menu button (the speech bubble): click opens the messenger, and it shows how many whispers are unread.") y = y + step
	Check(win, x, y, "button", "Floating SME button when something is unread", "A small button that appears while the window is closed and whispers are unread, when the button on the chat window is off or hidden. Drag it where you want it.") y = y + step

	y = y - 10
	Head(win, x, y, "Other messengers") y = y - 22
	Check(win, x, y, "net", "Talk to other ShaggyMessenger and WIM users", "Finds out who else runs ShaggyMessenger or WIM (shown in the messenger and in their tooltip) with small hidden addon messages to the people you whisper with, your guild and your group. Off: nothing is sent and nobody is recognised.") y = y + step
	Check(win, x, y, "shareTyping", "Let them see when I am typing", "ShaggyMessenger and WIM users you are whispering with see \"... is typing\". You see theirs either way.") y = y + step
	Check(win, x, y, "tooltip", "Say so in a player's tooltip", "A line such as \"ShaggyMessenger 0.1\" or \"WIM 3.3.7\" in the tooltip of a player known to run one.") y = y + step

	y = y - 10
	Head(win, x, y, "Mentions") y = y - 22
	Check(win, x, y, "mentions", "Watch chat for my name and my words", "Lines with your name or one of the words below are collected under \"Mentions\" in the messenger, and the mention sound plays.") y = y + step
	Check(win, x, y, "mentionName", "My character's name counts", nil) y = y + step
	local wl = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	wl.skinSize = 14
	wl:SetPoint("TOPLEFT", x + 4, y - 6)
	wl:SetText("More words, with commas between:")
	y = y - 24
	local words = CreateFrame("EditBox", "ShaggyMessengerWords", win, "InputBoxTemplate")
	words:SetPoint("TOPLEFT", x + 10, y)
	words:SetWidth(320) words:SetHeight(20)
	words:SetAutoFocus(false)
	words:SetMaxLetters(200)
	words:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	words:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	words:SetScript("OnTextChanged", function(self, user) if user then SME.DB().words = self:GetText() end end)
	win.words = words

	-- right column
	x, y = 400, -46
	Head(win, x, y, "Chat windows") y = y - 22
	Check(win, x, y, "chat", "Tidy the chat windows", "The master switch for everything in this list.") y = y + step
	Check(win, x, y, "timestamps", "Time in front of each line", nil) y = y + step
	Check(win, x, y, "shortChannels", "Short channel names", "[Guild] becomes [G], [Party] [P], [Raid] [R], [2. Trade - City] [2].") y = y + step
	Check(win, x, y, "urls", "Web addresses as links to copy", "Click one to get it in a box, ready for Ctrl+C.") y = y + step
	Check(win, x, y, "copyButton", "Copy button on each chat window", "A small button at the top right of a chat window: its last 200 lines in a box to copy.") y = y + step
	Check(win, x, y, "classColors", "Names in class colours", "Switching this off again takes the game's own chat settings (right-click a chat tab, Settings).") y = y + step
	Check(win, x, y, "sticky", "Stay on the last channel used", "The chat box opens on the channel you last wrote in, also for whispers and numbered channels.") y = y + step
	Check(win, x, y, "arrows", "Arrow keys move in the chat box", "Without holding Alt.") y = y + step
	Check(win, x, y, "tabCycle", "Tab switches the channel", "On an empty chat box Tab goes to the next channel you can use (Shift-Tab: back). With text typed, Ctrl-Tab.") y = y + step
	Check(win, x, y, "wheel", "Mouse wheel scrolls (Shift: page, Ctrl: end)", nil) y = y + step
	Check(win, x, y, "keepChat", "Keep chat through a /reload", "The last 150 lines of each chat window, and the messenger's chat tabs, come back after a /reload (or a log out and in within ten minutes).") y = y + step
	Check(win, x, y, "keepLeft", "Keep the history of channels I left", "A channel you leave keeps its tab in the messenger (greyed) with what was said there. Right-click that tab to join again or to forget it. Off: the tab and its lines go when you leave.") y = y + step
	Check(win, x, y, "duplicates", "Hide repeated lines in public channels", "The same line from the same person in Say, Yell or a numbered channel is shown once in 45 seconds.") y = y + step

	-- how many lines back each chat tab and each whisper conversation goes
	y = y - 16
	local sl = CreateFrame("Slider", "ShaggyMessengerLinesSlider", win, "OptionsSliderTemplate")
	sl:SetPoint("TOPLEFT", x + 8, y)
	sl:SetWidth(250) sl:SetHeight(16)
	sl:SetMinMaxValues(50, 500)
	sl:SetValueStep(10)
	if _G["ShaggyMessengerLinesSliderLow"] then _G["ShaggyMessengerLinesSliderLow"]:SetText("50") end
	if _G["ShaggyMessengerLinesSliderHigh"] then _G["ShaggyMessengerLinesSliderHigh"]:SetText("500") end
	local function SliderText(v)
		local t = _G["ShaggyMessengerLinesSliderText"]
		if t then t:SetText("Messages kept per chat: " .. v) end
	end
	sl:SetScript("OnValueChanged", function(self, v)
		v = math.floor((v or 250) / 10 + 0.5) * 10
		SME.DB().chatLines = v
		SME.DB().keepLines = v
		SliderText(v)
	end)
	sl:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Messages kept per chat")
		GameTooltip:AddLine("How many lines back each chat tab and each whisper conversation goes (50 to 500). Older lines are let go of.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	sl:SetScript("OnLeave", function() GameTooltip:Hide() end)
	win.lines = sl
	win.linesText = SliderText
	y = y - 26

	y = y - 10
	Head(win, x, y, "Sounds") y = y - 22
	Check(win, x, y, "sounds", "Play chat sounds", "A sound when someone else writes in these kinds of chat.") y = y + step
	y = y - 2
	for _, k in ipairs(SME.SOUND_KINDS) do
		Picker(win, x + 6, y, k[1], k[2])
		y = y - 21
	end

	local forget = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	forget:SetWidth(210) forget:SetHeight(22)
	forget:SetPoint("BOTTOMLEFT", 16, 14)
	forget:SetText("Forget all conversations")
	forget:SetScript("OnClick", function() StaticPopup_Show("SHAGGYMESSENGER_FORGETALL") end)
	local note = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	note.skinSize = 13
	note:SetPoint("LEFT", forget, "RIGHT", 12, 0)
	note:SetText("/sme: the messenger.   /sme Name: whisper someone.")

	win:SetScript("OnShow", function()
		local db = SME.DB()
		for _, c in ipairs(checks) do c:SetChecked(db[c.key] and true or false) end
		for _, b in ipairs(pickers) do b:SetText(SoundLabel(db.sound[b.kind])) end
		words:SetText(db.words or "")
		win.lines:SetValue(db.chatLines or 250)
		if win.font then
			win.font:SetValue(db.fontSize or 14)
			win.fontText(db.fontSize or 14)
		end
		win.linesText(db.chatLines or 250)
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function ShaggyMessenger_Options()
	if not win then Create() end
	if win:IsShown() then win:Hide() else win:Show() end
end

SLASH_SHAGGYMESSENGER1 = "/sme"
SLASH_SHAGGYMESSENGER2 = "/shaggymessenger"
SlashCmdList["SHAGGYMESSENGER"] = function(msg)
	msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local low = msg:lower()
	if low == "options" or low == "config" or low == "settings" then
		ShaggyMessenger_Options()
	elseif low == "" then
		ShaggyMessenger_Toggle()
	elseif low == "who" then
		-- who is known to run a messenger right now
		local any
		for _, n in ipairs(SME.People()) do
			local has = SME.PeerText(n)
			if has then any = true SME.Print(n .. ": " .. has) end
		end
		if not any then SME.Print("nobody you have talked with is known to run ShaggyMessenger or WIM (yet).") end
	else
		local name = SME.Name(msg:match("^(%S+)"))
		if name then SME.Open(name, true) end
	end
end
