--[[
	ShaggyGames: chess, all of it: castling, taking in passing, promotion, check, mate and stalemate; also a draw when a
	position comes up three times, after fifty moves each without a pawn move or a capture, and when neither side has enough
	left to win. Player 1 is white. A move is written e2e4, a promotion e7e8q.
]]
local SG = ShaggyGames
local floor = math.floor
local CH = { id = "chess", name = "Chess", colors = { "white", "black" }, hex = { "fff4ead2", "ffa89cc0" } }

-- the board is 10 by 12 with a rim, so running off it is noticed: a1 is 22, h8 is 99. White's pieces are 1 pawn, 2 knight,
-- 3 bishop, 4 rook, 5 queen, 6 king; black's the same below zero.
local RIM = 99
local NAME, AT = {}, {}
for r = 1, 8 do
	for c = 1, 8 do
		local at = (r + 1) * 10 + c + 1
		NAME[at] = ("abcdefgh"):sub(c, c) .. r
		AT[NAME[at]] = at
	end
end
CH.AT = AT
local SQUARES = {}
for r = 1, 8 do for c = 1, 8 do SQUARES[#SQUARES + 1] = (r + 1) * 10 + c + 1 end end

local KNIGHT = { 21, 19, 12, 8, -8, -12, -19, -21 }
local ROOK, BISHOP = { 10, 1, -1, -10 }, { 11, 9, -9, -11 }
local KING = { 10, 1, -1, -10, 11, 9, -9, -11 }
local RUN = { [3] = BISHOP, [4] = ROOK, [5] = KING }
local LETTER = { q = 5, r = 4, b = 3, n = 2 }

local function State()
	local s = { b = {}, turn = 1, castle = 15, ep = 0, half = 0, king = { 26, 96 } }
	for i = 1, 120 do s.b[i] = RIM end
	for _, at in ipairs(SQUARES) do s.b[at] = 0 end
	for c, p in ipairs({ 4, 2, 3, 5, 6, 3, 2, 4 }) do
		s.b[21 + c], s.b[31 + c], s.b[81 + c], s.b[91 + c] = p, 1, -1, -p
	end
	return s
end

-- is the square attacked by that side (1 or 2)?
local function Attacked(b, at, by)
	local k = by == 1 and 1 or -1
	if b[at - 9 * k] == k or b[at - 11 * k] == k then return true end
	for i = 1, 8 do if b[at + KNIGHT[i]] == 2 * k then return true end end
	for i = 1, 8 do
		local d = KING[i]
		local to = at + d
		local p = b[to]
		if p == 6 * k then return true end
		while p == 0 do to = to + d p = b[to] end
		if p == 5 * k or p == (i <= 4 and 4 or 3) * k then return true end
	end
	return false
end

-- moves are numbers: from, to and what a pawn becomes. castle: 1 white short, 2 white long, 4 black short, 8 black long
local WORTH = { 100, 320, 330, 500, 900, 20000 }
local function Moves(s, noisy)
	local b, k = s.b, s.turn == 1 and 1 or -1
	local quiet, takes, score = {}, {}, {}
	local function Add(from, to, promo)
		local v = b[to]
		local m = from * 1000 + to + (promo or 0) * 1000000
		if v ~= 0 or promo == 5 or (to == s.ep and b[from] == k) then
			takes[#takes + 1] = m
			local p = b[from]
			score[m] = (v ~= 0 and WORTH[v < 0 and -v or v] or 100) * 10 - (p < 0 and -p or p) + (promo == 5 and 9000 or 0)
		elseif not noisy then
			quiet[#quiet + 1] = m
		end
	end
	local function Pawn(from, to)
		if to > 90 or to < 30 then for p = 5, 2, -1 do Add(from, to, p) end else Add(from, to) end
	end
	for i = 1, 64 do
		local at = SQUARES[i]
		local p = b[at] * k
		if p == 1 then
			local to = at + 10 * k
			if b[to] == 0 then
				if not noisy or to > 90 or to < 30 then Pawn(at, to) end
				if not noisy and (k == 1 and at < 40 or k == -1 and at > 80) and b[to + 10 * k] == 0 then Add(at, to + 10 * k) end
			end
			for d = 9, 11, 2 do
				to = at + d * k
				local v = b[to]
				if v ~= RIM and (v * k < 0 or (to == s.ep and v == 0)) then Pawn(at, to) end
			end
		elseif p == 2 or p == 6 then
			local dirs = p == 2 and KNIGHT or KING
			for j = 1, 8 do
				local v = b[at + dirs[j]]
				if v ~= RIM and v * k <= 0 then Add(at, at + dirs[j]) end
			end
			if p == 6 and not noisy then
				local short, long = k == 1 and 1 or 4, k == 1 and 2 or 8
				local foe = 3 - s.turn
				if floor(s.castle / short) % 2 == 1 and b[at + 1] == 0 and b[at + 2] == 0
					and not Attacked(b, at, foe) and not Attacked(b, at + 1, foe) then Add(at, at + 2) end
				if floor(s.castle / long) % 2 == 1 and b[at - 1] == 0 and b[at - 2] == 0 and b[at - 3] == 0
					and not Attacked(b, at, foe) and not Attacked(b, at - 1, foe) then Add(at, at - 2) end
			end
		elseif p >= 3 and p <= 5 then
			local dirs = RUN[p]
			for j = 1, #dirs do
				local to = at + dirs[j]
				while b[to] == 0 do
					if not noisy then Add(at, to) end
					to = to + dirs[j]
				end
				if b[to] ~= RIM and b[to] * k < 0 then Add(at, to) end
			end
		end
	end
	if #takes > 1 then table.sort(takes, function(x, y) if score[x] ~= score[y] then return score[x] > score[y] end return x < y end) end
	for i = 1, #quiet do takes[#takes + 1] = quiet[i] end
	return takes
end

local LOSES = { [22] = 2, [29] = 1, [26] = 3, [92] = 8, [99] = 4, [96] = 12 }       -- what is moved from or taken on these ends castling
local function Without(castle, lost)
	for _, bitv in ipairs({ 1, 2, 4, 8 }) do
		if floor(lost / bitv) % 2 == 1 and floor(castle / bitv) % 2 == 1 then castle = castle - bitv end
	end
	return castle
end

local function Do(s, m)
	local promo = floor(m / 1000000)
	local from, to = floor(m / 1000) % 1000, m % 1000
	local b, me = s.b, s.turn
	local k = me == 1 and 1 or -1
	local p, taken = b[from], b[to]
	local u = { p = p, taken = taken, castle = s.castle, ep = s.ep, half = s.half, at = to }
	b[from], b[to] = 0, promo > 0 and promo * k or p
	s.half = s.half + 1
	local ep = 0
	if p == k then
		s.half = 0
		if to == s.ep then
			u.at = to - 10 * k
			u.taken = b[u.at]
			b[u.at] = 0
		elseif to - from == 20 * k then ep = from + 10 * k end
	elseif p == 6 * k then
		s.king[me] = to
		if to - from == 2 then b[to + 1], b[to - 1] = 0, 4 * k
		elseif to - from == -2 then b[to - 2], b[to + 1] = 0, 4 * k end
	end
	if taken ~= 0 then s.half = 0 end
	s.ep = ep
	if s.castle > 0 and (LOSES[from] or LOSES[to]) then
		if LOSES[from] then s.castle = Without(s.castle, LOSES[from]) end
		if LOSES[to] then s.castle = Without(s.castle, LOSES[to]) end
	end
	s.turn = 3 - me
	if Attacked(b, s.king[me], 3 - me) then CH.Undo(s, m, u) return nil end
	return u
end

function CH.Undo(s, m, u)
	local from, to = floor(m / 1000) % 1000, m % 1000
	local b = s.b
	s.turn = 3 - s.turn
	b[from] = u.p
	if u.at ~= to then b[to] = 0 end
	b[u.at] = u.taken
	if u.p == 6 or u.p == -6 then
		s.king[s.turn] = from
		if to - from == 2 then b[to + 1], b[to - 1] = b[to - 1], 0
		elseif to - from == -2 then b[to - 2], b[to + 1] = b[to + 1], 0 end
	end
	s.castle, s.ep, s.half = u.castle, u.ep, u.half
end

-- how the board stands: what the pieces are worth and whether they stand well. Rows from the far side, seen by the owner.
local function Map(text)
	local t, i = {}, 0
	for v in text:gmatch("%-?%d+") do
		i = i + 1
		local r, c = 8 - floor((i - 1) / 8), (i - 1) % 8 + 1
		t[(r + 1) * 10 + c + 1] = tonumber(v)
	end
	return t
end
local STAND = {
	Map([[ 0 0 0 0 0 0 0 0   60 60 60 60 60 60 60 60   22 24 30 36 36 30 24 22   8 10 16 28 28 16 10 8
	       2 4 10 24 24 8 4 2   4 2 2 6 6 -4 2 4   2 8 8 -20 -20 10 10 2   0 0 0 0 0 0 0 0 ]]),
	Map([[ -50 -35 -25 -25 -25 -25 -35 -50   -35 -15 0 4 4 0 -15 -35   -25 4 14 18 18 14 4 -25   -25 6 18 24 24 18 6 -25
	       -25 4 18 24 24 18 4 -25   -25 6 14 16 16 14 6 -25   -35 -15 0 6 6 0 -15 -35   -50 -30 -25 -25 -25 -25 -30 -50 ]]),
	Map([[ -18 -10 -10 -10 -10 -10 -10 -18   -10 0 0 0 0 0 0 -10   -10 2 6 10 10 6 2 -10   -8 8 8 12 12 8 8 -8
	       -8 4 12 12 12 12 4 -8   -8 10 10 8 8 10 10 -8   -8 10 2 4 4 2 10 -8   -18 -8 -14 -8 -8 -14 -8 -18 ]]),
	Map([[ 4 4 6 8 8 6 4 4   12 14 14 16 16 14 14 12   -2 2 2 4 4 2 2 -2   -4 0 0 2 2 0 0 -4
	       -4 0 0 2 2 0 0 -4   -4 0 0 2 2 0 0 -4   -6 0 0 4 4 0 0 -6   -2 0 4 10 10 6 -2 -2 ]]),
	Map([[ -10 -6 -4 0 0 -4 -6 -10   -8 0 2 2 2 2 0 -8   -4 2 5 6 6 5 2 -4   -2 2 6 8 8 6 2 -2
	       -2 2 6 8 8 6 2 -2   -4 4 5 5 5 5 2 -4   -8 0 4 2 2 2 0 -8   -16 -10 -6 2 -4 -8 -10 -16 ]]),
	Map([[ -40 -45 -50 -60 -60 -50 -45 -40   -35 -40 -45 -55 -55 -45 -40 -35   -30 -35 -40 -50 -50 -40 -35 -30
	       -25 -30 -35 -45 -45 -35 -30 -25   -18 -22 -28 -36 -36 -28 -22 -18   -8 -14 -18 -22 -22 -18 -14 -8
	       12 14 -4 -10 -10 -4 14 12   16 30 16 -4 0 4 34 20 ]]),
}
local LATE = Map([[ -40 -28 -20 -12 -12 -20 -28 -40   -24 -8 4 10 10 4 -8 -24   -18 4 20 28 28 20 4 -18   -18 6 28 36 36 28 6 -18
	       -18 6 28 36 36 28 6 -18   -20 0 18 26 26 18 0 -20   -28 -10 4 8 8 4 -10 -28   -48 -34 -22 -16 -16 -22 -34 -48 ]])

local function Eval(s)
	local b = s.b
	local sum, big = 0, 0
	for i = 1, 64 do
		local at = SQUARES[i]
		local p = b[at]
		if p > 0 then
			if p > 1 and p < 6 then big = big + WORTH[p] end
			if p < 6 then sum = sum + WORTH[p] + STAND[p][at] end
		elseif p < 0 then
			if p < -1 and p > -6 then big = big + WORTH[-p] end
			-- black's squares are white's in a mirror: row r is row 9 - r
			if p > -6 then sum = sum - WORTH[-p] - STAND[-p][110 - at + 2 * (at % 10)] end
		end
	end
	local w, k = s.king[1], s.king[2]
	local kings = big > 2600 and STAND[6] or LATE
	sum = sum + kings[w] - kings[110 - k + 2 * (k % 10)]
	-- with little left, drive the lone king to the edge and come closer
	if big <= 1400 and (sum > 300 or sum < -300) then
		local lost = sum > 0 and k or w
		local r, c = floor(lost / 10) - 1, lost % 10 - 1
		local edge = math.abs(r - 4.5) + math.abs(c - 4.5)
		local near = math.max(math.abs(floor(w / 10) - floor(k / 10)), math.abs(w % 10 - k % 10))
		local push = edge * 12 - near * 8
		sum = sum + (sum > 0 and push or -push)
	end
	return s.turn == 1 and sum or -sum
end

local function InCheck(s) return Attacked(s.b, s.king[s.turn], 3 - s.turn) end
local function Key(s)
	local t = {}
	for i = 1, 64 do t[i] = s.b[SQUARES[i]] end
	return table.concat(t, ",") .. "/" .. s.turn .. "/" .. s.castle .. "/" .. s.ep
end

local function Write(m)
	local promo = floor(m / 1000000)
	return NAME[floor(m / 1000) % 1000] .. NAME[m % 1000] .. (({ [5] = "q", [4] = "r", [3] = "b", [2] = "n" })[promo] or "")
end
local function Read(move)
	local a, b, p = tostring(move):match("^([a-h][1-8])([a-h][1-8])([qrbn]?)$")
	if not a then return nil end
	return AT[a] * 1000 + AT[b] + (LETTER[p] or 0) * 1000000
end

function CH.New()
	local s = State()
	return { s = s, turn = 1, moves = 0, seen = { [Key(s)] = 1 } }
end

-- every move there is now, written out
function CH.List(g)
	if g.listAt ~= g.moves then
		g.list, g.listAt = {}, g.moves
		if not g.winner then
			for _, m in ipairs(Moves(g.s, false)) do
				local u = Do(g.s, m)
				if u then CH.Undo(g.s, m, u) g.list[#g.list + 1] = Write(m) end
			end
		end
	end
	return g.list
end

function CH.Legal(g, move)
	for _, m in ipairs(CH.List(g)) do if m == move then return true end end
	return false
end

local function TooLittle(b)
	local n, bishops = 0, {}
	for i = 1, 64 do
		local at = SQUARES[i]
		local p = math.abs(b[at])
		if p == 1 or p == 4 or p == 5 then return false end
		if p == 2 or p == 3 then
			n = n + 1
			if p == 3 then bishops[#bishops + 1] = (floor(at / 10) + at % 10) % 2 end
		end
	end
	if n <= 1 then return true end
	return n == #bishops and n == 2 and bishops[1] == bishops[2]
end

function CH.Move(g, move)
	local s, m = g.s, Read(move)
	Do(s, m)
	g.moves = g.moves + 1
	g.last = { NAME[floor(m / 1000) % 1000], NAME[m % 1000] }
	g.turn = s.turn
	g.check = InCheck(s) and NAME[s.king[s.turn]] or nil
	local key = Key(s)
	g.seen[key] = (g.seen[key] or 0) + 1
	if #CH.List(g) == 0 then
		if g.check then g.winner, g.why = 3 - g.turn, "Checkmate."
		else g.winner, g.why = 0, "Stalemate." end
	elseif g.seen[key] >= 3 then g.winner, g.why = 0, "The same position three times."
	elseif s.half >= 100 then g.winner, g.why = 0, "Fifty moves without a capture."
	elseif TooLittle(s.b) then g.winner, g.why = 0, "Too little left to win." end
end

local seen
local RULES = { Moves = Moves, Do = Do, Undo = CH.Undo, Eval = Eval,
	None = function(s, ply) return InCheck(s) and -900000 + ply or 0 end,
	Again = function(s) return (seen[Key(s)] or 0) >= 1 end }

local HOW = { { 1, 2000, 90 }, { 2, 9000, 25 }, { 5, 26000, 8 } }
function CH.Think(g, level)
	seen = g.seen
	local h = HOW[level] or HOW[2]
	local m = SG.Search(RULES, g.s, h[1], h[2], h[3])
	return m and Write(m)
end

CH.test = { RULES = RULES, Eval = Eval, Moves = Moves, Do = Do }

-- how it looks ------------------------------------------------------------------------------------------
local TINT = { { 1, 0.97, 0.88 }, { 0.34, 0.31, 0.38 } }
CH.view = SG.SquareBoard({
	size = 8, light = { 0.70, 0.58, 0.41 }, dark = { 0.40, 0.27, 0.17 }, names = true,
	-- what stands on a square: sheet cell (1 to 8), its color
	Piece = function(g, name)
		local p = g.s.b[AT[name]]
		if p ~= 0 then return "Chess", math.abs(p), p > 0 and TINT[1] or TINT[2] end
	end,
	Owner = function(g, name) local p = g.s.b[AT[name]] return p > 0 and 1 or (p < 0 and 2) or nil end,
	List = CH.List,
	Marks = function(g) return g.last, g.check end,
	Become = { { "q", 5 }, { "r", 4 }, { "b", 3 }, { "n", 2 } }, tint = TINT,
})
CH.Say = function(g, m)
	if g.check and not g.winner then return g.turn == m.me and "Check!" or "Check." end
end
SG.Register(CH)
