--[[
	ShaggyMaps: the quest barker. Tells your party in chat when you have done all that a quest asks (and, if you like, each
	part of it, a quest taken, or one handed in). It hears of it from the reading of the quest log (Quests.lua).
]]
local SM = ShaggyMaps
local said = {}            -- quest -> true, quest.part -> true: a thing lost and found again is not told twice
local taken = {}           -- a quest's title -> when it was taken
local queue = {}

local function Where()
	local db = SM.DB()
	if db.barkTo == "me" then return "me" end
	local _, kind = IsInInstance()
	if kind == "pvp" or kind == "arena" then return nil end
	if db.barkTo == "raid" and GetNumRaidMembers() > 0 then return "RAID" end
	if GetNumPartyMembers() > 0 then return "PARTY" end
end

-- (two a second at most, so that several at once do not count as flooding)
local mouth, wait = CreateFrame("Frame"), 0
mouth:Hide()
mouth:SetScript("OnUpdate", function(self, e)
	wait = wait - e
	if wait > 0 then return end
	wait = 0.5
	local text = tremove(queue, 1)
	if not text then wait = 0 self:Hide() return end
	local to = Where()
	if to == "me" then SM.Print(text) elseif to then SendChatMessage(text, to) end
end)
local function Say(text)
	if not Where() then return end
	queue[#queue + 1] = text
	mouth:Show()
end
local function Link(e) return e.link or ("[" .. e.title .. "]") end

-- the log as it was, the log as it is, and the quest that has just been handed in (its number)
function SM.Bark(old, log, handed)
	local db = SM.DB()
	for id, e in pairs(old) do
		if not log[id] then
			said[id] = nil
			for j = 1, #e.parts do said[id + j / 100] = nil end
			if id == handed and db.bark and db.bIn then Say("Handed in: " .. Link(e)) end
		end
	end
	for id, e in pairs(log) do
		local was = old[id]
		local new = not was and taken[e.title] and GetTime() - taken[e.title] < 10
		if new then
			taken[e.title] = nil
			if db.bark and db.bTake then Say("Quest taken: " .. Link(e)) end
		end
		if was and e.ready and not was.ready then
			if not said[id] then
				said[id] = true
				if db.bark and db.bDone then Say("[ShaggyMaps] Quest complete: " .. Link(e)) end
				if db.bSound then PlaySoundFile([[Sound\Creature\Peon\PeonBuildingComplete1.wav]]) end
			end
		elseif was and not e.ready then
			for j, p in ipairs(e.parts) do
				local before = was.parts[j]
				if p.ok and before and not before.ok and not said[id + j / 100] then
					said[id + j / 100] = true
					if db.bark and db.bStep and p.text then Say(p.text .. " - " .. Link(e)) end
				end
			end
		end
	end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("QUEST_ACCEPTED")
ev:SetScript("OnEvent", function(_, _, index)
	local title = index and GetQuestLogTitle(index)
	if title then taken[title] = GetTime() end
end)
