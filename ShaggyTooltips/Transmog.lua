--[[
	ShaggyTooltips: appearances (transmog). New code by Shaggy; it does the job transmogTip does.
	On a server with a transmog collection (ChromieCraft: AzerothCore's mod-transmog), an item you could wear
	whose look you have not collected yet says "New appearance" on its tooltip.

	The game has no way to ask what is collected, so the list is put together from what the server says:
	  - ".transmog sync" makes the server list the whole collection, one "TRANSMOG_SYNC:<item number>" line each
	    (those lines are kept out of the chat). "Ask the server" in the settings, or /stt sync, sends it.
	  - "... has been added to your appearance collection." whenever a look is collected.
	  - what you put on is collected.
	The list is kept for the whole account (ShaggyTooltipsDB.looks: item numbers). A list the ShaggyAIO pack's
	transmogTip module gathered earlier is taken over the first time.
]]
local ST = ShaggyTooltips
if not ST then return end

local function Settings()
	ShaggyTooltipsDB = ShaggyTooltipsDB or {}
	local db = ShaggyTooltipsDB.tooltips
	if type(db) ~= "table" then return nil end
	if db.look == nil then db.look = true end
	if db.lookHave == nil then db.lookHave = false end
	return db
end

local function Looks()
	ShaggyTooltipsDB = ShaggyTooltipsDB or {}
	if type(ShaggyTooltipsDB.looks) ~= "table" then ShaggyTooltipsDB.looks = {} end
	return ShaggyTooltipsDB.looks
end

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyTooltips|r: " .. msg) end

local count
local function Add(id)
	id = tonumber(id)
	if not id or id <= 0 then return false end
	local looks = Looks()
	if looks[id] then return false end
	looks[id] = true
	if count then count = count + 1 end
	return true
end

function ST.LookCount()
	if not count then
		count = 0
		for _ in pairs(Looks()) do count = count + 1 end
	end
	return count
end

function ST.HasLook(id) return Looks()[tonumber(id) or 0] == true end

-- what has a look to collect: things you wear that show (not rings, necks, trinkets, ammo, bags, quivers...)
local NO_LOOK = { INVTYPE_AMMO = true, INVTYPE_NECK = true, INVTYPE_FINGER = true, INVTYPE_TRINKET = true, INVTYPE_BAG = true,
	INVTYPE_QUIVER = true, INVTYPE_RELIC = true, INVTYPE_THROWN = false, [""] = true }

-- adds the line; true when it did
function ST.AddLook(tip, link)
	local db = Settings()
	if not db or not db.look then return false end
	-- (the ShaggyAIO pack's transmogTip module, when it is on, already writes this line)
	if type(Shaggy_ModuleIsOn) == "function" then
		local ok, on = pcall(Shaggy_ModuleIsOn, "transmogTip")
		if ok and on then return false end
	end
	local id = link and tonumber(link:match("item:(%d+)"))
	if not id then return false end
	local _, _, _, _, _, _, _, _, slot = GetItemInfo(id)
	if not slot or NO_LOOK[slot] then return false end
	if IsEquippableItem and not IsEquippableItem(id) then return false end
	if ST.HasLook(id) then
		if not db.lookHave then return false end
		tip:AddLine("Appearance collected", 0.55, 0.55, 0.55)
	else
		tip:AddLine("New appearance", 0.95, 0.58, 0.97)
	end
	return true
end

-- ------------------------------------------------------------------------------------------------
-- what the server says
-- ------------------------------------------------------------------------------------------------
local SYNC = "TRANSMOG_SYNC:"
local heard = 0      -- how many lines of an answer have come (also the ones already known)
-- Read from the event itself, not from a chat filter: another addon's filter that hides these lines (the pack's
-- transmogTip does) would otherwise keep them from this one.
local function Hear(msg)
	if type(msg) ~= "string" then return end
	if msg:find(SYNC, 1, true) then
		heard = heard + 1
		Add(msg:match(SYNC .. "%s*(%d+)"))
		return
	end
	if msg:find("appearance collection", 1, true) then
		local id = tonumber(msg:match("|Hitem:(%d+)"))
		if not id then
			-- no link in the line: the name in brackets, if the game knows that item
			local name = msg:match("%[(.-)%]")
			local link = name and select(2, GetItemInfo(name))
			id = link and tonumber(link:match("item:(%d+)"))
		end
		Add(id)
	end
end
-- and the lines of the answer are kept out of the chat window
ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(self, event, msg)
	if type(msg) == "string" and msg:find(SYNC, 1, true) then return true end
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("CHAT_MSG_SYSTEM")
ev:SetScript("OnEvent", function(self, event, slot)
	if event == "CHAT_MSG_SYSTEM" then Hear(slot) return end
	if event == "PLAYER_LOGIN" then
		-- the pack's transmogTip list, taken over
		local old = rawget(_G, "TransmogTipList")
		if type(old) == "table" then for _, id in ipairs(old) do Add(id) end end
		Settings()
		return
	end
	local id = slot and GetInventoryItemID and GetInventoryItemID("player", slot)
	if id then Add(id) end
end)

-- asking for the whole collection: the answer comes as a run of lines, done when none has come for two seconds
local syncing
local waiter = CreateFrame("Frame")
waiter:Hide()
waiter:SetScript("OnUpdate", function(self, e)
	local s = syncing
	if not s then self:Hide() return end
	s.t = s.t + e
	local n = ST.LookCount()
	if heard ~= s.seen then s.seen, s.last = heard, s.t end
	if (s.t - s.last > 2 and s.t > 3) or s.t > 30 then
		syncing = nil
		self:Hide()
		if heard == 0 then
			Print("the server did not answer \".transmog sync\". (It only works on a server with a transmog collection.)")
		else
			Print(string.format("%d appearances collected (%d new).", n, n - s.before))
		end
		if s.done then s.done(n, n - s.before) end
	end
end)

function ST.LookSync(done)
	if syncing then return end
	local n = ST.LookCount()
	heard = 0
	syncing = { t = 0, last = 0, seen = 0, before = n, done = done }
	Print("asking the server for your collection...")
	SendChatMessage(".transmog sync", "SAY")
	waiter:Show()
end
