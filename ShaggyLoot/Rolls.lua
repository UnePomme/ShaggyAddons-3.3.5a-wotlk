--[[
	ShaggyLoot: loot rolls.

	Roll bars: one slim bar per item being rolled for, stacked upwards from where you put them (/sloot anchors):
	the item, a timer, and Need / Greed / Disenchant / Pass. Each button shows how many have picked it so far;
	its tooltip lists who. Shift-click the icon to link the item, Ctrl-click to try it on.

	Rules roll for you:
	  - by name: "always need", "always greed", "always pass" lists (item names, commas between);
	  - by quality: what to do with uncommon (green), rare (blue) and epic items: ask, greed, disenchant
	    (greed when that is not possible) or pass. Bind-on-pickup items are only rolled on by these when you say so.
	A name rule comes first. "Need" is only ever rolled by a name rule, never by quality.
	Automatic rolls are said in chat, and the "this will bind to you" question is answered for them.
]]
local SL = ShaggyLoot
if not SL or not SL.standalone or SL.rollsLoaded then return end
SL.rollsLoaded = true

local floor, max = math.floor, math.max
local NEED, GREED, DE, PASS = 1, 2, 3, 0
local WORD = { [NEED] = "Need", [GREED] = "Greed", [DE] = "Disenchant", [PASS] = "Pass" }
local WIDE = 315              -- the name on a line of its own, the four buttons under it
local BASE = 0.8              -- how big all of it is drawn when the sizes in the settings are 100%
local W, H, ICON, ROOM, BTN, LINE, scale = WIDE, 62, 50, WIDE - 70, 26, 14, BASE
-- The height makes everything in a bar bigger or smaller; the width only makes room (so it is worked out against it).
-- ICON: the picture; BTN: a button; LINE: how high the line with the name is; ROOM: how wide a name can be
local function Measure()
	local db = SL.DB()
	scale = BASE * (db.rollTall or 1)
	BTN = floor(32.5 * (db.rollIcon or 1) + 0.5)
	LINE = floor(14 * (db.rollText or 1) + 0.5)
	-- (the bar gets taller when bigger buttons or text need it, and is never too narrow for the buttons)
	H = 62 + max(0, BTN - 28) + max(0, LINE - 14)
	ICON = H - 12
	W = max(ICON + 20 + 4 * BTN + 24, floor(WIDE * (db.rollWide or 1) / (db.rollTall or 1) + 0.5))
	ROOM = W - ICON - 20
end

local anchor
local bars, live = {}, {}      -- all bars made; rollID -> bar
local autoRolled = {}          -- rollID -> true (rolled by a rule: its bind question is answered)
local active = false

-- the made-up rolls of the test (/sloot test): rollID -> { texture, name, count, quality, ... }, as the game would answer
local fake = {}
local function Info(rollID)
	if fake[rollID] then return unpack(fake[rollID], 1, 12) end
	return GetLootRollItemInfo(rollID)
end
local function TimeLeft(rollID)
	local f = fake[rollID]
	if f then return max(0, (f.ends - GetTime()) * 1000) end
	return GetLootRollTimeLeft(rollID) or 0
end

-- ------------------------------------------------------------------------------------------------
-- the rules
-- ------------------------------------------------------------------------------------------------
local lists, listsFrom
local function Lists()
	local db = SL.DB()
	local from = db.need .. "\n" .. db.greed .. "\n" .. db.pass
	if lists and listsFrom == from then return lists end
	lists, listsFrom = {}, from
	for kind, text in pairs({ [NEED] = db.need, [GREED] = db.greed, [PASS] = db.pass }) do
		for name in text:gmatch("[^,]+") do
			name = name:gsub("^%s+", ""):gsub("%s+$", ""):lower()
			if name ~= "" then lists[name] = kind end
		end
	end
	return lists
end

-- what a rule says for this roll: a roll type, or nil (ask)
local function Decide(rollID)
	local _, name, _, quality, bop, canNeed, canGreed, canDE = Info(rollID)
	if not name then return nil end
	local db = SL.DB()
	local byName = Lists()[name:lower()]
	if byName == NEED then return canNeed and NEED or (canGreed and GREED or nil) end
	if byName == GREED then return canGreed and GREED or nil end
	if byName == PASS then return PASS end
	local rule = db.rule[quality]
	if not rule or rule == "ask" then return nil end
	if bop and not db.ruleBoP then return nil end
	if rule == "pass" then return PASS end
	if rule == "de" then return canDE and DE or (canGreed and GREED or nil) end
	if rule == "greed" then return canGreed and GREED or nil end
	return nil
end

local function AutoRoll(rollID)
	local how = Decide(rollID)
	if how == nil then return false end
	autoRolled[rollID] = true
	if SL.DB().sayAuto then
		SL.Print("rolled |cffffd100" .. WORD[how] .. "|r on " .. (GetLootRollItemLink(rollID) or "an item") .. " (your rule).")
	end
	RollOnLoot(rollID, how)
	return true
end

-- the "this item will bind to you" question, for a roll a rule made
local function Confirm(rollID, rollType)
	if not autoRolled[rollID] or not SL.DB().confirmAuto then return end
	ConfirmLootRoll(rollID, rollType)
	StaticPopup_Hide("CONFIRM_LOOT_ROLL")
	SL.After(0.05, function() StaticPopup_Hide("CONFIRM_LOOT_ROLL") end)
end
SL.On("CONFIRM_LOOT_ROLL", Confirm)
SL.On("CONFIRM_DISENCHANT_ROLL", Confirm)

-- ------------------------------------------------------------------------------------------------
-- the bars
-- ------------------------------------------------------------------------------------------------
-- the game's messages of an achievement or a finished dungeon come up in the middle of the lower screen, clear of its own
-- roll frames but not of these: when they would lie over the bars, they go above them
local function Box(f)
	local s = f:GetEffectiveScale()
	local l, b, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
	if l and b then return l * s, b * s, (l + w) * s, (b + h) * s end
end
local function Around(list)
	local l, b, r, t
	for _, f in ipairs(list) do
		local l2, b2, r2, t2 = Box(f)
		if l2 then
			if l then l, b, r, t = math.min(l, l2), math.min(b, b2), max(r, r2), max(t, t2) else l, b, r, t = l2, b2, r2, t2 end
		end
	end
	return l, b, r, t
end
local function Alerts()
	local rolls, alerts = {}, {}
	for _, b in ipairs(bars) do if b.rollID then rolls[#rolls + 1] = b end end
	if #rolls == 0 then return end
	for _, name in ipairs({ "AchievementAlertFrame1", "AchievementAlertFrame2", "DungeonCompletionAlertFrame1" }) do
		local f = rawget(_G, name)
		if f and f:IsShown() then alerts[#alerts + 1] = f end
	end
	if #alerts == 0 then return end
	local l, b, r, t = Around(rolls)
	local l2, b2, r2, t2 = Around(alerts)
	if not l or not l2 or l2 >= r or r2 <= l or b2 >= t or t2 <= b then return end
	-- (they stand on one another: the lowest one takes the others along. The second achievement stands on the first)
	local base = alerts[1] == rawget(_G, "AchievementAlertFrame2") and AchievementAlertFrame1 or alerts[1]
	base:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, t / base:GetEffectiveScale() + 8)
end

local function Layout()
	local shown = {}
	for _, b in ipairs(bars) do if b.rollID then shown[#shown + 1] = b end end
	table.sort(shown, function(a, b) if a.started ~= b.started then return a.started < b.started end return tostring(a.rollID) < tostring(b.rollID) end)
	for i, b in ipairs(shown) do
		b:ClearAllPoints()
		b:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", 0, (i - 1) * (H + 4))
	end
	-- (the game puts its messages in their own place, and then Alerts() looks at them)
	if rawget(_G, "AlertFrame_FixAnchors") then AlertFrame_FixAnchors() end
end

local function Release(bar)
	if bar.rollID then live[bar.rollID] = nil fake[bar.rollID] = nil end
	bar.rollID = nil
	bar:Hide()
	Layout()
end


local BUTTONS = {
	{ NEED, [[Interface\Buttons\UI-GroupLoot-Dice-Up]], [[Interface\Buttons\UI-GroupLoot-Dice-Highlight]] },
	{ GREED, [[Interface\Buttons\UI-GroupLoot-Coin-Up]], [[Interface\Buttons\UI-GroupLoot-Coin-Highlight]] },
	{ DE, [[Interface\Buttons\UI-GroupLoot-DE-Up]], [[Interface\Buttons\UI-GroupLoot-DE-Highlight]] },
	{ PASS, [[Interface\Buttons\UI-GroupLoot-Pass-Up]], [[Interface\Buttons\UI-GroupLoot-Pass-Highlight]] },
}

-- a bar in the size of the settings: a name too long for its line is written up to a fifth smaller, and then cut off
local function Fit(bar)
	bar:SetWidth(W) bar:SetHeight(H)
	bar.icon:SetWidth(ICON) bar.icon:SetHeight(ICON)
	bar:SetScale(scale)
	local file, size, flags = GameFontHighlight:GetFont()
	file, size = file or [[Fonts\FRIZQT__.TTF]], (size or 12) * (SL.DB().rollText or 1)
	bar.name:SetHeight(LINE)
	bar.name:SetWidth(0)
	bar.name:SetFont(file, size, flags)
	local wide = bar.name:GetStringWidth() or 0
	if wide > ROOM then bar.name:SetFont(file, max(size * 0.8, size * (ROOM - 2) / wide), flags) end
	bar.name:SetWidth(ROOM)
	-- the buttons: in a row under the name
	local nfile, nsize, nflags = NumberFontNormal:GetFont()
	for k, def in ipairs(BUTTONS) do
		local b = bar.buttons[def[1]]
		b:SetWidth(BTN) b:SetHeight(BTN)
		b.n:SetFont(nfile or file, (nsize or 14) * (SL.DB().rollText or 1), nflags)
		b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", ICON + 12 + (k - 1) * (BTN + 6), 13 + max(0, floor((28 - BTN) / 2)))
	end
end

local function MakeBar()
	local bar = CreateFrame("Frame", nil, UIParent)
	bar:SetWidth(W) bar:SetHeight(H)
	bar:SetFrameStrata("DIALOG")      -- (a roll waits for an answer: in front of the windows)
	bar:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	bar:SetBackdropColor(0.04, 0.03, 0.03, 0.9)
	bar.icon = CreateFrame("Button", nil, bar)
	bar.icon:SetWidth(ICON) bar.icon:SetHeight(ICON)
	bar.icon:SetPoint("LEFT", 6, 0)
	bar.icon.tex = bar.icon:CreateTexture(nil, "ARTWORK")
	bar.icon.tex:SetAllPoints()
	bar.icon.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	bar.icon.count = bar.icon:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	bar.icon.count:SetPoint("BOTTOMRIGHT", 1, 0)
	bar.icon:SetScript("OnEnter", function(self)
		if not bar.rollID then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		if fake[bar.rollID] then GameTooltip:SetText(bar.name:GetText()) GameTooltip:AddLine("A made-up item, for the test.", 1, 1, 1)
		else GameTooltip:SetLootRollItem(bar.rollID) end
		GameTooltip:Show()
		CursorUpdate(self)
	end)
	bar.icon:SetScript("OnLeave", function() GameTooltip:Hide() ResetCursor() end)
	bar.icon:SetScript("OnClick", function()
		local link = bar.rollID and not fake[bar.rollID] and GetLootRollItemLink(bar.rollID)
		if link then HandleModifiedItemClick(link) end
	end)
	bar.name = bar:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	bar.name:SetPoint("TOPLEFT", bar.icon, "TOPRIGHT", 6, 0)
	bar.name:SetWidth(ROOM)
	bar.name:SetHeight(14)
	bar.name:SetJustifyH("LEFT")
	-- the timer along the bottom
	bar.timer = CreateFrame("StatusBar", nil, bar)
	bar.timer:SetPoint("BOTTOMLEFT", bar.icon, "BOTTOMRIGHT", 6, 0)
	bar.timer:SetPoint("RIGHT", bar, "RIGHT", -8, 0)
	bar.timer:SetHeight(4)
	bar.timer:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
	bar.timer:SetStatusBarColor(1, 0.8, 0.2)
	bar.buttons = {}
	for _, def in ipairs(BUTTONS) do
		local b = CreateFrame("Button", nil, bar)
		b:SetNormalTexture(def[2])
		b:SetHighlightTexture(def[3], "ADD")
		b.kind = def[1]
		b.n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
		b.n:SetPoint("BOTTOMRIGHT", 2, -2)
		b:SetScript("OnClick", function(self)
			if not bar.rollID or not self.can then return end
			if fake[bar.rollID] then SL.TestPick(bar, self.kind) else RollOnLoot(bar.rollID, self.kind) end
		end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(WORD[self.kind])
			if self.why then GameTooltip:AddLine(self.why, 1, 0.4, 0.3, true) end
			local who = bar.picked[self.kind]
			if who and #who > 0 then GameTooltip:AddLine(table.concat(who, ", "), 1, 1, 1, true) end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		bar.buttons[def[1]] = b
	end
	bar:SetScript("OnUpdate", function(self, e)
		if not self.rollID then return end
		local left = TimeLeft(self.rollID)
		self.timer:SetValue(left)
		-- gone without a word from the game (it should not happen): tidy up
		if left <= 0 then
			self.dead = (self.dead or 0) + e
			if self.dead > 2 then Release(self) end
		else
			self.dead = nil
		end
	end)
	bar:Hide()
	bars[#bars + 1] = bar
	return bar
end

local function Counts(bar)
	for kind, b in pairs(bar.buttons) do
		local n = bar.picked[kind] and #bar.picked[kind] or 0
		b.n:SetText(n > 0 and n or "")
	end
end

-- a choice you do not have is grey and does nothing. (The button is not switched off: the game shows no tooltip on one
-- that is, and the tooltip says why.) Its count stays easy to read: others may have that choice.
local function Able(button, can, why)
	button.can = can and true or false
	button.why = (not can) and why or nil
	local art = button:GetNormalTexture()
	-- (a graphics card that cannot take the colour out says so: then it is made dark)
	local grey = art:SetDesaturated(not can)
	if can then art:SetVertexColor(1, 1, 1) elseif grey then art:SetVertexColor(0.55, 0.55, 0.55) else art:SetVertexColor(0.3, 0.3, 0.3) end
	art:SetAlpha(can and 1 or 0.4)
	button:GetHighlightTexture():SetAlpha(can and 1 or 0)
end

-- why not, in the game's own words (it gives a number)
local function Why(reason, skill, otherwise)
	local text = reason and reason ~= 0 and _G["LOOT_ROLL_INELIGIBLE_REASON" .. reason]
	if type(text) ~= "string" then return otherwise end
	local ok, said = pcall(string.format, text, skill or 0)
	return ok and said or otherwise
end

local function Start(rollID, rollTime)
	-- (a choice you do not have comes as nil, not as false)
	local texture, name, count, quality, bop, canNeed, canGreed, canDE, noNeed, noGreed, noDE, skill = Info(rollID)
	if not name then return end
	local bar
	for _, b in ipairs(bars) do if not b.rollID then bar = b break end end
	bar = bar or MakeBar()
	bar.rollID, bar.started, bar.dead = rollID, GetTime(), nil
	bar.link = not fake[rollID] and GetLootRollItemLink(rollID) or nil
	bar.picked = { [NEED] = {}, [GREED] = {}, [DE] = {}, [PASS] = {} }
	live[rollID] = bar
	bar.icon.tex:SetTexture(texture)
	bar.icon.count:SetText((count or 1) > 1 and count or "")
	local r, g, b = SL.QualityColor(quality)
	bar.name:SetText(name)
	bar.name:SetTextColor(r, g, b)
	bar:SetBackdropBorderColor(r, g, b, 0.9)
	Fit(bar)
	bar.timer:SetMinMaxValues(0, rollTime or 60000)
	bar.timer:SetValue(rollTime or 60000)
	Able(bar.buttons[NEED], canNeed, Why(noNeed, skill, "You cannot roll Need on this."))
	Able(bar.buttons[GREED], canGreed, Why(noGreed, skill, "You cannot roll Greed on this."))
	Able(bar.buttons[DE], canDE, Why(noDE, skill, "Nobody here can disenchant this."))
	Able(bar.buttons[PASS], true)
	Counts(bar)
	bar:Show()
	Layout()
end

SL.On("START_LOOT_ROLL", function(rollID, rollTime)
	if AutoRoll(rollID) then return end
	if active then Start(rollID, rollTime) end
end)

SL.On("CANCEL_LOOT_ROLL", function(rollID)
	autoRolled[rollID] = nil
	local bar = live[rollID]
	if bar then Release(bar) end
end)

-- ------------------------------------------------------------------------------------------------
-- who picked what: read from the loot lines in chat
-- ------------------------------------------------------------------------------------------------
local OTHERS = {
	{ SL.Pattern(LOOT_ROLL_NEED), NEED }, { SL.Pattern(LOOT_ROLL_GREED), GREED }, { SL.Pattern(LOOT_ROLL_DISENCHANT), DE },
	{ SL.Pattern(LOOT_ROLL_PASSED), PASS }, { SL.Pattern(LOOT_ROLL_PASSED_AUTO), PASS }, { SL.Pattern(LOOT_ROLL_PASSED_AUTO_FEMALE), PASS },
}
local MINE = {
	{ SL.Pattern(LOOT_ROLL_NEED_SELF), NEED }, { SL.Pattern(LOOT_ROLL_GREED_SELF), GREED }, { SL.Pattern(LOOT_ROLL_DISENCHANT_SELF), DE },
	{ SL.Pattern(LOOT_ROLL_PASSED_SELF), PASS },
}

local function Picked(who, link, kind)
	for _, bar in pairs(live) do
		if bar.link and link:find(bar.link, 1, true) then
			for _, list in pairs(bar.picked) do
				for i = #list, 1, -1 do if list[i] == who then tremove(list, i) end end
			end
			tinsert(bar.picked[kind], who)
			Counts(bar)
			return
		end
	end
end

SL.On("CHAT_MSG_LOOT", function(msg)
	if not next(live) or type(msg) ~= "string" then return end
	for _, p in ipairs(MINE) do
		if p[1] then
			local link = msg:match(p[1])
			if link then Picked(UnitName("player"), link, p[2]) return end
		end
	end
	for _, p in ipairs(OTHERS) do
		if p[1] then
			local who, link = msg:match(p[1])
			if who and link then Picked(who, link, p[2]) return end
		end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- the size, and a test: made-up rolls to look at, place and click. Nothing is sent to the server.
-- ------------------------------------------------------------------------------------------------
function SL.RollSize(wide, tall, icon, text)
	local db = SL.DB()
	if wide then db.rollWide = wide end
	if tall then db.rollTall = tall end
	if icon then db.rollIcon = icon end
	if text then db.rollText = text end
	Measure()
	for _, b in ipairs(bars) do Fit(b) end
	Layout()
	if anchor then
		-- (the box that places them is as big as one of them, and keeps its bottom left corner: they stand on it)
		local left, bottom = anchor:GetLeft(), anchor:GetBottom()
		anchor:SetWidth(W * scale) anchor:SetHeight(H * scale)
		if left and bottom then
			anchor:ClearAllPoints()
			anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
			if db.pos.rolls then db.pos.rolls = { floor(left + 0.5), floor(bottom + H * scale + 0.5) } end
		end
	end
end

-- picture, name, how many, quality, binds, need, greed, disenchant, and the reasons why not
local TEST = {
	{ [[Interface\Icons\INV_Belt_13]], "Test: Crystalsong Sash of the Sorcerer", 1, 2, nil, nil, 1, 1, 1 },
	{ [[Interface\Icons\INV_Sword_27]], "Test: Ornate Pugio of the Bandit", 1, 2, nil, 1, 1, nil, nil, nil, 4, 325 },
	{ [[Interface\Icons\INV_Misc_Rune_08]], "Test: Frozen Orb", 1, 3, 1, 1, 1, nil, nil, nil, 3 },
	{ [[Interface\Icons\INV_Chest_Plate16]], "Test: Breastplate of the Endless Winter", 1, 4, 1, 1, 1, 1 },
}
local OTHERS_TEST = { { 1.5, 1, GREED, "Alderan" }, { 2.5, 2, NEED, "Elowyn" }, { 3, 1, DE, "Hollis" }, { 4, 3, PASS, "Dunwick" }, { 5, 4, GREED, "Hollis" },
	{ 6, 4, NEED, "Alderan" }, { 7, 1, PASS, "Elowyn" } }
local testing = 0

local function EndTest()
	testing = testing + 1
	for i = 1, #TEST do
		local bar = live["test" .. i]
		if bar then Release(bar) end
	end
end

StaticPopupDialogs["SHAGGYLOOT_TESTBIND"] = {
	text = "%s will bind to you when you pick it up. Roll for it?\n(A test: with a real roll this is the game's own question.)",
	button1 = OKAY or "Okay", button2 = CANCEL or "Cancel",
	OnAccept = function(self, data) if data then SL.TestPick(data[1], data[2], true) end end,
	timeout = 0, hideOnEscape = 1, whileDead = 1,
}
function SL.TestPick(bar, kind, sure)
	local f = fake[bar.rollID]
	if not f then return end
	if f[5] and kind ~= PASS and not sure then
		StaticPopup_Show("SHAGGYLOOT_TESTBIND", f[2], nil, { bar, kind })
		return
	end
	SL.Print("test: you picked |cffffd100" .. WORD[kind] .. "|r for \"" .. bar.name:GetText() .. "\".")
	Release(bar)
end

function SL.TestRolls()
	local up = false
	for i = 1, #TEST do if live["test" .. i] then up = true end end
	EndTest()
	if up then SL.Print("the test is over.") return end
	local run = testing
	for i, item in ipairs(TEST) do
		local f = {}
		for k = 1, 12 do f[k] = item[k] end
		f.ends = GetTime() + 30 + i * 3
		fake["test" .. i] = f
		Start("test" .. i, 60000)
	end
	for _, o in ipairs(OTHERS_TEST) do
		SL.After(o[1], function()
			local bar = run == testing and live["test" .. o[2]]
			if bar then tinsert(bar.picked[o[3]], o[4]) Counts(bar) end
		end)
	end
	SL.Print("four made-up rolls. Click one to pick; grey is a choice you would not have. Again to end the test.")
end

tinsert(SL.onLogin, function()
	Measure()
	anchor = SL.Anchor("rolls", "Loot rolls", W * scale, H * scale, "BOTTOM", 0, 240)
	SL.RollSize()
	active = SL.DB().rolls and true or false
	if active then
		if rawget(_G, "AlertFrame_FixAnchors") then hooksecurefunc("AlertFrame_FixAnchors", Alerts) end
		-- the game's own roll frames step aside (until the next /reload if the setting is switched off)
		UIParent:UnregisterEvent("START_LOOT_ROLL")
	end
end)
