-- ShaggyAccounting (standalone): when the ShaggyAIO pack is loaded with its own ShaggyAccounting module switched on, this copy
-- stays off (switch that module off in Shaggy_Hub to use this one)
if Shaggy_ModuleIsOn and Shaggy_ModuleIsOn("ShaggyAccounting") then return end
--[[
	ShaggyPrices: the price store shared by the Shaggy gold tools (new code by Shaggy).
	ShaggyTooltips reads it; ShaggyAuctions will fill it from its own scans; ShaggyDisenchant and
	ShaggyAccounting can ask it for values.

	Prices are kept per realm and faction in the shared store (see Attach), ["Faction - Realm"], one short string per item:
	"market:minBuyout:quantity:lastSeen" (copper, copper, count, time). Empty fields mean "not known".

	Until ShaggyAuctions scans for itself, the prices come from TradeSkillMaster's AuctionDB scans: the first
	time a price is asked for, a newer TSM scan is read in (once per session, a moment's work).

	ShaggyPrices.Get(itemID)            -> market, minBuyout, quantity, lastSeen (any may be nil), and the faction whose
	                                       price it is when your own faction has none for the item
	ShaggyPrices.Set(itemID, market, minBuyout, quantity, lastSeen)
	ShaggyPrices.DisenchantValue(item)  -> copper estimate of what disenchanting the item gives, or nil
	ShaggyPrices.Money(copper)          -> "12g 34s 56c" with colours
]]
-- standalone: ShaggyAccounting, ShaggyAuctions and ShaggyTooltips each carry this file; the first one loaded is used.
-- An older copy without Attach (the ShaggyAIO pack's) is replaced, so the standalones always share one store.
if ShaggyPrices and ShaggyPrices.Attach then return end
ShaggyPrices = {}
local P = ShaggyPrices

local function Key()
	return (UnitFactionGroup("player") or "Neutral") .. " - " .. (GetRealmName() or "?")
end

-- the prices of every realm and faction, shared in memory by every Shaggy addon that uses them. Each addon keeps
-- them in its own saved data too (Attach): at load the copies are merged (newest price per item wins), and from
-- then on every addon saves this same table, so whichever ones you keep installed, none of them falls behind.
P.shared = {}

local function LastOf(v)
	return tonumber(type(v) == "string" and v:match("^[^:]*:[^:]*:[^:]*:(%d*)") or "") or 0
end

local function Merge(dst, src)
	if type(src) ~= "table" or src == dst then return end
	for k, s in pairs(src) do
		if type(s) == "table" and type(s.items) == "table" then
			local d = dst[k]
			if type(d) ~= "table" then d = { items = {} } dst[k] = d end
			d.items = type(d.items) == "table" and d.items or {}
			for id, v in pairs(s.items) do
				local old = d.items[id]
				if not old or LastOf(v) > LastOf(old) then d.items[id] = v end
			end
			if (s.tsmImported or 0) > (d.tsmImported or 0) then d.tsmImported = s.tsmImported end
		end
	end
end

-- sv: the addon's own saved table. Its prices join the shared ones, and it saves the shared ones from now on.
-- The first time, the prices the ShaggyAIO pack collected are brought in too.
function P.Attach(sv)
	if type(sv) ~= "table" then return end
	Merge(P.shared, sv.prices)
	if not sv.pricesFromAIO and type(ShaggyCoreDB) == "table" then
		Merge(P.shared, ShaggyCoreDB.prices)
		sv.pricesFromAIO = true
	end
	sv.prices = P.shared
end

local function Store()
	local all = P.shared
	local k = Key()
	local s = all[k]
	if type(s) ~= "table" then
		s = { items = {} }
		all[k] = s
	end
	s.items = type(s.items) == "table" and s.items or {}
	return s
end

-- ------------------------------------------------------------------------------------------------
-- reading TradeSkillMaster AuctionDB's saved scans
-- Its scan text is a list of records starting with "?"; fields are separated by "," and numbers are
-- written in a 64-letter alphabet. Fields used: 1 item ID, 3 market value, 4 last seen, 6 minimum buyout,
-- last field quantity. "~" means no value.
-- ------------------------------------------------------------------------------------------------
local DIGITS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_="
local VALUE = {}
for i = 1, #DIGITS do VALUE[DIGITS:sub(i, i)] = i - 1 end

local function Number(text)
	if not text or text == "" or text:find("~", 1, true) then return nil end
	local n = 0
	for i = 1, #text do
		local v = VALUE[text:sub(i, i)]
		if not v then return nil end
		n = n * 64 + v
	end
	return n
end

local imported = false
local function ImportTSM(force)
	if imported and not force then return end
	imported = true
	local tsm = TradeSkillMaster_AuctionDBDB
	local fr = type(tsm) == "table" and type(tsm.factionrealm) == "table" and tsm.factionrealm[Key()]
	local data = type(fr) == "table" and fr.scanData
	if type(data) ~= "string" or data == "" then return 0 end
	local s = Store()
	local when = tonumber(fr.lastCompleteScan) or 0
	if not force and (s.tsmImported or 0) >= when then return 0 end
	local items, n = s.items, 0
	for rec in data:gmatch("%?([^?]+)") do
		local f = {}
		for field in (rec .. ","):gmatch("([^,]*),") do f[#f + 1] = field end
		local id = Number(f[1])
		if id and #f >= 7 then
			local market, last, minBuy, qty = Number(f[3]), Number(f[4]), Number(f[6]), Number(f[#f])
			local old = items[id]
			local oldLast = old and tonumber(old:match("^[^:]*:[^:]*:[^:]*:(%d*)")) or 0
			if (last or 0) >= oldLast then
				items[id] = (market or "") .. ":" .. (minBuy or "") .. ":" .. (qty or "") .. ":" .. (last or "")
				n = n + 1
			end
		end
	end
	s.tsmImported = when
	return n
end
P.ImportTSM = ImportTSM

-- An item your faction has no price for (a character on the other side that has not been to its auction house, say):
-- the newest price another faction on this realm has for it, and whose it is.
local function Elsewhere(id)
	local mine, realm = Key(), " - " .. (GetRealmName() or "?")
	local best, from
	for k, s in pairs(P.shared) do
		if k ~= mine and type(k) == "string" and type(s) == "table" and type(s.items) == "table" and k:sub(-#realm) == realm then
			local v = s.items[id]
			if v and (not best or LastOf(v) > LastOf(best)) then best, from = v, k:sub(1, -#realm - 1) end
		end
	end
	return best, from
end

-- (the fifth value: the faction whose price it is, when it is not your own faction's)
function P.Get(id)
	id = tonumber(id)
	if not id then return end
	ImportTSM()
	local v, from = Store().items[id], nil
	if not v then v, from = Elsewhere(id) end
	if not v then return end
	local m, b, q, t = v:match("^([^:]*):([^:]*):([^:]*):([^:]*)$")
	return tonumber(m), tonumber(b), tonumber(q), tonumber(t), from
end

function P.Set(id, market, minBuy, qty, last)
	id = tonumber(id)
	if not id then return end
	Store().items[id] = (market or "") .. ":" .. (minBuy or "") .. ":" .. (qty or "") .. ":" .. (last or time())
end

-- every item with a price: { [itemID] = packed text }; read each one with P.Get(id)
function P.All()
	ImportTSM()
	return Store().items
end

function P.Count()
	ImportTSM()
	local n = 0
	for _ in pairs(Store().items) do n = n + 1 end
	return n
end

-- ------------------------------------------------------------------------------------------------
-- money text
-- ------------------------------------------------------------------------------------------------
function P.Money(c)
	c = math.floor((c or 0) + 0.5)
	local g, s, cu = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	local t = {}
	if g > 0 then t[#t + 1] = "|cffffd700" .. g .. "g|r" end
	if s > 0 or (g > 0 and cu > 0) then t[#t + 1] = "|cffc7c7cf" .. s .. "s|r" end
	if cu > 0 or #t == 0 then t[#t + 1] = "|cffeda55f" .. cu .. "c|r" end
	return table.concat(t, " ")
end

-- ------------------------------------------------------------------------------------------------
-- disenchanting: what an item usually gives, by item level and quality
-- Uncommon armour gives mostly dust, uncommon weapons mostly essence, with a small chance of a shard;
-- rare items give a shard, epics crystals (or several shards at lower levels). Amounts are averages.
-- ------------------------------------------------------------------------------------------------
local MAT = {
	strange = 10940, soul = 11083, vision = 11137, dream = 11176, illusion = 16204, arcane = 22445, infinite = 34054,
	lmagic = 10938, gmagic = 10939, lastral = 10998, gastral = 11082, lmystic = 11134, gmystic = 11135,
	lnether = 11174, gnether = 11175, leternal = 16202, geternal = 16203, lplanar = 22447, gplanar = 22446,
	lcosmic = 34056, gcosmic = 34055,
	sglim = 10978, lglim = 11084, sglow = 11138, lglow = 11139, srad = 11177, lrad = 11178, sbril = 14343,
	lbril = 14344, sprism = 22448, lprism = 22449, sdream = 34053, dreamshard = 34052,
	nexus = 20725, void = 22450, abyss = 34057,
}

-- uncommon: { up to item level, dust, dust amount, essence, essence amount, shard (or nil) }
local GREEN = {
	{ 15, "strange", 1.5, "lmagic", 1.5 },
	{ 20, "strange", 2.5, "gmagic", 1.5, "sglim" },
	{ 25, "strange", 5, "lastral", 1.5, "sglim" },
	{ 30, "soul", 1.5, "gastral", 1.5, "lglim" },
	{ 35, "soul", 3.5, "lmystic", 1.5, "sglow" },
	{ 40, "vision", 1.5, "gmystic", 1.5, "lglow" },
	{ 45, "vision", 3.5, "lnether", 1.5, "srad" },
	{ 50, "dream", 1.5, "gnether", 1.5, "lrad" },
	{ 55, "dream", 3.5, "leternal", 1.5, "sbril" },
	{ 60, "illusion", 1.5, "geternal", 1.5, "lbril" },
	{ 65, "illusion", 3.5, "geternal", 2.5, "lbril" },
	{ 99, "arcane", 2.5, "lplanar", 2.5, "sprism" },
	{ 120, "arcane", 3.5, "gplanar", 1.5, "lprism" },
	{ 151, "infinite", 1.5, "lcosmic", 1.5, "sdream" },
	{ 999, "infinite", 4.5, "gcosmic", 1.5, "dreamshard" },
}
-- rare: { up to item level, shard, amount }
local BLUE = {
	{ 25, "sglim", 1 }, { 30, "lglim", 1 }, { 35, "sglow", 1 }, { 40, "lglow", 1 }, { 45, "srad", 1 },
	{ 50, "lrad", 1 }, { 55, "sbril", 1 }, { 65, "lbril", 1 }, { 99, "sprism", 1 }, { 120, "lprism", 1 },
	{ 164, "sdream", 1 }, { 999, "dreamshard", 1 },
}
-- epic: { up to item level, material, amount }
local PURPLE = {
	{ 45, "srad", 3 }, { 50, "lrad", 3 }, { 55, "sbril", 3 }, { 60, "nexus", 1 }, { 94, "nexus", 1.5 },
	{ 164, "void", 1.5 }, { 999, "abyss", 1 },
}

local function Pick(t, ilvl)
	for _, row in ipairs(t) do
		if ilvl <= row[1] then return row end
	end
end

local WEAPON, ARMOR = GetAuctionItemClasses()

-- the items a disenchant of this item gives: { { itemID, average amount, chance }, ... }, or nil
function P.DisenchantResult(item)
	local _, _, quality, ilvl, _, class, _, _, equipLoc = GetItemInfo(item)
	if not quality or not ilvl or (class ~= WEAPON and class ~= ARMOR) then return nil end
	if equipLoc == "INVTYPE_BODY" or equipLoc == "INVTYPE_TABARD" then return nil end
	if quality == 2 then
		local r = Pick(GREEN, ilvl)
		if not r then return nil end
		local weapon = class == WEAPON
		local dustChance, essChance = weapon and 0.20 or 0.75, weapon and 0.75 or 0.20
		local out = {
			{ MAT[r[2]], r[3], dustChance },
			{ MAT[r[4]], r[5], essChance },
		}
		if r[6] then out[#out + 1] = { MAT[r[6]], 1, 0.05 } end
		return out
	elseif quality == 3 then
		local r = Pick(BLUE, ilvl)
		return r and { { MAT[r[2]], r[3], 1 } }
	elseif quality == 4 then
		local r = Pick(PURPLE, ilvl)
		return r and { { MAT[r[2]], r[3], 1 } }
	end
end

function P.DisenchantValue(item)
	local result = P.DisenchantResult(item)
	if not result then return nil end
	local total, any = 0, false
	for _, part in ipairs(result) do
		local market, minBuy = P.Get(part[1])
		local v = market or minBuy
		if v then
			total = total + v * part[2] * part[3]
			any = true
		end
	end
	return any and total or nil
end
