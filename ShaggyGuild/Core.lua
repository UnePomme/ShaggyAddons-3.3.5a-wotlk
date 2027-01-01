--[[
	ShaggyGuild: looking after a guild (new code by Shaggy).

	  Roster       everybody in the guild, to sort, search and narrow down (class, rank, level, online, away for how long);
	               several can be ticked, and promoted, demoted, set to a rank, invited or removed together (Roster.lua)
	  Details      one member: notes to change, who is whose other character, and what has happened with them
	  History      who joined, left, was removed, went up or down in rank, or gained a level, kept for as long as you like: the
	               game itself remembers only the last hundred things (this file; the page is in Pages.lua)
	  Recruiting   whom you asked to join, when, and what they answered
	  Control      the ranks and what they may do, for the guild master (Control.lua)
	  Message      the message of the day and the guild's information, and the guild in numbers

	What your rank may not do is not offered. Nothing is done to anybody without your click, and removing asks first.
	Command: /sguild. It wears the Shaggy look (skin\ShaggySkin.lua).
]]
if ShaggyGuild then return end
ShaggyGuild = {}
local SG = ShaggyGuild
local MOST = 4000                       -- so many lines of history are kept for a guild

function SG.Print(m) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyGuild|r: " .. m) end

function SG.DB()
	ShaggyGuildDB = type(ShaggyGuildDB) == "table" and ShaggyGuildDB or {}
	local db = ShaggyGuildDB
	db.guilds = db.guilds or {}
	db.days = db.days or 30
	return db
end
-- what is kept for the guild you are in: { members, log, alts, asked, scan }
function SG.Guild()
	local name = IsInGuild() and GetGuildInfo("player")
	if not name then return nil end
	local all, realm = SG.DB().guilds, GetRealmName() or "?"
	all[realm] = all[realm] or {}
	local g = all[realm][name]
	if not g then g = {} all[realm][name] = g end
	g.log, g.alts, g.asked = g.log or {}, g.alts or {}, g.asked or {}
	return g, name
end
function SG.Me() return UnitName("player") end
-- "bOB" is Bob
function SG.Proper(name)
	name = strtrim(name or "")
	return (name:gsub("^([%z\1-\127\194-\244][\128-\191]*)(.*)$", function(a, b) return a:upper() .. b:lower() end))
end

-- ------------------------------------------------------------------------------------------------
-- events, and things to do a little later
-- ------------------------------------------------------------------------------------------------
local handlers, later = {}, {}
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, ...)
	for _, f in ipairs(handlers[event] or {}) do
		local ok, why = pcall(f, ...)
		if not ok then geterrorhandler()(why) end
	end
end)
function SG.On(event, f)
	if not handlers[event] then handlers[event] = {} ev:RegisterEvent(event) end
	tinsert(handlers[event], f)
end
-- (one of each name: asked for again, it waits anew)
function SG.Later(name, seconds, f) later[name] = { GetTime() + seconds, f } end
ev:SetScript("OnUpdate", function()
	local now = GetTime()
	local due
	for name, l in pairs(later) do
		if now >= l[1] then due = due or {} due[#due + 1] = name end
	end
	if not due then return end
	-- (gathered first: what is done may ask for more)
	for _, name in ipairs(due) do
		local l = later[name]
		if l and now >= l[1] then
			later[name] = nil
			local ok, why = pcall(l[2])
			if not ok then geterrorhandler()(why) end
		end
	end
end)
-- the open page draws itself again
function SG.Changed() if SG.Redraw then SG.Later("draw", 0.1, SG.Redraw) end end

-- ------------------------------------------------------------------------------------------------
-- history: { when, what, who, by whom, more }. What: join, left, kick, promote, demote, level, invite
-- The same thing is heard of in up to three ways: the line in the chat (exact), the guild's own log (to the hour), and the
-- roster being different from the last time (somewhere between the two). It is written down once.
-- ------------------------------------------------------------------------------------------------
local GROUP = { left = "gone", kick = "gone" }
local function Same(a, b) return (GROUP[a] or a) == (GROUP[b] or b) end
function SG.Note(what, who, by, more, at, from, to)
	local g = SG.Guild()
	if not g or not who then return end
	local log = g.log
	at = at or time()
	from, to = from or at - 60, to or at + 60
	for k = #log, 1, -1 do
		local e = log[k]
		if e[1] < from then break end
		if e[1] <= to and e[3] == who and Same(e[2], what) and (e[5] == more or not e[5] or not more) then
			-- (known already: only what was missing)
			if by and not e[4] then e[4] = by end
			if what == "kick" then e[2] = "kick" end
			if more and not e[5] then e[5] = more end
			return
		end
	end
	local k = #log + 1
	while k > 1 and log[k - 1][1] > at do k = k - 1 end
	tinsert(log, k, { at, what, who, by or false, more or false })
	while #log > MOST do tremove(log, 1) end
	SG.Changed()
	return true
end

-- the lines of the chat. (The game's own sentences, in its language, turned into patterns)
local function Pattern(words)
	if type(words) ~= "string" then return nil end
	words = words:gsub("%%%d?%$?s", "\1"):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("\1", "(.+)")
	return "^" .. words .. "$"
end
local function Rank(who, rank)
	local g = SG.Guild()
	local m = g and g.members and g.members[who]
	local row = SG.rows and SG.rows[who]
	for i = 1, GuildControlGetNumRanks() or 0 do
		if GuildControlGetRankName(i) == rank then
			if m then m.rank = i - 1 end
			if row then row.rank, row.ri = rank, i - 1 end
		end
	end
end
local HEARD = {
	{ "ERR_GUILD_JOIN_S", function(who)
		SG.Note("join", who)
		SG.Answer(who, "joined")
		SG.Ask(3)
	end },
	{ "ERR_GUILD_LEAVE_S", function(who) SG.Note("left", who) SG.Ask(3) end },
	{ "ERR_GUILD_REMOVE_SS", function(who, by) SG.Note("kick", who, by) if SG.Did then SG.Did("remove", who, by) end SG.Ask(3) end },
	{ "ERR_GUILD_PROMOTE_SSS", function(by, who, rank) SG.Note("promote", who, by, rank) Rank(who, rank) if SG.Did then SG.Did("promote", who, by) end SG.Changed() end },
	{ "ERR_GUILD_DEMOTE_SSS", function(by, who, rank) SG.Note("demote", who, by, rank) Rank(who, rank) if SG.Did then SG.Did("demote", who, by) end SG.Changed() end },
	{ "ERR_GUILD_INVITE_S", function(who) SG.Asked(who) end },
	{ "ERR_GUILD_DECLINE_S", function(who) SG.Answer(who, "declined") end },
	{ "ERR_ALREADY_IN_GUILD_S", function(who) SG.Answer(who, "in a guild", true) end },
	{ "ERR_ALREADY_INVITED_TO_GUILD_S", function(who) SG.Answer(who, "asked by another guild", true) end },
	{ "ERR_GUILD_PLAYER_NOT_FOUND_S", function(who) SG.Answer(who, "not online", true) end },
}
for _, h in ipairs(HEARD) do h[3] = Pattern(rawget(_G, h[1])) end
SG.On("CHAT_MSG_SYSTEM", function(line)
	if not line or not IsInGuild() then return end
	for _, h in ipairs(HEARD) do
		if h[3] then
			local a, b, c = line:match(h[3])
			if a then h[2](a, b, c) return end
		end
	end
end)

-- the guild's own log
local KIND = { join = "join", quit = "left", remove = "kick", promote = "promote", demote = "demote", invite = "invite" }
SG.On("GUILD_EVENT_LOG_UPDATE", function()
	local g = SG.Guild()
	if not g then return end
	for i = 1, GetNumGuildEvents() or 0 do
		local kind, a, b, rank, year, month, day, hour = GetGuildEventInfo(i)
		local what = KIND[kind or ""]
		if what and a then
			local ago = ((year or 0) * 365 + (month or 0) * 30 + (day or 0)) * 86400 + (hour or 0) * 3600
			local at, slack = time() - ago, 7200 + ago * 0.04
			local who, by = b, a
			if what == "join" or what == "left" then who, by = a, nil end
			if who then
				SG.Note(what, who, by, (what == "promote" or what == "demote") and rank or nil, at, at - slack, at + slack)
				if what == "invite" and not g.asked[who] and at > math.max(g.forgotAll or 0, g.forgot and g.forgot[who] or 0) + 3600 then g.asked[who] = { at = at, by = by, n = 1 } end
			end
		end
	end
	SG.Changed()
end)

-- ------------------------------------------------------------------------------------------------
-- the roster: SG.rows[name] = { name, rank, ri (0: the guild master), level, class, className, zone, note, onote, online, days, i }
-- ------------------------------------------------------------------------------------------------
SG.rows, SG.list = {}, {}
local stamp = 0
-- the game gives those who are offline only when it is told to show them. It is told so while they are needed, and then set
-- back to what you have in the game's own guild window
local showing
function SG.Full(on)
	if on then
		if showing == nil then showing = GetGuildRosterShowOffline() and true or false end
		if not GetGuildRosterShowOffline() then SetGuildRosterShowOffline(true) end
	elseif showing ~= nil then
		local was = showing
		showing = nil
		if not was then SetGuildRosterShowOffline(false) end
	end
	-- (the tick for it in the game's guild window)
	if GuildFrameLFGButton then GuildFrameLFGButton:SetChecked(GetGuildRosterShowOffline() and true or false) end
end

local function Compare(g)
	local since = (g.scan or time()) - 7200
	local old = g.members
	local now = time()
	if old then
		for _, r in ipairs(SG.list) do
			local m = old[r.name]
			if not m then
				SG.Note("join", r.name, nil, nil, now, since, now + 60)
			else
				if r.level > (m.level or 0) then SG.Note("level", r.name, nil, r.level, now, since, now + 60) end
				if m.rank and r.ri ~= m.rank then SG.Note(r.ri < m.rank and "promote" or "demote", r.name, nil, r.rank, now, since, now + 60) end
			end
		end
		for name in pairs(old) do
			if not SG.rows[name] then SG.Note("left", name, nil, nil, now, since, now + 60) end
		end
	end
	local new = {}
	for _, r in ipairs(SG.list) do
		local m = old and old[r.name]
		-- (since: when they joined, for who joined after this began to look)
		local joined
		if m then joined = m.since elseif old then joined = now end
		new[r.name] = { level = r.level, rank = r.ri, class = r.class, since = joined }
	end
	g.members, g.scan = new, now
end

local readAt = -99
function SG.Read()
	local g = SG.Guild()
	if not g then wipe(SG.rows) wipe(SG.list) return end
	readAt = GetTime()
	stamp = stamp + 1
	local n, seen = GetNumGuildMembers(true) or 0, 0
	for i = 1, n do
		local name, rank, ri, level, className, zone, note, onote, online, status, class = GetGuildRosterInfo(i)
		if name then
			seen = seen + 1
			local r = SG.rows[name]
			if not r then r = { name = name } SG.rows[name] = r end
			r.rank, r.ri, r.level, r.class, r.className, r.zone = rank or "", ri or 0, level or 0, class or "", className or "", zone or ""
			r.note, r.onote, r.online, r.status, r.i, r.stamp = note or "", onote or "", online and true or false, status or "", i, stamp
			if r.online then r.days = 0
			else
				local y, m, d, h = GetGuildRosterLastOnline(i)
				r.days = (y or 0) * 365 + (m or 0) * 30 + (d or 0) + (h or 0) / 24
			end
		end
	end
	-- (all of them, or only those who are online?)
	local whole = n > 0 and seen == n
	if whole then
		for name, r in pairs(SG.rows) do if r.stamp ~= stamp then SG.rows[name] = nil end end
		wipe(SG.list)
		for _, r in pairs(SG.rows) do SG.list[#SG.list + 1] = r end
		table.sort(SG.list, function(a, b) return a.name < b.name end)
		-- (a roster is not looked at before the guild's own log was heard: that one knows who did it)
		if SG.ready then Compare(g) end
	end
	SG.Changed()
	return whole
end

-- asking the server for the roster: it answers once in ten seconds
local askedAt = -99
function SG.Ask(wait)
	local left = math.max(wait or 0, askedAt + 10.5 - GetTime())
	SG.Later("ask", left, function()
		if not IsInGuild() then return end
		askedAt = GetTime()
		GuildRoster()
	end)
end
function SG.IsOpen() return SG.window and SG.window:IsShown() end
SG.On("GUILD_ROSTER_UPDATE", function()
	if not IsInGuild() then return end
	-- (open: at once. Closed: now and then, for the history)
	if SG.IsOpen() then
		-- (turned off in the game's window meanwhile: it is needed here, and set so when this closes)
		if not GetGuildRosterShowOffline() then showing = false SG.Full(true) end
		SG.Later("read", 0.2, SG.Read)
	elseif SG.ready and GetTime() - readAt > 300 and not (FriendsFrame and FriendsFrame:IsShown()) then
		readAt = GetTime()
		SG.Full(true)
		SG.Later("read", 0.5, function() SG.Read() if not SG.IsOpen() then SG.Full(false) end end)
	end
end)
local function Round() SG.Ask() SG.Later("round", 600, Round) end
SG.On("PLAYER_LOGIN", function()
	SG.DB()
	SG.Later("start", 8, function()
		if IsInGuild() then QueryGuildEventLog() end
		SG.Later("ready", 4, function() SG.ready = true readAt = -999 Round() end)
	end)
end)
SG.On("PLAYER_GUILD_UPDATE", function() SG.Changed() end)
SG.On("GUILD_MOTD", function() SG.Changed() end)

-- ------------------------------------------------------------------------------------------------
-- whose other character somebody is: alts[other] = main
-- ------------------------------------------------------------------------------------------------
function SG.Main(name) local g = SG.Guild() return g and g.alts[name] or nil end
function SG.Alts(main)
	local out, g = {}, SG.Guild()
	for alt, m in pairs(g and g.alts or {}) do if m == main then out[#out + 1] = alt end end
	table.sort(out)
	return out
end
-- everybody who is the same player, the main first
function SG.Player(name)
	local main = SG.Main(name) or name
	local out = SG.Alts(main)
	tinsert(out, 1, main)
	return out
end
function SG.SetMain(name, main)
	local g = SG.Guild()
	if not g then return end
	main = main and main ~= "" and SG.Proper(main) or nil
	if main then main = g.alts[main] or main end
	if main == name then
		-- (made the main one: the others follow)
		local old = g.alts[name]
		if old then
			for _, other in ipairs(SG.Player(name)) do g.alts[other] = name end
			g.alts[name] = nil
		end
	else
		if main then for _, other in ipairs(SG.Alts(name)) do g.alts[other] = main end end
		g.alts[name] = main
	end
	SG.Changed()
end
-- how long the player has been away, on whichever character was seen last
function SG.Away(name)
	local best, on
	for _, other in ipairs(SG.Player(name)) do
		local r = SG.rows[other]
		if r and (not best or r.days < best) then best, on = r.days, other end
	end
	return best or 0, on
end
-- what the notes say: a note with "alt" and the name of a member in it, or with nothing but such a name
function SG.FromNotes()
	local out, g = {}, SG.Guild()
	if not g then return out end
	for _, r in ipairs(SG.list) do
		if not g.alts[r.name] and #SG.Alts(r.name) == 0 then
			for _, note in ipairs({ r.note, r.onote }) do
				local low = " " .. note:lower() .. " "
				local says = low:find("%f[%a]alts?%f[%A]") or low:find("%f[%a]twink%f[%A]")
				local found
				for word in note:gmatch("[^%s%p]+") do
					local name = SG.Proper(word)
					if name ~= r.name and SG.rows[name] and (says or strtrim(note):lower() == name:lower()) then found = found or name end
				end
				if found then out[#out + 1] = { r.name, found } break end
			end
		end
	end
	return out
end

-- ------------------------------------------------------------------------------------------------
-- recruiting: asked[name] = { at, by, n (how often), answer, answered }
-- ------------------------------------------------------------------------------------------------
-- what became of it: from the roster, then from the history since the invitation, then what they answered. Whoever never came
-- counts as declined. Gives the word, and by whom somebody was removed
function SG.Became(name, a)
	if SG.rows[name] then return "in the guild" end
	local g = SG.Guild()
	-- (the guild's own log knows only the hour)
	local from = (a.at or 0) - 7200
	for k = g and #g.log or 0, 1, -1 do
		local e = g.log[k]
		if e[1] < from then break end
		if e[3] == name then
			if a.answer and a.answer ~= "joined" and (a.answered or 0) >= e[1] then break end
			if e[2] == "kick" then return "removed", e[4] or nil end
			if e[2] == "left" or e[2] == "join" and #SG.list > 0 then return "left" end
		end
	end
	if a.answer == "joined" then return #SG.list > 0 and "left" or "joined" end
	if a.answer then return a.answer end
	if time() - a.at <= 90 then return "waiting" end
	-- (before the roster is there, nobody can tell)
	return #SG.list > 0 and "declined" or "no answer"
end
local trying
hooksecurefunc("GuildInvite", function(name)
	local g = SG.Guild()
	name = name and SG.Proper(name)
	if not g or not name or name == "" then return end
	trying = { name, GetTime() }
	local a = g.asked[name]
	if a and time() - a.at > 60 then
		SG.Print(("%s was asked before, on %s%s: %s."):format(name, date("%b %d", a.at), a.by and a.by ~= SG.Me() and " by " .. a.by or "", (SG.Became(name, a))))
	end
end)
-- off the list of invitations: one, or everybody. (When is kept, or the guild's own log would bring them back)
StaticPopupDialogs["SHAGGYGUILD_FORGET"] = { text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function(self)
		local g, name = SG.Guild(), self.data
		if not g or not name then return end
		if name == true then
			g.asked, g.forgot, g.forgotAll = {}, nil, time()
			SG.Print("the invitations are forgotten.")
		else
			g.asked[name] = nil
			g.forgot = g.forgot or {}
			g.forgot[name] = time()
			SG.Print(name .. " is forgotten.")
		end
		SG.Changed()
	end }
function SG.Forget(name)
	local g = SG.Guild()
	if not g then SG.Print("you are not in a guild.") return end
	name = SG.Proper(name)
	local words
	if name ~= "" then
		if not g.asked[name] then SG.Print(name .. " is not among the invitations.") return end
		words = "Forget that " .. name .. " was invited?"
	else
		local n = 0
		for _ in pairs(g.asked) do n = n + 1 end
		if n == 0 then SG.Print("there are no invitations to forget.") return end
		words = ("Forget all %d invitations on the Recruiting page?\n\nThis cannot be undone. The guild and its history stay as they are."):format(n)
	end
	local d = StaticPopup_Show("SHAGGYGUILD_FORGET", words)
	if d then d.data = name == "" or name end
end
function SG.Asked(name)
	local g = SG.Guild()
	if not g then return end
	local a = g.asked[name] or { n = 0 }
	a.n, a.at, a.by, a.answer, a.answered = (a.n or 0) + 1, time(), SG.Me(), nil, nil
	g.asked[name] = a
	SG.Changed()
end
-- (only: only when it was you who just tried it. The game says the same words on other occasions)
function SG.Answer(name, answer, only)
	local g = SG.Guild()
	if not g then return end
	name = SG.Proper(name)
	if only then
		if not trying or trying[1] ~= name or GetTime() - trying[2] > 10 then return end
		if not g.asked[name] then g.asked[name] = { at = time(), by = SG.Me(), n = 0 } end
	end
	local a = g.asked[name]
	if not a then return end
	if answer == "joined" and a.answer == "joined" then return end
	a.answer, a.answered = answer, time()
	SG.Changed()
end
