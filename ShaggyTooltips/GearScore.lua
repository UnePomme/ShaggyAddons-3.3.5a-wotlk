--[[
	ShaggyTooltips: GearScore (new code by Shaggy).
	The number is worked out with the GearScore scale that 3.3.5 players know (the one the GearScore addon by
	Mirrikat45 made common), so it matches what others quote: every equipped item scores by its item level,
	quality and slot, and the scores are added up.

	  Item tooltips    "GearScore 271", and how that compares with what you wear in that slot (+34 / -12)
	  Player tooltips  "GearScore 5234 (item level 232)" for players you point at. The game only tells an addon what
	                   someone wears when they are close enough to inspect, so the number appears a moment after you
	                   point at them, and is remembered for the session.
	                   "Talents Protection (0/53/18)" comes with it: the tree with the most points, and the points
	  Character sheet  your own GearScore under your model; the same on the inspect window

	Not asked for in combat, nor while you have someone's inspect window open (it would disturb it).
	/stt has a tick for each.
]]
local ST = ShaggyTooltips
if not ST or ST.ItemScore then return end

-- how much a slot counts
local SLOT = {
	INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1, INVTYPE_2HWEAPON = 2,
	INVTYPE_WEAPON = 1, INVTYPE_WEAPONMAINHAND = 1, INVTYPE_WEAPONOFFHAND = 1, INVTYPE_SHIELD = 1, INVTYPE_HOLDABLE = 1,
	INVTYPE_SHOULDER = 0.75, INVTYPE_HAND = 0.75, INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75,
	INVTYPE_NECK = 0.5625, INVTYPE_WRIST = 0.5625, INVTYPE_FINGER = 0.5625, INVTYPE_CLOAK = 0.5625, INVTYPE_TRINKET = 0.5625,
	INVTYPE_RANGED = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RELIC = 0.3164,
}
-- the scale: (item level - a) / b, by quality; one set for item levels above 120, one for those up to it
local HIGH = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73, 1 } }
local LOW = { [4] = { 26, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8, 2 }, [1] = { 0, 2.25 } }
local SCALE = 1.8618
-- which equipment slots an item of a kind goes in (to compare with what you wear)
local WORN = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_2HWEAPON = { 16 },
	INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 },
	INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

-- an item's score, its item level and where it goes; nil when it is not gear (or the game has not sent it yet)
function ST.ItemScore(link)
	if not link then return nil end
	local name, _, quality, level, _, _, _, _, loc = GetItemInfo(link)
	if not name then return nil end
	local slot = SLOT[loc or ""]
	if not slot or not level then return nil, level, loc end
	local bonus = 1
	if quality == 5 then bonus, quality = 1.3, 4                      -- legendary: as an epic, and a third more
	elseif quality == 0 or quality == 1 then bonus, quality = 0.005, 2 -- grey and white: next to nothing
	elseif quality == 7 then quality, level = 3, 187.05 end            -- heirloom: as a level 80 blue
	local f = (level > 120 and HIGH or LOW)[quality]
	if not f then return 0, level, loc end
	local score = math.floor((level - f[1]) / f[2] * slot * SCALE * bonus)
	return score > 0 and score or 0, level, loc
end

-- grey, white, green, blue, purple, orange, red: one step per thousand
local STEPS = { { 0.55, 0.55, 0.55 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.5, 1 }, { 0.69, 0.28, 0.97 }, { 1, 0.5, 0 }, { 1, 0.25, 0.25 } }
function ST.ScoreColor(score)
	local i = math.floor((score or 0) / 1000)
	local a, b = STEPS[math.min(#STEPS, i + 1)], STEPS[math.min(#STEPS, i + 2)]
	local t = ((score or 0) % 1000) / 1000
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

-- everything a unit wears, added up: score, average item level, and whether every item could be read
function ST.UnitScore(unit)
	if not unit or not UnitExists(unit) then return nil end
	local _, class = UnitClass(unit)
	local total, levels, items, complete = 0, 0, 0, true
	-- two two-handers (Titan's Grip): each counts half
	local both = 1
	local main, off = GetInventoryItemLink(unit, 16), GetInventoryItemLink(unit, 17)
	if main and off then
		local _, _, a = ST.ItemScore(main)
		local _, _, b = ST.ItemScore(off)
		if a == "INVTYPE_2HWEAPON" and b == "INVTYPE_2HWEAPON" then both = 0.5 end
	end
	for slot = 1, 18 do
		if slot ~= 4 then
			local link = GetInventoryItemLink(unit, slot)
			if link then
				local score, level = ST.ItemScore(link)
				if not score then
					complete = false
				else
					-- a hunter's ranged weapon is the main one; the melee weapons are the lesser ones
					if class == "HUNTER" then
						if slot == 16 or slot == 17 then score = score * 0.3164 elseif slot == 18 then score = score * 5.3224 end
					end
					if slot == 16 or slot == 17 then score = score * both end
					total, levels, items = total + score, levels + (level or 0), items + 1
				end
			end
		end
	end
	if items == 0 then return nil end
	return math.floor(total), math.floor(levels / items + 0.5), complete
end

local function DB()
	ShaggyTooltipsDB = ShaggyTooltipsDB or {}
	local db = ShaggyTooltipsDB.tooltips
	if type(db) ~= "table" then db = {} ShaggyTooltipsDB.tooltips = db end
	if db.gs == nil then db.gs = true end
	if db.gsPlayers == nil then db.gsPlayers = true end
	if db.specPlayers == nil then db.specPlayers = true end
	if db.gsSheet == nil then db.gsSheet = true end
	return db
end

-- ------------------------------------------------------------------------------------------------
-- item tooltips (called by ShaggyTooltips.lua for every item tooltip)
-- ------------------------------------------------------------------------------------------------
function ST.AddItemScore(tip, link)
	if not DB().gs then return false end
	local score, _, loc = ST.ItemScore(link)
	if not score or score <= 0 then return false end
	local r, g, b = ST.ScoreColor(score * 12)   -- a single item is about a twelfth of a full set
	local right = tostring(score)
	-- against what you wear there (the weaker of the two for rings, trinkets and one-handers)
	local slots = WORN[loc or ""]
	if slots then
		local worst, same
		for _, s in ipairs(slots) do
			local worn = GetInventoryItemLink("player", s)
			if worn == link then same = true end
			local ws = worn and ST.ItemScore(worn) or 0
			if not worst or ws < worst then worst = ws end
		end
		if worst and not same then
			local d = score - worst
			if d > 0 then right = right .. "  |cff20ff20+" .. d .. "|r"
			elseif d < 0 then right = right .. "  |cffff4040" .. d .. "|r" end
		end
	end
	tip:AddDoubleLine("GearScore", right, 1, 0.82, 0, r, g, b)
	return true
end

-- ------------------------------------------------------------------------------------------------
-- player tooltips
-- ------------------------------------------------------------------------------------------------
local cache = {}      -- name -> { score, level }
local asked           -- { name, guid, at } while waiting for the game to send someone's gear
local lastAsk = 0

local function Text(score, level) return score .. "  |cffaaaaaa(item level " .. level .. ")|r" end

-- a line of the tooltip that may come later than the rest: put in its place when it is there already
local function Line(tip, key, label, text, r, g, b)
	local n = tip[key]
	local left = n and _G["GameTooltipTextLeft" .. n]
	if left and left:GetText() == label then
		local right = _G["GameTooltipTextRight" .. n]
		if right then right:SetText(text) right:SetTextColor(r, g, b) right:Show() end
	else
		tip:AddDoubleLine(label, text, 1, 0.82, 0, r, g, b)
		tip[key] = tip:NumLines()
	end
end

-- is the tooltip still about this player?
local function About(name)
	return GameTooltip:IsShown() and GameTooltip:GetUnit() == name
end

local function ShowOnTip(name, score, level)
	if not DB().gsPlayers or not About(name) then return end
	Line(GameTooltip, "shaggyGS", "GearScore", Text(score, level), ST.ScoreColor(score))
	GameTooltip:Show()
end

-- ---------- talents: the tree with the most points, and the points in all three ----------
local specs = {}      -- name -> { text, when }
local triedSpec = {}  -- name -> when their talents were last asked for
local specAsk         -- { name, class, at } while waiting for the game to send someone's talents

-- "Protection  (0/53/18)", or nil. The game holds the talents of the last player asked about and does not say whose
-- they are: class (its name in the game's code) tells at least that they are not those of another class.
local function SpecText(inspect, class)
	local group = GetActiveTalentGroup and GetActiveTalentGroup(inspect, false) or 1
	local points, best, most = {}, nil, 0
	for i = 1, 3 do
		local name, _, spent, file = GetTalentTabInfo(i, inspect, false, group)
		if not name then return nil end
		if inspect and class and type(file) == "string" and file:upper():sub(1, #class) ~= class then return nil end
		points[i] = spent or 0
		if points[i] > most then best, most = name, points[i] end
	end
	if not best then return nil end
	return best .. "  |cffaaaaaa(" .. table.concat(points, "/") .. ")|r"
end

local function SpecLine(text) Line(GameTooltip, "shaggySpec", "Talents", text, 1, 1, 1) end

local function SpecReady()
	local a = specAsk
	specAsk = nil
	if InspectFrame and InspectFrame:IsShown() and InspectFrame.unit and UnitExists(InspectFrame.unit) then
		a = { name = UnitName(InspectFrame.unit), class = select(2, UnitClass(InspectFrame.unit)), at = GetTime() }
	end
	if not a or not a.name or GetTime() - a.at > 4 then return end
	local text = SpecText(true, a.class)
	if not text then return end
	specs[a.name] = { text, GetTime() }
	if DB().specPlayers and About(a.name) then
		SpecLine(text)
		GameTooltip:Show()
	end
end

local function CanAsk(unit)
	if InCombatLockdown() or not CanInspect(unit) or not CheckInteractDistance(unit, 1) then return false end
	if InspectFrame and InspectFrame:IsShown() then return false end
	return GetTime() - lastAsk > 1.2
end

GameTooltip:HookScript("OnTooltipCleared", function(tip) tip.shaggyGS, tip.shaggySpec = nil, nil end)
GameTooltip:HookScript("OnTooltipSetUnit", function(tip)
	local db = DB()
	if not db.gsPlayers and not db.specPlayers then return end
	local name, unit = tip:GetUnit()
	if not name or not unit or not UnitIsPlayer(unit) then return end
	if UnitIsUnit(unit, "player") then
		local spec = db.specPlayers and SpecText(false)
		if spec then SpecLine(spec) end
		local score, level = ST.UnitScore("player")
		if db.gsPlayers and score then Line(tip, "shaggyGS", "GearScore", Text(score, level), ST.ScoreColor(score)) end
		return
	end
	local c, s = cache[name], specs[name]
	if db.specPlayers and s then SpecLine(s[1]) end
	if db.gsPlayers and c then Line(tip, "shaggyGS", "GearScore", Text(c[1], c[2]), ST.ScoreColor(c[1])) end
	-- ask the game for their gear and talents (again after half a minute: they may have changed something)
	local now = GetTime()
	if ((db.gsPlayers and (not c or now - c[3] > 30)) or (db.specPlayers and now - math.max(s and s[2] or -99, (triedSpec[name] or -99) - 20) > 30)) and CanAsk(unit) then
		lastAsk = now
		triedSpec[name] = now      -- (no answer: not again for ten seconds)
		specAsk = { name = name, class = select(2, UnitClass(unit)), at = now }
		asked = { name = name, guid = UnitGUID(unit), at = lastAsk, unit = unit }
		NotifyInspect(unit)
	end
end)

-- the gear arrives a moment after asking: look a few times, until every item can be read
local waiter = CreateFrame("Frame")
waiter.t = 0
waiter:SetScript("OnUpdate", function(self, e)
	if not asked then return end
	self.t = self.t + e
	if self.t < 0.25 then return end
	self.t = 0
	local a = asked
	local age = GetTime() - a.at
	-- they have to still be the one under the mouse (or your target): that is who the game answers for
	local unit
	for _, u in ipairs({ "mouseover", "target", "focus" }) do
		if UnitGUID(u) == a.guid then unit = u break end
	end
	if not unit or age > 3 then
		asked = nil
		return
	end
	local score, level, complete = ST.UnitScore(unit)
	if score and score > 0 and (complete or age > 2) then
		cache[a.name] = { score, level, GetTime() }
		asked = nil
		ShowOnTip(a.name, score, level)
		if ST.InspectSheet then ST.InspectSheet() end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- the inspect window
-- ------------------------------------------------------------------------------------------------
local function SheetText(sheet)
	-- (on a frame of its own above the model, which would otherwise be drawn over the text)
	local parent = CreateFrame("Frame", nil, sheet)
	parent:SetAllPoints()
	parent:SetFrameLevel((sheet:GetFrameLevel() or 1) + 5)
	local f = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", 74, -252)
	local l = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	l:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -1)
	l:SetText("GearScore")
	f.label = l
	return f
end

local function SetSheet(f, score, level)
	if not f then return end
	-- (ShaggyStats shows it in its panel beside the window, when that is open)
	if score and DB().gsSheet and not (ShaggyStats and ShaggyStats.InspectShown and ShaggyStats.InspectShown()) then
		f:SetText(score)
		f:SetTextColor(ST.ScoreColor(score))
		f.label:SetText("GearScore  |cffaaaaaaitem level " .. level .. "|r")
		f:Show() f.label:Show()
	else
		f:Hide() f.label:Hide()
	end
end

-- (your own character sheet is left alone: only the inspect window shows a score)
local theirs

function ST.InspectSheet()
	if not InspectPaperDollFrame or not InspectFrame or not InspectFrame:IsShown() then return end
	theirs = theirs or SheetText(InspectPaperDollFrame)
	local unit = InspectFrame.unit
	if not unit or not UnitExists(unit) then SetSheet(theirs) return end
	local score, level = ST.UnitScore(unit)
	if score then
		local name = UnitName(unit)
		if name then cache[name] = { score, level, GetTime() } end
	end
	SetSheet(theirs, score, level)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("UNIT_INVENTORY_CHANGED")
ev:RegisterEvent("INSPECT_TALENT_READY")
ev:SetScript("OnEvent", function(self, event, unit)
	if event == "INSPECT_TALENT_READY" then
		SpecReady()
		ST.InspectSheet()
	elseif InspectFrame and InspectFrame:IsShown() and unit == InspectFrame.unit then
		ST.InspectSheet()
	end
end)
