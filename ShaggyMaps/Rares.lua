--[[
	ShaggyMaps: rare creatures. A sound, its name on the screen and a button that targets it, the moment a rare
	of the zone you are in is near.
	How one is found:
	  the game's memory   the game remembers every creature it has been told about; a rare that was not in that
	                      memory and now is, is near (this finds it before you can see it, but only the first
	                      time: after that the game goes on remembering it)
	  its name plate      a name plate with a rare's name on it
	  your mouse, target  what is under the mouse or targeted is a rare (any rare, on the list or not) and alive
	The list (RareData.lua) is the server's own: each rare of the open world and where it is found. Those places
	are also marked on the zone's map (a small skull; the mouse over it names the rare).
	/smaps rares lists the rares of this zone; /smaps rare ... for the rest (see the end of this file).
]]
local SM = ShaggyMaps
local floor, max, min = math.floor, math.max, math.min

local NAME, LEVEL, ELITE, FIRST = 1, 2, 3, 4
local AGAIN = 300                        -- seconds before the same rare sounds again
local ACHIEVEMENTS = { 1312, 2257 }      -- Bloody Rare, Frostbitten: the rares still to kill for them

local data = SM.rareData or {}
local byName = {}                        -- name in lower case -> creature
for id, r in pairs(data) do byName[r[NAME]:lower()] = id end
local here, hereName = {}, {}            -- the rares of this zone: creature -> true, name in lower case -> creature
local cached = {}                        -- creature -> true: the game remembered it already (cannot be found that way)
local told = {}                          -- name in lower case -> when it last sounded
local need = {}                          -- creature -> true (still to kill for an achievement) or false (done)
local button, pending, tip

-- the settings: db.rares = { alert, map, mark, needed, words, hideAll = true or false, volume = 0 to 3, ignore, own = { [name in lower case] = true }, pos }
local function DB()
	local all = SM.DB()
	local db = all.rares
	if type(db) ~= "table" then
		db = {}
		all.rares = db
		-- (this was a part of ShaggyAlert: what was set there is taken over)
		local old = rawget(_G, "ShaggyAlertDB")
		if type(old) == "table" and old.rare ~= nil then
			db.alert, db.map, db.mark, db.needed = old.rare, old.rareMap, old.rareMark, old.rareNeeded
			db.ignore, db.own, db.pos, db.words, db.volume = old.rareIgnore, old.rareOwn, old.rarePos, old.words, old.volume
			if old.enabled == false then db.alert = false end
			for _, k in ipairs({ "rare", "rareMap", "rareMark", "rareNeeded", "rareIgnore", "rareOwn", "rarePos" }) do old[k] = nil end
		end
	end
	if db.seen ~= 1 then
		for _, k in ipairs({ "alert", "map", "mark", "needed", "words" }) do if db[k] == nil then db[k] = true end end
		db.seen = 1
	end
	if type(db.volume) ~= "number" then db.volume = 3 end
	if type(db.ignore) ~= "table" then db.ignore = {} end
	if type(db.own) ~= "table" then db.own = {} end
	return db
end
SM.RareDB = DB

-- ------------------------------------------------------------------------------------------------
-- what there is to find here
-- ------------------------------------------------------------------------------------------------
local function InMemory(id)
	if not tip then
		tip = CreateFrame("GameTooltip", "ShaggyMapsRareTip", nil, "GameTooltipTemplate")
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
	for name in pairs(DB().own) do hereName[name] = hereName[name] or 0 end
	ReadNeed()
end

-- ------------------------------------------------------------------------------------------------
-- the button: the rare's name and look; a click targets it
-- ------------------------------------------------------------------------------------------------
local function Place()
	local p = DB().pos
	button:ClearAllPoints()
	if p then button:SetPoint(p[1], UIParent, p[1], p[2], p[3]) else button:SetPoint("CENTER", UIParent, "CENTER", 12, -191) end
end

local function CloseButton()
	if not button then return end
	pending = nil
	if InCombatLockdown() then button.closeLater = true SM.Print("the button goes when combat ends.") return end
	button:Hide()
end

local function Create()
	if button then return end
	button = CreateFrame("Button", "ShaggyMapsRareButton", UIParent, "SecureActionButtonTemplate")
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
		DB().pos = { point, floor(x + 0.5), floor(y + 0.5) }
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
		GameTooltip:AddLine("No alert for this rare again. /smaps rare allow <name> brings it back.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	never:SetScript("OnLeave", function(self) self.text:SetTextColor(0.5, 0.5, 0.5) GameTooltip:Hide() end)
	never:SetScript("OnClick", function()
		if not button.rare then return end
		DB().ignore[button.rare:lower()] = true
		SM.Print(("no more alerts for %s (/smaps rare allow %s brings them back)."):format(button.rare, button.rare))
		CloseButton()
		if SM.RarePins then SM.RarePins() end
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
-- a horn, and its name in the middle of the screen
local words
local function Horn(name)
	local db = DB()
	-- (with the game's sound effects off, by Ctrl+S or in its options, this is silent too)
	if db.volume > 0 and GetCVar("Sound_EnableAllSound") ~= "0" and GetCVar("Sound_EnableSFX") ~= "0" then
		PlaySoundFile([[Interface\AddOns\ShaggyMaps\sounds\Rare]] .. min(3, db.volume) .. ".wav")
	end
	if not db.words then return end
	if not words then
		words = CreateFrame("Frame", nil, UIParent)
		words:SetWidth(600) words:SetHeight(40)
		words:SetPoint("CENTER", 0, 150)
		words:SetFrameStrata("HIGH")
		words.text = words:CreateFontString(nil, "OVERLAY")
		words.text:SetPoint("CENTER")
		local ok = pcall(words.text.SetFont, words.text, [[Interface\AddOns\ShaggyMaps\skin\ShaggyReliquary.ttf]], 21, "OUTLINE")
		if not ok or not words.text:GetFont() then words.text:SetFontObject(GameFontNormalHuge or GameFontNormalLarge) end
		words.text:SetTextColor(0.69, 0.77, 0.87)
		words:SetScript("OnUpdate", function(self, e)
			self.left = self.left - e
			if self.left <= 0 then self:Hide() return end
			self:SetAlpha(min(1, self.left / 0.4))
		end)
	end
	words.text:SetText("Rare:  " .. name)
	words.left = 4
	words:SetAlpha(1)
	words:Show()
end

local HOW = { memory = "is near", plate = "is in sight", unit = "is here" }

function SM.RareFound(id, name, how, force)
	local db = DB()
	name = name or (id and data[id] and data[id][NAME])
	if not name then return false end
	local key = name:lower()
	if not force then
		if not db.alert or db.hideAll or db.ignore[key] then return false end
		if db.needed and not (id and need[id]) then return false end
		local now = GetTime()
		if told[key] and now - told[key] < AGAIN then return false end
		told[key] = now
	end
	Horn(name)
	SM.Print(("|cffb0c4de%s|r %s%s."):format(name, HOW[how] or "is near", (id and need[id]) and " (needed for an achievement)" or ""))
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
		SM.RareFound((real and data[real] and real) or (id and id > 0 and id) or byName[name:lower()], name, "unit")
	end
	-- targeted: a skull over it, so that it is not lost again
	if unit == "target" and button and button.rare == name and DB().mark and not GetRaidTargetIndex("target") then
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
			if id then SM.RareFound(id > 0 and id or nil, name, "plate") end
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
	elseif event == "PLAYER_TARGET_CHANGED" then if DB().alert then Unit("target") end
	elseif event == "UPDATE_MOUSEOVER_UNIT" then if DB().alert then Unit("mouseover") end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if button and button.closeLater then button.closeLater = nil button:Hide() end
		if pending then ShowButton(pending[1], pending[2]) end
	elseif event == "WORLD_MAP_UPDATE" then if SM.RarePins then SM.RarePins() end
	end
end)
local wait = 0
ev:SetScript("OnUpdate", function(self, e)
	wait = wait + e
	if wait < 1 then return end
	wait = 0
	local db = DB()
	if not db.alert then return end
	for id in pairs(here) do
		if not cached[id] and InMemory(id) then
			cached[id] = true
			SM.RareFound(id, nil, "memory")
		end
	end
	Plates()
end)

-- ------------------------------------------------------------------------------------------------
-- the map: where the rares of the zone shown are found
-- ------------------------------------------------------------------------------------------------
local pins = {}
-- each rare of a zone has a colour of its own: its skulls on the map and its line in the key
local PALETTE = { { 1, 1, 1 }, { 1, 0.35, 0.3 }, { 0.35, 0.8, 1 }, { 0.45, 1, 0.4 }, { 1, 0.85, 0.2 }, { 0.9, 0.5, 1 }, { 1, 0.6, 0.2 },
	{ 0.5, 0.6, 1 }, { 0.3, 1, 0.8 }, { 1, 0.6, 0.75 }, { 0.75, 0.75, 0.4 }, { 0.7, 0.7, 0.7 } }
local SKULL = [[Interface\TargetingFrame\UI-TargetingFrame-Skull]]
local key, keyRows = nil, {}
local KEY_ROW = 20

local function PinTip(self)
	local t = SM.Tip()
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
		DB().ignore[data[row.id][NAME]:lower()] = (not on) and true or nil
		SM.RarePins()
		if SM.RareListPaint then SM.RareListPaint() end
	end
	row.check:SetScript("OnClick", function(self) Set(self:GetChecked() and true or false) end)
	row:SetScript("OnClick", function() if row.id then Set(DB().ignore[data[row.id][NAME]:lower()] and true or false) end end)
	keyRows[n] = row
	return row
end

function SM.RarePins()
	local map = rawget(_G, "WorldMapDetailFrame")
	local parent = rawget(_G, "WorldMapButton") or map
	if not map or not parent then return end
	local used, listed, size = 0, 0, SM.Size("rare") * SM.PinScale()
	local db = DB()
	local zone
	if db.map and not db.hideAll and map:IsVisible() and not (GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() > 0) then
		local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
		zone = (c and z and c > 0 and z > 0) and (select(z, GetMapZones(c))) or nil
	end
	local rares = {}
	if zone then
		for id, r in pairs(data) do
			if ZoneOf(r, zone) and not (db.needed and not need[id]) then rares[#rares + 1] = id end
		end
		table.sort(rares, function(a, b)
			if data[a][LEVEL] ~= data[b][LEVEL] then return data[a][LEVEL] < data[b][LEVEL] end
			return data[a][NAME] < data[b][NAME]
		end)
	end
	local w, h = map:GetWidth(), map:GetHeight()
	if #rares > 0 and not key then
		key = CreateFrame("Frame", "ShaggyMapsRareKey", SM.Over())
		key:SetBackdrop({ bgFile = [[Interface\Tooltips\UI-Tooltip-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		key:SetBackdropColor(0, 0, 0, 0.7)
		key:SetScale(0.8)
		key:SetPoint("BOTTOMLEFT", SM.Over(), "BOTTOMLEFT", 10, 10)
		key:EnableMouse(true)
	end
	local wide = 0
	for n, id in ipairs(rares) do
		local r = data[id]
		local color = PALETTE[(n - 1) % #PALETTE + 1]
		local off = db.ignore[r[NAME]:lower()]
		-- its line in the key
		listed = n
		local row = KeyRow(n, parent)
		row.id = id
		row.check:SetChecked(not off)
		row.skull:SetVertexColor(color[1], color[2], color[3], off and 0.35 or 1)
		row.name:SetText(("%s  |cff999999%d%s|r%s"):format(r[NAME], r[LEVEL], r[ELITE] and "+" or "", need[id] == false and "  |cff999999killed|r" or ""))
		row.name:SetTextColor(color[1], color[2], color[3], off and 0.5 or 1)
		wide = max(wide, row.name:GetStringWidth() or 0)
		row:Show()
		-- its skulls
		if not off then
			local spots = ZoneOf(r, zone)
			for k = 2, #spots, 2 do
				used = used + 1
				local p = pins[used]
				if not p then
					p = CreateFrame("Frame", nil, parent)
					p.shaggyPin = true
					p:EnableMouse(true)
					p.tex = p:CreateTexture(nil, "OVERLAY")
					p.tex:SetAllPoints()
					p.tex:SetTexture(SKULL)
					p:SetScript("OnEnter", PinTip)
					p:SetScript("OnLeave", function() SM.Tip():Hide() end)
					pins[used] = p
				end
				p.id, p.color = id, color
				p:SetWidth(16 * size) p:SetHeight(16 * size)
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
			key:SetFrameLevel(SM.Over():GetFrameLevel() + 8)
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
-- the list: every rare with a tick, under its zone. Unticked, a rare sounds no alert and has no skull on the map.
-- ------------------------------------------------------------------------------------------------
local WHITE = [[Interface\Buttons\WHITE8X8]]
local LIST_ROWS, LIST_ROW_H = 18, 20
local list, listRows, groups, shownList, listOffset, listBar = nil, {}, {}, {}, 0, nil
local listText = ""
local open = {}                          -- zone -> true: its rares are shown under it
local ListPaint

-- the zone the open map shows, else the one you are in
local function ListZone()
	local map = rawget(_G, "WorldMapFrame")
	return map and map:IsShown() and SM.MapZone and SM.MapZone() or GetRealZoneText and GetRealZoneText() or ""
end
local function Ticked(e) return not DB().ignore[e.name:lower()] end

-- the lines as they stand under each other: a zone, and its rares when it is open (while you search, all are)
local function Lines()
	shownList = {}
	for _, g in ipairs(groups) do
		shownList[#shownList + 1] = g
		if open[g.zone] or listText ~= "" then
			for _, e in ipairs(g.rares) do shownList[#shownList + 1] = e end
		end
	end
end

local function ListFill()
	local want, needed = listText:lower(), DB().needed
	ReadNeed()
	local byZone = {}
	groups = {}
	for id, r in pairs(data) do
		for k = FIRST, #r do
			local z = r[k][1]
			if (not needed or need[id]) and (want == "" or r[NAME]:lower():find(want, 1, true) or z:lower():find(want, 1, true)) then
				local g = byZone[z]
				if not g then g = { zone = z, rares = {} } byZone[z] = g groups[#groups + 1] = g end
				tinsert(g.rares, { id = id, name = r[NAME], level = r[LEVEL], elite = r[ELITE] })
			end
		end
	end
	table.sort(groups, function(a, b) return a.zone < b.zone end)
	for _, g in ipairs(groups) do
		table.sort(g.rares, function(a, b)
			if a.level ~= b.level then return a.level < b.level end
			return a.name < b.name
		end)
	end
	Lines()
end

ListPaint = function()
	if not list or not list:IsShown() then return end
	local most = max(0, #shownList - LIST_ROWS)
	listOffset = max(0, min(listOffset, most))
	listBar.busy = true
	listBar:SetMinMaxValues(0, most)
	listBar:SetValue(listOffset)
	listBar.busy = nil
	if most > 0 then listBar:Show() else listBar:Hide() end
	-- (a rare that is found in two zones is counted once)
	local on, all, met, anyShut = 0, 0, {}, false
	for _, g in ipairs(groups) do
		g.on = 0
		if not open[g.zone] then anyShut = true end
		for _, e in ipairs(g.rares) do
			local t = Ticked(e)
			if t then g.on = g.on + 1 end
			if not met[e.id] then met[e.id] = true all = all + 1 if t then on = on + 1 end end
		end
	end
	local hidden = DB().hideAll
	list.hideAll:SetChecked(hidden and true or false)
	list.needed:SetChecked(DB().needed and true or false)
	list.count:SetText(hidden and "|cffff7030all hidden|r" or ("%d of %d ticked"):format(on, all))
	if all == 0 then
		list.none:SetText(listText ~= "" and "Nothing by that name." or "No rare is left that you need for an achievement.")
		list.none:Show()
	else list.none:Hide() end
	list.fold.all = anyShut
	list.fold:SetText(anyShut and "Unfold all" or "Fold all")
	if listText ~= "" then list.fold:Disable() else list.fold:Enable() end
	for k, row in ipairs(listRows) do
		local e = shownList[k + listOffset]
		row.entry = e
		row:SetAlpha(hidden and 0.4 or 1)
		if e and e.rares then
			row.back:Show()
			row.sign:SetText((open[e.zone] or listText ~= "") and "-" or "+")
			row.check:ClearAllPoints() row.check:SetPoint("LEFT", 18, 0)
			row.name:ClearAllPoints() row.name:SetPoint("LEFT", 42, 0)
			row.name:SetWidth(320)
			row.name:SetText(e.zone)
			row.name:SetTextColor(1, 0.82, 0)
			row.level:SetText("")
			row.where:SetText(("%d of %d"):format(e.on, #e.rares))
			-- (some of them only: a pale tick)
			row.check:SetChecked(e.on > 0)
			row.check:SetAlpha(e.on > 0 and e.on < #e.rares and 0.5 or 1)
			row:Show()
		elseif e then
			row.back:Hide()
			row.sign:SetText("")
			row.check:ClearAllPoints() row.check:SetPoint("LEFT", 40, 0)
			row.name:ClearAllPoints() row.name:SetPoint("LEFT", 64, 0)
			row.name:SetWidth(236)
			row.name:SetText(e.name)
			row.name:SetTextColor(1, 1, 1)
			row.level:SetText(e.level .. (e.elite and "+" or ""))
			row.where:SetText(need[e.id] and "|cff40ff40needed|r" or need[e.id] == false and "killed" or "")
			row.check:SetChecked(Ticked(e))
			row.check:SetAlpha(1)
			row:Show()
		else
			row:Hide()
		end
	end
end

local function ListCreate()
	if list then return end
	list = CreateFrame("Frame", "ShaggyMapsRareList", UIParent)
	list:SetWidth(520) list:SetHeight(LIST_ROWS * LIST_ROW_H + 124)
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
	tinsert(UISpecialFrames, "ShaggyMapsRareList")
	local title = list:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("Rare creatures")
	local x = CreateFrame("Button", nil, list, "UIPanelCloseButton")
	x:SetPoint("TOPRIGHT", 0, 0)
	-- search, "hide all", and "only needed"
	local box = CreateFrame("EditBox", "ShaggyMapsRareSearch", list, "InputBoxTemplate")
	box:SetWidth(130) box:SetHeight(20)
	box:SetPoint("TOPLEFT", 22, -44)
	box:SetAutoFocus(false)
	box:SetScript("OnTextChanged", function(self) listText = self:GetText() or "" listOffset = 0 ListFill() ListPaint() end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEnter", function(self)
		SM.Tip():SetOwner(self, "ANCHOR_TOP")
		SM.Tip():SetText("Search")
		SM.Tip():AddLine("Part of a rare's name, or of a zone's.", 1, 1, 1, true)
		SM.Tip():Show()
	end)
	box:SetScript("OnLeave", function() SM.Tip():Hide() end)
	local function Tick(key, label, tip)
		local c = CreateFrame("CheckButton", nil, list, "UICheckButtonTemplate")
		c:SetWidth(24) c:SetHeight(24)
		c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		c.label.skinSize = 14
		c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
		c.label:SetText(label)
		c:SetScript("OnClick", function(self)
			DB()[key] = self:GetChecked() and true or false
			listOffset = 0
			ListFill()
			ListPaint()
			SM.RarePins()
		end)
		c:SetScript("OnEnter", function(self)
			SM.Tip():SetOwner(self, "ANCHOR_TOP")
			SM.Tip():SetText(label)
			SM.Tip():AddLine(tip, 1, 1, 1, true)
			SM.Tip():Show()
		end)
		c:SetScript("OnLeave", function() SM.Tip():Hide() end)
		return c
	end
	list.hideAll = Tick("hideAll", "Hide all", "No rare has a skull on the map or sounds an alert. Your ticks are kept: untick this, and all is as it was.")
	list.hideAll:SetPoint("LEFT", box, "RIGHT", 10, 0)
	list.needed = Tick("needed", "Only Needed for Achievements", "Only the rares you still have to kill for Bloody Rare (Outland) and Frostbitten (Northrend): in this list, on the map and for the alert.")
	list.needed:SetPoint("LEFT", list.hideAll.label, "RIGHT", 12, 0)
	-- the rows
	for k = 1, LIST_ROWS do
		local row = CreateFrame("Button", nil, list)
		row:SetHeight(LIST_ROW_H)
		row:SetPoint("TOPLEFT", 12, -72 - (k - 1) * LIST_ROW_H)
		row:SetWidth(484)
		row.back = row:CreateTexture(nil, "BACKGROUND")
		row.back:SetPoint("TOPLEFT", 0, -1) row.back:SetPoint("BOTTOMRIGHT", 0, 1)
		row.back:SetTexture(0.6, 0.45, 0.2, 0.18)
		row.sign = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		row.sign.skinSize = 16
		row.sign:SetPoint("CENTER", row, "LEFT", 9, 0)
		row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
		row.check:SetWidth(20) row.check:SetHeight(20)
		row.check:SetPoint("LEFT", 0, 0)
		row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.name.skinSize = 14
		row.name:SetPoint("LEFT", 24, 0)
		row.name:SetWidth(236) row.name:SetHeight(LIST_ROW_H)
		row.name:SetJustifyH("LEFT")
		row.level = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		row.level.skinSize = 13
		row.level:SetPoint("LEFT", 310, 0)
		row.level:SetWidth(40)
		row.level:SetJustifyH("LEFT")
		row.where = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		row.where.skinSize = 13
		row.where:SetPoint("LEFT", 370, 0)
		row.where:SetPoint("RIGHT", -8, 0)
		row.where:SetHeight(LIST_ROW_H)
		row.where:SetJustifyH("RIGHT")
		local hi = row:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 1, 1, 0.07)
		local function Set(on)
			if not row.entry then return end
			for _, e in ipairs(row.entry.rares or { row.entry }) do DB().ignore[e.name:lower()] = (not on) and true or nil end
			ListPaint()
			SM.RarePins()
		end
		-- (a zone's tick is for all of its rares: with only some of them ticked, the rest are ticked too)
		row.check:SetScript("OnClick", function(self)
			local g = row.entry
			if g and g.rares then Set(g.on < #g.rares) else Set(self:GetChecked() and true or false) end
		end)
		row:SetScript("OnClick", function()
			local e = row.entry
			if not e then return end
			if not e.rares then Set(not Ticked(e)) return end
			if listText ~= "" then return end
			open[e.zone] = not open[e.zone] or nil
			Lines()
			ListPaint()
		end)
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
	local function Bottom(text, w, click)
		local b = CreateFrame("Button", nil, list, "UIPanelButtonTemplate")
		b:SetWidth(w) b:SetHeight(22)
		b:SetText(text)
		b:SetScript("OnClick", click)
		return b
	end
	list.none = list:CreateFontString(nil, "ARTWORK", "GameFontDisable")
	list.none.skinSize = 15
	list.none:SetPoint("TOP", 0, -110)
	list.none:Hide()
	list.fold = Bottom("Unfold all", 110, function(self)
		for _, g in ipairs(groups) do open[g.zone] = self.all or nil end
		listOffset = 0
		Lines()
		ListPaint()
	end)
	list.fold:SetPoint("BOTTOMLEFT", 14, 14)
	list.count = list:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	list.count.skinSize = 13
	list.count:SetPoint("BOTTOMRIGHT", -16, 19)
	local map = rawget(_G, "WorldMapFrame")
	if map then map:HookScript("OnHide", function() if list:GetParent() == map then list:Hide() end end) end
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, list) end
end

SM.RareListPaint = ListPaint

function SM.ToggleRareList()
	ListCreate()
	if list:IsVisible() then list:Hide() return end
	-- (over the open world map only what belongs to the map is seen: as with the settings)
	local map = rawget(_G, "WorldMapFrame")
	local host = (map and map:IsShown()) and map or UIParent
	if list:GetParent() ~= host then
		list:SetParent(host)
		list:ClearAllPoints()
		list:SetPoint("CENTER", host, "CENTER", 0, 20)
	end
	list:SetFrameStrata(host == map and "FULLSCREEN_DIALOG" or "HIGH")
	list:Show()
	-- (the zone of the map, or yours, is open and in view)
	local zone = ListZone()
	open[zone] = true
	ListFill()
	listOffset = 0
	for k, e in ipairs(shownList) do if e.zone == zone then listOffset = k - 1 end end
	ListPaint()
end

-- ------------------------------------------------------------------------------------------------
-- /smaps rares             the rares of this zone
-- /smaps rare choose       the list of every rare under its zone, each with a tick
-- /smaps rare test         what an alert looks and sounds like
-- /smaps rare add <name>   a creature of your own to watch for (by its name plate, the mouse or your target)
-- /smaps rare remove <name>
-- /smaps rare never <name>, /smaps rare allow <name>
-- /smaps rare again        forget which rares sounded a moment ago
-- ------------------------------------------------------------------------------------------------
function SM.RareCommand(rest)
	local db = DB()
	local cmd, name = (rest or ""):match("^(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()
	local key = (name or ""):lower()
	if cmd == "" or cmd == "list" then
		local zone = GetRealZoneText and GetRealZoneText() or ""
		local list = {}
		for id in pairs(here) do list[#list + 1] = id end
		table.sort(list, function(a, b) return data[a][LEVEL] < data[b][LEVEL] end)
		if #list == 0 then SM.Print("no rares are known in " .. (zone ~= "" and zone or "this place") .. ".") return end
		SM.Print(("the rares of %s:"):format(zone))
		for _, id in ipairs(list) do
			local r = data[id]
			local s = ZoneOf(r, zone)
			local notes = {}
			if db.ignore[r[NAME]:lower()] then notes[#notes + 1] = "|cff999999never|r" end
			if need[id] then notes[#notes + 1] = "|cff40ff40needed|r" elseif need[id] == false then notes[#notes + 1] = "|cff999999killed|r" end
			if cached[id] then notes[#notes + 1] = "|cffffd100seen before: found by its name plate, the mouse or your target|r" end
			DEFAULT_CHAT_FRAME:AddMessage(("   |cffb0c4de%s|r  %d%s  at %g, %g%s"):format(r[NAME], r[LEVEL], r[ELITE] and " elite" or "", s[2], s[3],
				#notes > 0 and ("  " .. table.concat(notes, ", ")) or ""))
		end
	elseif cmd == "choose" or cmd == "pick" then SM.ToggleRareList()
	elseif cmd == "test" then
		local id = next(here) or 32491
		SM.RareFound(id, data[id] and data[id][NAME] or "Time-Lost Proto Drake", "memory", true)
		if InCombatLockdown() then SM.Print("the button comes when combat ends.") end
	elseif cmd == "add" and key ~= "" then
		db.own[key] = name
		hereName[key] = hereName[key] or 0
		SM.Print(("watching for \"%s\" (its name plate, the mouse or your target)."):format(name))
	elseif cmd == "remove" and key ~= "" then
		db.own[key] = nil
		if hereName[key] == 0 then hereName[key] = nil end
		SM.Print(("no longer watching for \"%s\"."):format(name))
	elseif cmd == "never" and key ~= "" then
		db.ignore[key] = true
		SM.Print(("no more alerts for %s."):format(name))
		SM.RarePins()
	elseif cmd == "allow" and key ~= "" then
		db.ignore[key] = nil
		SM.Print(("alerts for %s are back."):format(name))
		SM.RarePins()
	elseif cmd == "again" then
		told = {}
		SM.Print("every rare can sound again.")
	else
		SM.Print("/smaps rares  |  rare choose  |  rare test  |  rare add <name>  |  rare remove <name>  |  rare never <name>  |  rare allow <name>  |  rare again")
	end
end
SM.RareNewZone = NewZone
