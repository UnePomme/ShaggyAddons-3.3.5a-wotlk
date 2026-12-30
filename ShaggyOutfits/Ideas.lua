--[[
	ShaggyOutfits: ideas for a whole look ("Suggest" in the Looks window).
	What goes together is known from the art itself: the pieces of a set are painted under one name (LooksData.lua: the
	design of a look, and which colouring of it), a design belongs to a line (all the paladins' raid sets) and has a style
	(raid, dungeon, Northrend ...); and every look has its colours. Each idea starts from one design in one colouring. The
	places it has nothing for get what is nearest: the same design, its line, its style, and always its colours.
	  the look at the left   what is there stays, and the rest is made to go with it. A look that is nearly whole is taken
	                         as your taste instead: other looks in its colours and style
	  a colour, a style      only ideas of that colour, of that style
	  collected or not       only things you have, or only things you do not have yet
	Only things you can use are taken, and in each place only what the transmogrifier lets you put there: cloth on cloth,
	plate on plate. Weapons are left as they are: "Suggest weapons" shows one look with weapons that go with its colours, of
	the kinds you hold (a sword's look goes on a sword only).
]]
local SO = ShaggyOutfits
local WHOLE = { "HEAD", "SHOULDER", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET", "BACK" }
local SLOT = { HEAD = 1, SHOULDER = 3, CHEST = 5, WRIST = 9, HANDS = 10, WAIST = 6, LEGS = 7, FEET = 8 }
local KINDS = { "Cloth", "Leather", "Mail", "Plate" }
-- MOST: the ideas for a look at the left, the ones that go with it best. TASTE: from so many pieces on it is a taste, not a start
local MOST, TASTE = 120, 6
SO.STYLES = { { "R", "Raid" }, { "D", "Dungeon" }, { "A", "PvP" }, { "C", "Argent Crusade" }, { "S", "Sunwell" }, { "N", "Northrend" },
	{ "E", "Exotic" }, { "H", "Horde" }, { "O", "Old world" } }
local STYLE_NAME = {}
for _, s in ipairs(SO.STYLES) do STYLE_NAME[s[1]] = s[2] end
local COLOR_NAME = { k = "black", w = "white", s = "grey", r = "red", o = "orange", y = "gold", g = "green", t = "teal", b = "blue", p = "purple", i = "pink", n = "brown" }
-- the colours next to a colour, and those that go with any
local NEAR = { b = "tp", t = "bg", p = "bi", i = "pr", r = "oni", o = "ryn", y = "on", n = "oyr", g = "ty", k = "s", s = "kw", w = "s" }
local PLAIN = { k = true, s = true, w = true }

-- some variety among things that go equally well, but the same one every time: asked again, the ideas are the same
local function Luck(n) return (n * 7919 % 1009) / 1009 end

-- ---------- the facts ----------
local names, az
-- what a whole look is called: by its design and which colouring of it ("Ymirjar Lord"); nil: it has no name
local function NameOf(design, shade)
	if not names then
		names = {}
		for one in ((rawget(_G, "ShaggyOutfitsNames") or "") .. ";"):gmatch("([^;]*);") do
			local shades = {}
			for name in (one .. "|"):gmatch("([^|]*)|") do shades[#shades + 1] = name end
			names[#names + 1] = shades
		end
	end
	local name = names[design] and names[design][shade]
	return name ~= "" and name or nil
end
-- the place of a weapon among all of them from A to Z
local function PlaceAZ(id)
	if not az then
		az = {}
		local n = 0
		for i in (rawget(_G, "ShaggyOutfitsArmsAZ") or ""):gmatch("%d+") do n = n + 1 az[tonumber(i)] = n end
	end
	return az[id] or 1e6 + id
end

local designs                       -- [n] = { style, line, name }
function SO.Design(n)
	if not designs then
		designs = {}
		for one in (rawget(_G, "ShaggyOutfitsDesigns") or ""):gmatch("[^;]+") do
			local style, line, name = one:match("^(%u)(%d+):?(.*)$")
			designs[#designs + 1] = { style = style, line = tonumber(line), name = name ~= "" and name or nil }
		end
	end
	return n and designs[n]
end

-- things that are not for you: another class's, or the other side's
local barred
local BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local function Barred(id)
	if not barred then
		barred = {}
		local mine = BIT[select(2, UnitClass("player")) or ""] or 0
		local side = UnitFactionGroup("player") == "Horde" and 8192 or 4096
		for mask, ids in pairs(rawget(_G, "ShaggyOutfitsClasses") or {}) do
			local classes, sides = mask % 4096, mask - mask % 4096
			if (classes > 0 and bit.band(classes, mine) == 0) or (sides > 0 and sides ~= side) then
				for i in ids:gmatch("%d+") do barred[tonumber(i)] = true end
			end
		end
	end
	return barred[id]
end

-- what kind of armour a place takes: that of the thing you wear there, or else the heaviest your class wears
local function KindFor(part)
	local link = SLOT[part] and GetInventoryItemLink("player", SLOT[part])
	local worn = link and select(7, GetItemInfo(link))
	if worn and GetAuctionItemSubClasses then
		local _, cloth, leather, mail, plate = GetAuctionItemSubClasses(2)
		for k, name in ipairs({ cloth or "", leather or "", mail or "", plate or "" }) do if name == worn then return k end end
	end
	local class, level = select(2, UnitClass("player")), UnitLevel("player") or 80
	if class == "WARRIOR" or class == "PALADIN" then return level >= 40 and 4 or 3 end
	if class == "DEATHKNIGHT" then return 4 end
	if class == "HUNTER" or class == "SHAMAN" then return level >= 40 and 3 or 2 end
	if class == "ROGUE" or class == "DRUID" then return 2 end
	return 1
end

-- every look that may be taken for a place, the rarest first; and the same by colour and by line
local function Pool(part, o, all)
	local arms = all
	all = all or SO.LooksOf(part == "BACK" and "Other" or KINDS[KindFor(part)], part)
	local pool = { colour = {}, line = {} }
	local level = UnitLevel("player") or 80
	for _, items in ipairs(all) do
		local q = items.quality or 0
		if q >= 2 and q <= 5 and (items.design or arms or part == "BACK") and (not o.quality or o.quality[q]) then
			local id, have
			for _, i in ipairs(items) do
				local has = o.only and o.has(i)
				if has then have = true end
				-- (a thing for the one hand only does not go in the other, as far as the game knows it already)
				local loc = arms and select(9, GetItemInfo(i))
				local hand = not ((loc == "INVTYPE_WEAPONOFFHAND" and part == "MAINHAND") or (loc == "INVTYPE_WEAPONMAINHAND" and part == "OFFHAND"))
				if hand and not Barred(i) and (select(5, GetItemInfo(i)) or 0) <= level and (o.only ~= "have" or has) then id = id or i end
			end
			if id and not (o.only == "new" and have) then
				local d = SO.Design(items.design)
				local e = { id = id, q = q, a = items.colour:sub(1, 1), b = items.colour:sub(2, 2), design = items.design, shade = items.shade,
					line = d and d.line, style = d and d.style }
				pool[#pool + 1] = e
				pool.colour[e.a] = pool.colour[e.a] or {}
				tinsert(pool.colour[e.a], e)
				if e.b ~= "" then pool.colour[e.b] = pool.colour[e.b] or {} tinsert(pool.colour[e.b], e) end
				if e.line then pool.line[e.line] = pool.line[e.line] or {} tinsert(pool.line[e.line], e) end
			end
		end
	end
	return pool
end

-- how well a look goes with a main colour and a second one
local function Match(e, main, second)
	local s
	if e.a == main then s = 4 elseif e.b == main and main ~= "" then s = 2.5
	elseif NEAR[main] and e.a ~= "" and NEAR[main]:find(e.a, 1, true) then s = 1
	elseif PLAIN[e.a] then s = 0.5 else s = -2 end
	if second and second ~= "" and (e.a == second or e.b == second) then s = s + 0.7 end
	return s
end

-- the main colour and the second one of some looks together (plain black, grey and white say less than a colour does)
local function Colours(looks)
	local n = {}
	for _, e in pairs(looks) do
		if e.a ~= "" then n[e.a] = (n[e.a] or 0) + (PLAIN[e.a] and 0.7 or 1) end
		if e.b ~= "" then n[e.b] = (n[e.b] or 0) + (PLAIN[e.b] and 0.25 or 0.45) end
	end
	local main, second
	for c, k in pairs(n) do
		if not main or k > n[main] or (k == n[main] and c < main) then main = c end
	end
	for c, k in pairs(n) do
		if c ~= main and (not second or k > n[second] or (k == n[second] and c < second)) then second = c end
	end
	return main or "", second or ""
end

-- ---------- the ideas ----------
-- o: look (what is at the left), colour, style, only ("have", "new"), has (tells whether a thing is collected), quality.
-- Returns them by name, from A to Z: the same ones as long as the same is asked for
function SO.Ideas(o)
	local pools, seeds, order = {}, {}, {}
	for _, part in ipairs(WHOLE) do
		pools[part] = Pool(part, o)
		if part ~= "BACK" then
			for _, e in ipairs(pools[part]) do
				local key = e.design .. "." .. e.shade
				local s = seeds[key]
				if not s then s = { key = key, design = e.design, shade = e.shade, line = e.line, style = e.style, has = {}, n = 0 } seeds[key] = s order[#order + 1] = s end
				if not s.has[part] then s.has[part] = e s.n = s.n + 1 end
			end
		end
	end
	-- the look at the left: what it is, and whether it stays or only shows the taste
	local given, count = {}, 0
	for _, part in ipairs(WHOLE) do
		local id = o.look and o.look[part]
		if id then
			count = count + 1
			given[part] = SO.LookByItem(id, part) or { id = id, a = "", b = "" }
			local d = SO.Design(given[part].design)
			if d then given[part].line, given[part].style = d.line, d.style end
		end
	end
	local fixed = count > 0 and count < TASTE
	local main, second
	if count > 0 then main, second = Colours(given) end
	local ofDesign, ofLine, ofStyle = {}, {}, {}
	for _, e in pairs(given) do
		if e.design then
			ofDesign[e.design] = (ofDesign[e.design] or 0) + 1
			ofLine[e.line] = (ofLine[e.line] or 0) + 1
			ofStyle[e.style] = (ofStyle[e.style] or 0) + 1
		end
	end
	-- the designs to start from, the likeliest first
	local starts = {}
	local least = o.only == "have" and 2 or 3
	for _, s in ipairs(order) do
		s.main, s.second = Colours(s.has)
		if s.n >= least and (not o.style or s.style == o.style) and (not o.colour or s.main == o.colour or s.second == o.colour) then
			s.score = s.n * 0.9 + Luck(s.design * 31 + s.shade) * 2.5
			if o.colour then s.score = s.score + (s.main == o.colour and 4 or 0) end
			if count > 0 then
				if not o.colour then s.score = s.score + 1.6 * Match({ a = s.main, b = s.second }, main, second) end
				s.score = s.score + (ofDesign[s.design] and 5 or ofLine[s.line] and 2.5 or ofStyle[s.style] and 1.5 or 0)
			end
			starts[#starts + 1] = s
		end
	end
	table.sort(starts, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.key < b.key end)
	-- the piece that goes best with a start, for a place it has nothing for
	local known = {}
	local function Best(part, s, a, b)
		local key = part .. s.design .. a .. b
		if known[key] ~= nil then return known[key] or nil end
		local best, top
		local function Look(list)
			for _, e in ipairs(list or {}) do
				local v = Match(e, a, b) + e.q * 0.25 + Luck(e.id + s.design) * 0.9
				if e.design and e.design == s.design then v = v + 4
				elseif e.line and e.line == s.line then v = v + 2.5
				elseif e.style and e.style == s.style then v = v + (o.style and 3 or 1.2) end
				if not top or v > top then best, top = e, v end
			end
		end
		Look(pools[part].colour[a])
		Look(pools[part].line[s.line])
		if not best then Look(pools[part]) end
		known[key] = best or false
		return best
	end
	local out, seen = {}, {}
	-- (with nothing at the left there is nothing to go with: all of them)
	local most = count > 0 and MOST or #starts
	for k = 1, math.min(#starts, most + 40) do
		local s = starts[k]
		-- (what stays gives the colour: the rest goes with it)
		local a, b = s.main, s.second
		if o.colour and a ~= o.colour then a, b = o.colour, a
		elseif fixed and not o.colour and main ~= "" and Match({ a = a, b = b }, main, second) < 2 then a, b = main, second end
		local idea, sign, fit, n = { items = {} }, {}, 0, 0
		if fixed then for part, id in pairs(o.look) do idea.items[part] = id end
		elseif o.look then for _, part in ipairs({ "MAINHAND", "OFFHAND", "RANGED" }) do idea.items[part] = o.look[part] end end
		for _, part in ipairs(WHOLE) do
			local e = not idea.items[part] and (s.has[part] or Best(part, s, a, b)) or nil
			if e then
				idea.items[part] = e.id
				fit, n = fit + Match(e, a, b), n + 1
			end
			sign[#sign + 1] = idea.items[part] or 0
		end
		sign = table.concat(sign, ",")
		if n > 0 and not seen[sign] then
			seen[sign] = true
			local d = SO.Design(s.design)
			local shown = COLOR_NAME[s.main]
			idea.name = NameOf(s.design, s.shade) or (d.name or STYLE_NAME[d.style]) .. (shown and (", " .. shown) or "")
			idea.style, idea.key = STYLE_NAME[d.style], s.key
			idea.score = s.score + 1.5 * fit / n
			out[#out + 1] = idea
		end
	end
	table.sort(out, function(x, y) if x.score ~= y.score then return x.score > y.score end return x.key < y.key end)
	for k = #out, most + 1, -1 do out[k] = nil end
	table.sort(out, function(x, y)
		local a, b = x.name:lower(), y.name:lower()
		if a ~= b then return a < b end
		return x.key < y.key
	end)
	return out
end

-- ---------- weapons for a look ----------
-- the game's kinds of weapon, in its own order, by their names in LooksData.lua
local ARMS = { "One-handed axes", "Two-handed axes", "Bows", "Guns", "One-handed maces", "Two-handed maces", "Polearms", "One-handed swords",
	"Two-handed swords", "Staves", "Fist weapons", nil, "Daggers", "Thrown", "Crossbows", "Wands" }
local function HeldKind(slot)
	local link = GetInventoryItemLink("player", slot)
	if not link then return nil end
	local kind, _, loc = select(7, GetItemInfo(link))
	if loc == "INVTYPE_SHIELD" then return "Shields" end
	if loc == "INVTYPE_HOLDABLE" then return "Held in off-hand" end
	local names = { GetAuctionItemSubClasses(1) }
	for k, name in ipairs(names) do if name == kind then return ARMS[k] end end
end

-- o: as for SO.Ideas, but look is the whole look that they are for. Returns the ideas, or nil when you hold nothing
function SO.WeaponIdeas(o)
	-- (a hunter is seen with the bow or gun)
	local hunter = select(2, UnitClass("player")) == "HUNTER" and HeldKind(18)
	local first, second = hunter and "RANGED" or "MAINHAND", (not hunter) and "OFFHAND" or nil
	local kind, other = hunter or HeldKind(16), second and HeldKind(17)
	if not kind then
		if not other then return nil end
		first, second, kind, other = "OFFHAND", nil, other, nil
	end
	local given = {}
	for _, part in ipairs(WHOLE) do if o.look[part] then given[part] = SO.LookByItem(o.look[part], part) end end
	local main, accent = Colours(given)
	if o.colour then main, accent = o.colour, main end
	local ones = Pool(first, o, SO.LooksOf("Weapons", nil, kind))
	local twos = other and Pool(second, o, SO.LooksOf("Weapons", nil, other)) or nil
	local function Rate(e) return (main ~= "" and Match(e, main, accent) or 0) + e.q * 0.5 + Luck(e.id) * 1.5 end
	local out = {}
	for _, e in ipairs(ones) do
		if not o.colour or e.a == o.colour or e.b == o.colour then e.score = Rate(e) out[#out + 1] = e end
	end
	table.sort(out, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.id < b.id end)
	if twos then for _, e in ipairs(twos) do e.score = Rate(e) e.used = 0 end end
	local ideas = {}
	for k = 1, math.min(#out, MOST) do
		local e = out[k]
		local idea = { items = {}, key = e.id, arms = { e.id }, name = "Weapons for this look" }
		for part, id in pairs(o.look) do idea.items[part] = id end
		idea.items.MAINHAND, idea.items.OFFHAND, idea.items.RANGED = nil, nil, nil
		idea.items[first] = e.id
		-- (what is in the other hand goes with this one as well as with the look; not the same one each time)
		local best, top
		for _, t in ipairs(twos or {}) do
			local v = t.score + 0.8 * Match(t, e.a, e.b) - t.used * 1.2
			if not top or v > top then best, top = t, v end
		end
		if best then best.used = best.used + 1 idea.items[second] = best.id idea.arms[2] = best.id end
		ideas[k] = idea
	end
	-- (the ones that go best were picked: now by name)
	table.sort(ideas, function(x, y) return PlaceAZ(x.key) < PlaceAZ(y.key) end)
	return ideas
end
