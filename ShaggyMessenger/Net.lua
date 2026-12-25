--[[
	ShaggyMessenger: who else has a messenger, and who is typing.

	Two kinds of other players are recognised, by the hidden addon messages their addon sends:
	  - ShaggyMessenger (SME): its own short messages, under the name "SME":
	        HI:<version>   "I run ShaggyMessenger" (asks for an answer)     HO:<version>   the answer
	        T:1 / T:0      "I am typing to you" / "I stopped"
	  - WIM (WoW Instant Messenger by Pazza): WIM's own messages, under the name "WIM", so that WIM users see
	    you typing and you see them:
	        !NEGOTIATE:<version>:<beta>   WIM's hello. Ours carries an old version number (1.0.0), because WIM
	                                      answers a lower version with its own hello: that answer is how a WIM
	                                      user is recognised
	        !SERVICES:Typing              what we can do for a WIM user (typing only: no place, no talents)
	        !TYPING:1 / !TYPING:0
	    Note: WIM switches its addon messages off by itself on private servers. A WIM user there is only seen
	    after typing /wim addon_messages once.

	Nothing is sent to game masters, and nothing at all with "Talk to other messengers" off. Only people you are
	whispering with (and your guild and group, for the hello) are sent anything.
]]
local SME = ShaggyMessenger
if not SME or SME.Peer then return end

local peers = {}        -- name -> { sme = version, wim = version, typing = time it runs out, told = services sent }
local asked = {}        -- name -> when the hello was last sent
local sentAt = {}       -- name -> when an addon whisper was last sent (for the "no player named" line)
local whisperAt = {}    -- name -> when a real whisper was last sent
local gm = {}           -- names seen with the GM flag
local typingOut = {}    -- name -> when "typing" was last sent (nil: not typing)
local WIM_HELLO = "1.0.0:0"

function SME.Peer(name) return name and peers[name] or nil end
function SME.IsGM(name) return gm[name] end
function SME.MarkGM(name) gm[name] = true end

-- what to show for a person: "ShaggyMessenger 0.1", "WIM 3.3.7", both, or nil
function SME.PeerText(name)
	local p = peers[name]
	if not p then return nil end
	local t = {}
	if p.sme then t[#t + 1] = "ShaggyMessenger" .. (p.sme ~= "" and (" " .. p.sme) or "") end
	if p.wim then t[#t + 1] = "WIM" .. (p.wim ~= "" and (" " .. p.wim) or "") end
	return #t > 0 and table.concat(t, " and ") or nil
end

-- one letter for lists: S, W, or both
function SME.PeerTag(name)
	local p = peers[name]
	if not p then return "" end
	return (p.sme and "|cff66ccffS|r" or "") .. (p.wim and "|cffffcc44W|r" or "")
end

function SME.IsTyping(name)
	local p = peers[name]
	return p and p.typing and p.typing > GetTime() or false
end

local function Changed(name)
	if SME.NetChanged then pcall(SME.NetChanged, name) end
end

local function On() return SME.DB().net end

local function Send(prefix, text, name)
	if not On() or not name or gm[name] then return end
	sentAt[name] = GetTime()
	SendAddonMessage(prefix, text, "WHISPER", name)
end

-- say hello to someone you are whispering with (once every few minutes at most)
function SME.Hello(name)
	if not On() or not name or gm[name] then return end
	local now = GetTime()
	if asked[name] and now - asked[name] < 300 then return end
	asked[name] = now
	Send("SME", "HI:" .. SME.VERSION, name)
	Send("WIM", "!NEGOTIATE:" .. WIM_HELLO, name)
end

-- "I am typing to you" / "I stopped": only to people known to have a messenger
function SME.Typing(name, on)
	if not name then return end
	local p = peers[name]
	if not p or not On() or not SME.DB().shareTyping then typingOut[name] = nil return end
	local now = GetTime()
	if on then
		if typingOut[name] and now - typingOut[name] < 3 then return end
		typingOut[name] = now
	else
		if not typingOut[name] then return end
		typingOut[name] = nil
	end
	if p.sme then Send("SME", on and "T:1" or "T:0", name) end
	if p.wim then Send("WIM", on and "!TYPING:1" or "!TYPING:0", name) end
end

local function Mark(name, kind, version)
	peers[name] = peers[name] or {}
	local p = peers[name]
	local new = p[kind] ~= version
	p[kind] = version or ""
	p.seen = GetTime()
	if new then Changed(name) end
	return p
end

local function SetTyping(name, on)
	local p = peers[name]
	if not p then return end
	p.typing = on and (GetTime() + 6) or nil
	Changed(name)
end

SME.On("CHAT_MSG_ADDON", function(prefix, text, channel, sender)
	if not On() or type(text) ~= "string" or not sender or sender == "" then return end
	local me = sender == SME.me
	if prefix == "SME" then
		local cmd, arg = text:match("^(%u+):(.*)$")
		if cmd == "HI" then
			-- my own hello on the guild or group channel comes back to me as well
			if me and channel ~= "WHISPER" then return end
			Mark(sender, "sme", arg)
			Send("SME", "HO:" .. SME.VERSION, sender)
		elseif cmd == "HO" then
			Mark(sender, "sme", arg)
		elseif cmd == "T" and channel == "WHISPER" then
			if not peers[sender] or not peers[sender].sme then Mark(sender, "sme", "") end
			SetTyping(sender, arg == "1")
		end
	elseif prefix == "WIM" and not me then
		local cmd, arg = text:match("^!(%u+):(.*)$")
		if not cmd then return end   -- WIM's long, split messages are of no use here
		if cmd == "NEGOTIATE" then
			local p = Mark(sender, "wim", (arg:match("^(.-):%d$")) or arg)
			if channel == "WHISPER" and not p.told then
				p.told = true
				Send("WIM", "!SERVICES:Typing", sender)
			end
		elseif cmd == "SERVICES" and channel == "WHISPER" then
			local p = peers[sender]
			if not p or not p.wim then p = Mark(sender, "wim", "") end
			if not p.told then
				p.told = true
				Send("WIM", "!SERVICES:Typing", sender)
			end
		elseif cmd == "TYPING" and channel == "WHISPER" then
			if not peers[sender] or not peers[sender].wim then Mark(sender, "wim", "") end
			SetTyping(sender, arg == "1")
		end
	end
end)

-- typing that was never taken back (they closed the window, went offline) runs out by itself
local tick = CreateFrame("Frame")
tick.t = 0
tick:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if self.t < 1 then return end
	self.t = 0
	local now = GetTime()
	for name, p in pairs(peers) do
		if p.typing and p.typing <= now then p.typing = nil Changed(name) end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- an addon whisper to someone who has gone offline makes the game say "No player named ...": that line is
-- ours to hide, unless you have just whispered them yourself (then it is the answer to your whisper)
-- ------------------------------------------------------------------------------------------------
local notFound = "^" .. (ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing."):gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$"
local decided = {}   -- line id -> hide it (the game asks once for every chat window)

ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(self, event, msg, ...)
	local name = type(msg) == "string" and msg:match(notFound)
	if not name then return false end
	local id = select(10, ...) or msg
	if decided[id] == nil then
		local now = GetTime()
		local ours = sentAt[name] and now - sentAt[name] < 4
		local theirs = whisperAt[name] and now - whisperAt[name] < 4
		decided[id] = (ours and not theirs) and true or false
		if ours then
			-- gone: forget what they had, ask again when they are back
			peers[name], asked[name], typingOut[name] = nil, nil, nil
			Changed(name)
		end
	end
	return decided[id]
end)

hooksecurefunc("SendChatMessage", function(msg, kind, lang, target)
	if kind == "WHISPER" and target then
		local n = SME.Name(target)
		if n then whisperAt[n] = GetTime() end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- hello to the guild and the group: ShaggyMessenger users answer with a whisper
-- ------------------------------------------------------------------------------------------------
local lastGroup = 0
local function HelloGroup()
	if not On() then return end
	local now = GetTime()
	if now - lastGroup < 60 then return end
	local where = GetNumRaidMembers() > 0 and "RAID" or GetNumPartyMembers() > 0 and "PARTY" or nil
	if not where then return end
	lastGroup = now
	SendAddonMessage("SME", "HI:" .. SME.VERSION, where)
end
SME.On("PARTY_MEMBERS_CHANGED", HelloGroup)
SME.On("RAID_ROSTER_UPDATE", HelloGroup)

tinsert(SME.onLogin, function()
	SME.After(12, function()
		if On() and IsInGuild() then SendAddonMessage("SME", "HI:" .. SME.VERSION, "GUILD") end
		HelloGroup()
	end)
	-- a line in a player's tooltip
	GameTooltip:HookScript("OnTooltipSetUnit", function(tip)
		if not SME.DB().tooltip then return end
		local name, unit = tip:GetUnit()
		if not name or not unit or not UnitIsPlayer(unit) then return end
		local text = SME.PeerText(name)
		if text then tip:AddLine(text, 0.4, 0.8, 1) end
	end)
end)
