--[[
	ShaggyGames: a board of squares for two (chess, checkers, Reversi). Click a piece, then where it goes; where it can go is
	marked. Your own side is always at the bottom. (The small helpers every game's looks use are here too.) SG.SquareBoard(o) gives a view (see Core.lua); o:
	  size, light, dark    how many squares, and their colors          names    letters and numbers along the edge
	  Piece(g, square)     what stands there: picture, its number, its color, and whether it wears a crown (or nil)
	  Owner(g, square)     whose it is
	  List(g)              every move there is: the squares it goes through ("c3e5g7"), and a letter if there is a choice
	  Marks(g)             the squares of the last move, and one that is in danger
	  open                 moves are single squares: they are marked without picking a piece first
	  Become               the choice at the end of a move: { letter, picture number }
]]
local SG = ShaggyGames

SG.MEDIA = [[Interface\AddOns\ShaggyGames\media\]]
SG.WHITE = [[Interface\Buttons\WHITE8X8]]
SG.BOARD = 392          -- every game has this much room, both ways

-- a picture from a sheet: Chess.tga holds eight (4 by 2); the others are one picture each
function SG.Picture(tex, sheet, n)
	tex:SetTexture(SG.MEDIA .. sheet)
	if sheet == "Chess" then
		local c, r = (n - 1) % 4, math.floor((n - 1) / 4)
		tex:SetTexCoord(c / 4, (c + 1) / 4, r / 2, (r + 1) / 2)
	else
		tex:SetTexCoord(0, 1, 0, 1)
	end
end

function SG.Plain(parent, layer, r, g, b, a)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(SG.WHITE)
	t:SetVertexColor(r, g, b, a or 1)
	return t
end

-- a word on a board, at its own size (the skin asks for skinSize)
function SG.Text(parent, size, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontHighlightSmall")
	fs.skinSize = size
	return fs
end

function SG.Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end

function SG.Button(parent, text, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) SG.Tip(self, self:GetText() or text, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

function SG.SquareBoard(o)
	local n = o.size
	local CELL = SG.BOARD / n
	local view = {}
	local frame, slide, choice
	local sq = {}           -- square name -> its parts
	local path, now = "", nil
	local moving

	local function Place(name)
		local c, r = name:byte(1) - 96, tonumber(name:sub(2))
		if now and now.me == 2 then c, r = n + 1 - c, n + 1 - r end
		return (c - 1) * CELL, (r - 1) * CELL
	end

	local function CanPlay() return now and now.state == "play" and now.g.turn == now.me and not now.g.winner end

	-- what the moves that begin with `path` go on to: square -> true
	local function Next()
		local out = {}
		if not CanPlay() then return out end
		for _, m in ipairs(o.List(now.g)) do
			if m:sub(1, #path) == path and #m >= #path + 2 then out[m:sub(#path + 1, #path + 2)] = true end
		end
		return out
	end

	local function Paint()
		if not now then return end
		local g = now.g
		local last, danger = o.Marks(g)
		local nxt = Next()
		local held = path ~= "" and path:sub(1, 2)
		local at = path ~= "" and path:sub(-2)
		for name, s in pairs(sq) do
			local x, y = Place(name)
			if s.x ~= x or s.y ~= y then
				s.x, s.y = x, y
				s.back:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, y)
			end
			-- a piece on its way through a chain of jumps is drawn where it has come to
			local from = name
			if held and at ~= held then
				if name == held then from = nil elseif name == at then from = held end
			end
			local pic, num, col, crown
			if from then pic, num, col, crown = o.Piece(g, from) end
			if pic and not (moving and moving.to == name) then
				if s.pic ~= pic or s.num ~= num then
					s.pic, s.num = pic, num
					SG.Picture(s.piece, pic, num)
				end
				s.piece:SetVertexColor(col[1], col[2], col[3])
				s.piece:Show()
				if crown then s.crown:Show() else s.crown:Hide() end
			else
				s.piece:Hide()
				s.crown:Hide()
			end
			s.mark:Hide()
			if name == danger then
				s.mark:SetVertexColor(1, 0.12, 0.08, 0.55) s.mark:Show()
			elseif name == at or name == held then
				s.mark:SetVertexColor(0.35, 1, 0.35, 0.40) s.mark:Show()
			elseif last then
				for _, l in ipairs(last) do
					if l == name then s.mark:SetVertexColor(1, 0.85, 0.25, 0.30) s.mark:Show() end
				end
			end
			if nxt[name] and (path ~= "" or o.open) then s.dot:Show() else s.dot:Hide() end
			s.can = nxt[name]
		end
	end

	local function Play(m)
		path = ""
		choice:Hide()
		SG.Move(m)
	end

	local function Click(name)
		if not CanPlay() then return end
		choice:Hide()
		local list = o.List(now.g)
		if not Next()[name] then
			-- another of your own pieces, or somewhere it cannot go: start again
			path = ""
			if not Next()[name] then
				if o.Owner(now.g, name) == now.me or o.open then SG.Sound("igQuestFailed") end
				Paint()
				return
			end
			if o.open then Paint() return end
			path = name
			Paint()
			return
		end
		path = path .. name
		local whole, more
		for _, m in ipairs(list) do
			if m == path then whole = m
			elseif m:sub(1, #path) == path then more = m end
		end
		if whole then Play(whole) return end
		if more and o.Become and #more == #path + 1 then
			local x, y = Place(name)
			choice:ClearAllPoints()
			choice:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", math.max(0, math.min(SG.BOARD - 4 * CELL - 8, x - 1.5 * CELL)), y - 2)
			for i, b in ipairs(choice) do
				local col = o.tint[now.me]
				b.pic:SetVertexColor(col[1], col[2], col[3])
			end
			choice:Show()
		end
		Paint()
	end

	function view.Create(parent)
		frame = CreateFrame("Frame", nil, parent)
		frame:SetWidth(SG.BOARD) frame:SetHeight(SG.BOARD)
		frame:SetPoint("BOTTOMLEFT")
		local top = CreateFrame("Frame", nil, frame)
		top:SetAllPoints()
		top:SetFrameLevel(frame:GetFrameLevel() + 1)
		local over = CreateFrame("Frame", nil, frame)
		over:SetAllPoints()
		over:SetFrameLevel(frame:GetFrameLevel() + 2)
		for c = 1, n do
			for r = 1, n do
				local name = string.char(96 + c) .. r
				local s = {}
				local col = (c + r) % 2 == 0 and o.dark or o.light
				s.back = SG.Plain(frame, "BACKGROUND", col[1], col[2], col[3])
				s.back:SetWidth(CELL - 0.5) s.back:SetHeight(CELL - 0.5)
				s.mark = SG.Plain(frame, "ARTWORK", 1, 1, 1)
				s.mark:SetAllPoints(s.back)
				s.piece = top:CreateTexture(nil, "ARTWORK")
				s.piece:SetWidth(CELL - 2) s.piece:SetHeight(CELL - 2)
				s.piece:SetPoint("CENTER", s.back, "CENTER")
				s.crown = top:CreateTexture(nil, "OVERLAY")
				SG.Picture(s.crown, "Chess", 7)
				s.crown:SetWidth(CELL * 0.48) s.crown:SetHeight(CELL * 0.48)
				s.crown:SetPoint("CENTER", s.back, "CENTER", 0, 1)
				s.crown:SetVertexColor(1, 0.85, 0.30)
				s.dot = over:CreateTexture(nil, "OVERLAY")
				SG.Picture(s.dot, "Chess", 8)
				s.dot:SetWidth(CELL * 0.62) s.dot:SetHeight(CELL * 0.62)
				s.dot:SetPoint("CENTER", s.back, "CENTER")
				s.dot:SetVertexColor(0.35, 1, 0.35, 0.55)
				local b = CreateFrame("Button", nil, over)
				b:SetAllPoints(s.back)
				b.hl = b:CreateTexture(nil, "HIGHLIGHT")
				b.hl:SetTexture(SG.WHITE)
				b.hl:SetAllPoints()
				b.hl:SetVertexColor(1, 1, 1, 0.12)
				b:SetScript("OnClick", function() Click(name) end)
				s.button = b
				if o.names and (c == 1 or r == 1) then
					s.label = SG.Text(frame, 10, "OVERLAY")
					s.label:SetPoint("BOTTOMLEFT", s.back, "BOTTOMLEFT", 2, 1)
					s.label:SetText(c == 1 and r == 1 and "a1" or (c == 1 and tostring(r)) or string.char(96 + c))
					s.label:SetAlpha(0.65)
				end
				sq[name] = s
			end
		end
		-- the piece on the move
		slide = CreateFrame("Frame", nil, over)
		slide:SetWidth(CELL - 2) slide:SetHeight(CELL - 2)
		slide.pic = slide:CreateTexture(nil, "OVERLAY")
		slide.pic:SetAllPoints()
		slide:Hide()
		slide:SetScript("OnUpdate", function(self, e)
			local m = moving
			if not m then self:Hide() return end
			m.t = m.t + e / 0.18
			if m.t >= 1 then
				moving = nil
				self:Hide()
				SG.Sound("igMainMenuOptionCheckBoxOn")
				Paint()
				return
			end
			local x1, y1 = Place(m.from)
			local x2, y2 = Place(m.to)
			self:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x1 + (x2 - x1) * m.t + 1, y1 + (y2 - y1) * m.t + 1)
		end)
		choice = CreateFrame("Frame", nil, over)
		choice:SetWidth(4 * CELL + 8) choice:SetHeight(CELL + 8)
		choice:SetFrameLevel(over:GetFrameLevel() + 5)
		choice:EnableMouse(true)
		choice.back = SG.Plain(choice, "BACKGROUND", 0.05, 0.04, 0.03, 0.95)
		choice.back:SetAllPoints()
		for i, c in ipairs(o.Become or {}) do
			local b = CreateFrame("Button", nil, choice)
			b:SetWidth(CELL) b:SetHeight(CELL)
			b:SetPoint("LEFT", 4 + (i - 1) * CELL, 0)
			local bg = SG.Plain(b, "BORDER", o.light[1], o.light[2], o.light[3])
			bg:SetPoint("TOPLEFT", 1, -1) bg:SetPoint("BOTTOMRIGHT", -1, 1)
			b.pic = b:CreateTexture(nil, "ARTWORK")
			SG.Picture(b.pic, "Chess", c[2])
			b.pic:SetAllPoints()
			b:SetScript("OnClick", function() Play(path .. c[1]) end)
			choice[i] = b
		end
		choice:Hide()
		view.frame, view.squares, view.choice = frame, sq, choice
		return frame
	end

	function view.Draw(m)
		if now ~= m or not CanPlay() then path = "" choice:Hide() end
		now = m
		Paint()
	end

	-- a move was made: the piece slides over
	function view.Moved(move)
		path = ""
		choice:Hide()
		if o.open then SG.Sound("igMainMenuOptionCheckBoxOn") return end
		local squares = move:gsub("[^a-h1-8]$", "")
		if #squares % 2 == 1 then squares = move:sub(1, 4) end
		local from, to = squares:sub(1, 2), squares:sub(-2)
		local pic, num, col = o.Piece(now.g, to)
		if not pic then return end
		moving = { from = from, to = to, t = 0 }
		SG.Picture(slide.pic, pic, num)
		slide.pic:SetVertexColor(col[1], col[2], col[3])
		slide:Show()
	end

	function view.Reset() moving = nil path = "" if slide then slide:Hide() end end
	return view
end
