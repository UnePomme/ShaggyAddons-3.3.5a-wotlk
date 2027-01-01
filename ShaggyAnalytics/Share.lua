--[[
	ShaggyAnalytics: "Send Analytics". Off until the player ticks it; with it off nothing here does anything.
	With it on, this character sits in the channel the Shaggy addons share (SA.CHANNEL), in which this addon never says
	anything: it is only how the collector finds those who send. The collector asks by an addon whisper, "?1 <day>", and is answered by addon whispers
	with this character's numbers of that day and later, a day at a time.

	What goes into a day (Pack): time played, frames, slow frames, logins; and for each Shaggy addon its version, windows,
	commands, names of the settings changed, errors, memory, processor time. Left out: account, realm, other characters, what a
	setting was changed to, words after a command unless they are one of the addons' own (WORDS), anything in a setting's name
	that looks like a player's name, and what the errors of other addons said (only how many).
]]
local SA = ShaggyAnalytics
if not SA then return end
local S = SA.Stats
SA.CHANNEL, SA.PREFIX = "ShaggyAddons", "ShaggyStat"
local OLD_CHANNEL = "ShaggyData"               -- (the channel of its own it had before: left at login)
local CHANNEL, PREFIX = SA.CHANNEL, SA.PREFIX
local floor = math.floor
local PIECE, PAUSE, AGAIN = 200, 0.4, 120       -- letters a message, seconds between two, seconds until the same one is answered again

local WORDS = {}
for w in ([[alts anchors bank bar bark bind buttons camera clear config cursor damage default dungeons errors export finder forget
	frames help hide import invite junk list load lock log meter minimap move off on options perf performance pins quests rares report
	reset rotations save scan screen search sell send setup show social sort speed stats stop test toggle undo unlock version watch window
	windows zoom]]):gmatch("%S+") do WORDS[w] = true end

local function DB()
	if type(ShaggyAnalyticsDB) ~= "table" then ShaggyAnalyticsDB = {} end
	return ShaggyAnalyticsDB
end
function SA.Sends() return DB().send == true end

-- ------------------------------------------------------------------------------------------------
-- a day as text
-- ------------------------------------------------------------------------------------------------
-- only plain letters, and none of those the text is put together with
local function Plain(s, most)
	return (tostring(s):gsub("[|\r\n;]", " "):gsub("[^ -~]", "?"):sub(1, most))
end
local function Hide(s, word)
	if not word or #word < 3 then return s end
	return (s:gsub(word:gsub("%p", "%%%0"), "*"))
end
local function Command(k)
	local cmd, word = k:match("^(%S+)%s*(%S*)$")
	if not cmd then return nil end
	return word ~= "" and WORDS[word] and cmd .. " " .. word or cmd
end
-- (settings are kept by names that begin with a small letter or are all capitals: "Bob" would be somebody)
local function Setting(k)
	local out = {}
	for part in k:gmatch("[^%.]+") do out[#out + 1] = part:find("^%u%l") and "*" or part end
	return table.concat(out, ".")
end
local function Error(k) return Hide(Hide(k, UnitName("player")), GetRealmName()) end

function SA.Pack(t)
	local out = {}
	local function N(n) return ("%d"):format(floor((n or 0) + 0.5)) end
	local function Put(...) out[#out + 1] = table.concat({ ... }, ",") end
	Put("P", N(t.play), N(t.frames), N(t.slow), N(t.logins))
	for addon, d in pairs(t.a or {}) do
		local ours = addon:find("^Shaggy%a+$")
		if ours or addon == "Others" then
			Put("A", addon, Plain(ours and GetAddOnMetadata(addon, "Version") or "", 12):gsub(",", " "), N(d.o), N(d.t), N(d.c), N(d.s), N(d.e), N(d.kb), N(d.ms), N(d.msFor))
		end
		if ours then
			-- the most used ones of each list, names that have become the same put together
			local function List(sign, from, most, name, more)
				local sum = {}
				for k, n in pairs(from or {}) do
					local as = name and name(k) or k
					if as then sum[as] = (sum[as] or 0) + n end
				end
				for i, x in ipairs(S.Sorted(sum)) do
					if i > most then break end
					-- (the text last: it may hold commas)
					if more then Put(sign, N(x[2]), N(more[x[1]]), Plain(x[1], 40)) else Put(sign, N(x[2]), Plain(x[1], sign == "X" and 150 or 40)) end
				end
			end
			List("W", d.w, 12, nil, d.wt or {})
			List("C", d.cmd, 12, Command)
			List("S", d.set, 25, Setting)
			List("X", d.err, 8, Error)
		end
	end
	return table.concat(out, ";")
end

-- ------------------------------------------------------------------------------------------------
-- the channel
-- ------------------------------------------------------------------------------------------------
local function In()
	local id = GetChannelName(CHANNEL)
	return id and id > 0
end
-- The channel is one that every Shaggy addon with a use for a channel shares, so that together they take one of your
-- ten channels and not one each. Each addon joins it by itself and says here (ShaggyAddonsChannel, a list they all
-- write to) that it is using it: the channel is only left when none of them is any more.
local function Shared(who, want)
	local reg = rawget(_G, "ShaggyAddonsChannel")
	if type(reg) ~= "table" then reg = {} ShaggyAddonsChannel = reg end
	reg[who] = want and true or nil
	local id = GetChannelName(CHANNEL)
	local here = id and id > 0
	if want and not here then
		JoinTemporaryChannel(CHANNEL)
		for i = 1, NUM_CHAT_WINDOWS or 7 do
			local cf = _G["ChatFrame" .. i]
			if cf and ChatFrame_RemoveChannel then ChatFrame_RemoveChannel(cf, CHANNEL) end
		end
		return true
	elseif not want and here and not next(reg) then LeaveChannelByName(CHANNEL) end
end
local function Channel() Shared("ShaggyAnalytics", SA.Sends()) end
-- nothing of it shows in the chat windows
local function Quiet(_, _, _, _, _, _, _, _, _, _, name)
	if type(name) == "string" and name:lower() == CHANNEL:lower() then return true end
end

-- ------------------------------------------------------------------------------------------------
-- answering
-- ------------------------------------------------------------------------------------------------
local line, answered, to = {}, {}, nil          -- messages that wait, who was answered when, whom they are for
local clock = CreateFrame("Frame")
clock:Hide()
local function Answer(who, from)
	-- (at once, also in a fight: "wait, it is coming". The channel is shared, so the collector asks everybody in it,
	-- and only waits for those who say this)
	SendAddonMessage(PREFIX, "W1", "WHISPER", who)
	S.Flush()
	to = who
	local days = S.Mine(from)
	for _, d in ipairs(days) do
		local text = SA.Pack(d[2])
		local n = math.ceil(#text / PIECE)
		for i = 1, n do line[#line + 1] = ("D1 %s %d %d "):format(d[1], i, n) .. text:sub((i - 1) * PIECE + 1, i * PIECE) end
	end
	line[#line + 1] = "E1 " .. #days
	clock:Show()
end
clock:SetScript("OnUpdate", function(self, e)
	self.t = (self.t or 0) + e
	if self.t < PAUSE or InCombatLockdown() then return end
	self.t = 0
	local m = tremove(line, 1)
	if m then SendAddonMessage(PREFIX, m, "WHISPER", to) end
	if not line[1] then to = nil self:Hide() end
end)
local function Stop() wipe(line) to = nil clock:Hide() end

function SA.Send(on)
	DB().send = on and true or false
	if not on then Stop() end
	Channel()
end

-- the one who asked is gone: the rest need not be sent, and the game's line about it is no news
local notFound = ERR_CHAT_PLAYER_NOT_FOUND_S and
	("^" .. ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$")
local function Gone(_, _, msg)
	local name = notFound and type(msg) == "string" and msg:match(notFound)
	if name and answered[name] and GetTime() - answered[name] < 60 then
		if name == to then Stop() end
		return true
	end
end

local wait = CreateFrame("Frame")
wait:Hide()
wait.left = 15                                  -- (once the game's own channels have their numbers)
wait:SetScript("OnUpdate", function(self, e)
	self.left = self.left - e
	if self.left <= 0 then
		self:Hide()
		local old = GetChannelName(OLD_CHANNEL)
		if old and old > 0 then LeaveChannelByName(OLD_CHANNEL) end
		if SA.Sends() then Channel() end
	end
end)
local ev = CreateFrame("Frame")
SA.shareEvents, SA.shareClock = ev, clock
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, event, prefix, msg, way, who)
	if event == "PLAYER_LOGIN" then
		for _, e in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_LIST" }) do
			ChatFrame_AddMessageEventFilter(e, Quiet)
		end
		ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", Gone)
		wait:Show()
		return
	end
	if prefix ~= PREFIX or way ~= "WHISPER" or type(msg) ~= "string" or not who or who == "" or not SA.Sends() then return end
	local from = msg:match("^%?1 (%d%d%d%d%-%d%d%-%d%d)$")
	-- (one at a time, and nobody over and over)
	if not from or to or GetTime() - (answered[who] or -AGAIN) < AGAIN then return end
	answered[who] = GetTime()
	Answer(who, from)
end)
