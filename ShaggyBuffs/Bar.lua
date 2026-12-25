--[[
	ShaggyBuffs: the bar. A button for each class you are to bless (only the classes that are here), a "buff"
	button that casts whatever is needed next, and buttons for your aura, Righteous Fury and your seals.
	In the row: the aura first, then the classes and the buff button, Righteous Fury, and the seals last. More
	than one seal can be shown: the others stand above the first.

	The buttons are the game's secure buttons. What a click casts is decided just before the click (PreClick) while
	you are out of combat: the greater blessing on someone of that class who is in range, or with the right button
	the small blessing on whoever lacks it. In combat a button keeps what it was last given.
]]
local SBF = ShaggyBuffs
local floor = math.floor

local SIZE, GAP = 32, 3
local CLASS_TEX = [[Interface\Glues\CharacterCreate\UI-CharacterCreate-Classes]]
local PET_ICON = [[Interface\Icons\Ability_Hunter_BeastCall]]
local WHITE = [[Interface\Buttons\WHITE8X8]]

local bar, handle
local classBtn = {}
local buffBtn, auraBtn, furyBtn
local sealBtns = {}
local active = {}        -- class -> true: here, and blessed by you (whether or not its button is shown)
local ARM = [[Interface\Icons\Spell_Nature_Strength]]              -- the buff button: a flexed arm
local COW = [[Interface\Icons\Spell_Nature_Polymorph_Cow]]         -- ... and a cow, after the secret gem
local QUESTION = [[Interface\Icons\INV_Misc_QuestionMark]]
local pending           -- a layout asked for in combat

local function MyEntry() return SBF.pallys[SBF.me] end

-- has this unit that blessing from me? returns seconds left (or 0)
local function Left(unit, b)
	local bl = SBF.BLESSINGS[b]
	if not bl then return 0 end
	for _, name in ipairs({ bl.great, bl.small }) do
		if name then
			local found, _, _, _, _, _, expires, caster = UnitBuff(unit, name)
			if found and caster == "player" then
				if not expires or expires == 0 then return 9999 end
				return math.max(1, expires - GetTime())
			end
		end
	end
	return 0
end

local function Usable(unit)
	return UnitExists(unit) and UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) and UnitIsVisible(unit)
end

-- which blessing a player gets from me: a small one set for them alone, or the class's
local function BlessingFor(class, name)
	local me = MyEntry()
	if not me then return 0, false end
	local own = me.normal[class] and tonumber(me.normal[class][name])
	if own and own > 0 then return own, true end
	return tonumber(me.assign[class]) or 0, false
end

-- how a class stands: how many lack what they should have, the shortest time left, how many there are
local function ClassState(class)
	local list = SBF.roster[class]
	if not list then return 0, 0, 0 end
	local missing, shortest, n = 0, nil, 0
	for _, m in ipairs(list) do
		local b = BlessingFor(class, m[2])
		if b > 0 and Usable(m[1]) then
			n = n + 1
			local t = Left(m[1], b)
			if t <= 0 then missing = missing + 1
			elseif not shortest or t < shortest then shortest = t end
		end
	end
	return missing, shortest or 0, n
end

-- who to cast on: someone of that class in range; with "small", someone who lacks theirs
local function Pick(class, small)
	local list = SBF.roster[class]
	if not list then return nil end
	local me = MyEntry()
	local classB = me and tonumber(me.assign[class]) or 0
	local best, bestSpell, bestScore
	for _, m in ipairs(list) do
		local unit = m[1]
		if Usable(unit) then
			local b, own = BlessingFor(class, m[2])
			if b > 0 then
				local t = Left(unit, b)
				local bl = SBF.BLESSINGS[b]
				local spell
				if small or own then spell = bl.small else spell = SBF.Known(bl.great) and bl.great or bl.small end
				-- with the left button the class's greater blessing is wanted: not someone with a blessing of their own
				local fits = small and (t <= 0 or own) or (not small and not own and b == classB)
				if fits and spell and SBF.Known(spell) and IsSpellInRange(spell, unit) == 1 then
					local score = (t <= 0 and 100000 or 0) - t
					if not best or score > bestScore then best, bestSpell, bestScore = unit, spell, score end
				end
			end
		end
	end
	return best, bestSpell
end

local function Aim(btn, unit, spell)
	if InCombatLockdown() then return end
	if unit and spell then
		btn:SetAttribute("type", "spell")
		btn:SetAttribute("spell", spell)
		btn:SetAttribute("unit", unit)
	else
		btn:SetAttribute("type", nil)
		btn:SetAttribute("spell", nil)
		btn:SetAttribute("unit", nil)
	end
end

local function TimeText(t)
	if t >= 9999 then return "" end
	if t >= 60 then return floor(t / 60 + 0.5) .. "m" end
	return floor(t) .. "s"
end

-- ------------------------------------------------------------------------------------------------
-- making the buttons
-- ------------------------------------------------------------------------------------------------
local function MakeButton(name)
	local b = CreateFrame("Button", name, bar, "SecureActionButtonTemplate")
	b:SetWidth(SIZE) b:SetHeight(SIZE)
	b:RegisterForClicks("AnyUp")
	b.edge = b:CreateTexture(nil, "BACKGROUND")
	b.edge:SetTexture(WHITE)
	b.edge:SetAllPoints()
	b.edge:SetVertexColor(0.3, 0.27, 0.22, 1)
	b.icon = b:CreateTexture(nil, "BORDER")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.small = b:CreateTexture(nil, "ARTWORK")
	b.small:SetWidth(14) b.small:SetHeight(14)
	b.small:SetPoint("TOPLEFT", 1, -1)
	b.text = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.text:SetPoint("BOTTOMRIGHT", -1, 2)
	b.hl = b:CreateTexture(nil, "HIGHLIGHT")
	b.hl:SetTexture(WHITE)
	b.hl:SetAllPoints()
	b.hl:SetVertexColor(1, 1, 1, 0.15)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:Hide()
	return b
end

local function Colour(b, state)
	if state == "bad" then b.edge:SetVertexColor(0.95, 0.1, 0.08, 1)
	elseif state == "soon" then b.edge:SetVertexColor(0.95, 0.75, 0.1, 1)
	elseif state == "good" then b.edge:SetVertexColor(0.15, 0.6, 0.15, 1)
	else b.edge:SetVertexColor(0.3, 0.27, 0.22, 1) end
end

local function ClassIcon(tex, class)
	local name = SBF.CLASSES[class]
	if name == "PET" then
		tex:SetTexture(PET_ICON)
		tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	else
		tex:SetTexture(CLASS_TEX)
		local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[name]
		if c then tex:SetTexCoord(c[1], c[2], c[3], c[4]) end
	end
end
SBF.ClassIcon = ClassIcon

local function ClassName(class)
	local name = SBF.CLASSES[class]
	if name == "PET" then return "Pets" end
	return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[name]) or name
end
SBF.ClassName = ClassName

-- ------------------------------------------------------------------------------------------------
-- what the buttons show (any time), and which are there (out of combat)
-- ------------------------------------------------------------------------------------------------
local function HasAura(name)
	if not name then return false end
	for i = 1, GetNumShapeshiftForms and GetNumShapeshiftForms() or 0 do
		local _, fname, active = GetShapeshiftFormInfo(i)
		if fname == name then return active and true or false end
	end
	return false
end
local function HasBuff(name) return name ~= nil and UnitBuff("player", name) ~= nil end

local function Paint()
	if not bar or not bar:IsShown() then return end
	local me = MyEntry()
	local warn = SBF.DB().warn or 120
	local worst
	local lacking = 0        -- for the buff button: how many lack theirs
	for class in pairs(active) do
		local b = classBtn[class]
		local missing, shortest, n = ClassState(class)
		lacking = lacking + missing
		if n == 0 then
			b.text:SetText("")
			Colour(b, nil)
		elseif missing > 0 then
			b.text:SetText(missing)
			b.text:SetTextColor(1, 0.3, 0.25)
			Colour(b, "bad")
			worst = "bad"
		else
			b.text:SetText(TimeText(shortest))
			b.text:SetTextColor(1, 1, 1)
			local soon = shortest < warn
			Colour(b, soon and "soon" or "good")
			if soon and worst ~= "bad" then worst = "soon" end
		end
	end
	if buffBtn and buffBtn:IsShown() then
		Colour(buffBtn, worst or "good")
		-- how many lack a blessing of yours
		buffBtn.text:SetText(lacking > 0 and lacking or "")
		buffBtn.text:SetTextColor(1, 0.3, 0.25)
		buffBtn.icon:SetTexture(SBF.DB().moo and COW or ARM)
	end
	if auraBtn and auraBtn:IsShown() then
		local a = me and SBF.AURAS[tonumber(me.aura) or 0]
		Colour(auraBtn, a and (HasAura(a.name) and "good" or "bad") or nil)
	end
	-- the seals: the one that is up is green; when none of them is, the first is red
	local up = false
	for _, b in ipairs(sealBtns) do
		if b:IsShown() then
			local s = SBF.SEALS[b.seal or 0]
			b.up = s and HasBuff(s.name) or false
			if b.up then up = true end
		end
	end
	for i, b in ipairs(sealBtns) do
		if b:IsShown() then Colour(b, b.up and "good" or ((not up and i == 1 and b.seal) and "bad" or nil)) end
	end
	if furyBtn and furyBtn:IsShown() then Colour(furyBtn, HasBuff(SBF.FURY) and "good" or "bad") end
end

-- which seal each seal button casts: what was chosen for it, else the first seal you know that no other has
local function SealPicks()
	local db = SBF.DB()
	local known = {}
	for i, s in ipairs(SBF.SEALS) do if s.name and SBF.Known(s.name) then known[#known + 1] = i end end
	local count = math.max(1, math.min(#known, tonumber(db.sealCount) or 1))
	local picks, used = {}, {}
	for slot = 1, count do
		local s = tonumber(db.sealPicks[slot]) or (slot == 1 and tonumber(db.sealPick)) or 0
		if s > 0 and SBF.SEALS[s] and SBF.Known(SBF.SEALS[s].name) and not used[s] then picks[slot] = s used[s] = true end
	end
	for slot = 1, count do
		if not picks[slot] then
			for _, s in ipairs(known) do if not used[s] then picks[slot] = s used[s] = true break end end
		end
	end
	return picks, #known
end
function SBF.SealsKnown() local _, n = SealPicks() return n end
SBF.SealPicks = SealPicks

local function Layout()
	if not bar then return end
	if InCombatLockdown() then pending = true return end
	pending = nil
	local db = SBF.DB()
	local me = MyEntry()
	local show = db.bar and SBF.isPaladin and me and (db.solo or SBF.InGroup())
	if not show then bar:Hide() return end
	bar:SetScale(db.scale or 1)
	bar:Show()
	local x = 16 + GAP
	local function Place(b)
		b:ClearAllPoints()
		b:SetPoint("LEFT", bar, "LEFT", x, 0)
		b:Show()
		x = x + SIZE + GAP
	end
	-- your aura, first: the one set for you in the assignments (right-click the button for the next one you know)
	if db.aura then
		local a = SBF.AURAS[tonumber(me.aura) or 0]
		if a and a.name and SBF.Known(a.name) then
			auraBtn.icon:SetTexture(a.icon)
			auraBtn:SetAttribute("type1", "spell")
			auraBtn:SetAttribute("spell1", a.name)
		else
			auraBtn.icon:SetTexture(QUESTION)
			auraBtn:SetAttribute("type1", nil)
		end
		Place(auraBtn)
	else
		auraBtn:Hide()
	end
	local any = false
	for class = 1, #SBF.CLASSES do
		local b = classBtn[class]
		local bl = SBF.BLESSINGS[tonumber(me.assign[class]) or 0]
		local own = me.normal[class] and next(me.normal[class])
		active[class] = (SBF.roster[class] and (bl or own)) and true or nil
		if active[class] then any = true end
		-- (the class buttons can be switched off: the buff button then does it all)
		if active[class] and db.classes ~= false then
			b.icon:SetTexture(bl and bl.icon or (SBF.BLESSINGS[select(2, next(me.normal[class]))] or {}).icon)
			Place(b)
		else
			b:Hide()
		end
	end
	if any then Place(buffBtn) else buffBtn:Hide() end
	if db.fury and SBF.Known(SBF.FURY) then
		furyBtn:SetAttribute("type", "spell")
		furyBtn:SetAttribute("spell", SBF.FURY)
		Place(furyBtn)
	else
		furyBtn:Hide()
	end
	-- your seals, last: the first in the row, the others above it (which seals: chosen in the window)
	local picks = db.seal and SealPicks() or {}
	for i, b in ipairs(sealBtns) do
		local s = picks[i] and SBF.SEALS[picks[i]]
		if s then
			b.seal = picks[i]
			b.icon:SetTexture(s.icon)
			b:SetAttribute("type1", "spell")
			b:SetAttribute("spell1", s.name)
			if i == 1 then
				Place(b)
			else
				b:ClearAllPoints()
				b:SetPoint("BOTTOM", sealBtns[i - 1], "TOP", 0, GAP)
				b:Show()
			end
		elseif i == 1 and db.seal then
			-- no seal known yet
			b.seal = nil
			b.icon:SetTexture(QUESTION)
			b:SetAttribute("type1", nil)
			Place(b)
		else
			b:Hide()
		end
	end
	bar:SetWidth(x) bar:SetHeight(SIZE + 4)
	Paint()
end
SBF.BarLayout = Layout

function SBF.BarPlace()
	if not bar or InCombatLockdown() then return end
	local p = SBF.DB().pos.bar
	bar:ClearAllPoints()
	if p then bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
	else bar:SetPoint("TOPLEFT", UIParent, "BOTTOM", 300.5, 176.3) end
end

-- A seal button's seal, changed in the window: the next seal you know (or the one before). One that another
-- button has changes places with it.
local function NextSeal(slot, back)
	if InCombatLockdown() then SBF.Print("not while you are fighting.") return end
	local db = SBF.DB()
	local picks = SealPicks()
	local now = picks[slot] or 0
	if now == 0 then return end
	local s = now
	for _ = 1, #SBF.SEALS do
		s = back and ((s - 2) % #SBF.SEALS + 1) or (s % #SBF.SEALS + 1)
		if SBF.Known(SBF.SEALS[s].name) then break end
	end
	if s == now or not SBF.Known(SBF.SEALS[s].name) then return end
	for i, p in pairs(picks) do db.sealPicks[i] = p end
	for i, p in pairs(picks) do if p == s and i ~= slot then db.sealPicks[i] = now end end
	db.sealPicks[slot] = s
	if slot == 1 then db.sealPick = s end
	Layout()
	if SBF.WindowUpdate then SBF.WindowUpdate() end
end
SBF.NextSeal = NextSeal

-- right-click on the aura button: the next aura you know (as in the assignments, and told to the group)
local function NextAuraPick()
	local me = MyEntry()
	if not me then return end
	local a = SBF.NextAura(SBF.me, me.aura)
	if a == 0 then a = SBF.NextAura(SBF.me, 0) end          -- round again rather than "none"
	if a == 0 then SBF.Print("you know no aura yet.") return end
	SBF.SetAura(SBF.me, a)
	SBF.Print("aura: " .. (SBF.AURAS[a].name or "?") .. ".")
	Layout()
end

local function Build()
	bar = CreateFrame("Frame", "ShaggyBuffsBar", UIParent)
	bar:SetWidth(200) bar:SetHeight(SIZE + 4)
	bar:SetMovable(true)
	bar:SetClampedToScreen(true)
	bar:Hide()
	-- the handle: drag it to move the bar, right-click it for the window
	-- It is the gem of the Shaggy addons, by itself (media\GemRing.tga: the lit one is the left half of the file).
	handle = CreateFrame("Button", "ShaggyBuffsHandle", bar)
	handle:SetWidth(16) handle:SetHeight(16)
	handle:SetPoint("LEFT", 0, 0)
	handle:SetHitRectInsets(-2, -2, -6, -6)       -- small to look at, a little easier to catch
	handle.gem = handle:CreateTexture(nil, "ARTWORK")
	handle.gem:SetTexture([[Interface\AddOns\ShaggyBuffs\media\GemRing]])
	handle.gem:SetTexCoord(0, 112 / 256, 0, 112 / 128)
	handle.gem:SetAllPoints()
	handle.hl = handle:CreateTexture(nil, "HIGHLIGHT")
	handle.hl:SetTexture([[Interface\AddOns\ShaggyBuffs\media\GemRing]])
	handle.hl:SetTexCoord(0, 112 / 256, 0, 112 / 128)
	handle.hl:SetAllPoints()
	handle.hl:SetBlendMode("ADD")
	handle.hl:SetVertexColor(1, 1, 1, 0.35)
	-- lit or dark: the two pictures in the file (lit on the left, dark on the right)
	local function GemLook()
		local a, b = 0, 112 / 256
		if not SBF.DB().gem then a, b = 128 / 256, 240 / 256 end
		handle.gem:SetTexCoord(a, b, 0, 112 / 128)
		handle.hl:SetTexCoord(a, b, 0, 112 / 128)
	end
	GemLook()
	handle:RegisterForDrag("LeftButton")
	handle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	handle:SetScript("OnDragStart", function() if not InCombatLockdown() then bar:StartMoving() end end)
	handle:SetScript("OnDragStop", function()
		bar:StopMovingOrSizing()
		if bar:GetLeft() then SBF.DB().pos.bar = { bar:GetLeft(), bar:GetTop() } end
	end)
	handle:SetScript("OnClick", function(self, mouse)
		if mouse == "RightButton" then ShaggyBuffs_Toggle() return end
		-- a click on the gem lights it or puts it out, and says so, as chat gems do
		local db = SBF.DB()
		db.gem = not db.gem
		GemLook()
		local text = db.gem and "Gem Activated" or "Gem Deactivated"
		-- once in a long while: 1 in 200 the secret one, 1 in 50 a perfect one. The secret one turns the buff
		-- button into a cow, until the gem is clicked again.
		db.moo = nil
		if db.gem then
			local roll = math.random(200)
			-- (the cube recipe, typed while the gem was dark, makes this activation the secret one)
			if SBF.cubed then roll = 1 end
			SBF.cubed = nil
			if roll == 1 then text = "Secret Gem Activated - MOO" db.moo = true
			elseif roll <= 5 then text = "Perfect Gem Activated" end
		end
		if buffBtn then buffBtn.icon:SetTexture(db.moo and COW or ARM) end
		if SBF.ClassLayout then pcall(SBF.ClassLayout) end
		DEFAULT_CHAT_FRAME:AddMessage(text, 0.78, 0.47, 1)
		if PlaySound then pcall(PlaySound, db.gem and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff") end
	end)
	handle:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("ShaggyBuffs")
		GameTooltip:AddLine("Drag to move the bar. Click the gem. Right-click for the " .. (SBF.isPaladin and "assignments." or "settings."), 1, 1, 1)
		GameTooltip:Show()
	end)
	handle:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- every other class puts its own buttons on this bar (Classes.lua)
	if not SBF.isPaladin then SBF.BarPlace() return bar end

	for class = 1, #SBF.CLASSES do
		local b = MakeButton("ShaggyBuffsClass" .. class)
		b.class = class
		ClassIcon(b.small, class)
		b:SetScript("PreClick", function(self, mouse)
			if InCombatLockdown() then return end
			local unit, spell = Pick(class, mouse == "RightButton")
			-- nobody for the greater blessing (they all have one of their own, say): whoever lacks theirs
			if not unit and mouse ~= "RightButton" then unit, spell = Pick(class, true) end
			Aim(self, unit, spell)
			if not unit then
				local missing = ClassState(class)
				if mouse == "RightButton" and missing == 0 then SBF.Print(ClassName(class) .. ": nobody lacks theirs.")
				else SBF.Print(ClassName(class) .. ": nobody in range.") end
			end
		end)
		b:SetScript("OnEnter", function(self)
			local me = MyEntry()
			local bl = me and SBF.BLESSINGS[tonumber(me.assign[class]) or 0]
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(ClassName(class) .. (bl and (": " .. (bl.great or bl.small or "")) or ""))
			for _, m in ipairs(SBF.roster[class] or {}) do
				local want = BlessingFor(class, m[2])
				if want > 0 then
					local t = Usable(m[1]) and Left(m[1], want) or -1
					local right = t < 0 and "|cff999999away|r" or (t == 0 and "|cffff4040missing|r" or TimeText(t))
					GameTooltip:AddDoubleLine(m[2] .. (want ~= (me and tonumber(me.assign[class]) or 0) and (" (" .. SBF.BLESSING_NAMES[want] .. ")") or ""), right, 1, 1, 1, 1, 1, 1)
				end
			end
			GameTooltip:AddLine("Click: the greater blessing. Right-click: the small one on whoever lacks it.", 0.6, 0.6, 0.6, true)
			GameTooltip:Show()
		end)
		classBtn[class] = b
	end

	buffBtn = MakeButton("ShaggyBuffsNext")
	buffBtn.icon:SetTexture(SBF.DB().moo and COW or ARM)
	buffBtn:SetScript("PreClick", function(self, mouse)
		if InCombatLockdown() then return end
		-- whoever lacks a blessing first, then whatever runs out soonest. The greater blessing for the class, the
		-- small one for someone with a blessing of their own (with the right button: small ones only, for those
		-- who lack theirs).
		local small = mouse == "RightButton"
		local me = MyEntry()
		local pick, soonest
		for class in pairs(active) do
			do
				local classB = me and tonumber(me.assign[class]) or 0
				for _, m in ipairs(SBF.roster[class] or {}) do
					local unit = m[1]
					local want, own = BlessingFor(class, m[2])
					if want > 0 and Usable(unit) then
						local t = Left(unit, want)
						local bl = SBF.BLESSINGS[want]
						local spell
						if small or own or want ~= classB then spell = bl.small else spell = SBF.Known(bl.great) and bl.great or bl.small end
						if (not small or t <= 0) and spell and SBF.Known(spell) and IsSpellInRange(spell, unit) == 1 then
							if not pick or t < soonest then pick, soonest = { unit, spell }, t end
						end
					end
				end
			end
		end
		if pick and soonest >= (SBF.DB().warn or 120) then
			-- nothing is close to running out: leave well alone unless Shift is held
			if not IsShiftKeyDown() then pick = nil SBF.Print("everything is up (Shift-click to renew anyway).") end
		elseif not pick then
			SBF.Print(small and "nobody lacks a blessing." or "nobody in range.")
		end
		Aim(self, pick and pick[1], pick and pick[2])
	end)
	buffBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Buff")
		GameTooltip:AddLine("Casts what is needed next: a blessing someone lacks, then the one that runs out soonest. Right-click: small blessings only. Shift-click: renew even when nothing is close to running out.", 1, 1, 1, true)
		GameTooltip:AddLine("The number: how many lack a blessing of yours.", 0.6, 0.6, 0.6, true)
		local me = MyEntry()
		if me then GameTooltip:AddLine("Symbols of Kings: " .. (me.symbols or 0), 0.6, 0.6, 0.6) end
		GameTooltip:Show()
	end)

	auraBtn = MakeButton("ShaggyBuffsAura")
	auraBtn:SetScript("PostClick", function(self, mouse)
		if InCombatLockdown() then return end
		local me = MyEntry()
		-- the right button, or any click while no aura is set: the next aura you know
		if mouse == "RightButton" or not (me and SBF.AURAS[tonumber(me.aura) or 0]) then NextAuraPick() end
	end)
	auraBtn:SetScript("OnEnter", function(self)
		local me = MyEntry()
		local a = me and SBF.AURAS[tonumber(me.aura) or 0]
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(a and a.name or "Aura: none chosen")
		GameTooltip:AddLine(a and "Click to switch it on. Right-click: the next aura you know." or "Click to choose an aura.", 1, 1, 1, true)
		GameTooltip:Show()
	end)

	for i = 1, #SBF.SEALS do
		local b = MakeButton("ShaggyBuffsSeal" .. (i == 1 and "" or i))
		b:SetScript("OnEnter", function(self)
			local s = SBF.SEALS[self.seal or 0]
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(s and s.name or "Seal")
			GameTooltip:AddLine("Click to put it up. Which seal this is: in the window (right-click the gem).", 1, 1, 1, true)
			GameTooltip:Show()
		end)
		sealBtns[i] = b
	end

	furyBtn = MakeButton("ShaggyBuffsFury")
	furyBtn.icon:SetTexture(select(3, GetSpellInfo(25780)))
	furyBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(SBF.FURY or "Righteous Fury")
		GameTooltip:AddLine("Red while it is not on you. Click to cast it.", 1, 1, 1, true)
		GameTooltip:Show()
	end)

	SBF.BarPlace()
end

-- The sure way to the secret gem: with the gem dark, type  /cube Wirt's Leg + Tome of Town Portal  and then
-- light the gem.
SLASH_SHAGGYCUBE1 = "/cube"
SlashCmdList["SHAGGYCUBE"] = function(msg)
	local said = (msg or ""):lower():gsub("[`\226\128\152\153]", "'"):gsub("'+", "'"):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	local a, b = said:match("^(.-) ?%+ ?(.-)$")
	local right = (a == "wirt's leg" and b == "tome of town portal") or (a == "tome of town portal" and b == "wirt's leg")
	if right and bar and not SBF.DB().gem then
		SBF.cubed = true
		DEFAULT_CHAT_FRAME:AddMessage("The cube hums.", 0.78, 0.47, 1)
	else
		SBF.cubed = nil
		DEFAULT_CHAT_FRAME:AddMessage("Nothing happens.", 0.6, 0.6, 0.6)
	end
end

SBF.BarBuild, SBF.MakeButton, SBF.Colour = Build, MakeButton, Colour

tinsert(SBF.onLogin, function()
	if not SBF.isPaladin then return end
	Build()
	Layout()
	-- how things stand: looked at once a second, and at once when a buff changes
	local t, dirty = 0, false
	local tick = CreateFrame("Frame")
	tick:SetScript("OnUpdate", function(self, e)
		t = t + e
		if t < 1 and not (dirty and t > 0.2) then return end
		t, dirty = 0, false
		Paint()
	end)
	SBF.On("UNIT_AURA", function() dirty = true end)
	SBF.On("UPDATE_SHAPESHIFT_FORMS", function() dirty = true end)
	SBF.On("UPDATE_SHAPESHIFT_FORM", function() dirty = true end)
	SBF.On("PLAYER_REGEN_ENABLED", function() if pending then Layout() end end)
end)
