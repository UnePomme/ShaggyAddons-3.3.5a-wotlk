--[[
	ShaggyOutfits (new code by Shaggy): sets of gear to change into with one click, and by themselves.
	An outfit is one of the game's own equipment sets (the game keeps up to ten on the server, puts every piece
	on in one go, and fetches pieces from your bags). ShaggyOutfits is what the game left out:
	  by themselves   an outfit for your main spec and one for your off spec, put on when you change spec; and one
	                  for battlegrounds and arenas (what you wore before comes back when you leave)
	  the window      /soutfit: your outfits, which one you are wearing, what is missing from each
	Gear cannot be changed in combat: an outfit asked for in combat is put on when combat ends.
	Settings: ShaggyOutfitsDB (the account), ShaggyOutfitsCharDB (which outfit goes with which spec).
]]
ShaggyOutfits = {}
local SO = ShaggyOutfits
SO.NAME_MAX = 16
-- (a look is kept by this addon, not by the game: its name may be longer, "Gilded Dreadnaught Battleplate")
SO.LOOK_NAME_MAX = 40
SO.MAX = rawget(_G, "MAX_EQUIPMENT_SETS_PER_PLAYER") or 10
SO.AUTO = { "spec1", "spec2", "pvp" }
SO.AUTO_NAME = { spec1 = "Main spec", spec2 = "Off spec", pvp = "Battlegrounds and arenas" }

function SO.DB()
	if type(ShaggyOutfitsDB) ~= "table" then ShaggyOutfitsDB = {} end
	local db = ShaggyOutfitsDB
	if db.say == nil then db.say = true end
	if db.tmogPrice == nil then db.tmogPrice = true end
	return db
end

function SO.Char()
	if type(ShaggyOutfitsCharDB) ~= "table" then ShaggyOutfitsCharDB = {} end
	local c = ShaggyOutfitsCharDB
	if type(c.auto) ~= "table" then c.auto = {} end
	return c
end

function SO.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyOutfits|r: " .. tostring(msg)) end

-- ------------------------------------------------------------------------------------------------
-- the outfits there are
-- ------------------------------------------------------------------------------------------------
-- worn, missing: is every piece of it on you; how many pieces are nowhere to be found
local function State(name)
	local items = GetEquipmentSetItemIDs and GetEquipmentSetItemIDs(name)
	if type(items) ~= "table" then return false, 0 end
	local skip = rawget(_G, "EQUIPMENT_SET_IGNORED_SLOT") or 1
	local worn, missing = true, 0
	for slot = 1, 19 do
		local id = items[slot]
		if id and id ~= skip then                 -- (a slot that is not part of the outfit says nothing)
			local on = GetInventoryItemID("player", slot)
			if id == 0 then
				if on then worn = false end
			elseif on ~= id then
				worn = false
				if (GetItemCount(id) or 0) == 0 then missing = missing + 1 end
			end
		end
	end
	return worn, missing
end

-- the active outfit: the one you last put on (or made). You may since have changed a piece or two: then it is still
-- the active one, but no longer what you are wearing.
function SO.Active()
	local c = SO.Char()
	if c.active and GetEquipmentSetInfoByName and not GetEquipmentSetInfoByName(c.active) then c.active = nil end
	return c.active
end

function SO.Sets()
	local out = {}
	local active = SO.Active()
	for i = 1, (GetNumEquipmentSets and GetNumEquipmentSets() or 0) do
		local name, icon = GetEquipmentSetInfo(i)
		if name then
			local worn, missing = State(name)
			-- (the game gives the picture with its folder or without)
			local picture = (not icon and [[Interface\Icons\INV_Misc_QuestionMark]]) or (icon:find("\\", 1, true) and icon) or ([[Interface\Icons\]] .. icon)
			out[#out + 1] = { name = name, icon = picture, worn = worn, missing = missing, active = (active == name) }
		end
	end
	return out
end

function SO.Find(name)
	if not name or name == "" then return nil end
	local low = name:lower()
	for _, s in ipairs(SO.Sets()) do if s.name:lower() == low then return s end end
end

-- the number the game wants for an outfit's picture: the piece you wear in a slot (as -slot)
local function IconOf(name, slot)
	if slot and GetInventoryItemID("player", slot) then return -slot end
	-- (an outfit that is kept: the picture it has, looked up among the game's pictures)
	local set = SO.Find(name)
	if set and GetNumMacroIcons then
		local want = set.icon:lower()
		for i = 1, GetNumMacroIcons() do
			local tex = GetMacroIconInfo(i)
			if tex and tex:lower() == want then return i end
		end
	end
	for _, s in ipairs({ 5, 16, 1, 7 }) do if GetInventoryItemID("player", s) then return -s end end
	return 1
end

-- what you are wearing becomes the outfit of that name (a new one, or the one there is)
function SO.Save(name, slot)
	name = (name or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, SO.NAME_MAX)
	if name == "" then return false, "An outfit needs a name." end
	local old = SO.Find(name)
	if not old and #SO.Sets() >= SO.MAX then return false, ("The game keeps %d outfits at most."):format(SO.MAX) end
	if EquipmentManagerClearIgnoredSlotsForSave then EquipmentManagerClearIgnoredSlotsForSave() end
	SaveEquipmentSet(old and old.name or name, IconOf(name, slot))
	SO.Char().active = old and old.name or name
	return true
end

function SO.Delete(name)
	local set = SO.Find(name)
	if not set then return false end
	DeleteEquipmentSet(set.name)
	local c = SO.Char()
	if c.active == set.name then c.active = nil end
	for _, k in ipairs(SO.AUTO) do if c.auto[k] == set.name then c.auto[k] = nil end end
	return true
end

function SO.Rename(name, new)
	new = (new or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, SO.NAME_MAX)
	local set = SO.Find(name)
	if not set or new == "" then return false, "An outfit needs a name." end
	if SO.Find(new) and new:lower() ~= set.name:lower() then return false, "There is an outfit of that name already." end
	RenameEquipmentSet(set.name, new)
	local c = SO.Char()
	if c.active == set.name then c.active = new end
	for _, k in ipairs(SO.AUTO) do if c.auto[k] == set.name then c.auto[k] = new end end
	return true
end

-- ------------------------------------------------------------------------------------------------
-- transmog sets: a look put together in the Looks window (which thing shows in each place), kept under a name.
-- They are yours to look at and to work from: the game has no way for an addon to put a look on, that is done at
-- the transmogrifier.
-- ------------------------------------------------------------------------------------------------
SO.LOOK_MAX = 40
SO.PARTS = { "HEAD", "SHOULDER", "BACK", "CHEST", "SHIRT", "TABARD", "WRIST", "HANDS", "WAIST", "LEGS", "FEET", "MAINHAND", "OFFHAND", "RANGED" }
SO.PART_NAME = { HEAD = "Head", SHOULDER = "Shoulder", BACK = "Back", CHEST = "Chest", SHIRT = "Shirt", TABARD = "Tabard", WRIST = "Wrist",
	HANDS = "Hands", WAIST = "Waist", LEGS = "Legs", FEET = "Feet", MAINHAND = "Main hand", OFFHAND = "Off hand", RANGED = "Ranged" }

-- What a look costs to put on at the transmogrifier. This is ChromieCraft's way of pricing (its mod-transmog, with its
-- settings as they stand), so it is shown only with "Show ChromieCraft Transmog Ruleset" ticked (SO.Pricing()):
-- for each piece, what a vendor gives for the thing you are WEARING there (not for the thing whose look it is), and
-- never less than one gold. A piece put back to its own look, or hidden, is free. Keeping a set at the
-- transmogrifier costs three times its pieces together.
--
-- Every server has its own rules: one entry here for each. cost: as above, in copper. vendor: where its transmogrifier
-- stands, for each side that has one: the map (the game's number and name for it), and where on that map (0 to 100).
SO.RULESETS = {
	{ key = "chromiecraft", name = "ChromieCraft",
		cost = { least = 10000, times = 1, more = 0, set = 3 },
		vendor = { Alliance = { id = 301, map = "Stormwind", city = "Stormwind City", x = 48.3, y = 56.3 },
			-- (the game's own name for this map is spelled like this. The spot is the tailoring trainer's: it stands by them)
			Horde = { id = 321, map = "Ogrimmar", city = "Orgrimmar", x = 63.6, y = 49.9, near = "Near the tailoring trainer, by the way into the Cleft of Shadow." } } },
}
-- the ruleset in use (the first one, until another is chosen)
function SO.Ruleset()
	local key = SO.DB().ruleset
	for _, r in ipairs(SO.RULESETS) do if r.key == key then return r end end
	return SO.RULESETS[1]
end
local PART_SLOT = { HEAD = 1, SHOULDER = 3, BACK = 15, CHEST = 5, SHIRT = 4, TABARD = 19, WRIST = 9, HANDS = 10, WAIST = 6, LEGS = 7, FEET = 8,
	MAINHAND = 16, OFFHAND = 17, RANGED = 18 }

function SO.Pricing() return SO.DB().tmogPrice and true or false end

-- what you are wearing that shows, as a look: { HEAD = 51255, ... }. (With the look the
-- transmogrifier has put over a thing in its place, once its menu has been read: see the end of this file.) A helm or cloak you have hidden is left out, and what is
-- carried in the ranged slot too, unless you are a hunter: it would take the weapons' place on the model.
function SO.WornLook()
	local out = {}
	for part, slot in pairs(PART_SLOT) do
		local link = GetInventoryItemLink("player", slot)
		local id = link and tonumber(link:match("item:(%d+)"))
		local over = SO.Over(slot)
		if id and over then id = over ~= 1 and over or nil end       -- (1: hidden)
		if part == "HEAD" and ShowingHelm and not ShowingHelm() then id = nil end
		if part == "BACK" and ShowingCloak and not ShowingCloak() then id = nil end
		if part == "RANGED" and select(2, UnitClass("player")) ~= "HUNTER" then id = nil end
		out[part] = id
	end
	return out
end

-- the cost of one piece, in copper (nil: you wear nothing there, so there is nothing to give the look to; 0: it is the
-- very thing you are wearing there, or the look it has already)
function SO.PartCost(part, id)
	local slot = PART_SLOT[part]
	local link = slot and GetInventoryItemLink("player", slot)
	if not link then return nil end
	if id and (tonumber(link:match("item:(%d+)")) == id or SO.Over(slot) == id) then return 0 end
	local sell = select(11, GetItemInfo(link)) or 0
	local c = SO.Ruleset().cost
	return math.floor(math.max(c.least, sell) * c.times + 0.5) + c.more
end

-- the cost of a whole look: copper, and how many of its pieces have nothing worn under them
function SO.LookCost(items)
	local total, bare = 0, 0
	for part, id in pairs(items or {}) do
		local cost = SO.PartCost(part, id)
		if cost then total = total + cost else bare = bare + 1 end
	end
	return total, bare
end

function SO.Coins(copper)
	if GetCoinTextureString then return GetCoinTextureString(copper) end
	return ("%dg %ds %dc"):format(copper / 10000, (copper / 100) % 100, copper % 100)
end

-- the same in words ("30g 13s 44c"): for a list of several lines, where the coin pictures do not sit well
function SO.CoinWords(copper)
	copper = math.floor(copper + 0.5)
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = "|cffffd100" .. g .. "g|r" end
	if s > 0 or g > 0 then out[#out + 1] = "|cffc7c7cf" .. s .. "s|r" end
	out[#out + 1] = "|cffeda55f" .. c .. "c|r"
	return table.concat(out, " ")
end

function SO.Looks()
	local c = SO.Char()
	if type(c.looks) ~= "table" then c.looks = {} end
	return c.looks
end

function SO.FindLook(name)
	if not name or name == "" then return nil end
	local low = name:lower()
	for i, l in ipairs(SO.Looks()) do if l.name:lower() == low then return l, i end end
end

function SO.SaveLook(name, items)
	name = (name or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, SO.LOOK_NAME_MAX)
	if name == "" then return false, "A transmog set needs a name." end
	if not items or not next(items) then return false, "There is nothing in the look yet: click things in the Looks window to put them in." end
	local copy = {}
	for part, id in pairs(items) do copy[part] = id end
	local old = SO.FindLook(name)
	if old then old.items = copy return true, old.name end
	local looks = SO.Looks()
	if #looks >= SO.LOOK_MAX then return false, ("%d transmog sets at most."):format(SO.LOOK_MAX) end
	looks[#looks + 1] = { name = name, items = copy }
	return true, name
end

function SO.DeleteLook(name)
	local _, i = SO.FindLook(name)
	if not i then return false end
	table.remove(SO.Looks(), i)
	return true
end

function SO.RenameLook(name, new)
	new = (new or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, SO.LOOK_NAME_MAX)
	local look = SO.FindLook(name)
	if not look or new == "" then return false, "A transmog set needs a name." end
	local other = SO.FindLook(new)
	if other and other ~= look then return false, "There is a transmog set of that name already." end
	if SO.LookRenamed then SO.LookRenamed(look.name, new) end
	look.name = new
	return true
end

-- the look in the game's dressing room
function SO.TryLook(name)
	local look = SO.FindLook(name)
	local room, model = rawget(_G, "DressUpFrame"), rawget(_G, "DressUpModel")
	if not look or not room or not model then return false end
	ShowUIPanel(room)
	model:SetUnit("player")
	model:Undress()
	for _, part in ipairs(SO.PARTS) do
		if look.items[part] then model:TryOn("item:" .. look.items[part]) end
	end
	return true
end

-- ------------------------------------------------------------------------------------------------
-- putting one on
-- ------------------------------------------------------------------------------------------------
local pending, retry = nil, CreateFrame("Frame")
retry:Hide()

function SO.Wear(name, quiet)
	local set = SO.Find(name)
	if not set then
		if not quiet then SO.Print(("there is no outfit called \"%s\"."):format(tostring(name))) end
		return false
	end
	if InCombatLockdown() or UnitAffectingCombat("player") then
		pending = set.name
		if not quiet then SO.Print(("%s: when combat ends."):format(set.name)) end
		return true
	end
	-- (a cast in hand, or dead: tried again in a moment)
	if UnitCastingInfo("player") or UnitChannelInfo("player") or UnitIsDeadOrGhost("player") then
		pending = set.name
		retry.left = 0.5
		retry:Show()
		return true
	end
	pending = nil
	local c = SO.Char()
	local was = c.active
	c.active = set.name
	if not set.worn then UseEquipmentSet(set.name) end
	if (not set.worn or was ~= set.name) and SO.DB().say and not quiet then
		SO.Print(set.name .. (set.missing > 0 and (" (|cffff4030%d missing|r)"):format(set.missing) or ""))
	end
	-- (the window follows at once: when the outfit is the same gear as the one before, nothing else would tell it)
	if SO.Refresh then SO.Refresh() end
	return true
end
retry:SetScript("OnUpdate", function(self, e)
	self.left = self.left - e
	if self.left > 0 then return end
	self:Hide()
	if pending then SO.Wear(pending) end
end)

-- the outfit you are wearing: the active one, or else the first whose every piece is on you
function SO.Worn()
	local active = SO.Active()
	if active then return active end
	for _, s in ipairs(SO.Sets()) do if s.worn then return s.name end end
end

-- ------------------------------------------------------------------------------------------------
-- by themselves
-- ------------------------------------------------------------------------------------------------
local inPvP = false

local function Spec()
	local c = SO.Char()
	local name = c.auto["spec" .. (GetActiveTalentGroup and GetActiveTalentGroup() or 1)]
	if name and not inPvP then SO.Wear(name) end
end

local function Place()
	local _, kind = IsInInstance()
	local now = (kind == "pvp" or kind == "arena")
	local c = SO.Char()
	if now and not inPvP then
		inPvP = true
		if c.auto.pvp then
			c.before = SO.Worn()
			SO.Wear(c.auto.pvp)
		end
	elseif inPvP and not now then
		inPvP = false
		-- back to what the spec wears, or else to what you came in
		local back = c.auto["spec" .. (GetActiveTalentGroup and GetActiveTalentGroup() or 1)] or c.before
		c.before = nil
		if c.auto.pvp and back then SO.Wear(back) end
	end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("EQUIPMENT_SETS_CHANGED")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
ev:RegisterEvent("BAG_UPDATE")
ev:SetScript("OnEvent", function(self, event)
	if event == "ACTIVE_TALENT_GROUP_CHANGED" then Spec()
	elseif event == "PLAYER_ENTERING_WORLD" then Place()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pending then retry.left = 0.3 retry:Show() end
	end
	-- (the window follows, once for many of these at a time)
	self.left = 0.2
	self:SetScript("OnUpdate", function(s, e)
		s.left = s.left - e
		if s.left > 0 then return end
		s:SetScript("OnUpdate", nil)
		if SO.Refresh then SO.Refresh() end
	end)
end)

-- ------------------------------------------------------------------------------------------------
-- commands
-- ------------------------------------------------------------------------------------------------
function ShaggyOutfits_Toggle() if SO.ToggleWindow then SO.ToggleWindow() end end

SLASH_SHAGGYOUTFITS1, SLASH_SHAGGYOUTFITS2, SLASH_SHAGGYOUTFITS3 = "/soutfit", "/soutfits", "/shaggyoutfits"
SlashCmdList["SHAGGYOUTFITS"] = function(msg)
	msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = msg:match("^(%S*)%s*(.-)$")
	local low = (cmd or ""):lower()
	if msg == "" then ShaggyOutfits_Toggle()
	elseif low == "looks" then if SO.ToggleLooks then SO.ToggleLooks() end
	elseif low == "save" and rest ~= "" then
		local old = SO.Find(rest)
		local ok, why = SO.Save(rest)
		SO.Print((not ok and why) or (old and ("\"%s\" has been updated."):format(old.name)) or ("\"%s\" has been made."):format(rest:sub(1, SO.NAME_MAX)))
	elseif low == "delete" and rest ~= "" then
		SO.Print(SO.Delete(rest) and ("\"%s\" is gone."):format(rest) or ("there is no outfit called \"%s\"."):format(rest))
	elseif low == "list" then
		local sets = SO.Sets()
		if #sets == 0 then SO.Print("you have no outfits yet: /soutfit save <name> makes one of what you are wearing.") end
		for _, s in ipairs(sets) do
			DEFAULT_CHAT_FRAME:AddMessage(("   %s%s%s"):format(s.name, s.worn and "  |cff40ff40worn|r" or "", s.missing > 0 and ("  |cffff4030%d missing|r"):format(s.missing) or ""))
		end
	elseif low == "help" or low == "?" then
		SO.Print("/soutfit (the window)  |  looks  |  <outfit> (put it on)  |  save <name>  |  delete <name>  |  list")
	else
		SO.Wear(msg)
	end
end

-- ------------------------------------------------------------------------------------------------
-- The looks the transmogrifier has put over your things. The game tells an addon only what you wear, never what is shown
-- in its place. But the transmogrifier's own menu (AzerothCore's mod-transmog) says it: its first page has a picture of
-- the look of each place, and "Manage sets" > "Save set" lists them all as items. So when its menu is opened, and a
-- picture there is not one that is known already, those two pages are looked at and left again. Nothing is chosen that
-- costs or saves anything. Kept for the character, by the thing the look is on: over[item] = the look's item, 1: hidden.
-- ------------------------------------------------------------------------------------------------
local HIDDEN = 1
local ROWS = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 15, 16, 17, 18, 19 }      -- the places, in the order of the menu
local function Overs() local c = SO.Char() if type(c.over) ~= "table" then c.over = {} end return c.over end
local function WornID(slot)
	local link = GetInventoryItemLink("player", slot)
	return link and tonumber(link:match("item:(%d+)"))
end
-- the look over the thing in this place (nil: none that is known of; 1: hidden)
function SO.Over(slot)
	local id = WornID(slot)
	return id and Overs()[id]
end

local function Picture(text) return text and text:match("^|T.-([^/\\:|]+):") end
local function Same(a, b) return a and b and a:lower() == b:lower() end
local function IconOf(id)
	local path = GetItemIcon and GetItemIcon(id) or select(10, GetItemInfo(id))
	return path and path:match("([^/\\]+)$")
end
local function Options()
	local all, out = { GetGossipOptions() }, {}
	for i = 1, #all, 2 do out[#out + 1] = all[i] end
	return out
end
local function Find(rows, picture)
	for i, text in ipairs(rows) do if Same(Picture(text), picture) then return i end end
end

local tried
local step, seen, stepAt = nil, nil, 0       -- where in the menu we are; the pictures of the first page
local place, chosen, chosenAt                -- the place picked in the menu; the look picked for it
local function Go(rows, picture, nextStep)
	local i = Find(rows, picture)
	step = i and nextStep or nil
	stepAt = GetTime()
	if i then SelectGossipOption(i) end
	return i
end

-- the first page: what is over each place, by its picture. True when there is one that is not known
local function FirstPage(rows)
	local from = Same(Picture(rows[1]), "INV_Misc_Book_11") and 1 or 0
	local over, new = Overs(), false
	seen = {}
	for n, slot in ipairs(ROWS) do
		local text, id = rows[from + n], WornID(slot)
		if text and id then
			local picture = Picture(text)
			if text:lower():find("paperdoll", 1, true) then over[id] = nil
			elseif Same(picture, "WoWUnknownItem01") then over[id] = HIDDEN
			else
				seen[#seen + 1] = { id = id, picture = picture }
				local known = over[id]
				if not known or known == HIDDEN or not Same(IconOf(known), picture) then over[id] = nil new = true end
			end
		end
	end
	SO.Char().overRead = true
	return new
end

-- a menu full of pictures that is not read (another version of the transmogrifier's, say) is kept as it is, to see why
local function Keep(page, rows)
	local kept = { page = page, npc = UnitGUID("npc") and tonumber(UnitGUID("npc"):sub(-12, -7), 16) or nil }
	for i, text in ipairs(rows) do kept[i] = text end
	SO.DB().menu = kept
end
local function Gossip()
	local rows = Options()
	if step and GetTime() - stepAt > 4 then step = nil end
	if step == "sets" then
		if not Go(rows, "UI-GuildBankFrame-NewTab", "list") then
			-- (that line is only there while a set more can be saved)
			SO.Print("the transmogrifier's list of your looks can't be read while all its places for sets are taken. Delete one of the sets there, then open its menu again.")
			Go(rows, "Ability_Spy", nil)
		end
		return
	end
	if step == "list" then
		-- (in the order of the first page. The picture says which is which, should one have been left out)
		local over, at, n = Overs(), 1, 0
		for _, text in ipairs(rows) do
			local id = tonumber(text:match("|Hitem:(%d+)"))
			if id then
				for k = at, #seen do
					if Same(seen[k].picture, Picture(text)) then over[seen[k].id] = id at = k + 1 n = n + 1 break end
				end
			end
		end
		if n > 0 then SO.Print(("read the %d look%s that the transmogrifier has put over your gear. \"My gear\" and \"Save\" in the Looks window use them now."):format(n, n == 1 and "" or "s")) end
		if n < #seen then
			Keep("list", rows)
			SO.Print(("%d of the looks over your gear could not be read from the transmogrifier's list."):format(#seen - n))
		end
		SO.Refresh()
		Go(rows, "Ability_Spy", "back")
		return
	end
	if step == "back" then Go(rows, "Ability_Spy", nil) return end
	step = nil
	-- (its first page: "remove all" and "update", and a line for every place)
	if #rows < #ROWS or not Find(rows, "INV_Enchant_Disenchant") or not Find(rows, "UI-GearManager-Undo") or Find(rows, "Ability_Spy") then
		local pictures = 0
		for _, text in ipairs(rows) do if text:find("|T", 1, true) then pictures = pictures + 1 end end
		if pictures >= 6 and not Find(rows, "Ability_Spy") then
			Keep("first", rows)
			SO.Print("this looks like a transmogrifier, but its menu is not one that can be read here, so the looks over your gear stay unknown.")
		end
		return
	end
	place = nil
	if FirstPage(rows) then
		-- (once for the same pictures: one that its list leaves out would be looked for each time)
		local sign = ""
		for _, s in ipairs(seen) do sign = sign .. s.id .. s.picture end
		if sign ~= tried then tried = sign
			if not Go(rows, "UI-RaidFrame-MainAssist", "sets") then
				Keep("first", rows)
				SO.Print("this transmogrifier has no \"Manage sets\", so the looks over your gear can't be read here. A look you pick in its menu from now on is noted.")
			end
		end
	end
	SO.Refresh()
end

-- a look picked in its menu, or in its shop window: known at once, when the server says that it is done
if SelectGossipOption then
	hooksecurefunc("SelectGossipOption", function(i, _, sure)
		if step then return end
		local rows = Options()
		local text = rows[i]
		if not text then return end
		if not Find(rows, "Ability_Spy") and Find(rows, "UI-GearManager-Undo") then
			local from = Same(Picture(rows[1]), "INV_Misc_Book_11") and 1 or 0
			place = ROWS[i - from]
		elseif place and sure then
			chosen = tonumber(text:match("|Hitem:(%d+)")) or Same(Picture(text), "inv_misc_enggizmos_27") and HIDDEN or Same(Picture(text), "INV_Enchant_Disenchant") and 0 or nil
			chosenAt = GetTime()
		end
	end)
	hooksecurefunc("BuyMerchantItem", function(i)
		if not place then return end
		local link = GetMerchantItemLink(i)
		chosen, chosenAt = link and tonumber(link:match("item:(%d+)")), GetTime()
	end)
end
local menu = CreateFrame("Frame")
menu:RegisterEvent("GOSSIP_SHOW")
menu:RegisterEvent("GOSSIP_CLOSED")
menu:RegisterEvent("MERCHANT_CLOSED")
menu:RegisterEvent("UI_INFO_MESSAGE")
menu:SetScript("OnEvent", function(_, event)
	if event == "GOSSIP_SHOW" then Gossip()
	elseif event == "UI_INFO_MESSAGE" then
		if chosen and place and GetTime() - chosenAt < 3 then
			local id = WornID(place)
			if id then Overs()[id] = chosen ~= 0 and chosen or nil end
			chosen = nil
			SO.Refresh()
		end
	elseif event == "MERCHANT_CLOSED" then place = nil
	elseif not (MerchantFrame and MerchantFrame:IsShown()) then step = nil end
end)
