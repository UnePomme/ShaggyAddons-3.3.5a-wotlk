--[[
	ShaggyGames: Battleboat. Five ships each on ten by ten squares of water; take turns to fire at a square, and sink the
	other fleet first.
	Nobody has to be trusted: before the first shot each side sends a fingerprint of where its ships are (SG.Hash). The
	winner's ships are laid open at the end, and the loser's ShaggyGames checks them against the fingerprint and against
	every answer that was given. The moves:
	  S fingerprint     my ships are placed          F 00-99       fire (row, column from the top left)
	  Am / Ah / As...   the answer: miss, hit, sunk (which ship and where it lay)          R ships word      laid open
]]
local SG = ShaggyGames
local floor = math.floor
local SB = { id = "sea", name = "Battleboat" }

local LEN = { 5, 4, 3, 3, 2 }
local NAMES = { "Battleship", "Cruiser", "Frigate", "Destroyer", "Cutter" }
local ALL = 17

-- a fleet: ship -> { at, down }. The squares of a ship; nil when it would stick out
local function Squares(k, at, down)
	local r, c = floor(at / 10), at % 10
	if (down and r or c) + LEN[k] > 10 then return nil end
	local out = {}
	for i = 0, LEN[k] - 1 do out[#out + 1] = at + i * (down and 10 or 1) end
	return out
end
local function Lay(fleet, but)          -- square -> ship; nil when ships overlap or stick out
	local on = {}
	for k = 1, 5 do
		local f = fleet[k]
		if f and k ~= but then
			local sq = Squares(k, f.at, f.down)
			if not sq then return nil end
			for _, at in ipairs(sq) do
				if on[at] then return nil end
				on[at] = k
			end
		end
	end
	return on
end
local function RandomFleet()
	while true do
		local fleet = {}
		for k = 1, 5 do fleet[k] = { at = math.random(0, 99), down = math.random(2) == 1 } end
		if Lay(fleet) then return fleet end
	end
end
local function Write(fleet)
	local t = {}
	for k = 1, 5 do t[k] = ("%02d%s"):format(fleet[k].at, fleet[k].down and "v" or "h") end
	return table.concat(t)
end
local function Read(text)
	local fleet = {}
	for at, way in text:gmatch("(%d%d)([hv])") do fleet[#fleet + 1] = { at = tonumber(at), down = way == "v" } end
	return #fleet == 5 and fleet or nil
end

function SB.New()
	return { turn = 1, moves = 0, real = 0, phase = "set", print = {}, water = { {}, {} }, hits = { 0, 0 }, sunk = { {}, {} }, open = {}, secret = {} }
end
function SB.Begin(g, who, computer)
	g.secret[who] = { fleet = RandomFleet(), word = SG.Random():sub(1, 32), ready = computer }
end

function SB.Legal(g, move)
	if g.winner or type(move) ~= "string" then return false end
	if g.phase == "set" then return move:match("^S%x+$") and #move == 65 or false
	elseif g.phase == "fire" then
		local at = move:match("^F(%d%d)$")
		return at and not g.water[3 - g.turn][tonumber(at)] or false
	elseif g.phase == "answer" then
		if move == "Am" or move == "Ah" then return true end
		local k, at, way = move:match("^As([1-5])(%d%d)([hv])$")
		if not k then return false end
		k, at = tonumber(k), tonumber(at)
		-- the ship said to be sunk has to lie where all the hits are
		local sq = Squares(k, at, way == "v")
		if not sq or g.sunk[g.turn][k] then return false end
		local through = false
		for _, s in ipairs(sq) do
			if s == g.asked then through = true elseif g.water[g.turn][s] ~= "h" then return false end
		end
		return through
	end
	return move:match("^R[%dhv]+%x*$") and #move == 48 or false
end

function SB.Move(g, move)
	local me = g.turn
	g.moves = g.moves + 1
	if g.phase == "set" then
		g.print[me] = move:sub(2)
		if g.print[1] and g.print[2] then g.phase = "fire" end
		g.turn = 3 - me
	elseif g.phase == "fire" then
		g.asked, g.last, g.real = tonumber(move:sub(2)), nil, g.real + 1
		g.phase, g.turn = "answer", 3 - me
	elseif g.phase == "answer" then
		local w, at = g.water[me], g.asked
		local what = move:sub(2, 2)
		w[at] = what == "m" and "m" or "h"
		g.last = { who = me, at = at, what = what }
		g.phase = "fire"
		if what ~= "m" then g.hits[me] = g.hits[me] + 1 end
		if what == "s" then
			local k, sat, way = move:match("^As(%d)(%d%d)(%a)$")
			k = tonumber(k)
			g.last.ship = k
			g.sunk[me][k] = { at = tonumber(sat), down = way == "v" }
			for _, s in ipairs(Squares(k, tonumber(sat), way == "v")) do w[s] = "s" end
		end
		if g.hits[me] >= ALL then g.phase, g.turn = "reveal", 3 - me end
	else
		-- the winner's ships: as sworn, and as answered?
		local fleet = Read(move:sub(2, 16))
		local on = fleet and Lay(fleet)
		local good = on and SG.Hash(move:sub(2)) == g.print[me]
		if good then
			for at, what in pairs(g.water[me]) do if (what == "m") == (on[at] ~= nil) then good = false end end
			for k, f in pairs(g.sunk[me]) do if fleet[k].at ~= f.at or fleet[k].down ~= f.down then good = false end end
		end
		g.open[me] = fleet
		if good then g.winner, g.why = me, "The whole fleet is sunk."
		else g.winner, g.why = 3 - me, "The ships were not where they were said to be." end
	end
end

-- what happens by itself: the fingerprint once you are ready, the answers, the laying open
function SB.Auto(g, who, look)
	local own = g.secret[who]
	if not own then return nil end
	if g.phase == "set" then
		if not own.ready then return nil end
		if look then return true, 0.1 end
		return "S" .. SG.Hash(Write(own.fleet) .. own.word)
	elseif g.phase == "answer" then
		if look then return true, 0.35 end
		local at = g.asked
		local k = Lay(own.fleet)[at]
		if not k then return "Am" end
		local f = own.fleet[k]
		for _, s in ipairs(Squares(k, f.at, f.down)) do
			if s ~= at and not g.water[who][s] then return "Ah" end
		end
		return ("As%d%02d%s"):format(k, f.at, f.down and "v" or "h")
	elseif g.phase == "reveal" then
		if look then return true, 0.2 end
		return "R" .. Write(own.fleet) .. own.word
	end
end

-- the computer goes by what it has been told only -------------------------------------------------------
function SB.Think(g, level)
	local foe = 3 - g.turn
	local w = g.water[foe]
	local chance, struck = {}, false
	for at = 0, 99 do chance[at] = 0 if w[at] == "h" then struck = true end end
	-- in how many ways can the ships still afloat lie over each square?
	for k = 1, 5 do
		if not g.sunk[foe][k] then
			for at = 0, 99 do
				for way = 1, 2 do
					local sq = Squares(k, at, way == 2)
					if sq then
						local n, fits = 0, true
						for _, s in ipairs(sq) do
							local v = w[s]
							if v == "h" then n = n + 1 elseif v then fits = false break end
						end
						if fits and (n > 0 or not struck) then
							local worth = 12 ^ n
							for _, s in ipairs(sq) do if not w[s] then chance[s] = chance[s] + worth end end
						end
					end
				end
			end
		end
	end
	if level == 1 and math.random(100) <= (struck and 40 or 100) or (level == 2 and not struck) then
		-- anywhere (normal: every other square, as no ship is shorter than two)
		local free = {}
		for at = 0, 99 do
			if not w[at] and (level == 1 or ((floor(at / 10) + at) % 2 == 0 and chance[at] > 0)) then free[#free + 1] = at end
		end
		if #free > 0 then return ("F%02d"):format(free[math.random(#free)]) end
	end
	local best, picks = 0, {}
	for at = 0, 99 do
		if not w[at] then
			if chance[at] > best then best, picks = chance[at], { at }
			elseif chance[at] == best then picks[#picks + 1] = at end
		end
	end
	return ("F%02d"):format(picks[math.random(#picks)])
end

-- the words above the board -----------------------------------------------------------------------------
local function Said(l)
	return l.what == "m" and "miss." or (l.what == "h" and "hit!" or ("sunk, the " .. NAMES[l.ship] .. "!"))
end
function SB.Status(g, m)
	local them = m.opp or "The computer"
	if g.phase == "set" then
		if not g.secret[m.me].ready then return "|cff40ff40Place your ships.|r" end
		return "Waiting for " .. them .. " to place the ships..."
	end
	if g.phase == "fire" and g.turn == m.me then return "|cff40ff40Your shot.|r" end
	if g.phase == "answer" and g.turn ~= m.me then return "Fire!" end
end
function SB.Say(g, m)
	local l = g.last
	if l then return (l.who == m.me and "Theirs: " or "Yours: ") .. Said(l) end
end

-- how it looks ------------------------------------------------------------------------------------------
local V = {}
SB.view = V
local frame, set, sea, mine, tally, shuffle, ready, now
local held, turned

-- a ship lies over the squares it takes; bow to the right, or down
local function PutShip(tex, grid, k, at, down, col, a)
	local s = grid.size
	local r, c = floor(at / 10), at % 10
	tex:ClearAllPoints()
	tex:SetPoint("TOPLEFT", grid, "TOPLEFT", c * s + 1, -r * s - 1)
	tex:SetWidth((down and 1 or LEN[k]) * s - 2) tex:SetHeight((down and LEN[k] or 1) * s - 2)
	local L, R, T, B = 0.5, 1, 0.58, 0.92
	if down then tex:SetTexCoord(L, B, R, B, L, T, R, T) else tex:SetTexCoord(L, T, L, B, R, T, R, B) end
	tex:SetVertexColor(col[1], col[2], col[3], a or 1)
	tex:Show()
end

local function Grid(size, click)
	local g = CreateFrame("Button", nil, frame)
	g.size = size
	g:SetWidth(size * 10) g:SetHeight(size * 10)
	g.back = SG.Plain(g, "BACKGROUND", 0.07, 0.17, 0.27)
	g.back:SetAllPoints()
	for i = 0, 10 do
		local a = SG.Plain(g, "BORDER", 0.30, 0.48, 0.62, 0.45)
		a:SetWidth(1) a:SetHeight(size * 10) a:SetPoint("TOPLEFT", i * size, 0)
		local b = SG.Plain(g, "BORDER", 0.30, 0.48, 0.62, 0.45)
		b:SetHeight(1) b:SetWidth(size * 10) b:SetPoint("TOPLEFT", 0, -i * size)
	end
	g.ships, g.pegs = {}, {}
	for k = 1, 5 do
		local t = g:CreateTexture(nil, "ARTWORK")
		t:SetTexture(SG.MEDIA .. "Cards")
		t:Hide()
		g.ships[k] = t
	end
	for at = 0, 99 do
		local p = g:CreateTexture(nil, "OVERLAY")
		p:SetTexture(SG.MEDIA .. "Piece")
		p:SetPoint("CENTER", g, "TOPLEFT", (at % 10 + 0.5) * size, -(floor(at / 10) + 0.5) * size)
		p:Hide()
		g.pegs[at] = p
	end
	g.aim = SG.Plain(g, "OVERLAY", 1, 1, 1, 0.22)
	g.aim:SetWidth(size) g.aim:SetHeight(size)
	g.aim:Hide()
	-- the square under the mouse
	function g:Under()
		local x, y = GetCursorPosition()
		local s = self:GetEffectiveScale()
		local left, top = self:GetLeft(), self:GetTop()
		if not left or not s or s == 0 then return nil end
		local c, r = floor((x / s - left) / size), floor((top - y / s) / size)
		if c < 0 or c > 9 or r < 0 or r > 9 then return nil end
		return r * 10 + c
	end
	g:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	if click then g:SetScript("OnClick", function(self, button) click(self:Under(), button) end) end
	g:Hide()
	return g
end

local SEA, SHIP, WRECK = 26, { 0.78, 0.80, 0.84 }, { 0.75, 0.30, 0.24 }

local function Pegs(grid, water, last)
	for at = 0, 99 do
		local p, v = grid.pegs[at], water[at]
		if v then
			local d = v == "m" and 0.42 or 0.72
			p:SetWidth(grid.size * d) p:SetHeight(grid.size * d)
			if v == "m" then p:SetVertexColor(0.75, 0.85, 0.95, 0.85) elseif v == "h" then p:SetVertexColor(1, 0.25, 0.12, 1) else p:SetVertexColor(0.75, 0.10, 0.08, 1) end
			p:Show()
		else
			p:Hide()
		end
	end
	if last then
		local at = last
		grid.lastMark:ClearAllPoints()
		grid.lastMark:SetPoint("TOPLEFT", grid, "TOPLEFT", (at % 10) * grid.size, -floor(at / 10) * grid.size)
		grid.lastMark:Show()
	else
		grid.lastMark:Hide()
	end
end

local function Placing()
	local own = now and now.g.secret[now.me]
	return own and now.state == "play" and now.g.phase == "set" and not own.ready and own
end

local function DrawSet()
	local own = now.g.secret[now.me]
	for k = 1, 5 do
		local f = own.fleet[k]
		if held == k then set.ships[k]:Hide()
		else PutShip(set.ships[k], set, k, f.at, f.down, SHIP) end
	end
	if not held then set.float:Hide() end
end

-- where the ship in hand would lie: kept inside the water
local function Berth(k, at, down)
	local r, c = floor(at / 10), at % 10
	if down then r = math.min(r, 10 - LEN[k]) else c = math.min(c, 10 - LEN[k]) end
	return r * 10 + c
end
local function Fits(own, k, at, down)
	local on = Lay(own.fleet, k)
	for _, s in ipairs(Squares(k, at, down)) do if on[s] then return false end end
	return true
end

local function SetClick(at, button)
	local own = Placing()
	if not own or not at then return end
	if held then
		if button == "RightButton" then turned = not turned return end
		local to = Berth(held, at, turned)
		if Fits(own, held, to, turned) then
			own.fleet[held] = { at = to, down = turned }
			held = nil
			SG.Sound("igMainMenuOptionCheckBoxOn")
		else
			SG.Sound("igQuestFailed")
		end
	else
		local k = Lay(own.fleet)[at]
		if k then
			if button == "RightButton" then
				-- turns where it lies, if there is room
				local f = own.fleet[k]
				local to = Berth(k, f.at, not f.down)
				if Fits(own, k, to, not f.down) then own.fleet[k] = { at = to, down = not f.down } else SG.Sound("igQuestFailed") end
			else
				held, turned = k, own.fleet[k].down
			end
		end
	end
	DrawSet()
end

local function Fire(at)
	if not at or not now or now.state ~= "play" or now.g.phase ~= "fire" or now.g.turn ~= now.me then return end
	if not SG.Move(("F%02d"):format(at)) then SG.Sound("igQuestFailed") end
end

function V.Create(parent)
	frame = CreateFrame("Frame", nil, parent)
	frame:SetWidth(SG.BOARD) frame:SetHeight(SG.BOARD)
	frame:SetPoint("BOTTOMLEFT")
	local back = SG.Plain(frame, "BACKGROUND", 0.04, 0.05, 0.06)
	back:SetAllPoints()
	-- placing: one large grid
	set = Grid(33, SetClick)
	set:SetPoint("TOP", frame, "TOP", 0, -26)
	set.float = set:CreateTexture(nil, "OVERLAY")
	set.float:SetTexture(SG.MEDIA .. "Cards")
	set.float:Hide()
	set.head = SG.Text(set, 12)
	set.head:SetPoint("BOTTOM", set, "TOP", 0, 6)
	set.head:SetText("Click a ship to move it. Right-click turns it.")
	set:SetScript("OnUpdate", function(self)
		local own = held and Placing()
		local at = own and self:Under()
		if not at then self.float:Hide() return end
		local to = Berth(held, at, turned)
		PutShip(self.float, self, held, to, turned, Fits(own, held, to, turned) and { 0.45, 1, 0.45 } or { 1, 0.35, 0.30 }, 0.85)
	end)
	shuffle = SG.Button(set, "Shuffle", 110, function()
		local own = Placing()
		if own then own.fleet, held = RandomFleet(), nil DrawSet() end
	end)
	shuffle:SetPoint("TOPLEFT", set, "BOTTOMLEFT", 0, -6)
	ready = SG.Button(set, "Ready", 110, function()
		local own = Placing()
		if not own then return end
		held, own.ready = nil, true
		SG.Changed("match")
		SG.Step()
	end)
	ready:SetPoint("TOPRIGHT", set, "BOTTOMRIGHT", 0, -6)
	-- playing: their water, yours small beside it, and what is still afloat
	sea = Grid(SEA, Fire)
	sea:SetPoint("TOPLEFT", 4, -24)
	sea:SetScript("OnUpdate", function(self)
		local at = now and now.state == "play" and now.g.phase == "fire" and now.g.turn == now.me and self:IsMouseOver() and self:Under()
		if at and not now.g.water[3 - now.me][at] then
			self.aim:ClearAllPoints()
			self.aim:SetPoint("TOPLEFT", (at % 10) * SEA, -floor(at / 10) * SEA)
			self.aim:Show()
		else
			self.aim:Hide()
		end
	end)
	sea.head = SG.Text(sea, 12)
	sea.head:SetPoint("BOTTOMLEFT", sea, "TOPLEFT", 2, 5)
	mine = Grid(11, nil)
	mine:SetPoint("TOPRIGHT", -6, -24)
	mine.head = SG.Text(mine, 12)
	mine.head:SetPoint("BOTTOMLEFT", mine, "TOPLEFT", 2, 5)
	mine.head:SetText("Your ships")
	for _, g in ipairs({ sea, mine, set }) do
		g.lastMark = SG.Plain(g, "BORDER", 1, 0.85, 0.25, 0.45)
		g.lastMark:SetWidth(g.size) g.lastMark:SetHeight(g.size)
		g.lastMark:Hide()
	end
	tally = { {}, {} }
	for side = 1, 2 do
		local x = side == 1 and 6 or 200
		local h = SG.Text(sea, 12)
		h:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -294)
		tally[side].head = h
		for k = 1, 5 do
			local t = SG.Text(sea, 12)
			t:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -294 - k * 15)
			tally[side][k] = t
		end
	end
	V.frame, V.set, V.sea, V.mine = frame, set, sea, mine
	return frame
end

function V.Draw(m)
	if now ~= m then held = nil end
	now = m
	local g, me = m.g, m.me
	local own = g.secret[me]
	if g.phase == "set" and m.state == "play" and own and not own.ready then
		set:Show() sea:Hide() mine:Hide()
		DrawSet()
		return
	end
	held = nil
	set:Hide() sea:Show() mine:Show()
	local foe = 3 - me
	sea.head:SetText(m.opp and (m.opp .. "'s water") or "Their water")
	Pegs(sea, g.water[foe], g.last and g.last.who == foe and g.last.at)
	Pegs(mine, g.water[me], g.last and g.last.who == me and g.last.at)
	for k = 1, 5 do
		local f = own and own.fleet[k]
		if f then PutShip(mine.ships[k], mine, k, f.at, f.down, g.sunk[me][k] and WRECK or SHIP) else mine.ships[k]:Hide() end
		-- theirs: those you sank, and the rest once it is over
		local s = g.sunk[foe][k] or (g.open[foe] and g.open[foe][k])
		if s then PutShip(sea.ships[k], sea, k, s.at, s.down, g.sunk[foe][k] and WRECK or SHIP) else sea.ships[k]:Hide() end
	end
	for side = 1, 2 do
		local who = side == 1 and foe or me
		tally[side].head:SetText(side == 1 and "|cffffd100Their fleet|r" or "|cffffd100Your fleet|r")
		for k = 1, 5 do
			tally[side][k]:SetText((g.sunk[who][k] and "|cffb03020" or "|cffd0d0d0") .. NAMES[k] .. " (" .. LEN[k] .. ")" .. (g.sunk[who][k] and " sunk" or "") .. "|r")
		end
	end
end

function V.Moved(move)
	local c = move:sub(1, 1)
	if c == "F" then SG.Sound("igMainMenuOptionCheckBoxOn")
	elseif c == "A" then SG.Sound(move == "Am" and "igBackPackCoinSelect" or "igPlayerInviteAccept") end
end
function V.Reset() held = nil end

SB.test = { Lay = Lay, Read = Read, Write = Write, RandomFleet = RandomFleet, Placing = Placing, SetClick = SetClick, Held = function() return held end }
SG.Register(SB)
