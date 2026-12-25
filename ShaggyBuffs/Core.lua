--[[
	ShaggyBuffs (new code by Shaggy): the buffs of your class, on a bar. For paladins: blessings for a group.
	(Every other class: see Classes.lua.)
	  Who gives what   every paladin in the group and, per class (and pets), which greater blessing each gives.
	                   Set in the window (/sbuffs); the raid leader and assistants can set it for everyone.
	  Shared           it talks to PallyPower: the same messages, so paladins with PallyPower and paladins with
	                   ShaggyBuffs see and change one set of assignments (Paladin.lua).
	  The bar          a button per class you are to bless: how many lack it or how long it has left; click to cast
	                   the greater blessing, right-click for the small one on whoever lacks it. One "buff" button
	                   that casts the next thing needed, and buttons for your aura, your seal and Righteous Fury.
	  Extras           "Auto" shares the blessings out by itself (each class gets what suits it best, from the
	                   paladin best at it); "Report" says the assignments in group chat.
	While PallyPower itself is running (the ShaggyAIO pack's module, or the addon), ShaggyBuffs stays off.
	Settings: ShaggyBuffsDB (the account). Your own assignments: ShaggyBuffsCharDB (this character).
]]
ShaggyBuffs = {}
local SBF = ShaggyBuffs

local DEFAULTS = {
	bar = true,          -- the bar of buttons
	scale = 1,
	gem = true,          -- the gem on the bar is lit (click it)
	solo = true,         -- the bar also when you are alone
	classes = false,     -- a button for each class you bless (off: only the one "buff" button)
	free = false,        -- others may change your assignments (PallyPower's "free assignment")
	aura = true, seal = true, fury = true,      -- the extra buttons
	sealPick = 6,        -- which seal the seal button keeps up (0: none chosen; one you do not know: the first you do)
	sealCount = 1,       -- how many seal buttons there are (the others stand above the first)
	sealPicks = {},      -- seal button number -> which seal it casts
	pets = false,        -- pets count as a class of their own
	warn = 120,          -- a blessing with less than this many seconds left counts as "soon"
	pos = {},
}

function SBF.DB()
	if type(ShaggyBuffsDB) ~= "table" then ShaggyBuffsDB = {} end
	local db = ShaggyBuffsDB
	if not SBF.filled then
		for k, v in pairs(DEFAULTS) do
			if db[k] == nil then if type(v) == "table" then db[k] = {} else db[k] = v end end
		end
		SBF.filled = true
	end
	return db
end

function SBF.Char()
	if type(ShaggyBuffsCharDB) ~= "table" then ShaggyBuffsCharDB = {} end
	local c = ShaggyBuffsCharDB
	if type(c.assign) ~= "table" then c.assign = {} end      -- class number -> blessing number
	if type(c.normal) ~= "table" then c.normal = {} end      -- class number -> { player name -> blessing number }
	c.aura = tonumber(c.aura) or 0
	return c
end

function SBF.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyBuffs|r: " .. tostring(msg)) end

-- events: SBF.On(event, fn)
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
function SBF.On(event, fn)
	if not handlers[event] then handlers[event] = {} ev:RegisterEvent(event) end
	tinsert(handlers[event], fn)
end

-- a little later: SBF.After(seconds, fn)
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
function SBF.After(t, fn) tinsert(waits, { t = t, fn = fn }) timer:Show() end

SBF.me = UnitName("player")
SBF.onLogin = {}

SBF.On("PLAYER_LOGIN", function()
	SBF.me = UnitName("player")
	SBF.DB()
	SBF.Char()
	-- PallyPower itself is running: leave it all to that
	local pp = rawget(_G, "PallyPower")
	if type(pp) == "table" and pp.commPrefix then SBF.off = true end
	if not SBF.off then
		for _, f in ipairs(SBF.onLogin) do
			local ok, err = pcall(f)
			if not ok then geterrorhandler()(err) end
		end
	end
	-- every other class has a bar of its own buffs (Classes.lua), PallyPower or not
	if not SBF.isPaladin and SBF.ClassStart then
		local ok, err = pcall(SBF.ClassStart)
		if not ok then geterrorhandler()(err) end
	end
end)

SLASH_SHAGGYBUFFS1 = "/sbuffs"
SLASH_SHAGGYBUFFS2 = "/shaggybuffs"
SlashCmdList["SHAGGYBUFFS"] = function(msg)
	msg = (msg or ""):lower():match("^%s*(%S*)")
	local own = not SBF.isPaladin          -- another class: its own bar and window
	if own and msg == "pally" then
		-- the paladins' assignments, for whoever leads the group
		if SBF.off then SBF.Print("the paladin assignments are off while PallyPower is running.")
		elseif SBF.ToggleWindow then SBF.ToggleWindow() end
		return
	end
	if SBF.off and not own then SBF.Print("off while PallyPower is running (switch that off to use ShaggyBuffs).") return end
	if msg == "bar" then
		local db = SBF.DB()
		db.bar = not db.bar
		SBF.Print("the bar is " .. (db.bar and "on" or "off") .. ".")
		if SBF.BarLayout then SBF.BarLayout() end
		if SBF.ClassLayout then SBF.ClassLayout() end
	elseif msg == "auto" then
		if SBF.AutoAssign then SBF.AutoAssign() end
	elseif msg == "report" then
		if SBF.Report then SBF.Report() end
	elseif msg == "reset" then
		SBF.DB().pos = {}
		if SBF.BarPlace then SBF.BarPlace() end
		SBF.Print("the bar is back in the middle.")
	else
		ShaggyBuffs_Toggle()
	end
end

-- ShaggyHub's "Open"
function ShaggyBuffs_Toggle()
	if not SBF.isPaladin and SBF.ClassWindow then
		if SBF.classOff then SBF.Print("off while the ShaggyAIO pack's group-buff bar is running.") return end
		SBF.ClassWindow()
		return
	end
	if SBF.off then SBF.Print("off while PallyPower is running (switch that off to use ShaggyBuffs).") return end
	if SBF.ToggleWindow then SBF.ToggleWindow() end
end
