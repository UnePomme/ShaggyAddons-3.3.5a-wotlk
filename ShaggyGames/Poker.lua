--[[
	ShaggyGames: poker for two (Texas hold'em, no limit). Both start with 1000 chips; whoever has them all wins. The dealer
	puts in the small blind and acts first before the flop, second after it; the dealer changes every hand, and the blinds go
	up every eight hands.
	Nobody deals, and nobody has to be trusted (the locks are in Secret.lua). The dealer locks and shuffles the deck, the
	other locks and shuffles it again; now neither knows where any card is. To give you your cards the other takes their
	lock off those two, and you take off your own. The cards on the table are opened by both. The moves:
	  D cards.. / S cards..   the deck after the first and the second shuffle, in seven pieces
	  H cards                 the other's two cards with my lock taken off
	  C cards                 the next cards for the table with my lock taken off
	  W cards                 my own two cards with my lock taken off (the showdown)
	  f  k  c  b120           fold, check, call, bet or raise to 120
	  X                       the cards do not add up
	Against the computer everything is in one place, so the cards are plain numbers and no locks are needed.
]]
local SG = ShaggyGames
local floor = math.floor
local PK = { id = "poker", name = "Poker" }

local START, HANDS = 1000, 8
local BLINDS = { 10, 20, 30, 50, 75, 100, 150, 200, 300, 500 }
local PIECES, EACH = 7, 8

local RANK = { "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A" }
local ONE = { "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Jack", "Queen", "King", "Ace" }
local MANY = { "Twos", "Threes", "Fours", "Fives", "Sixes", "Sevens", "Eights", "Nines", "Tens", "Jacks", "Queens", "Kings", "Aces" }

-- a card is 0 to 51: 4 * rank (0 a two, 12 an ace) + suit (clubs, diamonds, hearts, spades)

-- how good the best five of these cards are: a number, more is better
local count, suits = {}, {}
local function Straight(has)          -- the top rank of the best run of five; an ace also stands below the two
	for top = 12, 3, -1 do
		local ok = true
		for i = 0, 4 do
			local r = top - i
			if r < 0 then r = 12 end
			if not has[r] or has[r] == 0 then ok = false break end
		end
		if ok then return top end
	end
end
local function Value(cards)
	for i = 0, 12 do count[i] = 0 end
	suits[0], suits[1], suits[2], suits[3] = 0, 0, 0, 0
	for i = 1, #cards do
		local c = cards[i]
		local r = floor(c / 4)
		count[r] = count[r] + 1
		suits[c - r * 4] = suits[c - r * 4] + 1
	end
	local flush
	for s = 0, 3 do if suits[s] >= 5 then flush = s end end
	if flush then
		local has = {}
		for i = 1, #cards do if cards[i] % 4 == flush then has[floor(cards[i] / 4)] = 1 end end
		local top = Straight(has)
		if top then return 8 * 371293 + top end
		local v, n = 0, 0
		for r = 12, 0, -1 do if has[r] and n < 5 then v, n = v * 13 + r, n + 1 end end
		flush = v
	end
	local four, three, pair, pair2, three2
	for r = 12, 0, -1 do
		local n = count[r]
		if n == 4 then four = four or r
		elseif n == 3 then if three then three2 = three2 or r else three = r end
		elseif n == 2 then if pair then pair2 = pair2 or r else pair = r end end
	end
	local function Rest(n, a, b)
		local v = 0
		for r = 12, 0, -1 do
			if n > 0 and count[r] > 0 and r ~= a and r ~= b then v, n = v * 13 + r, n - 1 end
		end
		return v
	end
	if four then return 7 * 371293 + four * 13 + Rest(1, four) end
	local with = three2 and math.max(three2, pair or 0) or pair
	if three and with then return 6 * 371293 + three * 13 + with end
	if flush then return 5 * 371293 + flush end
	local run = Straight(count)
	if run then return 4 * 371293 + run end
	if three then return 3 * 371293 + three * 169 + Rest(2, three) end
	if pair2 then return 2 * 371293 + pair * 169 + pair2 * 13 + Rest(1, pair, pair2) end
	if pair then return 371293 + pair * 2197 + Rest(3, pair) end
	return Rest(5)
end

local function Called(cards)          -- "Pair of Kings"
	local v = Value(cards)
	local kind = floor(v / 371293)
	local x = v % 371293
	if kind == 8 then return x == 12 and "Royal flush" or "Straight flush"
	elseif kind == 7 then return "Four " .. MANY[floor(x / 13) + 1]
	elseif kind == 6 then return "Full house, " .. MANY[floor(x / 13) + 1] .. " over " .. MANY[x % 13 + 1]
	elseif kind == 5 then return "Flush"
	elseif kind == 4 then return "Straight to the " .. ONE[x + 1]
	elseif kind == 3 then return "Three " .. MANY[floor(x / 169) + 1]
	elseif kind == 2 then return "Two pair, " .. MANY[floor(x / 169) + 1] .. " and " .. MANY[floor(x / 13) % 13 + 1]
	elseif kind == 1 then return "Pair of " .. MANY[floor(x / 2197) + 1] end
	return ONE[floor(x / 28561) + 1] .. " high"
end

function PK.New()
	return { turn = 1, moves = 0, real = 0, hand = 1, button = 1, phase = "mix1", chips = { START, START }, bet = { 0, 0 }, pot = 0,
		coming = {}, deck = {}, board = {}, shown = {}, did = {}, secret = {} }
end
function PK.Begin(g, who, computer)
	g.secret[who] = {}
	if computer then g.plain = true end
end

function PK.Blind(g) return BLINDS[math.min(#BLINDS, floor((g.hand - 1) / HANDS) + 1)] end

-- what the one to act may raise to: least and most (nil: no raise)
function PK.Range(g)
	local me, foe = g.turn, 3 - g.turn
	local high = math.max(g.bet[1], g.bet[2])
	local most = math.min(g.bet[me] + g.chips[me], g.bet[foe] + g.chips[foe])
	if most <= high or g.chips[foe] == 0 then return nil end
	return math.min(most, high + g.step), most
end

local function Slots(g, who) if who == g.button then return 1, 2 end return 3, 4 end
local function Coming(g) return #g.board == 0 and 3 or 1 end          -- how many cards the table gets next

local function Cards(text, plain)
	local out, size = {}, plain and 2 or 24
	for i = 1, #text, size do out[#out + 1] = text:sub(i, i + size - 1) end
	return out
end
local function Unlock(g, who, s) if g.plain then return s end return SG.Unlock(s, g.secret[who].key) end
local function Which(g, s) if g.plain then return tonumber(s) end return SG.WhichCard(s) end

function PK.Legal(g, move)
	if g.winner or type(move) ~= "string" then return false end
	if move == "X" then return true end
	local p, c = g.phase, move:sub(1, 1)
	if p == "bet" then
		local me = g.turn
		local owes = g.bet[me] < g.bet[3 - me]
		if move == "f" then return owes elseif move == "k" then return not owes elseif move == "c" then return owes end
		local to = move:match("^b(%d+)$")
		if not to or #to > 5 then return false end
		local least, most = PK.Range(g)
		to = tonumber(to)
		return least and to >= least and to <= most or false
	end
	local want, n
	if p == "mix1" or p == "mix2" then want, n = p == "mix1" and "D" or "S", math.min(EACH, 52 - #g.coming)
	elseif p == "deal1" or p == "deal2" then want, n = "H", 2
	elseif p == "open1" or p == "open2" then want, n = "C", Coming(g)
	else want, n = "W", 2 end
	if c ~= want then return false end
	local text = move:sub(2)
	if #text ~= n * (g.plain and 2 or 24) then return false end
	if not g.plain then for _, s in ipairs(Cards(text)) do if not SG.IsLocked(s) then return false end end end
	return true
end

-- the hand is over: who gets the pot (0 both), and what to say
local function Settle(g, who, text)
	local all = g.pot + g.bet[1] + g.bet[2]
	g.pot, g.bet[1], g.bet[2] = 0, 0, 0
	if who == 0 then
		local half = floor(all / 2)
		g.chips[g.button] = g.chips[g.button] + half
		g.chips[3 - g.button] = g.chips[3 - g.button] + all - half
	else
		g.chips[who] = g.chips[who] + all
	end
	g.result = { who = who, much = all, text = text, folded = not text }
	for i = 1, 2 do
		if g.chips[i] == 0 then
			g.winner, g.why = 3 - i, ("All the chips, after %d hand%s."):format(g.hand, g.hand == 1 and "" or "s")
			return
		end
	end
	g.hand, g.button = g.hand + 1, 3 - g.button
	g.phase, g.turn, g.coming = "mix1", g.button, {}
end

local function StreetOver(g)
	-- what cannot be matched goes back
	local low = math.min(g.bet[1], g.bet[2])
	for i = 1, 2 do g.chips[i], g.bet[i] = g.chips[i] + g.bet[i] - low, 0 end
	g.pot = g.pot + 2 * low
	g.phase = #g.board == 5 and "show1" or "open1"
	g.turn = g.button
end

-- whose turn it is to bet, asking `first` first; when neither has anything to decide the street is over
local function NextToAct(g, first)
	for _, w in ipairs({ first, 3 - first }) do
		local o = 3 - w
		if g.chips[w] > 0 and (g.bet[w] < g.bet[o] or (not g.acted[w] and g.chips[o] > 0)) then
			g.phase, g.turn = "bet", w
			return
		end
	end
	StreetOver(g)
end

local function Put(g, who, to)
	local more = math.min(to - g.bet[who], g.chips[who])
	g.chips[who], g.bet[who] = g.chips[who] - more, g.bet[who] + more
end

local function Broken(g) g.winner, g.why = 0, "The cards did not add up; the game is called off." end
-- something was opened that is no card, or one that is out already: say so with the next move
local function Doubt(g) g.doubt = true end
local function Seen(g, list, but)
	local on = {}
	for _, set in ipairs({ g.board, g.shown[1] or {}, g.shown[2] or {}, list }) do
		for _, c in ipairs(set) do
			if on[c] then return true end
			on[c] = true
		end
	end
	return false
end

function PK.Move(g, move)
	local me, foe = g.turn, 3 - g.turn
	local p, text = g.phase, move:sub(2)
	g.moves = g.moves + 1
	if move == "X" then Broken(g) return end
	if p == "bet" then
		g.real = g.real + 1
		g.acted[me] = true
		if move == "f" then
			g.did[me] = "folds"
			Settle(g, foe)
			return
		elseif move == "k" then g.did[me] = "checks"
		elseif move == "c" then
			Put(g, me, g.bet[foe])
			g.did[me] = g.chips[me] == 0 and "calls, all in" or "calls"
		else
			local to = tonumber(text)
			local high = math.max(g.bet[1], g.bet[2])
			g.did[me] = (high == 0 and "bets " or "raises to ") .. to
			g.step = math.max(g.step, to - high)
			Put(g, me, to)
			if g.chips[me] == 0 then g.did[me] = "all in: " .. to end
			g.acted[foe] = false
		end
		NextToAct(g, foe)
	elseif p == "mix1" or p == "mix2" then
		if p == "mix1" and #g.coming == 0 then          -- a new hand: the table is cleared
			g.board, g.shown, g.did, g.result, g.deck, g.doubt = {}, {}, {}, nil, {}, nil
			for i = 1, 2 do if g.secret[i] then g.secret[i].hole = nil end end
		end
		for _, s in ipairs(Cards(text, g.plain)) do g.coming[#g.coming + 1] = s end
		if #g.coming == 52 then
			local on = {}
			for _, s in ipairs(g.coming) do if on[s] then Doubt(g) end on[s] = true end
			g.deck, g.coming = g.coming, {}
			g.turn, g.phase = foe, p == "mix1" and "mix2" or "deal1"
		end
	elseif p == "deal1" or p == "deal2" then
		local own = g.secret[foe]
		if own then
			own.hole = {}
			for i, s in ipairs(Cards(text, g.plain)) do own.hole[i] = Which(g, Unlock(g, foe, s)) end
			if #own.hole < 2 then own.hole = nil Doubt(g) end
		end
		g.turn, g.phase = foe, "deal2"
		if p == "deal2" then
			local blind = PK.Blind(g)
			g.acted, g.step = {}, 2 * blind
			Put(g, g.button, blind)
			Put(g, 3 - g.button, 2 * blind)
			NextToAct(g, g.button)
		end
	elseif p == "open1" or p == "open2" then
		-- each opens it from what the other sent
		local own = g.secret[foe]
		if own then
			g.table = {}
			for i, s in ipairs(Cards(text, g.plain)) do g.table[i] = Which(g, Unlock(g, foe, s)) or -1 end
		end
		g.turn, g.phase = foe, "open2"
		if p == "open2" then
			for _, c in ipairs(g.table) do if c < 0 then Doubt(g) c = 0 end g.board[#g.board + 1] = c end
			if Seen(g, {}) then Doubt(g) end
			g.acted, g.step, g.did = {}, 2 * PK.Blind(g), {}
			NextToAct(g, 3 - g.button)
		end
	else
		local own = g.secret[foe]
		if own then
			g.shown[me] = {}
			for i, s in ipairs(Cards(text, g.plain)) do g.shown[me][i] = Which(g, Unlock(g, foe, s)) or -1 end
			if g.shown[me][1] < 0 or g.shown[me][2] < 0 or Seen(g, {}) then Doubt(g) g.shown[me] = { 0, 1 } end
		else
			g.shown[me] = { unpack(g.secret[me].hole) }
		end
		g.turn, g.phase = foe, "show2"
		if p == "show2" and not g.doubt then
			local v = {}
			for i = 1, 2 do v[i] = { unpack(g.board) } tinsert(v[i], g.shown[i][1]) tinsert(v[i], g.shown[i][2]) end
			local a, b = Value(v[1]), Value(v[2])
			local who = a > b and 1 or (b > a and 2 or 0)
			Settle(g, who, Called(v[who == 2 and 2 or 1]))
		end
	end
end

-- what happens by itself: everything but the betting ----------------------------------------------------
function PK.Auto(g, who, look)
	local own, p = g.secret[who], g.phase
	if not own then return nil end
	if g.doubt then return look or "X", 0.1 end
	if p == "bet" then return nil end
	if look then
		if p == "mix1" and #g.coming == 0 then return true, g.result and (g.result.folded and 2.5 or 6) or 0.3 end
		return true, ((p == "open1" and 0.8) or (p == "show1" and 0.8) or (g.plain and 0.01) or 0.12)
	end
	if p == "mix1" or p == "mix2" then
		if #g.coming == 0 then
			local from = {}
			if p == "mix1" then
				for i = 0, 51 do from[i + 1] = g.plain and ("%02d"):format(i) or SG.OpenCard(i) end
			else from = g.deck end
			own.key = not g.plain and SG.NewKey() or nil
			own.out = {}
			for i, k in ipairs(SG.ShuffledOrder(52)) do
				own.out[i] = g.plain and from[k] or SG.Lock(from[k], own.key)
				SG.Breathe(true)
			end
		end
		return (p == "mix1" and "D" or "S") .. table.concat(own.out, "", #g.coming + 1, math.min(52, #g.coming + EACH))
	elseif p == "deal1" or p == "deal2" then
		local a, b = Slots(g, 3 - who)
		return "H" .. Unlock(g, who, g.deck[a]) .. Unlock(g, who, g.deck[b])
	elseif p == "open1" or p == "open2" then
		local t = {}
		for i = 1, Coming(g) do t[i] = Unlock(g, who, g.deck[4 + #g.board + i]) SG.Breathe(true) end
		return "C" .. table.concat(t)
	end
	local a, b = Slots(g, who)
	return "W" .. Unlock(g, who, g.deck[a]) .. Unlock(g, who, g.deck[b])
end

-- the computer: how often its two cards win against any other two, tried out many times. (Everything is in one place, but
-- it looks at its own cards and at the table only.)
local function Chance(hole, board, tries)
	local left = {}
	for c = 0, 51 do
		local out = c == hole[1] or c == hole[2]
		for _, b in ipairs(board) do if b == c then out = true end end
		if not out then left[#left + 1] = c end
	end
	local a, b = { hole[1], hole[2] }, {}
	for i, c in ipairs(board) do a[2 + i], b[2 + i] = c, c end
	local won, n = 0, #left
	for t = 1, tries do
		SG.Breathe()
		for i = 1, 2 + 5 - #board do
			local j = math.random(i, n)
			left[i], left[j] = left[j], left[i]
		end
		b[1], b[2] = left[1], left[2]
		for i = #board + 1, 5 do a[2 + i], b[2 + i] = left[2 + i - #board], left[2 + i - #board] end
		local x, y = Value(a), Value(b)
		won = won + (x > y and 1 or (x == y and 0.5 or 0))
	end
	return won / tries
end

function PK.Think(g, level)
	local me, foe = g.turn, 3 - g.turn
	local own = g.secret[me]
	local owes = math.min(g.bet[foe] - g.bet[me], g.chips[me])
	local pot = g.pot + g.bet[1] + g.bet[2]
	local good = Chance(own.hole, g.board, ({ 60, 200, 500 })[level] or 200)
	local least, most = PK.Range(g)
	local dice = math.random()
	local function Raise(share)
		if not least then return owes > 0 and "c" or "k" end
		local to = math.max(g.bet[1], g.bet[2]) + share * (pot + math.max(0, owes))
		to = floor(to / 5 + 0.5) * 5
		return "b" .. math.max(least, math.min(most, to))
	end
	if level == 1 then
		-- the easy one hopes for the best, and only bets when it is sure
		good = good + (math.random() - 0.5) * 0.25
		if owes <= 0 then return good > 0.70 and Raise(0.5) or "k" end
		if good > 0.85 and dice < 0.5 then return Raise(0.6) end
		return good + 0.12 > owes / (pot + owes) and "c" or "f"
	end
	if owes <= 0 then
		if good > 0.62 then
			if dice < 0.18 then return "k" end                      -- lying in wait
			return Raise(0.45 + 0.4 * math.random())
		end
		if dice < (level == 3 and 0.16 or 0.08) then return Raise(0.5) end          -- a bluff
		return "k"
	end
	-- a bet means something: the more of the pot, the better the hand behind it
	local fear = math.min(0.16, 0.10 * owes / math.max(1, pot - owes) + (#g.board > 0 and 0.03 or 0))
	if level == 2 then fear = fear * 0.6 end
	local price = owes / (pot + owes)
	if good - fear > 0.72 and dice < 0.75 then return Raise(0.6 + 0.5 * math.random()) end
	if good - fear > price + 0.02 then return "c" end
	if level == 3 and dice < 0.04 and owes < pot * 0.5 then return Raise(0.8) end
	return "f"
end

-- the words above the board -----------------------------------------------------------------------------
function PK.Status(g, m)
	local p = g.phase
	if p == "bet" then
		if g.turn == m.me then return "|cff40ff40Your turn.|r" end
		return nil
	end
	if g.result and p == "mix1" and #g.coming == 0 then
		local r = g.result
		if r.who == 0 then return "The pot is shared." end
		local who = r.who == m.me and "|cff40ff40You win " or ("|cffff5040" .. (m.opp or "The computer") .. " wins ")
		return who .. r.much .. ".|r"
	end
	if p == "mix1" or p == "mix2" then return "Shuffling..." end
	if p == "deal1" or p == "deal2" then return "Dealing..." end
	return " "
end
function PK.Say(g)
	local blind = PK.Blind(g)
	return ("Hand %d, blinds %d and %d"):format(g.hand, blind, 2 * blind)
end

-- how it looks ------------------------------------------------------------------------------------------
local V = {}
PK.view = V
local frame, now, amount
local seat, tableCards, potText, buttons = {}, {}, nil, {}
local CW, CH = 54, 75

local function Card(parent)
	local c = CreateFrame("Frame", nil, parent)
	c:SetWidth(CW) c:SetHeight(CH)
	c.face = c:CreateTexture(nil, "BACKGROUND")
	c.face:SetTexture(SG.MEDIA .. "Cards")
	c.face:SetAllPoints()
	c.rank = SG.Text(c, 19, "ARTWORK")
	c.rank:SetPoint("TOPLEFT", 5, -5)
	c.small = c:CreateTexture(nil, "ARTWORK")
	c.small:SetTexture(SG.MEDIA .. "Cards")
	c.small:SetWidth(13) c.small:SetHeight(13)
	c.small:SetPoint("TOPRIGHT", -6, -8)
	c.big = c:CreateTexture(nil, "ARTWORK")
	c.big:SetTexture(SG.MEDIA .. "Cards")
	c.big:SetWidth(32) c.big:SetHeight(32)
	c.big:SetPoint("BOTTOM", 0, 10)
	return c
end
-- a card, its back (true), or nothing (nil)
local function Show(c, what)
	c.what = what
	if what == nil then c:Hide() return end
	c:Show()
	if what == true then
		c.face:SetTexCoord(64 / 256, 110 / 256, 0.5, 1)
		c.rank:SetText("") c.small:Hide() c.big:Hide()
		return
	end
	c.face:SetTexCoord(0, 46 / 256, 0.5, 1)
	local r, s = floor(what / 4), what % 4
	local red = s == 1 or s == 2
	local x, y, z = red and 0.72 or 0.10, red and 0.06 or 0.09, red and 0.05 or 0.10
	c.rank:SetText((red and "|cffb80f0c" or "|cff1a171a") .. RANK[r + 1] .. "|r")
	for _, t in ipairs({ c.small, c.big }) do
		t:SetTexCoord(s / 4, (s + 1) / 4, 0, 0.5)
		t:SetVertexColor(x, y, z)
		t:Show()
	end
end
V.Card, V.ShowCard = Card, Show

local function MyTurn() return now and now.state == "play" and now.g.phase == "bet" and now.g.turn == now.me end
local function Clamp()
	local least, most = PK.Range(now.g)
	if not least then return nil end
	amount = math.max(least, math.min(most, amount or least))
	return least, most
end

local function DrawButtons()
	local g = now and now.g
	if not MyTurn() then
		for _, b in pairs(buttons) do b:Hide() end
		return
	end
	local owes = math.min(g.bet[3 - now.me] - g.bet[now.me], g.chips[now.me])
	for _, b in pairs(buttons) do b:Show() end
	if owes > 0 then buttons.fold:Enable() else buttons.fold:Disable() end
	buttons.call:SetText(owes > 0 and ("Call " .. owes) or "Check")
	local least, most = Clamp()
	if least then
		buttons.raise:SetText((amount == most and g.chips[now.me] == amount - g.bet[now.me]) and ("All in " .. amount)
			or ((g.bet[1] == 0 and g.bet[2] == 0) and "Bet " or "Raise to ") .. amount)
	else
		for _, k in ipairs({ "raise", "less", "more", "half", "whole", "all" }) do buttons[k]:Hide() end
	end
end

local function Set(to)
	if not MyTurn() then return end
	amount = floor(to / 5 + 0.5) * 5
	-- (all in is the exact number, not the nearest five)
	local _, most = PK.Range(now.g)
	if most and to >= most then amount = most end
	DrawButtons()
end
local function Pot(share)
	local g = now.g
	local high = math.max(g.bet[1], g.bet[2])
	return high + share * (g.pot + high * 2)
end
V.Set = Set

local function Act(move)
	if MyTurn() and not SG.Move(move) then SG.Sound("igQuestFailed") end
end

function V.Create(parent)
	frame = CreateFrame("Frame", nil, parent)
	frame:SetWidth(SG.BOARD) frame:SetHeight(SG.BOARD)
	frame:SetPoint("BOTTOMLEFT")
	local rim = SG.Plain(frame, "BACKGROUND", 0.20, 0.13, 0.08)
	rim:SetAllPoints()
	local felt = SG.Plain(frame, "BORDER", 0.07, 0.20, 0.12)
	felt:SetPoint("TOPLEFT", 5, -5) felt:SetPoint("BOTTOMRIGHT", -5, 5)
	-- 1 the other side (top), 2 you (bottom)
	for i = 1, 2 do
		local y = i == 1 and -14 or -232
		local s = { Card(frame), Card(frame) }
		s[1]:SetPoint("TOPLEFT", 16, y)
		s[2]:SetPoint("TOPLEFT", 16 + CW + 6, y)
		s.name = SG.Text(frame, 15)
		s.name:SetPoint("TOPLEFT", 146, y - 2)
		s.chips = SG.Text(frame, 14)
		s.chips:SetPoint("TOPLEFT", 146, y - 22)
		s.did = SG.Text(frame, 13)
		s.did:SetPoint("TOPLEFT", 146, y - 41)
		s.holds = SG.Text(frame, 12)
		s.holds:SetPoint("TOPLEFT", 146, y - 59)
		s.bet = SG.Text(frame, 15)
		s.bet:SetPoint("TOPRIGHT", -18, y - 22)
		seat[i] = s
	end
	for i = 1, 5 do
		tableCards[i] = Card(frame)
		tableCards[i]:SetPoint("TOPLEFT", 46 + (i - 1) * (CW + 7), -124)
	end
	potText = SG.Text(frame, 15)
	potText:SetPoint("TOP", 0, -104)
	-- the bets
	local function B(key, text, w, x, y, click, tip)
		local b = SG.Button(frame, text, w, click, tip)
		b:SetPoint("BOTTOMLEFT", x, y)
		buttons[key] = b
		return b
	end
	B("fold", "Fold", 84, 12, 12, function() Act("f") end)
	B("call", "Check", 118, 100, 12, function()
		local g = now and now.g
		if MyTurn() then Act(g.bet[now.me] < g.bet[3 - now.me] and "c" or "k") end
	end)
	B("raise", "Raise", 158, 222, 12, function() if MyTurn() and Clamp() then Act("b" .. amount) end end,
		"The amount is set with the buttons above, or with the mouse wheel over the table.")
	B("half", "Half pot", 90, 12, 38, function() if MyTurn() then Set(Pot(0.5)) end end)
	B("whole", "Pot", 64, 106, 38, function() if MyTurn() then Set(Pot(1)) end end)
	B("all", "All in", 74, 174, 38, function() if MyTurn() then Set(1000000) end end)
	B("less", "-", 56, 264, 38, function() if MyTurn() then Set((amount or 0) - PK.Blind(now.g) * 2) end end)
	B("more", "+", 56, 324, 38, function() if MyTurn() then Set((amount or 0) + PK.Blind(now.g) * 2) end end)
	-- (the skin can make a small button wider: these two grow to the left, never over the edge)
	buttons.more:ClearAllPoints()
	buttons.more:SetPoint("BOTTOMRIGHT", -12, 38)
	buttons.less:ClearAllPoints()
	buttons.less:SetPoint("RIGHT", buttons.more, "LEFT", -4, 0)
	frame:EnableMouseWheel(true)
	frame:SetScript("OnMouseWheel", function(self, d) if MyTurn() then Set((amount or 0) + d * PK.Blind(now.g) * 2) end end)
	V.frame, V.seat, V.table, V.buttons = frame, seat, tableCards, buttons
	return frame
end

function V.Draw(m)
	now = m
	local g, me = m.g, m.me
	local foe = 3 - me
	local own = g.secret[me]
	for i = 1, 2 do
		local who = i == 1 and foe or me
		local s = seat[i]
		local cards = g.shown[who] or (i == 2 and own and own.hole)
		local dealt = own and own.hole and not (g.result and g.did[who] == "folds")
		if cards then Show(s[1], cards[1]) Show(s[2], cards[2])
		elseif dealt then Show(s[1], true) Show(s[2], true)
		else Show(s[1], nil) Show(s[2], nil) end
		s.name:SetText("|cffffd100" .. (i == 2 and "You" or m.opp or "The computer") .. "|r"
			.. (((g.result and not g.winner and 3 - g.button or g.button) == who) and "  |cffb0b0b0dealer|r" or ""))
		s.chips:SetText("Chips: " .. g.chips[who])
		s.did:SetText(g.did[who] and ("|cffb0d0b0" .. g.did[who] .. "|r") or "")
		s.bet:SetText(g.bet[who] > 0 and ("|cffffd100Bet " .. g.bet[who] .. "|r") or "")
		if cards and #g.board >= 3 then
			local all = { unpack(g.board) }
			tinsert(all, cards[1]) tinsert(all, cards[2])
			s.holds:SetText(Called(all))
		else
			s.holds:SetText("")
		end
	end
	for i = 1, 5 do Show(tableCards[i], g.board[i]) end
	potText:SetText((g.pot > 0 or g.bet[1] + g.bet[2] > 0) and ("Pot: " .. (g.pot + g.bet[1] + g.bet[2])) or "")
	DrawButtons()
end

function V.Moved(move)
	local c = move:sub(1, 1)
	amount = nil
	if c == "H" or c == "C" or c == "W" then SG.Sound("igMainMenuOptionCheckBoxOn")
	elseif c == "c" or c == "b" then SG.Sound("LOOTWINDOWCOINSOUND")
	elseif c == "k" then SG.Sound("igMainMenuOptionCheckBoxOff")
	elseif c == "f" then SG.Sound("igMainMenuClose") end
end
function V.Reset() amount = nil end

PK.test = { Value = Value, Called = Called, Chance = Chance }
SG.Register(PK)
