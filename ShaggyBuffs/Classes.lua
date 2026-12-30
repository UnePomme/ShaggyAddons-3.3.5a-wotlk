--[[
	ShaggyBuffs: every class but the paladin (who has the blessings: Paladin.lua, Bar.lua).
	The same bar, with what your class has:
	  A choice button   the one thing of its kind you keep up: a hunter's aspect, a mage's or warlock's armor, a
	                    death knight's presence, a warrior's shout, a shaman's shield. Green while it is up, red while
	                    it is not; click to cast it. Which one: in the window (right-click the gem).
	  Buff buttons      a button for each buff you give others (Fortitude, Mark of the Wild, Arcane Intellect...):
	                    how many in the group lack it, or how long it has left. Click casts the group version
	                    (Prayer, Gift, Brilliance) on someone who lacks it; right-click the single one. Buffs that
	                    are only for you (Inner Fire, Trueshot Aura...) are cast on you.
	  For one person    a button for each buff that goes on one person, mostly the tank (Thorns, Earth Shield, Fear Ward,
	                    Vigilance, Focus Magic). Click casts it on the one it is for; right-click makes it for your
	                    target. It is for you until someone is chosen, where the buff can go on yourself.
	Classes with nothing of the kind (rogues) have no bar.
	Stands down while the ShaggyAIO pack's own group-buff bar is running.
]]
local SBF = ShaggyBuffs
local floor = math.floor

-- pick = the spells to choose one of, best first (the first you know is taken until you choose)
-- single / group = the buff for one, and for the whole group; have = the buffs that already cover it
-- me = a buff only you can have; self = a buff you cast that reaches the group around you
-- one = a buff for one person; own = it can go on yourself
-- main = the class's main buff: its button wears the arm icon, as the paladin's buff button does
local ARM = [[Interface\Icons\Spell_Nature_Strength]]
local COW = [[Interface\Icons\Spell_Nature_Polymorph_Cow]]

local DATA = {
	MAGE = {
		{ key = "armor", pick = { 30482, 6117, 7302, 168 }, label = "Armor" },                       -- Molten, Mage, Ice, Frost Armor
		{ main = true, key = "int", single = 1459, group = 23028, have = { 1459, 23028, 61024, 61316, 54424 } },  -- Arcane Intellect / Brilliance
		{ key = "focus", one = 54646 },                                                               -- Focus Magic
	},
	WARLOCK = {
		{ key = "armor", pick = { 28176, 706, 687 }, label = "Armor" },                              -- Fel Armor, Demon Armor, Demon Skin
	},
	PRIEST = {
		{ key = "fire", me = 588 },                                                                   -- Inner Fire
		{ main = true, key = "fort", single = 1243, group = 21562, have = { 1243, 21562 } },                      -- Fortitude
		{ key = "spirit", single = 14752, group = 27681, have = { 14752, 27681, 54424 } },           -- Divine Spirit
		{ key = "shadow", single = 976, group = 27683, have = { 976, 27683 } },                      -- Shadow Protection
		{ key = "ward", one = 6346, own = true },                                                     -- Fear Ward
		{ key = "embrace", me = 15286 },                                                              -- Vampiric Embrace
	},
	DRUID = {
		{ main = true, key = "mark", single = 1126, group = 21849, have = { 1126, 21849 } },                      -- Mark / Gift of the Wild
		{ key = "thorns", one = 467, own = true },                                                    -- Thorns
	},
	WARRIOR = {
		{ key = "shout", pick = { 6673, 469 }, label = "Shout" },                                     -- Battle Shout, Commanding Shout
		{ key = "vigilance", one = 50720 },                                                           -- Vigilance
	},
	DEATHKNIGHT = {
		{ key = "presence", pick = { 48266, 48263, 48265 }, label = "Presence" },                    -- Blood, Frost, Unholy
		{ main = true, key = "horn", self = 57330, have = { 57330, 8076 } },                                       -- Horn of Winter
		{ key = "bone", me = 49222 },                                                                 -- Bone Shield
	},
	HUNTER = {
		{ key = "aspect", pick = { 61846, 13165, 34074, 13163, 5118, 13159, 13161, 20043 }, label = "Aspect" },
		{ key = "trueshot", me = 19506 },                                                             -- Trueshot Aura
	},
	SHAMAN = {
		{ key = "shield", pick = { 52127, 324 }, label = "Shield" },                                  -- Water Shield, Lightning Shield
		{ key = "earth", one = 974, own = true },                                                     -- Earth Shield
	},
}

local class = select(2, UnitClass("player"))
local entries = DATA[class]
local bar, buttons, pending, win = nil, {}, nil, nil
local SIZE, GAP = 32, 3

local function Char()
	local c = SBF.Char()
	if type(c.pick) ~= "table" then c.pick = {} end      -- key -> the spell chosen
	if type(c.hide) ~= "table" then c.hide = {} end      -- key -> true: no button for it
	if type(c.on) ~= "table" then c.on = {} end          -- key -> who a buff for one person is for
	return c
end

-- the name of a spell, and whether you know it
local function Spell(id)
	local name, _, icon = GetSpellInfo(id)
	if not name then return nil end
	return name, icon, GetSpellInfo(name) ~= nil
end

local function InGroup()
	return (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0 or (GetNumPartyMembers and GetNumPartyMembers() or 0) > 0
end

local function Usable(unit)
	return UnitExists(unit) and UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) and UnitIsVisible(unit)
end

-- everyone a buff could go on: you, your group and (if wanted) the pets
local units = {}
local function Units()
	for k in pairs(units) do units[k] = nil end
	local pets = SBF.DB().pets
	local raid = GetNumRaidMembers and GetNumRaidMembers() or 0
	if raid > 0 then
		for i = 1, raid do
			units[#units + 1] = "raid" .. i
			if pets and UnitExists("raidpet" .. i) then units[#units + 1] = "raidpet" .. i end
		end
	else
		units[#units + 1] = "player"
		if pets and UnitExists("pet") then units[#units + 1] = "pet" end
		for i = 1, GetNumPartyMembers and GetNumPartyMembers() or 0 do
			units[#units + 1] = "party" .. i
			if pets and UnitExists("partypet" .. i) then units[#units + 1] = "partypet" .. i end
		end
	end
	return units
end

-- how long this unit still has that buff (0: not at all)
local function Left(unit, e)
	local best = 0
	for _, id in ipairs(e.have or { e.me or e.self or e.one or e.single }) do
		local name = GetSpellInfo(id)
		if name then
			local found, _, _, _, _, _, expires = UnitBuff(unit, name)
			if found then
				local t = (not expires or expires == 0) and 9999 or math.max(1, expires - GetTime())
				if t > best then best = t end
			end
		end
	end
	return best
end

-- the spell a choice button casts: the one chosen if you still know it, else the first you know
local function Picked(e)
	local want = Char().pick[e.key]
	local first
	for _, id in ipairs(e.pick) do
		local name, icon, known = Spell(id)
		if known then
			if id == want then return id, name, icon end
			first = first or id
		end
	end
	if first then local name, icon = Spell(first) return first, name, icon end
end

-- does this entry give a button at all (do you know the spell)?
local function Known(e)
	if e.pick then return Picked(e) ~= nil end
	local id = e.me or e.self or e.one or e.single
	local _, _, known = Spell(id)
	return known
end

-- who a buff for one person is for: the one chosen while they are in the group, else you (if it can go on yourself)
local function ForWhom(e)
	local name = Char().on[e.key]
	if name then
		for _, u in ipairs(Units()) do if UnitName(u) == name then return u, name end end
	end
	if e.own then return "player", UnitName("player") end
end

local function State(e)
	if e.one then
		local unit = ForWhom(e)
		if not unit or not Usable(unit) then return 0, 0, 0 end
		local t = Left(unit, e)
		return t <= 0 and 1 or 0, t, 1
	end
	if e.me then
		local t = Left("player", e)
		return t <= 0 and 1 or 0, t, 1
	end
	local missing, shortest, n = 0, nil, 0
	for _, unit in ipairs(Units()) do
		if Usable(unit) then
			n = n + 1
			local t = Left(unit, e)
			if t <= 0 then missing = missing + 1 elseif not shortest or t < shortest then shortest = t end
		end
	end
	return missing, shortest or 0, n
end

local function TimeText(t)
	if t >= 9999 then return "" end
	if t >= 60 then return floor(t / 60 + 0.5) .. "m" end
	return floor(t) .. "s"
end

local function Paint()
	if not bar or not bar:IsShown() then return end
	local warn = SBF.DB().warn or 120
	for _, b in ipairs(buttons) do
		if b:IsShown() then
			local e = b.entry
			if e.pick then
				local _, name = Picked(e)
				local up = name and UnitBuff("player", name) ~= nil
				b.text:SetText("")
				SBF.Colour(b, up and "good" or "bad")
			else
				local missing, shortest, n = State(e)
				if n == 0 then
					b.text:SetText("")
					SBF.Colour(b, nil)
				elseif missing > 0 then
					b.text:SetText((e.me or e.one) and "" or missing)
					b.text:SetTextColor(1, 0.3, 0.25)
					SBF.Colour(b, "bad")
				else
					b.text:SetText(TimeText(shortest))
					b.text:SetTextColor(1, 1, 1)
					SBF.Colour(b, shortest < warn and "soon" or "good")
				end
			end
		end
	end
end

local function Layout()
	if not bar then return end
	if InCombatLockdown() then pending = true return end
	pending = nil
	local db, char = SBF.DB(), Char()
	if not db.bar or not (db.solo or InGroup()) then bar:Hide() return end
	local x = 16 + GAP
	local any = false
	-- the choice buttons first, then the buffs
	for pass = 1, 2 do
		for _, b in ipairs(buttons) do
			local e = b.entry
			if (pass == 1) == (e.pick ~= nil) then
				if Known(e) and not char.hide[e.key] then
					if e.pick then
						local _, name, icon = Picked(e)
						b.icon:SetTexture(icon)
						b:SetAttribute("type", "spell")
						b:SetAttribute("spell", name)
						b:SetAttribute("unit", nil)
					else
						-- a class's main buff wears the arm (the cow, after the secret gem); the lesser ones their own icon
						local _, icon = Spell(e.me or e.self or e.one or e.single)
						if e.main then icon = db.moo and COW or ARM end
						b.icon:SetTexture(icon)
						-- (for a click in combat, before which nothing can be settled)
						if e.one then
							local unit = ForWhom(e)
							b:SetAttribute("type", unit and "spell" or nil)
							b:SetAttribute("spell", (Spell(e.one)))
							b:SetAttribute("unit", unit)
						end
					end
					b:ClearAllPoints()
					b:SetPoint("LEFT", bar, "LEFT", x, 0)
					b:Show()
					x = x + SIZE + GAP
					any = true
				else
					b:Hide()
				end
			end
		end
	end
	if not any then bar:Hide() return end
	bar:SetScale(db.scale or 1)
	bar:SetWidth(x) bar:SetHeight(SIZE + 4)
	bar:Show()
	Paint()
end
SBF.ClassLayout = Layout

-- who a buff button casts on: someone who lacks it and is in range, else whoever has least time left
local function Aim(b, mouse)
	if InCombatLockdown() then return end
	local e = b.entry
	local unit, spell
	if e.one then
		spell = Spell(e.one)
		if mouse == "RightButton" then
			-- for your target from now on (yourself, or nobody targeted: for you again)
			local name = UnitExists("target") and UnitIsPlayer("target") and UnitIsFriend("player", "target") and UnitName("target") or nil
			local inGroup
			for _, u in ipairs(Units()) do if name and UnitName(u) == name then inGroup = true end end
			if name and UnitIsUnit("target", "player") then name = nil end
			if name and not inGroup then
				-- (someone outside the group gets it once)
				unit = "target"
			elseif not name and not e.own then
				SBF.Print("target someone in your group first: " .. spell .. " can't go on yourself.")
			else
				Char().on[e.key] = name
				SBF.Print(spell .. " is for " .. (name or "you") .. " from now on.")
			end
		end
		if not unit then unit = ForWhom(e) end
		if not unit then
			if mouse ~= "RightButton" then SBF.Print("target someone in your group and right-click: " .. spell .. " is for them from then on.") end
		elseif not UnitIsUnit(unit, "player") and IsSpellInRange(spell, unit) ~= 1 then
			SBF.Print((UnitName(unit) or "?") .. " is not in range.")
			unit = nil
		elseif Left(unit, e) >= (SBF.DB().warn or 120) and not IsShiftKeyDown() then
			SBF.Print((UnitIsUnit(unit, "player") and "you have" or (UnitName(unit) or "?") .. " has") .. " it (Shift-click to renew anyway).")
			unit = nil
		end
	elseif e.me or e.self then
		spell, unit = Spell(e.me or e.self), "player"
	else
		local single = Spell(e.single)
		local group, _, groupKnown = Spell(e.group)
		local small = mouse == "RightButton" or not groupKnown or not InGroup()
		spell = small and single or group
		local best
		for _, u in ipairs(Units()) do
			if Usable(u) and (UnitIsUnit(u, "player") or IsSpellInRange(spell, u) == 1) then
				local t = Left(u, e)
				if not best or t < best then best, unit = t, u end
			end
		end
		if not unit then SBF.Print("nobody in range.") end
		-- nothing is close to running out: leave well alone unless Shift is held
		if unit and best >= (SBF.DB().warn or 120) and not IsShiftKeyDown() then
			unit = nil
			SBF.Print("everyone has it (Shift-click to renew anyway).")
		end
	end
	if unit and spell then
		b:SetAttribute("type", "spell")
		b:SetAttribute("spell", spell)
		b:SetAttribute("unit", unit)
	else
		b:SetAttribute("type", nil)
	end
end

local function Tooltip(b)
	local e = b.entry
	GameTooltip:SetOwner(b, "ANCHOR_TOP")
	if e.pick then
		local _, name = Picked(e)
		GameTooltip:SetText(name or e.label)
		GameTooltip:AddLine("Click to cast it. Which " .. e.label:lower() .. " this is: in the window (right-click the gem).", 1, 1, 1, true)
	elseif e.one then
		local unit, name = ForWhom(e)
		GameTooltip:SetText(Spell(e.one) or "")
		if unit then
			local t = Left(unit, e)
			GameTooltip:AddDoubleLine("For " .. (UnitIsUnit(unit, "player") and "you" or name), t <= 0 and "|cffff4040missing|r" or TimeText(t), 1, 1, 1, 1, 1, 1)
		else
			GameTooltip:AddLine("For nobody yet", 1, 1, 1)
		end
		GameTooltip:AddLine("Click: cast it. Right-click: it is for your target from now on" .. (e.own and " (with nobody targeted: for you)" or "") .. ". Shift-click: renew anyway.", 0.6, 0.6, 0.6, true)
	elseif e.me or e.self then
		GameTooltip:SetText(Spell(e.me or e.self) or "")
		GameTooltip:AddLine("Click to cast it.", 1, 1, 1)
	else
		GameTooltip:SetText(Spell(e.single) or "")
		for _, u in ipairs(Units()) do
			if Usable(u) then
				local t = Left(u, e)
				GameTooltip:AddDoubleLine(UnitName(u) or u, t <= 0 and "|cffff4040missing|r" or TimeText(t), 1, 1, 1, 1, 1, 1)
			end
		end
		GameTooltip:AddLine("Click: the group buff on someone who lacks it. Right-click: the single one. Shift-click: renew anyway.", 0.6, 0.6, 0.6, true)
	end
	GameTooltip:Show()
end

-- ------------------------------------------------------------------------------------------------
-- the window: the bar's settings, which of each choice, and which buttons there are
-- ------------------------------------------------------------------------------------------------
local cells, ticks = {}, {}
local function WindowUpdate()
	if not win or not win:IsShown() then return end
	local db, char = SBF.DB(), Char()
	for _, c in ipairs(ticks) do
		if c.hideKey then c:SetChecked(not char.hide[c.hideKey]) else c:SetChecked(db[c.key] and true or false) end
	end
	for _, c in ipairs(cells) do
		local _, icon, known = Spell(c.spell)
		local chosen = Picked(c.entry)
		if known then
			c.icon:SetTexture(icon)
			c.back:SetVertexColor(chosen == c.spell and 0.15 or 0.1, chosen == c.spell and 0.6 or 0.09, chosen == c.spell and 0.15 or 0.08, 1)
			c:SetAlpha(chosen == c.spell and 1 or 0.55)
			c:Show()
		else
			c:Hide()
		end
	end
end

local function Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end

local function Tick(x, y, label, tip, get, set)
	local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("TOPLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label.skinSize = 13
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) Layout() end)
	c:SetScript("OnEnter", function(self) Tip(self, label, tip) end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	ticks[#ticks + 1] = c
	return c
end

local function CreateWindow()
	win = CreateFrame("Frame", "ShaggyBuffsClassWindow", UIParent)
	win:SetWidth(380)
	win:SetPoint("CENTER", 0, 60)
	win:SetFrameStrata("HIGH")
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
	tinsert(UISpecialFrames, "ShaggyBuffsClassWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyBuffs")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	local db = SBF.DB()
	local y = -46
	Tick(14, y, "The bar of buttons", "The bar: drag the gem to move it.", nil, function(v) db.bar = v end).key = "bar"
	y = y - 22
	Tick(14, y, "The bar also when I am alone", nil, nil, function(v) db.solo = v end).key = "solo"
	y = y - 22
	Tick(14, y, "Pets get buffs too", "Pets are counted, and buffed, like anyone in the group.", nil, function(v) db.pets = v end).key = "pets"
	y = y - 30
	for _, e in ipairs(entries) do
		if e.pick then
			local head = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
			head.skinSize = 15
			head:SetPoint("TOPLEFT", 16, y - 6)
			head:SetText(e.label)
			for i, id in ipairs(e.pick) do
				local c = CreateFrame("Button", nil, win)
				c:SetWidth(28) c:SetHeight(28)
				c:SetPoint("TOPLEFT", 100 + (i - 1) * 31, y)
				c.back = c:CreateTexture(nil, "BACKGROUND")
				c.back:SetTexture([[Interface\Buttons\WHITE8X8]])
				c.back:SetAllPoints()
				c.icon = c:CreateTexture(nil, "ARTWORK")
				c.icon:SetPoint("TOPLEFT", 2, -2)
				c.icon:SetPoint("BOTTOMRIGHT", -2, 2)
				c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				c.entry, c.spell = e, id
				c:SetScript("OnClick", function()
					if InCombatLockdown() then SBF.Print("not while you are fighting.") return end
					Char().pick[e.key] = id
					Layout()
					WindowUpdate()
				end)
				c:SetScript("OnEnter", function(self) Tip(self, (Spell(id)) or "", "Click: the bar's " .. e.label:lower() .. " button casts this one.") end)
				c:SetScript("OnLeave", function() GameTooltip:Hide() end)
				cells[#cells + 1] = c
			end
			y = y - 34
		end
	end
	y = y - 4
	for _, e in ipairs(entries) do
		local name = e.pick and (e.label .. " button") or (Spell(e.me or e.self or e.one or e.single))
		if name then
			local c = Tick(14, y, e.pick and name or ("Button: " .. name), "A button for it on the bar (when you know the spell).", nil,
				function(v) Char().hide[e.key] = (not v) and true or nil end)
			c.hideKey = e.key
			y = y - 22
		end
	end
	win:SetHeight(-y + 18)
	win:SetScript("OnShow", WindowUpdate)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SBF.ClassWindow()
	if not entries then SBF.Print("nothing for your class here.") return end
	if not win then CreateWindow() end
	if win:IsShown() then win:Hide() else win:Show() end
end

-- ------------------------------------------------------------------------------------------------
-- starting up (Core.lua calls this at login, for every class but the paladin)
-- ------------------------------------------------------------------------------------------------
function SBF.ClassStart()
	if not entries or not SBF.BarBuild then return end
	-- the pack's own group-buff bar is running: leave it to that
	if rawget(_G, "ShaggyGroupBuffsBar") then SBF.classOff = true return end
	bar = SBF.BarBuild()
	for i, e in ipairs(entries) do
		local b = SBF.MakeButton("ShaggyBuffsOwn" .. i)
		b.entry = e
		if not e.pick then b:SetScript("PreClick", Aim) end
		b:SetScript("OnEnter", Tooltip)
		buttons[i] = b
	end
	Layout()
	local t, dirty = 0, false
	local tick = CreateFrame("Frame")
	tick:SetScript("OnUpdate", function(self, e)
		t = t + e
		if t < 1 and not (dirty and t > 0.2) then return end
		t, dirty = 0, false
		Paint()
	end)
	SBF.On("UNIT_AURA", function() dirty = true end)
	local function Again() Layout() end
	SBF.On("PARTY_MEMBERS_CHANGED", Again)
	SBF.On("RAID_ROSTER_UPDATE", Again)
	SBF.On("LEARNED_SPELL_IN_TAB", Again)
	SBF.On("ACTIVE_TALENT_GROUP_CHANGED", Again)
	-- (the last moment to settle what the clicks do: a buff for one person can then be renewed in combat)
	SBF.On("PLAYER_REGEN_DISABLED", Again)
	SBF.On("PLAYER_REGEN_ENABLED", function() if pending then Layout() end end)
	-- the spellbook may not be readable in the very first moment
	SBF.After(3, Layout)
end
