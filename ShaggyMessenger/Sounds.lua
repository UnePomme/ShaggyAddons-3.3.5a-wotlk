--[[
	ShaggyMessenger: chat sounds and mentions.
	A sound of your choice for each kind of chat (whispers, guild, officer, party, raid, raid leader, battleground,
	numbered channels), played when someone else writes there. The first sounds in the list are the game's own; the
	short ones after them (media\sounds) were made for this addon.

	Mentions: when your character's name, or one of the words you list in the settings, is said in a channel, the
	mention sound plays and the line is put under "Mentions" in the messenger, with who said it and where
	(click the name there to whisper them).
]]
local SME = ShaggyMessenger
if not SME or SME.SOUNDS then return end

-- key, label, sound file
local OWN = [[Interface\AddOns\ShaggyMessenger\media\sounds\]]
SME.SOUNDS = {
	{ "none", "None" },
	{ "tell", "Whisper", [[Sound\Interface\iTellMessage.wav]] },
	{ "ping", "Map ping", [[Sound\Interface\MapPing.wav]] },
	{ "ready", "Ready check", [[Sound\Interface\ReadyCheck.wav]] },
	{ "warning", "Raid warning", [[Sound\Interface\RaidWarning.wav]] },
	{ "alarm", "Alarm", [[Sound\Interface\AlarmClockWarning3.wav]] },
	{ "friend", "Friend online", [[Sound\Interface\FriendJoin.wav]] },
	{ "auction", "Auction window", [[Sound\Interface\AuctionWindowOpen.wav]] },
	{ "bell", "Bell", [[Sound\Doodad\BellTollAlliance.wav]] },
	{ "murloc", "Murloc", [[Sound\Creature\Murloc\mMurlocAggroOld.wav]] },
	-- short ones of our own
	{ "pop", "Pop", OWN .. "Pop.wav" },
	{ "bubble", "Bubble", OWN .. "Bubble.wav" },
	{ "tick", "Tick", OWN .. "Tick.wav" },
	{ "tock", "Tock", OWN .. "Tock.wav" },
	{ "switch", "Switch", OWN .. "Switch.wav" },
	{ "knock", "Knock", OWN .. "Knock.wav" },
	{ "knock2", "Double knock", OWN .. "Doubleknock.wav" },
	{ "heart", "Heartbeat", OWN .. "Heartbeat.wav" },
	{ "chime", "Chime", OWN .. "Chime.wav" },
	{ "ting", "Ting", OWN .. "Ting.wav" },
	{ "coins", "Coins", OWN .. "Coins.wav" },
	{ "shaker", "Shaker", OWN .. "Shaker.wav" },
	{ "whistle", "Whistle", OWN .. "Whistle.wav" },
	{ "whoosh", "Whoosh", OWN .. "Whoosh.wav" },
}
local FILE = {}
for _, s in ipairs(SME.SOUNDS) do FILE[s[1]] = s[3] end

-- what can have a sound, in the order the settings list them
SME.SOUND_KINDS = {
	{ "WHISPER", "Whispers" }, { "GUILD", "Guild" }, { "OFFICER", "Officer" }, { "PARTY", "Party" }, { "RAID", "Raid" },
	{ "RAID_LEADER", "Raid leader" }, { "BATTLEGROUND", "Battleground" }, { "CHANNEL", "Numbered channels" },
	{ "MENTION", "Your name or words" },
}

local lastPlayed = 0
function SME.PlaySound(key, force)
	local file = FILE[key]
	if not file then return end
	-- a burst of lines is one sound, not ten
	local now = GetTime()
	if not force and now - lastPlayed < 0.6 then return end
	lastPlayed = now
	PlaySoundFile(file)
end

local function Play(kind)
	local db = SME.DB()
	if not db.sounds then return false end
	local key = db.sound[kind]
	if not key or key == "none" then return false end
	SME.PlaySound(key)
	return true
end

-- the words watched for: your name and your own list, in small letters
local words, wordsFrom
local function Words()
	local db = SME.DB()
	local from = (db.mentionName and "1" or "0") .. (db.words or "")
	if words and wordsFrom == from then return words end
	words, wordsFrom = {}, from
	if db.mentionName and SME.me then words[#words + 1] = SME.me:lower() end
	for w in (db.words or ""):gmatch("[^,]+") do
		w = w:gsub("^%s+", ""):gsub("%s+$", ""):lower()
		if #w >= 2 then words[#words + 1] = w end
	end
	return words
end

-- is the word in the text, as a word of its own?
local function Has(text, word)
	local init = 1
	while true do
		local s, e = text:find(word, init, true)
		if not s then return false end
		local before, after = text:sub(s - 1, s - 1), text:sub(e + 1, e + 1)
		if not before:find("[%w]") and not after:find("[%w]") then return true end
		init = e + 1
	end
end

local seen = {}
local WHERE = { GUILD = "Guild", OFFICER = "Officer", PARTY = "Party", RAID = "Raid", RAID_LEADER = "Raid", BATTLEGROUND = "Battleground",
	SAY = "Say", YELL = "Yell" }

local function Heard(kind, soundKind)
	return function(msg, author, _, channelString, _, _, _, _, channelName, _, id, guid)
		if not author or author == "" or author == SME.me then return end
		if id and id ~= 0 then
			if seen[id] then return end
			seen[id] = true
		end
		-- (ShaggyGames' own lines in its channel)
		if kind == "CHANNEL" and SME.IsGamesLine and SME.IsGamesLine(msg) then return end
		local db = SME.DB()
		local mentioned
		if db.mentions and type(msg) == "string" then
			local low = SME.Plain(msg):lower()
			for _, w in ipairs(Words()) do
				if Has(low, w) then mentioned = true break end
			end
		end
		if mentioned then
			local where = WHERE[kind] or (channelName and channelName ~= "" and channelName) or "Chat"
			local class = SME.ClassOf and SME.ClassOf(guid)
			SME.AddLine(SME.MENTIONS, "s", string.format("|cff%s|Hplayer:%s|h[%s]|h|r in %s: %s",
				SME.ClassColor(class):sub(3), author, author, where, msg))
			if SME.Mentioned then pcall(SME.Mentioned) end
			if Play("MENTION") then return end
		end
		if soundKind then Play(soundKind) end
	end
end

SME.On("CHAT_MSG_GUILD", Heard("GUILD", "GUILD"))
SME.On("CHAT_MSG_OFFICER", Heard("OFFICER", "OFFICER"))
SME.On("CHAT_MSG_PARTY", Heard("PARTY", "PARTY"))
SME.On("CHAT_MSG_PARTY_LEADER", Heard("PARTY", "PARTY"))
SME.On("CHAT_MSG_RAID", Heard("RAID", "RAID"))
SME.On("CHAT_MSG_RAID_LEADER", Heard("RAID_LEADER", "RAID_LEADER"))
SME.On("CHAT_MSG_BATTLEGROUND", Heard("BATTLEGROUND", "BATTLEGROUND"))
SME.On("CHAT_MSG_BATTLEGROUND_LEADER", Heard("BATTLEGROUND", "BATTLEGROUND"))
SME.On("CHAT_MSG_CHANNEL", Heard("CHANNEL", "CHANNEL"))
SME.On("CHAT_MSG_SAY", Heard("SAY", nil))
SME.On("CHAT_MSG_YELL", Heard("YELL", nil))

-- whispers: with the messenger showing them, the game's own whisper sound is not played (it belongs to the chat
-- window's line), so this one is; with whispers still in the chat windows, only a sound other than the game's own
local whisperSeen = {}
SME.On("CHAT_MSG_WHISPER", function(_, author, _, _, _, _, _, _, _, _, id)
	if not author or author == SME.me then return end
	if id and id ~= 0 then
		if whisperSeen[id] then return end
		whisperSeen[id] = true
	end
	local db = SME.DB()
	local hidden = SME.messengerOn and db.hideInChat
	if not hidden and db.sound.WHISPER == "tell" then return end
	Play("WHISPER")
end)
