--[[
	ShaggyGames: Connect 4. Seven columns, six rows; a piece dropped in a column falls to the lowest free place;
	the first with four in a line (across, up or slanting) wins, a full board is a draw. A move is the column's number.
]]
local SG = ShaggyGames

local COLS, ROWS = 7, 6
local C4 = { id = "c4", name = "Connect 4", cols = COLS, rows = ROWS, colors = { "red", "gold" }, hex = { "ffeb2419", "ffffc726" } }

-- a place on the board is a number: column c (1 left), row r (1 at the bottom)
local function At(c, r) return (c - 1) * ROWS + r end
C4.At = At

-- every line of four there is (69 of them), for the computer to weigh
local LINES = {}
for c = 1, COLS do
	for r = 1, ROWS do
		for _, d in ipairs({ { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }) do
			local c2, r2 = c + 3 * d[1], r + 3 * d[2]
			if c2 <= COLS and r2 >= 1 and r2 <= ROWS then
				LINES[#LINES + 1] = { At(c, r), At(c + d[1], r + d[2]), At(c + 2 * d[1], r + 2 * d[2]), At(c2, r2) }
			end
		end
	end
end

function C4.New()
	local g = { cell = {}, high = {}, turn = 1, moves = 0 }
	for c = 1, COLS do g.high[c] = 0 end
	return g
end

function C4.Legal(g, c)
	c = tonumber(c)
	return c and c >= 1 and c <= COLS and c == math.floor(c) and not g.winner and g.high[c] < ROWS or false
end

-- the four (or more) in a line through the piece just put at c, r; nil when there is none
local DIRS = { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }
local function LineThrough(g, c, r)
	local who = g.cell[At(c, r)]
	for i = 1, 4 do
		local dc, dr = DIRS[i][1], DIRS[i][2]
		local c1, r1, c2, r2 = c, r, c, r
		while true do
			local nc, nr = c1 - dc, r1 - dr
			if nc < 1 or nc > COLS or nr < 1 or nr > ROWS or g.cell[At(nc, nr)] ~= who then break end
			c1, r1 = nc, nr
		end
		while true do
			local nc, nr = c2 + dc, r2 + dr
			if nc < 1 or nc > COLS or nr < 1 or nr > ROWS or g.cell[At(nc, nr)] ~= who then break end
			c2, r2 = nc, nr
		end
		local n = math.max(math.abs(c2 - c1), math.abs(r2 - r1)) + 1
		if n >= 4 then
			local line = {}
			for k = 0, n - 1 do line[#line + 1] = At(c1 + k * dc, r1 + k * dr) end
			return line
		end
	end
end

-- drops a piece in column c for whoever's turn it is; gives the row it came to rest in
function C4.Move(g, c)
	c = tonumber(c)
	if not C4.Legal(g, c) then return nil end
	local r = g.high[c] + 1
	g.high[c] = r
	g.cell[At(c, r)] = g.turn
	g.moves = g.moves + 1
	g.last = At(c, r)
	local line = LineThrough(g, c, r)
	if line then
		g.winner, g.line = g.turn, line
	elseif g.moves == COLS * ROWS then
		g.winner = 0
	end
	g.turn = 3 - g.turn
	return r
end

-- the computer ----------------------------------------------------------------------------------------
local ORDER = { 4, 3, 5, 2, 6, 1, 7 }          -- the middle first: usually best, and it prunes more
local WIN = 100000

-- how good the board looks for player `who`: lines still open to one side only count, more for more pieces
local function Weigh(g, who)
	local cell, score = g.cell, 0
	for i = 1, #LINES do
		local l = LINES[i]
		local mine, theirs = 0, 0
		for k = 1, 4 do
			local v = cell[l[k]]
			if v == who then mine = mine + 1 elseif v then theirs = theirs + 1 end
		end
		if theirs == 0 then
			if mine == 3 then score = score + 9 elseif mine == 2 then score = score + 3 elseif mine == 1 then score = score + 1 end
		elseif mine == 0 then
			if theirs == 3 then score = score - 9 elseif theirs == 2 then score = score - 3 elseif theirs == 1 then score = score - 1 end
		end
	end
	return score
end

local function Take(g, c)
	local r = g.high[c]
	g.cell[At(c, r)] = nil
	g.high[c] = r - 1
	g.moves = g.moves - 1
end

-- the best that the player to move can reach, looking `depth` moves ahead
local function Search(g, who, depth, alpha, beta)
	local best = -WIN * 2
	for i = 1, COLS do
		local c = ORDER[i]
		local r = g.high[c] + 1
		if r <= ROWS then
			g.high[c] = r
			g.cell[At(c, r)] = who
			g.moves = g.moves + 1
			local v
			if LineThrough(g, c, r) then v = WIN + depth            -- sooner is better
			elseif g.moves == COLS * ROWS then v = 0
			elseif depth <= 1 then v = Weigh(g, who)
			else v = -Search(g, 3 - who, depth - 1, -beta, -alpha) end
			Take(g, c)
			if v > best then best = v end
			if v > alpha then alpha = v end
			if alpha >= beta then break end
		end
	end
	return best
end

local DEPTH = { 1, 4, 6 }

-- the column the computer plays (level 1 easy, 2 normal, 3 hard)
function C4.Think(g, level)
	level = DEPTH[level] and level or 2
	local who = g.turn
	local free = {}
	for c = 1, COLS do if g.high[c] < ROWS then free[#free + 1] = c end end
	if #free == 0 then return nil end
	-- the easy one sees a win or a loss one move away, and otherwise now and then plays anything
	if level == 1 and math.random(100) <= 35 then
		for _, c in ipairs(free) do
			local r = g.high[c] + 1
			g.high[c] = r g.cell[At(c, r)] = who g.moves = g.moves + 1
			local won = LineThrough(g, c, r)
			Take(g, c)
			if won then return c end
		end
		return free[math.random(#free)]
	end
	local depth = DEPTH[level]
	local best, picks = -WIN * 3, {}
	for i = 1, COLS do
		local c = ORDER[i]
		local r = g.high[c] + 1
		if r <= ROWS then
			g.high[c] = r g.cell[At(c, r)] = who g.moves = g.moves + 1
			local v
			if LineThrough(g, c, r) then v = WIN + depth
			elseif g.moves == COLS * ROWS then v = 0
			else v = -Search(g, 3 - who, depth - 1, -WIN * 3, -(best - 1)) end     -- anything worse than the best so far is cut short
			Take(g, c)
			if v > best then best, picks = v, { c }
			elseif v == best then picks[#picks + 1] = c end
		end
	end
	-- among equals the one nearest the middle, mostly; sometimes another, so games differ
	if #picks > 1 and math.random(100) <= 30 then return picks[math.random(#picks)] end
	return picks[1]
end

-- how it looks ------------------------------------------------------------------------------------------
local V = {}
C4.view = V
local CELL = SG.BOARD / COLS
local COLOR = { { 0.92, 0.14, 0.10 }, { 1, 0.78, 0.15 } }
local board, now, ghost, anim, hoverCol
local pieces, glows, falling = {}, {}, {}

local function PlacePiece(p, lift)
	p:ClearAllPoints()
	p:SetPoint("BOTTOMLEFT", board, "BOTTOMLEFT", (p.c - 1) * CELL, (p.r - 1) * CELL + (lift or 0))
end

local function Ghost()
	local m = now
	if hoverCol and m and m.state == "play" and m.g.turn == m.me and C4.Legal(m.g, hoverCol) then
		local col = COLOR[m.me]
		ghost:SetVertexColor(col[1], col[2], col[3], 0.75)
		ghost:ClearAllPoints()
		ghost:SetPoint("BOTTOMLEFT", board, "BOTTOMLEFT", (hoverCol - 1) * CELL, 6 * CELL)
		ghost:Show()
	else
		ghost:Hide()
	end
end

function V.Draw(m)
	now = m
	local g = m.g
	for at, p in pairs(pieces) do
		local who = g.cell[at]
		if who then
			local col = COLOR[who]
			p:SetVertexColor(col[1], col[2], col[3])
			p:Show()
		else
			p:Hide()
		end
	end
	-- the winning line glows once the last piece has landed
	local line, n = g.line, 0
	if line and #falling == 0 then
		for _, at in ipairs(line) do
			n = n + 1
			local gl, p = glows[n], pieces[at]
			if gl and p then
				gl:ClearAllPoints()
				gl:SetPoint("CENTER", p, "CENTER")
				gl:Show()
			end
		end
	end
	for i = n + 1, #glows do glows[i]:Hide() end
	board.mark:Hide()
	if g.last and not line and #falling == 0 then
		board.mark:ClearAllPoints()
		board.mark:SetPoint("CENTER", pieces[g.last], "CENTER")
		board.mark:Show()
	end
	if n > 0 or #falling > 0 then anim:Show() end
	Ghost()
end

function V.Moved(col, row)
	col = tonumber(col)
	local p = col and row and pieces[At(col, row)]
	if not p then return end
	p.lift, p.speed = (7 - row) * CELL, 0
	PlacePiece(p, p.lift)
	falling[#falling + 1] = p
	anim:Show()
end

function V.Reset()
	for i = #falling, 1, -1 do PlacePiece(falling[i], 0) falling[i].lift = nil tremove(falling, i) end
end

local function Animate(self, e)
	if e > 0.05 then e = 0.05 end
	for i = #falling, 1, -1 do
		local p = falling[i]
		p.speed = p.speed + 2600 * e
		p.lift = p.lift - p.speed * e
		if p.lift <= 0 then
			p.lift = nil
			PlacePiece(p, 0)
			tremove(falling, i)
			SG.Sound("igMainMenuOptionCheckBoxOn")
			if #falling == 0 then V.Draw(now) end
		else
			PlacePiece(p, p.lift)
		end
	end
	local lit = false
	self.t = (self.t or 0) + e
	for _, gl in ipairs(glows) do
		if gl:IsShown() then
			lit = true
			gl:SetAlpha(0.45 + 0.55 * math.abs(math.sin(self.t * 3)))
		end
	end
	if #falling == 0 and not lit then self:Hide() end
end

-- the pieces lie under the stone, so a falling piece shows through the holes
function V.Create(parent)
	local MEDIA = SG.MEDIA
	board = CreateFrame("Frame", nil, parent)
	board:SetWidth(COLS * CELL) board:SetHeight(7 * CELL)          -- six rows and the row above, where your piece waits
	board:SetPoint("BOTTOMLEFT")
	local back = SG.Plain(board, "BACKGROUND", 0.02, 0.02, 0.02)
	back:SetPoint("BOTTOMLEFT") back:SetPoint("BOTTOMRIGHT")
	back:SetHeight(6 * CELL)
	local under = CreateFrame("Frame", nil, board)
	under:SetAllPoints()
	local front = CreateFrame("Frame", nil, board)
	front:SetAllPoints()
	front:SetFrameLevel(under:GetFrameLevel() + 2)
	for c = 1, COLS do
		for r = 1, ROWS do
			local p = under:CreateTexture(nil, "ARTWORK")
			p:SetTexture(MEDIA .. "Piece")
			p:SetWidth(CELL) p:SetHeight(CELL)
			p.c, p.r = c, r
			PlacePiece(p, 0)
			p:Hide()
			pieces[At(c, r)] = p
			local sq = front:CreateTexture(nil, "ARTWORK")
			sq:SetTexture(MEDIA .. "Square")
			sq:SetWidth(CELL) sq:SetHeight(CELL)
			sq:SetPoint("BOTTOMLEFT", (c - 1) * CELL, (r - 1) * CELL)
		end
	end
	for i = 1, 7 do
		local gl = front:CreateTexture(nil, "OVERLAY")
		gl:SetTexture(MEDIA .. "Glow")
		gl:SetBlendMode("ADD")
		gl:SetWidth(CELL + 8) gl:SetHeight(CELL + 8)
		gl:Hide()
		glows[i] = gl
	end
	board.mark = front:CreateTexture(nil, "OVERLAY")
	board.mark:SetTexture(MEDIA .. "Glow")
	board.mark:SetBlendMode("ADD")
	board.mark:SetWidth(CELL) board.mark:SetHeight(CELL)
	board.mark:SetVertexColor(1, 1, 1, 0.45)
	board.mark:Hide()
	ghost = front:CreateTexture(nil, "ARTWORK")
	ghost:SetTexture(MEDIA .. "Piece")
	ghost:SetWidth(CELL) ghost:SetHeight(CELL)
	ghost:Hide()
	for c = 1, COLS do
		local b = CreateFrame("Button", nil, front)
		b:SetWidth(CELL) b:SetHeight(7 * CELL)
		b:SetPoint("BOTTOMLEFT", (c - 1) * CELL, 0)
		b.hl = b:CreateTexture(nil, "HIGHLIGHT")
		b.hl:SetTexture(SG.WHITE)
		b.hl:SetPoint("BOTTOMLEFT") b.hl:SetPoint("BOTTOMRIGHT")
		b.hl:SetHeight(6 * CELL)
		b.hl:SetVertexColor(1, 1, 1, 0.06)
		b:SetScript("OnEnter", function() hoverCol = c Ghost() end)
		b:SetScript("OnLeave", function() if hoverCol == c then hoverCol = nil end Ghost() end)
		b:SetScript("OnClick", function()
			local m = now
			if not m or m.state ~= "play" or m.g.turn ~= m.me then return end
			if not SG.Move(c) then SG.Sound("igQuestFailed") end
		end)
	end
	anim = CreateFrame("Frame", nil, board)
	anim:Hide()
	anim:SetScript("OnUpdate", Animate)
	V.frame = board
	return board
end

SG.Register(C4)
