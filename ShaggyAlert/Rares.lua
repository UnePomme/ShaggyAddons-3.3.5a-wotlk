--[[
	ShaggyAlert: rare creatures. A sound, its name on the screen and a button that targets it, the moment a rare
	of the zone you are in is near.
	How one is found:
	  the game's memory   the game remembers every creature it has been told about; a rare that was not in that
	                      memory and now is, is near (this finds it before you can see it, but only the first
	                      time: after that the game goes on remembering it)
	  its name plate      a name plate with a rare's name on it
	  your mouse, target  what is under the mouse or targeted is a rare (any rare, on the list or not) and alive
	The list (RareData.lua) is the server's own: each rare of the open world and where it is found. Those places
	are also marked on the zone's map (a small skull; the mouse over it names the rare).
	/salert rares lists the rares of this zone; /salert rare ... for the rest (see the end of this file).
]]
local SA = ShaggyAlert
local floor, max, min = math.floor, math.max, math.min

local NAME, LEVEL, ELITE, FIRST = 1, 2, 3, 4
local AGAIN = 300                        -- seconds before the same rare sounds again
local ACHIEVEMENTS = { 1312, 2257 }      -- Bloody Rare, Frostbitten: the rares still to kill for them

local data = SA.rareData or {}
local byName = {}                        -- name in lower case -> creature
for id, r in pairs(data) do byName[r[NAME]:lower()] = id end
local here, hereName = {}, {}            -- the rares of this zone: creature -> true, name in lower case -> creature
local cached = {}                        -- creature -> true: the game remembered it already (cannot be found that way)
local told = {}                          -- name in lower case -> when it last sounded
local need = {}                          -- creature -> true (still to kill for an achievement) or false (done)
local button, pending, tip

local function DB()
	local db = SA.DB()
	if db.rare == nil then db.rare = true end
	if db.rareMap == nil then db.rareMap = true end
	if db.rareMark == nil then db.rareMark = true end
	if db.rareNeeded == nil then db.rareNeeded = true end
	if type(db.rareIgnore) ~= "table" then db.rareIgnore = {} end
	if type(db.rareOwn) ~= "table" then db.rareOwn = {} end
	return db
end
SA.RareDB = DB

-- ------------------------------------------------------------------------------------------------
-- what there is to find here
-- ------------------------------------------------------------------------------------------------
local function InMemory(id)
	if not tip then
		tip = CreateFrame("GameTooltip", "ShaggyAlertRareTip", nil, "GameTooltipTemplate")
		tip:SetOwner(WorldFrame, "ANCHOR_NONE")
	end
	tip:ClearLines()
	if not tip:IsOwned(WorldFrame) then tip:SetOwner(WorldFrame, "ANCHOR_NONE") end
	local ok = pcall(tip.SetHyperlink, tip, ("unit:0xF5300%05X000000"):format(id))
	return ok and (tip:NumLines() or 0) > 0
end

local function ReadNeed()
	if not GetAchievementNumCriteria then return end
	for _, a in ipairs(ACHIEVEMENTS) do
		local ok, n = pcall(GetAchievementNumCriteria, a)
		for i = 1, (ok and n) or 0 do
			local _, _, done, _, _, _, _, id = GetAchievementCriteriaInfo(a, i)
			if id and id > 0 then need[id] = not done end
		end
	end
end

local function ZoneOf(r, zone)
	for k = FIRST, #r do if r[k][1] == zone then return r[k] end end
end

local function NewZone()
	local zone = GetRealZoneText and GetRealZoneText() or ""
	here, hereName = {}, {}
	for id, r in pairs(data) do
		if ZoneOf(r, zone) then
			here[id] = true
			hereName[r[NAME]:lower()] = id
			if InMemory(id) then cached[id] = true end
		end
	end
	for name in pairs(DB().rareOwn) do hereName[name] = hereName[name] or 0 end
	ReadNeed()
end

-- ------------------------------------------------------------------------------------------------
-- the button: the rare's name and look; a click targets it
-- ------------------------------------------------------------------------------------------------
local function Place()
	local p = DB().rarePos
	button:ClearAllPoints()
	if p then button:SetPoint(p[1], UIParent, p[1], p[2], p[3]) else button:SetPoint("CENTER", UIParent, "CENTER", 12, -191) end
end

local function CloseButton()
	if not button then return end
	pending = nil
	if InCombatLockdown() then button.closeLater = true SA.Print("the button goes when combat ends.") return end
	button:Hide()
end

local function Create()
	if button then return end
	button = CreateFrame("Button", "ShaggyAlertRareButton", UIParent, "SecureActionButtonTemplate")
	button:SetWidth(250) button:SetHeight(70)
	button:SetFrameStrata("HIGH")
	button:SetClampedToScreen(true)
	button:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	button:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	button:RegisterForClicks("LeftButtonUp")
	button:SetAttribute("type1", "macro")
	button:SetMovable(true)
	button:RegisterForDrag("LeftButton")
	button:SetScript("OnDragStart", function(self) if not InCombatLockdown() then self:StartMoving() end end)
	button:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, _, x, y = self:GetPoint()
		DB().rarePos = { point, floor(x + 0.5), floor(y + 0.5) }
	end)
	button.model = CreateFrame("PlayerModel", nil, button)
	button.model:SetWidth(58) button.model:SetHeight(58)
	button.model:SetPoint("LEFT", 6, 0)
	button.name = button:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	button.name.skinSize = 16
	button.name:SetPoint("TOPLEFT", 70, -9)
	button.name:SetPoint("RIGHT", -24, 0)
	button.name:SetJustifyH("LEFT")
	button.name:SetHeight(18)
	button.info = button:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	button.info.skinSize = 13
	button.info:SetPoint("TOPLEFT", 70, -28)
	button.info:SetJustifyH("LEFT")
	button.hint = button:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	button.hint.skinSize = 12
	button.hint:SetPoint("BOTTOMLEFT", 70, 9)
	button.hint:SetText("Click to target it")
	local hi = button:CreateTexture(nil, "HIGHLIGHT")
	hi:SetPoint("TOPLEFT", 4, -4) hi:SetPoint("BOTTOMRIGHT", -4, 4)
	hi:SetTexture(1, 1, 1, 0.08)
	local x = CreateFrame("Button", nil, button, "UIPanelCloseButton")
	x:SetWidth(24) x:SetHeight(24)
	x:SetPoint("TOPRIGHT", 1, 1)
	x:SetScript("OnClick", CloseButton)
	-- "Never": no alert for this one again
	local never = CreateFrame("Button", nil, button)
	never:SetWidth(40) never:SetHeight(14)
	never:SetPoint("BOTTOMRIGHT", -8, 8)
	never.text = never:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	never.text.skinSize = 12
	never.text:SetPoint("RIGHT")
	never.text:SetText("Never")
	never:SetScript("OnEnter", function(self)
		self.text:SetTextColor(1, 0.82, 0)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText("Never")
		GameTooltip:AddLine("No alert for this rare again. /salert rare allow <name> brings it back.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	never:SetScript("OnLeave", function(self) self.text:SetTextColor(0.5, 0.5, 0.5) GameTooltip:Hide() end)
	never:SetScript("OnClick", function()
		if not button.rare then return end
		DB().rareIgnore[button.rare:lower()] = true
		SA.Print(("no more alerts for %s (/salert rare allow %s brings them back)."):format(button.rare, button.rare))
		CloseButton()
		if SA.RarePins then SA.RarePins() end
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, button) end
	Place()
	button:Hide()
end

local function ShowButton(id, name)
	if not button then Create() end
	if InCombatLockdown() then pending = { id, name } return end
	pending = nil
	local r = id and data[id]
	button.rare = name
	button:SetAttribute("macrotext1", "/cleartarget\n/targetexact " .. name)
	button.name:SetText("|cffb0c4de" .. name .. "|r")
	button.info:SetText(r and (("Level %d%s"):format(r[LEVEL], r[ELITE] and " elite" or "") .. ((need[id] and "  |cff40ff40needed|r") or "")) or "Rare")
	button.model:ClearModel()
	if id and id > 0 then pcall(button.model.SetCreature, button.model, id) end
	button:Show()
end

-- ------------------------------------------------------------------------------------------------
-- found one
-- ------------------------------------------------------------------------------------------------
local HOW = { memory = "is near", plate = "is in sight", unit = "is here" }

function SA.RareFound(id, name, how, force)
	local db = DB()
	name = name or (id and data[id] and data[id][NAME])
	if not name then return false end
	local key = name:lower()
	if not force then
		if not db.enabled or not db.rare or db.rareIgnore[key] then return false end
		if db.rareNeeded and not (id and need[id]) then return false end
		local now = GetTime()
		if told[key] and now - told[key] < AGAIN then return false end
		told[key] = now
	end
	SA.Alert("rare", name, true)
	SA.Print(("|cffb0c4de%s|r %s%s."):format(name, HOW[how] or "is near", (id and need[id]) and " (needed for an achievement)" or ""))
	ShowButton(id, name)
	return true
end

local function Unit(unit)
	if not UnitExists(unit) or UnitIsDead(unit) or UnitIsPlayer(unit) then return end
	local name = UnitName(unit)
	if not name then return end
	local kind = UnitClassification(unit)
	local id = hereName[name:lower()]
	if kind == "rare" or kind == "rareelite" or id then
		local guid = UnitGUID(unit)
		local real = guid and tonumber(guid:sub(-12, -7), 16)
		SA.RareFound((real and data[real] and real) or (id and id > 0 and id) or byName[name:lower()], name, "unit")
	end
	-- targeted: a skull over it, so that it is not lost again
	if unit == "target" and button and button.rare == name and DB().rareMark and not GetRaidTargetIndex("target") then
		pcall(SetRaidTarget, "target", 8)
	end
end

local plates, seenKids = {}, 0
local function Plates()
	local n = WorldFrame:GetNumChildren()
	if n ~= seenKids then
		for i = seenKids + 1, n do
			local f = select(i, WorldFrame:GetChildren())
			if f and not f:GetName() and f.GetRegions then
				local first = f:GetRegions()
				if first and first.GetTexture and first:GetObjectType() == "Texture" then
					for k = 1, select("#", f:GetRegions()) do
						local reg = select(k, f:GetRegions())
						if reg:GetObjectType() == "FontString" then plates[f] = reg break end
					end
				end
			end
		end
		seenKids = n
	end
	for f, text in pairs(plates) do
		if f:IsShown() then
			local name = text:GetText()
			local id = name and hereName[name:lower()]
			if id then SA.RareFound(id > 0 and id or nil, name, "plate") end
		end
	end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("WORLD_MAP_UPDATE")
ev:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then Create()
	elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then NewZone()
	elseif event == "PLAYER_TARGET_CHANGED" then if DB().rare then Unit("target") end
	elseif event == "UPDATE_MOUSEOVER_UNIT" then if DB().rare then Unit("mouseover") end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if button and button.closeLater then button.closeLater = nil button:Hide() end
		if pending then ShowButton(pending[1], pending[2]) end
	elseif event == "WORLD_MAP_UPDATE" then if SA.RarePins then SA.RarePins() end
	end
end)
local wait = 0
ev:SetScript("OnUpdate", function(self, e)
	wait = wait + e
	if wait < 1 then return end
	wait = 0
	local db = DB()
	if not db.enabled or not db.rare then return end
	for id in pairs(here) do
		if not cached[id] and InMemory(id) then
			cached[id] = true
			SA.RareFound(id, nil, "memory")
		end
	end
	Plates()
end)

-- ------------------------------------------------------------------------------------------------
-- the map: where the rares of the zone shown are found
-- ------------------------------------------------------------------------------------------------
local pins = {}
-- (over the open world map the game's tooltip is not seen, and the map's own is hidden again at once by the map
-- itself: a tooltip of our own, which belongs to the map)
local mapTip
local function MapTip()
	local map = rawget(_G, "WorldMapFrame")
	if not (map and map:IsShown()) then return GameTooltip end
	if not mapTip then
		mapTip = CreateFrame("GameTooltip", "ShaggyAlertMapTip", map, "GameTooltipTemplate")
		mapTip:SetFrameStrata("TOOLTIP")
	end
	return mapTip
end
-- each rare of a zone has a colour of its own: its skulls on the map and its line in the key
local PALETTE = { { 1, 1, 1 }, { 1, 0.35, 0.3 }, { 0.35, 0.8, 1 }, { 0.45, 1, 0.4 }, { 1, 0.85, 0.2 }, { 0.9, 0.5, 1 }, { 1, 0.6, 0.2 },
	{ 0.5, 0.6, 1 }, { 0.3, 1, 0.8 }, { 1, 0.6, 0.75 }, { 0.75, 0.75, 0.4 }, { 0.7, 0.7, 0.7 } }
local SKULL = [[Interface\TargetingFrame\UI-TargetingFrame-Skull]]
local key, keyRows = nil, {}
local KEY_ROW = 20

local function PinTip(self)
	local t = MapTip()
	t:SetOwner(self, "ANCHOR_RIGHT")
	-- (every rare whose mark is under the mouse)
	for _, q in ipairs(pins) do
		if q:IsShown() and q:IsMouseOver() then
			local d = data[q.id]
			t:AddLine(d[NAME], q.color[1], q.color[2], q.color[3])
			t:AddLine(("Level %d%s%s"):format(d[LEVEL], d[ELITE] and " elite" or "",
				(need[q.id] and "  |cff40ff40needed for an achievement|r") or (need[q.id] == false and "  |cff999999killed|r") or ""), 1, 1, 1)
		end
	end
	t:Show()
end

-- the key: the rares of the zone shown, each with a tick (unticked: no skulls and no alert for that one)
local function KeyRow(n, parent)
	local row = keyRows[n]
	if row then return row end
	row = CreateFrame("Button", nil, key)
	row:SetHeight(KEY_ROW)
	row:SetPoint("TOPLEFT", 6, -6 - (n - 1) * KEY_ROW)
	row:SetPoint("RIGHT", -6, 0)
	row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	row.check:SetWidth(22) row.check:SetHeight(22)
	row.check:SetPoint("LEFT", 0, 0)
	row.skull = row:CreateTexture(nil, "ARTWORK")
	row.skull:SetWidth(16) row.skull:SetHeight(16)
	row.skull:SetPoint("LEFT", 24, 0)
	row.skull:SetTexture(SKULL)
	row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
	row.name:SetPoint("LEFT", 44, 0)
	row.name:SetJustifyH("LEFT")
	local hi = row:CreateTexture(nil, "HIGHLIGHT")
	hi:SetAllPoints()
	hi:SetTexture(1, 1, 1, 0.1)
	local function Set(on)
		if not row.id then return end
		DB().rareIgnore[data[row.id][NAME]:lower()] = (not on) and true or nil
		SA.RarePins()
		if SA.RareListPaint then SA.RareListPaint() end
	end
	row.check:SetScript("OnClick", function(self) Set(self:GetChecked() and true or false) end)
	row:SetScript("OnClick", function() if row.id then Set(DB().rareIgnore[data[row.id][NAME]:lower()] and true or false) end end)
	keyRows[n] = row
	return row
end

function SA.RarePins()
	local map = rawget(_G, "WorldMapDetailFrame")
	local parent = rawget(_G, "WorldMapButton") or map
	if not map or not parent then return end
	local used, listed = 0, 0
	local db = DB()
	local zone
	if db.rareMap and db.enabled and map:IsVisible() and not (GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() > 0) then
		local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
		zone = (c and z and c > 0 and z > 0) and (select(z, GetMapZones(c))) or nil
	end
	local rares = {}
	if zone then
		for id, r in pairs(data) do
			if ZoneOf(r, zone) and not (db.rareNeeded and not need[id]) then rares[#rares + 1] = id end
		end
		table.sort(rares, function(a, b)
			if data[a][LEVEL] ~= data[b][LEVEL] then return data[a][LEVEL] < data[b][LEVEL] end
			return data[a][NAME] < data[b][NAME]
		end)
	end
	local w, h = map:GetWidth(), map:GetHeight()
	if #rares > 0 and not key then
		key = CreateFrame("Frame", "ShaggyAlertRareKey", parent)
		key:SetBackdrop({ bgFile = [[Interface\Tooltips\UI-Tooltip-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		key:SetBackdropColor(0, 0, 0, 0.7)
		key:SetScale(0.8)
		key:SetPoint("BOTTOMLEFT", map, "BOTTOMLEFT", 10, 10)
		key:EnableMouse(true)
	end
	local wide = 0
	for n, id in ipairs(rares) do
		local r = data[id]
		local color = PALETTE[(n - 1) % #PALETTE + 1]
		local off = db.rareIgnore[r[NAME]:lower()]
		-- its line in the key
		listed = n
		local row = KeyRow(n, parent)
		row.id = id
		row.check:SetChecked(not off)
		row.skull:SetVertexColor(color[1], color[2], color[3], off and 0.35 or 1)
		row.name:SetText(("%s  |cff999999%d%s|r%s"):format(r[NAME], r[LEVEL], r[ELITE] and "+" or "", need[id] == false and "  |cff999999killed|r" or ""))
		row.name:SetTextColor(color[1], color[2], color[3], off and 0.5 or 1)
		wide = math.max(wide, row.name:GetStringWidth() or 0)
		row:Show()
		-- its skulls
		if not off then
			local spots = ZoneOf(r, zone)
			for k = 2, #spots, 2 do
				used = used + 1
				local p = pins[used]
				if not p then
					p = CreateFrame("Frame", nil, parent)
					p:SetWidth(16) p:SetHeight(16)
					p:EnableMouse(true)
					p.tex = p:CreateTexture(nil, "OVERLAY")
					p.tex:SetAllPoints()
					p.tex:SetTexture(SKULL)
					p:SetScript("OnEnter", PinTip)
					p:SetScript("OnLeave", function() MapTip():Hide() end)
					pins[used] = p
				end
				p.id, p.color = id, color
				p:SetFrameLevel(parent:GetFrameLevel() + 6)
				p:ClearAllPoints()
				p:SetPoint("CENTER", map, "TOPLEFT", spots[k] / 100 * w, -spots[k + 1] / 100 * h)
				p.tex:SetVertexColor(color[1], color[2], color[3], need[id] == false and 0.45 or 1)
				p:Show()
			end
		end
	end
	for k = used + 1, #pins do pins[k]:Hide() end
	for k = listed + 1, #keyRows do keyRows[k]:Hide() end
	if key then
		if listed > 0 then
			key:SetFrameLevel(parent:GetFrameLevel() + 8)
			key:SetWidth(44 + wide + 16)
			key:SetHeight(listed * KEY_ROW + 12)
			key:Show()
		else
			key:Hide()
		end
	end
	return used, listed
end

-- ------------------------------------------------------------------------------------------------
-- the list: every rare with a tick. Unticked, a rare sounds no alert and has no skull on the map.
-- ------------------------------------------------------------------------------------------------
local WHITE = [[Interface\Buttons\WHITE8X8]]
local LIST_ROWS, LIST_ROW_H = 18, 20
local list, listRows, shownList, listOffset, listBar = nil, {}, {}, 0, nil
local listHere, listText = false, ""

local function ListFill()
	local zone = GetRealZoneText and GetRealZoneText() or ""
	shownList = {}
	local want = listText:lower()
	for id, r in pairs(data) do
		local zones = {}
		for k = FIRST, #r do zones[#zones + 1] = r[k][1] end
		local where = table.concat(zones, ", ")
		if (not listHere or ZoneOf(r, zone)) and (want == "" or r[NAME]:lower():find(want, 1, true) or where:lower():find(want, 1, true)) then
			shownList[#shownList + 1] = { id = id, name = r[NAME], level = r[LEVEL], elite = r[ELITE], where = where }
		end
	end
	table.sort(shownList, function(a, b)
		if a.where ~= b.where then return a.where < b.where end
		if a.level ~= b.level then return a.level < b.level end
		return a.name < b.name
	end)
end

local function ListPaint()
	if not list or not list:IsShown() then return end
	local db = DB()
	local most = math.max(0, #shownList - LIST_ROWS)
	listOffset = math.max(0, math.min(listOffset, most))
	listBar.busy = true
	listBar:SetMinMaxValues(0, most)
	listBar:SetValue(listOffset)
	listBar.busy = nil
	if most > 0 then listBar:Show() else listBar:Hide() end
	local on = 0
	for _, e in ipairs(shownList) do if not db.rareIgnore[e.name:lower()] then on = on + 1 end end
	list.count:SetText(("%d of %d ticked"):format(on, #shownList))
	for k, row in ipairs(listRows) do
		local e = shownList[k + listOffset]
		row.entry = e
		if e then
			row.check:SetChecked(not db.rareIgnore[e.name:lower()])
			row.name:SetText(e.name)
			row.level:SetText(e.level .. (e.elite and "+" or ""))
			row.where:SetText(e.where)
			row:Show()
		else
			row:Hide()
		end
	end
end

local function ListCreate()
	if list then return end
	list = CreateFrame("Frame", "ShaggyAlertRareList", UIParent)
	list:SetWidth(470) list:SetHeight(LIST_ROWS * LIST_ROW_H + 124)
	list:SetPoint("CENTER", 0, 20)
	list:SetFrameStrata("HIGH")
	list:SetToplevel(true)
	list:SetClampedToScreen(true)
	list:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	list:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	list:EnableMouse(true)
	list:SetMovable(true)
	list:RegisterForDrag("LeftButton")
	list:SetScript("OnDragStart", list.StartMoving)
	list:SetScript("OnDragStop", list.StopMovingOrSizing)
	list:Hide()
	tinsert(UISpecialFrames, "ShaggyAlertRareList")
	local title = list:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("Rare creatures")
	local x = CreateFrame("Button", nil, list, "UIPanelCloseButton")
	x:SetPoint("TOPRIGHT", 0, 0)
	-- search, and "only this zone"
	local box = CreateFrame("EditBox", "ShaggyAlertRareSearch", list, "InputBoxTemplate")
	box:SetWidth(170) box:SetHeight(20)
	box:SetPoint("TOPLEFT", 22, -44)
	box:SetAutoFocus(false)
	box:SetScript("OnTextChanged", function(self) listText = self:GetText() or "" listOffset = 0 ListFill() ListPaint() end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Search")
		GameTooltip:AddLine("Part of a rare's name, or of a zone's.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	box:SetScript("OnLeave", function() GameTooltip:Hide() end)
	local here = CreateFrame("CheckButton", nil, list, "UICheckButtonTemplate")
	here:SetWidth(24) here:SetHeight(24)
	here:SetPoint("LEFT", box, "RIGHT", 12, 0)
	here.label = here:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	here.label.skinSize = 14
	here.label:SetPoint("LEFT", here, "RIGHT", 2, 0)
	here.label:SetText("Only this zone")
	here:SetScript("OnClick", function(self) listHere = self:GetChecked() and true or false listOffset = 0 ListFill() ListPaint() end)
	list.here = here
	-- the rows
	for k = 1, LIST_ROWS do
		local row = CreateFrame("Button", nil, list)
		row:SetHeight(LIST_ROW_H)
		row:SetPoint("TOPLEFT", 12, -72 - (k - 1) * LIST_ROW_H)
		row:SetPoint("RIGHT", -24, 0)
		row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
		row.check:SetWidth(20) row.check:SetHeight(20)
		row.check:SetPoint("LEFT", 0, 0)
		row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.name.skinSize = 14
		row.name:SetPoint("LEFT", 24, 0)
		row.name:SetWidth(190) row.name:SetHeight(LIST_ROW_H)
		row.name:SetJustifyH("LEFT")
		row.level = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		row.level.skinSize = 13
		row.level:SetPoint("LEFT", 216, 0)
		row.level:SetWidth(34)
		row.level:SetJustifyH("LEFT")
		row.where = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		row.where.skinSize = 13
		row.where:SetPoint("LEFT", 252, 0)
		row.where:SetPoint("RIGHT", 0, 0)
		row.where:SetHeight(LIST_ROW_H)
		row.where:SetJustifyH("LEFT")
		local hi = row:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 1, 1, 0.07)
		local function Set(on)
			if not row.entry then return end
			DB().rareIgnore[row.entry.name:lower()] = (not on) and true or nil
			ListPaint()
			SA.RarePins()
		end
		row.check:SetScript("OnClick", function(self) Set(self:GetChecked() and true or false) end)
		row:SetScript("OnClick", function() if row.entry then Set(DB().rareIgnore[row.entry.name:lower()] and true or false) end end)
		listRows[k] = row
	end
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(self, delta) listOffset = listOffset - delta * 3 ListPaint() end)
	listBar = CreateFrame("Slider", nil, list)
	listBar:SetOrientation("VERTICAL")
	listBar:SetWidth(10)
	listBar:SetPoint("TOPRIGHT", -9, -74)
	listBar:SetHeight(LIST_ROWS * LIST_ROW_H - 4)
	listBar.track = listBar:CreateTexture(nil, "BACKGROUND")
	listBar.track:SetTexture(WHITE)
	listBar.track:SetAllPoints()
	listBar.track:SetVertexColor(0, 0, 0, 0.45)
	local knob = listBar:CreateTexture(nil, "ARTWORK")
	knob:SetTexture(WHITE)
	knob:SetVertexColor(0.78, 0.6, 0.25, 0.9)
	knob:SetWidth(10) knob:SetHeight(30)
	listBar:SetThumbTexture(knob)
	listBar:SetMinMaxValues(0, 0)
	listBar:SetValueStep(1)
	listBar:SetValue(0)
	listBar:SetScript("OnValueChanged", function(self, v)
		if self.busy then return end
		listOffset = floor(v + 0.5)
		ListPaint()
	end)
	-- all, none (of what is listed)
	local function All(on)
		local db = DB()
		for _, e in ipairs(shownList) do db.rareIgnore[e.name:lower()] = (not on) and true or nil end
		ListPaint()
		SA.RarePins()
	end
	local function Bottom(text, w, click)
		local b = CreateFrame("Button", nil, list, "UIPanelButtonTemplate")
		b:SetWidth(w) b:SetHeight(22)
		b:SetText(text)
		b:SetScript("OnClick", click)
		return b
	end
	local all = Bottom("Tick all", 100, function() All(true) end)
	all:SetPoint("BOTTOMLEFT", 14, 14)
	local none = Bottom("Untick all", 100, function() All(false) end)
	none:SetPoint("LEFT", all, "RIGHT", 6, 0)
	list.count = list:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	list.count.skinSize = 13
	list.count:SetPoint("BOTTOMRIGHT", -16, 19)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, list) end
end

SA.RareListPaint = ListPaint

function SA.ToggleRareList()
	ListCreate()
	if list:IsShown() then list:Hide() return end
	list:Show()
	listOffset = 0
	ListFill()
	ListPaint()
end

-- ------------------------------------------------------------------------------------------------
-- /salert rares             the rares of this zone
-- /salert rare choose       the list of every rare, each with a tick
-- /salert rare test         what an alert looks and sounds like
-- /salert rare add <name>   a creature of your own to watch for (by its name plate, the mouse or your target)
-- /salert rare remove <name>
-- /salert rare never <name>, /salert rare allow <name>
-- /salert rare again        forget which rares sounded a moment ago
-- ------------------------------------------------------------------------------------------------
function SA.RareCommand(rest)
	local db = DB()
	local cmd, name = (rest or ""):match("^(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()
	local key = (name or ""):lower()
	if cmd == "" or cmd == "list" then
		local zone = GetRealZoneText and GetRealZoneText() or ""
		local list = {}
		for id in pairs(here) do list[#list + 1] = id end
		table.sort(list, function(a, b) return data[a][LEVEL] < data[b][LEVEL] end)
		if #list == 0 then SA.Print("no rares are known in " .. (zone ~= "" and zone or "this place") .. ".") return end
		SA.Print(("the rares of %s:"):format(zone))
		for _, id in ipairs(list) do
			local r = data[id]
			local s = ZoneOf(r, zone)
			local notes = {}
			if db.rareIgnore[r[NAME]:lower()] then notes[#notes + 1] = "|cff999999never|r" end
			if need[id] then notes[#notes + 1] = "|cff40ff40needed|r" elseif need[id] == false then notes[#notes + 1] = "|cff999999killed|r" end
			if cached[id] then notes[#notes + 1] = "|cffffd100seen before: found by its name plate, the mouse or your target|r" end
			DEFAULT_CHAT_FRAME:AddMessage(("   |cffb0c4de%s|r  %d%s  at %g, %g%s"):format(r[NAME], r[LEVEL], r[ELITE] and " elite" or "", s[2], s[3],
				#notes > 0 and ("  " .. table.concat(notes, ", ")) or ""))
		end
	elseif cmd == "choose" or cmd == "pick" then SA.ToggleRareList()
	elseif cmd == "test" then
		local id = next(here) or 32491
		SA.RareFound(id, data[id] and data[id][NAME] or "Time-Lost Proto Drake", "memory", true)
		if InCombatLockdown() then SA.Print("the button comes when combat ends.") end
	elseif cmd == "add" and key ~= "" then
		db.rareOwn[key] = name
		hereName[key] = hereName[key] or 0
		SA.Print(("watching for \"%s\" (its name plate, the mouse or your target)."):format(name))
	elseif cmd == "remove" and key ~= "" then
		db.rareOwn[key] = nil
		if hereName[key] == 0 then hereName[key] = nil end
		SA.Print(("no longer watching for \"%s\"."):format(name))
	elseif cmd == "never" and key ~= "" then
		db.rareIgnore[key] = true
		SA.Print(("no more alerts for %s."):format(name))
		SA.RarePins()
	elseif cmd == "allow" and key ~= "" then
		db.rareIgnore[key] = nil
		SA.Print(("alerts for %s are back."):format(name))
		SA.RarePins()
	elseif cmd == "again" then
		told = {}
		SA.Print("every rare can sound again.")
	else
		SA.Print("/salert rares  |  rare choose  |  rare test  |  rare add <name>  |  rare remove <name>  |  rare never <name>  |  rare allow <name>  |  rare again")
	end
end
SA.RareNewZone = NewZone
