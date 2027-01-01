--[[
	ShaggyTooltips: what a creature's tooltip tells (new code by Shaggy). It does what MobInfo2 does, but nothing has to be killed
	first: the list (Creatures.lua, made by build-creatures.py) is the server's own.
	  Max health, max mana
	  Killed        how often you or your group have killed it (this character)
	  Kills to level  how many of it make a level, and what each gives (not at the highest level): with your rested
	                  experience, your heirlooms and the experience rate of your character counted in
	  Damage, DPS   what it hits for, before your armor, how often, and what that makes a second
	  Low health    what it does when it is nearly dead: runs away, calls for help, or the spells it casts then
	  Gold per kill its coins, on average
	  Skinning      the skill it asks, green when you have it (herbs, ore and engineers' scrap the same)
	  Pockets       what a rogue finds
	  Reputation    what killing it gives or takes
	  Can use       what it can do to you: stun, fear, silence and so on, with the spell that does it (Shift: all of its spells)
	  Immune        to which stuns, slows, fears and so on it is immune, and to which kinds of magic
	  Drops         only while Shift is held: all of it, with the chance and what things are worth
	The tooltip of a creature or a player in the world is at the mouse (a setting).
	In a dungeon or raid it goes by the difficulty you are in.
]]
local ST = ShaggyTooltips
local C = ShaggyCreatures
if not ST or not C or ST.Mob then return end
local floor, max, min = math.floor, math.max, math.min
local GREY = "|cff999999"
local function On(key) return ST.Settings()[key] end

-- ------------------------------------------------------------------------------------------------
-- the list, taken apart when it is asked for
-- ------------------------------------------------------------------------------------------------
local function Row(blocks, n)
	local b = blocks[floor(n / 1000)]
	if not b then return nil end
	local key = n .. "="
	local from
	if b:sub(1, #key) == key then from = #key + 1
	else
		local _, e = b:find("\n" .. key, 1, true)
		if not e then return nil end
		from = e + 1
	end
	return b:sub(from, (b:find("\n", from, true) or #b + 1) - 1)
end

local things = {}
-- a thing: its quality, what a merchant pays, its name
local function Thing(id)
	local t = things[id]
	if not t then
		local q, sell, name = (Row(C.item, id) or "1" .. "0 item " .. id):match("^(%d)(%d+) (.*)$")
		t = { tonumber(q), tonumber(sell), name }
		things[id] = t
	end
	return t
end

-- a list of loot: { { id, chance, how many, only for a quest } ... }, world = { [quality] = chance }
local loots = {}
local function Loot(n)
	n = tonumber(n)
	if not n then return nil end
	local l = loots[n]
	if l then return l end
	l = { world = {} }
	for part in (C.list[n] or ""):gmatch("%S+") do
		local q, ch = part:match("^w(%d):(.+)$")
		if q then l.world[tonumber(q)] = tonumber(ch) else
			local id, chance, many, quest = part:match("^(%d+):([%d%.]+)%*?([%d%.]*)(q?)$")
			if id then l[#l + 1] = { tonumber(id), tonumber(chance), tonumber(many) or 1, quest == "q" } end
		end
	end
	loots[n] = l
	return l
end

local known = {}
local function Get(id)
	local c = known[id]
	if c == nil then
		local s = Row(C.creature, id)
		if not s then known[id] = false return nil end
		local f = { strsplit("|", s) }
		c = { id = id, loot = Loot(f[1]), pockets = Loot(f[3]), rep = f[7], land = tonumber(f[9]), xp = tonumber(f[10]) or 1 }
		local n, how = (f[2] or ""):match("^(%d+)(%a)$")
		if n then c.skin, c.how = Loot(n), how end
		local low, high = (f[4] or ""):match("^(%d+)%-(%d+)$")
		c.coins = low and (low + high) / 2 or 0
		local mech, school, taunt = (f[5] or ""):match("^(%x+)%.(%x+)(t?)$")
		if mech then c.mech, c.school, c.taunt = tonumber(mech, 16), tonumber(school, 16), taunt == "t" end
		if f[6] and f[6] ~= "" then
			c.resist = {}
			for k, v in f[6]:gmatch("(%d):(%d+)") do c.resist[tonumber(k)] = tonumber(v) end
		end
		if f[8] and f[8] ~= "" then
			c.harder = {}
			for d in f[8]:gmatch("%d+") do c.harder[#c.harder + 1] = tonumber(d) end
		end
		local least, most, every, school = (f[11] or ""):match("^(%d+)%-(%d+)%-([%d%.]+)%-?(%d?)$")
		if least then c.hits = { tonumber(least), tonumber(most), every, tonumber(school) } end
		c.low = f[12]
		c.can = f[13]
		known[id] = c
	end
	return c or nil
end

-- as it is in the difficulty you are in
local function Here(c)
	if not c or not c.harder then return c end
	local _, kind, level, _, _, heroic, dynamic = GetInstanceInfo()
	if kind ~= "party" and kind ~= "raid" then return c end
	level = level or 1
	if kind == "raid" and dynamic and heroic == 1 and level <= 2 then level = level + 2 end
	local other = level > 1 and c.harder[level - 1]
	return other and other > 0 and Get(other) or c
end

function ST.IdOf(guid)
	local kind = guid and guid:sub(3, 5)
	if kind == "F13" or kind == "F15" or kind == "F53" then return tonumber(guid:sub(8, 12), 16) end
end
function ST.Mob(id) return Get(id) end

-- ------------------------------------------------------------------------------------------------
-- how often it was killed
-- ------------------------------------------------------------------------------------------------
local function Kills()
	local all = ShaggyTooltipsDB.kills
	if type(all) ~= "table" then all = {} ShaggyTooltipsDB.kills = all end
	local key = (GetRealmName() or "?") .. "-" .. (UnitName("player") or "?")
	all[key] = all[key] or {}
	return all[key]
end

-- ------------------------------------------------------------------------------------------------
-- the lines
-- ------------------------------------------------------------------------------------------------
-- the experience for one, by the game's own rules: at the usual rate, not rested, no heirlooms (kind: normal, elite...)
local function Experience(c, level, kind)
	local mine = UnitLevel("player")
	local grey = mine <= 5 and 0 or mine <= 39 and mine - 5 - floor(mine / 10) or mine <= 59 and mine - 1 - floor(mine / 5) or mine - 9
	if level <= grey then return 0 end
	local base = c.land == 2 and 580 or c.land == 1 and 235 or 45
	local xp
	if level >= mine then xp = floor(((mine * 5 + base) * (20 + min(level - mine, 4)) / 10 + 1) / 2)
	else
		local zero = 17
		for _, z in ipairs({ { 8, 5 }, { 10, 6 }, { 12, 7 }, { 16, 8 }, { 20, 9 }, { 30, 11 }, { 40, 12 }, { 45, 13 }, { 50, 14 }, { 55, 15 }, { 60, 16 } }) do
			if mine < z[1] then zero = z[2] break end
		end
		xp = (mine * 5 + base) * (zero + level - mine) / zero
	end
	if kind == "elite" or kind == "rareelite" or kind == "worldboss" then xp = xp * (IsInInstance() and 2.75 or 2) end
	xp = xp * c.xp
	local n = GetNumPartyMembers() + 1
	return xp * (({ 1, 1, 1.166, 1.3, 1.4 })[n] or 1) / n
end

-- what your heirlooms add: a tenth each for shoulders and chest, a twentieth for the Dread Pirate Ring
local function Heirlooms()
	local m = 1
	if GetInventoryItemQuality("player", 3) == 7 then m = m * 1.1 end
	if GetInventoryItemQuality("player", 5) == 7 then m = m * 1.1 end
	for slot = 11, 12 do
		local link = GetInventoryItemLink("player", slot)
		if link and link:find("item:50255:", 1, true) then m = m * 1.05 break end
	end
	return m
end

-- The experience rate of your character (a server may let you set your own, or run a faster one): the game tells no
-- addon what it is, so it is read off what your own kills gave. The middle one of the last five counts.
local function Rates()
	local all = ShaggyTooltipsDB.xpRates
	if type(all) ~= "table" then all = {} ShaggyTooltipsDB.xpRates = all end
	local key = (GetRealmName() or "?") .. "-" .. (UnitName("player") or "?")
	if type(all[key]) ~= "table" then all[key] = {} end
	return all[key]
end
local function Rate()
	local seen = Rates()
	if #seen == 0 then return 1 end
	local s = {}
	for i, v in ipairs(seen) do s[i] = v end
	table.sort(s)
	return s[math.ceil(#s / 2)]
end
local function Learn(should, got)
	if should < 1 or got < 1 then return end
	local r = got / should
	-- (a whole or half rate, as servers have them, when it is as good as one: what is left is rounding)
	local near = floor(r * 2 + 0.5) / 2
	if near > 0 and math.abs(r - near) / near < 0.04 then r = near else r = floor(r * 100 + 0.5) / 100 end
	if r < 0.05 or r > 100 then return end
	local seen = Rates()
	seen[#seen + 1] = r
	while #seen > 5 do table.remove(seen, 1) end
end

-- how many of it make your level, what one gives now, and whether that is with rested experience
local function ToLevel(c, level, kind)
	local one = floor(Experience(c, level, kind) * Heirlooms() * Rate() + 0.5)
	if one < 1 then return nil end
	local need = UnitXPMax("player") - UnitXP("player")
	-- (rested: each gives as much again, until what you have rested is used up)
	local rest = GetXPExhaustion() or 0
	if rest <= 0 then return math.ceil(need / one), one, false end
	local kills = need <= rest * 2 and math.ceil(need / (one * 2)) or math.ceil((need - rest) / one)
	return kills, one + min(one, rest), true
end

local function PriceOf(id)
	local t = Thing(id)
	local market = t[1] > 0 and ShaggyPrices and ShaggyPrices.Get(id)
	-- (the auction house keeps a twentieth)
	return max(t[2], (market or 0) * 0.95)
end
local SKILL = { s = "Skinning", h = "Herbalism", m = "Mining", e = "Engineering" }
local function SkillOf(name)
	for i = 1, GetNumSkillLines() do
		local n, head, _, rank = GetSkillLineInfo(i)
		if n == name and not head then return rank end
	end
end

-- the game's kinds of hindrance: number -> name
local MECH = { [1] = "Mind control", [2] = "Disorient", [3] = "Disarm", [5] = "Fear", [6] = "Grip", [7] = "Root", [9] = "Silence", [10] = "Sleep", [11] = "Slow",
	[12] = "Stun", [13] = "Freeze", [14] = "Incapacitate", [15] = "Bleed", [17] = "Polymorph", [18] = "Banish", [20] = "Shackle", [23] = "Turn", [24] = "Horror",
	[26] = "Interrupt", [30] = "Sap" }
local ORDER = { 12, 14, 30, 17, 13, 5, 23, 24, 18, 20, 10, 2, 1, 7, 11, 6, 9, 26, 3, 15 }
local SCHOOL = { [0] = "Physical", "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }
local function Bit(mask, n) return floor(mask / 2 ^ n) % 2 == 1 end
local function Immune(c)
	local out = {}
	if not c.mech then return out end
	for i = 0, 6 do if Bit(c.school, i) then out[#out + 1] = SCHOOL[i] end end
	if c.taunt then out[#out + 1] = "Taunt" end
	for _, n in ipairs(ORDER) do if Bit(c.mech, n) then out[#out + 1] = MECH[n] end end
	return out
end

-- what it can do to you: the letter in the list -> its name (in the order of the list: the worst first)
local CAN = { t = "Stun", f = "Fear", s = "Silence", c = "Incapacitate", p = "Polymorph", z = "Sleep", d = "Disorient", m = "Mind control", r = "Root", w = "Slow",
	a = "Disarm", i = "Interrupt", k = "Knock back", h = "Less healing", b = "Mana burn" }
local function Can(list, all)
	local out = {}
	for kind, spells in (list or ""):gmatch("(%a)([%d,]+)") do
		local names, met = {}, {}
		for id in spells:gmatch("%d+") do
			local name = GetSpellInfo(tonumber(id))
			if name and not met[name] and (all or #names == 0) then met[name] = true names[#names + 1] = name end
		end
		local what = CAN[kind]
		if what then
			-- (a spell called Fear or Silence says it already)
			if #names == 0 or #names == 1 and names[1]:lower() == what:lower() then out[#out + 1] = what
			else out[#out + 1] = what .. GREY .. " (" .. table.concat(names, ", ") .. ")|r|cffffffff" end
		end
	end
	return out
end

local STAND = { [0] = "hated", "hostile", "unfriendly", "neutral", "friendly", "honored", "revered", "exalted" }
local standing, stoodAt
local function Standing(name)
	if not standing or GetTime() - stoodAt > 15 then
		standing, stoodAt = {}, GetTime()
		for i = 1, GetNumFactions() do
			local n, _, stand = GetFactionInfo(i)
			if n then standing[n] = stand and stand - 1 end
		end
	end
	return standing[name]
end
local function Reputation(tip, c)
	if not c.rep or c.rep == "" then return end
	local side = UnitFactionGroup("player") == "Horde" and "H" or "A"
	for who, id, value, top in c.rep:gmatch("([AH]?)(%d+):(%-?[%d%.]+):(%d)") do
		local name = C.faction[tonumber(id)]
		if name and (who == "" or who == side) then
			value, top = tonumber(value), tonumber(top)
			local have = Standing(name)
			-- (only up to a standing: past it, it gives no more)
			if not (value > 0 and have and have > top) then
				tip:AddDoubleLine(name, (value > 0 and "|cff40ff40+" or "|cffff5040") .. value .. "|r" .. (value > 0 and top < 7 and GREY .. "  until " .. STAND[top] .. "|r" or ""), 1, 0.82, 0, 1, 1, 1)
			end
		end
	end
end

local function Percent(v) return v >= 10 and ("%d%%"):format(v + 0.5) or v >= 1 and ("%.1f%%"):format(v):gsub("%.0%%", "%%") or ("%.2f%%"):format(v) end
local function Named(id)
	local t = Thing(id)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[t[1]]
	return t[3], c and c.r or 1, c and c.g or 1, c and c.b or 1
end
local QUALITY = { [0] = "grey", "white", "green", "blue", "epic", "legendary" }

local function Drops(tip, c)
	local l = c.loot
	if not l or (#l == 0 and not next(l.world)) then return end
	local list = {}
	for _, d in ipairs(l) do list[#list + 1] = d end
	local function Score(d)
		local q = Thing(d[1])[1]
		return q >= 3 and q * 1000 + d[2] or (q == 2 and d[2] * 3 or q == 0 and d[2] / 100 or d[2])
	end
	table.sort(list, function(a, b)
		local x, y = Score(a), Score(b)
		if x ~= y then return x > y end
		return a[1] < b[1]
	end)
	local most = 28
	tip:AddLine("Drops", 1, 0.82, 0)
	for i = 1, min(most, #list) do
		local d = list[i]
		local name, r, g, b = Named(d[1])
		local n = d[3] > 1 and (" x%.1f"):format(d[3]):gsub("%.0$", "") or ""
		local price = not d[4] and PriceOf(d[1]) or 0
		tip:AddDoubleLine("  " .. name .. n, (d[4] and GREY .. "for a quest  |r" or price > 0 and ShaggyPrices and GREY .. ShaggyPrices.Money(price) .. "  |r" or "") .. Percent(d[2]), r, g, b, 1, 1, 1)
	end
	local w = {}
	for q = 5, 0, -1 do
		if l.world[q] then
			local k = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
			w[#w + 1] = ("|cff%02x%02x%02x%s|r %s"):format((k and k.r or 1) * 255, (k and k.g or 1) * 255, (k and k.b or 1) * 255, QUALITY[q], Percent(l.world[q]))
		end
	end
	if #w > 0 then tip:AddLine("  Any world drop: " .. table.concat(w, ", "), 0.8, 0.8, 0.8) end
	if #list > most then tip:AddLine("  " .. #list - most .. " more", 0.6, 0.6, 0.6) end
end

-- 1234567 -> 1,234,567
local function Big(n)
	local s = ("%d"):format(n)
	while true do
		local k
		s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		if k == 0 then return s end
	end
end

-- (low, can: what it does at low health and what it can do to you are the same in every difficulty)
local function Add(tip, unit, c, all, low, can)
	local level = UnitLevel(unit) or 1
	if level < 1 then level = 83 end
	if On("mobHealth") then
		local health, mana = UnitHealthMax(unit) or 0, UnitPowerType(unit) == 0 and UnitPowerMax(unit, 0) or 0
		if health > 0 then tip:AddDoubleLine("Max health", Big(health), 1, 0.82, 0, 1, 1, 1) end
		if mana > 0 then tip:AddDoubleLine("Max mana", Big(mana), 1, 0.82, 0, 1, 1, 1) end
	end
	if On("mobDamage") and c.hits then
		local h = c.hits
		tip:AddDoubleLine("Damage", (h[1] ~= h[2] and Big(h[1]) .. "-" or "") .. Big(h[2]) .. (h[4] and " " .. SCHOOL[h[4]] or "") .. GREY .. "  every " .. h[3] .. " s|r", 1, 0.82, 0, 1, 1, 1)
		tip:AddDoubleLine("DPS", Big(floor((h[1] + h[2]) / 2 / tonumber(h[3]) + 0.5)), 1, 0.82, 0, 1, 1, 1)
	end
	if On("mobKills") then
		local n = Kills()[tip.shaggyMob] or 0
		tip:AddDoubleLine("Killed", n == 1 and "once" or n .. " times", 1, 0.82, 0, 1, 1, 1)
	end
	-- (on a corpse as well: the next one of them gives the same. Not on your own side's people: those are not for killing)
	if On("mobXP") and UnitLevel("player") < (MAX_PLAYER_LEVEL or 80) and not UnitIsFriend("player", unit) then
		local kills, xp, rested = ToLevel(c, level, UnitClassification(unit))
		if kills then tip:AddDoubleLine("Kills to level", kills .. GREY .. "  " .. xp .. (rested and " rested" or "") .. " xp each|r", 1, 0.82, 0, 1, 1, 1) end
	end
	if On("mobGold") and c.coins > 0 then
		local coins = floor(c.coins + 0.5)
		tip:AddDoubleLine("Gold per kill", (ShaggyPrices and ShaggyPrices.Money(coins) or GetCoinTextureString(coins)) .. GREY .. "  about|r", 1, 0.82, 0, 1, 1, 1)
	end
	if On("mobSkin") and c.skin then
		local have = SkillOf(SKILL[c.how])
		if have or all then
			local need = level < 10 and 1 or level < 20 and (level - 10) * 10 or level * 5
			local best = c.skin[1]
			for _, d in ipairs(c.skin) do if d[2] > best[2] then best = d end end
			tip:AddDoubleLine(SKILL[c.how], (have and (have >= need and "|cff40ff40" or "|cffff5040") or GREY) .. max(1, need) .. "|r" .. (best and "  " .. Thing(best[1])[3] or ""), 1, 0.82, 0, 1, 1, 1)
			if all then for _, d in ipairs(c.skin) do local name, r, g, b = Named(d[1]) if not d[4] then tip:AddDoubleLine("  " .. name, Percent(d[2]), r, g, b, 1, 1, 1) end end end
		end
	end
	if On("mobPockets") and c.pockets and #c.pockets > 0 and select(2, UnitClass("player")) == "ROGUE" then
		tip:AddLine("Pockets", 1, 0.82, 0)
		local list = {}
		for _, d in ipairs(c.pockets) do list[#list + 1] = d end
		table.sort(list, function(a, b) return a[2] > b[2] end)
		for i = 1, min(all and 12 or 2, #list) do local name, r, g, b = Named(list[i][1]) tip:AddDoubleLine("  " .. name, Percent(list[i][2]), r, g, b, 1, 1, 1) end
	end
	if On("mobRep") then Reputation(tip, c) end
	-- what it does when it is nearly dead
	if On("mobLow") and low and low ~= "" then
		local out = {}
		for what, spell, at in low:gmatch("(%a)(%d*):(%d+)") do
			local does = what == "r" and "runs away" or what == "h" and "calls for help" or spell ~= "" and GetSpellInfo(tonumber(spell))
			if does then out[#out + 1] = does .. " at " .. at .. "%" end
		end
		if #out > 0 then tip:AddLine("Low health: |cffffffff" .. table.concat(out, ", ") .. "|r", 1, 0.5, 0.25, true) end
	end
	if On("mobCan") and UnitCanAttack("player", unit) then
		local list = Can(can, all)
		if #list > 0 then tip:AddLine("Can use: |cffffffff" .. table.concat(list, ", ") .. "|r", 1, 0.5, 0.25, true) end
	end
	if On("mobImmune") then
		local im = Immune(c)
		if #im > 0 then tip:AddLine("Immune: |cffffffff" .. table.concat(im, ", ") .. "|r", 1, 0.5, 0.25, true) end
		if c.resist then
			local r = {}
			for i = 1, 6 do if c.resist[i] then r[#r + 1] = SCHOOL[i] .. " " .. c.resist[i] end end
			if #r > 0 then tip:AddLine("Resists: |cffffffff" .. table.concat(r, ", ") .. "|r", 1, 0.5, 0.25, true) end
		end
	end
	if On("mobDrops") and c.loot and (#c.loot > 0 or next(c.loot.world)) then
		if all then Drops(tip, c) else tip:AddLine("Hold Shift to see drops", 0.6, 0.6, 0.6) end
	end
end

-- the green bar under the tooltip goes: the health is told in a line
local bar = rawget(_G, "GameTooltipStatusBar")
local function NoBar()
	if not bar or not bar:IsShown() or not On("mobNoBar") then return end
	local _, unit = GameTooltip:GetUnit()
	if unit and UnitExists(unit) then bar:Hide() end
end
if bar then
	bar:HookScript("OnShow", NoBar)
	bar:HookScript("OnValueChanged", NoBar)
	GameTooltip:HookScript("OnShow", NoBar)
end

GameTooltip:HookScript("OnTooltipCleared", function(tip) tip.shaggyMob = nil end)
GameTooltip:HookScript("OnTooltipSetUnit", function(tip)
	NoBar()
	if tip.shaggyMob then return end
	local _, unit = tip:GetUnit()
	if not unit then return end
	if UnitIsPlayer(unit) or UnitPlayerControlled(unit) then
		-- a player, or a player's pet. (A server that tells only percents says 100: nothing worth a line)
		local most = UnitHealthMax(unit) or 0
		if On("plHealth") and most > 0 and not (most == 100 and UnitLevel(unit) ~= 1) then
			tip.shaggyMob = 0
			tip:AddDoubleLine("Max health", Big(most), 1, 0.82, 0, 1, 1, 1)
			tip:Show()
		end
		return
	end
	local id = ST.IdOf(UnitGUID(unit))
	if not id then return end
	-- (one with nothing to tell of it in the list still has its health and your kills)
	local c = Get(id) or { coins = 0, xp = 1 }
	local all = IsShiftKeyDown()
	tip.shaggyMob = id
	local before = tip:NumLines()
	Add(tip, unit, Here(c), all, c.low, c.can)
	if tip:NumLines() > before then tip:Show() end
end)

-- ------------------------------------------------------------------------------------------------
-- a creature or a player in the world: the tooltip at the mouse (unit frames and things stay where they were)
-- ------------------------------------------------------------------------------------------------
-- (at the bottom right of the pointer, which it follows; the game itself can only put it above. Where there is no room at
-- the edge of the screen: above the pointer, or left of it)
-- the pointer is about 24 dots of the screen large; the game counts every screen as 768 high
local away
local function Away()
	if not away then
		local size = GetCurrentResolution and select(GetCurrentResolution(), GetScreenResolutions())
		local high = tonumber((size or GetCVar("gxResolution") or ""):match("x(%d+)")) or 1080
		away = 24 * 768 / high
	end
	return away
end
local wasX, wasY, wasW, wasH
local function Follow(tip)
	local x, y = GetCursorPosition()
	local w, h = tip:GetWidth(), tip:GetHeight()
	if x == wasX and y == wasY and w == wasW and h == wasH then return end
	wasX, wasY, wasW, wasH = x, y, w, h
	local AWAY = Away()
	local s = tip:GetEffectiveScale()
	local right = UIParent:GetWidth() * UIParent:GetEffectiveScale()
	local toLeft = x + AWAY + w * s > right
	-- (the bar under it, when it is there)
	local foot = bar and bar:IsShown() and 12 or 0
	local above = y - AWAY - (h + foot) * s < 0
	tip:ClearAllPoints()
	tip:SetPoint((above and "BOTTOM" or "TOP") .. (toLeft and "RIGHT" or "LEFT"), UIParent, "BOTTOMLEFT",
		(toLeft and x - 4 or x + AWAY) / s, above and y / s + 2 + foot or (y - AWAY) / s)
end
if rawget(_G, "GameTooltip_SetDefaultAnchor") then
	local mine
	hooksecurefunc(GameTooltip, "SetOwner", function(tip) if not mine then tip.shaggyFollow = nil end end)
	hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tip, parent)
		if tip == GameTooltip and parent == UIParent and On("mobMouse") and UnitExists("mouseover") then
			mine = true
			tip:SetOwner(parent, "ANCHOR_NONE")
			mine = nil
			tip.shaggyFollow, wasX = true, nil
			Follow(tip)
		end
	end)
	GameTooltip:HookScript("OnUpdate", function(tip)
		if not tip.shaggyFollow then return end
		-- (the mouse has left them: gone at once, and not fading behind the pointer)
		if UnitExists("mouseover") then Follow(tip) else tip:Hide() end
	end)
	GameTooltip:HookScript("OnHide", function(tip) tip.shaggyFollow = nil end)
end

-- ------------------------------------------------------------------------------------------------
-- your own kill of your target, alone: what it should give at the usual rate, held until the game says what it gave
local killed, gained
local function Match()
	if not killed or not gained or math.abs(killed.at - gained.at) > 2 then return end
	Learn(killed.should, gained.got)
	killed, gained = nil, nil
end
local ev = CreateFrame("Frame")
ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
ev:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN")
ev:RegisterEvent("MODIFIER_STATE_CHANGED")
ev:SetScript("OnEvent", function(_, event, a, b, c, d, e, f)
	if event == "MODIFIER_STATE_CHANGED" then
		if (a == "LSHIFT" or a == "RSHIFT") and GameTooltip:IsShown() and UnitExists("mouseover") then
			local _, unit = GameTooltip:GetUnit()
			if unit and UnitIsUnit(unit, "mouseover") and not UnitIsPlayer(unit) and ST.IdOf(UnitGUID(unit)) then GameTooltip:SetUnit("mouseover") end
		end
	elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then
		-- ("... you gain 340 experience. (+170 exp Rested bonus)": the first number is all of it, the one with the
		-- plus is what rest added. In a group the numbers are shared out: nothing is learned there.)
		if GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 or type(a) ~= "string" then return end
		local got = tonumber(a:match("(%d+)"))
		if not got or a:find("%(%-%d") then return end
		local bonus = tonumber(a:match("%(%+(%d+)")) or 0
		gained = { got = got - bonus, at = GetTime() }
		Match()
	elseif b == "PARTY_KILL" and bit.band(e or 0, 7) > 0 then
		-- (a: when, b: what, c d e: who did it, f: whom)
		local id = ST.IdOf(f)
		if id then
			local k = Kills()
			k[id] = (k[id] or 0) + 1
			if bit.band(e or 0, 1) > 0 and UnitGUID("target") == f and GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0
				and UnitLevel("player") < (MAX_PLAYER_LEVEL or 80) then
				local level = UnitLevel("target") or 0
				local should = level > 0 and Experience(Get(id) or { xp = 1 }, level, UnitClassification("target")) * Heirlooms() or 0
				if should >= 1 then killed = { should = should, at = GetTime() } Match() end
			end
		end
	end
end)
