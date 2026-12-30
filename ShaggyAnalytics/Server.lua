--[[
	ShaggyAnalytics: how many play on this server.
	AzerothCore servers answer ".server info". They also take it from addons, by an addon whisper to oneself with the
	prefix AzerothCore: then the answer comes back the same way, and nothing shows in the chat. That is how it is asked
	here, every five minutes (every minute while the page is open). What is typed by hand is read too.
	Kept in ShaggyAnalyticsDB.server[realm], on this computer only (Share.lua does not send it):
	  ticks  the last eight days: "minute;connected;in world"
	  days   every day: "lowest;highest;sum;how many times asked" of the connected players
	  revs   every revision of the server that was seen: "since when;revision;when it was made", the oldest first
	  now    the rest of the last answer
]]
local SA = ShaggyAnalytics
if not SA then return end
local V = {}
SA.Server = V
V.heard = {}                              -- called when there is a new number
V.EVERY, V.LOOK = 300, 60
local KEEP = 8 * 24 * 60                  -- minutes
local PREFIX, ID = "AzerothCore", "sana"
local floor, min, max = math.floor, math.min, math.max

function V.Data()
	if type(ShaggyAnalyticsDB) ~= "table" then ShaggyAnalyticsDB = {} end
	local all = ShaggyAnalyticsDB.server
	if type(all) ~= "table" then all = {} ShaggyAnalyticsDB.server = all end
	local realm = GetRealmName() or "?"
	local d = all[realm]
	if type(d) ~= "table" then d = {} all[realm] = d end
	for _, k in ipairs({ "ticks", "days", "revs", "now" }) do if type(d[k]) ~= "table" then d[k] = {} end end
	return d
end

local function Day(day)
	local lo, hi, sum, n = (day or ""):match("^(%d+);(%d+);(%d+);(%d+)$")
	if lo then return tonumber(lo), tonumber(hi), tonumber(sum), tonumber(n) end
end
V.Day = Day

-- a number for this minute: two in the same minute are one
local function Keep(players)
	local d, t = V.Data(), time()
	local minute, ticks = floor(t / 60), d.ticks
	local last = tonumber((ticks[#ticks] or ""):match("^(%d+)"))
	if last == minute then
		ticks[#ticks] = minute .. ";" .. players .. ";"
		local key = date("%Y-%m-%d", t)
		local lo, hi, sum, n = Day(d.days[key])
		if lo then d.days[key] = ("%d;%d;%d;%d"):format(min(lo, players), max(hi, players), sum, n) end
		return
	end
	ticks[#ticks + 1] = minute .. ";" .. players .. ";"
	while ticks[1] and (tonumber(ticks[1]:match("^(%d+)")) or 0) < minute - KEEP do table.remove(ticks, 1) end
	local key = date("%Y-%m-%d", t)
	local lo, hi, sum, n = Day(d.days[key])
	if lo then d.days[key] = ("%d;%d;%d;%d"):format(min(lo, players), max(hi, players), sum + players, n + 1)
	else d.days[key] = ("%d;%d;%d;1"):format(players, players, players) end
end

-- a line of the answer. (Their wording has changed over the years: only the words that stayed are looked for)
local tell = CreateFrame("Frame")
tell:Hide()
tell:SetScript("OnUpdate", function(self) self:Hide() for _, f in ipairs(V.heard) do f() end end)
-- "14 hour(s) 16 minute(s) 45 second(s)", "14h 16m 45s": in seconds
local UNIT = { d = 86400, h = 3600, m = 60, s = 1 }
local function Seconds(text)
	local out = 0
	for n, u in text:lower():gmatch("(%d+)%s*(%a)") do out = out + tonumber(n) * (UNIT[u] or 0) end
	return out
end
-- since when it runs, revision, when that was made
function V.Rev(line)
	local at, rev, made = (line or ""):match("^(%d+);([^;]+);(.*)$")
	return tonumber(at), rev, made
end
local fresh                                -- a revision that was not there before: it runs since the server was started
function V.Read(line)
	if type(line) ~= "string" then return end
	line = line:gsub("||", "|"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	local players, rest = line:match("^Connected players:%s*(%d+)(.*)$")
	local world, more = line:match("Characters in world:%s*(%d+)(.*)$")
	local up = line:match("^Server uptime:%s*(.-)%.?%s*$")
	local diff = line:match("^Update time diff:%s*(%d+)") or line:match("^|?%-?%s*Mean:%s*(%d+)")
	local rev, made = line:match("^AzerothCore rev%.%s*(%S+)%s+(%d%d%d%d%-%d%d%-%d%d%s+%d%d:%d%d)")
	if not (players or world or up or diff or rev) then return end
	local d = V.Data()
	if rev then
		local _, last = V.Rev(d.revs[#d.revs])
		fresh = nil
		if rev ~= last then
			d.revs[#d.revs + 1] = ("%d;%s;%s"):format(time(), (rev:gsub(";", "")), made)
			fresh = true
		end
	end
	if players then
		Keep(tonumber(players))
		d.now.peak = tonumber(rest:match("peak:%s*(%d+)"))
		d.now.queue = tonumber(rest:match("[Qq]ueue:?%s*(%d+)"))
	end
	if world then
		d.now.world, d.now.most = tonumber(world), tonumber(more:match("lifetime:%s*(%d+)"))
		local n = #d.ticks
		if n > 0 then d.ticks[n] = d.ticks[n]:match("^(%d+;%d+;)") .. world end
	end
	if up then
		d.now.up = up
		if fresh then
			local _, r, m = V.Rev(d.revs[#d.revs])
			local before = V.Rev(d.revs[#d.revs - 1]) or 0
			d.revs[#d.revs] = ("%d;%s;%s"):format(max(before, time() - Seconds(up)), r, m)
			fresh = nil
		end
	end
	if diff then d.now.diff = tonumber(diff) end
	V.answered, V.missed = true, 0
	tell:Show()
end

-- asking -------------------------------------------------------------------------------------------------
V.missed = 0
local asked, nextAsk = 0, 0
function V.Ask()
	local me = UnitName("player")
	if not me then return end
	asked = GetTime()
	nextAsk = asked + (V.looking and V.LOOK or V.EVERY)
	V.missed = V.missed + 1
	SendAddonMessage(PREFIX, "i" .. ID .. "server info", "WHISPER", me)
end
-- the page is open (or was closed)
function V.Look(on)
	V.looking = on
	if on then
		V.missed = 0
		nextAsk = max(GetTime() + 0.2, asked + V.LOOK)
	else nextAsk = asked + V.EVERY end
end
local ev = CreateFrame("Frame")
ev:Hide()
local wait = 0
ev:SetScript("OnUpdate", function(_, e)
	wait = wait + e
	if wait < 1 then return end
	wait = 0
	-- (a server that has not answered three times is left alone, until the page is opened again)
	if GetTime() >= nextAsk and V.missed < 3 then V.Ask() end
end)
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:RegisterEvent("CHAT_MSG_SYSTEM")
ev:SetScript("OnEvent", function(self, event, a, b, _, sender)
	if event == "PLAYER_LOGIN" then
		nextAsk = GetTime() + 15
		self:Show()
	elseif event == "CHAT_MSG_SYSTEM" then
		V.Read(a)
	elseif a == PREFIX and sender == UnitName("player") and type(b) == "string" and b:sub(1, 5) == "m" .. ID then
		V.Read(b:sub(6))
	end
end)
