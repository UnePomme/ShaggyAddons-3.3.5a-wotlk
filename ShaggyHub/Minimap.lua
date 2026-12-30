--[[
	ShaggyHub: the minimap menu (new code by Shaggy; carried over from the ShaggyAIO pack's Shaggy Minimap Menu).

	Every addon's minimap button is tucked away behind one gear button on the minimap edge.
	  - Hover the gear: one list of all of them. Hover a line: that addon's own tooltip.
	    Click a line: the same as clicking its button (left and right click both pass through).
	  - Addons are switched on and off in the ShaggyHub window. A name in grey is off after the next reload, and a "Reload UI"
	    line appears at the bottom when something changed there.
	  - The Shaggy addons with a window of their own are listed too (click opens it), and the last line opens
	    the ShaggyHub window.
	  - Drag the gear around the minimap. Alt-click it to put the original buttons back (again to tuck them away).
	    /smm does the same.
]]
local H = ShaggyHub
if not H or H.minimap then return end
-- the ShaggyAIO pack has its own minimap menu: leave the minimap to it when it is loaded
if ShaggyMinimapButton then return end
H.minimap = true

local IGNORE = {
	MiniMapTracking = true, MiniMapTrackingButton = true, MiniMapMailFrame = true, MiniMapBattlefieldFrame = true,
	MiniMapWorldMapButton = true, MinimapZoomIn = true, MinimapZoomOut = true, GameTimeFrame = true,
	MiniMapLFGFrame = true, MiniMapVoiceChatFrame = true, TimeManagerClockButton = true, MinimapToggleButton = true,
	MiniMapInstanceDifficulty = true, MinimapZoneTextButton = true, MiniMapMeetingStoneFrame = true,
	MinimapBackdrop = true, MinimapCluster = true, ShaggyHubMinimapButton = true, MiniMapCompassRing = true,
}

local hidden = CreateFrame("Frame") hidden:Hide()
local entries, byButton = {}, {}
local seq = 0
local db

local function DB()
	ShaggyHubDB = type(ShaggyHubDB) == "table" and ShaggyHubDB or {}
	ShaggyHubDB.minimap = type(ShaggyHubDB.minimap) == "table" and ShaggyHubDB.minimap or { angle = 140 }
	local m = ShaggyHubDB.minimap
	-- (tucked away unless they were put back by hand; it was the other way round before 1.30, so what that saved does not count)
	if not m.chosen then m.collect = true end
	return m
end

local function Squash(s) return ((s or ""):lower():gsub("[^%a%d]", "")) end   -- one value

local function CleanName(name)
	name = name:gsub("^LibDBIcon10_", ""):gsub("MinimapButton", ""):gsub("MiniMapButton", "")
	name = name:gsub("Minimap", ""):gsub("MiniMap", ""):gsub("Button$", ""):gsub("Icon$", ""):gsub("Frame$", "")
	name = name:gsub("[_%-]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	return name ~= "" and name or "?"
end

local function IconOf(btn)
	if btn.icon and btn.icon.GetTexture and btn.icon:GetTexture() then return btn.icon:GetTexture() end
	for _, r in ipairs({ btn:GetRegions() }) do
		if r:GetObjectType() == "Texture" then
			local t = r:GetTexture()
			if type(t) == "string" then
				local l = t:lower()
				if not l:find("border") and not l:find("highlight") and not l:find("background") then return t end
			end
		end
	end
	return [[Interface\Icons\INV_Misc_QuestionMark]]
end

local function LooksLikeButton(f)
	local name = f:GetName()
	if not name or IGNORE[name] or byButton[f] then return false end
	if f:GetObjectType() ~= "Button" and f:GetObjectType() ~= "Frame" then return false end
	local function has(script) return f.HasScript and f:HasScript(script) and f:GetScript(script) end
	if not (has("OnClick") or has("OnMouseUp") or has("OnMouseDown")) then return false end
	-- map pins (Questie, TomTom, HereBeDragons...) also live on the minimap; buttons are the 24-40px round ones
	local l = name:lower()
	if l:find("^questieframe") or l:find("pin") or l:find("herebedragons") or l:find("tomtom.*waypoint") or l:find("arrow") then return false end
	local w, h = f:GetWidth(), f:GetHeight()
	return w >= 24 and w <= 40 and h >= 24 and h <= 40
end

local RENAME = { questie = "Questie Tracker", attunebroker = "Attune", healbotmm = "HealBot" }

-- ------------------------------------------------------------------------------------------------
-- which addon a line belongs to: the name the game knows it by, or its title
-- ------------------------------------------------------------------------------------------------
local addons   -- { name, key, tkey }
local function Addons()
	if addons then return addons end
	addons = {}
	for i = 1, GetNumAddOns() do
		local name, title = GetAddOnInfo(i)
		if name and not name:match("^Blizzard_") then
			local t = (title or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s*v[%d%.]+%s*$", "")
			addons[#addons + 1] = { name = name, key = Squash(name), tkey = Squash(t) }
		end
	end
	return addons
end

local function OwnerOf(label)
	local k = Squash(label)
	if k == "" then return nil end
	for _, a in ipairs(Addons()) do
		if a.key == k or a.tkey == k then return a.name end
	end
	-- "Questie Tracker" -> Questie, "AtlasLootFu" -> AtlasLoot: the longest addon name the label starts with
	local best, bestLen = nil, 3
	for _, a in ipairs(Addons()) do
		for _, ak in ipairs({ a.key, a.tkey }) do
			if #ak > bestLen and k:sub(1, #ak) == ak then best, bestLen = a.name, #ak end
		end
	end
	return best
end

local function IsOn(name)
	local _, _, _, enabled = GetAddOnInfo(name)
	return enabled and true or false
end

-- ------------------------------------------------------------------------------------------------
-- collecting the buttons
-- ------------------------------------------------------------------------------------------------
local function Add(btn, ldbName, ldbObject, holder)
	if byButton[btn] then return end
	local name = ldbName or CleanName(btn:GetName() or "?")
	name = RENAME[Squash(name)] or name
	local e = {
		button = btn, holder = holder, name = name,
		icon = (ldbObject and ldbObject.icon) or IconOf(btn),
		ldb = ldbObject,
		owner = OwnerOf(ldbName or name) or OwnerOf(btn:GetName() or ""),
	}
	byButton[btn] = e
	entries[#entries + 1] = e
end

local function Tuck(e)
	if e.tucked or e.window then return end
	e.tucked = true
	local f = e.holder or e.button
	e.oldParent = e.oldParent or f:GetParent()
	f:SetParent(hidden)
end

local function Untuck(e)
	if not e.tucked then return end
	e.tucked = nil
	local f = e.holder or e.button
	f:SetParent(e.oldParent or Minimap)
	f:Show()
end

-- a picture for each of the Shaggy addons: the game's own icons
local ICONS = {
	ShaggyAccounting = "INV_Misc_Coin_02", ShaggyAlert = "INV_Misc_Bell_01", ShaggyAuctions = "INV_Hammer_20", ShaggyBags = "INV_Misc_Bag_08",
	ShaggyAnalytics = "INV_Misc_Note_01", ShaggyBars = "Ability_Warrior_OffensiveStance", ShaggyBuffs = "Spell_Holy_GreaterBlessingofKings", ShaggyCalendar = "INV_Misc_PocketWatch_01", ShaggyDisenchant = "INV_Enchant_Disenchant",
	ShaggyGames = "INV_Misc_Dice_01", ShaggyGiveaways = "INV_Misc_Gift_01", ShaggyGuild = "INV_Shirt_GuildTabard_01", ShaggyJournal = "INV_Misc_Book_09", ShaggyLoot = "INV_Box_02", ShaggyMacro = "Trade_Engineering",
	ShaggyMail = "INV_Letter_15", ShaggyMaps = "INV_Misc_Map_01", ShaggyMessenger = "Ability_Warrior_RallyingCry", ShaggyOutfits = "INV_Chest_Cloth_17",
	ShaggyProfile = "INV_Misc_GroupLooking", ShaggyRaids = "INV_Misc_Head_Dragon_01", ShaggyRecipes = "INV_Scroll_03", ShaggyStats = "Spell_Holy_WordFortitude", ShaggyTalents = "Ability_Marksmanship",
	ShaggyTooltips = "INV_Misc_Spyglass_03", ShaggyTranslate = "INV_Misc_Book_06",
}

-- the Shaggy addons with a window of their own (and no minimap button): a line that opens it
local function AddWindows()
	for i = 1, GetNumAddOns() do
		local name, title = GetAddOnInfo(i)
		if name and name:match("^Shaggy") and name ~= "ShaggyHub" and IsAddOnLoaded(name) then
			local toggle = _G[name .. "_Toggle"]
			local have
			for _, e in ipairs(entries) do if e.owner == name then have = true end end
			if type(toggle) == "function" and not have then
				local t = (title or name):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s*v[%d%.]+%s*$", "")
				local e = { name = t, icon = [[Interface\Icons\]] .. (ICONS[name] or "INV_Misc_Gear_02"), window = toggle, owner = name,
					notes = GetAddOnMetadata(name, "Notes") }
				entries[#entries + 1] = e
			end
		end
	end
end

local function Scan()
	for i = #entries, 1, -1 do if entries[i].window then tremove(entries, i) end end
	local dbi = LibStub and LibStub("LibDBIcon-1.0", true)
	local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
	if dbi and dbi.objects then
		for name, btn in pairs(dbi.objects) do Add(btn, name, ldb and ldb:GetDataObjectByName(name)) end
	end
	for _, holder in ipairs({ Minimap, MinimapBackdrop, MinimapCluster }) do
		for _, child in ipairs({ holder:GetChildren() }) do
			if LooksLikeButton(child) then
				Add(child)
			elseif child:GetName() and not IGNORE[child:GetName()] then
				-- a holder frame with the real button inside (Recipe Radar, HealBot and other older addons)
				for _, inner in ipairs({ child:GetChildren() }) do
					if LooksLikeButton(inner) then Add(inner, nil, nil, child) break end
				end
			end
		end
	end
	AddWindows()
	for _, e in ipairs(entries) do
		seq = seq + (e.seq and 0 or 1)
		e.seq = e.seq or seq
		e.sortKey = tostring(e.name):lower() .. "\001" .. ("%06d"):format(e.seq)
	end
	table.sort(entries, function(a, b) return a.sortKey < b.sortKey end)
	for _, e in ipairs(entries) do
		if db.collect then Tuck(e) else Untuck(e) end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the gear on the minimap edge
-- ------------------------------------------------------------------------------------------------
local main = CreateFrame("Button", "ShaggyHubMinimapButton", Minimap)
main:SetWidth(31) main:SetHeight(31)
main:SetFrameStrata("MEDIUM")
main:SetFrameLevel(8)
main:RegisterForClicks("AnyUp")
main:RegisterForDrag("LeftButton")
main:SetHighlightTexture([[Interface\Minimap\UI-Minimap-ZoomButton-Highlight]])
local icon = main:CreateTexture(nil, "BACKGROUND")
icon:SetTexture([[Interface\Icons\INV_Misc_Gear_01]])
icon:SetWidth(20) icon:SetHeight(20)
icon:SetPoint("TOPLEFT", 7, -5)
icon:SetTexCoord(.08, .92, .08, .92)
local border = main:CreateTexture(nil, "OVERLAY")
border:SetTexture([[Interface\Minimap\MiniMap-TrackingBorder]])
border:SetWidth(53) border:SetHeight(53)
border:SetPoint("TOPLEFT")
main:Hide()

local function Place()
	local a = math.rad(db.angle or 140)
	local r = (Minimap:GetWidth() / 2) + 5
	main:ClearAllPoints()
	main:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

main:SetScript("OnDragStart", function(self)
	self:SetScript("OnUpdate", function()
		local mx, my = Minimap:GetCenter()
		local px, py = GetCursorPosition()
		local s = Minimap:GetEffectiveScale()
		db.angle = math.deg(math.atan2(py / s - my, px / s - mx))
		Place()
	end)
end)
main:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

-- ------------------------------------------------------------------------------------------------
-- the list
-- ------------------------------------------------------------------------------------------------
local ROW = 24
local list = CreateFrame("Frame", "ShaggyHubMinimapList", UIParent)
list:SetFrameStrata("FULLSCREEN_DIALOG")
list:SetBackdrop({ bgFile = [[Interface\Tooltips\UI-Tooltip-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
list:SetBackdropColor(0, 0, 0, .9)
list:SetBackdropBorderColor(.6, .6, .6)
list:EnableMouse(true)
list:Hide()
-- two frames in it, each with its name: the Shaggy addons, and all others
local function Box(words)
	local b = CreateFrame("Frame", nil, list)
	b:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]], tile = true, tileSize = 16, edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	b:SetBackdropColor(0, 0, 0, 0.25)
	b:SetBackdropBorderColor(0.6, 0.5, 0.35)
	b.shaggyNoDress = true
	b.title = list:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	b.title:SetText(words)
	b.title.skinSize = 18
	b.title:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 6, 2)
	return b
end
local mine, others = Box("ShaggyAddons"), Box("Other Addons")
local hint = list:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
hint.skinSize = 14
hint:SetText("Alt-click the gear: buttons back on the minimap.")
local rows = {}
local startState = {}   -- addon -> on when the game loaded
-- the command that opens a Shaggy addon: the last word of its notes ("... /sbags")
local function Command(owner)
	if type(owner) ~= "string" or not owner:find("^Shaggy") then return nil end
	return (" " .. (GetAddOnMetadata(owner, "Notes") or "")):match(".*%s(/%a+)")
end
local HUB_ENTRY = { name = "ShaggyHub", command = "/shaggyhub", icon = [[Interface\Icons\INV_Misc_Book_11]], hub = true }
local ERRORS_ENTRY = { name = "Errors", icon = [[Interface\Icons\INV_Misc_Note_01]], errors = true }
local RELOAD_ENTRY = { name = "|cffff8040Reload UI|r", command = "to apply the changes", icon = [[Interface\Icons\Spell_Holy_Resurrection]], reload = true }

local function Changed()
	for name, was in pairs(startState) do
		if IsOn(name) ~= was then return true end
	end
	return false
end

local function ShowAddonTooltip(row, e)
	GameTooltip:SetOwner(row, "ANCHOR_NONE")
	GameTooltip:SetPoint("TOPRIGHT", list, "TOPLEFT", -2, 0)
	if e.errors then
		GameTooltip:AddLine("Error log")
		GameTooltip:AddLine("Click: the errors addons ran into, with a report to copy", 1, 1, 1, true)
		GameTooltip:Show()
		return
	end
	if e.hub or e.reload or e.window then
		GameTooltip:AddLine(e.hub and "ShaggyHub" or e.reload and "Reload UI" or e.name)
		if e.notes then GameTooltip:AddLine(e.notes, .8, .8, .8, true) end
		GameTooltip:AddLine(e.hub and "Click: every Shaggy addon, its version, on/off and Open"
			or e.reload and "Click: reload the interface so that the changes take effect" or "Click: open its window", 1, 1, 1, true)
		GameTooltip:Show()
		return
	end
	local o = e.ldb
	if o and o.OnTooltipShow then
		o.OnTooltipShow(GameTooltip)
		GameTooltip:Show()
	elseif o and o.OnEnter then
		o.OnEnter(row)
	elseif e.button:GetScript("OnEnter") then
		-- the addon's own OnEnter usually anchors GameTooltip to its button; re-anchor afterwards
		local ok = pcall(e.button:GetScript("OnEnter"), e.button)
		if ok and GameTooltip:IsShown() then
			GameTooltip:ClearAllPoints()
			GameTooltip:SetPoint("TOPRIGHT", list, "TOPLEFT", -2, 0)
		end
	else
		GameTooltip:AddLine(e.name)
		GameTooltip:Show()
	end
end

local function HideAddonTooltip(e)
	if e and (e.hub or e.reload or e.window or e.errors) then GameTooltip:Hide() return end
	local o = e and e.ldb
	if o and o.OnLeave then pcall(o.OnLeave, list) end
	if e and not o and e.button and e.button:GetScript("OnLeave") then pcall(e.button:GetScript("OnLeave"), e.button) end
	GameTooltip:Hide()
end

local function ClickEntry(row, e, mouse)
	HideAddonTooltip(e)
	list:Hide()
	if e.reload then ReloadUI() return end
	if e.hub then ShaggyHub_Toggle() return end
	if e.errors then if ShaggyHubErrors_Toggle then ShaggyHubErrors_Toggle() end return end
	if e.window then
		local ok, err = pcall(e.window)
		if not ok then geterrorhandler()(err) end
		return
	end
	local o = e.ldb
	if o and o.OnClick then
		o.OnClick(row, mouse)
	elseif e.button:HasScript("OnClick") and e.button:GetScript("OnClick") then
		e.button:GetScript("OnClick")(e.button, mouse)
	else
		local down = e.button:HasScript("OnMouseDown") and e.button:GetScript("OnMouseDown")
		local up = e.button:HasScript("OnMouseUp") and e.button:GetScript("OnMouseUp")
		if down then pcall(down, e.button, mouse) end
		if up then up(e.button, mouse) end
	end
end

local Fill
local function Row(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, list)
	r:SetHeight(ROW)
	r:RegisterForClicks("AnyUp")
	r:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetWidth(18) r.icon:SetHeight(18)
	r.icon:SetPoint("LEFT", 4, 0)
	r.text = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	r.text.skinSize = 17
	-- under it, in grey, its command
	r.sub = r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	r.sub.skinSize = 12
	r.sub:SetPoint("LEFT", r.icon, "RIGHT", 6, -6)
	r:SetScript("OnEnter", function(self) if self.entry then ShowAddonTooltip(self, self.entry) end end)
	r:SetScript("OnLeave", function(self) if self.entry then HideAddonTooltip(self.entry) end end)
	r:SetScript("OnClick", function(self, mouse) if self.entry then ClickEntry(self, self.entry, mouse) end end)
	rows[i] = r
	return r
end

Fill = function()
	Scan()
	-- (the entries are in the order of the alphabet already; ShaggyHub itself takes its place among them)
	local shaggy, other, below = {}, {}, {}
	local placed
	for _, e in ipairs(entries) do
		local own = e.owner and e.owner:find("^Shaggy") or Squash(e.name):find("^shaggy")
		if own and not placed and e.name:lower() > "shaggyhub" then placed = true shaggy[#shaggy + 1] = HUB_ENTRY end
		tinsert(own and shaggy or other, e)
	end
	if not placed then shaggy[#shaggy + 1] = HUB_ENTRY end
	-- the error log, when something was caught this session
	local caught = ShaggyHubErrors and ShaggyHubErrors.Count and ShaggyHubErrors.Count() or 0
	if caught > 0 then
		ERRORS_ENTRY.name = "|cffff6060Errors (" .. caught .. ")|r"
		below[#below + 1] = ERRORS_ENTRY
	end
	if Changed() then below[#below + 1] = RELOAD_ENTRY end
	local n = 0
	for _, lines in ipairs({ other, shaggy, below }) do
		for _, e in ipairs(lines) do
			n = n + 1
			local r = Row(n)
			r.entry = e
			r.icon:SetTexture(e.icon)
			-- (an icon of the game without its own thin frame; a button's picture as it is)
			if type(e.icon) == "string" and e.icon:lower():find("^interface\\icons\\") then r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) else r.icon:SetTexCoord(0, 1, 0, 1) end
			r.text:SetText(e.name)
			local command = e.command or Command(e.owner)
			r.sub:SetText(command or "")
			r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, command and 5 or 0)
			-- switched off (loads no more after a reload): grey
			if e.owner and not IsOn(e.owner) then r.text:SetTextColor(.5, .5, .5) else r.text:SetTextColor(1, 1, 1) end
		end
	end
	for i = n + 1, #rows do rows[i]:Hide() end
	-- the Shaggy look first (it changes the font), then measured
	if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(list) end
	-- the two frames stand side by side (the others at the left), each in columns of up to 16 lines, so that a long list still fits on the screen
	local at, x, low = 0, 7, -8
	local function Put(lines, left, y, colW, perCol)
		for k = 1, #lines do
			local r = rows[at + k]
			r:SetFrameLevel(list:GetFrameLevel() + 3)
			r:ClearAllPoints()
			r:SetWidth(colW)
			r:SetPoint("TOPLEFT", left + math.floor((k - 1) / perCol) * colW, y - (k - 1) % perCol * ROW)
			r:Show()
		end
		at = at + #lines
	end
	for _, group in ipairs({ { others, other }, { mine, shaggy } }) do
		local box, lines = group[1], group[2]
		if #lines > 0 then
			local colW = math.max(130, box.title:GetStringWidth() + 6)
			for k = 1, #lines do colW = math.max(colW, rows[at + k].text:GetStringWidth() + 42) end
			local cols = math.ceil(#lines / 16)
			local perCol = math.ceil(#lines / cols)
			box:ClearAllPoints()
			box:SetPoint("TOPLEFT", x, -28)
			box:SetWidth(cols * colW + 12)
			box:SetHeight(perCol * ROW + 12)
			box:SetFrameLevel(list:GetFrameLevel() + 1)
			box:Show() box.title:Show()
			Put(lines, x + 6, -34, colW, perCol)
			x = x + cols * colW + 12 + 8
			low = math.min(low, -28 - perCol * ROW - 12)
		else box:Hide() box.title:Hide() end
	end
	low = low - 6
	if #below > 0 then
		Put(below, 13, low, 260, #below)
		low = low - #below * ROW - 4
	end
	hint:ClearAllPoints()
	hint:SetPoint("TOPLEFT", 12, low)
	list:SetWidth(math.max(x - 1, hint:GetStringWidth() + 24))
	list:SetHeight(-low + 22)
end

local function Open()
	Fill()
	list:ClearAllPoints()
	local x = main:GetCenter()
	if x and x > UIParent:GetWidth() / 2 then
		list:SetPoint("TOPRIGHT", main, "BOTTOMLEFT", 8, 8)
	else
		list:SetPoint("TOPLEFT", main, "BOTTOMRIGHT", -8, 8)
	end
	list:Show()
end

-- close once the mouse has left both the gear and the list for a moment
local away = 0
list:SetScript("OnUpdate", function(self, elapsed)
	if MouseIsOver(self) or MouseIsOver(main) then away = 0 return end
	away = away + elapsed
	if away > .4 then self:Hide() GameTooltip:Hide() end
end)
list:SetScript("OnShow", function() away = 0 end)
if ShaggySkin and ShaggySkin.Menu then ShaggySkin.Menu(list) end

local function Collect(on)
	db.collect, db.chosen = on, true
	Scan()
	DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyHub|r: minimap buttons " .. (db.collect and "tucked away." or "back on the minimap."))
end

main:SetScript("OnEnter", Open)
main:SetScript("OnClick", function(self, mouse)
	if IsAltKeyDown() then
		Collect(not db.collect)
	elseif list:IsShown() then
		list:Hide()
	else
		Open()
	end
end)

-- ------------------------------------------------------------------------------------------------
-- start: buttons appear at different times, so look again a few times
-- ------------------------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
	if _G.ShaggyMinimapButton then return end   -- the pack's menu came up after all
	db = DB()
	for _, a in ipairs(Addons()) do startState[a.name] = IsOn(a.name) end
	main:Show()
	Place()
	Scan()
	local t, n = 0, 0
	local function Look(self, elapsed)
		t = t + elapsed
		if t > 3 then
			t = 0 n = n + 1
			Scan()
			if n >= 4 then self:SetScript("OnUpdate", nil) end
		end
	end
	ev:SetScript("OnUpdate", Look)
	-- an addon that is loaded later on can bring a button too: look once more, a moment after it
	ev:UnregisterEvent("PLAYER_LOGIN")
	ev:RegisterEvent("ADDON_LOADED")
	ev:SetScript("OnEvent", function(self) t, n = 2, math.min(n, 3) self:SetScript("OnUpdate", Look) end)
end)

if not SlashCmdList["SHAGGYMINIMAP"] then
	SLASH_SHAGGYHUBMINIMAP1 = "/smm"
	SlashCmdList["SHAGGYHUBMINIMAP"] = function()
		db = db or DB()
		Collect(not db.collect)
	end
end
