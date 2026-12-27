--[[
	ShaggyLoot: looting, loot rolls and vendors (new code by Shaggy).
	It does jobs that XLoot by Xuerian, EasyLoot by Zaman and xMerchant by Nils Ruesch do, written fresh.

	  Fast loot     with the game's auto-loot on, every slot is taken the moment the loot window opens
	  Loot window   a compact list where your mouse is: icon, name in its quality colour, how many you already
	                carry, quest items marked. It stays away when fast loot empties the corpse anyway, and only
	                shows what was left behind (Window.lua)
	  Loot rolls    slim roll bars with Need / Greed / Disenchant / Pass, a timer, and who has picked what so far;
	                and rules that roll for you: by quality, and by item name (Rolls.lua)
	  Loot feed     when ticked, a floating list of what you received, with your new total, and the better items
	                your group gets (Feed.lua)
	  Vendors       the vendor's goods as one scrolling list with a search box: prices in gold, honor, tokens;
	                what you cannot use in red, recipes you know greyed out, how many you own (Merchant.lua)

	Settings: /sloot (or /shaggyloot). /sloot anchors shows the boxes that place the rolls and the feed.
	It wears the Shaggy look (skin\ShaggySkin.lua).
]]
-- the ShaggyAIO pack carries its own ShaggyLoot: with that one loaded, this copy stays out of the way
if ShaggyLoot then return end
ShaggyLoot = { standalone = true }
local SL = ShaggyLoot

local DEFAULTS = {
	fast = true,              -- take everything at once when auto-loot applies
	window = true,            -- our loot window in place of the game's
	atCursor = true,          -- it opens where the mouse is
	bopSolo = false,          -- alone: bind-on-pickup items are taken without asking
	have = true,              -- "you carry 12" on loot lines
	rolls = true,             -- our roll bars in place of the game's
	rollWide = 1, rollTall = 1, rollIcon = 1, rollText = 1,   -- their width and height, and how big the buttons and the text in them are
	rule = { [2] = "ask", [3] = "ask", [4] = "ask" },   -- per quality: ask, greed, de, pass
	ruleBoP = false,          -- the quality rules also roll on bind-on-pickup items
	confirmAuto = true,       -- an automatic roll that binds the item is confirmed without asking
	sayAuto = true,           -- automatic rolls are said in chat
	need = "", greed = "", pass = "",                   -- item names with a rule of their own
	feed = false, feedGroup = true, feedMoney = true,
	merchant = true, usableOnly = false,
	pos = {},
}

local function Fill(t, d)
	for k, v in pairs(d) do
		if type(v) == "table" then
			if type(t[k]) ~= "table" then t[k] = {} end
			Fill(t[k], v)
		elseif t[k] == nil then t[k] = v end
	end
end

function SL.DB()
	ShaggyLootDB = type(ShaggyLootDB) == "table" and ShaggyLootDB or {}
	if not SL.filled then
		-- the pack's ShaggyLoot kept one thing: "off"
		if ShaggyLootDB.off then ShaggyLootDB.fast = false ShaggyLootDB.off = nil end
		-- what you receive is said in chat by the game itself; the floating list is off unless it is ticked again
		if not ShaggyLootDB.feedMoved then
			ShaggyLootDB.feedMoved = true
			ShaggyLootDB.feed = false
		end
		-- (one size for both, before)
		if ShaggyLootDB.rollScale then
			ShaggyLootDB.rollWide, ShaggyLootDB.rollTall = ShaggyLootDB.rollScale, ShaggyLootDB.rollScale
			ShaggyLootDB.rollScale = nil
		end
		Fill(ShaggyLootDB, DEFAULTS)
		SL.filled = true
	end
	return ShaggyLootDB
end

function SL.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyLoot|r: " .. msg) end

function SL.Money(c)
	c = math.floor((c or 0) + 0.5)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	local out = {}
	if g > 0 then out[#out + 1] = string.format("|cffffd700%d|rg", g) end
	if s > 0 then out[#out + 1] = string.format("|cffc7c7cf%d|rs", s) end
	if k > 0 or #out == 0 then out[#out + 1] = string.format("|cffeda55f%d|rc", k) end
	return table.concat(out, " ")
end

function SL.QualityColor(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 1]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end

-- "%s receives loot: %sx%d." -> a pattern that takes those parts out
function SL.Pattern(fmt)
	if type(fmt) ~= "string" then return nil end
	fmt = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
	fmt = fmt:gsub("%%%d?%$?s", "(.+)"):gsub("%%%d?%$?d", "(%%d+)")
	return "^" .. fmt .. "$"
end

-- ------------------------------------------------------------------------------------------------
-- events: SL.On(event, fn)
-- ------------------------------------------------------------------------------------------------
local handlers = {}
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(self, event, ...)
	local h = handlers[event]
	if not h then return end
	for i = 1, #h do
		local ok, err = pcall(h[i], ...)
		if not ok then geterrorhandler()(err) end
	end
end)
function SL.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		ev:RegisterEvent(event)
	end
	tinsert(handlers[event], fn)
end

local waits = {}
local timer = CreateFrame("Frame")
timer:Hide()
timer:SetScript("OnUpdate", function(self, e)
	for i = #waits, 1, -1 do
		local w = waits[i]
		w.t = w.t - e
		if w.t <= 0 then
			tremove(waits, i)
			local ok, err = pcall(w.fn)
			if not ok then geterrorhandler()(err) end
		end
	end
	if #waits == 0 then self:Hide() end
end)
function SL.After(t, fn) tinsert(waits, { t = t, fn = fn }) timer:Show() end

SL.onLogin = {}
SL.On("PLAYER_LOGIN", function()
	SL.DB()
	for _, f in ipairs(SL.onLogin) do
		local ok, err = pcall(f)
		if not ok then geterrorhandler()(err) end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- fast loot
-- ------------------------------------------------------------------------------------------------
-- the game's own setting decides: auto-loot on (and its key not held), or off with the key held
function SL.AutoLootApplies()
	local setting = GetCVarBool("autoLootDefault") and true or false
	local key = IsModifiedClick("AUTOLOOTTOGGLE") and true or false
	return setting ~= key
end

-- Does the item bind when it is picked up? The game lets only a click of yours take such an item (an addon that tries
-- gets "action blocked"). They are left to the game's own auto-loot, which is on whenever this runs.
local peek
local function Binds(slot)
	if not LootSlotIsItem(slot) then return false end
	if not peek then peek = CreateFrame("GameTooltip", "ShaggyLootPeek", nil, "GameTooltipTemplate") end
	peek:SetOwner(UIParent, "ANCHOR_NONE")
	peek:ClearLines()
	peek:SetLootItem(slot)
	for i = 2, math.min(6, peek:NumLines() or 0) do
		local line = _G["ShaggyLootPeekTextLeft" .. i]
		local words = line and line:GetText()
		if words and (words == ITEM_BIND_ON_PICKUP or words == ITEM_BIND_QUEST or words == ITEM_SOULBOUND) then return true end
	end
	return false
end

-- should the game still refuse one: what it was is written down (ShaggyLootDB.blocked, the last 10), to find out why
-- That item is not tried again, and after three of them it is all left to the game's own auto-loot until the next login.
-- (a frame of its own: the game says it while the other one is still busy with the loot, and does not call that one twice)
local trying
local refused, refusals = {}, 0
local ear = CreateFrame("Frame")
ear:RegisterEvent("ADDON_ACTION_BLOCKED")
ear:SetScript("OnEvent", function(_, _, addon, what)
	if addon ~= "ShaggyLoot" or not trying or not tostring(what):find("LootSlot") then return end
	refused[trying.item or "?"] = true
	refusals = refusals + 1
	local db = SL.DB()
	db.blocked = type(db.blocked) == "table" and db.blocked or {}
	tinsert(db.blocked, { at = time(), item = trying.item, quality = trying.quality, link = trying.link, slots = GetNumLootItems(),
		fight = InCombatLockdown() and true or nil, group = GetNumRaidMembers() + GetNumPartyMembers(), method = (GetLootMethod()) })
	while #db.blocked > 10 do tremove(db.blocked, 1) end
end)

function SL.FastLoot()
	if not SL.DB().fast or refusals >= 3 or not SL.AutoLootApplies() then return false end
	-- (money in a fight: the game refuses that to an addon, and takes it itself)
	local fight = InCombatLockdown()
	for slot = GetNumLootItems(), 1, -1 do
		local _, item, _, quality, locked = GetLootSlotInfo(slot)
		local link = GetLootSlotLink(slot)
		-- (an item the game has not heard of yet does not say whether it binds: that one is left as well)
		if not locked and not refused[item or "?"] and (LootSlotIsItem(slot) and link and GetItemInfo(link) or not LootSlotIsItem(slot) and not fight) and not Binds(slot) then
			trying = { item = item, quality = quality, link = link }
			LootSlot(slot)
			if refusals >= 3 then break end
		end
	end
	return true
end
SL.On("LOOT_OPENED", function() SL.FastLoot() end)

-- alone, a bind-on-pickup item is yours anyway: no need to ask
SL.On("LOOT_BIND_CONFIRM", function(slot)
	if not SL.DB().bopSolo then return end
	if GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 then return end
	ConfirmLootSlot(slot)
	StaticPopup_Hide("LOOT_BIND")
	SL.After(0.05, function() StaticPopup_Hide("LOOT_BIND") end)
end)

-- ------------------------------------------------------------------------------------------------
-- anchors: boxes to drag, for the things that have no window of their own (rolls, feed)
-- ------------------------------------------------------------------------------------------------
local anchors = {}
function SL.Anchor(key, label, w, h, point, x, y)
	local a = CreateFrame("Frame", "ShaggyLootAnchor" .. key, UIParent)
	a:SetWidth(w) a:SetHeight(h)
	local p = SL.DB().pos[key]
	if p then a:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2]) else a:SetPoint(point, UIParent, point, x, y) end
	a:SetFrameStrata("DIALOG")
	a:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 1 })
	a:SetBackdropColor(0.05, 0.2, 0.35, 0.6)
	a:SetBackdropBorderColor(0.4, 0.75, 1, 0.9)
	a.text = a:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	a.text:SetPoint("CENTER")
	a.text:SetText(label .. "\n|cffaaaaaadrag me|r")
	a:SetClampedToScreen(true)
	a:SetMovable(true)
	a:EnableMouse(true)
	a:RegisterForDrag("LeftButton")
	a:SetScript("OnDragStart", a.StartMoving)
	a:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if self:GetLeft() then SL.DB().pos[key] = { math.floor(self:GetLeft() + 0.5), math.floor(self:GetTop() + 0.5) } end
	end)
	-- shown only while placing; the things anchored to it show by themselves
	a:SetAlpha(0)
	a:EnableMouse(false)
	anchors[#anchors + 1] = a
	return a
end

local placing = false
function SL.ToggleAnchors()
	placing = not placing
	for _, a in ipairs(anchors) do
		a:SetAlpha(placing and 1 or 0)
		a:EnableMouse(placing)
	end
	SL.Print(placing and "drag the boxes where the loot rolls and the loot feed should be. /sloot anchors again when done." or "boxes hidden.")
end
