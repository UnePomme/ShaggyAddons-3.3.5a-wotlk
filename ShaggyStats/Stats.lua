--[[
	ShaggyStats: the stats themselves. Each part is a heading and its lines; a line gives its value (and colour)
	and, when pointed at, how it is made up. Everything is read from the game as it stands.
]]
local SS = ShaggyStats
local floor, max = math.floor, math.max

-- the game's numbers for its combat ratings
local CR = { DEFENSE = 2, DODGE = 3, PARRY = 4, BLOCK = 5, HIT_MELEE = 6, HIT_RANGED = 7, HIT_SPELL = 8, CRIT_MELEE = 9,
	CRIT_RANGED = 10, CRIT_SPELL = 11, RESILIENCE = 15, HASTE_MELEE = 18, HASTE_RANGED = 19, HASTE_SPELL = 20,
	EXPERTISE = 24, ARMOR_PEN = 25 }

local function Pct(v) return string.format("%.2f%%", v or 0) end
local function Num(v)
	v = floor((v or 0) + 0.5)
	if v >= 10000 then
		local s = tostring(v)
		return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	end
	return tostring(v)
end
SS.Num = Num
local function Rating(id) return GetCombatRating(id) or 0, GetCombatRatingBonus(id) or 0 end
local GREEN, RED, WHITE = { 0.3, 1, 0.3 }, { 1, 0.35, 0.3 }, { 1, 1, 1 }

local playerClass = select(2, UnitClass("player"))
local function Level() return UnitLevel("player") or 80 end

local function Attribute(i, name)
	return { name, function()
		local _, stat, pos, neg = UnitStat("player", i)
		local c = ((pos or 0) + (neg or 0) > 0 and GREEN) or ((pos or 0) + (neg or 0) < 0 and RED) or WHITE
		return Num(stat), c
	end, function(tip)
		local base, stat, pos, neg = UnitStat("player", i)
		tip:AddDoubleLine("Without buffs", Num((stat or 0) - (pos or 0) - (neg or 0)), 1, 1, 1, 1, 1, 1)
		if (pos or 0) ~= 0 then tip:AddDoubleLine("From buffs", "+" .. Num(pos), 1, 1, 1, 0.3, 1, 0.3) end
		if (neg or 0) ~= 0 then tip:AddDoubleLine("Taken away", Num(neg), 1, 1, 1, 1, 0.35, 0.3) end
	end }
end

local function RatingLine(tip, id, what)
	local r, b = Rating(id)
	tip:AddDoubleLine(what .. " rating", Num(r) .. "  (" .. Pct(b) .. ")", 1, 1, 1, 1, 1, 1)
end

-- Chance to hit: what your hit rating gives, and what talents add on top
local function MeleeHit(id)
	local _, b = Rating(id)
	return (b or 0) + (GetHitModifier and GetHitModifier() or 0)
end
local function SpellHit()
	local _, b = Rating(CR.HIT_SPELL)
	return (b or 0) + (GetSpellHitModifier and GetSpellHitModifier() or 0)
end
-- A line for a hit cap: "reached", or how much is still missing. A raid boss is three levels above you.
local function CapRow(name, need, have, more)
	return { name, function()
		local short = need - have()
		if short <= 0.005 then return "reached", GREEN end
		return Pct(short) .. " short", RED
	end, function(tip)
		tip:AddDoubleLine("Needed against a raid boss", Pct(need), 1, 1, 1, 1, 1, 1)
		tip:AddDoubleLine("You have", Pct(have()), 1, 1, 1, 1, 1, 1)
		if more then tip:AddLine(more, 0.7, 0.7, 0.7, true) end
	end }
end

-- how much of a boss's (level 83) blow your armor takes off
local function ArmorCut(armor, level)
	local k = level > 59 and (400 + 85 * (level + 4.5 * (level - 59))) or (400 + 85 * level)
	return armor / (armor + k) * 100
end

SS.ArmorCut = ArmorCut

local SCHOOLS = { 2, 3, 4, 5, 6, 7 }
local function SpellPower()
	local best = 0
	for _, s in ipairs(SCHOOLS) do best = max(best, GetSpellBonusDamage(s) or 0) end
	return best
end
local function SpellCrit()
	local best = 0
	for _, s in ipairs(SCHOOLS) do best = max(best, GetSpellCritChance(s) or 0) end
	return best
end

local function HasRanged()
	local link = GetInventoryItemLink("player", 18)
	if not link then return false end
	local _, _, _, _, _, _, _, _, loc = GetItemInfo(link)
	return loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT" or loc == "INVTYPE_THROWN"
end

-- what a boss (three levels above you) needs taken off its chance to crit you: 5.6%
local function CritCut()
	local base, mod = UnitDefense("player")
	local skill = (base or 0) + (mod or 0)
	local fromDefense = max(0, (skill - Level() * 5) * 0.04)
	local _, fromResilience = Rating(CR.RESILIENCE)
	return fromDefense + (fromResilience or 0), skill
end

-- what is not enchanted, and how many sockets are empty: read again only when something you wear has changed
-- (an item's link holds its enchant and its gems)
local worn, wornGear
local function Gear()
	local links = {}
	for slot = 1, 18 do links[slot] = GetInventoryItemLink("player", slot) or "-" end
	local now = table.concat(links, ";")
	if now ~= worn or not wornGear then
		local whole
		wornGear, whole = SS.ReadGear("player")
		worn = whole and now or nil
	end
	return wornGear
end
local function Count(n) return n == 0 and "none" or tostring(n), n == 0 and GREEN or RED end
local function Grown() return Level() >= 70 end

local function Talents()
	local group = GetActiveTalentGroup and GetActiveTalentGroup() or 1
	local pts, best, name = {}, 0, nil
	for i = 1, 3 do
		local n, _, p = GetTalentTabInfo(i, false, false, group)
		pts[i] = p or 0
		if pts[i] > best then best, name = pts[i], n end
	end
	if best > 0 then return name, table.concat(pts, " / ") end
end

SS.SECTIONS = {
	{ key = "gear", title = "Gear", rows = {
		{ "GearScore", function()
			local score = SS.GearScore()
			local r, g, b = SS.ScoreColor(score)
			return Num(score), { r, g, b }
		end, function(tip) tip:AddLine("Every piece you wear scored by its item level, quality and slot, and added up: the number players quote.", 1, 1, 1, true) end },
		{ "Item level", function() local _, lvl, n = SS.GearScore() return lvl .. "  (" .. n .. " pieces)", WHITE end,
			function(tip) tip:AddLine("The average item level of what you wear (shirt and tabard left out).", 1, 1, 1, true) end },
		{ "Talents", function() return (Talents()), WHITE end, function(tip) local _, pts = Talents() if pts then tip:AddLine(pts, 1, 1, 1) end end,
			function() return Talents() ~= nil end },
		{ "Not enchanted", function() return Count(#Gear().bare) end, function(tip) for _, s in ipairs(Gear().bare) do tip:AddLine(s, 1, 1, 1) end end, Grown },
		{ "Empty sockets", function() return Count(Gear().empty or 0) end, nil, Grown },
	} },
	{ key = "base", title = "Attributes", rows = {
		Attribute(1, "Strength"), Attribute(2, "Agility"), Attribute(3, "Stamina"), Attribute(4, "Intellect"), Attribute(5, "Spirit"),
		{ "Life", function() return Num(UnitHealthMax("player")), WHITE end },
		{ "Mana", function() return Num(UnitPowerMax("player", 0)), WHITE end, nil, function() return (UnitPowerMax("player", 0) or 0) > 0 end },
	} },
	{ key = "melee", title = "Melee", rows = {
		{ "Damage", function()
			local lo, hi = UnitDamage("player")
			return Num(lo) .. " - " .. Num(hi), WHITE
		end, function(tip)
			local lo, hi, olo, ohi = UnitDamage("player")
			local speed, off = UnitAttackSpeed("player")
			if speed and speed > 0 then tip:AddDoubleLine("Main hand, a second", string.format("%.1f", (lo + hi) / 2 / speed), 1, 1, 1, 1, 1, 1) end
			if off and off > 0 and olo then tip:AddDoubleLine("Off hand", Num(olo) .. " - " .. Num(ohi) .. string.format("  (%.1f a second)", (olo + ohi) / 2 / off), 1, 1, 1, 1, 1, 1) end
		end },
		{ "Attack power", function()
			local base, pos, neg = UnitAttackPower("player")
			return Num(base + pos + neg), (pos + neg > 0 and GREEN) or (pos + neg < 0 and RED) or WHITE
		end },
		{ "Speed", function()
			local main, off = UnitAttackSpeed("player")
			return string.format("%.2f", main or 0) .. (off and string.format(" / %.2f", off) or ""), WHITE
		end },
		{ "Hit", function() return Pct(MeleeHit(CR.HIT_MELEE)), WHITE end, function(tip)
			RatingLine(tip, CR.HIT_MELEE, "Hit")
			if GetHitModifier and (GetHitModifier() or 0) ~= 0 then tip:AddDoubleLine("From talents", Pct(GetHitModifier()), 1, 1, 1, 1, 1, 1) end
			tip:AddLine("A boss is missed 8% of the time (with two weapons, 27%) before this.", 0.7, 0.7, 0.7, true)
		end },
		{ "Crit", function() return Pct(GetCritChance()), WHITE end, function(tip) RatingLine(tip, CR.CRIT_MELEE, "Crit") end },
		{ "Expertise", function()
			local e = GetExpertise()
			return e .. "  (-" .. Pct(GetExpertisePercent()) .. ")", WHITE
		end, function(tip)
			RatingLine(tip, CR.EXPERTISE, "Expertise")
			tip:AddLine("Takes that much off the enemy's chance to dodge or parry you. A boss dodges 6.5%: 26 expertise ends that.", 0.7, 0.7, 0.7, true)
		end },
		{ "Haste", function() local _, b = Rating(CR.HASTE_MELEE) return Pct(b), WHITE end, function(tip) RatingLine(tip, CR.HASTE_MELEE, "Haste") end },
		{ "Armor penetration", function() return Pct(GetArmorPenetration and GetArmorPenetration() or 0), WHITE end, function(tip) RatingLine(tip, CR.ARMOR_PEN, "Armor penetration") end },
		CapRow("Boss hit cap", 8, function() return MeleeHit(CR.HIT_MELEE) end,
			"8% makes sure your special attacks never miss a raid boss. Plain swings with a weapon in each hand would need 27%. Buffs and debuffs on the boss that add to hit are not counted here."),
	} },
	{ key = "ranged", title = "Ranged", show = HasRanged, rows = {
		{ "Damage", function()
			local speed, lo, hi = UnitRangedDamage("player")
			return Num(lo) .. " - " .. Num(hi), WHITE
		end, function(tip)
			local speed, lo, hi = UnitRangedDamage("player")
			if speed and speed > 0 then tip:AddDoubleLine("A second", string.format("%.1f", (lo + hi) / 2 / speed), 1, 1, 1, 1, 1, 1) end
		end },
		{ "Attack power", function()
			local base, pos, neg = UnitRangedAttackPower("player")
			return Num(base + pos + neg), (pos + neg > 0 and GREEN) or (pos + neg < 0 and RED) or WHITE
		end },
		{ "Speed", function() return string.format("%.2f", (UnitRangedDamage("player")) or 0), WHITE end },
		{ "Hit", function() return Pct(MeleeHit(CR.HIT_RANGED)), WHITE end, function(tip) RatingLine(tip, CR.HIT_RANGED, "Hit") end },
		{ "Crit", function() return Pct(GetRangedCritChance()), WHITE end, function(tip) RatingLine(tip, CR.CRIT_RANGED, "Crit") end },
		{ "Haste", function() local _, b = Rating(CR.HASTE_RANGED) return Pct(b), WHITE end, function(tip) RatingLine(tip, CR.HASTE_RANGED, "Haste") end },
		CapRow("Boss hit cap", 8, function() return MeleeHit(CR.HIT_RANGED) end, "8% makes sure your shots never miss a raid boss."),
	} },
	{ key = "spell", title = "Spell", rows = {
		{ "Spell power", function() return Num(SpellPower()), WHITE end, function(tip)
			local names = { [2] = "Holy", [3] = "Fire", [4] = "Nature", [5] = "Frost", [6] = "Shadow", [7] = "Arcane" }
			for _, s in ipairs(SCHOOLS) do tip:AddDoubleLine(names[s], Num(GetSpellBonusDamage(s)), 1, 1, 1, 1, 1, 1) end
		end },
		{ "Healing", function() return Num(GetSpellBonusHealing()), WHITE end },
		{ "Hit", function() return Pct(SpellHit()), WHITE end, function(tip)
			RatingLine(tip, CR.HIT_SPELL, "Hit")
			if GetSpellHitModifier and (GetSpellHitModifier() or 0) ~= 0 then tip:AddDoubleLine("From talents", Pct(GetSpellHitModifier()), 1, 1, 1, 1, 1, 1) end
			tip:AddLine("A boss resists 17% of spells before this.", 0.7, 0.7, 0.7, true)
		end },
		{ "Crit", function() return Pct(SpellCrit()), WHITE end, function(tip) RatingLine(tip, CR.CRIT_SPELL, "Crit") end },
		{ "Haste", function() local _, b = Rating(CR.HASTE_SPELL) return Pct(b), WHITE end, function(tip) RatingLine(tip, CR.HASTE_SPELL, "Haste") end },
		{ "Mana in 5 s", function()
			local base, casting = GetManaRegen()
			return Num((base or 0) * 5) .. " / " .. Num((casting or 0) * 5), WHITE
		end, function(tip) tip:AddLine("Mana back every five seconds: while not casting, and while casting.", 1, 1, 1, true) end,
			function() return (UnitPowerMax("player", 0) or 0) > 0 end },
		{ "Penetration", function() return Num(GetSpellPenetration()), WHITE end, nil, function() return (GetSpellPenetration() or 0) > 0 end },
		CapRow("Boss hit cap", 17, SpellHit,
			"17% makes sure your spells never miss a raid boss. With Misery or Improved Faerie Fire on the boss 14% is enough; those, and other buffs that add to hit, are not counted here."),
	} },
	{ key = "defense", title = "Defenses", rows = {
		{ "Armor", function()
			local _, effective, _, pos, neg = UnitArmor("player")
			return Num(effective), ((pos or 0) + (neg or 0) > 0 and GREEN) or WHITE
		end, function(tip)
			local _, effective = UnitArmor("player")
			tip:AddDoubleLine("Off a blow from your level", Pct(ArmorCut(effective, Level())), 1, 1, 1, 1, 1, 1)
			tip:AddDoubleLine("Off a boss's blow", Pct(ArmorCut(effective, Level() + 3)), 1, 1, 1, 1, 1, 1)
		end },
		{ "Defense", function() local _, skill = CritCut() return Num(skill), WHITE end, function(tip) RatingLine(tip, CR.DEFENSE, "Defense") end },
		{ "Dodge", function() return Pct(GetDodgeChance()), WHITE end, function(tip) RatingLine(tip, CR.DODGE, "Dodge") end },
		{ "Parry", function() return Pct(GetParryChance()), WHITE end, function(tip) RatingLine(tip, CR.PARRY, "Parry") end, function() return (GetParryChance() or 0) > 0 end },
		{ "Block", function() return Pct(GetBlockChance()) .. "  (" .. Num(GetShieldBlock()) .. ")", WHITE end,
			function(tip) RatingLine(tip, CR.BLOCK, "Block") tip:AddLine("The number in brackets is how much a block stops.", 0.7, 0.7, 0.7, true) end,
			function() return (GetBlockChance() or 0) > 0 end },
		{ "Avoidance", function()
			local _, skill = CritCut()
			local miss = 5 + max(0, (skill - Level() * 5) * 0.04)
			return Pct(miss + (GetDodgeChance() or 0) + (GetParryChance() or 0)), WHITE
		end, function(tip) tip:AddLine("Missed, dodged or parried: how often a blow from something your own level does not land at all.", 1, 1, 1, true) end },
		{ "Resilience", function() local r, b = Rating(CR.RESILIENCE) return Num(r) .. "  (" .. Pct(b) .. ")", WHITE end, nil, function() return (GetCombatRating(CR.RESILIENCE) or 0) > 0 end },
		{ "Boss crits", function()
			local cut = CritCut()
			if cut >= 5.6 then return "cannot", GREEN end
			return Pct(5.6 - cut) .. " left", RED
		end, function(tip)
			local cut = CritCut()
			tip:AddDoubleLine("Taken off its chance to crit you", Pct(cut), 1, 1, 1, 1, 1, 1)
			tip:AddLine("A raid boss crits 5.6% of the time. Defense above your level's cap and resilience take that away: 540 defense at level 80 does it alone.", 0.7, 0.7, 0.7, true)
		end, function() local _, skill = CritCut() return skill > Level() * 5 or (GetCombatRating(CR.RESILIENCE) or 0) > 0 end },
	} },
}

-- which parts start folded away, by class (until you fold or open one yourself)
local FOLDED = {
	MAGE = { melee = true }, WARLOCK = { melee = true }, PRIEST = { melee = true },
	HUNTER = { spell = true }, WARRIOR = { spell = true }, ROGUE = { spell = true }, DEATHKNIGHT = { spell = true },
}
function SS.Folded(key)
	local c = SS.Char()
	-- (another player's: by what you folded there, or else by what their class has little use for)
	local theirs = key:match("^their_(.+)")
	if theirs then
		if c.theirs and c.theirs[key] ~= nil then return c.theirs[key] end
		return (FOLDED[SS.theirClass or ""] or {})[theirs] and true or false
	end
	if c.folded then return c.folded[key] and true or false end
	return (FOLDED[playerClass] or {})[key] and true or false
end
function SS.Fold(key)
	local c = SS.Char()
	if key:find("^their_") then
		local now = SS.Folded(key)
		c.theirs = c.theirs or {}
		c.theirs[key] = not now
		return
	end
	if not c.folded then
		c.folded = {}
		for k, v in pairs(FOLDED[playerClass] or {}) do c.folded[k] = v end
	end
	c.folded[key] = (not c.folded[key]) and true or nil
end
