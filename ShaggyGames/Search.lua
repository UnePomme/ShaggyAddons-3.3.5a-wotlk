--[[
	ShaggyGames: how the computer looks ahead (chess, checkers, Reversi). A game gives its rules on a state `s` with s.turn:
	  R.Moves(s, noisy)   the moves (noisy: only the captures)
	  R.Do(s, m)          makes one and gives what Undo needs; nil if it was not allowed after all (nothing changed)
	  R.Undo(s, m, u)
	  R.Eval(s)           how good it looks for whoever is to move
	  R.None(s, ply)      what it is worth to have no move
	  R.Again(s)          at the start only: this has been on the board before (a draw in the making)
	  R.force             captures have to be made (checkers): never stop in the middle of an exchange
	Whoever is to move can stay the same after a move (Reversi, when the other side has none).
]]
local SG = ShaggyGames
local BIG = 1000000
local R, nodes, limit

local function Look(s, depth, alpha, beta, ply)
	nodes = nodes + 1
	SG.Breathe()
	if nodes > limit then return 0 end
	local noisy = depth <= 0
	if noisy and (not R.force or depth < -12) then
		local v = R.Eval(s)
		if v >= beta or depth < -6 then return v end
		if v > alpha then alpha = v end
	end
	local list = R.Moves(s, noisy)
	if noisy and #list == 0 then return R.force and R.Eval(s) or alpha end
	local me, any = s.turn, false
	for i = 1, #list do
		local m = list[i]
		local u = R.Do(s, m)
		if u then
			any = true
			local v
			if s.turn == me then v = Look(s, depth - 1, alpha, beta, ply + 1)
			else v = -Look(s, depth - 1, -beta, -alpha, ply + 1) end
			R.Undo(s, m, u)
			if nodes > limit then return 0 end
			if v > alpha then
				alpha = v
				if alpha >= beta then return alpha end
			end
		end
	end
	if not any and not noisy then return R.None(s, ply) end
	return alpha
end

-- the move to play: `depth` moves ahead at most, `most` positions at most; anything up to `slack` worse than the best may
-- be picked too, so that games differ (and the easy computer slips)
function SG.Search(rules, s, depth, most, slack)
	R, nodes, limit = rules, 0, most
	local list = {}
	for _, m in ipairs(rules.Moves(s, false)) do
		local u = rules.Do(s, m)
		if u then rules.Undo(s, m, u) list[#list + 1] = { m = m, v = 0 } end
	end
	if #list == 0 then return nil end
	if #list == 1 then return list[1].m end
	local me, done = s.turn, nil
	for d = 1, depth do
		local best = -BIG * 2
		local round = {}
		for i, e in ipairs(list) do
			local u = rules.Do(s, e.m)
			local v
			if rules.Again and rules.Again(s) then v = 0
			else
				local floorAt = best - slack - 1
				if s.turn == me then v = Look(s, d - 1, floorAt, BIG * 2, 1)
				else v = -Look(s, d - 1, -BIG * 2, -floorAt, 1) end
			end
			rules.Undo(s, e.m, u)
			if nodes > limit then break end
			round[i] = { m = e.m, v = v, at = i }
			if v > best then best = v end
		end
		if #round < #list then break end          -- out of time: the last full look counts
		table.sort(round, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.at < b.at end)
		list, done = round, true
		if best > BIG / 2 then break end
	end
	if not done then return list[1].m end
	local n = 1
	while list[n + 1] and list[n + 1].v >= list[1].v - slack do n = n + 1 end
	return list[math.random(n)].m
end
