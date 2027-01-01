--[[
	ShaggyMessenger: the other chats, for the tabs of the messenger window.
	Guild (with officer chat), party, raid and every numbered channel you have joined (General, Trade,
	LookingForGroup, your own channels) each keep their last lines (250, or what you set) for this session, so a tab can show them
	and you can answer from the messenger. They come back after a /reload (or a log out and in within ten
	minutes) and are let go of otherwise; the chat windows are not changed by this file.
	The guild, party and raid tabs also give the list of who is there (online guild members, your group), and so do
	the channels, with the Game Masters who are online at the top. The ShaggyAddons channel, which the Shaggy addons
	share and where ShaggyGames players find each other, is joined by itself (a setting).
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
-- The channel the Shaggy addons share. ShaggyGames says hello in it with lines of its own ("SG HI ..."), which are never
-- shown (nor would another addon's be: two capital letters and a word in capitals). It was called ShaggyGames before.
-- With its tab off it is left alone altogether: no tab, no history.
local GAMES, GAMES_KEY = "ShaggyAddons", "CH:shaggyaddons"
local OLD_GAMES, OLD_KEY = "ShaggyGames", "CH:shaggygames"
-- (the channel of ShaggyAnalytics, in which nothing is said, never has one)
-- (nor do the made-up channels that hold a number while the channels are put in another order, further down)
local function Quiet(key) return key == "CH:shaggydata" or key == OLD_KEY or key == GAMES_KEY and not SME.DB().gamesTab or key:find("^CH:smtmp%d+$") ~= nil end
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
		else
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
function SME.IsGamesLine(msg) return type(msg) == "string" and msg:find("^S%u %u+") ~= nil end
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
	if GetTime() - (askedAt[key] or -99) < 30 then return end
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
-- being in the ShaggyAddons channel:
-- in it or not, as the setting says. Every Shaggy addon with a use for the channel joins it by itself and says in a
-- list they all write to (ShaggyAddonsChannel) that it is using it: it is only left when none of them is any more.
-- With ShaggyGames there and its "Across the realm" off, the messenger does not join on its own account at login.
-- `picked`: the box was just ticked.
local gamesWas
function SME.GamesTab(picked)
	local want = SME.DB().gamesTab and On() and true or false
	if want == gamesWas and not picked then return end
	gamesWas = want
	local reg = rawget(_G, "ShaggyAddonsChannel")
	if type(reg) ~= "table" then reg = {} ShaggyAddonsChannel = reg end
	local theirs = rawget(_G, "ShaggyGames") and type(ShaggyGamesDB) == "table"
	if want and theirs and ShaggyGamesDB.lobby == false and not picked and not GamesNumber() then RosterChanged() return end
	reg.ShaggyMessenger = want or nil
	if want and not GamesNumber() then
		JoinTemporaryChannel(GAMES)
		for i = 1, NUM_CHAT_WINDOWS or 7 do
			local cf = _G["ChatFrame" .. i]
			if cf and ChatFrame_RemoveChannel then ChatFrame_RemoveChannel(cf, GAMES) end
		end
	elseif not want and GamesNumber() and not next(reg) then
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
	SME.After(12, function()
		-- (the channel it was before: left, and its tab forgotten)
		local old = GetChannelName(OLD_GAMES)
		if old and old > 0 and not (rawget(_G, "ShaggyGames") and rawget(_G, "ShaggyAddonsChannel") == nil) then LeaveChannelByName(OLD_GAMES) end
		names[OLD_KEY], logs[OLD_KEY] = nil, nil
		SME.GamesTab()
	end)
end)

-- A server can say no to a channel for a reason this game has no words for (LookingForGroup for someone who is not
-- using the dungeon finder): its chat then runs into an error. Said here instead, once for all the chat windows.
-- Only when you asked to join (the game tries your old channels by itself at every login, also ones you cannot be in).
local saidNo, askedJoin = {}, -99
if hooksecurefunc then
	for _, fn in ipairs({ "JoinPermanentChannel", "JoinChannelByName", "JoinTemporaryChannel" }) do
		if rawget(_G, fn) then hooksecurefunc(fn, function() askedJoin = GetTime() end) end
	end
end
local function NoWords(self, event, what, _, _, where, _, _, _, _, channelName)
	if type(what) ~= "string" or rawget(_G, "CHAT_" .. what .. "_NOTICE") or rawget(_G, "CHAT_" .. what .. "_NOTICE_BN") then return end
	if GetTime() - askedJoin < 10 and GetTime() - (saidNo[what] or -9) > 1 then
		saidNo[what] = GetTime()
		local name = type(channelName) == "string" and channelName ~= "" and channelName or type(where) == "string" and where ~= "" and where or "that channel"
		SME.Print(what == "NOT_IN_LFG" and "this server only lets you into LookingForGroup while you are using the Dungeon Finder. Queue first, then type /join LookingForGroup."
			or "the server did not let you into " .. name .. ".")
	end
	return true
end
tinsert(SME.onLogin, function()
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE", NoWords)
	-- (settings of an older way to order the channels, which is no more)
	SME.DB().channelOrder, SME.Store().channelsSet = nil, nil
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

-- ------------------------------------------------------------------------------------------------
-- The order of the channels: drag a channel in the game's own chat settings (Global Channels) to give it another
-- number. The game has no way to renumber a channel: a channel gets the lowest free number when it is joined. So the
-- ones that move are left and joined again one after the other, lowest number first, with a made-up channel in every
-- number that has to stay free (left again at the end). The chat windows they were shown in, and their colours, go
-- with them. LookingForGroup is never moved: a server may only let you in while you are in the Dungeon Finder.
-- ------------------------------------------------------------------------------------------------
local FIXED = { lookingforgroup = true }
local WAIT, GAP, SLOTS = 10, 1, 10            -- how long the server gets for an answer; between two asks; numbers there are
local run                                      -- the reordering under way
local runner = CreateFrame("Frame")
runner:Hide()

local function Joined()                        -- { { number, name }... } by number, and name (lower) -> number
	local list, at = {}, {}
	local t = { GetChannelList() }
	for i = 1, #t, 2 do
		if type(t[i]) == "number" and type(t[i + 1]) == "string" then
			list[#list + 1] = { t[i], t[i + 1] }
			at[t[i + 1]:lower()] = t[i]
		end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list, at
end
-- what was asked and what came of it, step by step: kept from the last time (ShaggyMessengerDB), to see afterwards
-- why a server did not do as asked
local function Note(text)
	local r = run
	if not r then return end
	local list = Joined()
	local now = {}
	for _, c in ipairs(list) do now[#now + 1] = c[1] .. ":" .. c[2] end
	r.log[#r.log + 1] = ("%.1f %s | %s"):format(GetTime() - r.t0, text, table.concat(now, " "))
	if #r.log > 120 then tremove(r.log, 1) end
end
local function LowestFree(at)
	local used = {}
	for _, n in pairs(at) do used[n] = true end
	for s = 1, SLOTS do if not used[s] then return s end end
end

local function Finish(why)
	local r = run
	Note("the end" .. (why and ": " .. why or ""))
	SME.Store().orderLog = r.log
	run = nil
	SME.orderDone = GetTime()
	runner:Hide()
	local list, at = Joined()
	for _, name in ipairs(r.temps) do if at[name:lower()] then LeaveChannelByName(name) end end
	-- the chat windows each one was in, and its colour, at its new number
	for _, m in ipairs(r.moved) do
		local id = at[m.name:lower()]
		if id then
			for f = 1, NUM_CHAT_WINDOWS or 7 do
				if m.frames[f] then AddChatWindowChannel(f, m.name) else RemoveChatWindowChannel(f, m.name) end
			end
			if m.r then
				ChangeChatColor("CHANNEL" .. id, m.r, m.g, m.b)
				if SetChatColorNameByClass then SetChatColorNameByClass("CHANNEL" .. id, m.byClass and true or false) end
			end
		end
	end
	for f = 1, NUM_CHAT_WINDOWS or 7 do
		local cf = _G["ChatFrame" .. f]
		if cf and ChatFrame_RegisterForChannels then ChatFrame_RegisterForChannels(cf, GetChatWindowChannels(f)) end
	end
	local lost, off = {}, {}
	for _, m in ipairs(r.moved) do
		local id = at[m.name:lower()]
		if not id then lost[#lost + 1] = m.name elseif id ~= m.to then off[#off + 1] = m.name end
	end
	if #lost > 0 then SME.Print("the channels are in their new order, but the server did not let you back into: " .. table.concat(lost, ", ") .. ". Join it again with /join.")
	elseif why then SME.Print("the channel order was not changed all the way: " .. why)
	elseif #off > 0 then SME.Print("the channels were joined again, but not all got the number asked for: " .. table.concat(off, ", ") .. ".")
	else SME.Print("the channels have their new numbers.") end
	-- (the list in the chat settings, if it is still open)
	SME.After(0.6, function()
		local page = rawget(_G, "ChatConfigChannelSettings")
		if page and page:IsVisible() then page:Hide() page:Show() end
		RosterChanged()
	end)
end

-- one thing at a time: what is asked of the server, and what must be so before the next
local function Step()
	local r = run
	local _, at = Joined()
	if r.waiting then
		if r.waiting(at) then
			r.waiting = nil
			r.pause = GAP
			-- (did it get the number it was to get? If not, this game does not hand out the lowest free number, or the
			-- server let something through late: no more made-up channels then, the rest is joined as it comes)
			local asked = r.asked
			r.asked = nil
			if asked then
				local got = at[asked.name:lower()]
				Note("in: " .. asked.name .. " at " .. tostring(got) .. ", expected " .. asked.want)
				if got ~= asked.want and not r.plain then r.plain = true Note("plain from here") end
			else Note("left") end
		elseif GetTime() > r.until_ then
			-- (no answer for a channel to join: it is given up, and the rest is joined without made-up channels, since
			-- the numbers can no longer be counted on)
			if r.asked then
				Note("no answer: " .. r.asked.name)
				if r.joining then r.joining.gone = true end
				r.joining, r.asked, r.waiting = nil, nil, nil
				r.plain = true
			else Finish("the server did not answer.") end
		end
		return
	end
	-- (plain: the made-up channels go first, so that they hold no numbers)
	if r.plain and not r.cleared then
		r.cleared = true
		local some = false
		for _, name in ipairs(r.temps) do if at[name:lower()] then LeaveChannelByName(name) some = true end end
		if some then
			r.waiting = function(now) for _, name in ipairs(r.temps) do if now[name:lower()] then return false end end return true end
			r.until_ = GetTime() + WAIT
			return
		end
	end
	if r.leave then
		for _, m in ipairs(r.moved) do if at[m.name:lower()] then LeaveChannelByName(m.name) end end
		r.leave = nil
		Note("leaving")
		r.waiting = function(now) for _, m in ipairs(r.moved) do if now[m.name:lower()] then return false end end return true end
		r.until_ = GetTime() + WAIT
		return
	end
	-- the next one to join: the one with the lowest number to get
	local nextOne
	for _, m in ipairs(r.moved) do
		if not m.done and not m.gone and (not nextOne or m.to < nextOne.to) then nextOne = m end
	end
	if not nextOne then Finish() return end
	local free = LowestFree(at)
	if not free then Finish("there is no free channel number.") return end
	if free < nextOne.to and not r.plain then
		-- (a number that stays free, or belongs to one further down: a made-up channel holds it for now)
		local name = "smtmp" .. math.random(100000, 999999)
		r.temps[#r.temps + 1] = name
		Note("ask: " .. name .. " for " .. free)
		JoinTemporaryChannel(name)
		r.waiting = function(now) return now[name:lower()] ~= nil end
		r.joining = nil
		r.asked = { name = name, want = free }
	else
		local first
		for f = 1, NUM_CHAT_WINDOWS or 7 do if nextOne.frames[f] then first = f break end end
		Note("ask: " .. nextOne.name .. " for " .. nextOne.to .. " (lowest free " .. free .. ")")
		if first then JoinPermanentChannel(nextOne.name, nil, first) else JoinTemporaryChannel(nextOne.name) end
		nextOne.done = true
		r.joining = nextOne
		r.asked = { name = nextOne.name, want = free }
		r.waiting = function(now) return now[nextOne.name:lower()] ~= nil end
	end
	r.until_ = GetTime() + WAIT
end
runner:SetScript("OnUpdate", function(self, e)
	if not run then self:Hide() return end
	run.pause = (run.pause or 0) - e
	if run.pause > 0 then return end
	run.pause = 0.1
	local ok, err = pcall(Step)
	if not ok then
		if run then Finish("something went wrong.") end
		geterrorhandler()(err)
	end
end)
-- (what the game says of all the leaving and joining is not news)
local function HideRun() if run or (SME.orderDone and GetTime() - SME.orderDone < 2) then return true end end

-- order: the names of the channels as they are to be numbered, first to last. The numbers in use stay the ones in
-- use (a number that is free now, like Trade's outside of a city, stays free); a channel in FIXED keeps its own.
local function Plan(order)
	local list, at = Joined()
	local slots, names = {}, {}
	for _, c in ipairs(list) do if not FIXED[c[2]:lower()] then slots[#slots + 1] = c[1] end end
	for _, name in ipairs(order) do if at[name:lower()] and not FIXED[name:lower()] then names[#names + 1] = name end end
	if #names ~= #slots then return nil end
	local moved = {}
	for k, name in ipairs(names) do
		local from = at[name:lower()]
		if from ~= slots[k] then
			local info = ChatTypeInfo and ChatTypeInfo["CHANNEL" .. from]
			local m = { name = name, from = from, to = slots[k], frames = {}, r = info and info.r, g = info and info.g, b = info and info.b, byClass = info and info.colorNameByClass }
			for f = 1, NUM_CHAT_WINDOWS or 7 do
				local t = { GetChatWindowChannels(f) }
				for i = 1, #t, 2 do if type(t[i]) == "string" and t[i]:lower() == name:lower() then m.frames[f] = true end end
			end
			moved[#moved + 1] = m
		end
	end
	return moved
end

StaticPopupDialogs["SHAGGYMESSENGER_ORDER"] = {
	text = "%s", button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel", timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function(self, order)
		if run then return end
		local moved = Plan(order)
		if not moved or #moved == 0 then return end
		run = { moved = moved, temps = {}, leave = true, pause = 0, log = {}, t0 = GetTime() }
		for _, m in ipairs(moved) do Note(("plan: %s %d -> %d"):format(m.name, m.from, m.to)) end
		runner:Show()
	end,
}
function SME.ChannelOrder(order)
	if run then SME.Print("the channels are being renumbered already.") return end
	local moved = Plan(order)
	if not moved then return end
	if #moved == 0 then SME.Print("nothing changes: LookingForGroup keeps its number, and the others are in that order already.") return end
	table.sort(moved, function(a, b) return a.to < b.to end)
	local lines = {}
	for _, m in ipairs(moved) do lines[#lines + 1] = ("%d. %s  (was %d)"):format(m.to, m.name, m.from) end
	local dialog = StaticPopup_Show("SHAGGYMESSENGER_ORDER", "New channel numbers:\n\n" .. table.concat(lines, "\n")
		.. "\n\nThese channels are left and joined again, which others in them may see. A channel with a password is not joined again, and one you own gets another owner.")
	if dialog then dialog.data = order end
end

-- the handles in the chat settings: one over each channel's name, to drag it by
local handles, marker = {}, nil
local function Row(i) return rawget(_G, "ChatConfigChannelSettingsLeftCheckBox" .. i) end
local function Gap()                         -- after how many rows the mouse is
	local _, y = GetCursorPosition()
	local n, count = 0, 0
	for i = 1, 20 do
		local row = Row(i)
		if not (row and row:IsShown() and row:GetTop()) then break end
		count = i
		local s = row:GetEffectiveScale()
		if y < (row:GetTop() + row:GetBottom()) / 2 * s then n = i end
	end
	return n, count
end
local function SyncHandles()
	local box = rawget(_G, "ChatConfigChannelSettingsLeft")
	if not box then return end
	local list = Joined()
	for i = 1, math.max(#list, #handles) do
		local row, h = Row(i), handles[i]
		if i <= #list and row and row:IsShown() then
			if not h then
				h = CreateFrame("Button", nil, box)
				local hi = h:CreateTexture(nil, "HIGHLIGHT")
				hi:SetAllPoints()
				hi:SetTexture(1, 0.82, 0, 0.12)
				h:RegisterForDrag("LeftButton")
				h:RegisterForClicks("LeftButtonUp")
				h:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
					GameTooltip:SetText(self.fixed and "This channel keeps its number" or "Drag to give this channel another number")
					GameTooltip:AddLine(self.fixed and "A server may only let you into it while you are in the Dungeon Finder, so it is not left and joined again."
						or "You are asked before anything is changed.", 1, 1, 1, true)
					GameTooltip:Show()
				end)
				h:SetScript("OnLeave", function() GameTooltip:Hide() end)
				-- (a click on the name still ticks the box, as it did)
				h:SetScript("OnClick", function(self)
					local check = rawget(_G, "ChatConfigChannelSettingsLeftCheckBox" .. self.i .. "Check")
					if check and check.Click then check:Click() end
				end)
				h:SetScript("OnDragStart", function(self)
					if self.fixed or run then return end
					self.dragging = true
					self:LockHighlight()
					if not marker then
						marker = CreateFrame("Frame", nil, box)
						marker:SetFrameLevel(box:GetFrameLevel() + 20)
						marker:SetHeight(2)
						local t = marker:CreateTexture(nil, "OVERLAY")
						t:SetAllPoints()
						t:SetTexture(1, 0.82, 0, 1)
					end
					marker:SetScript("OnUpdate", function(m)
						local g, count = Gap()
						local at = Row(g == 0 and 1 or g)
						if not at or count == 0 then return end
						m:ClearAllPoints()
						if g == 0 then m:SetPoint("BOTTOMLEFT", at, "TOPLEFT", 0, 0) m:SetPoint("BOTTOMRIGHT", at, "TOPRIGHT", 0, 0)
						else m:SetPoint("TOPLEFT", at, "BOTTOMLEFT", 0, 0) m:SetPoint("TOPRIGHT", at, "BOTTOMRIGHT", 0, 0) end
					end)
					marker:Show()
				end)
				h:SetScript("OnDragStop", function(self)
					if not self.dragging then return end
					self.dragging = nil
					self:UnlockHighlight()
					if marker then marker:Hide() end
					local g = Gap()
					local from = self.i
					if g == from or g == from - 1 then return end          -- (dropped where it was)
					local now, order = Joined(), {}
					for k, c in ipairs(now) do if k ~= from then order[#order + 1] = c[2] end end
					tinsert(order, g < from and g + 1 or g, now[from][2])
					SME.ChannelOrder(order)
				end)
				handles[i] = h
			end
			h.i, h.fixed = i, FIXED[list[i][2]:lower()] or false
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", row, "TOPLEFT", 26, 0)
			h:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 26, 0)
			h:SetWidth(160)
			h:SetFrameLevel(row:GetFrameLevel() + 6)
			h:Show()
		elseif h then h:Hide() end
	end
end
-- (what the server says meanwhile goes into the notes)
SME.On("CHAT_MSG_CHANNEL_NOTICE", function(what, _, _, where, _, _, _, number, channelName)
	if run then Note("server: " .. tostring(what) .. " " .. tostring(number) .. " " .. tostring(channelName ~= "" and channelName or where)) end
end)
tinsert(SME.onLogin, function()
	ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL_NOTICE", HideRun)
	if rawget(_G, "CreateChatChannelList") then hooksecurefunc("CreateChatChannelList", function() SME.After(0.05, SyncHandles) end) end
	local page = rawget(_G, "ChatConfigChannelSettings")
	if page then page:HookScript("OnShow", function() SME.After(0.05, SyncHandles) end) end
end)
