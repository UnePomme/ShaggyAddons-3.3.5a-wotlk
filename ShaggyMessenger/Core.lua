--[[
	ShaggyMessenger (SME): whispers in a messenger window, and a tidier chat (new code by Shaggy).
	It does jobs that WIM by Pazza, Prat by Sylvanaar and chat sound addons do, written fresh.

	  Messenger   every whisper conversation in one window: the people on the left, the talk on the right, a box to
	              type in. History is kept between sessions. Opens by itself when someone whispers (not in combat,
	              unless you want that); a small button shows what is unread.
	  Who has it  the window shows who else runs ShaggyMessenger or WIM, and "... is typing" for them (Net.lua)
	  Chat        timestamps, short channel names, links you can copy, copy a whole chat window, class-coloured
	              names, sticky channels, arrow keys in the chat box, Tab to switch channel, wheel scrolling,
	              repeated lines in public channels hidden (Chat.lua)
	  Sounds      a sound of your choice per kind of chat, and when your name or one of your words is said;
	              those lines are also collected under "Mentions" in the messenger (Sounds.lua)

	Settings: /sme options (or the gear in the messenger). /sme opens the messenger, /sme Name starts a whisper.
	It wears the Shaggy look (skin\ShaggySkin.lua).

	When WIM is loaded, the messenger part stands down; when Prat is loaded, the chat part does (each says so once).
]]
if ShaggyMessenger then return end
ShaggyMessenger = {}
local SME = ShaggyMessenger
SME.VERSION = GetAddOnMetadata and GetAddOnMetadata("ShaggyMessenger", "Version") or "0"

local DEFAULTS = {
	-- messenger
	messenger = true,        -- whispers go to the messenger window
	popup = true,            -- the window opens when a whisper comes in
	popupCombat = false,     -- ... also in combat
	hideInChat = true,       -- whispers are not shown in the chat windows as well
	takeReply = true,        -- R (reply) and "whisper" clicks on names open the messenger
	history = true,          -- conversations are kept between sessions
	keepLines = 250,         -- lines kept per person (set together with chatLines)
	stamp = true,            -- time in front of each line in the messenger
	diabloFont = true,       -- what was said, in the Diablo font (off: the game's chat font)
	fontSize = 16,           -- how big what was said is written (10 to 20)
	gemShow = true,          -- the chat gem under the box
	gem = true,              -- whether the gem is lit
	tabs = true,             -- tabs for guild, party, raid and the channels you are in
	keepChat = true,         -- chat windows and chat tabs keep their lines through a /reload
	gamesTab = true,         -- the ShaggyAddons channel (the one the Shaggy addons share): its tab, and being in it
	folderTabs = true,       -- the tabs as folder tabs that share the room (off: as buttons, with "More")
	levels = true,           -- the level before names, in chat and in the lists (asked of the server when it is not known)
	keepLeft = true,         -- a channel you leave keeps its tab and what was said there
	chatLines = 250,         -- lines kept per chat tab and per whisper conversation (50 to 500)
	button = true,           -- the small unread button
	chatButton = true,       -- the messenger button on the chat window, above the chat menu button
	scale = 1,
	-- who has it / typing
	net = true,              -- talk to other ShaggyMessenger and WIM users at all
	shareTyping = true,      -- let them see when you are typing
	tooltip = true,          -- a line in a player's tooltip when they run ShaggyMessenger or WIM
	-- chat
	chat = true,
	timestamps = true, stampFormat = "%H:%M",
	shortChannels = true,
	urls = true,
	copyButton = true,
	classColors = true,
	sticky = true,
	arrows = true,
	tabCycle = true,
	wheel = true,
	duplicates = true, duplicateTime = 45,
	-- sounds
	sounds = true,
	sound = { WHISPER = "chime", GUILD = "whoosh", OFFICER = "none", PARTY = "none", RAID = "none", RAID_LEADER = "none",
		BATTLEGROUND = "none", CHANNEL = "none", MENTION = "ping" },
	mentions = true,         -- your name and your words are watched for
	mentionName = true,
	words = "",              -- more words to watch for, separated by commas
	pos = {},
}

local function Fill(t, d)
	for k, v in pairs(d) do
		if type(v) == "table" then
			if type(t[k]) ~= "table" then t[k] = {} end
			Fill(t[k], v)
		elseif t[k] == nil then t[k] = v end
	end
end

function SME.DB()
	ShaggyMessengerDB = type(ShaggyMessengerDB) == "table" and ShaggyMessengerDB or {}
	if not SME.filled then
		-- (settings of older versions)
		ShaggyMessengerDB.worldFiveOn, ShaggyMessengerDB.worldFive = nil, nil
		Fill(ShaggyMessengerDB, DEFAULTS)
		SME.filled = true
	end
	return ShaggyMessengerDB
end

function SME.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyMessenger|r: " .. msg) end

function SME.Me() return (UnitName("player")) or "?" end

-- this character's saved conversations (per realm and character)
function SME.Store()
	local db = SME.DB()
	db.realms = type(db.realms) == "table" and db.realms or {}
	local realm = GetRealmName() or "?"
	db.realms[realm] = type(db.realms[realm]) == "table" and db.realms[realm] or {}
	local r = db.realms[realm]
	local me = SME.Me()
	r[me] = type(r[me]) == "table" and r[me] or {}
	r[me].talks = type(r[me].talks) == "table" and r[me].talks or {}
	return r[me]
end

-- "name" as the game writes it: first letter big, the rest small (names from /sme name, links and so on)
function SME.Name(name)
	name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then return nil end
	-- letters with accents are more than one byte: only plain first letters are changed
	local first, rest = name:sub(1, 1), name:sub(2)
	if first:find("%a") then return first:upper() .. rest:lower() end
	return name
end

local CLASS_HEX = {}
function SME.ClassColor(class)
	if not class then return "ffffffff" end
	if not CLASS_HEX[class] then
		local c = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS or {})[class]
		CLASS_HEX[class] = c and string.format("ff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) or "ffffffff"
	end
	return CLASS_HEX[class]
end

-- ------------------------------------------------------------------------------------------------
-- events: SME.On(event, fn)
-- ------------------------------------------------------------------------------------------------
local handlers = {}
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(self, event, ...)
	local h = handlers[event]
	if not h then return end
	for i = 1, #h do
		local ok, err = pcall(h[i], ...)
		if not ok then geterrorhandler()(err) end
	end
end)

function SME.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		ev:RegisterEvent(event)
	end
	tinsert(handlers[event], fn)
end

-- after a moment: SME.After(seconds, fn)
local waits = {}
local timer = CreateFrame("Frame")
timer:Hide()
timer:SetScript("OnUpdate", function(self, e)
	for i = #waits, 1, -1 do
		local w = waits[i]
		w.t = w.t - e
		if w.t <= 0 then
			tremove(waits, i)
			local ok, err = pcall(w.fn)
			if not ok then geterrorhandler()(err) end
		end
	end
	if #waits == 0 then self:Hide() end
end)
function SME.After(t, fn) tinsert(waits, { t = t, fn = fn }) timer:Show() end

-- ------------------------------------------------------------------------------------------------
-- which parts run: decided once at login
-- ------------------------------------------------------------------------------------------------
SME.On("PLAYER_LOGIN", function()
	local db = SME.DB()
	SME.me = SME.Me()
	-- another addon already doing the job: stand down for that part
	SME.messengerOn = db.messenger and not _G.WIM
	SME.chatOn = db.chat and not _G.Prat
	if db.messenger and _G.WIM and not db.saidWIM then
		db.saidWIM = true
		SME.Print("WIM is loaded, so it keeps the whispers. Switch WIM off to use the messenger window.")
	end
	if db.chat and _G.Prat and not db.saidPrat then
		db.saidPrat = true
		SME.Print("Prat is loaded, so it keeps the chat windows. Switch Prat off to use ShaggyMessenger's chat settings.")
	end
	if not _G.WIM then db.saidWIM = nil end
	if not _G.Prat then db.saidPrat = nil end
	for _, f in ipairs(SME.onLogin or {}) do
		local ok, err = pcall(f)
		if not ok then geterrorhandler()(err) end
	end
end)
SME.onLogin = {}

-- ------------------------------------------------------------------------------------------------
-- a small copy box (links, a chat window's text, a conversation): shown text, Ctrl+C
-- ------------------------------------------------------------------------------------------------
local copy
function SME.Copy(text, title)
	if not copy then
		copy = CreateFrame("Frame", "ShaggyMessengerCopy", UIParent)
		copy:SetWidth(560) copy:SetHeight(140)
		copy:SetPoint("CENTER", 0, 120)
		copy:SetFrameStrata("DIALOG")
		copy:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		copy:EnableMouse(true)
		copy:SetMovable(true)
		copy:RegisterForDrag("LeftButton")
		copy:SetScript("OnDragStart", copy.StartMoving)
		copy:SetScript("OnDragStop", copy.StopMovingOrSizing)
		copy:SetClampedToScreen(true)
		tinsert(UISpecialFrames, "ShaggyMessengerCopy")
		copy.title = copy:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		copy.title:SetPoint("TOPLEFT", 14, -12)
		copy.hint = copy:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		copy.hint:SetPoint("BOTTOMLEFT", 14, 12)
		copy.hint:SetText("Ctrl+C copies. Esc closes.")
		local close = CreateFrame("Button", nil, copy, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 0, 0)
		local scroll = CreateFrame("ScrollFrame", "ShaggyMessengerCopyScroll", copy, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 14, -34)
		scroll:SetPoint("BOTTOMRIGHT", -32, 30)
		scroll.shaggyNoDress = true
		local e = CreateFrame("EditBox", nil, scroll)
		e:SetMultiLine(true)
		e:SetAutoFocus(false)
		e:SetFontObject(ChatFontNormal)
		e:SetWidth(505)
		e:SetScript("OnEscapePressed", function() copy:Hide() end)
		e:SetScript("OnTextChanged", function(self, user)
			if user and self.keep then self:SetText(self.keep) self:HighlightText() end
		end)
		scroll:SetScrollChild(e)
		copy.edit = e
		if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, copy) end
	end
	local lines = select(2, text:gsub("\n", "\n")) + 1
	copy:SetHeight(math.min(520, math.max(110, 80 + lines * 14)))
	copy.title:SetText(title or "Copy")
	copy.edit.keep = text
	copy.edit:SetText(text)
	copy:Show()
	copy.edit:SetFocus()
	copy.edit:HighlightText()
end

-- text as plain letters: no colour codes, links as their words, no pictures
function SME.Plain(text)
	text = (text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|n", "\n")
	return text
end
