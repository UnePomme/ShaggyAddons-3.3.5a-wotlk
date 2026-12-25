--[[
	ShaggyGames: Reversi. Put a piece so that a row of the other side's pieces lies between it and another of yours, and the
	whole row turns to your color, in every direction at once. Who has no such move is passed over; when neither side has
	one, the most pieces win. Player 1 is black. A move is the square: d3.
]]
local SG = ShaggyGames
local floor = math.floor
local RV = { id = "rev", name = "Reversi", colors = { "black", "white" }, hex = { "ffa89cc0", "fff4ead2" } }

local NAME, AT, SQUARES = {}, {}, {}
for r = 1, 8 do
	for c = 1, 8 do
		local at = r * 10 + c
		SQUARES[#SQUARES + 1] = at
		NAME[at] = string.char(96 + c) .. r
		AT[NAME[at]] = at
	end
end
local DIRS = { 1, -1, 10, -10, 11, -11, 9, -9 }

local function Turns(b, at, me)          -- the pieces that would turn; nil when none
	if b[at] ~= 0 then return nil end
	local foe, out = 3 - me, nil
	for i = 1, 8 do
		local d = DIRS[i]
		local to, n = at + d, 0
		while b[to] == foe do to = to + d n = n + 1 end
		if n > 0 and b[to] == me then
			out = out or {}
			for k = 1, n do out[#out + 1] = at + k * d end
		end
	end
	return out
end
local function Any(b, me)
	for i = 1, 64 do if Turns(b, SQUARES[i], me) then return true end end
	return false
end

-- corners first, the squares beside them last
local GOOD = {}
do
	local rows = { { 120, -30, 18, 8 }, { -30, -45, -6, -4 }, { 18, -6, 12, 3 }, { 8, -4, 3, 2 } }
	for _, at in ipairs(SQUARES) do
		local r, c = floor(at / 10), at % 10
		GOOD[at] = rows[math.min(r, 9 - r)][math.min(c, 9 - c)]
	end
end
local BEST = {}
for i, at in ipairs(SQUARES) do BEST[i] = at end
table.sort(BEST, function(a, b) if GOOD[a] ~= GOOD[b] then return GOOD[a] > GOOD[b] end return a < b end)

local NONE = {}
local function Moves(s, noisy)
	if noisy or s.over then return NONE end
	local out = {}
	for i = 1, 64 do
		local at = BEST[i]
		local t = s.b[at] == 0 and Turns(s.b, at, s.turn)
		if t then t.at = at out[#out + 1] = t end
	end
	return out
end
local function Do(s, m)
	local b, me = s.b, s.turn
	b[m.at] = me
	for i = 1, #m do b[m[i]] = me end
	s.n = s.n + 1
	local u = me
	if Any(b, 3 - me) then s.turn = 3 - me elseif not Any(b, me) then s.over = true s.turn = 3 - me end
	return u
end
local function Undo(s, m, me)
	local b = s.b
	b[m.at] = 0
	for i = 1, #m do b[m[i]] = 3 - me end
	s.n, s.turn, s.over = s.n - 1, me, nil
end
local function Count(b)
	local n = { 0, 0 }
	for i = 1, 64 do local v = b[SQUARES[i]] if v > 0 then n[v] = n[v] + 1 end end
	return n[1], n[2]
end
local CORNERS = { { 11, 1, 10 }, { 18, -1, 10 }, { 81, 1, -10 }, { 88, -1, -10 } }
local function Eval(s)
	local b, me = s.b, s.turn
	local foe = 3 - me
	local v, mine, theirs, free, bound = 0, 0, 0, 0, 0
	for i = 1, 64 do
		local at = SQUARES[i]
		local p = b[at]
		if p == me then v = v + GOOD[at] mine = mine + 1
		elseif p == foe then v = v - GOOD[at] theirs = theirs + 1
		else
			if Turns(b, at, me) then free = free + 1 end
			if Turns(b, at, foe) then bound = bound + 1 end
		end
	end
	if s.over then return (mine - theirs) * 10000 end
	-- beside a corner that is taken there is no harm in standing
	for _, c in ipairs(CORNERS) do
		if b[c[1]] ~= 0 then
			for _, at in ipairs({ c[1] + c[2], c[1] + c[3], c[1] + c[2] + c[3] }) do
				if b[at] == me then v = v - GOOD[at] + 6 elseif b[at] == foe then v = v + GOOD[at] - 6 end
			end
		end
	end
	return v + (free - bound) * 9 + (s.n > 48 and (mine - theirs) * 4 or theirs - mine)
end

function RV.New()
	local b = {}
	for i = 0, 99 do b[i] = 99 end
	for _, at in ipairs(SQUARES) do b[at] = 0 end
	b[44], b[55], b[45], b[54] = 2, 2, 1, 1
	return { s = { b = b, turn = 1, n = 4 }, turn = 1, moves = 0, count = { 2, 2 } }
end
function RV.List(g)
	if g.listAt ~= g.moves then
		g.listAt, g.list = g.moves, {}
		if not g.winner then for _, m in ipairs(Moves(g.s)) do g.list[#g.list + 1] = NAME[m.at] end end
	end
	return g.list
end
function RV.Legal(g, move)
	return not g.winner and AT[move] ~= nil and Turns(g.s.b, AT[move], g.turn) ~= nil
end
function RV.Move(g, move)
	local s, me = g.s, g.turn
	local m = Turns(s.b, AT[move], me)
	m.at = AT[move]
	Do(s, m)
	g.moves, g.turn, g.last = g.moves + 1, s.turn, { move }
	g.passed = not s.over and s.turn == me and 3 - me or nil
	g.count = { Count(s.b) }
	if s.over then
		local a, b = g.count[1], g.count[2]
		g.winner = a > b and 1 or (b > a and 2 or 0)
		g.why = ("%d to %d."):format(math.max(a, b), math.min(a, b))
	end
end

local RULES = { Moves = Moves, Do = Do, Undo = Undo, Eval = Eval, None = Eval }
local HOW = { { 1, 1000, 45 }, { 3, 4000, 6 }, { 7, 9000, 1 } }
function RV.Think(g, level)
	local h = HOW[level] or HOW[2]
	local m = SG.Search(RULES, g.s, h[1], h[2], h[3])
	return m and NAME[m.at]
end

local TINT = { { 0.24, 0.22, 0.27 }, { 1, 0.97, 0.90 } }
RV.view = SG.SquareBoard({
	size = 8, light = { 0.13, 0.33, 0.17 }, dark = { 0.11, 0.29, 0.15 }, open = true,
	Piece = function(g, name)
		local p = g.s.b[AT[name]]
		if p == 1 or p == 2 then return "Piece", 1, TINT[p] end
	end,
	Owner = function(g, name) local p = g.s.b[AT[name]] return p > 0 and p or nil end,
	List = RV.List,
	Marks = function(g) return g.last end,
})
RV.Say = function(g, m)
	local text = ("%d : %d"):format(g.count[m.me], g.count[3 - m.me])
	if g.passed then text = (g.passed == m.me and "You had no move.  " or (m.opp or "The computer") .. " had no move.  ") .. text end
	return text
end
SG.Register(RV)
