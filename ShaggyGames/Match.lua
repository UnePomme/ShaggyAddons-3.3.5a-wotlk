--[[
	ShaggyGames: a game between two players, or between you and the computer.
	Between players (each line an addon whisper, see Net.lua):
	  INV game match first    an invitation; `first` is who moves first: 1 the one inviting, 2 the one invited
	  ACC match / DEC match why     the answer (why: no, busy, combat, off)
	  MV match number move    move `number` of the game (1 is the first)
	  END match               I give up, or I am leaving
	  GONE match              "I have no such game" (after a reload, say): the other side stops waiting
	Both sides keep the board themselves and take only the move whose number is next, from the player whose turn
	it is, so a late or doubled message changes nothing.
]]
local SG = ShaggyGames

-- SG.match: { mid, game (its table), g (the game itself), opp (a name; nil for the computer), me (1 or 2),
--             state "asking" | "play" | "over", result "won" | "lost" | "draw", note }
local pending           -- an invitation waiting for your answer: { from, game, mid, first }
local lastFirst = {}    -- opponent (or "computer") -> who moved first last time, so it alternates

local function Tell() SG.Changed("match") end

-- the count for a game: against a player, or against the computer at a level
local function Rec(opp, level, id)
	local db = SG.DB()
	local all, who = opp and db.record or db.computer, opp or level
	all[who] = all[who] or {}
	all[who][id] = all[who][id] or {}
	return all[who][id]
end
local function Count(result)
	local m = SG.match
	local rec = Rec(m.opp, m.level, m.game.id)
	local k = (result == "won" and "w") or (result == "lost" and "l") or "d"
	rec[k] = (rec[k] or 0) + 1
end

-- your wins, losses and draws against a player (nil: the computer at this level) in one game, or in all of them
function SG.Record(opp, level, id)
	local db = SG.DB()
	local all = opp and db.record[opp] or (not opp and db.computer[level or db.level]) or {}
	local w, l, d = 0, 0, 0
	for g, rec in pairs(all) do
		if type(rec) == "table" and (not id or g == id) then w, l, d = w + (rec.w or 0), l + (rec.l or 0), d + (rec.d or 0) end
	end
	return w, l, d
end

local function Finish(result, note)
	local m = SG.match
	if not m or m.state == "over" then return end
	local was = m.state
	m.state, m.result, m.note = "over", result, note
	if was == "play" and result then Count(result) end
	if result == "won" then SG.Sound("LEVELUPSOUND") elseif result == "lost" then SG.Sound("igQuestFailed") end
	if m.opp then SG.Hello(false) end
	Tell()
end

local function AfterMove()
	local m = SG.match
	local w = m.g.winner
	if w then
		Finish(w == 0 and "draw" or (w == m.me and "won" or "lost"), m.g.why)
	else
		Tell()
		SG.Step()
	end
end

-- one move, made here (yours, the computer's, or one that makes itself)
local function Play(move, who)
	local m = SG.match
	local where = m.game.Move(m.g, move)
	if m.opp then SG.Send(m.opp, ("MV %s %d %s"):format(m.mid, m.g.moves, tostring(move))) end
	SG.Changed("moved", move, where, who)
	AfterMove()
end

-- is the game waiting for you (and not for something that happens by itself)?
function SG.Waiting()
	local m = SG.match
	return m and m.state == "play" and m.g.turn == m.me and not (m.game.Auto and m.game.Auto(m.g, m.me, true)) or false
end

-- what comes next by itself: a move that needs nobody's thought (Auto), or the computer's
function SG.Step()
	local m = SG.match
	if not m or m.state ~= "play" then return end
	local who, n = m.g.turn, m.g.moves
	local here = who == m.me or not m.opp
	if here and m.game.Auto then
		local has, wait = m.game.Auto(m.g, who, true)
		if has then
			SG.After(wait or 0.4, function()
				local function Still() return SG.match == m and m.state == "play" and m.g.turn == who and m.g.moves == n end
				if not Still() then return end
				-- (locking a deck of cards takes a moment, so it is thought out like the computer's moves)
				SG.Think(function() return m.game.Auto(m.g, who) end, function(move)
					if Still() and move and m.game.Legal(m.g, move) then Play(move, who) end
				end)
			end)
			return
		end
	end
	if not m.opp and who ~= m.me then SG.ComputerMoves() end
end

local function Start(game, opp, me, mid, level)
	SG.match = { mid = mid, game = game, g = game.New(), opp = opp, me = me, state = "play", level = level }
	SG.DB().game = game.id
	lastFirst[opp or "computer"] = me == 1 and "me" or "them"
	if game.Begin then
		game.Begin(SG.match.g, me, false)
		if not opp then game.Begin(SG.match.g, 3 - me, true) end
	end
	SG.Changed("start")
	if opp then SG.Hello(false) end
	Tell()
	if SG.ToggleWindow then SG.ToggleWindow(true) end
	SG.Step()
end

local function InPlay() return SG.match and (SG.match.state == "play" or SG.match.state == "asking") end

-- your own move
function SG.Move(move)
	local m = SG.match
	if not m or m.state ~= "play" or m.g.turn ~= m.me or not m.game.Legal(m.g, move) then return false end
	Play(move, m.me)
	return true
end

-- the computer: a short think, so its piece does not land with yours
function SG.ComputerMoves()
	local m = SG.match
	SG.After(0.7, function()
		local function Mine() return SG.match == m and m.state == "play" and not m.opp and m.g.turn ~= m.me end
		if not Mine() then return end
		local g, n = SG.Copy(m.g), m.g.moves
		SG.Think(function() return m.game.Think(g, m.level) end, function(move)
			if not Mine() or m.g.moves ~= n or not move or not m.game.Legal(m.g, move) then return end
			Play(move, 3 - m.me)
		end)
	end)
end

function SG.PlayComputer(gameId)
	local game = SG.games[gameId or SG.DB().game]
	if not game then return end
	local m = SG.match
	if m and m.opp and InPlay() then SG.Print("finish (or give up) your game with " .. m.opp .. " first.") return end
	-- a game against the computer that is thrown away counts for nothing
	local me = lastFirst.computer == "me" and 2 or 1
	Start(game, nil, me, "computer", SG.DB().level)
end

function SG.Invite(name, gameId)
	local game = SG.games[gameId or SG.DB().game]
	if not game or not name or name == "" then return end
	if name == SG.me then SG.Print("you cannot invite yourself; try the computer.") return end
	local m = SG.match
	if m and m.opp and InPlay() then
		SG.Print(m.state == "asking" and ("still waiting for " .. m.opp .. " to answer.") or ("finish (or give up) your game with " .. m.opp .. " first."))
		return
	end
	local first = lastFirst[name] == "me" and 2 or (lastFirst[name] == "them" and 1 or math.random(2))
	local mid = ("%x%x"):format(math.floor(GetTime() * 10) % 1048576, math.random(4095))
	SG.match = { mid = mid, game = game, opp = name, me = first, state = "asking" }
	SG.Send(name, ("INV %s %s %d"):format(game.id, mid, first))
	Tell()
	SG.After(40, function()
		local now = SG.match
		if now and now.mid == mid and now.state == "asking" then
			now.state, now.note = "over", name .. " did not answer."
			Tell()
		end
	end)
end

-- give up, or call off an invitation
function SG.GiveUp()
	local m = SG.match
	if not m then return end
	if m.state == "asking" then
		SG.Send(m.opp, "END " .. m.mid)
		m.state, m.note = "over", "Invitation taken back."
		Tell()
	elseif m.state == "play" then
		if m.opp then SG.Send(m.opp, "END " .. m.mid) end
		-- a game barely begun is called off; after that, giving up is a loss
		if m.opp and (m.g.real or m.g.moves) >= 2 then Finish("lost", "You gave up.")
		else Finish(nil, m.opp and "Game called off." or "Game ended.") end
	end
end

function SG.Rematch()
	local m = SG.match
	if not m or m.state ~= "over" then return end
	if m.opp then SG.Invite(m.opp, m.game.id) else SG.PlayComputer(m.game.id) end
end

-- the other player went away (logged off, or cannot be reached)
function SG.PeerGone(name)
	local m = SG.match
	if pending and pending.from == name then
		pending = nil
		StaticPopup_Hide("SHAGGYGAMES_INVITE")
	end
	if not m or m.opp ~= name then return end
	if m.state == "asking" then
		m.state, m.note = "over", name .. " is not there."
		Tell()
	elseif m.state == "play" then
		Finish(nil, name .. " left the game.")
	end
end

local WHY = { no = "said no.", busy = "is in a game already.", combat = "is fighting.", off = "is not taking invitations." }

local function Answer(yes)
	local p = pending
	pending = nil
	if not p then return end
	if not yes then SG.Send(p.from, ("DEC %s no"):format(p.mid)) return end
	local m = SG.match
	if m and m.opp and InPlay() then SG.Send(p.from, ("DEC %s busy"):format(p.mid)) return end
	SG.Send(p.from, "ACC " .. p.mid)
	Start(p.game, p.from, p.first == 1 and 2 or 1, p.mid)
end

StaticPopupDialogs["SHAGGYGAMES_INVITE"] = {
	text = "%s invites you to a game of %s.",
	button1 = ACCEPT or "Accept", button2 = DECLINE or "Decline",
	OnAccept = function() Answer(true) end,
	OnCancel = function() Answer(false) end,
	timeout = 30, whileDead = 1, hideOnEscape = 1,
}

function SG.OnMessage(from, cmd, rest)
	local m = SG.match
	if cmd == "INV" then
		local id, mid, first = rest:match("^(%S+) (%S+) (%d)")
		local game = id and SG.games[id]
		first = tonumber(first)
		if not game or (first ~= 1 and first ~= 2) then return end
		local db = SG.DB()
		local why = ((not db.invites or db.ignored[from]) and "off") or ((pending or (m and m.opp and InPlay())) and "busy")
			or (db.combat and InCombatLockdown() and "combat")
		-- the two of you invited each other at once: the invitation that was already out stands
		if m and m.state == "asking" and m.opp == from then why = "busy" end
		if why then SG.Send(from, ("DEC %s %s"):format(mid, why)) return end
		pending = { from = from, game = game, mid = mid, first = first }
		SG.Sound("ReadyCheck")
		StaticPopup_Show("SHAGGYGAMES_INVITE", from, game.name)
	elseif cmd == "ACC" then
		if m and m.state == "asking" and m.opp == from and m.mid == rest then
			Start(m.game, from, m.me, m.mid)
		else
			SG.Send(from, "GONE " .. rest)       -- a yes that came too late
		end
	elseif cmd == "DEC" then
		local mid, why = rest:match("^(%S+) ?(%S*)")
		if m and m.state == "asking" and m.opp == from and m.mid == mid then
			m.state, m.note = "over", from .. " " .. (WHY[why] or WHY.no)
			Tell()
		end
	elseif cmd == "MV" then
		local mid, n, move = rest:match("^(%S+) (%d+) (%S+)")
		if not m or m.opp ~= from or m.mid ~= mid then
			if mid then SG.Send(from, "GONE " .. mid) end
			return
		end
		if m.state ~= "play" or m.g.turn == m.me or tonumber(n) ~= m.g.moves + 1 or not m.game.Legal(m.g, move) then return end
		local where = m.game.Move(m.g, move)
		SG.Changed("moved", move, where, 3 - m.me)
		AfterMove()
	elseif cmd == "END" then
		if pending and pending.from == from and pending.mid == rest then
			pending = nil
			StaticPopup_Hide("SHAGGYGAMES_INVITE")
			SG.Print(from .. " took the invitation back.")
		elseif m and m.opp == from and m.mid == rest and m.state == "play" then
			if (m.g.real or m.g.moves) >= 2 then Finish("won", from .. " gave up.") else Finish(nil, from .. " called the game off.") end
		end
	elseif cmd == "GONE" then
		if m and m.opp == from and m.mid == rest and m.state == "play" then Finish(nil, from .. " is no longer in the game.") end
	end
end
