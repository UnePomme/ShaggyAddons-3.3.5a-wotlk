--[[
	ShaggyGames (new code by Shaggy): games to play inside the game.
	  Players       everyone near you who has ShaggyGames: your guild, your group, your friends list and, if you
	                switch it on, the whole realm (Net.lua). Pick one and invite them.
	  Games         each game is a file of its own: its rules, how the computer plays it, and how it looks. Match.lua runs a
	                game between two players, or between you and the computer.
	  The window    /sgames (Window.lua): the players on the left, the board on the right.
	Settings and your wins and losses: ShaggyGamesDB (the account).
]]
ShaggyGames = {}
local SG = ShaggyGames

SG.VERSION = 2          -- what the messages look like; players on another number are not shown

local DEFAULTS = {
	invites = true,      -- others may invite you
	combat = true,       -- ... but not while you are fighting
	lobby = true,        -- find players across the realm (joins the chat channel the Shaggy addons share)
	sound = true,
	game = "chess",         -- the game picked in the window
	level = 3,           -- how well the computer plays: 1 easy, 2 normal, 3 hard
	record = {},         -- opponent's name -> game -> { w, l, d }
	computer = {},       -- level -> game -> { w, l, d }
	ignored = {},        -- name -> true: not listed, and their invitations are turned away
}

function SG.DB()
	if type(ShaggyGamesDB) ~= "table" then ShaggyGamesDB = {} end
	local db = ShaggyGamesDB
	if not SG.filled then
		for k, v in pairs(DEFAULTS) do
			if db[k] == nil then if type(v) == "table" then db[k] = {} else db[k] = v end end
		end
		SG.filled = true
		-- (before there were several games the counts had no game: they were Connect 4's)
		for _, all in ipairs({ db.record, db.computer }) do
			for who, rec in pairs(all) do
				if rec.w or rec.l or rec.d then all[who] = { c4 = { w = rec.w, l = rec.l, d = rec.d } } end
			end
		end
		if not SG.games[db.game] then db.game = "c4" end
	end
	return db
end

function SG.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyGames|r: " .. tostring(msg)) end

function SG.Sound(name)
	if SG.DB().sound then pcall(PlaySound, name) end
end

-- events: SG.On(event, fn)
local handlers = {}
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(self, event, ...)
	local h = handlers[event]
	if not h then return end
	for i = 1, #h do
		local ok, err = pcall(h[i], ...)
		if not ok then geterrorhandler()(err) end
	end
end)
function SG.On(event, fn)
	if not handlers[event] then handlers[event] = {} ev:RegisterEvent(event) end
	tinsert(handlers[event], fn)
end

-- a little later: SG.After(seconds, fn)
local waits = {}
local timer = CreateFrame("Frame")
timer:Hide()
timer:SetScript("OnUpdate", function(self, e)
	for i = #waits, 1, -1 do
		local w = waits[i]
		w.t = w.t - e
		if w.t <= 0 then
			tremove(waits, i)
			local ok, err = pcall(w.fn)
			if not ok then geterrorhandler()(err) end
		end
	end
	if #waits == 0 then self:Hide() end
end)
function SG.After(t, fn) tinsert(waits, { t = t, fn = fn }) timer:Show() end

-- a whole copy of a table (the computer thinks on a copy of the game, never on the game itself)
function SG.Copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = SG.Copy(v) end
	return o
end

-- long thinking is spread over many frames: SG.Think(fn, done) runs fn a little at a time and gives what it returns to
-- done; fn calls SG.Breathe() often
if debugprofilestart then debugprofilestart() end
local ticks = 0          -- (without the game's stopwatch: a pause at every look)
local Clock = debugprofilestop or function() ticks = ticks + 10 return ticks end
local thinking, thinkDone, thinkFrom
local thinker = CreateFrame("Frame")
thinker:Hide()
thinker:SetScript("OnUpdate", function(self)
	thinkFrom = Clock()
	local ok, result = coroutine.resume(thinking)
	if not ok or coroutine.status(thinking) == "dead" then
		local done = thinkDone
		thinking, thinkDone = nil, nil
		self:Hide()
		if ok then done(result) else geterrorhandler()(result) end
	end
end)
local beats = 0
-- (now: what was just done was long, look at the clock at once)
function SG.Breathe(now)
	beats = beats + 1
	if (now or beats % 24 == 0) and coroutine.running() and coroutine.running() == thinking and Clock() - thinkFrom > 9 then coroutine.yield() end
end
function SG.Think(fn, done)
	thinking, thinkDone = coroutine.create(fn), done
	thinker:Show()
end

-- The games: SG.Register(game). What a game offers:
--   id, name, colors      colors: what player 1 and 2 are called ("white", "black"); or nil
--   New()                 a fresh game g: g.turn 1 or 2, g.moves how many so far, g.winner nil, 1, 2 or 0 (a draw), g.why
--   Legal(g, move)        may it be played now. A move is a word without spaces; it can come from the other player's addon,
--                         so it is never trusted
--   Move(g, move)         plays it for whoever's turn it is
--   Think(g, level)       the computer's move (g is a copy)
--   Auto(g, who, look)    for games with secrets: the move `who` has to make without being asked (an answer, a shuffle), or
--                         nil. look: only whether there is one, and how long to wait before it
--   Begin(g, who)         `who` is played from here: their secrets are kept in g.secret[who]
--   Status(g, match), Say(g, match)      the words above the board, if the usual ones do not do
--   view                  how it looks: Create(parent) gives its frame, Draw(match), Moved(move, where, who) before the
--                         board is drawn again, Reset() when a new game starts
SG.games, SG.gameList = {}, {}
function SG.Register(game)
	SG.games[game.id] = game
	tinsert(SG.gameList, game)
end

function SG.ByName(name)
	for _, g in ipairs(SG.gameList) do if g.name:lower() == name:lower() then return g.id end end
end

-- the window is told when something it shows has changed
function SG.Changed(what, ...)
	if SG.OnChanged then SG.OnChanged(what, ...) end
end

SG.me = UnitName("player")
SG.onLogin = {}
SG.On("PLAYER_LOGIN", function()
	SG.me = UnitName("player")
	SG.DB()
	for _, f in ipairs(SG.onLogin) do
		local ok, err = pcall(f)
		if not ok then geterrorhandler()(err) end
	end
end)

SLASH_SHAGGYGAMES1 = "/sgames"
SLASH_SHAGGYGAMES2 = "/shaggygames"
SlashCmdList["SHAGGYGAMES"] = function(msg)
	local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = cmd:lower()
	if cmd == "invite" and rest ~= "" then
		ShaggyGames_Toggle(true)
		SG.Invite(rest:sub(1, 1):upper() .. rest:sub(2):lower())
	elseif SG.games[cmd] or SG.ByName(cmd) then
		SG.DB().game = SG.games[cmd] and cmd or SG.ByName(cmd)
		ShaggyGames_Toggle(true)
		SG.Changed("match")
	elseif cmd == "computer" then
		ShaggyGames_Toggle(true)
		SG.PlayComputer()
	else
		ShaggyGames_Toggle()
	end
end

-- ShaggyHub's "Open"
function ShaggyGames_Toggle(open)
	if SG.ToggleWindow then SG.ToggleWindow(open) end
end
