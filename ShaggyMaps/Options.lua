--[[
	ShaggyMaps: the settings window (/smaps).
]]
local SM = ShaggyMaps
local win, checks, cycles, sliders = nil, {}, {}, {}
local MODE = { "auto", "on", "off" }
local MODE_NAME = { auto = "When I have the skill", on = "Always", off = "Never" }

local function Tip(owner, title, text)
	SM.Tip():SetOwner(owner, "ANCHOR_TOP")
	SM.Tip():SetText(title)
	if text then SM.Tip():AddLine(text, 1, 1, 1, true) end
	SM.Tip():Show()
end

local column = 0          -- (where the column being filled starts)
local host                -- (the page being filled)
-- a setting by its key; "people.world" is the one called world in db.people
local function Get(key)
	local t, k = key:match("^(.-)%.(.+)$")
	if t then return SM.DB()[t][k] end
	return SM.DB()[key]
end
local function Set(key, v)
	local t, k = key:match("^(.-)%.(.+)$")
	if t then SM.DB()[t][k] = v else SM.DB()[key] = v end
end
local function Check(y, key, label, tip)
	local c = CreateFrame("CheckButton", nil, host, "UICheckButtonTemplate")
	c:SetWidth(24) c:SetHeight(24)
	c:SetPoint("TOPLEFT", 14 + column, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	c.label.skinSize = 14
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	c.key = key
	c:SetScript("OnClick", function(self) Set(key, self:GetChecked() and true or false) SM.Refresh() if SM.Q then SM.Q.Again() end if SM.TrackerRefresh then SM.TrackerRefresh() end end)
	if tip then
		c:SetScript("OnEnter", function(self) Tip(self, label, tip) end)
		c:SetScript("OnLeave", function() SM.Tip():Hide() end)
	end
	checks[#checks + 1] = c
	return c
end

local function Refresh()
	if not win then return end
	for _, c in ipairs(checks) do c:SetChecked(Get(c.key) and true or false) end
	for _, b in ipairs(cycles) do b:Sync() end
	for _, l in ipairs(sliders) do l:Sync() end
end

-- the marks themselves, shown beside the bar that sizes them: { picture, its part (left, right, top, bottom), color }.
-- wide: what they measure at 100%. on: what they are drawn on (they are shown as large as they are there)
local SAMPLE = {
	node = { wide = 12, on = "ShaggyMapsOver", pics = function()
		local out = {}
		for _, f in ipairs({ [[INV_Misc_Flower_02]], [[INV_Ore_Copper_01]], [[Trade_Fishing]] }) do out[#out + 1] = { [[Interface\Icons\]] .. f, 0.08, 0.92, 0.08, 0.92 } end
		return out
	end },
	quest = { wide = 18, on = "ShaggyMapsOver", pics = function() return SM.Q and { SM.Q.ICON.take, SM.Q.ICON.hand, SM.Q.ICON.daily, SM.Q.ICON.again } or {} end },
	todo = { wide = 16.2, on = "ShaggyMapsOver", pics = function() return SM.Q and { SM.Q.JOB.c, SM.Q.JOB.i, SM.Q.GEAR } or {} end },
	door = { wide = 18, on = "ShaggyMapsOver", pics = function() return { { SM.DoorIcon[false], 0.08, 0.92, 0.08, 0.92 }, { SM.DoorIcon[true], 0.08, 0.92, 0.08, 0.92 } } end },
	group = { wide = 8.4, on = "Minimap", pics = function()
		local out = {}
		for _, class in ipairs({ "PALADIN", "MAGE", "HUNTER" }) do out[#out + 1] = { [[Interface\AddOns\ShaggyMaps\Dot]], 0, 1, 0, 1, RAID_CLASS_COLORS[class] } end
		return out
	end },
	people = { wide = 15, on = "ShaggyMapsOver", pics = function()
		if not SM.S then return {} end
		return { SM.S.Icon("C", "8"), SM.S.Icon("P", "Alchemy"), SM.S.Icon("F") }
	end },
	rare = { wide = 16, on = "ShaggyMapsOver", pics = function() return { { [[Interface\TargetingFrame\UI-TargetingFrame-Skull]], 0, 1, 0, 1 } } end },
	arrow = { wide = 64, on = "UIParent", pics = function() return { { [[Interface\AddOns\ShaggyMaps\Arrow]], 0, 1 / 16, 0, 1 / 8, { r = 0.1, g = 1, b = 0.1 } } } end },
}
local function Sample(l, kind)
	local s = SAMPLE[kind]
	if not s then return end
	if not l.samples then
		l.samples = {}
		for i, p in ipairs(s.pics()) do
			local t = CreateFrame("Frame", nil, l)
			t.tex = t:CreateTexture(nil, "ARTWORK")
			t.tex:SetAllPoints()
			t.pic = p
			-- (from the bar to the left)
			if i == 1 then t:SetPoint("RIGHT", l, "LEFT", -8, 0) else t:SetPoint("RIGHT", l.samples[i - 1], "LEFT", -2, 0) end
			t.big = p.big or 1
			l.samples[i] = t
		end
	end
	local on = rawget(_G, s.on)
	local fit = on and on:GetEffectiveScale() / l:GetEffectiveScale() or 1
	local wide = math.min(44, s.wide * SM.Size(kind) * fit)
	for _, t in ipairs(l.samples) do SM.Paint(t, t.pic, wide * t.big) end
end

-- how large one kind of mark is, in percent of its own size
local function Size(y, kind, label, tip)
	local name = "ShaggyMapsSize" .. kind
	local l = CreateFrame("Slider", name, host, "OptionsSliderTemplate")
	-- (a little in from the left: the marks are shown there)
	l:SetWidth(280) l:SetHeight(16)
	l:SetPoint("TOPLEFT", 48 + column, y)
	l:SetMinMaxValues(50, 200)
	l:SetValueStep(5)
	l.text = _G[name .. "Text"]
	if l.text then l.text.skinSize = 14 end
	local low, high = _G[name .. "Low"], _G[name .. "High"]
	if low then low:SetText("") end
	if high then high:SetText("") end
	local function Say(v) if l.text then l.text:SetText(label .. ": " .. v .. "%") end end
	l:SetScript("OnValueChanged", function(self, v)
		v = math.floor(v / 5 + 0.5) * 5
		Say(v)
		if self.busy or math.abs(SM.Size(kind) - v / 100) < 0.001 then return end
		SM.DB().sizes[kind] = v / 100
		Sample(self, kind)
		SM.Refresh()
		if SM.TrackerRefresh and (kind == "track" or kind == "arrow") then SM.TrackerRefresh() end
	end)
	-- (the wheel turns it a step, a right-click sets it back)
	l:EnableMouseWheel(true)
	l:SetScript("OnMouseWheel", function(self, d) self:SetValue(math.max(50, math.min(200, self:GetValue() + d * 5))) end)
	l:SetScript("OnMouseUp", function(self, mouse) if mouse == "RightButton" then self:SetValue(100) end end)
	l:SetScript("OnEnter", function(self) Tip(self, label, tip .. " Right-click: back to 100%.") end)
	l:SetScript("OnLeave", function() SM.Tip():Hide() end)
	l.Sync = function(self)
		local v = math.floor(SM.Size(kind) * 100 + 0.5)
		self.busy = true
		self:SetValue(v)
		self.busy = nil
		Say(v)
		Sample(self, kind)
	end
	sliders[#sliders + 1] = l
	return l
end

local pages, tabs = {}, {}
local function Turn(n)
	for i, p in ipairs(pages) do if i == n then p:Show() else p:Hide() end end
	for i, b in ipairs(tabs) do b:SetAlpha(i == n and 1 or 0.55) end
	SM.optionsPage = n
end

local function Create()
	win = CreateFrame("Frame", "ShaggyMapsWindow", UIParent)
	win:SetWidth(770) win:SetHeight(584)
	win:SetPoint("CENTER", 0, 40)
	win:SetFrameStrata("FULLSCREEN_DIALOG")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	win:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win:Hide()
	tinsert(UISpecialFrames, "ShaggyMapsWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyMaps")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	-- the frame around the settings, the same for all pages
	local box = CreateFrame("Frame", nil, win)
	box:SetPoint("TOPLEFT", 6, -39) box:SetPoint("BOTTOMRIGHT", -6, 32)
	box:SetFrameLevel(win:GetFrameLevel() + 1)
	box:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	box:SetBackdropColor(0.05, 0.05, 0.05, 0.6)
	-- the pages, and a button for each
	local PAGES = { "The map", "Nodes", "NPCs", "Quests", "Rares" }
	for i, text in ipairs(PAGES) do
		pages[i] = CreateFrame("Frame", nil, win)
		pages[i]:SetAllPoints()
		pages[i]:SetFrameLevel(win:GetFrameLevel() + 2)
		local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
		b:SetWidth(88) b:SetHeight(22)
		b:SetText(text)
		b:SetScript("OnClick", function() Turn(i) end)
		tabs[i] = b
	end
	-- (at the right, beside the cross; each hangs on the next, so that the space between them is the same)
	for i, b in ipairs(tabs) do
		if tabs[i + 1] then b:SetPoint("RIGHT", tabs[i + 1], "LEFT", -8, 0) else b:SetPoint("TOPRIGHT", -44, -12) end
	end
	local y
	local function Head(text)
		local h = host:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		h.skinSize = 16
		h:SetPoint("TOPLEFT", 16 + column, y)
		h:SetText(text)
		y = y - 22
	end
	-- a button that goes from one choice to the next
	local function Cycle(text, names, order, get, set, tip)
		local label = host:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		label.skinSize = 14
		label:SetPoint("TOPLEFT", 20 + column, y - 4)
		label:SetText(text)
		local b = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
		b:SetWidth(190) b:SetHeight(22)
		b:SetPoint("TOPRIGHT", host, "TOPLEFT", 352 + column, y)
		b.Sync = function(self) self:SetText(names[get()]) end
		b:SetScript("OnClick", function()
			local at = 1
			for i, m in ipairs(order) do if m == get() then at = i end end
			set(order[at % #order + 1])
			Refresh()
			SM.Refresh()
		end)
		if tip then
			b:SetScript("OnEnter", function(self) Tip(self, text, tip) end)
			b:SetScript("OnLeave", function() SM.Tip():Hide() end)
		end
		cycles[#cycles + 1] = b
		y = y - 26
	end

	-- ---- the map ----
	host, column, y = pages[1], 0, -50
	Head("The map")
	Check(y, "zoneInfo", "A zone's levels, fishing skill and dungeons under its name", "On a continent's map, for the zone the mouse is on.") y = y - 26
	Check(y, "doors", "Mark the way into each dungeon", "A click on the mark opens the dungeon's own map, where the game has one.") y = y - 26
	Check(y, "inDungeon", "In a dungeon: its own map and what its bosses drop", "Opening the map inside a dungeon or raid shows its bosses beside the map. Classic and Outland ones, of which the game has no map, show a picture.") y = y - 26
	Check(y, "coords", "Where I am and where the mouse is, in numbers") y = y - 26
	Check(y, "mapSmooth", "The map's corner follows the mouse smoothly", "On: pulling the map's corner makes it any size, and the corner stays under the mouse. Off: as it was before, in steps.") y = y - 26
	Check(y, "keep", "The open map stays on the zone I look at", "Other addons can throw the open map back to where you stand. On: that is undone at once.") y = y - 26
	Check(y, "blips", "My group moves smoothly on the minimap", "On: a dot in the color of the class for each, moved all the time. Off: the game's own marks, which move about once a second.") y = y - 26
	Check(y, "meDot", "The same for me, instead of the game's arrow", "Your own dot in the color of your class, with a small pointer to where you look.") y = y - 26
	Check(y, "wheel", "The mouse wheel zooms the minimap", "With the mouse over it: up is nearer, down is further.") y = y - 26
	Check(y, "mapWheel", "The mouse wheel zooms the map", "Towards where the mouse is. Hold the left button to pull the map about while it is near. The window stays as large as it is.")

	column, y = 400, -50
	Head("Size of the marks")
	y = y - 18
	Size(y, "door", "Dungeon entrances", "On the map.") y = y - 37
	Size(y, "group", "My group on the minimap", "The dots of your party or raid, and yours.")

	-- a line of small words at the foot of a page
	local function Note(text)
		local note = host:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		note.skinSize = 12
		note:SetPoint("BOTTOMLEFT", 16, 14)
		note:SetPoint("RIGHT", -16, 0)
		note:SetJustifyH("LEFT")
		note:SetText(text)
	end

	-- ---- nodes: herbs, ore, fishing pools, gas clouds ----
	host, column, y = pages[2], 0, -50
	Head("Nodes")
	Check(y, "world", "On the world map")
	column = 190
	Check(y, "mini", "On the minimap")
	column, y = 0, y - 30
	for _, letter in ipairs(SM.LETTERS) do
		Cycle(SM.LETTER_NAME[letter], MODE_NAME, MODE, function() return SM.DB().show[letter] end, function(v) SM.DB().show[letter] = v end)
	end
	y = y - 4
	Check(y, "onlyCan", "Only what my skill is high enough for", "Herbs, ore and gas clouds: the skill the node asks. Fishing pools: the skill at which nothing gets away in that zone.")
	column, y = 400, -50
	Head("Size of the marks")
	y = y - 18
	Size(y, "node", "Herbs, ore, pools and gas clouds", "On the map and the minimap.")
	Note("One kind of node: /smaps hide <its name>, /smaps show <its name>.")

	-- ---- people: trainers, flight masters and what a town has ----
	host, column, y = pages[3], 0, -50
	if SM.S then
		Head("Trainers, flight masters, towns")
		Check(y, "people.world", "On the world map")
		column = 190
		Check(y, "people.mini", "On the minimap")
		column, y = 0, y - 30
		local function Of(k) return function() return SM.DB().people[k] end, function(v) SM.DB().people[k] = v end end
		local get, set = Of("C")
		Cycle("Class trainers", { mine = "My class", all = "All", off = "Never" }, { "mine", "all", "off" }, get, set, "For a hunter, those who teach pets too.")
		get, set = Of("P")
		Cycle("Professions", { mine = "My professions", all = "All", off = "Never" }, { "mine", "all", "off" }, get, set, "All: riding and weapons too.")
		get, set = Of("F")
		Cycle("Flight masters", { all = "All", new = "Not discovered yet", off = "Never" }, { "all", "new", "off" }, get, set, "Which you have is learned when you open a flight map, once on each continent. Those you miss are green.")
		-- (each of the others has a switch)
		y = y - 2
		for i, p in ipairs(SM.S.PLACES) do
			column = i % 2 == 1 and 0 or 190
			Check(y, "people." .. p[1], p[2], p[4])
			if i % 2 == 0 then y = y - 24 end
		end
		-- (beside the last one, the spirit healers)
		column = 190
		Check(y, "people.always", "... even when alive", "Spirit healers are shown all the time, and not only while you are dead.")
		y = y - 24
		column, y = 400, -50
		Head("Size of the marks")
		y = y - 18
		Size(y, "people", "Trainers, flight masters and the rest", "On the map and the minimap.")
		Note("The nearest: /smaps flight, mailbox, trainer, mining ...")
	end

	-- ---- quests ----
	host, column, y = pages[4], 0, -50
	Head("Quests")
	Check(y, "quests", "Show quests", "Quests to take (!), to hand in (?), and where to do what your quests ask.") y = y - 26
	Check(y, "qWorld", "On the world map") y = y - 26
	Check(y, "qMini", "On the minimap") y = y - 26
	Check(y, "qMiniBang", "! and ? on the minimap", "Quests to take and to hand in on the minimap as well. Off at first: the game marks them there itself. Where to do your quests is shown on the minimap either way.") y = y - 26
	Check(y, "qTodo", "Where to do my quests", "A sword: whom to kill. A bag: where things to gather come from. A gear: something to use or a place to see.") y = y - 26
	Check(y, "qTips", "In tooltips", "Creatures, items and objects say which of your quests want them, and how many are left.") y = y - 26
	Check(y, "qParty", "My party in tooltips too", "Who in your party still needs it, and how many they have. They need ShaggyMaps; of the others it says only that they are on the quest.") y = y - 26
	Check(y, "qShare", "Tell my party how far my quests are", "For their tooltips. Nothing shows in chat."):HookScript("OnClick", function() if SM.ShareAll then SM.ShareAll() end end) y = y - 26
	Check(y, "qLow", "Show trivial quests", "Quests far below your level, those that are grey for you. They have a darker ! of their own.") y = y - 26
	Check(y, "qRepeat", "Repeatable quests", "Hand-ins without an end, such as Vrykul Bones: a blue ?. Dailies are always shown.") y = y - 32
	local back = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
	back:SetWidth(220) back:SetHeight(22)
	back:SetPoint("TOPLEFT", 18 + column, y)
	back:SetText("Show hidden quests again")
	back:SetScript("OnClick", function()
		SM.DB().qHide = {}
		if SM.Q then SM.Q.Again() end
	end)
	back:SetScript("OnEnter", function(self) Tip(self, "Show hidden quests again", "Those you hid with a right-click on the map.") end)
	back:SetScript("OnLeave", function() SM.Tip():Hide() end)
	y = y - 36
	Head("Tracker and arrow")
	Check(y, "qTrack", "Quest tracker", "The list at the side of the screen, in place of the game's own. Click a quest: on the map. Right-click: the arrow points to it.") y = y - 26
	Check(y, "qZone", "Tracker: only this zone's quests", "The tracker leaves out quests with nothing to do in the zone you are in.") y = y - 26
	Check(y, "qArrow", "Arrow", "Points to the quest you right-click in the tracker, to a mark you click on the map, or to a place: /way 45 60.") y = y - 26
	Check(y, "qNear", "The arrow finds the nearest quest by itself", "When you have not picked anything, it points to the nearest place where one of the tracked quests can be done.") y = y - 26
	Check(y, "qCorpse", "The arrow shows the way to my body") y = y - 26
	Check(y, "qLock", "Lock their places", "The tracker and the arrow cannot be dragged.")

	column, y = 400, -50
	Head("Sizes")
	y = y - 18
	Size(y, "quest", "Quests to take and to hand in", "The ! and ? on the map and the minimap.") y = y - 37
	Size(y, "todo", "Where to do my quests", "The swords, bags and gears on the map and the minimap.") y = y - 37
	Size(y, "track", "Quest tracker", "The list and the buttons beside it.") y = y - 37 - 24
	Size(y, "arrow", "Arrow", "The arrow and what is written under it.") y = y - 44
	Head("Quest barker")
	Check(y, "bark", "Tell others about my quests", "In chat, while you are in a group. Never in battlegrounds and arenas.") y = y - 28
	Cycle("Who", { party = "Party", raid = "Party or raid", me = "Only me" }, { "party", "raid", "me" }, function() return SM.DB().barkTo end, function(v) SM.DB().barkTo = v end,
		"Party: in a raid, your own group of five. Only me: a line in your chat that nobody else sees.")
	Check(y, "bDone", "Quest complete", "All that a quest asks is done.") y = y - 26
	Check(y, "bStep", "Each part of a quest", "Eight of eight slain, all the pelts gathered, and so on.") y = y - 26
	Check(y, "bTake", "Quest taken") y = y - 26
	Check(y, "bIn", "Quest handed in") y = y - 26
	Check(y, "bSound", "A sound for me when a quest is complete", "A peon tells you that the work is done. Nobody else hears it.")

	-- ---- rare creatures ----
	host, column, y = pages[5], 0, -50
	SM.RareDB()
	Head("Rare creatures")
	Check(y, "rares.alert", "Alert when a rare of this zone is near", "A horn, its name on the screen, and a button that targets it.") y = y - 26
	Check(y, "rares.needed", "Only the rares I still need for an achievement", "Bloody Rare (Outland) and Frostbitten (Northrend). Everywhere else nothing sounds, and no skulls are on the map.") y = y - 26
	Check(y, "rares.words", "Its name in the middle of the screen") y = y - 26
	Check(y, "rares.mark", "Put a skull over the rare when I target it") y = y - 26
	Check(y, "rares.map", "Mark on the map where rares are found", "A small skull at each place a rare of the zone can be. The mouse over it names the rare.") y = y - 32
	Cycle("The horn", { [0] = "Silent", "Quiet", "Normal", "Loud" }, { 1, 2, 3, 0 }, function() return SM.RareDB().volume end, function(v) SM.RareDB().volume = v end)
	y = y - 8
	local function Push(text, x, click, tip)
		local b = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
		b:SetWidth(160) b:SetHeight(22)
		b:SetPoint("TOPLEFT", x, y)
		b:SetText(text)
		b:SetScript("OnClick", click)
		b:SetScript("OnEnter", function(self) Tip(self, text, tip) end)
		b:SetScript("OnLeave", function() SM.Tip():Hide() end)
	end
	Push("Choose...", 18, function() SM.ToggleRareList() end, "Every rare with a tick: unticked, a rare sounds no alert and has no skull on the map.")
	Push("Test", 190, function() SM.RareCommand("test") end, "What an alert looks and sounds like.")
	column, y = 400, -50
	Head("Size of the marks")
	y = y - 18
	Size(y, "rare", "Rares on the map", "The skulls where rares are found.")
	local tell = host:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	tell.skinSize = 12
	tell:SetPoint("BOTTOMLEFT", 16, 14)
	tell:SetPoint("RIGHT", -16, 0)
	tell:SetJustifyH("LEFT")
	tell:SetText("This zone's rares: /smaps rares.   A creature of your own to watch for: /smaps rare add <its name>.")
	column = 0
	Turn(pages[SM.optionsPage or 1] and SM.optionsPage or 1)

	win:SetScript("OnShow", Refresh)
	-- opened over the map, it closes with the map
	local map = rawget(_G, "WorldMapFrame")
	if map then map:HookScript("OnHide", function() if win:GetParent() == map then win:Hide() end end) end
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SM.ToggleOptions()
	if not win then Create() end
	if win:IsVisible() then win:Hide() return end
	-- (over the open world map only what belongs to the map is seen: the window is the map's while the map is open)
	local map = rawget(_G, "WorldMapFrame")
	local host = (map and map:IsShown()) and map or UIParent
	if win:GetParent() ~= host then
		win:SetParent(host)
		win:ClearAllPoints()
		win:SetPoint("CENTER", host, "CENTER", 0, 40)
	end
	-- (over the open map; else in the layer of the other windows)
	win:SetFrameStrata(host == map and "FULLSCREEN_DIALOG" or "HIGH")
	win:Show()
	Refresh()
end
