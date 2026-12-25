--[[
	ShaggyStats (new code by Shaggy): every stat of your character at once, in a panel beside the character sheet.
	  Gear          your GearScore and average item level
	  Attributes    strength, agility, stamina, intellect, spirit, life and mana
	  Melee         damage, attack power, speed, hit, crit, expertise, haste, armor penetration
	  Ranged        the same for a bow, gun or thrown weapon
	  Spell         spell power, healing, hit, crit, haste, mana every five seconds, penetration
	  Defenses      armor, defense, dodge, parry, block, resilience, and for tanks whether a boss can still crit you
	Beside the inspect window: the same for the player you look at, worked out from their gear, talents and class (Inspect.lua).
	Click a heading to fold that part away; what is folded is remembered for each character. Point at a line for
	how it is made up. /sstats opens the character sheet with the panel.
	Settings: ShaggyStatsDB (the account) and ShaggyStatsCharDB (what this character has folded).
]]
ShaggyStats = {}
local SS = ShaggyStats

function SS.DB()
	if type(ShaggyStatsDB) ~= "table" then ShaggyStatsDB = {} end
	local db = ShaggyStatsDB
	if db.shown == nil then db.shown = true end
	if db.inspect == nil then db.inspect = true end      -- (the same for the panel beside the inspect window)
	return db
end

function SS.Char()
	if type(ShaggyStatsCharDB) ~= "table" then ShaggyStatsCharDB = {} end
	local c = ShaggyStatsCharDB
	if type(c.folded) ~= "table" then c.folded = nil end      -- nil: not chosen yet (the class decides, see Stats.lua)
	return c
end

function SS.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyStats|r: " .. tostring(msg)) end

-- ------------------------------------------------------------------------------------------------
-- GearScore, on the scale 3.3.5 players know (the one the GearScore addon by Mirrikat45 made common): every
-- equipped item scores by its item level, quality and slot, and the scores are added up.
-- ------------------------------------------------------------------------------------------------
local SLOT = {
	INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1, INVTYPE_2HWEAPON = 2,
	INVTYPE_WEAPON = 1, INVTYPE_WEAPONMAINHAND = 1, INVTYPE_WEAPONOFFHAND = 1, INVTYPE_SHIELD = 1, INVTYPE_HOLDABLE = 1,
	INVTYPE_SHOULDER = 0.75, INVTYPE_HAND = 0.75, INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75,
	INVTYPE_NECK = 0.5625, INVTYPE_WRIST = 0.5625, INVTYPE_FINGER = 0.5625, INVTYPE_CLOAK = 0.5625, INVTYPE_TRINKET = 0.5625,
	INVTYPE_RANGED = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RELIC = 0.3164,
}
local HIGH = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73, 1 } }
local LOW = { [4] = { 26, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8, 2 }, [1] = { 0, 2.25 } }
local SCALE = 1.8618

local function ItemScore(link)
	if not link then return nil end
	local name, _, quality, level, _, _, _, _, loc = GetItemInfo(link)
	if not name then return nil end
	local slot = SLOT[loc or ""]
	if not slot or not level then return nil, level, loc end
	local bonus = 1
	if quality == 5 then bonus, quality = 1.3, 4
	elseif quality == 0 or quality == 1 then bonus, quality = 0.005, 2
	elseif quality == 7 then quality, level = 3, 187.05 end
	local f = (level > 120 and HIGH or LOW)[quality]
	if not f then return 0, level, loc end
	local score = math.floor((level - f[1]) / f[2] * slot * SCALE * bonus)
	return score > 0 and score or 0, level, loc
end

local STEPS = { { 0.55, 0.55, 0.55 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.5, 1 }, { 0.69, 0.28, 0.97 }, { 1, 0.5, 0 }, { 1, 0.25, 0.25 } }
function SS.ScoreColor(score)
	local i = math.floor((score or 0) / 1000)
	local a, b = STEPS[math.min(#STEPS, i + 1)], STEPS[math.min(#STEPS, i + 2)]
	local t = ((score or 0) % 1000) / 1000
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

-- what you (or another player) wear, added up: score, average item level, how many pieces
function SS.GearScore(unit)
	unit = unit or "player"
	local _, class = UnitClass(unit)
	local total, levels, items = 0, 0, 0
	local both = 1
	local _, _, a = ItemScore(GetInventoryItemLink(unit, 16))
	local _, _, b = ItemScore(GetInventoryItemLink(unit, 17))
	if a == "INVTYPE_2HWEAPON" and b == "INVTYPE_2HWEAPON" then both = 0.5 end       -- two two-handers: each counts half
	for slot = 1, 18 do
		if slot ~= 4 then
			local score, level = ItemScore(GetInventoryItemLink(unit, slot))
			if score then
				-- a hunter's ranged weapon is the main one
				if class == "HUNTER" then
					if slot == 16 or slot == 17 then score = score * 0.3164 elseif slot == 18 then score = score * 5.3224 end
				end
				if slot == 16 or slot == 17 then score = score * both end
				total, levels, items = total + score, levels + (level or 0), items + 1
			end
		end
	end
	if items == 0 then return 0, 0, 0 end
	return math.floor(total), math.floor(levels / items + 0.5), items
end

SLASH_SHAGGYSTATS1 = "/sstats"
SLASH_SHAGGYSTATS2 = "/shaggystats"
SlashCmdList["SHAGGYSTATS"] = function(msg)
	if (msg or ""):lower():find("check") and SS.Check then SS.Check() else ShaggyStats_Toggle() end
end

-- ShaggyHub's "Open": the character sheet, with the panel
function ShaggyStats_Toggle()
	SS.DB().shown = true
	-- (open on another of its tabs, reputation say: over to the sheet)
	if CharacterFrame and not (CharacterFrame:IsShown() and PaperDollFrame:IsShown()) then
		ToggleCharacter("PaperDollFrame")
	elseif SS.PanelRefresh then
		SS.PanelRefresh()
	end
end
