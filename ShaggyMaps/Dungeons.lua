--[[
	ShaggyMaps: maps of the dungeons. A "Dungeons" button on the world map lists them all.
	  Northrend          the game has a map of each, but shows it only while you are inside: a click shows it from
	                     anywhere (its floors are in the game's own list at the top of the map)
	  Classic, Outland   the game has none: a click shows a picture of the dungeon over the map (Pictures.lua says
	                     which; a dungeon in several parts has a button for each)
	Beside either, at the left: the key - the bosses and places of the dungeon, with the numbers they have on the
	picture. A click on a boss (in gold) shows what it drops and how often, in each difficulty (Loot.lua).
]]
local SM = ShaggyMaps
local D = SM.data
local panel, button, viewer
local here = CreateFrame("Frame")      -- waits a moment after the map was opened inside a dungeon
here:Hide()
local PICTURES = [[Interface\AddOns\ShaggyMaps\maps\]]

local L = rawget(_G, "ShaggyMapsLoot") or { items = {}, drops = {}, legend = {}, pages = {} }
L.spots = L.spots or {}
local SIDE, LINE, LINES = 292, 19, 34
local LOOT_W, LOOT_ROW, LOOT_ROWS = 420, 22, 34
local QUALITY = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "e6cc80" }
local MARK_COLOR = { b = "|cff6699ff", g = "|cff66cc33", o = "|cffcc9933", p = "|cffbb66ff", [""] = "|cffcccccc" }
local Legend, Loot
local NEAR, MARK = 30, 18       -- two bosses this near (thousandths of the map) share one number; the size of a number

-- ---- the numbers on the game's own map: where the bosses of the floor shown stand -----------------
local function Marks()
	local v = viewer
	if not v then return end
	v.marks = v.marks or {}
	for _, m in ipairs(v.marks) do m.disc:Hide() m.text:Hide() end
	local d = rawget(_G, "WorldMapDetailFrame")
	if not (v.game and v:IsShown() and d and v.spots) then return end
	local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
	if DungeonUsesTerrainMap and DungeonUsesTerrainMap() then floor = floor - 1 end
	local k = d:GetEffectiveScale() / v:GetEffectiveScale()
	local w, h = d:GetWidth() * k, d:GetHeight() * k
	local used = 0
	for _, s in ipairs(v.spots) do
		if s[2] == floor then
			used = used + 1
			local m = v.marks[used]
			if not m then
				m = { disc = v:CreateTexture(nil, "ARTWORK"), text = v:CreateFontString(nil, "OVERLAY", "GameFontNormal") }
				m.disc:SetTexture([[Interface\CharacterFrame\TempPortraitAlphaMask]])
				m.disc:SetVertexColor(0, 0, 0, 0.85)
				m.disc:SetWidth(MARK) m.disc:SetHeight(MARK)
				m.text:SetPoint("CENTER", m.disc, "CENTER", 0, 0)
				m.text:SetTextColor(1, 0.82, 0)
				local font = GameFontNormal:GetFont()
				if font then m.text:SetFont(font, 12, "OUTLINE") end
				v.marks[used] = m
			end
			-- (beside the place, not on it: the map has a skull there)
			m.disc:ClearAllPoints()
			m.disc:SetPoint("CENTER", d, "TOPLEFT", s[3] / 1000 * w + MARK * 0.7, -s[4] / 1000 * h + MARK * 0.5)
			m.text:SetText(s[1])
			m.disc:Show() m.text:Show()
		end
	end
end

-- (the lists are in smaller letters than the game's large ones, so that a long name fits its line)
local function Small(text, size)
	local font = GameFontNormalLarge and GameFontNormalLarge:GetFont()
	if font then text:SetFont(font, size) end
end

-- ---- what a boss drops -----------------------------------------------------------------------------
local function LootPaint()
	local loot = viewer.loot
	local set = loot.sets and loot.sets[loot.set]
	local list = set and set[2] or {}
	local n = #list / 2
	local fit = math.max(1, math.min(LOOT_ROWS, math.floor((loot:GetHeight() - 86) / LOOT_ROW)))
	loot.offset = math.max(0, math.min(loot.offset or 0, n - fit))
	for k, row in ipairs(loot.rows) do
		local at = (k + loot.offset - 1) * 2 + 1
		local id = k <= fit and list[at]
		if id then
			local known = L.items[id] or "1item " .. id
			row.id = id
			row.icon:SetTexture(GetItemIcon(id) or [[Interface\Icons\INV_Misc_QuestionMark]])
			row.name:SetText("|cff" .. (QUALITY[tonumber(known:sub(1, 1)) or 1] or "ffffff") .. known:sub(2) .. "|r")
			local chance = list[at + 1] / 10
			row.chance:SetText(chance >= 99.95 and "100%" or (chance >= 10 and ("%d%%"):format(chance + 0.5)) or ("%.1f%%"):format(chance))
			row:Show()
		else
			row.id = nil
			row:Hide()
		end
	end
	for k, b in ipairs(loot.tabs) do
		local s = loot.sets and #loot.sets > 1 and loot.sets[k]
		if s then
			b:SetText(s[1])
			if k == loot.set then b:LockHighlight() else b:UnlockHighlight() end
			b:Show()
		else
			b:Hide()
		end
	end
	loot.more:SetText(n > fit and ("%d-%d of %d  (mouse wheel)"):format(loot.offset + 1, math.min(n, loot.offset + fit), n) or "")
end

Loot = function(who, name)
	local loot = viewer.loot
	local sets = L.drops[who]
	if not sets or (loot:IsShown() and loot.who == who) then loot:Hide() loot.who = nil Legend() return end
	loot.who, loot.sets, loot.offset = who, sets, 0
	if not loot.set or not sets[loot.set] then loot.set = 1 end
	loot.title:SetText(name)
	loot:Show()
	LootPaint()
	Legend()
end

-- ---- the key: the bosses and places of the page shown ----------------------------------------------
Legend = function()
	local v = viewer
	local lines = {}
	if v.game then
		-- (the game's own map has no numbers on it: the bosses and chests only, of every part. Those whose place is
		-- known get a number, here and on the map; two that stand together share one)
		local spots, n = {}, 0
		for _, key in ipairs(L.pages[v.map] or {}) do
			for _, e in ipairs(L.legend[key] or {}) do
				if e[4] ~= 0 and L.drops[e[4]] then
					local s, mark = L.spots[e[4]], ""
					if s then
						for _, o in ipairs(spots) do
							if o[2] == s[1] and math.abs(o[3] - s[2]) <= NEAR and math.abs(o[4] - s[3]) <= NEAR then mark = o[1] break end
						end
						if mark == "" then
							n = n + 1
							mark = tostring(n)
							spots[#spots + 1] = { mark, s[1], s[2], s[3] }
						end
					end
					lines[#lines + 1] = { mark, (e[2]:gsub("^%d+%) ", "")), "", e[4] }
				end
			end
		end
		v.spots = spots
	else
		local page = v.pages[v.page]
		lines = L.legend[page and page[1] or ""] or {}
		v.spots = nil
	end
	v.lines = lines
	local fit = math.max(1, math.min(LINES, math.floor((v.side:GetHeight() + v.listY - 76) / LINE)))
	v.offset = math.max(0, math.min(v.offset or 0, #lines - fit))
	for k, row in ipairs(v.rows) do
		local e = k <= fit and lines[k + v.offset]
		if e then
			local drops = e[4] ~= 0 and L.drops[e[4]]
			row.who, row.label = drops and e[4] or nil, e[2]
			local mark = e[1] ~= "" and (e[1] .. ") ") or (e[5] and "     " or "")
			local color = drops and ((v.loot:IsShown() and v.loot.who == e[4]) and "|cffffffff" or "|cffffd100") or MARK_COLOR[e[3]] or MARK_COLOR[""]
			row.text:SetText(color .. mark .. e[2] .. "|r")
			row:Show()
		else
			row.who = nil
			row:Hide()
		end
	end
	v.more:SetText(#lines > fit and ("%d-%d of %d  (mouse wheel)"):format(v.offset + 1, math.min(#lines, v.offset + fit), #lines) or "")
	Marks()
end

local function Page(n)
	local pages = viewer.pages
	n = math.max(1, math.min(n, math.max(1, #pages)))
	viewer.page, viewer.offset = n, 0
	if pages[n] then viewer.picture:SetTexture(PICTURES .. pages[n][1]) end
	for i, b in ipairs(viewer.buttons) do
		if pages[i] and #pages > 1 then
			b:SetText(pages[i][2])
			if i == n then b:LockHighlight() else b:UnlockHighlight() end
			b:Show()
		else
			b:Hide()
		end
	end
	-- (the key starts under the buttons there are)
	local rows = (#pages > 1) and math.ceil(#pages / 2) or 0
	viewer.listY = -96 - rows * 28
	for k, row in ipairs(viewer.rows) do
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 8, viewer.listY - (k - 1) * LINE)
		row:SetPoint("RIGHT", -6, 0)
	end
	Legend()
end

-- The list stands by itself at the left of the map, outside of it, so that it covers nothing of the map. Where the
-- screen has no room there: at the right of the map; and with the map over the whole screen: on it, at its left.
local GAP = 14            -- (the map window's own border)
local function Place()
	local v = viewer
	if not v then return end
	local side = v.side
	local left, right, scale = v:GetLeft(), v:GetRight(), v:GetEffectiveScale()
	local where = "in"
	if left and right then
		if left * scale >= (SIDE + GAP) * scale then where = "left"
		elseif (GetScreenWidth() * UIParent:GetEffectiveScale() - right * scale) >= (SIDE + GAP) * scale then where = "right" end
	end
	if side.where ~= where then
		side.where = where
		side:ClearAllPoints()
		if where == "left" then
			side:SetPoint("TOPRIGHT", v, "TOPLEFT", -GAP, 0)
			side:SetPoint("BOTTOMRIGHT", v, "BOTTOMLEFT", -GAP, 0)
		elseif where == "right" then
			side:SetPoint("TOPLEFT", v, "TOPRIGHT", GAP, 0)
			side:SetPoint("BOTTOMLEFT", v, "BOTTOMRIGHT", GAP, 0)
		else
			side:SetPoint("TOPLEFT", 0, 0)
			side:SetPoint("BOTTOMLEFT", 0, 0)
		end
		side:SetBackdropColor(0, 0, 0, where == "in" and 0.88 or 0.95)
		v.picture:ClearAllPoints()
		v.picture:SetPoint("CENTER", where == "in" and SIDE / 2 or 0, 0)
	end
end

local function Viewer()
	if viewer then return viewer end
	local map = SM.Over()
	local parent = map
	local BACKDROP = { bgFile = [[Interface\Tooltips\UI-Tooltip-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
	viewer = CreateFrame("Frame", "ShaggyMapsPicture", parent)
	viewer:SetAllPoints(map)
	viewer:SetFrameLevel(parent:GetFrameLevel() + 20)
	viewer:Hide()
	viewer.back = viewer:CreateTexture(nil, "BACKGROUND")
	viewer.back:SetAllPoints()
	viewer.back:SetTexture(0, 0, 0, 0.93)
	viewer.picture = viewer:CreateTexture(nil, "ARTWORK")
	viewer.picture:SetPoint("CENTER", SIDE / 2, 0)

	-- the column at the left: the dungeon, its parts, and the key
	local side = CreateFrame("Frame", nil, viewer)
	side:SetPoint("TOPLEFT", 0, 0)
	side:SetPoint("BOTTOMLEFT", 0, 0)
	side:SetWidth(SIDE)
	side:SetBackdrop(BACKDROP)
	side:SetBackdropColor(0, 0, 0, 0.88)
	side:EnableMouse(true)
	viewer.side = side
	viewer.title = side:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	viewer.title:SetPoint("TOPLEFT", 10, -12)
	viewer.title:SetWidth(SIDE - 40)
	viewer.title:SetJustifyH("LEFT")
	viewer.levels = side:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	viewer.levels:SetPoint("TOPLEFT", 10, -64)
	local x = CreateFrame("Button", nil, side, "UIPanelCloseButton")
	x:SetPoint("TOPRIGHT", 2, 2)
	x:SetScript("OnClick", function() viewer:Hide() end)
	viewer.buttons = {}
	for i = 1, 6 do
		local b = CreateFrame("Button", nil, side, "UIPanelButtonTemplate")
		b:SetWidth(136) b:SetHeight(26)
		b:SetPoint("TOPLEFT", 8 + ((i - 1) % 2) * 138, -92 - math.floor((i - 1) / 2) * 28)
		b:SetScript("OnClick", function() Page(i) end)
		if ShaggySkin and ShaggySkin.Apply then pcall(ShaggySkin.Apply, nil, "button", b, true) end
		viewer.buttons[i] = b
	end
	viewer.rows = {}
	for k = 1, LINES do
		local row = CreateFrame("Button", nil, side)
		row:SetHeight(LINE)
		row.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		row.text:SetPoint("LEFT", 2, 0)
		row.text:SetPoint("RIGHT", 0, 0)
		row.text:SetHeight(LINE)
		row.text:SetJustifyH("LEFT")
		Small(row.text, 13)
		local hi = row:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 1, 1, 0.1)
		row:SetScript("OnClick", function(self) if self.who then Loot(self.who, self.label) end end)
		row:SetScript("OnEnter", function(self)
			if not self.who then return end
			local t = SM.Tip()
			t:SetOwner(self, "ANCHOR_RIGHT")
			t:SetText(self.label)
			t:AddLine("Click: what it drops", 0.6, 0.6, 0.6)
			t:Show()
		end)
		row:SetScript("OnLeave", function() SM.Tip():Hide() end)
		viewer.rows[k] = row
	end
	side:EnableMouseWheel(true)
	side:SetScript("OnMouseWheel", function(self, delta) viewer.offset = (viewer.offset or 0) - delta * 3 Legend() end)
	viewer.more = side:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	viewer.more:SetPoint("BOTTOMLEFT", 10, 56)
	local all = CreateFrame("Button", nil, side, "UIPanelButtonTemplate")
	all:SetWidth(SIDE - 20) all:SetHeight(26)
	all:SetPoint("BOTTOMLEFT", 10, 24)
	all:SetText("All dungeons")
	all:SetScript("OnClick", function() viewer:Hide() SM.ToggleDungeons() end)
	if ShaggySkin and ShaggySkin.Apply then pcall(ShaggySkin.Apply, nil, "button", all, true) end
	local credit = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	credit:SetPoint("BOTTOMLEFT", 10, 8)
	credit:SetText("Map and key from Atlas, by Dan Gilbert")

	-- what a boss drops: at the right
	local loot = CreateFrame("Frame", nil, viewer)
	loot:SetPoint("TOPRIGHT", -4, -40)
	loot:SetPoint("BOTTOMRIGHT", -4, 30)
	loot:SetWidth(LOOT_W)
	loot:SetFrameLevel(viewer:GetFrameLevel() + 5)
	loot:SetBackdrop(BACKDROP)
	loot:SetBackdropColor(0, 0, 0, 0.94)
	loot:EnableMouse(true)
	loot:Hide()
	viewer.loot = loot
	loot.title = loot:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	loot.title:SetPoint("TOPLEFT", 10, -10)
	loot.title:SetWidth(LOOT_W - 44) loot.title:SetHeight(22)
	loot.title:SetJustifyH("LEFT")
	local lx = CreateFrame("Button", nil, loot, "UIPanelCloseButton")
	lx:SetPoint("TOPRIGHT", 2, 2)
	lx:SetScript("OnClick", function() loot:Hide() loot.who = nil Legend() end)
	loot.tabs = {}
	for k = 1, 4 do
		local b = CreateFrame("Button", nil, loot, "UIPanelButtonTemplate")
		b:SetWidth(94) b:SetHeight(24)
		b:SetPoint("TOPLEFT", 8 + (k - 1) * 96, -36)
		b:SetScript("OnClick", function() loot.set, loot.offset = k, 0 LootPaint() end)
		if ShaggySkin and ShaggySkin.Apply then pcall(ShaggySkin.Apply, nil, "button", b, true) end
		loot.tabs[k] = b
	end
	loot.rows = {}
	for k = 1, LOOT_ROWS do
		local row = CreateFrame("Button", nil, loot)
		row:SetHeight(LOOT_ROW)
		row:SetPoint("TOPLEFT", 8, -64 - (k - 1) * LOOT_ROW)
		row:SetPoint("RIGHT", -8, 0)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetWidth(LOOT_ROW - 3) row.icon:SetHeight(LOOT_ROW - 3)
		row.icon:SetPoint("LEFT", 0, 0)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.chance = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		row.chance:SetPoint("RIGHT", 0, 0)
		row.chance:SetWidth(52)
		row.chance:SetJustifyH("RIGHT")
		row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		row.name:SetPoint("LEFT", LOOT_ROW + 3, 0)
		row.name:SetPoint("RIGHT", row.chance, "LEFT", -4, 0)
		row.name:SetHeight(LOOT_ROW)
		row.name:SetJustifyH("LEFT")
		Small(row.name, 13)
		local hi = row:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 1, 1, 0.1)
		row:RegisterForClicks("LeftButtonUp")
		row:SetScript("OnEnter", function(self)
			if not self.id then return end
			local t = SM.Tip()
			t:SetOwner(self, "ANCHOR_LEFT")
			t:SetHyperlink("item:" .. self.id)
			t:Show()
		end)
		row:SetScript("OnLeave", function() SM.Tip():Hide() end)
		row:SetScript("OnClick", function(self)
			if not self.id then return end
			local _, link = GetItemInfo(self.id)
			if not link then return end
			if IsControlKeyDown() and DressUpItemLink then DressUpItemLink(link)
			elseif IsShiftKeyDown() and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
		end)
		loot.rows[k] = row
	end
	loot:EnableMouseWheel(true)
	loot:SetScript("OnMouseWheel", function(self, delta) self.offset = (self.offset or 0) - delta * 3 LootPaint() end)
	loot.more = loot:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	loot.more:SetPoint("BOTTOMLEFT", 10, 8)

	-- (the mouse wheel over the picture turns the pages)
	viewer:EnableMouseWheel(true)
	viewer:SetScript("OnMouseWheel", function(self, delta) if not self.game then Page(self.page - delta) end end)
	viewer:SetScript("OnHide", function(self) self.loot:Hide() self.loot.who = nil end)
	-- (the game's own map of a dungeon: when the map goes on to something else, the list goes)
	viewer:RegisterEvent("WORLD_MAP_UPDATE")
	viewer:SetScript("OnEvent", function(self)
		if self.game and self:IsShown() and GetCurrentMapAreaID and GetCurrentMapAreaID() - 1 ~= self.game then self:Hide() end
		Marks()           -- (another floor: its own numbers)
		if self:IsShown() then Place() end
	end)
	return viewer
end

function SM.HasMap(map)
	local d = D.dungeons[map]
	return d and (d[5] or (SM.pictures and SM.pictures[map])) and true or false
end

-- inside: you are in it, and the map (if the game has one) shows it already, on your floor
function SM.ShowDungeon(map, inside)
	local d = D.dungeons[map]
	if not d then return false end
	local pages = SM.pictures and SM.pictures[map]
	if not d[5] and not pages then
		SM.Print(("there is no map of %s."):format(d[1]))
		return false
	end
	if rawget(_G, "WorldMapFrame") and not WorldMapFrame:IsShown() then
		if InCombatLockdown() and WorldMapFrame:IsProtected() then SM.Print("the map cannot be opened from here in combat.") return false end
		ShowUIPanel(WorldMapFrame)
	end
	here:Hide()
	if panel then panel:Hide() end
	local v = Viewer()
	-- (the part that was looked at last in the same dungeon)
	local page = inside and v.map == map and v.page or 1
	v:Hide()
	v.map, v.game, v.pages = map, d[5] or nil, (not d[5]) and pages or {}
	if d[5] and not inside then SetMapByID(d[5]) end
	v.title:SetText(d[1])
	v.levels:SetText((d[4] and "Raid" or "Dungeon") .. ((SM.Levels(d[2], d[3]) and ("  " .. SM.Levels(d[2], d[3]))) or ""))
	-- its own map (Northrend): only the column of bosses, and the map stays in use beside it
	if v.game then v.back:Hide() v.picture:Hide() else v.back:Show() v.picture:Show() end
	v:EnableMouse(not v.game)
	v:Show()
	Place()
	local side = WorldMapDetailFrame:GetHeight() - 8
	v.picture:SetWidth(side) v.picture:SetHeight(side)
	Page(page)
	return true
end

-- ---- the map opened inside a dungeon: that dungeon's page ------------------------------------------
local byName
local function DungeonHere()
	local _, kind = IsInInstance()
	if kind ~= "party" and kind ~= "raid" then return nil end
	if not byName then
		byName = {}
		for map, d in pairs(D.dungeons) do byName[d[1]] = map end
	end
	return byName[GetInstanceInfo() or ""]
end
-- which map is up, to tell whether something else was looked for in the meantime
local function Up() return (GetCurrentMapAreaID() or 0) .. ":" .. (GetCurrentMapContinent() or 0) .. ":" .. (GetCurrentMapZone() or 0) end
here:SetScript("OnUpdate", function(self)
	self:Hide()
	local map = DungeonHere()
	if not map or not SM.HasMap(map) or not WorldMapFrame:IsShown() or Up() ~= self.up then return end
	local own = D.dungeons[map][5]
	if own and GetCurrentMapAreaID() - 1 ~= own then return end
	SM.ShowDungeon(map, true)
end)
local function Opened()
	if not SM.DB().inDungeon or not DungeonHere() then return end
	here.up = Up()
	here:Show()
end

local WHERE = { "Classic", "Outland", "Northrend" }

local function Create()
	if panel or not rawget(_G, "WorldMapFrame") then return end
	-- a column for each part of the world: its dungeons, then its raids
	local lists = {}
	for c, where in ipairs(WHERE) do lists[c] = { {}, {} } end
	for map, d in pairs(D.dungeons) do
		for c, where in ipairs(WHERE) do
			if d[6] == where then tinsert(lists[c][d[4] and 2 or 1], map) end
		end
	end
	local tallest = 0
	for _, pair in ipairs(lists) do
		for _, l in ipairs(pair) do
			table.sort(l, function(a, b)
				local x, y = D.dungeons[a], D.dungeons[b]
				if x[2] ~= y[2] then return x[2] < y[2] end
				return x[1] < y[1]
			end)
		end
		tallest = math.max(tallest, #pair[1] + #pair[2])
	end
	local ROW, COL = 17, 262
	panel = CreateFrame("Frame", "ShaggyMapsDungeons", WorldMapFrame)
	panel:SetFrameStrata("FULLSCREEN_DIALOG")
	panel:SetWidth(COL * #WHERE + 28) panel:SetHeight(tallest * ROW + 104)
	panel:SetPoint("CENTER", SM.Over(), "CENTER", 0, 0)
	panel:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	panel:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
	panel:EnableMouse(true)
	panel:Hide()
	local x = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	x:SetPoint("TOPRIGHT", 0, 0)
	for c, pair in ipairs(lists) do
		local left = 14 + (c - 1) * COL
		local head = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
		head.skinSize = 18
		head:SetPoint("TOPLEFT", left, -14)
		head:SetText(WHERE[c])
		local y = -40
		for kind, list in ipairs(pair) do
			if kind == 2 and #list > 0 then
				local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
				sub.skinSize = 15
				sub:SetPoint("TOPLEFT", left, y - 8)
				sub:SetText("Raids")
				y = y - 30
			end
			for _, map in ipairs(list) do
				local d = D.dungeons[map]
				local has = SM.HasMap(map)
				local r = CreateFrame("Button", nil, panel)
				r:SetWidth(COL - 10) r:SetHeight(ROW)
				r:SetPoint("TOPLEFT", left - 2, y)
				r.name = r:CreateFontString(nil, "ARTWORK", has and "GameFontHighlight" or "GameFontDisable")
				r.name.skinSize = 13
				r.name:SetPoint("LEFT", 2, 0)
				r.name:SetWidth(COL - 64) r.name:SetHeight(ROW)
				r.name:SetJustifyH("LEFT")
				r.name:SetText(d[1])
				r.level = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
				r.level.skinSize = 12
				r.level:SetPoint("RIGHT", -4, 0)
				r.level:SetText(SM.Levels(d[2], d[3]) or "")
				if has then
					local hi = r:CreateTexture(nil, "HIGHLIGHT")
					hi:SetAllPoints()
					hi:SetTexture(1, 1, 1, 0.1)
					r:SetScript("OnClick", function() SM.ShowDungeon(map) end)
				end
				y = y - ROW
			end
		end
	end
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, panel) end
end

function SM.ToggleDungeons()
	if not rawget(_G, "WorldMapFrame") then return end
	if not WorldMapFrame:IsShown() then
		if InCombatLockdown() and WorldMapFrame:IsProtected() then SM.Print("the map cannot be opened from here in combat.") return end
		ShowUIPanel(WorldMapFrame)
	end
	here:Hide()
	Create()
	if not panel then return end
	if panel:IsShown() then panel:Hide() else panel:Show() end
end

-- the buttons on the map
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
	if not rawget(_G, "WorldMapFrame") or button then return end
	-- (the map closed: the list of dungeons and a dungeon's picture close with it, and are not there when it opens again)
	WorldMapFrame:HookScript("OnShow", Opened)
	WorldMapFrame:HookScript("OnHide", function()
		here:Hide()
		if panel then panel:Hide() end
		if viewer then viewer:Hide() end
	end)
	local parent = SM.Over()
	local function Make(text, w, click, tip)
		local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
		b:SetWidth(w) b:SetHeight(20)
		b:SetFrameLevel(parent:GetFrameLevel() + 9)
		b:SetText(text)
		b:SetScript("OnClick", click)
		b:SetScript("OnEnter", function(self)
			SM.Tip():SetOwner(self, "ANCHOR_BOTTOMLEFT")
			SM.Tip():SetText(text)
			SM.Tip():AddLine(tip, 1, 1, 1, true)
			SM.Tip():Show()
		end)
		b:SetScript("OnLeave", function() SM.Tip():Hide() end)
		if ShaggySkin and ShaggySkin.Apply then pcall(ShaggySkin.Apply, nil, "button", b, true) end
		return b
	end
	-- (each hangs on the one to its right: a button grows with its words, and the space between them stays the same)
	local GAP = 5
	button = Make("Dungeons", 84, function() SM.ToggleDungeons() end, "A map of every dungeon and raid.")
	local quests
	if SM.ToggleFinder then
		quests = Make("Quests", 74, function() SM.ToggleFinder() end, "What each zone still has for you, the chain a quest is in, and any quest by its name.")
	end
	local options = Make("Options", 74, function() ShaggyMaps_Toggle() end, "What ShaggyMaps shows on the map: herbs, ore, fishing pools and the rest.")
	options:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, -6)
	local rares = SM.ToggleRareList and Make("Rares", 74, function() SM.ToggleRareList() end, "The rare creatures of every zone, each with a tick: unticked, it sounds no alert and has no skull on the map.")
	if rares then rares:SetPoint("RIGHT", options, "LEFT", -GAP, 0) end
	if quests then quests:SetPoint("RIGHT", rares or options, "LEFT", -GAP, 0) end
	button:SetPoint("RIGHT", quests or rares or options, "LEFT", -GAP, 0)
end)
