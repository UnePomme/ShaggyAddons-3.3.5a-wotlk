--[[
	ShaggyRecipes (new code by Shaggy): the recipes vendors sell.
	  - which of them you can learn now, which need more skill or a better standing, and which you already know
	  - who sells each one, on which side, where they stand, and whether their stock runs out
	  - "Map" opens the world map at the vendor's zone with a pin where they stand (right-click a pin to remove it)
	  - your other characters: who of them could learn a recipe (each character is noted when you play it)
	The list (Data.lua) is made from the server's own database. Whether you know a recipe is read from the recipe's
	tooltip ("Already known"), a few at a time while the window is open.
	/srecipes opens the window. Settings and what is known of your characters: ShaggyRecipesDB (the account).
]]
ShaggyRecipes = {}
local SR = ShaggyRecipes
local D = ShaggyRecipesData or { skills = {}, vendors = {}, recipes = {}, crafts = {} }
SR.data = D

-- a recipe: { item, name, quality, skill, rank, price, rep or false, standing, the item it makes (0: none), { npc, stock, cost }, ... }
SR.ID, SR.NAME, SR.QUALITY, SR.SKILL, SR.RANK, SR.PRICE, SR.REP, SR.STANDING, SR.MAKES, SR.FIRST = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10

-- the picture for a recipe: what it makes, or (a formula that makes no item) the recipe itself
function SR.Icon(r)
	local made = r[SR.MAKES]
	return (made and made > 0 and GetItemIcon(made)) or GetItemIcon(r[SR.ID])
end

function SR.DB()
	if type(ShaggyRecipesDB) ~= "table" then ShaggyRecipesDB = {} end
	local db = ShaggyRecipesDB
	if type(db.chars) ~= "table" then db.chars = {} end
	if type(db.fav) ~= "table" then db.fav = {} end
	if db.mySide == nil then db.mySide = true end
	if db.hideKnown == nil then db.hideKnown = true end
	if db.canOnly == nil then db.canOnly = true end
	if db.noGrey == nil then db.noGrey = true end
	if db.skill == nil then db.skill = "mine" end           -- "mine", "all", or a profession's number
	return db
end

-- ------------------------------------------------------------------------------------------------
-- favorites: db.fav = { [key] = true }. The key is the spell that makes the thing; for a recipe a vendor sells, the spell it
-- teaches, so that it is a favorite in the profession window too once it is learned ("r" and its number where that is not known)
-- ------------------------------------------------------------------------------------------------
local teaches
function SR.FavKey(r)
	if not teaches then
		teaches = {}
		for _, list in pairs(D.crafts or {}) do for _, c in ipairs(list) do if (c[5] or 0) > 0 then teaches[c[5]] = c[1] end end end
	end
	return teaches[r[SR.ID]] or "r" .. r[SR.ID]
end
function SR.IsFav(key) return key and SR.DB().fav[key] or false end
function SR.SetFav(key, on)
	if not key then return end
	SR.DB().fav[key] = on and true or nil
	if SR.Refresh then SR.Refresh() end
	if SR.LevelPaint then SR.LevelPaint() end
	if SR.ListStars then SR.ListStars() end
end
-- ------------------------------------------------------------------------------------------------
-- tracking (the list on the screen is Tracker.lua): what this character tracks, in the order it was asked for:
-- { { spell, how many to make, true once it is known to be learned }, ... }
-- ------------------------------------------------------------------------------------------------
local taken = {}
-- what one takes: the profession, { { reagent, how many }, ... }; nil where that is not known
function SR.Needs(key)
	local t = taken[key]
	if t == nil then
		local s = D.needs and D.needs[key]
		t = false
		if s then
			t = { tonumber(s:match("^%d+")), {} }
			for item, n in s:gmatch("(%d+)x(%d+)") do tinsert(t[2], { tonumber(item), tonumber(n) }) end
		end
		taken[key] = t
	end
	if t then return t[1], t[2] end
end
function SR.TrackList()
	local me = SR.Me()
	if type(me.track) ~= "table" then me.track = {} end
	return me.track
end
function SR.Tracked(key)
	for i, t in ipairs(SR.TrackList()) do if t[1] == key then return t, i end end
end
function SR.Track(key, on, learned)
	local t, i = SR.Tracked(key)
	if on and not t and SR.Needs(key) then tinsert(SR.TrackList(), { key, 1, learned or nil })
	elseif not on and t then tremove(SR.TrackList(), i) end
	SR.TrackChanged()
end
function SR.TrackChanged()
	if SR.TrackerSoon then SR.TrackerSoon() end
	if SR.Refresh then SR.Refresh() end
	if SR.LevelPaint then SR.LevelPaint() end
	if SR.ListStars then SR.ListStars() end
end

-- a small picture to click beside a recipe: bright when on, grey when not. b:Put(key, learned) says which recipe it is for (nil:
-- not shown). what: { picture, IsOn(key), Set(key, on, learned), words when on, words when off, { a line for each of those } }
local function Mark(parent, size, what)
	local b = CreateFrame("Button", nil, parent)
	b:SetWidth(size) b:SetHeight(size)
	b.shaggyNoDress = true
	b.tex = b:CreateTexture(nil, "OVERLAY")
	b.tex:SetAllPoints()
	b.tex:SetTexture(what[1])
	local function Look(self, over)
		local on = what[2](self.key)
		self.tex:SetDesaturated(not on)
		self.tex:SetAlpha(on and 1 or over and 0.8 or 0.3)
	end
	local function Tip(self)
		local on = what[2](self.key)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(on and what[4] or what[5])
		GameTooltip:AddLine(on and what[6][1] or what[6][2], 1, 1, 1, true)
		GameTooltip:Show()
	end
	function b:Put(key, learned)
		self.key, self.learned = key, learned
		if key then Look(self) self:Show() else self:Hide() end
	end
	b:SetScript("OnClick", function(self)
		what[3](self.key, not what[2](self.key), self.learned)
		if self:IsShown() and self.key then Look(self, true) Tip(self) else GameTooltip:Hide() end
	end)
	b:SetScript("OnEnter", function(self) Look(self, true) Tip(self) end)
	b:SetScript("OnLeave", function(self) Look(self) GameTooltip:Hide() end)
	return b
end
local STAR = { [[Interface\TargetingFrame\UI-RaidTargetingIcon_1]], function(key) return SR.IsFav(key) end, function(key, on) SR.SetFav(key, on) end,
	"A favorite", "Make it a favorite", { "Click: no longer.", "It is listed under Favorites, beside the profession window." } }
local GLASS = { [[Interface\Minimap\Tracking\None]], function(key) return SR.Tracked(key) and true or false end, function(key, on, learned) SR.Track(key, on, learned) end,
	"Tracked", "Track it", { "Click: no longer.", "What it takes, and how much of that you have, stays on your screen in the recipe tracker." } }
function SR.Star(parent, size) return Mark(parent, size, STAR) end
function SR.Glass(parent, size)
	local b = Mark(parent, size, GLASS)
	-- (a recipe whose reagents are not known cannot be tracked: nothing shown)
	local Put = b.Put
	function b:Put(key, learned) Put(self, key and SR.Needs(key) and key or nil, learned) end
	return b
end

function SR.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyRecipes|r: " .. tostring(msg)) end

-- ------------------------------------------------------------------------------------------------
-- this character: its side, its professions (by name, with the skill), and the recipes it knows
-- ------------------------------------------------------------------------------------------------
local skillByName = {}
for id, name in pairs(D.skills) do skillByName[name] = id end

function SR.Key() return (GetRealmName() or "?") .. "-" .. (UnitName("player") or "?") end

function SR.Me()
	local db = SR.DB()
	local key = SR.Key()
	local me = db.chars[key]
	if type(me) ~= "table" then me = {} db.chars[key] = me end
	me.name = UnitName("player")
	me.side = (UnitFactionGroup("player") == "Horde") and "H" or "A"
	me.skills = type(me.skills) == "table" and me.skills or {}
	me.known = type(me.known) == "table" and me.known or {}
	return me
end

function SR.ReadSkills()
	local me = SR.Me()
	local found = {}
	for i = 1, GetNumSkillLines() do
		local name, header, _, rank = GetSkillLineInfo(i)
		local id = not header and skillByName[name or ""]
		if id then found[id] = rank or 0 end
	end
	me.skills = found
	return found
end

-- your standing with a reputation, by its name (4 friendly, 5 honored, 6 revered, 7 exalted); 0 if you have none
function SR.Standing(name)
	for i = 1, GetNumFactions() do
		local n, _, standing, _, _, _, _, _, header = GetFactionInfo(i)
		if n == name and not header then return standing or 0 end
	end
	return 0
end

-- ------------------------------------------------------------------------------------------------
-- what a recipe is to a character:
--   "known"    it is learned                 "can"   it can be learned now
--   "skill"    the profession is too low     "rep"   a better standing is needed (this character only)
--   nil        not its profession
-- ------------------------------------------------------------------------------------------------
function SR.Status(r, who)
	who = who or SR.Me()
	local rank = who.skills and who.skills[r[SR.SKILL]]
	if not rank then return nil end
	if who.known and who.known[r[SR.ID]] then return "known" end
	if rank < r[SR.RANK] then return "skill" end
	if r[SR.REP] and who == SR.Me() and SR.Standing(r[SR.REP]) < r[SR.STANDING] then return "rep" end
	return "can"
end

-- your other characters (this realm) who could learn it, or will with more skill: { { name, status, rank }, ... }
function SR.Others(r)
	local out = {}
	local realm = (GetRealmName() or "?") .. "-"
	local mine = SR.Key()
	for key, who in pairs(SR.DB().chars) do
		if key ~= mine and key:sub(1, #realm) == realm and type(who) == "table" then
			local st = SR.Status(r, who)
			if st == "can" or st == "skill" then out[#out + 1] = { who.name or key:sub(#realm + 1), st, who.skills[r[SR.SKILL]] } end
		end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

-- the vendors of a recipe this character can buy from: { { npc, vendor, stock, cost }, ... }
function SR.Vendors(r, anySide)
	local side = SR.Me().side
	local out = {}
	for i = SR.FIRST, #r do
		local v = D.vendors[r[i][1]]
		if v and (anySide or v[2] == "N" or v[2] == side) then out[#out + 1] = { r[i][1], v, r[i][2] or 0, r[i][3] } end
	end
	return out
end

-- ------------------------------------------------------------------------------------------------
-- do you know it? The recipe's tooltip says "Already known". Read a few at a time (an item the game has not
-- seen yet is asked of the server by showing its tooltip; it is read on a later round).
-- ------------------------------------------------------------------------------------------------
local tip = CreateFrame("GameTooltip", "ShaggyRecipesScan", UIParent, "GameTooltipTemplate")
tip:SetOwner(UIParent, "ANCHOR_NONE")

local function ReadKnown(id)
	tip:SetOwner(UIParent, "ANCHOR_NONE")
	tip:ClearLines()
	tip:SetHyperlink("item:" .. id)
	local n = tip:NumLines() or 0
	if n == 0 then return nil end
	for i = 2, n do
		local fs = _G["ShaggyRecipesScanTextLeft" .. i]
		if fs and fs:GetText() == ITEM_SPELL_KNOWN then return true end
	end
	return false
end

local scan = CreateFrame("Frame")
scan:Hide()
local queue, at, round = {}, 1, 0
scan:SetScript("OnUpdate", function(self, e)
	self.t = (self.t or 0) + e
	if self.t < 0.1 then return end
	self.t = 0
	local me = SR.Me()
	local changed = false
	for _ = 1, 6 do
		local id = queue[at]
		if not id then break end
		at = at + 1
		local known = ReadKnown(id)
		if known == nil then
			self.again = self.again or {}
			tinsert(self.again, id)
		elseif (me.known[id] or false) ~= known then
			me.known[id] = known or nil
			changed = true
		end
	end
	if changed and SR.Refresh then SR.Refresh() end
	if not queue[at] then
		-- what the game had not seen yet: twice more, a little later
		if self.again and #self.again > 0 and round < 3 then
			round = round + 1
			queue, at, self.again = self.again, 1, nil
			self.t = -1.5
		else
			self.again = nil
			self:Hide()
			if SR.Refresh then SR.Refresh() end
		end
	end
end)

-- read again whether you know the recipes of your professions
function SR.Scan()
	local skills = SR.ReadSkills()
	queue, at, round = {}, 1, 0
	for _, r in ipairs(D.recipes) do
		if skills[r[SR.SKILL]] then queue[#queue + 1] = r[SR.ID] end
	end
	scan.again = nil
	scan.t = 0
	if #queue > 0 then scan:Show() end
end
function SR.Scanning() return scan:IsShown() end

-- ------------------------------------------------------------------------------------------------
-- the map: open it at a zone, with a pin
-- ------------------------------------------------------------------------------------------------
-- pins = { { c, z, x, y, zone, label, frame }, ... }: one for each vendor you asked to see; they stay until taken away
local pins, spare, watch, menuFrame = {}, {}, nil, nil
-- (over the open world map the game's tooltip is not seen, and the map's own is hidden again at once by the map
-- itself: a tooltip of our own, which belongs to the map)
local mapTip
local function MapTip()
	local map = rawget(_G, "WorldMapFrame")
	if not (map and map:IsShown()) then return GameTooltip end
	if not mapTip then
		mapTip = CreateFrame("GameTooltip", "ShaggyRecipesMapTip", map, "GameTooltipTemplate")
		mapTip:SetFrameStrata("TOOLTIP")
	end
	return mapTip
end
SR.pins = pins

local function FindZone(zone)
	local continents = { GetMapContinents() }
	for c = 1, #continents do
		local zones = { GetMapZones(c) }
		for z, name in ipairs(zones) do
			if name == zone then return c, z end
		end
	end
end
SR.FindZone = FindZone

local function RemovePin(p)
	for i, q in ipairs(pins) do
		if q == p then
			tremove(pins, i)
			SR.Print(("Removed Pin: %s: %s  %.1f, %.1f"):format(p.label or "Vendor", p.zone or "", p.x or 0, p.y or 0))
			p.frame:Hide()
			p.frame.pin = nil
			spare[#spare + 1] = p.frame
			return
		end
	end
end

function SR.ClearPins()
	for i = #pins, 1, -1 do RemovePin(pins[i]) end
end

local function PinMenu(p)
	menuFrame = menuFrame or CreateFrame("Frame", "ShaggyRecipesPinMenu", UIParent, "UIDropDownMenuTemplate")
	EasyMenu({
		{ text = p.label or "Vendor", isTitle = true, notCheckable = true },
		{ text = "Remove pin", notCheckable = true, func = function() RemovePin(p) end },
		{ text = CANCEL or "Cancel", notCheckable = true, func = function() end },
	}, menuFrame, "cursor", 0, 0, "MENU")
end

local function NewPinFrame()
	local f = tremove(spare)
	if f then return f end
	local map = rawget(_G, "WorldMapButton") or WorldMapDetailFrame
	f = CreateFrame("Button", nil, map)
	f:SetWidth(22) f:SetHeight(22)
	f:SetFrameLevel((map:GetFrameLevel() or 1) + 60)
	f.icon = f:CreateTexture(nil, "OVERLAY")
	f.icon:SetAllPoints()
	f.icon:SetTexture([[Interface\Icons\INV_Scroll_03]])          -- a recipe scroll
	f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	f.edge = f:CreateTexture(nil, "ARTWORK")
	f.edge:SetTexture([[Interface\Buttons\WHITE8X8]])
	f.edge:SetVertexColor(0, 0, 0, 1)
	f.edge:SetPoint("TOPLEFT", -2, 2)
	f.edge:SetPoint("BOTTOMRIGHT", 2, -2)
	f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.text:SetPoint("BOTTOM", f, "TOP", 0, 1)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f:SetScript("OnEnter", function(self)
		local p = self.pin
		if not p then return end
		MapTip():SetOwner(self, "ANCHOR_RIGHT")
		MapTip():SetText(p.label or "Vendor")
		MapTip():AddLine(("%s  %.1f, %.1f"):format(p.zone or "", p.x or 0, p.y or 0), 1, 1, 1)
		MapTip():AddLine("Right-click to remove this pin.", 0.6, 0.6, 0.6)
		MapTip():Show()
	end)
	f:SetScript("OnLeave", function() MapTip():Hide() end)
	f:SetScript("OnClick", function(self, mouse)
		if mouse == "RightButton" and self.pin then PinMenu(self.pin) end
	end)
	return f
end

-- each pin shows while the map is on its zone, where the vendor stands
local function PlacePins()
	if #pins == 0 then return end
	local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
	local w, h = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
	for _, p in ipairs(pins) do
		if p.c == c and p.z == z then
			p.frame:ClearAllPoints()
			p.frame:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", p.x / 100 * w, -p.y / 100 * h)
			p.frame:Show()
		else
			p.frame:Hide()
		end
	end
end

-- true when the map could be opened there
function SR.ShowOnMap(zone, x, y, label)
	local c, z = FindZone(zone)
	if not c then
		SR.Print(("%s is in %s, which has no map of its own to open."):format(label or "The vendor", zone))
		return false
	end
	if not watch then
		-- the pins are put in place whenever the map changes, and a few times a second while it is open (the map
		-- sets itself to where you are when it opens, a moment after it is shown)
		watch = CreateFrame("Frame", nil, WorldMapFrame)
		watch:RegisterEvent("WORLD_MAP_UPDATE")
		watch:SetScript("OnEvent", PlacePins)
		watch.t = 0
		watch:SetScript("OnUpdate", function(self, e)
			self.t = self.t + e
			-- (the zone asked for: set again once the map has settled)
			if self.want and self.t >= self.want[3] then
				SetMapZoom(self.want[1], self.want[2])
				self.want = nil
			end
			if self.t < 0.2 and not self.now then return end
			self.t, self.now = 0, nil
			PlacePins()
		end)
	end
	-- the same vendor at the same spot: its pin is there already
	local p
	for _, q in ipairs(pins) do if q.zone == zone and q.x == x and q.y == y and q.label == label then p = q end end
	if not p then
		p = { c = c, z = z, x = x, y = y, zone = zone, label = label, frame = NewPinFrame() }
		p.frame.pin = p
		p.frame.text:SetText(label or "")
		pins[#pins + 1] = p
	end
	if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
	SetMapZoom(c, z)
	watch.t, watch.now, watch.want = 0, true, { c, z, 0.15 }
	PlacePins()
	SR.Print(("%s: %s  %.1f, %.1f"):format(label or "Vendor", zone, x, y))
	return true
end

-- ------------------------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("SKILL_LINES_CHANGED")
ev:RegisterEvent("TRADE_SKILL_UPDATE")
ev:SetScript("OnEvent", function(self, event)
	if event == "TRADE_SKILL_UPDATE" then
		-- a recipe may have been learned: read again, if the window is open
		if SR.IsOpen and SR.IsOpen() and not SR.Scanning() then SR.Scan() end
		return
	end
	SR.ReadSkills()
	if SR.Refresh then SR.Refresh() end
end)

function ShaggyRecipes_Toggle() if SR.ToggleWindow then SR.ToggleWindow() end end

SLASH_SHAGGYRECIPES1, SLASH_SHAGGYRECIPES2 = "/srecipes", "/shaggyrecipes"
SlashCmdList["SHAGGYRECIPES"] = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg == "pin" or msg == "pins" or msg == "clear" then SR.ClearPins()
	elseif msg == "scan" then SR.Scan() SR.Print("reading which recipes you know.")
	elseif msg == "track" or msg == "tracker" then if SR.TrackerHome then SR.TrackerHome() end
	else ShaggyRecipes_Toggle() end
end
