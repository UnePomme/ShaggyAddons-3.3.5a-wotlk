--[[
	ShaggyJournal (new code by Shaggy): what there is to collect and to work toward, in one window.
	  Mounts & Pets   every mount and pet, which ones you have, what they look like and where the rest come from
	  Reputation      each reputation, what is missing to the next standing, and what raises it: quests, kills, hand-ins;
	                  and what its quartermaster sells at which standing
	  Attunements     what each dungeon and raid asks at its door on this server, what of it you have, and the quests
	                  that lead there; keys and passes
	  Achievements    a search through all of them, those for the place you are in, those nearly done, and your own marks
	Tooltips say when a creature or an item still counts for an achievement.
	/sj opens it (/sj mount and /sj pet call a random one). What it knows is in Data.lua, made from the server's data.
	Settings: ShaggyJournalDB.
]]
ShaggyJournal = {}
local SJ = ShaggyJournal
SJ.tabs = {}

function SJ.DB()
	if type(ShaggyJournalDB) ~= "table" then ShaggyJournalDB = {} end
	local db = ShaggyJournalDB
	if not SJ.filled then
		SJ.filled = true
		if type(db.shut) ~= "table" then db.shut = { ["character:gear"] = true, ["character:bags"] = true, ["character:quests"] = true, ["character:guildbank"] = true } end
		for k, v in pairs({ kind = "all", mine = true, tips = true, tab = 1, achMode = "near", doorsOpen = true }) do if db[k] == nil then db[k] = v end end
		for _, k in ipairs({ "fav", "marks", "chars", "folded", "shut", "alts", "altGone", "guilds" }) do if type(db[k]) ~= "table" then db[k] = {} end end
	end
	return db
end

function SJ.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyJournal|r: " .. tostring(msg)) end

function SJ.Side() return UnitFactionGroup("player") == "Horde" and "H" or "A" end
function SJ.Class() return (select(2, UnitClass("player"))) end

-- events, each with any number of listeners
local ev, listeners = CreateFrame("Frame"), {}
function SJ.On(event, fn)
	if not listeners[event] then listeners[event] = {} ev:RegisterEvent(event) end
	tinsert(listeners[event], fn)
end
ev:SetScript("OnEvent", function(_, event, ...)
	for _, fn in ipairs(listeners[event]) do fn(...) end
end)

-- something done a little later (once for each name, however often it is asked for)
local waiting, clock = {}, CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self, e)
	-- (what is due is taken out first: doing it may well ask for something else to be done later)
	local due
	for name, w in pairs(waiting) do
		w.left = w.left - e
		if w.left <= 0 then due = due or {} due[#due + 1] = name end
	end
	if due then
		for _, name in ipairs(due) do
			local w = waiting[name]
			waiting[name] = nil
			if w then w.fn() end
		end
	end
	if not next(waiting) then self:Hide() end
end)
function SJ.Later(name, seconds, fn)
	waiting[name] = { left = seconds, fn = fn }
	clock:Show()
end

-- ------------------------------------------------------------------------------------------------
-- quests already done: the server is asked once, and what is handed in afterwards is added
-- ------------------------------------------------------------------------------------------------
SJ.done, SJ.doneKnown = {}, false
SJ.On("QUEST_QUERY_COMPLETE", function()
	local t = GetQuestsCompleted()
	if type(t) == "table" then
		SJ.done, SJ.doneKnown = t, true
		SJ.Later("refresh", 0.1, SJ.Refresh)
		if SJ.NoteDoors then SJ.NoteDoors() end
	end
end)
function SJ.AskQuests()
	if QueryQuestsCompleted then QueryQuestsCompleted() end
end
-- (a quest handed in: asked again)
if GetQuestReward then hooksecurefunc("GetQuestReward", function() SJ.Later("quests", 3, SJ.AskQuests) end) end

-- an item's name in its colour: from the game when it knows the item, or else from the list
function SJ.ItemName(id)
	local name, _, quality = GetItemInfo(id)
	if not name then
		local s = SJ.DATA.names[id]
		if not s then return "item " .. id end
		quality, name = tonumber(s:sub(1, 1)), s:sub(2)
	end
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
	return (c and c.hex or "|cffffffff") .. name .. "|r"
end

-- the quests in your log, by number: "log", or "ready" when it can be handed in
function SJ.QuestLog()
	local out = {}
	for i = 1, GetNumQuestLogEntries() do
		local _, _, _, _, header, _, complete, _, id = GetQuestLogTitle(i)
		if not header then
			if not id then
				local link = GetQuestLink(i)
				id = link and tonumber(link:match("quest:(%d+)"))
			end
			if id then out[id] = complete == 1 and "ready" or "log" end
		end
	end
	return out
end

SJ.On("PLAYER_LOGIN", function()
	SJ.DB()
	SJ.Later("quests", 8, SJ.AskQuests)
end)

-- ------------------------------------------------------------------------------------------------
SLASH_SHAGGYJOURNAL1 = "/sj"
SLASH_SHAGGYJOURNAL2 = "/sjournal"
SLASH_SHAGGYJOURNAL3 = "/shaggyjournal"
SlashCmdList["SHAGGYJOURNAL"] = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg == "mount" then SJ.Random("M") return end
	if msg == "pet" then SJ.Random("P") return end
	local tab = msg:find("^rep") and 2 or msg:find("^att") and 3 or msg:find("^ach") and 4 or msg:find("^char") and 5 or msg == "alts" and 5 or nil
	if tab then SJ.Open(tab) elseif msg == "help" then
		SJ.Print("/sj opens the window. /sj rep, /sj att, /sj ach, /sj char open a page of it. /sj mount and /sj pet call a random one (of your favorites, when you have any): put them in a macro.")
	else ShaggyJournal_Toggle() end
end
