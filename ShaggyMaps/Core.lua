--[[
	ShaggyMaps (new code by Shaggy): what the map does not tell you.
	  Nodes      where herbs, ore, fishing pools and gas clouds are found: small icons on the zone's map and on the minimap.
	             By itself it shows what you have the skill for (herbs for a herbalist, and so on).
	  Zones      under a zone's name on the map: its levels, the fishing skill it asks, and its dungeons (Zone.lua)
	  Doors      the way into each dungeon, on the zone's map; and where you and the mouse are, in numbers
	  Quests     what you can take, hand in, and still have to do (Quests.lua); the list of them at the side of the
	             screen (Tracker.lua) an arrow that points the way (Arrow.lua),
	             and a finder: what each zone still has for you, and the chain of a quest (Finder.lua)
	  Share      how far the others in your party are, in tooltips (Share.lua)
	  Barker     tells your party when you have finished a quest (Barker.lua)
	  People     trainers and flight masters (Services.lua)
	  Rares      an alert when a rare creature is near, and where rares are found (Rares.lua)
	  Dungeons   the game's own maps of the Northrend dungeons and raids, from anywhere (Dungeons.lua)
	The places come from the server's own data (Data.lua, made by build-maps.py), not from what you have walked past.
	/smaps opens the settings. Settings: ShaggyMapsDB (the account).
]]
ShaggyMaps = {}
local SM = ShaggyMaps
local D = ShaggyMapsData or { kinds = {}, nodes = {}, zones = {}, dungeons = {}, doors = {} }
SM.data = D
local floor, max, min, sqrt, cos, sin = math.floor, math.max, math.min, math.sqrt, math.cos, math.sin

local NAME, LETTER, SKILL, ITEM = 1, 2, 3, 4
SM.LETTERS = { "H", "M", "F", "G" }
SM.LETTER_NAME = { H = "Herbs", M = "Ore", F = "Fishing pools", G = "Gas clouds" }
local SKILL_NAME = { H = "Herbalism", M = "Mining", F = "Fishing", G = "Engineering" }
local SPARE_ICON = { H = [[Interface\Icons\INV_Misc_Flower_02]], M = [[Interface\Icons\INV_Ore_Copper_01]], F = [[Interface\Icons\Trade_Fishing]], G = [[Interface\Icons\Spell_Nature_Cyclone]] }

-- (asked for many times in every frame: what is missing is filled in once, and again only when the table is another one)
local filled
function SM.DB()
	if filled and filled == ShaggyMapsDB and filled.qHide and filled.people and filled.sizes then return filled end
	if type(ShaggyMapsDB) ~= "table" then ShaggyMapsDB = {} end
	local db = ShaggyMapsDB
	filled = db
	if db.world == nil then db.world = true end
	if db.mini == nil then db.mini = true end
	if type(db.show) ~= "table" then db.show = {} end        -- H, M, F, G: "auto" (when you have the skill), "on", "off"
	for _, l in ipairs(SM.LETTERS) do if not db.show[l] then db.show[l] = "auto" end end
	if type(db.hide) ~= "table" then db.hide = {} end        -- a kind's name in lower case -> true: never shown
	if db.zoneInfo == nil then db.zoneInfo = true end
	if db.coords == nil then db.coords = true end
	if db.doors == nil then db.doors = true end
	-- how large each kind of mark is (1: its own size). db.size: what it was for the nodes before there were several
	if type(db.sizes) ~= "table" then db.sizes = { node = db.size and db.size / 12 or 1 } db.size = nil end
	if not db.mapScale then db.mapScale = 0.788 end
	if db.mapSmooth == nil then db.mapSmooth = true end
	if db.keep == nil then db.keep = true end
	if db.inDungeon == nil then db.inDungeon = true end
	if db.blips == nil then db.blips = true end
	if db.wheel == nil then db.wheel = true end
	if db.mapWheel == nil then db.mapWheel = true end
	-- (1.103 switched all quest marks on the minimap off once, which was not what was wanted: on again where it did)
	if db.qMiniOnce then db.qMiniOnce, db.qMini = nil, true end
	-- the "!" and "?" on the minimap: off unless ticked (the game shows them there itself; where to do your quests
	-- stays on the minimap either way)
	if db.qMiniBang == nil then db.qMiniBang = false end
	for _, k in ipairs({ "quests", "qWorld", "qMini", "qTodo", "qTips", "qTrack", "qArrow", "qCorpse", "bark", "bDone", "qParty", "qShare", "onlyCan" }) do if db[k] == nil then db[k] = true end end
	-- trainers and flight masters: C class and P profession trainers ("mine", "all", "off"), F flight masters ("all", "new", "off")
	if type(db.people) ~= "table" then db.people = { world = true, mini = true, always = true, C = "mine", P = "mine", F = "all" } end
	for _, k in ipairs({ "M", "V", "I", "B", "A", "S", "G" }) do if db.people[k] == nil then db.people[k] = true end end
	if not db.barkTo then db.barkTo = "party" end            -- the quest barker tells "party", "raid" (party or raid) or "me"
	if type(db.qHide) ~= "table" then db.qHide = {} end      -- a quest's number -> true: its marks are not shown
	return db
end

function SM.Size(kind) return SM.DB().sizes[kind] or 1 end

-- (over the open world map the game's tooltip is not seen, and the map's own is hidden again at once by the map
-- itself: a tooltip of our own, which belongs to the map)
local mapTip
function SM.Tip()
	local map = rawget(_G, "WorldMapFrame")
	if not (map and map:IsShown()) then return GameTooltip end
	if not mapTip then
		mapTip = CreateFrame("GameTooltip", "ShaggyMapsTooltip", map, "GameTooltipTemplate")
		mapTip:SetFrameStrata("TOOLTIP")
		-- (with ShaggyTooltips: its lines on the items shown here too)
		local theirs = rawget(_G, "ShaggyTooltips")
		if theirs and theirs.Hook then pcall(theirs.Hook, mapTip) end
	end
	return mapTip
end

function SM.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyMaps|r: " .. tostring(msg)) end

-- ------------------------------------------------------------------------------------------------
-- your skills, and which kinds of node are shown
-- ------------------------------------------------------------------------------------------------
SM.skill = {}
local function ReadSkills()
	local s = {}
	for i = 1, (GetNumSkillLines and GetNumSkillLines() or 0) do
		local name, header, _, rank = GetSkillLineInfo(i)
		if not header then
			for l, n in pairs(SKILL_NAME) do if name == n then s[l] = rank end end
		end
	end
	SM.skill = s
end

-- the skill a node asks. A fishing pool asks none of its own: the skill at which nothing gets away in its zone.
local function Need(k, zone)
	if k[LETTER] ~= "F" then return k[SKILL] end
	local z = zone and D.zones[zone]
	return z and z[3] or 0
end

function SM.Shown(kind, zone)
	local k = D.kinds[kind]
	if not k then return false end
	local db = SM.DB()
	local mode = db.show[k[LETTER]]
	if mode == "off" or (mode == "auto" and not SM.skill[k[LETTER]]) then return false end
	if db.hide[k[NAME]:lower()] then return false end
	if db.onlyCan and (SM.skill[k[LETTER]] or 0) < Need(k, zone) then return false end
	return true
end

local icons = {}
function SM.Icon(kind)
	if not icons[kind] then
		local k = D.kinds[kind]
		icons[kind] = (k[ITEM] > 0 and GetItemIcon and GetItemIcon(k[ITEM])) or SPARE_ICON[k[LETTER]]
	end
	return icons[kind]
end

function SM.Label(kind, zone)
	local k = D.kinds[kind]
	local need = Need(k, zone)
	if need <= 1 then return k[NAME] end
	local have = SM.skill[k[LETTER]]
	local c = (not have and "|cff999999") or (have >= need and "|cff40ff40") or "|cffff4030"
	return k[NAME], ("%s%s %d|r"):format(c, SKILL_NAME[k[LETTER]], need)
end

-- the zone the map shows (nil: a continent, the world, or a dungeon's map)
function SM.MapZone()
	local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
	local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
	if not c or not z or c < 1 or z < 1 then return nil end
	local name = select(z, GetMapZones(c))
	-- (Dalaran is a zone whose map has floors, like a dungeon's: the first is the city)
	if floor > 0 and not (floor == 1 and name == "Dalaran") then return nil end
	return name
end

-- ------------------------------------------------------------------------------------------------
-- the world map: an icon at each node of the zone shown. The icons are pictures on one sheet over the map (they
-- do not get in the way of clicks); the one under the mouse is named.
-- ------------------------------------------------------------------------------------------------
local sheet, pins, used = nil, {}, 0

-- what stands over the map without lying on it (buttons, the zone's name, a key) is put on this frame: it covers the map's window,
-- and stays as it is when the map in it is seen closer (Zoom.lua)
local overlay
function SM.OverSync(window, scale)
	local ground = WorldMapDetailFrame
	if not overlay then return end
	overlay:SetScale(scale or ground:GetScale() or 1)
	overlay:ClearAllPoints()
	overlay:SetAllPoints(window or ground)
	overlay:SetFrameLevel((rawget(_G, "WorldMapButton") or ground):GetFrameLevel())
end
function SM.Over()
	if not overlay then
		overlay = CreateFrame("Frame", "ShaggyMapsOver", WorldMapFrame)
		SM.OverSync()
	end
	return overlay
end
-- (Zoom.lua says it, once it is there)
function SM.Zoom() return 1 end
function SM.PinScale() return 1 end

local function Sheet()
	if sheet then return sheet end
	local map = WorldMapDetailFrame
	sheet = CreateFrame("Frame", "ShaggyMapsSheet", rawget(_G, "WorldMapButton") or map)
	sheet.shaggyPin = true
	sheet:SetAllPoints(map)
	sheet:SetFrameLevel((rawget(_G, "WorldMapButton") or map):GetFrameLevel() + 3)
	local wait, shownFor = 0, nil
	sheet:SetScript("OnUpdate", function(self, e)
		wait = wait + e
		if wait < 0.1 then return end
		wait = 0
		local hit
		if used > 0 and self:IsMouseOver() and SM.Over():IsMouseOver() then
			local x, y = GetCursorPosition()
			local s = self:GetEffectiveScale()
			x, y = x / s - self:GetLeft(), self:GetTop() - y / s
			local reach = ((12 * SM.Size("node") / 2 + 1) * SM.PinScale()) ^ 2
			local best = reach
			for i = 1, used do
				local p = pins[i]
				local d = (p.x - x) ^ 2 + (p.y - y) ^ 2
				if d < best then best, hit = d, p end
			end
		end
		if hit ~= shownFor then
			shownFor = hit
			if hit then
				SM.Tip():SetOwner(self, "ANCHOR_CURSOR")
				local name, need = SM.Label(hit.kind, SM.MapZone())
				SM.Tip():SetText(name)
				if need then SM.Tip():AddLine(need) end
				SM.Tip():Show()
			elseif SM.Tip():IsOwned(self) then SM.Tip():Hide()
			end
		end
	end)
	return sheet
end

function SM.WorldPins()
	if not rawget(_G, "WorldMapDetailFrame") then return 0 end
	local db = SM.DB()
	local n = 0
	local zone = db.world and WorldMapDetailFrame:IsVisible() and SM.MapZone()
	local list = zone and D.nodes[zone]
	if list then
		local f = Sheet()
		local w, h = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
		local size = 12 * SM.Size("node") * SM.PinScale()
		for kind, places in pairs(list) do
			if SM.Shown(kind, zone) then
				local icon = SM.Icon(kind)
				for _, place in ipairs(places) do
					n = n + 1
					local p = pins[n]
					if not p then
						p = f:CreateTexture(nil, "OVERLAY")
						p:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						pins[n] = p
					end
					p.kind = kind
					p.x, p.y = floor(place / 1001) / 1000 * w, (place % 1001) / 1000 * h
					p:SetTexture(icon)
					p:SetWidth(size) p:SetHeight(size)
					p:ClearAllPoints()
					p:SetPoint("CENTER", f, "TOPLEFT", p.x, -p.y)
					p:Show()
				end
			end
		end
	end
	for i = n + 1, used do pins[i]:Hide() end
	used = n
	return n
end

-- ------------------------------------------------------------------------------------------------
-- the minimap: the nodes near you
-- ------------------------------------------------------------------------------------------------
-- how many yards across the minimap shows, at each step of its zoom
local ACROSS = { [true] = { 300, 240, 180, 120, 80, 50 }, [false] = { 466.67, 400, 333.33, 266.67, 200, 133.33 } }
local mini, miniUsed, indoors = {}, 0, false
local near, nearZone, nearAt = {}, nil, nil

local function Indoors()
	-- (the game keeps one zoom for indoors and one for outdoors: which of the two follows the minimap tells which it is)
	local zoom = Minimap:GetZoom()
	if GetCVar("minimapZoom") == GetCVar("minimapInsideZoom") then
		Minimap:SetZoom(zoom < 2 and zoom + 1 or zoom - 1)
	end
	indoors = tonumber(GetCVar("minimapZoom")) ~= Minimap:GetZoom()
	Minimap:SetZoom(zoom)
end

-- how many yards across the minimap shows now
function SM.Across() return ACROSS[indoors][Minimap:GetZoom() + 1] or 466.67 end

-- The pins on the minimap move in every frame. Which are near enough is looked up only a few times a second (by those who
-- own them: nodes, quests, people); in between, the ones shown are moved along here. A pin says where it is on the
-- zone's map: p.mx, p.my (0 to 1)
local movers, turns, turnsAt = {}, false, -10
function SM.Moves(name, list, n) movers[name] = movers[name] or {} movers[name][1], movers[name][2], movers[name][3] = list, n, GetCurrentMapAreaID and GetCurrentMapAreaID() or 0 end
local lastX, lastY, lastTurn, lastZoom
function SM.MoveMini()
	local px, py = GetPlayerMapPosition("player")
	if px == 0 and py == 0 then return end
	local info = D.zones[GetRealZoneText() or ""]
	if not info then return end
	local now = GetTime()
	if now - turnsAt > 1 then turnsAt, turns = now, GetCVar("rotateMinimap") == "1" end
	local face, across = turns and GetPlayerFacing() or 0, SM.Across()
	if px == lastX and py == lastY and face == lastTurn and across == lastZoom then return end
	lastX, lastY, lastTurn, lastZoom = px, py, face, across
	local area = GetCurrentMapAreaID and GetCurrentMapAreaID() or 0
	local radius, half, w, h = across / 2, Minimap:GetWidth() / 2, info[4], info[5]
	local c, s, reach = cos(face), sin(face), (across / 2 * 0.94) ^ 2
	for _, m in pairs(movers) do
		-- (an open map turned to another zone: then the places read off it are not of this one)
		if m[3] == area then
			for i = 1, m[2] do
				local p = m[1][i]
				local east, north = (p.mx - px) * w, (py - p.my) * h
				if east * east + north * north < reach then
					p:SetPoint("CENTER", Minimap, "CENTER", (east * c + north * s) / radius * half, (north * c - east * s) / radius * half)
					if p.gone then p.gone = nil p:Show() end
				elseif not p.gone then p.gone = true p:Hide() end
			end
		end
	end
end

-- Has anything moved since `who` last asked: you, the zone, the zoom, the way you face on a turning minimap? (After two
-- seconds the answer is yes in any case.) The pins need no new look while you stand still.
local stood = {}
function SM.Moved(who)
	local w = stood[who]
	if not w then w = { at = -10 } stood[who] = w end
	local px, py = GetPlayerMapPosition("player")
	local area, across = GetCurrentMapAreaID and GetCurrentMapAreaID() or 0, SM.Across()
	local face, now = turns and GetPlayerFacing() or 0, GetTime()
	if px == w.x and py == w.y and area == w.area and across == w.across and face == w.face and now - w.at < 2 then return false end
	w.x, w.y, w.area, w.across, w.face, w.at = px, py, area, across, face, now
	return true
end

local function MiniPin(n)
	local p = mini[n]
	if not p then
		p = CreateFrame("Frame", nil, Minimap)
		p:SetFrameLevel(Minimap:GetFrameLevel() + 2)
		p.tex = p:CreateTexture(nil, "OVERLAY")
		p.tex:SetAllPoints()
		p.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		p:EnableMouse(true)
		p:SetScript("OnEnter", function(self)
			SM.Tip():SetOwner(self, "ANCHOR_LEFT")
			local name, need = SM.Label(self.kind, GetRealZoneText and GetRealZoneText())
			SM.Tip():SetText(name)
			if need then SM.Tip():AddLine(need) end
			SM.Tip():Show()
		end)
		p:SetScript("OnLeave", function() SM.Tip():Hide() end)
		mini[n] = p
	end
	return p
end

function SM.MiniPins(force)
	local db = SM.DB()
	local n = 0
	local zone = GetRealZoneText and GetRealZoneText()
	local info, list = D.zones[zone or ""], D.nodes[zone or ""]
	-- (where you are is read off the map: only while the map is on the zone you are in)
	if db.mini and info and list and SM.MapZone() == zone then
		local px, py = GetPlayerMapPosition("player")
		if px and (px > 0 or py > 0) then
			local across = SM.Across()
			local radius = across / 2
			local w, h = info[4], info[5]
			-- the nodes within reach of the minimap at its widest: looked up again only after you have gone some way
			if force or nearZone ~= zone or not nearAt or ((px - nearAt[1]) * w) ^ 2 + ((py - nearAt[2]) * h) ^ 2 > 60 * 60 then
				near, nearZone, nearAt = {}, zone, { px, py }
				local reach = (233.4 + 60) ^ 2
				for kind, places in pairs(list) do
					if SM.Shown(kind, zone) then
						for _, place in ipairs(places) do
							local x, y = floor(place / 1001) / 1000, (place % 1001) / 1000
							if ((x - px) * w) ^ 2 + ((y - py) * h) ^ 2 <= reach then near[#near + 1] = { kind, x, y } end
						end
					end
				end
			end
			local turn = GetCVar("rotateMinimap") == "1" and GetPlayerFacing and GetPlayerFacing() or nil
			local c, s = turn and cos(turn) or 1, turn and sin(turn) or 0
			local half = Minimap:GetWidth() / 2
			local size = 12 * SM.Size("node")
			for _, node in ipairs(near) do
				local east, north = (node[2] - px) * w, -(node[3] - py) * h
				if turn then east, north = east * c + north * s, -east * s + north * c end
				if east * east + north * north < (radius * 0.94) ^ 2 then
					n = n + 1
					local p = MiniPin(n)
					p.kind = node[1]
					p.tex:SetTexture(SM.Icon(node[1]))
					p:SetWidth(size) p:SetHeight(size)
					p:ClearAllPoints()
					p:SetPoint("CENTER", Minimap, "CENTER", east / radius * half, north / radius * half)
					p.mx, p.my, p.gone = node[2], node[3], nil
					p:Show()
				end
			end
		end
	end
	for i = n + 1, miniUsed do mini[i]:Hide() end
	miniUsed = n
	SM.Moves("nodes", mini, n)
	return n
end

-- ------------------------------------------------------------------------------------------------
-- the world map as a window. The game's large map takes the whole screen for itself: it hides everything else,
-- takes every key, and cannot be moved. Here the map (large or small) is a window like any other: the rest of the
-- screen stays, you can walk with it open, drag it by its title, and pull its bottom right corner to make it
-- larger or smaller (right-click the corner: its own size). The large and the small map each keep their own place
-- and size.
-- ------------------------------------------------------------------------------------------------
local grip, mover

local function Mode()
	local set = rawget(_G, "WORLDMAP_SETTINGS")
	return (set and set.size == rawget(_G, "WORLDMAP_WINDOWED_SIZE")) and "small" or "big"
end

local function WindowDB()
	local db = SM.DB()
	if type(db.mapScales) ~= "table" then db.mapScales = { big = db.mapScale or 1, small = 1 } end
	if type(db.mapPos) ~= "table" then db.mapPos = {} end
	return db
end

local later          -- the map could not be touched: once more after the fight
function SM.MapWindow()
	local map = rawget(_G, "WorldMapFrame")
	if not map then return end
	if InCombatLockdown() and map:IsProtected() then later = true return end
	later = nil
	local db, mode = WindowDB(), Mode()
	-- (not one of the game's panels any more: those are placed by the game, and the large one hides the rest)
	if map:GetAttribute("UIPanelLayout-enabled") ~= false then
		map:SetAttribute("UIPanelLayout-defined", true)
		map:SetAttribute("UIPanelLayout-enabled", false)
	end
	map:EnableKeyboard(false)
	map:EnableMouse(false)
	local scale = max(0.4, min(1.6, db.mapScales[mode] or 1))
	if math.abs(map:GetScale() - scale) > 0.001 then
		map:SetScale(scale)
		-- (the game works out where quest areas are under the mouse once, for the size it had)
		local blobs = rawget(_G, "WorldMapBlobFrame")
		if blobs then blobs.xRatio = nil end
	end
	local guide = rawget(_G, "WorldMapPositioningGuide")
	map:ClearAllPoints()
	if mode == "big" then
		local w, h = guide and guide:GetWidth() or 0, guide and guide:GetHeight() or 0
		map:SetWidth(w > 100 and w or 1024)
		map:SetHeight(h > 100 and h or 768)
	end
	local es = map:GetEffectiveScale()
	local pos = db.mapPos[mode]
	if pos then
		map:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos[1] / es, pos[2] / es)
	elseif mode == "big" then
		map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 222 / es, -38 / es)
	else
		map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 222 / es, -64 / es)
	end
	-- the title to drag by and the corner to pull: on the large map at the edges of its window; on the small map
	-- the window is narrower than its frame, so they go by the picture of the map (the title is above it, the
	-- window's corner just beyond its bottom right)
	local picture = rawget(_G, "WorldMapDetailFrame") and SM.Over()
	if mover and grip then
		mover:ClearAllPoints()
		grip:ClearAllPoints()
		if mode == "small" and picture then
			mover:SetPoint("BOTTOMLEFT", picture, "TOPLEFT", 0, 2)
			mover:SetPoint("BOTTOMRIGHT", picture, "TOPRIGHT", -50, 2)
			grip:SetWidth(16) grip:SetHeight(16)
			grip:SetPoint("BOTTOMRIGHT", picture, "BOTTOMRIGHT", 8, -30)
		else
			local box = guide or map
			mover:SetPoint("TOPLEFT", box, "TOPLEFT", 4, 0)
			mover:SetPoint("TOPRIGHT", box, "TOPRIGHT", -64, 0)
			grip:SetWidth(20) grip:SetHeight(20)
			grip:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 2)
		end
	end
end
SM.MapScale = SM.MapWindow

local function Corner(map)
	local es = map:GetEffectiveScale()
	return (map:GetLeft() or 0) * es, (map:GetTop() or 0) * es
end

local function Window()
	local map = rawget(_G, "WorldMapFrame")
	if grip or not map then return end
	local box = rawget(_G, "WorldMapPositioningGuide") or map
	-- Escape closes it (it no longer takes the keys itself)
	local listed
	for _, n in ipairs(UISpecialFrames) do if n == "WorldMapFrame" then listed = true end end
	if not listed then tinsert(UISpecialFrames, "WorldMapFrame") end
	map:SetClampedToScreen(false)

	-- the title: drag the map by it
	mover = CreateFrame("Button", "ShaggyMapsMover", map)
	mover:SetPoint("TOPLEFT", box, "TOPLEFT", 4, 0)
	mover:SetPoint("TOPRIGHT", box, "TOPRIGHT", -64, 0)
	mover:SetHeight(24)
	mover:SetFrameStrata("FULLSCREEN_DIALOG")
	mover:RegisterForClicks("RightButtonUp")
	mover:SetScript("OnMouseDown", function(self, mouse)
		if mouse ~= "LeftButton" then return end
		map:SetMovable(true)
		map:StartMoving()
		self.moving = true
	end)
	local function Drop(self)
		if not self.moving then return end
		self.moving = nil
		map:StopMovingOrSizing()
		local x, y = Corner(map)
		WindowDB().mapPos[Mode()] = { x, y }
		SM.MapWindow()
	end
	mover:SetScript("OnMouseUp", Drop)
	mover:SetScript("OnHide", Drop)
	-- (a right-click on the small map's title is the game's own menu)
	mover:SetScript("OnClick", function(self)
		local theirs = rawget(_G, "WorldMapTitleButton")
		if theirs and theirs:IsShown() and rawget(_G, "WorldMapTitleButton_OnClick") then WorldMapTitleButton_OnClick(theirs, "RightButton") end
	end)
	mover:SetScript("OnEnter", function(self)
		local t = SM.Tip()
		t:SetOwner(self, "ANCHOR_BOTTOM")
		t:SetText("Drag to move the map")
		t:Show()
	end)
	mover:SetScript("OnLeave", function() SM.Tip():Hide() end)

	-- the corner: pull it to make the map larger or smaller. The map's top left corner stays where it is.
	grip = CreateFrame("Button", "ShaggyMapsGrip", map)
	grip:SetWidth(20) grip:SetHeight(20)
	grip:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 2)
	grip:SetFrameStrata("FULLSCREEN_DIALOG")
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip:RegisterForClicks("RightButtonUp")
	grip:SetScript("OnClick", function()
		WindowDB().mapScales[Mode()] = 1
		SM.MapWindow()
		SM.Refresh()
	end)
	grip:SetScript("OnMouseDown", function(self, mouse)
		if mouse ~= "LeftButton" then return end
		local db, mode = WindowDB(), Mode()
		local left, top = Corner(map)
		db.mapPos[mode] = { left, top }
		local function Far()
			local x, y = GetCursorPosition()
			return max(1, sqrt((x - left) ^ 2 + (y - top) ^ 2))
		end
		local from, was = Far(), db.mapScales[mode] or 1
		self.pulling = true
		self:SetScript("OnUpdate", function()
			-- the corner follows the mouse exactly, at any size in between. (With "smooth" off it is as it was:
			-- in steps of one part in a hundred.)
			local scale = max(0.4, min(1.6, was * Far() / from))
			if db.mapSmooth == false then scale = floor(max(0.5, min(1.3, scale)) * 100 + 0.5) / 100 end
			if scale ~= db.mapScales[mode] then
				db.mapScales[mode] = scale
				SM.MapWindow()
			end
		end)
	end)
	local function Release(self)
		self:SetScript("OnUpdate", nil)
		if self.pulling then self.pulling = nil SM.Refresh() end
	end
	grip:SetScript("OnMouseUp", Release)
	grip:SetScript("OnHide", Release)
	grip:SetScript("OnEnter", function(self)
		local t = SM.Tip()
		t:SetOwner(self, "ANCHOR_LEFT")
		t:SetText("Size of the map")
		t:AddLine(("Drag to make the map larger or smaller (now %d%%).\nRight-click: its own size."):format((WindowDB().mapScales[Mode()] or 1) * 100 + 0.5), 1, 1, 1)
		t:Show()
	end)
	grip:SetScript("OnLeave", function() SM.Tip():Hide() end)
end

-- In a fight the game lets no addon move, size or close a frame that has a protected one on it, and the map has one: the
-- blue areas of the quests. So those are taken off the map when a fight begins (the last moment it is allowed), and put
-- back after it. The map can then be opened, moved and closed (Escape too) in a fight; only the blue areas are missing.
local off
local function Quiet() end
local function AreasOff()
	local areas = rawget(_G, "WorldMapBlobFrame")
	if off or not areas or InCombatLockdown() then return end
	off = { level = areas:GetFrameLevel(), shown = areas:IsShown() }
	areas:SetParent(nil)
	areas:ClearAllPoints()
	-- (somewhere, out of sight: the game reckons with its middle)
	areas:SetPoint("TOP", UIParent, "BOTTOM")
	areas:Hide()
	-- what the game wants done with them meanwhile is remembered
	areas.Show = function() off.shown = true end
	areas.Hide = function() off.shown = false end
	areas.SetScale = function(_, scale) off.scale = scale end
	areas.SetFrameLevel = Quiet
end
local function AreasOn()
	local areas = rawget(_G, "WorldMapBlobFrame")
	if not off or InCombatLockdown() or SM.Zoom() > 1 then return end
	local was = off
	off = nil
	areas.Show, areas.Hide, areas.SetScale, areas.SetFrameLevel = nil, nil, nil, nil
	areas:SetParent(WorldMapFrame)
	areas:ClearAllPoints()
	areas:SetPoint("TOPLEFT", WorldMapDetailFrame, "TOPLEFT")
	areas:SetFrameLevel(was.level)
	if was.scale then areas:SetScale(was.scale) end
	areas.xRatio = nil
	if was.shown then
		areas:Show()
		local set = rawget(_G, "WORLDMAP_SETTINGS")
		if set and set.selectedQuest and not set.selectedQuest.completed and set.selectedQuestId then areas:DrawQuestBlob(set.selectedQuestId, true) end
	else areas:Hide() end
end
function SM.Areas(on) if on then AreasOn() else AreasOff() end end
local fight = CreateFrame("Frame")
fight:RegisterEvent("PLAYER_REGEN_DISABLED")
fight:RegisterEvent("PLAYER_REGEN_ENABLED")
fight:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then AreasOff() return end
	AreasOn()
	if later then SM.MapWindow() end
end)

-- the black the game puts behind the large map, from one side of the screen to the other
function SM.Blackout()
	-- (the rest of the screen stays in sight now, so the black always goes)
	local black = rawget(_G, "BlackoutWorld")
	if black then black:Hide() end
end

-- ------------------------------------------------------------------------------------------------
-- The minimap's tracking menu: the game's own list is put away and one that looks the same stands in for it, in which
-- any number can be ticked. The game itself tracks one thing at a time, so:
--   what ShaggyMaps marks itself (repairs, innkeepers, flight masters, trainers, auctioneers, bankers, mailboxes) is
--     ticked here as often as you like: its own marks on the minimap, the ticks of the settings window;
--   what only the game can find (Find Minerals and the like, food, ammunition, reagents, battlemasters, low level
--     quests) shares the game's one place: ticking one takes the tick off the other of these.
-- "None" takes them all off. Under the game's list: the marks ShaggyMaps has that the game has no line for.
-- (which of ShaggyMaps' marks a line of the game's list is, by the name of its picture)
-- ------------------------------------------------------------------------------------------------
local OURS = { repair = "V", innkeeper = "I", flightmaster = "F", class = "C", profession = "P", auctioneer = "A", banker = "B", mailbox = "M" }
local FIRST = { F = "all", C = "mine", P = "mine" }
local function TrackMenu()
	local drop = rawget(_G, "MiniMapTrackingDropDown")
	if not drop or drop.shaggyMaps or type(drop.initialize) ~= "function" or not GetNumTrackingTypes then return end
	drop.shaggyMaps = true
	drop.initialize = function()
		if (UIDROPDOWNMENU_MENU_LEVEL or 1) ~= 1 then return end
		local db = SM.DB()
		local p = db.people
		local function Again()
			SM.Refresh()
			if SM.S then SM.S.Again() end
		end
		-- is one of ShaggyMaps' kinds of people on the minimap; and switching it
		local function On(k) return p.mini and p[k] and p[k] ~= "off" and true or false end
		local function Flip(k)
			local on = On(k)
			if not on and not p.mini then p.mini = true end
			if FIRST[k] then p[k] = on and "off" or (p[k] ~= "off" and p[k] or FIRST[k]) else p[k] = not on end
			Again()
		end
		local function Add(text, icon, checked, click, stay, coords)
			local info = UIDropDownMenu_CreateInfo()
			info.text, info.icon, info.checked = text, icon, checked and 1 or nil
			if coords then info.tCoordLeft, info.tCoordRight, info.tCoordTop, info.tCoordBottom = 0.0625, 0.9, 0.0625, 0.9 end
			info.keepShownOnClick = stay and 1 or nil
			info.func = click
			UIDropDownMenu_AddButton(info)
		end
		local any = false
		for id = 1, GetNumTrackingTypes() do
			local name, texture, active, category = GetTrackingInfo(id)
			if active then any = true end
			local k = SM.S and type(texture) == "string" and OURS[(texture:match("([^\\]+)$") or ""):lower()]
			if k then
				if On(k) then any = true end
				Add(name, texture, On(k), function() Flip(k) end, true)
			else
				-- (the game's one place: on, or off again; the menu closes, as the others of these lose their tick)
				Add(name, texture, active, function() SetTracking(not active and id or nil) end, false, category == "spell")
			end
		end
		Add(NONE or "None", nil, not any, function()
			SetTracking(nil)
			if SM.S then
				for _, k in pairs(OURS) do if FIRST[k] then p[k] = "off" else p[k] = false end end
				Again()
			end
		end)
		-- what the game has no line for
		local head = UIDropDownMenu_CreateInfo()
		head.text, head.isTitle, head.notCheckable = "ShaggyMaps", 1, 1
		UIDropDownMenu_AddButton(head)
		for _, l in ipairs(SM.LETTERS) do
			Add(SM.LETTER_NAME[l], nil, db.mini and db.show[l] ~= "off", function()
				local on = db.mini and db.show[l] ~= "off"
				if not on then db.mini = true end
				db.show[l] = on and "off" or "on"
				Again()
			end, true)
		end
		if SM.S then
			for _, place in ipairs(SM.S.PLACES) do
				local k, mine = place[1], false
				for _, o in pairs(OURS) do if o == k then mine = true end end
				if not mine then Add(place[2], nil, On(k), function() Flip(k) end, true) end
			end
		end
	end
end

-- everything drawn again (a setting changed)
function SM.Refresh()
	SM.WorldPins()
	SM.MiniPins(true)
	if SM.ZoneRefresh then SM.ZoneRefresh() end
	if SM.Q then SM.Q.WorldPins() SM.Q.MiniPins() end
	if SM.Arrow then SM.Arrow.Stars() end
	if SM.S then SM.S.Again() end
	if SM.RarePins then SM.RarePins() end
	SM.Blackout()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("SKILL_LINES_CHANGED")
ev:RegisterEvent("WORLD_MAP_UPDATE")
ev:RegisterEvent("MINIMAP_UPDATE_ZOOM")
ev:SetScript("OnEvent", function(self, event)
	if event == "WORLD_MAP_UPDATE" then
		SM.WorldPins()
		if SM.ZoneRefresh then SM.ZoneRefresh() end
		return
	end
	if event == "MINIMAP_UPDATE_ZOOM" then Indoors() SM.MiniPins() return end
	if event == "SKILL_LINES_CHANGED" or event == "PLAYER_LOGIN" then ReadSkills() end
	if event == "PLAYER_LOGIN" then
		pcall(TrackMenu)
		Indoors()
		if rawget(_G, "WorldMapFrame") then
			WorldMapFrame:HookScript("OnShow", function() SM.OverSync() SM.MapScale() SM.Refresh() SM.Blackout() end)
			if rawget(_G, "WorldMap_ToggleSizeUp") then hooksecurefunc("WorldMap_ToggleSizeUp", function() SM.MapScale() SM.Blackout() end) end
			if rawget(_G, "WorldMap_ToggleSizeDown") then hooksecurefunc("WorldMap_ToggleSizeDown", function() SM.MapScale() end) end
			if rawget(_G, "WorldMapFrame_SetMiniMode") then hooksecurefunc("WorldMapFrame_SetMiniMode", function() SM.MapScale() end) end
			Window()
			SM.MapScale()
			-- (closed, the map goes back to where you are, so that the minimap knows your place)
			WorldMapFrame:HookScript("OnHide", function() SetMapToCurrentZone() end)
		end
	end
	if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
		if not (rawget(_G, "WorldMapFrame") and WorldMapFrame:IsShown()) then SetMapToCurrentZone() end
	end
	SM.Refresh()
end)
local wait = 0
ev:SetScript("OnUpdate", function(self, e)
	SM.MoveMini()
	wait = wait + e
	if wait < 0.2 then return end
	wait = 0
	if SM.Moved("nodes") then SM.MiniPins() end
end)

-- ------------------------------------------------------------------------------------------------
-- commands
-- ------------------------------------------------------------------------------------------------
function ShaggyMaps_Toggle() if SM.ToggleOptions then SM.ToggleOptions() end end

local function FindKind(text)
	text = text:lower()
	for _, k in ipairs(D.kinds) do if k[NAME]:lower() == text then return k[NAME] end end
end

SLASH_SHAGGYMAPS1, SLASH_SHAGGYMAPS2 = "/smaps", "/shaggymaps"
SlashCmdList["SHAGGYMAPS"] = function(msg)
	msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = msg:match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	local db = SM.DB()
	if cmd == "" or cmd == "options" or cmd == "config" then ShaggyMaps_Toggle()
	elseif cmd == "dungeons" then if SM.ToggleDungeons then SM.ToggleDungeons() end
	elseif cmd == "quests" then if SM.ToggleFinder then SM.ToggleFinder() end
	elseif cmd == "rares" and SM.RareCommand then SM.RareCommand("list")
	elseif cmd == "rare" and SM.RareCommand then SM.RareCommand(rest)
	elseif cmd == "bark" then
		db.bark = not db.bark
		SM.Print("the quest barker is " .. (db.bark and "on." or "off."))
	elseif cmd == "hide" or cmd == "show" then
		local name = FindKind(rest)
		if not name then SM.Print(("no node is called \"%s\" (its full name, as the tooltip has it)."):format(rest)) return end
		db.hide[name:lower()] = (cmd == "hide") and true or nil
		SM.Print(cmd == "hide" and (name .. " is no longer shown.") or (name .. " is shown again."))
		SM.Refresh()
	elseif cmd == "hidden" then
		local n = 0
		for name in pairs(db.hide) do n = n + 1 DEFAULT_CHAT_FRAME:AddMessage("   " .. name) end
		if n == 0 then SM.Print("no node is hidden by name.") end
	elseif not (SM.S and SM.S.Find(cmd .. (rest ~= "" and " " .. rest or ""))) then
		SM.Print("/smaps (settings)  |  quests  |  bark  |  flight  |  trainer  |  <a profession>  |  mailbox  |  repair  |  inn  |  bank  |  auction  |  stable  |  healer  |  dungeons  |  rares  |  rare (more about rares)  |  hide <node>  |  show <node>  |  hidden")
	end
end
