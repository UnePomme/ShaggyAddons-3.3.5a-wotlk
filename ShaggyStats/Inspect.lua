--[[
	ShaggyStats: the same panel beside the inspect window, for the player you are looking at.
	The game tells nobody another player's stats. It does tell their gear, talents, race, class, level, life, mana and
	attack speed; the rest is worked out here the way the game itself does it: what the race and class have at that
	level, what every item gives (with its gems, enchants, socket and set bonuses, read from the item texts), and what
	passive talents add. Buffs are not in it, nor warrior stances and death knight presences.
	The numbers behind it are in InspectData.lua. /sstats check works out your own stats this way, beside the real ones.
]]
local SS = ShaggyStats
local floor, max = math.floor, math.max
local WHITE, GREEN, RED, GREY = { 1, 1, 1 }, { 0.3, 1, 0.3 }, { 1, 0.35, 0.3 }, { 0.6, 0.6, 0.6 }

-- ------------------------------------------------------------------------------------------------
-- reading one line of an item's text
-- ------------------------------------------------------------------------------------------------
local NAMES = {
	strength = "str", agility = "agi", stamina = "sta", intellect = "int", spirit = "spi", ["all stats"] = "all", stats = "all",
	health = "life", mana = "mana", armor = "armor", ["block value"] = "blockvalue", ["shield block value"] = "blockvalue", block = "blockvalue",
	["block value of your shield"] = "blockvalue",
	["attack power"] = "ap", ["ranged attack power"] = "rap", ["melee attack power"] = "ap",
	["hit rating"] = "hit", ["critical strike rating"] = "crit", ["crit rating"] = "crit", ["critical rating"] = "crit", ["critical strike"] = "crit",
	["melee critical strike rating"] = "crit", ["ranged critical strike rating"] = "crit", ["ranged hit rating"] = "hit",
	["haste rating"] = "haste", ["ranged haste rating"] = "haste", ["expertise rating"] = "exp", expertise = "exp", ["armor penetration rating"] = "arp", ["armor penetration"] = "arp",
	["spell power"] = "sp", ["spell damage and healing"] = "sp", ["damage and healing spells"] = "sp",
	["damage and healing done by magical spells and effects"] = "sp", ["spell penetration"] = "pen",
	["defense rating"] = "def", defense = "def", ["dodge rating"] = "dodge", dodge = "dodge", ["parry rating"] = "parry", parry = "parry",
	["block rating"] = "block", ["shield block rating"] = "block", ["resilience rating"] = "res", resilience = "res",
	["weapon damage"] = "weapon", damage = "weapon",
}

-- enchants whose text on the item does not say what they give, by their number in the item's link
local SILENT = {
	[3731] = { "hit", 28 }, [3223] = { "parry", 15 }, [3849] = { "blockvalue", 81 },            -- weapon chains, titanium plating
	[3605] = { "agi", 23 }, [3878] = { "sta", 45 },                                              -- flexweave underlay, mind amplification dish
	[3722] = { "spi", 1 }, [3728] = { "spi", 1 }, [3730] = { "spi", 1 },                         -- the tailors' embroideries
	-- (stoneskin gargoyle and nerubian carapace give defense itself, 25 and 13 of it: said here as the rating that would)
	[3847] = { "def", 123 }, [3883] = { "def", 64 },
}

local function Add(t, name, n)
	name = NAMES[name]
	if not name then return false end
	if name == "all" then
		for _, k in ipairs({ "str", "agi", "sta", "int", "spi" }) do t[k] = (t[k] or 0) + n end
	else
		t[name] = (t[name] or 0) + n
	end
	return true
end

-- "+20 Strength", "+12 Agility and +15 Stamina", "125 Armor", "+10 Mana every 5 seconds": added to t
local function ReadPlus(t, text)
	text = text:lower():gsub("%.$", "")
	text = text:match("^%a[%a ]- %((%+.-)%)$") or text     -- "Reinforced (+40 Armor)"
	-- meta gems that raise something by a part of itself
	local more = text:match("(%d+)%% increased armor value from items")
	if more then t.armorpct = (t.armorpct or 0) + tonumber(more) end
	more = text:match("%+(%d+)%% intellect")
	if more then t.intpct = (t.intpct or 0) + tonumber(more) end
	more = text:match("%+(%d+)%% shield block value")
	if more then t.blockpct = (t.blockpct or 0) + tonumber(more) end
	-- (mana back over time first, and out of the way: the 5 in it is no stat)
	text = text:gsub("%+?(%d+) mana[ /][per/ev y]*(%d+) sec%a*", function(n, s)
		t.mp5 = (t.mp5 or 0) + tonumber(n) * 5 / max(1, tonumber(s))
		return ""
	end)
	text = text:gsub(" and ", ";"):gsub("[,&/]", ";"):gsub(" %+", ";+")
	for part in text:gmatch("[^;]+") do
		local sign, n, name = part:match("^%s*([%+%-]?)(%d+)%s+(%a[%a ]-)%s*$")
		if n then Add(t, name, (sign == "-" and -1 or 1) * tonumber(n)) end
	end
end

-- "Improves critical strike rating by 45.": only a line that says just that (not "... for 10 sec" or "when struck ...")
local function ReadGives(t, text)
	text = text:lower():gsub("%.$", "")
	local n = text:match("^restores (%d+) mana per 5 sec%a*$")
	if n then t.mp5 = (t.mp5 or 0) + tonumber(n) return end
	n = text:match("^increases attack power by (%d+) in cat, bear")
	if n then t.feral = (t.feral or 0) + tonumber(n) return end
	local verb, name
	verb, name, n = text:match("^(%a+) (.-) by (%d+)$")
	if verb ~= "increases" and verb ~= "improves" then
		if text:find("^%+") then ReadPlus(t, text) end
		return
	end
	name = name:gsub(" by up to$", ""):gsub("^your ", ""):gsub("^the ", "")
	Add(t, name, tonumber(n))
end
SS.ReadPlus, SS.ReadGives = ReadPlus, ReadGives     -- (for testing)

-- ------------------------------------------------------------------------------------------------
-- reading everything a player wears
-- ------------------------------------------------------------------------------------------------
local scan
local function After(text, format)     -- what follows the fixed start of one of the game's texts ("Equip:", "Set: %s")
	local start = format:gsub("%%s.*$", "")
	if text:sub(1, #start) == start then return (text:sub(#start + 1):gsub("^%s+", "")) end
end
local SOCKETS = { [EMPTY_SOCKET_RED or "Red Socket"] = true, [EMPTY_SOCKET_YELLOW or "Yellow Socket"] = true, [EMPTY_SOCKET_BLUE or "Blue Socket"] = true,
	[EMPTY_SOCKET_META or "Meta Socket"] = true, [EMPTY_SOCKET_NO_COLOR or "Prismatic Socket"] = true }
local ENCHANTABLE = { { 1, "Head" }, { 3, "Shoulders" }, { 15, "Back" }, { 5, "Chest" }, { 9, "Wrists" }, { 10, "Hands" }, { 7, "Legs" }, { 8, "Feet" },
	{ 16, "Main hand" }, { 17, "Off hand" } }

local function ScanSlot(unit, slot, t, sets)
	scan:SetOwner(UIParent, "ANCHOR_NONE")
	scan:ClearLines()
	scan:SetInventoryItem(unit, slot)
	local lines = scan:NumLines() or 0
	if lines == 0 then return false end
	local set
	local before = t.weapon or 0
	for i = 1, lines do
		local fs = _G["ShaggyStatsScanTextLeft" .. i]
		local text = fs and fs:GetText()
		if text and text ~= "" then
			if i == 1 and text == (RETRIEVING_ITEM_INFO or "Retrieving item information") then return false end
			-- (grey: a socket or set bonus, or a meta gem, that is not in force)
			local r, g, b = fs:GetTextColor()
			local grey = text:find("^|c%x%x808080") or (r and r < 0.6 and math.abs(r - g) < 0.02 and math.abs(g - b) < 0.02)
			text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
			local name, have = text:match("^(.+) %((%d+)/%d+%)$")
			local lo, hi = text:match("^(%d+) %- (%d+) %a* ?Damage$")
			if lo and slot >= 16 and not (t.arms and t.arms[slot]) then
				local right = _G["ShaggyStatsScanTextRight" .. i]
				local speed = right and tostring(right:GetText() or ""):match("(%d+[%.,]%d+)")
				t.arms = t.arms or {}
				t.arms[slot] = { lo = tonumber(lo), hi = tonumber(hi), speed = tonumber(speed and (speed:gsub(",", ".")) or "") or 2 }
			elseif name and i > 1 then
				set = sets[name] or { count = 0, gives = {} }
				sets[name] = set
				set.count = set.count + 1
				set.said = tonumber(have)
			elseif SOCKETS[text] then
				t.empty = (t.empty or 0) + 1
			elseif not grey and i > 1 then
				local rest = After(text, ITEM_SOCKET_BONUS or "Socket Bonus: %s")
				if rest then
					ReadPlus(t, rest)
				else
					rest = After(text, ITEM_SET_BONUS or "Set: %s")
					if rest then
						if set then set.gives[rest] = true end
					else
						rest = After(text, ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:")
						if rest then ReadGives(t, rest) else ReadPlus(t, text) end
					end
				end
			end
		end
	end
	-- (weapon damage from an enchant or a scope counts for that weapon alone)
	local arm = t.arms and t.arms[slot]
	if arm then arm.lo, arm.hi = arm.lo + (t.weapon or 0) - before, arm.hi + (t.weapon or 0) - before end
	return true
end

-- the stats their gear gives, and whether every piece could be read (the game may still be fetching some)
function SS.ReadGear(unit)
	scan = scan or CreateFrame("GameTooltip", "ShaggyStatsScan", nil, "GameTooltipTemplate")
	local t, sets, whole = { bare = {} }, {}, true
	for slot = 1, 18 do
		local link = slot ~= 4 and GetInventoryItemLink(unit, slot)
		if link then
			if not ScanSlot(unit, slot, t, sets) then whole = false end
			local gives = SILENT[tonumber(link:match("item:%-?%d+:(%d+)") or 0)]
			if gives then t[gives[1]] = (t[gives[1]] or 0) + gives[2] end
		end
	end
	scan:Hide()
	for _, set in pairs(sets) do
		-- (only when the text counts the pieces as we do: then it speaks of this player's set and not of yours)
		if set.said == set.count then for gives in pairs(set.gives) do ReadGives(t, gives) end end
	end
	for _, e in ipairs(ENCHANTABLE) do
		local link = GetInventoryItemLink(unit, e[1])
		if link then
			local _, _, _, _, _, _, _, _, loc = GetItemInfo(link)
			local enchant = link:match("item:%-?%d+:(%-?%d+)")
			if enchant == "0" and not (e[1] == 17 and loc == "INVTYPE_HOLDABLE") then t.bare[#t.bare + 1] = e[2] end
		end
	end
	return t, whole
end

-- ------------------------------------------------------------------------------------------------
-- working the stats out (the way the game's own server does it)
-- ------------------------------------------------------------------------------------------------
local DATA = SS.DATA
local STATS = { "str", "agi", "sta", "int", "spi" }
local lists = {}
local function At(packed, lvl, sep)        -- the piece for a level out of a packed list
	local l = lists[packed]
	if not l then
		l = {}
		for one in packed:gmatch(sep or "[^,]+") do l[#l + 1] = one end
		lists[packed] = l
	end
	return l[max(1, math.min(80, lvl))]
end

local DODGE = { -- what the class starts with, dodge for each point of crit from agility, and where dodge and parry level off
	WARRIOR = { 3.664, 0.85, 0.956, 88.129021, 47.003525 }, PALADIN = { 3.4943, 1, 0.956, 88.129021, 47.003525 },
	HUNTER = { -4.0873, 1.11, 0.988, 145.560408, 145.560408 }, ROGUE = { 2.0957, 2, 0.988, 145.560408, 145.560408 },
	PRIEST = { 3.4178, 1, 0.983, 150.37594, 0 }, DEATHKNIGHT = { 3.664, 0.85, 0.956, 88.129021, 47.003525 },
	SHAMAN = { 2.108, 1.6, 0.988, 145.560408, 145.560408 }, MAGE = { 3.6587, 1, 0.983, 150.37594, 0 },
	WARLOCK = { 2.4211, 0.97, 0.983, 150.37594, 0 }, DRUID = { 5.6097, 2, 0.972, 116.890707, 0 },
}
local PARRIES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, DEATHKNIGHT = true }
local BLOCKS = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local QUICK = { PALADIN = true, DEATHKNIGHT = true, SHAMAN = true, DRUID = true }     -- (melee haste rating goes further for these)
local KINDS = { ["One-Handed Axes"] = 0, ["Two-Handed Axes"] = 1, Bows = 2, Guns = 3, ["One-Handed Maces"] = 4, ["Two-Handed Maces"] = 5, Polearms = 6,
	["One-Handed Swords"] = 7, ["Two-Handed Swords"] = 8, Staves = 10, ["Fist Weapons"] = 13, Miscellaneous = 14, Daggers = 15, Thrown = 16,
	Crossbows = 18, Wands = 19, ["Fishing Poles"] = 20 }
-- expertise a race has with a kind of weapon
local RACE_SKILL = { Human = { 3, [4] = true, [5] = true, [7] = true, [8] = true }, Orc = { 5, [0] = true, [1] = true, [13] = true },
	Dwarf = { 5, [4] = true, [5] = true } }

local function Kind(unit, slot)
	local link = GetInventoryItemLink(unit, slot)
	if not link then return nil end
	local _, _, _, _, _, _, sub, _, loc = GetItemInfo(link)
	return KINDS[sub or ""], loc
end
local function Bit(mask, n) return floor(mask / 2 ^ n) % 2 == 1 end

-- the form a druid is in shows in what they run on, or in a buff everyone can see
local function Form(unit, class)
	if class ~= "DRUID" then return class == "WARRIOR" and 18 or nil end        -- (18: berserker stance, for the one talent that needs it)
	local power = UnitPowerType(unit)
	if power == 3 then return 0 elseif power == 1 then return 7 end
	for i = 1, 40 do
		local name = UnitBuff(unit, i)
		if not name then break end
		if name == "Moonkin Form" then return 30 elseif name == "Tree of Life" then return 1 end
	end
end

local function TalentRanks(unit, each)
	local theirs = not UnitIsUnit(unit, "player")
	local group = GetActiveTalentGroup and GetActiveTalentGroup(theirs) or 1
	for tab = 1, GetNumTalentTabs(theirs) or 0 do
		for i = 1, GetNumTalents(tab, theirs) or 0 do
			local _, _, _, _, rank = GetTalentInfo(tab, i, theirs, false, group)
			if rank and rank > 0 then
				local link = GetTalentLink(tab, i, theirs, false, group)
				local id = link and tonumber(link:match("talent:(%d+)"))
				if id then each(id, rank) end
			end
		end
	end
end

-- everything on the sheet for a player, from what their gear gives (ReadGear)
function SS.Estimate(unit, gear)
	local _, class = UnitClass(unit)
	local _, race = UnitRace(unit)
	local level = UnitLevel(unit) or 80
	local v = { level = level, class = class, base = {}, more = {} }
	if not class or not DATA.class[class] then return nil end
	local function G(k) return gear[k] or 0 end
	local function R(k) return G(k) / tonumber(At(DATA.rating[k], level)) end

	-- talents, split by what they do
	local hand, off, far = Kind(unit, 16), Kind(unit, 17), Kind(unit, 18)
	local _, offLoc = Kind(unit, 17)
	local shield = offLoc == "INVTYPE_SHIELD"
	local form = Form(unit, class)
	local T, pct, ofStat = {}, {}, {}
	local function Sum(k, n) T[k] = (T[k] or 0) + n end
	local school = {}
	TalentRanks(unit, function(id, rank)
		for _, e in ipairs(DATA.talents[id] or {}) do
			local what, n, misc = e[1], e[2][rank] or e[2][#e[2]], e[3]
			local ok, okFar = true, true
			if e[4] then ok = form ~= nil and Bit(e[4], form) okFar = ok end
			if e[5] then
				local cls, mask = e[5]:match("(%d+):(%d+)")
				mask = tonumber(mask)
				if cls == "2" then
					okFar = ok and far ~= nil and Bit(mask, far)
					ok = ok and hand ~= nil and Bit(mask, hand)
				else
					ok = ok and shield
				end
			end
			if what == "stat" then
				if ok then
					for i, k in ipairs(STATS) do if misc == -1 or misc == i - 1 then pct[k] = (pct[k] or 1) * (1 + n / 100) end end
				end
			elseif what == "schoolcrit" then
				if ok then for b = 1, 6 do if Bit(misc, b) then school[b] = (school[b] or 0) + n end end end
			elseif what:find("ofstat$") or what == "casting" then
				if ok then
					if what == "casting" then Sum("casting", n) else ofStat[#ofStat + 1] = { what, n, STATS[misc + 1] } end
				end
			else
				if ok then Sum(what, n) end
				if okFar then Sum("far_" .. what, n) end
			end
		end
	end)
	if race == "Human" then pct.spi = (pct.spi or 1) * 1.03 elseif race == "Gnome" then pct.int = (pct.int or 1) * 1.05
	elseif race == "Draenei" then Sum("hit", 1) Sum("far_hit", 1) Sum("spellhit", 1) end
	local skill = RACE_SKILL[race]
	local mainSkill = skill and hand and skill[hand] and skill[1] or 0

	if G("intpct") > 0 then pct.int = (pct.int or 1) * (1 + G("intpct") / 100) end

	-- attributes
	local start = {}
	for n in At(DATA.class[class], level, "[^;]+"):gmatch("%d+") do start[#start + 1] = tonumber(n) end
	for i, k in ipairs(STATS) do
		local base = start[i] + (DATA.race[race] and DATA.race[race][i] or 0)
		v.base[k] = base
		v[k] = floor((base + G(k)) * (pct[k] or 1))
		v.more[k] = v[k] - base - G(k)
	end
	local function OfStat(what)
		local n = 0
		for _, e in ipairs(ofStat) do if e[1] == what and e[3] then n = n + v[e[3]] * e[2] / 100 end end
		return n
	end

	-- armor
	local items = G("armor") * (1 + (T.armor or 0) / 100) * (1 + G("armorpct") / 100)
	if form == 7 or form == 30 then items = items * 4.7 end
	v.armor = items + v.agi * 2

	-- attack power
	local ap
	if class == "WARRIOR" or class == "PALADIN" or class == "DEATHKNIGHT" then ap = level * 3 + v.str * 2 - 20
	elseif class == "HUNTER" or class == "SHAMAN" or class == "ROGUE" then ap = level * 2 + v.str + v.agi - 20
	elseif class == "DRUID" then
		ap = v.str * 2 - 20
		if form == 0 or form == 7 or form == 30 then
			ap = ap + G("feral") * (1 + (form ~= 30 and (T.predatoryweapon or 0) or 0) / 100) + (form == 0 and v.agi or 0)
				+ (form ~= 30 and level * (T.predatory or 0) / 100 or 0)
		end
	else ap = v.str - 10 end
	ap = ap + G("ap") + OfStat("apofstat")
	if (T.apofarmor or 0) > 0 then ap = ap + v.armor / T.apofarmor end
	v.ap = max(0, ap * (1 + (T.ap or 0) / 100))
	local rap = v.agi - 10
	if class == "HUNTER" then rap = rap + level * 2 elseif class == "ROGUE" or class == "WARRIOR" then rap = rap + level end
	v.rap = max(0, rap + G("ap") + G("rap") + OfStat("rapofstat"))

	-- hit, crit, haste, expertise
	v.hit = R("hit") + (T.hit or 0)
	v.farhit = R("hit") + (T.far_hit or 0)
	local m = DATA.melee[class]
	local perAgi = tonumber(At(m[2], level))
	local crit = m[1] + v.agi * perAgi + R("crit") + (T.allcrit or 0)
	v.crit = crit + (T.crit or 0)
	v.farcrit = crit + (T.far_crit or 0) + ((race == "Dwarf" and far == 3 or race == "Troll" and (far == 2 or far == 18)) and 1 or 0)
	local fromHaste = 1 + R("haste") * (QUICK[class] and 1.3 or 1) / 100
	v.haste = (fromHaste * (1 + (T.haste or 0) / 100) - 1) * 100
	v.farhaste = R("haste")
	v.expertise = floor(R("exp")) + (T.expertise or 0) + mainSkill
	v.arp = math.min(100, R("arp"))
	v.arptalent = T.arp or 0

	-- weapon damage (attack power gives one damage a second for each 14)
	local arms = gear.arms or {}
	local plus = 1 + (T.damage or 0) / 100
	if arms[16] and form ~= 0 and form ~= 7 then
		local w = arms[16]
		v.speed = w.speed / (1 + v.haste / 100)
		v.lo, v.hi = (w.lo + v.ap / 14 * w.speed) * plus, (w.hi + v.ap / 14 * w.speed) * plus
	end
	if arms[18] and far ~= 19 then
		local w = arms[18]
		plus = 1 + (T.far_damage or 0) / 100
		v.farspeed = w.speed / (1 + v.farhaste / 100)
		v.farlo, v.farhi = (w.lo + v.rap / 14 * w.speed) * plus, (w.hi + v.rap / 14 * w.speed) * plus
	end

	-- spells
	v.sp = G("sp") + OfStat("spofstat") + v.ap * (T.spofap or 0) / 100
	v.heal = G("sp") + OfStat("healofstat") + v.ap * (T.healofap or 0) / 100
	v.spellhit = G("hit") / tonumber(At(DATA.rating.spellhit, level)) + (T.spellhit or 0)
	local best = 0
	for _, n in pairs(school) do best = max(best, n) end
	local sc = DATA.spell[class]
	v.spellcrit = sc[1] + v.int * tonumber(At(sc[2], level)) + R("crit") + (T.spellcrit or 0) + (T.allcrit or 0) + best
	v.spellhaste = ((1 + R("haste") / 100) * (1 + (T.spellhaste or 0) / 100) - 1) * 100
	local spirit = math.sqrt(v.int) * v.spi * tonumber(At(DATA.regen[class][2], level)) * 5
	local flat = G("mp5") + OfStat("regenofstat")
	v.mp5, v.mp5casting = spirit + flat, spirit * math.min(100, T.casting or 0) / 100 + flat
	v.pen = G("pen")

	-- defenses
	v.def = level * 5 + floor(R("def"))
	local fromDef = floor(R("def")) * 0.04
	local d = DODGE[class]
	local function Level(n, cap) return n > 0 and n * cap / (n + cap * d[3]) or 0 end     -- (the more of it, the less each point gives)
	local perDodge = perAgi * d[2] / 1.15
	v.dodge = max(0, d[1] + v.base.agi * perDodge + (T.dodge or 0) + Level((v.agi - v.base.agi) * perDodge + fromDef + R("dodge"), d[4]))
	v.parry = 0
	if (PARRIES[class] or T.canparry) and hand then
		local parry = G("parry") + (class == "DEATHKNIGHT" and v.str * 0.25 or 0)       -- (a death knight parries with strength)
		v.parry = 5 + (T.parry or 0) + Level(parry / tonumber(At(DATA.rating.parry, level)) + fromDef, d[5])
	end
	v.block, v.blockvalue = 0, 0
	if shield and BLOCKS[class] then
		v.block = 5 + fromDef + R("block") + (T.block or 0)
		v.blockvalue = max(0, (G("blockvalue") + v.str * 0.5 - 10) * (1 + ((T.blockvalue or 0) + G("blockpct")) / 100))
	end
	v.avoid = 5 + fromDef + v.dodge + v.parry
	v.res, v.respct = G("res"), R("res")
	v.uncrit = fromDef + v.respct - (T.uncrit or 0)
	return v
end

-- ------------------------------------------------------------------------------------------------
-- the lines of the panel: the same as on your own sheet
-- ------------------------------------------------------------------------------------------------
local unit, gear, v = nil, { bare = {} }, nil

local Num = SS.Num
local function Pct(n) return string.format("%.2f%%", n or 0) end
local function Note(tip, text) tip:AddLine(text, 0.7, 0.7, 0.7, true) end
local function Two(tip, a, b) tip:AddDoubleLine(a, b, 1, 1, 1, 1, 1, 1) end
local function GearLine(tip, key, what) Two(tip, what .. " rating on gear", Num(gear[key] or 0)) end

local function Talents()
	local group = GetActiveTalentGroup and GetActiveTalentGroup(true) or 1
	local pts, best, name = {}, 0, nil
	for i = 1, 3 do
		local n, _, p = GetTalentTabInfo(i, true, false, group)
		pts[i] = p or 0
		if pts[i] > best then best, name = pts[i], n end
	end
	if best > 0 then return name, table.concat(pts, " / ") end
end

local function Attribute(label, key)
	return { label, function() return Num(v[key]), WHITE end, function(tip)
		Two(tip, "Race and class", Num(v.base[key]))
		Two(tip, "From gear", "+" .. Num(gear[key] or 0))
		if v.more[key] > 0 then Two(tip, "Talents and race", "+" .. Num(v.more[key])) end
	end }
end
local function Percent(label, key, rating, what, note)
	return { label, function() return Pct(v[key]), WHITE end, function(tip)
		if rating then GearLine(tip, rating, what) end
		if note then Note(tip, note) end
	end }
end
local function Cap(need, key, note)
	return { "Boss hit cap", function()
		local short = need - v[key]
		if short <= 0.005 then return "reached", GREEN end
		return Pct(short) .. " short", RED
	end, function(tip)
		Two(tip, "Needed against a raid boss", Pct(need))
		Two(tip, "They have", Pct(v[key]))
		Note(tip, note)
	end }
end
local function Damage(lo, hi, speed)
	return function() return Num(v[lo]) .. " - " .. Num(v[hi]), WHITE end,
		function(tip) Two(tip, "A second", string.format("%.1f", (v[lo] + v[hi]) / 2 / v[speed])) end, function() return v[lo] ~= nil end
end
local function HasMana() return (UnitPowerMax(unit, 0) or 0) > 0 end

local SECTIONS = {
	{ key = "their_gear", title = "Gear", rows = {
		{ "GearScore", function()
			local score = SS.GearScore(unit)
			local r, g, b = SS.ScoreColor(score)
			return Num(score), { r, g, b }
		end },
		{ "Item level", function() local _, lvl, n = SS.GearScore(unit) return lvl .. "  (" .. n .. " pieces)", WHITE end },
		{ "Talents", function() return (Talents()), WHITE end, function(tip) local _, pts = Talents() if pts then tip:AddLine(pts, 1, 1, 1) end end,
			function() return Talents() ~= nil end },
		{ "Not enchanted", function() return #gear.bare == 0 and "none" or tostring(#gear.bare), #gear.bare == 0 and GREEN or RED end,
			function(tip) for _, s in ipairs(gear.bare) do tip:AddLine(s, 1, 1, 1) end end, function() return v.level >= 70 end },
		{ "Empty sockets", function() return (gear.empty or 0) == 0 and "none" or tostring(gear.empty), (gear.empty or 0) == 0 and GREEN or RED end, nil,
			function() return v.level >= 70 end },
	} },
	{ key = "their_base", title = "Attributes", rows = {
		Attribute("Strength", "str"), Attribute("Agility", "agi"), Attribute("Stamina", "sta"), Attribute("Intellect", "int"), Attribute("Spirit", "spi"),
		{ "Life", function() return Num(UnitHealthMax(unit)), WHITE end, function(tip) Note(tip, "Their real life, with buffs.") end },
		{ "Mana", function() return Num(UnitPowerMax(unit, 0)), WHITE end, function(tip) Note(tip, "Their real mana, with buffs.") end, HasMana },
	} },
	{ key = "their_melee", title = "Melee", rows = {
		{ "Damage", Damage("lo", "hi", "speed") },
		{ "Attack power", function() return Num(v.ap), WHITE end, function(tip) Two(tip, "Written on gear", Num(gear.ap or 0)) end },
		{ "Speed", function()
			local main, off = UnitAttackSpeed(unit)
			return string.format("%.2f", main or 0) .. (off and string.format(" / %.2f", off) or ""), WHITE
		end, function(tip) Note(tip, "Their real speed, with buffs.") end },
		Percent("Hit", "hit", "hit", "Hit", "A boss is missed 8% of the time (with two weapons, 27%) before this."),
		Percent("Crit", "crit", "crit", "Crit"),
		{ "Expertise", function() return Num(v.expertise) .. "  (-" .. Pct(v.expertise * 0.25) .. ")", WHITE end, function(tip)
			GearLine(tip, "exp", "Expertise")
			Note(tip, "Takes that much off the enemy's chance to dodge or parry them. A boss dodges 6.5%: 26 expertise ends that.")
		end },
		Percent("Haste", "haste", "haste", "Haste"),
		{ "Armor penetration", function() return Pct(v.arp), WHITE end, function(tip)
			GearLine(tip, "arp", "Armor penetration")
			if v.arptalent > 0 then Two(tip, "Talents add", Pct(v.arptalent)) end
		end },
		Cap(8, "hit", "8% makes sure special attacks never miss a raid boss. Plain swings with a weapon in each hand would need 27%."),
	} },
	{ key = "their_ranged", title = "Ranged", show = function() return v.farlo ~= nil end, rows = {
		{ "Damage", Damage("farlo", "farhi", "farspeed") },
		{ "Attack power", function() return Num(v.rap), WHITE end },
		{ "Speed", function() return string.format("%.2f", v.farspeed), WHITE end, function(tip) Note(tip, "A hunter's quiver or ammo pouch makes it quicker than this.") end },
		Percent("Hit", "farhit", "hit", "Hit"), Percent("Crit", "farcrit", "crit", "Crit"), Percent("Haste", "farhaste", "haste", "Haste"),
		Cap(8, "farhit", "8% makes sure shots never miss a raid boss."),
	} },
	{ key = "their_spell", title = "Spell", rows = {
		{ "Spell power", function() return Num(v.sp), WHITE end, function(tip) Two(tip, "Written on gear", Num(gear.sp or 0)) end },
		{ "Healing", function() return Num(v.heal), WHITE end },
		Percent("Hit", "spellhit", "hit", "Hit", "A boss resists 17% of spells before this."),
		Percent("Crit", "spellcrit", "crit", "Crit"), Percent("Haste", "spellhaste", "haste", "Haste"),
		{ "Mana in 5 s", function() return Num(v.mp5) .. " / " .. Num(v.mp5casting), WHITE end,
			function(tip) tip:AddLine("Mana back every five seconds: while not casting, and while casting.", 1, 1, 1, true) end, HasMana },
		{ "Penetration", function() return Num(v.pen), WHITE end, nil, function() return v.pen > 0 end },
		Cap(17, "spellhit", "17% makes sure spells never miss a raid boss."),
	} },
	{ key = "their_defense", title = "Defenses", rows = {
		{ "Armor", function() return Num(v.armor), WHITE end, function(tip)
			Two(tip, "Off a blow from their level", Pct(SS.ArmorCut(v.armor, v.level)))
			Two(tip, "Off a boss's blow", Pct(SS.ArmorCut(v.armor, v.level + 3)))
		end },
		{ "Defense", function() return Num(v.def), WHITE end, function(tip) GearLine(tip, "def", "Defense") end },
		Percent("Dodge", "dodge", "dodge", "Dodge"),
		{ "Parry", function() return Pct(v.parry), WHITE end, function(tip) GearLine(tip, "parry", "Parry") end, function() return v.parry > 0 end },
		{ "Block", function() return Pct(v.block) .. "  (" .. Num(v.blockvalue) .. ")", WHITE end, function(tip)
			GearLine(tip, "block", "Block")
			Note(tip, "The number in brackets is how much a block stops.")
		end, function() return v.block > 0 end },
		{ "Avoidance", function() return Pct(v.avoid), WHITE end,
			function(tip) tip:AddLine("Missed, dodged or parried: how often a blow from something their own level does not land at all.", 1, 1, 1, true) end },
		{ "Resilience", function() return Num(v.res) .. "  (" .. Pct(v.respct) .. ")", WHITE end, nil, function() return v.res > 0 end },
		{ "Boss crits", function()
			if v.uncrit >= 5.6 then return "cannot", GREEN end
			return Pct(5.6 - v.uncrit) .. " left", RED
		end, function(tip)
			Two(tip, "Taken off its chance to crit them", Pct(v.uncrit))
			Note(tip, "A raid boss crits 5.6% of the time. Defense, resilience and some talents take that away.")
		end, function() return v.uncrit > 0 end },
	} },
}

-- your own stats worked out this way, beside what the game says: how far the working out can be trusted
function SS.Check()
	local own = SS.ReadGear("player")
	local e = SS.Estimate("player", own)
	if not e then return end
	local function Stat(i) return (select(2, UnitStat("player", i))) end
	local a, b, c = UnitAttackPower("player")
	local ra, rb, rc = UnitRangedAttackPower("player")
	local lo, hi = UnitDamage("player")
	local function Best(f) local n = 0 for s = 2, 7 do n = max(n, f(s) or 0) end return n end
	local d, dm = UnitDefense("player")
	SS.Print("worked out / real (take buffs off first: they are only in the real one)")
	for _, l in ipairs({ { "Strength", e.str, Stat(1) }, { "Agility", e.agi, Stat(2) }, { "Stamina", e.sta, Stat(3) }, { "Intellect", e.int, Stat(4) },
		{ "Spirit", e.spi, Stat(5) }, { "Attack power", e.ap, a + b + c }, { "Ranged attack power", e.rap, ra + rb + rc }, { "Damage, low", e.lo or 0, lo }, { "Damage, high", e.hi or 0, hi },
		{ "Crit", e.crit, GetCritChance() }, { "Hit", e.hit, (GetCombatRatingBonus(6) or 0) + (GetHitModifier and GetHitModifier() or 0) },
		{ "Expertise", e.expertise, GetExpertise() }, { "Haste", e.haste, GetCombatRatingBonus(18) }, { "Armor penetration", e.arp, GetArmorPenetration and GetArmorPenetration() or 0 },
		{ "Spell power", e.sp, Best(GetSpellBonusDamage) }, { "Healing", e.heal, GetSpellBonusHealing() }, { "Spell crit", e.spellcrit, Best(GetSpellCritChance) },
		{ "Mana in 5 s", e.mp5, (GetManaRegen() or 0) * 5 }, { "while casting", e.mp5casting, (select(2, GetManaRegen()) or 0) * 5 },
		{ "Armor", e.armor, (select(2, UnitArmor("player"))) }, { "Defense", e.def, d + dm }, { "Dodge", e.dodge, GetDodgeChance() }, { "Parry", e.parry, GetParryChance() },
		{ "Block", e.block, GetBlockChance() }, { "Block value", e.blockvalue, GetShieldBlock() }, { "Resilience", e.res, GetCombatRating(15) } }) do
		local off = math.abs((l[2] or 0) - (l[3] or 0))
		local same = off <= max(1, math.abs(l[3] or 0) * 0.01)
		DEFAULT_CHAT_FRAME:AddMessage(("  %s: %s%.2f / %.2f|r"):format(l[1], same and "|cff4dff4d" or "|cffff5a4d", l[2] or 0, l[3] or 0))
	end
end

-- ------------------------------------------------------------------------------------------------
-- the panel, its button, and when to read again
-- ------------------------------------------------------------------------------------------------
local panel, toggle
local seen, tries = nil, 0

-- (ShaggyTooltips writes a GearScore over the model there: not needed while the panel says it)
function SS.InspectShown() return panel and SS.DB().inspect and true or false end

local function Fill()
	v = SS.Estimate(unit, gear)
	SS.theirClass = v and v.class
	if v then SS.FillPanel(panel, SECTIONS) end
end

local function Links()
	local out = { UnitGUID(unit) or "?" }
	for slot = 1, 18 do out[#out + 1] = GetInventoryItemLink(unit, slot) or "-" end
	return table.concat(out, "|")
end

local function Look(anew)
	unit = InspectFrame and InspectFrame.unit
	if not unit or not UnitExists(unit) or not panel:IsShown() then return end
	local now = Links()
	if now ~= seen then seen, tries = now, 0 elseif tries >= 12 and not anew then return end
	-- (read until every piece is there: the game may need a moment to fetch an item it has not met before)
	local whole
	gear, whole = SS.ReadGear(unit)
	gear.read = true
	tries = whole and 99 or tries + 1
	Fill()
end

local function Place()
	if not panel then return end
	local on = SS.DB().inspect
	if on then panel:Show() Look(true) else panel:Hide() end
	toggle:SetText(on and "<" or ">")
	if ShaggyTooltips and ShaggyTooltips.InspectSheet then pcall(ShaggyTooltips.InspectSheet) end
end

-- their guild, under the line with their level and class
local guild
local function Guild()
	if not guild then return end
	local who = InspectFrame and InspectFrame.unit
	guild:SetText(who and UnitExists(who) and GetGuildInfo(who) or "")
end

local function Create()
	if panel or not InspectFrame or not InspectPaperDollFrame then return end
	panel = SS.NewPanel("ShaggyStatsInspect", InspectPaperDollFrame, InspectFrame, "Stats  |cff8c8c8cwithout buffs|r", function() Look(true) end)
	toggle = SS.NewToggle("ShaggyStatsInspectToggle", InspectPaperDollFrame, InspectFrame, function() return SS.DB().inspect end, function()
		SS.DB().inspect = not SS.DB().inspect
		Place()
	end)
	-- the figure as on your own sheet: as tall as its frame, turned and sized with the mouse (each player from the start)
	local model = rawget(_G, "InspectModelFrame")
	pcall(SS.StretchModel, model, InspectPaperDollFrame, { "InspectMainHandSlot", "InspectSecondaryHandSlot", "InspectRangedSlot" })
	local reset = SS.MouseModel(model, "InspectModelRotateLeftButton", "InspectModelRotateRightButton", 0, 0)
	guild = InspectPaperDollFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	guild:SetPoint("TOP", InspectLevelText, "BOTTOM", 0, -3)
	-- (the game writes the level line whenever the window opens or turns to another player)
	if InspectPaperDollFrame_SetLevel then hooksecurefunc("InspectPaperDollFrame_SetLevel", Guild) end
	InspectPaperDollFrame:HookScript("OnShow", function() seen = nil Guild() if reset then reset() end Place() end)
	local wait = 0
	panel:SetScript("OnUpdate", function(self, e)
		wait = wait + e
		if wait < 0.5 then return end
		wait = 0
		Look()
	end)
	if InspectPaperDollFrame:IsShown() then Guild() Place() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("INSPECT_TALENT_READY")
ev:RegisterEvent("UNIT_MAXHEALTH")
ev:SetScript("OnEvent", function(self, event, arg)
	if event == "PLAYER_LOGIN" or (event == "ADDON_LOADED" and arg == "Blizzard_InspectUI") then
		Create()     -- (the game loads its inspect window the first time it is needed)
	elseif event == "INSPECT_TALENT_READY" and guild then
		Guild()
		if panel:IsVisible() and gear.read then Fill() end
	elseif panel and panel:IsVisible() and arg == unit and gear.read then
		Fill()
	end
end)
