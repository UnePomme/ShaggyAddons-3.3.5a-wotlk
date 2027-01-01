--[[
	ShaggyGames: who else has it, and the messages between two players.
	Every ShaggyGames says a short hello (an addon message, never seen in chat) to the guild, to the group and to
	the friends who are on, and again every two minutes; whoever hears one knows the sender has ShaggyGames. With
	"across the realm" on, it also joins the chat channel the Shaggy addons share and says hello there, so players who
	share nothing else find each other. A game's messages go straight from player to player.
]]
local SG = ShaggyGames

local PREFIX = "ShGm"
local LOBBY, OLD_LOBBY = "ShaggyAddons", "ShaggyGames"        -- (OLD_LOBBY: the channel of its own it had before, left at login)
local EVERY, LOBBY_EVERY, GONE_AFTER = 120, 240, 420

SG.players = {}             -- name -> { seen, via, busy }
local answered = {}         -- name -> when we last said hello back
local whispered = {}        -- name -> when we last sent them something (for "no player named ...")
local lobbySaid = 0

local function Busy() return SG.match and SG.match.state == "play" and SG.match.opp and 1 or 0 end

local function Whisper(name, msg)
	if not name or name == SG.me then return end
	whispered[name] = GetTime()
	SendAddonMessage(PREFIX, msg, "WHISPER", name)
end
SG.Send = Whisper

local function IsFriend(name)
	for i = 1, GetNumFriends() do
		local n = GetFriendInfo(i)
		if n == name then return true end
	end
end

local function Saw(name, via, busy)
	if not name or name == "" or name == SG.me then return end
	local p = SG.players[name]
	local new = not p
	if not p then p = {} SG.players[name] = p end
	p.seen = GetTime()
	p.busy = busy == "1" or busy == 1
	-- the closest tie wins: guild, group, friend, then realm
	local rank = { guild = 1, group = 2, friend = 3, realm = 4 }
	if not p.via or (rank[via] or 9) < (rank[p.via] or 9) then p.via = via end
	SG.Changed("players")
	return new
end

local function Lost(name)
	if SG.players[name] then
		SG.players[name] = nil
		SG.Changed("players")
	end
	if SG.PeerGone then SG.PeerGone(name) end
end

local function LobbyNumber()
	local id = GetChannelName(LOBBY)
	if id and id > 0 then return id end
end

-- say hello: everywhere (the first time and on "Refresh" asking for an answer), or to one player
function SG.Hello(ask)
	local msg = ("HI %d %d %d"):format(SG.VERSION, Busy(), ask and 1 or 0)
	if IsInGuild() then SendAddonMessage(PREFIX, msg, "GUILD") end
	if GetNumRaidMembers() > 0 then SendAddonMessage(PREFIX, msg, "RAID")
	elseif GetNumPartyMembers() > 0 then SendAddonMessage(PREFIX, msg, "PARTY") end
	-- friends: all who are on when asking, afterwards only those known to have it
	for i = 1, GetNumFriends() do
		local name, _, _, _, online = GetFriendInfo(i)
		if name and online and (ask or SG.players[name]) then Whisper(name, msg) end
	end
	-- and those met some other way (the realm channel, a game)
	for name, p in pairs(SG.players) do
		if (p.via == "realm") and not IsFriend(name) and not ask then Whisper(name, msg) end
	end
	local id = SG.DB().lobby and LobbyNumber()
	if id and (ask or GetTime() - lobbySaid >= LOBBY_EVERY - 5) and GetTime() - lobbySaid > 20 then
		lobbySaid = GetTime()
		SendChatMessage(("SG HI %d %d"):format(SG.VERSION, Busy()), "CHANNEL", nil, id)
	end
end

-- the list for the window: free players first, then by name
function SG.PlayerList()
	local out, ignored = {}, SG.DB().ignored
	for name, p in pairs(SG.players) do
		if not ignored[name] then out[#out + 1] = { name = name, via = p.via, busy = p.busy } end
	end
	table.sort(out, function(a, b)
		if a.busy ~= b.busy then return not a.busy end
		return a.name < b.name
	end)
	return out
end

-- ignored players are left off the list and cannot invite you
function SG.Ignore(name, on)
	if not name or name == "" then return end
	SG.DB().ignored[name] = on and true or nil
	SG.Changed("players")
end

function SG.IgnoredList()
	local out = {}
	for name in pairs(SG.DB().ignored) do out[#out + 1] = name end
	table.sort(out)
	return out
end

SG.On("CHAT_MSG_ADDON", function(prefix, msg, channel, sender)
	if prefix ~= PREFIX or not sender or sender == SG.me or type(msg) ~= "string" then return end
	local cmd, rest = msg:match("^(%S+)%s*(.*)$")
	if not cmd then return end
	if cmd == "HI" then
		local ver, busy, ask = rest:match("^(%d+) (%d) (%d)")
		if tonumber(ver) ~= SG.VERSION then return end
		local via = (channel == "GUILD" and "guild") or ((channel == "RAID" or channel == "PARTY") and "group")
			or (IsFriend(sender) and "friend") or "realm"
		Saw(sender, via, busy)
		if ask == "1" and GetTime() - (answered[sender] or -99) > 10 then
			answered[sender] = GetTime()
			Whisper(sender, ("HI %d %d 0"):format(SG.VERSION, Busy()))
		end
	elseif cmd == "BYE" then
		Lost(sender)
	elseif channel == "WHISPER" and SG.OnMessage then
		-- a game's message: only ever straight from the other player
		if not SG.players[sender] then Saw(sender, IsFriend(sender) and "friend" or "realm", 0) end
		SG.OnMessage(sender, cmd, rest)
	end
end)

-- the realm channel -------------------------------------------------------------------------------
local function IsLobby(channelName) return type(channelName) == "string" and channelName:lower() == LOBBY:lower() end

-- The channel is one that every Shaggy addon with a use for a channel shares, so that together they take one of your
-- ten channels and not one each. Each addon joins it by itself and says here (ShaggyAddonsChannel, a list they all
-- write to) that it is using it: the channel is only left when none of them is any more.
local function Shared(who, want)
	local reg = rawget(_G, "ShaggyAddonsChannel")
	if type(reg) ~= "table" then reg = {} ShaggyAddonsChannel = reg end
	reg[who] = want and true or nil
	local id = GetChannelName(LOBBY)
	local here = id and id > 0
	if want and not here then
		JoinTemporaryChannel(LOBBY)
		for i = 1, NUM_CHAT_WINDOWS or 7 do
			local cf = _G["ChatFrame" .. i]
			if cf and ChatFrame_RemoveChannel then ChatFrame_RemoveChannel(cf, LOBBY) end
		end
		return true
	elseif not want and here and not next(reg) then LeaveChannelByName(LOBBY) end
end

local lobbyWas
function SG.Lobby()
	local want = SG.DB().lobby and true or false
	if Shared("ShaggyGames", want) or (want and lobbyWas == false) then SG.After(2, function() SG.Hello(true) end) end
	if not want and lobbyWas ~= false then
		for name, p in pairs(SG.players) do if p.via == "realm" then SG.players[name] = nil end end
		SG.Changed("players")
	end
	lobbyWas = want
end

SG.On("CHAT_MSG_CHANNEL", function(msg, sender, _, _, _, _, _, _, channelName)
	if not IsLobby(channelName) or not sender or sender == SG.me or not SG.DB().lobby then return end
	local ver, busy = (msg or ""):match("^SG HI (%d+) (%d)")
	if tonumber(ver) ~= SG.VERSION then return end
	-- someone new: tell them, quietly, that we are here too
	if Saw(sender, IsFriend(sender) and "friend" or "realm", busy) then
		Whisper(sender, ("HI %d %d 0"):format(SG.VERSION, Busy()))
	end
end)
SG.On("CHAT_MSG_CHANNEL_LEAVE", function(_, sender, _, _, _, _, _, _, channelName)
	if IsLobby(channelName) and SG.players[sender] and SG.players[sender].via == "realm" then Lost(sender) end
end)

-- nothing of that channel shows in the chat windows
local function HideLobby(self, event, msg, sender, _, _, _, _, _, _, channelName)
	if IsLobby(channelName) then return true end
end

-- "No player named 'X' is currently playing." after one of our own messages: they have gone, and it is not news
local notFound = ERR_CHAT_PLAYER_NOT_FOUND_S and
	("^" .. ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$")
local function HideNotFound(self, event, msg)
	local name = notFound and type(msg) == "string" and msg:match(notFound)
	if name and whispered[name] and GetTime() - whispered[name] < 5 then return true end
end

-- ... and a friend or guild mate who logs off
local offline = ERR_FRIEND_OFFLINE_S and ("^" .. ERR_FRIEND_OFFLINE_S:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$")
SG.On("CHAT_MSG_SYSTEM", function(msg)
	if type(msg) ~= "string" then return end
	local name = notFound and msg:match(notFound)
	if name and whispered[name] and GetTime() - whispered[name] < 5 then Lost(name) return end
	name = offline and msg:match(offline)
	if name and SG.players[name] then Lost(name) end
end)

local function GroupChanged()
	if GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 then
		if not SG.grouped then
			SG.grouped = true
			SG.After(2, function() SG.Hello(true) end)
		end
	else
		SG.grouped = nil
	end
end
SG.On("PARTY_MEMBERS_CHANGED", GroupChanged)
SG.On("RAID_ROSTER_UPDATE", GroupChanged)
SG.On("PLAYER_LOGOUT", function()
	if IsInGuild() then SendAddonMessage(PREFIX, "BYE", "GUILD") end
	if SG.match and SG.match.opp and SG.match.state == "play" then SendAddonMessage(PREFIX, "END " .. SG.match.mid, "WHISPER", SG.match.opp) end
end)

tinsert(SG.onLogin, function()
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", HideLobby)
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_JOIN", HideLobby)
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_LEAVE", HideLobby)
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE", HideLobby)
	ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", HideNotFound)
	if ShowFriends then ShowFriends() end           -- asks the server for the friends list
	-- once the game's own channels have their numbers
	SG.After(8, function()
		SG.grouped = (GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0) or nil
		local old = GetChannelName(OLD_LOBBY)
		if old and old > 0 then LeaveChannelByName(OLD_LOBBY) end
		SG.Lobby()
		SG.Hello(true)
	end)
	-- hello again every two minutes; whoever has been silent for seven is taken off the list
	local function Beat()
		SG.Hello(false)
		local now, any = GetTime(), false
		for name, p in pairs(SG.players) do
			if now - p.seen > GONE_AFTER then SG.players[name] = nil any = true end
		end
		if any then SG.Changed("players") end
		SG.After(EVERY, Beat)
	end
	SG.After(EVERY, Beat)
end)
