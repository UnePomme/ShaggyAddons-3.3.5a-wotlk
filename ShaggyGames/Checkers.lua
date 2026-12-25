--[[
	ShaggyGames: checkers on eight by eight squares. Men go one step forward on the dark squares and jump forward; a man that
	reaches the far row becomes a king (and stops there), kings go and jump both ways, one step at a time. A jump has to be
	taken, and a chain of them finished. Whoever cannot move has lost. A draw: forty moves each without a jump or a man
	moving, or a position that comes up three times. A move is the squares it goes through: c3d4, c3e5g7.
]]
local SG = ShaggyGames
local floor = math.floor
local CK = { id = "check", name = "Checkers", colors = { "red", "white" }, hex = { "fff04030", "fff4ead2" } }

-- squares are 10 * row + column with a rim of 99 around; men 1 and 2 (player 1, player 2), kings 3 and 4
local RIM = 99
local SQUARES, NAME, AT = {}, {}, {}
for r = 1, 8 do
	for c = 1, 8 do
		if (r + c) % 2 == 0 then
			local at = r * 10 + c
			SQUARES[#SQUARES + 1] = at
			NAME[at] = string.char(96 + c) .. r
			AT[NAME[at]] = at
		end
	end
end
local DIRS = { { 9, 11 }, { -9, -11 }, { 9, 11, -9, -11 }, { 9, 11, -9, -11 } }

local function New()
	local b = {}
	for i = 0, 99 do b[i] = RIM end
	for _, at in ipairs(SQUARES) do b[at] = (at < 40 and 1) or (at > 60 and 2) or 0 end
	return b
end

local function Side(p) return p > 0 and p < 5 and (p - 1) % 2 + 1 or nil end

-- the chains of jumps from a square; each move is a list of squares, and `over` what is jumped
local function Jumps(b, at, p, way, over, out)
	local me, any = Side(p), false
	for _, d in ipairs(DIRS[p]) do
		local mid, to = at + d, at + 2 * d
		local v = b[mid]
		if v ~= RIM and v ~= 0 and Side(v) ~= me and b[to] == 0 then
			any = true
			b[mid], b[at] = 0, 0
			way[#way + 1], over[#over + 1] = to, mid
			if p <= 2 and (p == 1 and to > 80 or p == 2 and to < 20) then
				out[#out + 1] = { way = { unpack(way) }, over = { unpack(over) } }
			elseif not Jumps(b, to, p, way, over, out) then
				out[#out + 1] = { way = { unpack(way) }, over = { unpack(over) } }
			end
			way[#way], over[#over] = nil, nil
			b[mid], b[at] = v, 0
		end
	end
	return any
end

local function Moves(s, noisy)
	local b, me, out = s.b, s.turn, {}
	for i = 1, 32 do
		local at = SQUARES[i]
		local p = b[at]
		if p ~= 0 and Side(p) == me then
			b[at] = 0
			Jumps(b, at, p, { at }, {}, out)
			b[at] = p
		end
	end
	if #out > 0 or noisy then return out end
	for i = 1, 32 do
		local at = SQUARES[i]
		local p = b[at]
		if p ~= 0 and Side(p) == me then
			for _, d in ipairs(DIRS[p]) do
				if b[at + d] == 0 then out[#out + 1] = { way = { at, at + d }, over = {} } end
			end
		end
	end
	return out
end

local function Do(s, m)
	local b, from, to = s.b, m.way[1], m.way[#m.way]
	local p = b[from]
	local u = { p = p, quiet = s.quiet }
	b[from] = 0
	for i, at in ipairs(m.over) do u[i] = b[at] b[at] = 0 end
	if p == 1 and to > 80 or p == 2 and to < 20 then b[to] = p + 2 else b[to] = p end
	s.quiet = (p <= 2 or #m.over > 0) and 0 or s.quiet + 1
	s.turn = 3 - s.turn
	return u
end
local function Undo(s, m, u)
	local b = s.b
	b[m.way[#m.way]] = 0
	b[m.way[1]] = u.p
	for i, at in ipairs(m.over) do b[at] = u[i] end
	s.quiet = u.quiet
	s.turn = 3 - s.turn
end

local function Eval(s)
	local b, v, men, kings = s.b, { 0, 0 }, { 0, 0 }, { {}, {} }
	for i = 1, 32 do
		local at = SQUARES[i]
		local p = b[at]
		if p ~= 0 then
			local me = Side(p)
			local r, c = floor(at / 10), at % 10
			men[me] = men[me] + 1
			if p <= 2 then
				local up = me == 1 and r or 9 - r
				v[me] = v[me] + 100 + up * up * 0.6 + (up == 1 and 9 or 0) + ((c >= 3 and c <= 6) and 3 or 0)
			else
				v[me] = v[me] + 160 + (3.5 - math.abs(r - 4.5)) * 2 + (3.5 - math.abs(c - 4.5)) * 2
				tinsert(kings[me], at)
			end
		end
	end
	local me, foe = s.turn, 3 - s.turn
	local d = v[me] - v[foe]
	-- whoever is ahead gains by trading, and by closing in
	if v[1] ~= v[2] then
		local ahead = v[1] > v[2] and 1 or 2
		local plus = 60 * (men[ahead] - men[3 - ahead]) / (men[1] + men[2])
		if men[3 - ahead] <= 3 then
			for _, k in ipairs(kings[ahead]) do
				for _, f in ipairs(kings[3 - ahead]) do
					plus = plus - 1.5 * math.max(math.abs(floor(k / 10) - floor(f / 10)), math.abs(k % 10 - f % 10))
				end
			end
		end
		d = d + (ahead == me and plus or -plus)
	end
	return d
end

local function Write(m)
	local t = {}
	for i, at in ipairs(m.way) do t[i] = NAME[at] end
	return table.concat(t)
end
local function Key(s)
	local t = {}
	for i = 1, 32 do t[i] = s.b[SQUARES[i]] end
	return table.concat(t) .. s.turn
end

function CK.New()
	local s = { b = New(), turn = 1, quiet = 0 }
	return { s = s, turn = 1, moves = 0, seen = { [Key(s)] = 1 } }
end
local function Now(g)
	if g.listAt ~= g.moves then
		g.listAt, g.list, g.byName = g.moves, {}, {}
		if not g.winner then
			for _, m in ipairs(Moves(g.s, false)) do
				local name = Write(m)
				if not g.byName[name] then g.list[#g.list + 1] = name g.byName[name] = m end
			end
		end
	end
	return g.list, g.byName
end
function CK.List(g) return (Now(g)) end
function CK.Legal(g, move)
	local _, by = Now(g)
	return by[move] ~= nil
end
function CK.Move(g, move)
	local _, by = Now(g)
	local s, m = g.s, by[move]
	Do(s, m)
	g.moves, g.turn, g.last = g.moves + 1, s.turn, {}
	for i, at in ipairs(m.way) do g.last[i] = NAME[at] end
	local key = Key(s)
	g.seen[key] = (g.seen[key] or 0) + 1
	if #CK.List(g) == 0 then
		g.winner, g.why = 3 - g.turn, "No moves left."
	elseif g.seen[key] >= 3 then g.winner, g.why = 0, "The same position three times."
	elseif s.quiet >= 80 then g.winner, g.why = 0, "Forty moves without a capture." end
end

local seen
local RULES = { Moves = Moves, Do = Do, Undo = Undo, Eval = Eval, force = true,
	None = function(s, ply) return -900000 + ply end,
	Again = function(s) return (seen[Key(s)] or 0) >= 1 end }
local HOW = { { 1, 1000, 25 }, { 4, 8000, 6 }, { 10, 26000, 1 } }
function CK.Think(g, level)
	seen = g.seen
	local h = HOW[level] or HOW[2]
	local m = SG.Search(RULES, g.s, h[1], h[2], h[3])
	return m and Write(m)
end

local TINT = { { 0.95, 0.14, 0.10 }, { 1, 0.96, 0.86 } }
CK.view = SG.SquareBoard({
	size = 8, light = { 0.62, 0.52, 0.38 }, dark = { 0.22, 0.17, 0.13 },
	Piece = function(g, name)
		local p = AT[name] and g.s.b[AT[name]] or 0
		if p ~= 0 then return "Piece", 1, TINT[Side(p)], p > 2 end
	end,
	Owner = function(g, name) return AT[name] and Side(g.s.b[AT[name]]) end,
	List = CK.List,
	Marks = function(g) return g.last end,
})
CK.Say = function(g, m)
	if not g.winner and g.turn == m.me and #CK.List(g)[1] >= 4 then
		local a, b = CK.List(g)[1]:match("^%a(%d)%a(%d)")
		if math.abs(a - b) == 2 then return "You have to jump." end
	end
end
SG.Register(CK)
