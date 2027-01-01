--[[
	ShaggyOutfits: ideas for a whole look ("Suggest" in the Looks window).
	What goes together is known from the art itself: the pieces of a set are painted under one name (LooksData.lua: the
	design of a look, and which colouring of it), a design belongs to a line (all the paladins' raid sets) and has a style
	(raid, dungeon, Northrend ...); and every look has its colours. Each idea starts from one design in one colouring. The
	places it has nothing for get what is nearest: the same design, its line, its style, and always its colours.
	  the look at the left   what is there stays, and the rest is made to go with it. A look that is nearly whole is taken
	                         as your taste instead: other looks in its colours and style
	  a colour, a style      only ideas of that colour, of that style
	  only collected         only things you have: the places a set has nothing of yours for get what you do have
	  who you are            the sets made for your class come first; then the ones in the colours of your class and
	                         of your people
	Only things you can use are taken, and in each place only what the transmogrifier lets you put there: cloth on cloth,
	plate on plate. Two ideas that would look nearly the same are one (the better one stays), and every idea has a name
	of its own. They are put together once and kept: again only when something they depend on has changed (what is
	asked for, your level, what you wear, what you have collected).
	Weapons are left as they are: "Suggest weapons" shows one look with weapons that go with its colours, of the kinds
	you hold (a sword's look goes on a sword only).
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
-- the colours of a class and of a people, the likeliest first: sets in them come before the others
local CLASS_COLOURS = { WARRIOR = "rnsk", PALADIN = "ywrs", HUNTER = "gnt", ROGUE = "krn", PRIEST = "wyp", DEATHKNIGHT = "kbsr",
	SHAMAN = "btn", MAGE = "bpi", WARLOCK = "pgk", DRUID = "ngo" }
local RACE_COLOURS = { Human = "byw", Orc = "rnk", Dwarf = "nsy", NightElf = "ptg", Scourge = "kps", Tauren = "ngo", Gnome = "ity",
	Troll = "tob", BloodElf = "ryk", Draenei = "bpw" }
-- what a set is called when its name is one word, by the kind of armour: a raid's set, and any other
local NOUNS = { { "Regalia", "Vestments" }, { "Battlegear", "Garb" }, { "Battlegear", "Mail" }, { "Battleplate", "Armor" } }
-- words for a colour: what an idea is called when the plain name is taken already ("Obsidian Dreadnaught")
local WORDS = { k = { "Obsidian", "Midnight", "Raven", "Onyx", "Shadow" }, w = { "Ivory", "Snowy", "Pearl", "Frosted", "Pale" },
	s = { "Steel", "Ashen", "Iron", "Slate", "Silver" }, r = { "Crimson", "Scarlet", "Ember", "Blood", "Ruby" },
	o = { "Amber", "Flame", "Copper", "Sunset", "Rust" }, y = { "Gilded", "Golden", "Sunlit", "Brass", "Honey" },
	g = { "Emerald", "Verdant", "Moss", "Jade", "Forest" }, t = { "Tidal", "Turquoise", "Lagoon", "Seafoam", "Glacial" },
	b = { "Sapphire", "Cobalt", "Azure", "Storm", "Ocean" }, p = { "Amethyst", "Violet", "Twilight", "Royal", "Dusk" },
	i = { "Rose", "Blossom", "Coral", "Orchid", "Blush" }, n = { "Earthen", "Bronze", "Umber", "Oaken", "Leather" } }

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
local barred, mine
local BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local function Barred(id)
	if not barred then
		barred, mine = {}, {}
		local me = BIT[select(2, UnitClass("player")) or ""] or 0
		local side = UnitFactionGroup("player") == "Horde" and 8192 or 4096
		for mask, ids in pairs(rawget(_G, "ShaggyOutfitsClasses") or {}) do
			local classes, sides = mask % 4096, mask - mask % 4096
			if (classes > 0 and bit.band(classes, me) == 0) or (sides > 0 and sides ~= side) then
				for i in ids:gmatch("%d+") do barred[tonumber(i)] = true end
			elseif classes > 0 then
				-- (made for your class, and not for every class)
				for i in ids:gmatch("%d+") do mine[tonumber(i)] = true end
			end
		end
	end
	return barred[id]
end
local function Mine(id)
	if not mine then Barred(0) end
	return mine[id]
end

-- how well two colours go with who you are: the colours of your class, and of your people
local function Theme(main, second)
	local function Fit(list, weight)
		local v = 0
		for k = 1, #(list or "") do
			local c = list:sub(k, k)
			if c == main then v = v + weight * (3 - 0.6 * (k - 1))
			elseif c == second then v = v + weight * (1.2 - 0.25 * (k - 1)) end
		end
		return v
	end
	return Fit(CLASS_COLOURS[select(2, UnitClass("player")) or ""], 1) + Fit(RACE_COLOURS[select(2, UnitRace("player")) or ""], 0.7)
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

-- do two looks for one place look nearly the same: the same thing, or the same design in the same colours or in
-- colours next to each other (two colourings of one set that both come out black)
local function Alike(x, y)
	if x.id == y.id then return true end
	if not x.design or x.design ~= y.design then return false end
	if x.shade == y.shade or x.a == y.a then return true end
	if PLAIN[x.a] and PLAIN[y.a] then return true end
	if x.a ~= "" and (x.a == y.b or y.a == x.b) then return true end
	return (NEAR[x.a] and y.a ~= "" and NEAR[x.a]:find(y.a, 1, true)) and true or false
end

-- (for a set the catalogue has no name for) what its pieces are called together, from their own names: the words they all start with ("Valorous
-- Dreadnaught"), or all end with after an "of" ("... of the Crypt Lord": "Crypt Lord"). nil: nothing in common, or
-- the game does not know enough of them yet
local SMALL = { the = true, of = true, ["and"] = true, a = true }
local DULL = { black = true, white = true, grey = true, gray = true, green = true, brown = true, purple = true, orange = true, yellow = true,
	golden = true, silver = true, heavy = true, light = true, thick = true, large = true, small = true, great = true, reinforced = true }
local function Together(has)
	local all = {}
	for _, e in pairs(has) do
		local name = GetItemInfo(e.id)
		if name then
			local words = {}
			for w in name:gmatch("%S+") do words[#words + 1] = w end
			all[#all + 1] = words
		end
	end
	if #all < 3 then return nil end
	local function Common(from)
		local out = {}
		for k = 1, 6 do
			local word
			for _, words in ipairs(all) do
				local w = from > 0 and words[k] or words[#words - k + 1]
				-- (never a whole name: the last word says what the piece is)
				local inside = from > 0 and k < #words or from < 0 and k < #words
				if not w or not inside or (word and w ~= word) then return out end
				word = w
			end
			if from > 0 then out[#out + 1] = word else tinsert(out, 1, word) end
		end
		return out
	end
	-- (a name, not a colour or a scrap: "Deadly Gladiator's" is "Deadly Gladiator")
	local function Name(words)
		local name = table.concat(words, " "):gsub("'s$", "")
		if #name < 5 or (#words == 1 and DULL[name:lower()]) then return nil end
		return name
	end
	local first = Common(1)
	while #first > 0 and SMALL[first[#first]:lower()] do first[#first] = nil end
	local ending = Common(-1)
	while #ending > 0 and SMALL[ending[1]:lower()] do tremove(ending, 1) end
	return (#first > 0 and Name(first)) or (#ending > 0 and Name(ending)) or nil
end

-- ---------- the ideas ----------
-- o: look (what is at the left), colour, style, only ("have", "new"), has (tells whether a thing is collected), quality.
-- stamp: a number that changes when what you have collected does. Returns them the best first (your class's own, then
-- what suits you): the same ones as long as the same is asked for.
local last = {}
function SO.Ideas(o)
	-- asked the same again while nothing they depend on has changed: the ones from last time
	local asked
	if not o.only or o.stamp then
		asked = { UnitLevel("player") or 80, o.colour or "", o.style or "", o.only or "", o.stamp or 0 }
		for q = 0, 5 do asked[#asked + 1] = (not o.quality or o.quality[q]) and 1 or 0 end
		for _, part in ipairs({ "HEAD", "SHOULDER", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET", "BACK", "MAINHAND", "OFFHAND", "RANGED" }) do
			asked[#asked + 1] = o.look and o.look[part] or 0
			asked[#asked + 1] = SLOT[part] and KindFor(part) or 0
		end
		asked = table.concat(asked, ",")
		if last.asked == asked then
			local out = {}
			for k, idea in ipairs(last.ideas) do out[k] = idea end
			return out
		end
	end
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
			-- who you are: a set made for your class first, then the colours of your class and your people
			local own = 0
			for _, e in pairs(s.has) do if Mine(e.id) then own = own + 1 end end
			if own * 2 >= s.n then s.score = s.score + 20 end
			s.score = s.score + Theme(s.main, s.second)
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
		local idea, sign, fit, n = { items = {}, like = {} }, {}, 0, 0
		if fixed then for part, id in pairs(o.look) do idea.items[part] = id end
		elseif o.look then for _, part in ipairs({ "MAINHAND", "OFFHAND", "RANGED" }) do idea.items[part] = o.look[part] end end
		for _, part in ipairs(WHOLE) do
			local e = not idea.items[part] and (s.has[part] or Best(part, s, a, b)) or nil
			if e then
				idea.items[part] = e.id
				fit, n = fit + Match(e, a, b), n + 1
				-- (what it looks like there, to tell ideas that are nearly the same: the design and its colour)
				if part ~= "BACK" then idea.like[part] = e end
			end
			sign[#sign + 1] = idea.items[part] or 0
		end
		sign = table.concat(sign, ",")
		if n > 0 and not seen[sign] then
			seen[sign] = true
			local d = SO.Design(s.design)
			local shown = COLOR_NAME[s.main]
			idea.name = NameOf(s.design, s.shade) or Together(s.has) or (d.name or STYLE_NAME[d.style]) .. (shown and (", " .. shown) or "")
			idea.style, idea.key, idea.main, idea.second = STYLE_NAME[d.style], s.key, a, b
			idea.score, idea.n = s.score + 1.5 * fit / n, 0
			for _ in pairs(idea.like) do idea.n = idea.n + 1 end
			out[#out + 1] = idea
		end
	end
	table.sort(out, function(x, y) if x.score ~= y.score then return x.score > y.score end return x.key < y.key end)
	-- two that would look nearly the same are one: the better one stays (three places in four alike, the cloak aside)
	local kept = {}
	for _, idea in ipairs(out) do
		local twin
		for _, other in ipairs(kept) do
			local both, alike = 0, 0
			for part, look in pairs(idea.like) do
				local theirs = other.like[part]
				if theirs then
					both = both + 1
					if Alike(look, theirs) then alike = alike + 1 end
				end
			end
			local least = math.min(idea.n, other.n)
			if both > 0 and alike >= math.max(math.min(3, least), math.ceil(least * 0.75)) then twin = true break end
		end
		if not twin then kept[#kept + 1] = idea end
		if #kept >= most then break end
	end
	out = kept
	-- every one a name of its own, and one that says what it is: a single word gets what such a set is called for
	-- its kind of armour ("Onslaught Battleplate"); a colouring gets a word for its colour before it ("Obsidian
	-- Dreadnaught"), and so does a name that is taken already; at the last its style after it
	local kind = KindFor("CHEST")
	local taken = {}
	local function Free(plain, colour)
		for _, word in ipairs(WORDS[colour] or {}) do
			local try = word .. " " .. plain
			if not taken[try:lower()] then return try end
		end
	end
	for _, idea in ipairs(out) do
		-- (the catalogue numbers colourings it has no word for, "..., black 2": the number goes)
		local plain = idea.name:gsub("%s+%d+$", "")
		local colour
		local head, tail = plain:match("^(.-),%s*(%a+)$")
		if head then
			for letter, word in pairs(COLOR_NAME) do if word == tail then colour = letter end end
			plain = head
		end
		if not plain:find(" ", 1, true) then
			local nouns = NOUNS[kind] or NOUNS[1]
			plain = plain .. " " .. ((idea.style == STYLE_NAME.R or idea.style == STYLE_NAME.S) and nouns[1] or nouns[2])
		end
		local name = colour and Free(plain, colour) or (not colour and not taken[plain:lower()] and plain)
			or Free(plain, idea.main) or Free(plain, idea.second)
		if not name then
			local n = 1
			repeat
				name = plain .. ", " .. (idea.style or "") .. (n > 1 and (" " .. n) or "")
				n = n + 1
			until not taken[name:lower()]
		end
		taken[name:lower()] = true
		idea.name = name
	end
	for _, idea in ipairs(out) do idea.like, idea.main, idea.second, idea.n = nil, nil, nil, nil end
	if asked then
		last.asked, last.ideas = asked, {}
		for k, idea in ipairs(out) do last.ideas[k] = idea end
	end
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
