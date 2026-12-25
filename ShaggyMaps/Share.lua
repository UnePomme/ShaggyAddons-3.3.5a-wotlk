--[[
	ShaggyMaps: the quests of your party. Everyone in the party who has ShaggyMaps tells the others, out of sight, how far
	their quests are; the tooltip of a creature, a thing or an object then says who still needs what (Quests.lua draws it).
	The messages (addon messages to the party; nothing shows in chat):
	  A                       who has it? tell me all          F1 quests / F2 quests   all my quests, in pieces (F1 is the first)
	  U quests                these have changed              D 15,33                 these are gone
	  quests: 15=c6:3/8,i5086:2/6;33=...      a quest, and for each part whom or what it wants, how many there are, and how many it takes
]]
local SM = ShaggyMaps
local Q = SM.Q
local PREFIX = "ShMpQ"
local P = { wants = { c = {}, i = {}, name = {} } }
SM.P = P
local others = {}          -- name -> quest -> { ["c6"] = { have, need } ... }
local sent = {}            -- quest -> what was told of it last
local queue, waits = {}, {}
local dirty

local function InParty() return GetNumPartyMembers() > 0 end
local function Unit(name)
	for i = 1, 4 do if UnitName("party" .. i) == name then return "party" .. i end end
end

local ev = CreateFrame("Frame")
local pause = 0
ev:Hide()
local function After(t, fn) waits[fn] = waits[fn] or t ev:Show() end
local function Send(text) queue[#queue + 1] = text ev:Show() end

-- a quest of yours, written out
local function Write(id)
	local out = {}
	for _, p in ipairs(Q.Parts(id)) do
		if p.obj and p.obj.n then
			local have, need = (p.text or ""):match("(%d+)/(%d+)%s*$")
			if not have then have, need = p.ok and 1 or 0, 1 end
			out[#out + 1] = ("%s%d:%d/%d"):format(p.obj.kind, p.obj.n, have, need)
		end
	end
	return id .. "=" .. table.concat(out, ",")
end
local function Pieces(first, nextOnes, list)
	local head, text = first, nil
	for _, s in ipairs(list) do
		if text and #text + #s > 225 then
			Send(head .. " " .. text)
			head, text = nextOnes, nil
		end
		text = text and (text .. ";" .. s) or s
	end
	if text then Send(head .. " " .. text) end
end

local function TellAll()
	if not InParty() then return end
	wipe(sent)
	local list = {}
	if SM.DB().qShare then
		for id in pairs(Q.log) do
			sent[id] = Write(id)
			list[#list + 1] = sent[id]
		end
	end
	if #list == 0 then Send("F1") else Pieces("F1", "F2", list) end
end
SM.ShareAll = TellAll

-- the log has been read: tell what is different
function SM.Share()
	if not InParty() or not SM.DB().qShare or not Q.read then return end
	local new, gone = {}, {}
	for id in pairs(Q.log) do
		local s = Write(id)
		if s ~= sent[id] then sent[id] = s new[#new + 1] = s end
	end
	for id in pairs(sent) do if not Q.log[id] then sent[id] = nil gone[#gone + 1] = id end end
	Pieces("U", "U", new)
	if #gone > 0 then Send("D " .. table.concat(gone, ",")) end
end

-- who wants what: from what the others told
local function Sort()
	local w = { c = {}, i = {}, name = {} }
	for name, quests in pairs(others) do
		for id, parts in pairs(quests) do
			for key, p in pairs(parts) do
				if p[1] < p[2] then
					Q.Wanted(key:sub(1, 1), tonumber(key:sub(2)), function(kind, n, chance)
						if n then
							w[kind][n] = w[kind][n] or {}
							tinsert(w[kind][n], { id = id, key = key, chance = chance })
						end
					end)
				end
			end
		end
	end
	P.wants = w
end

-- the others on this part of a quest: { name, have, need } ..., by name
function P.On(id, key)
	local out = {}
	for name, quests in pairs(others) do
		local p = quests[id] and quests[id][key]
		if p then out[#out + 1] = { name, p[1], p[2] } end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end
-- those without ShaggyMaps: the game itself knows whether they are on a quest of yours, but not how far
function P.Mute(id)
	local out = {}
	if not InParty() or not IsUnitOnQuest then return out end
	for k = 1, (GetNumQuestLogEntries()) do
		local link = GetQuestLink(k)
		if link and tonumber(link:match("quest:(%d+)")) == id then
			for i = 1, 4 do
				local name = UnitName("party" .. i)
				if name and not others[name] and IsUnitOnQuest(k, "party" .. i) then out[#out + 1] = name end
			end
			break
		end
	end
	return out
end
function P.Colored(name)
	local unit = name == UnitName("player") and "player" or Unit(name)
	local _, class = UnitClass(unit or "none")
	local c = class and RAID_CLASS_COLORS[class]
	return c and ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, name) or name
end

local function Read(from, text)
	local n = 0
	for _ in pairs(from) do n = n + 1 end
	for id, parts in text:gmatch("(%d+)=([^;]*)") do
		id = tonumber(id)
		if from[id] or n < 40 then
			if not from[id] then n = n + 1 end
			local t, k = {}, 0
			for key, have, need in parts:gmatch("([cgi]%d+):(%d+)/(%d+)") do
				k = k + 1
				if k <= 10 and #have < 7 and #need < 7 then t[key] = { tonumber(have), tonumber(need) } end
			end
			from[id] = t
		end
	end
end

ev:SetScript("OnEvent", function(_, event, prefix, msg, channel, sender)
	if event == "CHAT_MSG_ADDON" then
		if prefix ~= PREFIX or type(msg) ~= "string" or sender == UnitName("player") or not Unit(sender) then return end
		local cmd, rest = msg:match("^(%S+)%s*(.*)$")
		if cmd == "A" then After(0.5 + math.random() * 2, TellAll) return end
		if cmd == "F1" then others[sender] = {} end
		local from = others[sender]
		-- (the start was missed: ask for it all)
		if not from then After(1, P.Ask) return end
		if cmd == "D" then for id in rest:gmatch("%d+") do from[tonumber(id)] = nil end else Read(from, rest) end
		dirty = true
		ev:Show()
	elseif event == "PLAYER_LOGIN" then
		After(9, P.Ask)
	else
		for name in pairs(others) do if not Unit(name) then others[name] = nil dirty = true end end
		if InParty() then
			if not P.grouped then P.grouped = true After(3, P.Ask) end
		else
			P.grouped = nil
			wipe(sent)
			wipe(queue)
		end
		if dirty then ev:Show() end
	end
end)
for _, e in ipairs({ "CHAT_MSG_ADDON", "PLAYER_LOGIN", "PARTY_MEMBERS_CHANGED" }) do ev:RegisterEvent(e) end

function P.Ask()
	if not InParty() then return end
	P.grouped = true
	Send("A")
	TellAll()
end

ev:SetScript("OnUpdate", function(self, e)
	for fn, left in pairs(waits) do
		if left <= e then waits[fn] = nil fn() break end
		waits[fn] = left - e
	end
	if dirty then dirty = nil Sort() end
	pause = pause - e
	if #queue > 0 then
		if pause <= 0 then
			pause = 0.3
			local text = tremove(queue, 1)
			if InParty() then SendAddonMessage(PREFIX, text, "PARTY") end
		end
	elseif not next(waits) then self:Hide() end
end)
