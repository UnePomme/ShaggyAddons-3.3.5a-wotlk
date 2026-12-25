--[[
	ShaggyMessenger: the other chats, for the tabs of the messenger window.
	Guild (with officer chat), party, raid and every numbered channel you have joined (General, Trade,
	LookingForGroup, your own channels) each keep their last lines (250, or what you set) for this session, so a tab can show them
	and you can answer from the messenger. They come back after a /reload (or a log out and in within ten
	minutes) and are let go of otherwise; the chat windows are not changed by this file.
	The guild, party and raid tabs also give the list of who is there (online guild members, your group), and so do
	the channels, with the Game Masters who are online at the top. The ShaggyGames channel, the place to find someone for
	a game, is joined by itself (a setting).
]]
local SME = ShaggyMessenger
if not SME or SME.ChatTabs then return end

local logs = {}            -- key -> { { text, r, g, b, time }, ... }
local names = {}           -- key of a channel -> its name (to show a channel you left, and to join it again)
local function Keep() return math.max(50, math.min(500, tonumber(SME.DB().chatLines) or 250)) end

-- a channel is known by its name ("trade"), not its number: numbers are handed out again when you leave one
local function ChannelKey(name)
	local label = (name or ""):gsub("%s+%-.*$", "")
	return "CH:" .. label:lower(), label
end
-- The channel of ShaggyGames. That addon says hello in it with lines of its own ("SG HI ..."), which are never shown.
-- With its tab off it is left alone altogether: no tab, no history.
local GAMES, GAMES_KEY = "ShaggyGames", "CH:shaggygames"
local function Quiet(key) return key == GAMES_KEY and not SME.DB().gamesTab end
SME.chatUnread = {}        -- key -> lines not seen (guild, party and raid only: channels are too busy for that)
local said = {}            -- "author\ntext" -> when (the same line again in a channel is left out)

local function On() return SME.DB().tabs end

local function Color(kind)
	local c = ChatTypeInfo and ChatTypeInfo[kind]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end

-- the tabs there are right now: { key, label, kind, target }
function SME.ChatTabs()
	local tabs = {}
	if not On() then return tabs end
	if IsInGuild() then tabs[#tabs + 1] = { key = "GUILD", label = "Guild", kind = "GUILD" } end
	if GetNumRaidMembers() > 0 then
		tabs[#tabs + 1] = { key = "RAID", label = "Raid", kind = "RAID" }
	elseif GetNumPartyMembers() > 0 then
		tabs[#tabs + 1] = { key = "PARTY", label = "Party", kind = "PARTY" }
	end
	local others = #tabs + 1
	local ch = { GetChannelList() }
	local joined = {}
	for i = 1, #ch, 2 do
		local id, name = tonumber(ch[i]), ch[i + 1]
		if id and type(name) == "string" then
			-- "Trade - City" reads better as "Trade"
			local key, label = ChannelKey(name)
			joined[key] = true
			if not Quiet(key) then
				names[key] = label
				local t = { key = key, label = label, kind = "CHANNEL", target = id, name = name }
				-- (the games channel before the others, so it does not end up under "More")
				if key == GAMES_KEY then tinsert(tabs, others, t) else tabs[#tabs + 1] = t end
			end
		end
	end
	-- channels you have left: their history stays as a tab (when that is wanted), else it is let go of
	local left = {}
	for key in pairs(logs) do
		if key:sub(1, 3) == "CH:" and not joined[key] then left[#left + 1] = key end
	end
	table.sort(left)
	for _, key in ipairs(left) do
		if SME.DB().keepLeft and #logs[key] > 0 and not Quiet(key) then
			tabs[#tabs + 1] = { key = key, label = names[key] or key:sub(4), kind = "LEFT", name = names[key] or key:sub(4) }
		elseif not SME.moving then
			logs[key] = nil
		end
	end
	return tabs
end

function SME.ChatLines(key) return logs[key] or {} end

-- leave a channel (its tab stays, greyed, with what was said, when "keep the history of channels I left" is on)
function SME.LeaveChat(tab)
	if tab and tab.kind == "CHANNEL" and tab.name then LeaveChannelByName(tab.name) end
end

function SME.JoinChat(tab)
	if not (tab and tab.kind == "LEFT" and tab.name) then return end
	JoinChannelByName(tab.name)
	if ChatFrame_AddChannel and DEFAULT_CHAT_FRAME then pcall(ChatFrame_AddChannel, DEFAULT_CHAT_FRAME, tab.name) end
end

function SME.ForgetChat(key)
	logs[key] = nil
	if SME.TabsChanged then pcall(SME.TabsChanged) end
end

local function Add(key, colorKind, author, msg, guid, tag)
	if not On() or type(msg) ~= "string" then return end
	local log = logs[key]
	if not log then log = {} logs[key] = log end
	local class = SME.ClassOf and SME.ClassOf(guid)
	local who = author and author ~= "" and ("|c" .. SME.ClassColor(class) .. "|Hplayer:" .. author .. "|h" .. author .. "|h|r: ") or ""
	local r, g, b = Color(colorKind)
	log[#log + 1] = { (tag or "") .. who .. msg, r, g, b, time() }
	local keep = Keep()
	if #log > keep + 20 then for _ = 1, #log - keep do tremove(log, 1) end end
	if key == "GUILD" or key == "PARTY" or key == "RAID" or key == GAMES_KEY then
		if author ~= SME.me then SME.chatUnread[key] = (SME.chatUnread[key] or 0) + 1 end
	end
	if SME.ChatAdded then pcall(SME.ChatAdded, key) end
end

SME.On("CHAT_MSG_GUILD", function(msg, author, _, _, _, _, _, _, _, _, _, guid) Add("GUILD", "GUILD", author, msg, guid) end)
SME.On("CHAT_MSG_OFFICER", function(msg, author, _, _, _, _, _, _, _, _, _, guid) Add("GUILD", "OFFICER", author, msg, guid, "[Officer] ") end)
SME.On("CHAT_MSG_GUILD_ACHIEVEMENT", function(msg, author, _, _, _, _, _, _, _, _, _, guid)
	local text = (msg or ""):gsub("%%s", author or "")
	Add("GUILD", "GUILD_ACHIEVEMENT", nil, text, guid)
end)
SME.On("CHAT_MSG_PARTY", function(msg, author, _, _, _, _, _, _, _, _, _, guid) Add("PARTY", "PARTY", author, msg, guid) end)
SME.On("CHAT_MSG_PARTY_LEADER", function(msg, author, _, _, _, _, _, _, _, _, _, guid) Add("PARTY", "PARTY_LEADER", author, msg, guid) end)
SME.On("CHAT_MSG_RAID", function(msg, author, _, _, _, _, _, _, _, _, _, guid) Add("RAID", "RAID", author, msg, guid) end)
SME.On("CHAT_MSG_RAID_LEADER", function(msg, author, _, _, _, _, _, _, _, _, _, guid) Add("RAID", "RAID_LEADER", author, msg, guid, "[Leader] ") end)
SME.On("CHAT_MSG_RAID_WARNING", function(msg, author, _, _, _, _, _, _, _, _, _, guid) Add("RAID", "RAID_WARNING", author, msg, guid, "[Warning] ") end)
SME.On("CHAT_MSG_CHANNEL", function(msg, author, _, _, _, flag, _, number, channelName, _, _, guid)
	number = tonumber(number)
	if not number or number == 0 then return end
	-- which channel that number is right now
	local key
	local ch = { GetChannelList() }
	for i = 1, #ch, 2 do
		if tonumber(ch[i]) == number and type(ch[i + 1]) == "string" then key = ChannelKey(ch[i + 1]) break end
	end
	if not key then
		if type(channelName) ~= "string" or channelName == "" then return end
		local label
		key, label = ChannelKey(channelName)
		names[key] = names[key] or label
	end
	SME.Spoke(key, author, msg, flag, guid)
	if key == GAMES_KEY then
		if Quiet(key) then logs[key] = nil return end
		if SME.IsGamesLine(msg) then return end
	end
	-- the same line from the same person again within 45 seconds is left out, as in the chat windows
	if SME.DB().duplicates and author ~= SME.me then
		local now = GetTime()
		local k = (author or "") .. "\n" .. (msg or ""):lower()
		local last = said[k]
		said[k] = now
		if last and now - last < (SME.DB().duplicateTime or 45) then return end
		if math.random(60) == 1 then for kk, t in pairs(said) do if now - t > 120 then said[kk] = nil end end end
	end
	Add(key, "CHANNEL" .. number, author, msg, guid)
end)

-- ------------------------------------------------------------------------------------------------
-- who is there
-- ------------------------------------------------------------------------------------------------
local lastRoster = 0
local ChannelRoster, NumberOf_
function SME.HasRoster(key) return key == "GUILD" or key == "PARTY" or key == "RAID" or NumberOf_(key) end
function SME.ChatRoster(key)
	local out = {}
	if type(key) == "string" and key:sub(1, 3) == "CH:" then return ChannelRoster(key) end
	if key == "GUILD" then
		-- ask the game for a fresh list now and then (it answers a moment later)
		if GuildRoster and GetTime() - lastRoster > 15 then lastRoster = GetTime() GuildRoster() end
		for i = 1, GetNumGuildMembers(true) or 0 do
			local name, _, _, level, _, zone, _, _, online, status, class = GetGuildRosterInfo(i)
			if name and online then out[#out + 1] = { name = name, class = class, note = (level and ("Level " .. level) or "") .. (zone and zone ~= "" and (", " .. zone) or "") } end
		end
		table.sort(out, function(a, b) return a.name < b.name end)
	elseif key == "RAID" then
		for i = 1, GetNumRaidMembers() do
			local name, _, subgroup, level, _, class, zone, online = GetRaidRosterInfo(i)
			if name then out[#out + 1] = { name = name, class = class, note = "Group " .. (subgroup or "?") .. (online and "" or ", offline") } end
		end
		table.sort(out, function(a, b) return a.name < b.name end)
	elseif key == "PARTY" then
		for i = 1, GetNumPartyMembers() do
			local name = UnitName("party" .. i)
			local _, class = UnitClass("party" .. i)
			if name then out[#out + 1] = { name = name, class = class, note = UnitIsConnected("party" .. i) and "" or "offline" } end
		end
	end
	return out
end

-- ------------------------------------------------------------------------------------------------
-- who is in a channel
-- The server is asked for the list when a channel's tab is opened and every half minute while it is; who comes, goes
-- or speaks in between is noted as it happens (the game only tells of coming and going in channels made by players).
-- The Game Masters who are online stand at the top of every list, in the channel or not: AzerothCore servers tell
-- which they are when asked with a hidden addon message (nothing is said in any chat, and a server of another kind
-- takes no notice of it); besides, someone who speaks with the GM badge is known to be one.
-- ------------------------------------------------------------------------------------------------
local members = {}         -- key of a channel -> { name -> true }
local askedAt = {}         -- key -> when the server was last asked
local answered = {}        -- key -> true: it has told us who is there
local fresh = {}           -- key -> true: the next piece of a list starts it anew
local classes, busyNow = {}, {}      -- name -> class; name -> in a game (true / false; ShaggyGames players)
local gms, gmNew, gmAsked, gmCount = {}, nil, -99, 0      -- name -> when last known to be online

-- "1. General - Dalaran" or "General - Dalaran" -> "CH:general"
local function KeyOf(name, where)
	local n = type(name) == "string" and name ~= "" and name or type(where) == "string" and where or ""
	return (ChannelKey((n:gsub("^%d+%.%s*", ""))))
end
local function IsGames(name) return type(name) == "string" and KeyOf(name) == GAMES_KEY end
function SME.IsGamesLine(msg) return type(msg) == "string" and msg:find("^SG %u+") ~= nil end
local function GamesNumber()
	local id = GetChannelName(GAMES)
	if id and id > 0 then return id end
end
-- a channel's number and full name, if you are in it
local function NumberOfKey(key)
	local ch = { GetChannelList() }
	for i = 1, #ch, 2 do
		if type(ch[i + 1]) == "string" and ChannelKey(ch[i + 1]) == key then return tonumber(ch[i]), ch[i + 1] end
	end
end

NumberOf_ = function(key) return type(key) == "string" and key:sub(1, 3) == "CH:" and NumberOfKey(key) and true or false end

local function Clean(name)
	if type(name) ~= "string" then return nil end
	name = name:gsub("^[%s@%*#]+", ""):gsub("%s+$", "")      -- (marks of who owns or runs the channel)
	return name ~= "" and name or nil
end

local due
local function RosterChanged()
	if due then return end
	due = true
	SME.After(0.2, function() due = nil if SME.TabsChanged then SME.TabsChanged() end end)
end

local function Seen(key, name)
	name = Clean(name)
	if not name then return end
	local list = members[key]
	if not list then list = {} members[key] = list end
	if not list[name] then list[name] = true RosterChanged() end
end

-- someone spoke: flag is the badge before the name ("GM", "AFK" ...)
function SME.Spoke(key, name, msg, flag, guid)
	name = Clean(name)
	if not name then return end
	local class = SME.ClassOf and SME.ClassOf(guid)
	if class then classes[name] = class end
	if SME.WantLevel and key ~= GAMES_KEY then SME.WantLevel(name) end
	if flag == "GM" or flag == "DEV" then
		if not gms[name] then RosterChanged() end
		gms[name] = GetTime()
	end
	if not key then return end
	local busy = key == GAMES_KEY and type(msg) == "string" and msg:match("^SG HI %d+ (%d)")
	if busy then busyNow[name] = busy == "1" end
	if key == GAMES_KEY or answered[key] then Seen(key, name) end
end
for _, e in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_WHISPER" }) do
	SME.On(e, function(msg, author, _, _, _, flag, _, _, _, _, _, guid) SME.Spoke(nil, author, msg, flag, guid) end)
end

local function AskGMs()
	if GetTime() - gmAsked < 60 then return end
	gmAsked, gmNew = GetTime(), {}
	gmCount = gmCount % 9999 + 1
	SendAddonMessage("AzerothCore", ("i%04dgm ingame"):format(gmCount), "WHISPER", SME.Me())
end
SME.On("CHAT_MSG_ADDON", function(prefix, msg)
	if prefix ~= "AzerothCore" or type(msg) ~= "string" or not gmNew then return end
	local kind, number, text = msg:match("^(%a)(%d%d%d%d)(.*)$")
	if not kind or tonumber(number) ~= gmCount then return end
	if kind == "m" then
		-- "|    Name GMLevel 2"
		local name = text:gsub("|", ""):match("^%s*(%S+)%s+.-%d+%s*$")
		if name then gmNew[name] = GetTime() end
	elseif kind == "o" then
		-- the whole list: who is not on it, and has not spoken as one lately, has gone
		for name, at in pairs(gms) do if not gmNew[name] and GetTime() - at < 600 then gmNew[name] = at end end
		gms, gmNew = gmNew, nil
		RosterChanged()
	elseif kind == "f" then
		-- (not for players on this server: not asked again)
		gmNew, gmAsked = nil, GetTime() + 86400
	end
end)
-- (someone who logs off, and is a friend or in the guild, is said so)
local offline = ERR_FRIEND_OFFLINE_S and ("^" .. ERR_FRIEND_OFFLINE_S:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$")
SME.On("CHAT_MSG_SYSTEM", function(msg)
	local name = offline and type(msg) == "string" and msg:match(offline)
	if name and gms[name] then gms[name] = nil RosterChanged() end
end)

local way           -- which of the two ways below this server answers: "roster" or "list" (nil: not known yet)
local function Ask(key)
	if SME.moving or GetTime() - (askedAt[key] or -99) < 30 then return end
	local number, name = NumberOfKey(key)
	if not number then return end
	askedAt[key], fresh[key] = GetTime(), true
	-- the game has two ways to be told: the list of the Chat window (left alone while that window is open), and the
	-- one that is written in chat (kept out of the chat windows below)
	if way ~= "list" and SetSelectedDisplayChannel and not (ChannelFrame and ChannelFrame:IsVisible()) then
		for i = 1, GetNumDisplayChannels and GetNumDisplayChannels() or 0 do
			local n, header = GetChannelDisplayInfo(i)
			if not header and KeyOf(n) == key then SetSelectedDisplayChannel(i) break end
		end
	end
	if (way ~= "roster" or not answered[key]) and ListChannelByName then ListChannelByName(tostring(number)) end
end

SME.On("CHANNEL_ROSTER_UPDATE", function(id)
	if not id or not GetChannelDisplayInfo then return end
	local name, header, _, _, count = GetChannelDisplayInfo(id)
	if header or not name or not count or count < 1 then return end
	local list, any = {}, false
	for i = 1, count do
		local who = Clean((GetChannelRosterInfo(id, i)))
		if who then list[who] = true any = true end
	end
	if not any then return end
	local key = KeyOf(name)
	members[key], answered[key], way = list, true, way or "roster"
	RosterChanged()
end)
SME.On("CHAT_MSG_CHANNEL_LIST", function(msg, _, _, where, _, _, _, _, channelName)
	if type(msg) ~= "string" then return end
	local key = KeyOf(channelName, where)
	-- (a long list comes in pieces: only the first one starts it anew)
	if fresh[key] then fresh[key] = nil members[key] = {} end
	answered[key], way = true, way or "list"
	for name in msg:gmatch("[^,]+") do Seen(key, name) end
	RosterChanged()
end)
SME.On("CHAT_MSG_CHANNEL_JOIN", function(_, name, _, where, _, _, _, _, channelName)
	local key = KeyOf(channelName, where)
	if key == GAMES_KEY or answered[key] then Seen(key, name) end
end)
SME.On("CHAT_MSG_CHANNEL_LEAVE", function(_, name, _, where, _, _, _, _, channelName)
	local list = members[KeyOf(channelName, where)]
	if list and name and list[name] then list[name] = nil RosterChanged() end
end)
-- another zone has another General: its list is asked for anew
SME.On("CHAT_MSG_CHANNEL_NOTICE", function(what, _, _, where, _, _, _, _, channelName)
	if what ~= "YOU_JOINED" and what ~= "YOU_CHANGED" and what ~= "YOU_LEFT" and what ~= "SUSPENDED" then return end
	local key = KeyOf(channelName, where)
	members[key], answered[key], askedAt[key] = nil, nil, nil
	RosterChanged()
end)

local again
ChannelRoster = function(key)
	-- here: how many are in the channel; gms: how many Game Masters are online; lately: the server has not said who is
	-- there, so these are the ones who spoke here
	local out = { here = 0, gms = 0 }
	if not NumberOfKey(key) then return out end
	Ask(key)
	AskGMs()
	if not again then again = true SME.After(31, function() again = nil RosterChanged() end) end
	local me = SME.Me()
	classes[me] = select(2, UnitClass("player"))
	if SME.Learn then SME.Learn(me, UnitLevel("player"), classes[me]) end
	local function ClassOf(name) return classes[name] or SME.ClassByName and SME.ClassByName(name) or nil end
	local list = {}
	for name in pairs(members[key] or {}) do list[name] = true end
	list[me] = true
	if not answered[key] and key ~= GAMES_KEY then
		out.lately = true
		for _, l in ipairs(logs[key] or {}) do
			local name = l[1]:match("|Hplayer:([^:|]+)")
			if name then list[name] = true end
		end
	end
	for name in pairs(list) do
		out.here = out.here + 1
		if not gms[name] then
			out[#out + 1] = { name = name, class = ClassOf(name),
				note = name == me and "You" or key == GAMES_KEY and (busyNow[name] and "In a game" or busyNow[name] == false and "Has ShaggyGames, free to play") or "" }
		end
	end
	for name in pairs(gms) do
		out.gms = out.gms + 1
		out[#out + 1] = { name = name, gm = true, class = ClassOf(name), note = "Game Master, online" .. (list[name] and "" or " (not in this channel)") }
	end
	table.sort(out, function(a, b)
		if a.gm ~= b.gm then return a.gm and true or false end
		return a.name < b.name
	end)
	if SME.WantLevels then SME.WantLevels(out) end
	return out
end

-- ------------------------------------------------------------------------------------------------
-- being in the ShaggyGames channel:
-- in it or not, as the setting says. Without ShaggyGames the messenger joins by itself, and leaves when the tab goes;
-- with it, that addon looks after the channel (its "Across the realm"). `picked`: the box was just ticked.
local gamesWas
function SME.GamesTab(picked)
	local want = SME.DB().gamesTab and On() and true or false
	if want == gamesWas and not picked then return end
	gamesWas = want
	local theirs = rawget(_G, "ShaggyGames") and type(ShaggyGamesDB) == "table"
	if want and not GamesNumber() then
		if theirs and ShaggyGamesDB.lobby == false and not picked then return end
		JoinTemporaryChannel(GAMES)
		for i = 1, NUM_CHAT_WINDOWS or 7 do
			local cf = _G["ChatFrame" .. i]
			if cf and ChatFrame_RemoveChannel then ChatFrame_RemoveChannel(cf, GAMES) end
		end
	elseif not want and GamesNumber() and not (theirs and ShaggyGamesDB.lobby ~= false) then
		LeaveChannelByName(GAMES)
	end
	RosterChanged()
end

-- what is said there is in the messenger only, not in the chat windows; and our own asking for the list is not news
local function HideGames(self, event, msg, sender, _, where, _, _, _, _, channelName)
	if SME.DB().gamesTab and (IsGames(channelName) or IsGames(where)) then return true end
end
local function HideList(self, event, msg, sender, _, where, _, _, _, _, channelName)
	if GetTime() - (askedAt[KeyOf(channelName, where)] or -99) < 8 then return true end
end
tinsert(SME.onLogin, function()
	for _, e in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_NOTICE" }) do
		ChatFrame_AddMessageEventFilter(e, HideGames)
	end
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_LIST", HideList)
	-- once the game's own channels have their numbers (and ShaggyGames has had its turn)
	SME.After(12, function() SME.GamesTab() end)
end)

-- ------------------------------------------------------------------------------------------------
-- the channels in a fixed order (a setting). The game gives a channel the first free number when it is joined and
-- brings it back on that number from then on. So those on a wrong number are left and joined again one
-- by one; a number whose channel is not there is held by a channel of our own until the end.
-- The first time on a character the missing ones are joined; one you leave after that stays left. LookingForGroup and
-- GuildRecruitment have no number here, as they are often not to be had (the first, on some servers, only while you use
-- the dungeon finder, the second only without a guild): they are never joined by us, and go behind the others when
-- they are on one of these numbers.
-- ------------------------------------------------------------------------------------------------
local ORDER = { "General", "Trade", "LocalDefense", GAMES, "World" }
local EXTRA = { "LookingForGroup", "GuildRecruitment" }
local GAMES_AT, WORLD_AT, HOLD = 4, 5, "ShaggyHold"
local PLACE = {}
for i, name in ipairs(ORDER) do PLACE[name:lower()] = i end
for i, name in ipairs(EXTRA) do PLACE[name:lower()] = #ORDER + i end
local quietUntil, gaveUp, saidCity = 0, false, false

local function Base(name) return ((name or ""):gsub("%s+%-.*$", "")):lower() end
-- number -> the channel's name in small letters, without the zone; and the other way round
local function Now()
	local at, of = {}, {}
	local ch = { GetChannelList() }
	for i = 1, #ch, 2 do
		local n = tonumber(ch[i])
		if n and type(ch[i + 1]) == "string" then
			local b = Base(ch[i + 1])
			at[n], of[b] = ch[i + 1], n
		end
	end
	return at, of
end
local function Is(name) local _, of = Now() return of[name:lower()] end

-- calls `go` once `ready` says yes, or `late` after `tries` looks (0.4 seconds apart)
local function When(ready, go, late, tries)
	SME.After(0.4, function()
		if ready() then go() elseif tries <= 0 then late() else When(ready, go, late, tries - 1) end
	end)
end

local function PutAway(name)
	for i = 1, NUM_CHAT_WINDOWS or 7 do
		local cf = _G["ChatFrame" .. i]
		if cf and ChatFrame_RemoveChannel then ChatFrame_RemoveChannel(cf, name) end
	end
end

function SME.Order(again)
	if again then gaveUp = false end
	if not SME.DB().channelOrder or SME.moving or gaveUp then return end
	local store = SME.Store()
	local first = not store.channelsSet
	local at, of = Now()
	-- which are wanted: those that are there, and the first time the others as well
	local want, start, city, news = {}, nil, nil, nil
	for k, name in ipairs(ORDER) do
		local there = of[name:lower()]
		want[k] = there or first and (k ~= GAMES_AT or SME.DB().gamesTab)
		if want[k] and there ~= k then
			start = start or k
			if k <= 3 then city = true end
			if k ~= GAMES_AT then news = true end
		end
	end
	if not start then store.channelsSet = true return end
	-- the game's own ones are put in order in a city, where all of them can be joined
	if city and not of.trade and not (first and IsResting()) then
		if not saidCity then saidCity = true SME.Print("your channels are put in order the next time you are in a city.") end
		return
	end
	-- a channel of your own on one of the numbers: it may have a password, so it is never touched
	for k = start, #ORDER do
		if want[k] and at[k] and not PLACE[Base(at[k])] then
			gaveUp = true
			SME.Print("the channels stay as they are: " .. k .. " is taken by " .. at[k] .. ". Leave it (/leave " .. k .. ") and /reload to have them put in order.")
			return
		end
	end

	SME.moving = true
	quietUntil = GetTime() + 90
	-- the chat windows each of them shows in
	local shown = {}
	for i = 1, NUM_CHAT_WINDOWS or 7 do
		local list = { GetChatWindowChannels(i) }
		for j = 1, #list, 2 do
			local b = Base(type(list[j]) == "string" and list[j] or "")
			if PLACE[b] then shown[b] = shown[b] or {} shown[b][i] = true end
		end
	end
	local was, held, lost, wrong, noLfg = of, {}, {}, false, false

	local function Done()
		for _, h in ipairs(held) do LeaveChannelByName(h) end
		SME.moving = nil
		quietUntil = GetTime() + 3
		store.channelsSet = true
		if wrong then gaveUp = true end
		-- (only the games channel moved: that is so at many a login, and not worth a word)
		if news then
			SME.Print(wrong and "the channels could not all be put in order: the game gave out other numbers." or "your channels are in order.")
		end
		if #lost > 0 then SME.Print("not let back in: " .. table.concat(lost, ", ") .. ". Type /join and the name to try again.") end
		if noLfg then SME.Print("LookingForGroup did not let you back in. Some servers only do while you are using the Dungeon Finder: queue first, then type /join LookingForGroup.") end
		RosterChanged()
	end

	-- one of our own on number k, if that is free
	local function Hold(k, go)
		local name = HOLD .. k
		JoinTemporaryChannel(name)
		When(function() return Is(name) end, function()
			if Is(name) == k then held[#held + 1] = name go() return end
			-- (k is kept by the game for a channel you are not in just now, as Trade outside a city)
			LeaveChannelByName(name)
			When(function() return not Is(name) end, go, go, 8)
		end, go, 8)
	end

	-- back into the chat windows it was in; a new one into the first
	local function Windows(name)
		local b = name:lower()
		for i = 1, NUM_CHAT_WINDOWS or 7 do
			local cf = _G["ChatFrame" .. i]
			if cf then
				local on = shown[b] and shown[b][i] or not was[b] and i == 1
				ChatFrame_RemoveChannel(cf, name)
				if on then ChatFrame_AddChannel(cf, name) end
			end
		end
	end
	local Step
	local function Joined(k, name)
		if Is(name) ~= k then wrong = true end
		if k == GAMES_AT then PutAway(name) else Windows(name) end
		Step(k + 1)
	end
	-- what stood in the way, behind the others again
	local behind = {}
	local function Extra(i)
		local name = behind[i]
		if not name then Done() return end
		JoinPermanentChannel(name, nil, DEFAULT_CHAT_FRAME:GetID(), 1)
		When(function() return Is(name) end, function()
			Windows(name)
			Extra(i + 1)
		end, function()
			if name == "LookingForGroup" then noLfg = true else lost[#lost + 1] = name end
			Extra(i + 1)
		end, 8)
	end
	Step = function(k)
		if k > #ORDER then Extra(1) return end
		local there = Now()
		if there[k] then Step(k + 1) return end
		-- (World as you had it written)
		local name = k == WORLD_AT and of.world and at[of.world] or ORDER[k]
		if k < start or not want[k] then
			-- nothing to come after it: no need to hold it
			local more
			for j = k + 1, #ORDER do if want[j] and not there[j] then more = true end end
			if behind[1] then more = true end
			if more then Hold(k, function() Step(k + 1) end) else Step(k + 1) end
			return
		end
		if k == GAMES_AT then JoinTemporaryChannel(name) else JoinPermanentChannel(name, nil, DEFAULT_CHAT_FRAME:GetID(), 1) end
		When(function() return Is(name) end, function() Joined(k, name) end, function()
			if was[name:lower()] then lost[#lost + 1] = name end
			Hold(k, function() Step(k + 1) end)
		end, 8)
	end

	-- out with those on a wrong number, and what is in their way
	local out = {}
	for n, full in pairs(at) do
		local p = PLACE[Base(full)]
		if p and (p <= #ORDER and p ~= n or p > #ORDER and n <= #ORDER) then
			out[#out + 1] = Base(full)
			if p > #ORDER then behind[#behind + 1] = EXTRA[p - #ORDER] end
			LeaveChannelByName(tostring(n))
		end
	end
	local function Gone()
		for _, b in ipairs(out) do if Is(b) then return false end end
		return true
	end
	When(Gone, function() Step(1) end, function() wrong = true Done() end, 20)
end

-- (the leaving and joining is not news)
local function HideMoving(self, event, msg, sender, _, where, _, _, _, _, channelName)
	if GetTime() > quietUntil then return end
	local c = Base((type(channelName) == "string" and channelName ~= "" and channelName or type(where) == "string" and where or ""):gsub("^%d+%.%s*", ""))
	if PLACE[c] or c:find("^" .. HOLD:lower()) then return true end
end
-- A server can say no to a channel for a reason this game has no words for (LookingForGroup for someone who is not
-- using the dungeon finder): its chat then runs into an error. Said here instead, once for all the chat windows.
-- Only when you asked to join (the game tries your old channels by itself at every login, also ones you cannot be in).
local saidNo, askedJoin = {}, -99
if hooksecurefunc then
	for _, fn in ipairs({ "JoinPermanentChannel", "JoinChannelByName", "JoinTemporaryChannel" }) do
		if rawget(_G, fn) then hooksecurefunc(fn, function() if not SME.moving then askedJoin = GetTime() end end) end
	end
end
local function NoWords(self, event, what, _, _, where, _, _, _, _, channelName)
	if type(what) ~= "string" or rawget(_G, "CHAT_" .. what .. "_NOTICE") or rawget(_G, "CHAT_" .. what .. "_NOTICE_BN") then return end
	if not SME.moving and GetTime() - askedJoin < 10 and GetTime() - (saidNo[what] or -9) > 1 then
		saidNo[what] = GetTime()
		local name = type(channelName) == "string" and channelName ~= "" and channelName or type(where) == "string" and where ~= "" and where or "that channel"
		SME.Print(what == "NOT_IN_LFG" and "this server only lets you into LookingForGroup while you are using the Dungeon Finder. Queue first, then type /join LookingForGroup."
			or "the server did not let you into " .. name .. ".")
	end
	return true
end
local function Soon(s) SME.After(s, function() SME.Order() end) end
tinsert(SME.onLogin, function()
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE", NoWords)
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE", HideMoving)
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_JOIN", HideMoving)
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_LEAVE", HideMoving)
	Soon(15)
end)
-- one of them joined later on, or a city entered
SME.On("CHAT_MSG_CHANNEL_NOTICE", function(what, _, _, _, _, _, _, _, channelName)
	if (what == "YOU_JOINED" or what == "YOU_CHANGED") and type(channelName) == "string" and PLACE[Base(channelName)]
		and not SME.moving and GetTime() > quietUntil then
		quietUntil = GetTime()          -- (one look for a handful of them)
		Soon(4)
	end
end)

-- kept through a /reload: saved when the interface goes down, put back when it comes up within ten minutes
SME.On("PLAYER_LOGOUT", function()
	local store = SME.Store()
	store.tabLog = nil
	if not On() or not SME.DB().keepChat then return end
	local keep = Keep()
	for _, log in pairs(logs) do
		while #log > keep do tremove(log, 1) end
	end
	store.tabLog = { at = time(), logs = logs, names = names }
end)
tinsert(SME.onLogin, function()
	local store = SME.Store()
	local saved = store.tabLog
	store.tabLog = nil
	if not On() or not SME.DB().keepChat or type(saved) ~= "table" or type(saved.logs) ~= "table" then return end
	if time() - (saved.at or 0) > 600 then return end
	for key, lines in pairs(saved.logs) do
		if type(key) == "string" and type(lines) == "table" and not logs[key] then logs[key] = lines end
	end
	if type(saved.names) == "table" then
		for key, name in pairs(saved.names) do if type(name) == "string" then names[key] = names[key] or name end end
	end
end)

-- the tabs change when you join or leave something
local function Changed() if SME.TabsChanged then pcall(SME.TabsChanged) end end
for _, e in ipairs({ "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "CHANNEL_UI_UPDATE", "GUILD_ROSTER_UPDATE", "CHAT_MSG_CHANNEL_NOTICE" }) do
	SME.On(e, Changed)
end
