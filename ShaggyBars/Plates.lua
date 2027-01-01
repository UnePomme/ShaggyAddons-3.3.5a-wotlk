--[[
	ShaggyBars: nameplates in the Diablo look (new code; it does the job of TidyPlates and PlateBuffs).
	Each of the game's nameplates gets the small Diablo target bar: the name above, life in the ornate frame, the
	level beside it, a cast bar under it and, above the name, the debuffs you put on that enemy with the time
	they have left. The game's own plate stays underneath, unseen: it is what is clicked, and where life, colour,
	threat and casting are read from.

	The game does not say who a nameplate belongs to. A plate is known for certain when it is your target or under
	your mouse; players are also known by name. Debuffs are kept per creature from the combat log and from looking
	at your target, focus and mouseover, and shown on a plate once it is known whose it is.

	Threat (the job of Threat Plates): the bars of the enemies you are fighting are coloured by whether you have
	aggro: red, it is on you; yellow, you are losing it; green, it is not on you. Or (a setting) by how things stand:
	green for as it should be, orange for slipping, red for act now, where for a tank green means "it is on me" and for
	everyone else "it is not on me". Plates that need you are drawn bigger, and at full strength: the game fades all but
	your target's. Whether you are the tank is seen from your class's tanking buff or stance, or set by hand. What the game tells of threat
	on a nameplate is only its aggro glow (none, rising, on you insecurely, on you), so that is what this goes by;
	a number is known only for your target.

	Stands down when another nameplate addon (TidyPlates) is running.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor, max, min = math.floor, math.max, math.min

local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
local BAR = MEDIA .. [[statusbars\DiabolicUI_StatusBar_512x64_Dark_Warcraft]]
local FONT = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
-- names (on the plates and the game's floating ones): the Shaggy addons' own cut of the font, with big capitals
-- and smaller capitals for the small letters, so a name's capital letters stand out
local NAME_FONT = [[Interface\AddOns\ShaggyBars\skin\ReliquaryWorn.ttf]]
-- The game's floating names have no size to set, only a font. So for them there is a second copy of that font
-- whose letters are drawn a fifth bigger (the same shapes, a smaller em), which is the only way to make them bigger.
local FLOAT_FONT = [[Interface\AddOns\ShaggyBars\skin\ReliquaryWorn.ttf]]
-- (a skin setup may have another font for all of ShaggyBars: Core.lua)
SB.OnFont(function(f) FONT = f NAME_FONT = f FLOAT_FONT = f end)
local TARGET = MEDIA .. [[textures\DiabolicUI_Target_305x15_]]
local WHITE = [[Interface\Buttons\WHITE8X8]]
local PLATE_ART = [[Interface\Tooltips\Nameplate-Border]]

local WIDE, TEXT = 150, 1.08      -- the size of a plate and of its text that the settings call 100%
SB.defaults.plates = {
	enabled = true,
	w = 150,                 -- how wide a plate is, ornaments and all
	sideGap = 0,             -- the level and the threat percentage: so much further from the bar
	percent = true,          -- life as a percentage on the bar
	level = true,            -- the level beside the bar
	cast = true,             -- a cast bar under the bar
	auras = true,            -- your debuffs above the name
	allAuras = false,        -- everyone's debuffs (known only for your target, focus and mouseover)
	icons = 5, iconSize = 20,
	big = true,              -- your target's plate a little bigger
	threat = "aggro",        -- colour by threat: "off", "aggro" (red: on you), "auto" (by your role)
	role = "auto",           -- "auto" (tank when you are set up to tank), "tank", "dps" (damage and healing)
	wake = true,             -- plates that need you are at full strength, not faded
	threatBig = true,        -- plates that need you are bigger
	threatPct = true,        -- your threat on your target, as a percentage beside its plate
	guild = true,            -- the guild (or a creature's title) under the name, when it is known
	away = true,             -- <Away> or <Busy> before a player's name, when it is known
	who = true,              -- players' guilds asked of the server (a quiet /who), one player every few seconds
	hideNames = false,       -- the game's own floating names off (only the plates carry names)
	namesOnly = false,       -- friends: just the name (and guild), no bar, like the game's floating names
	nameFont = true,         -- the game's own floating names drawn in the Diablo font (set as the game starts)
}

local bar                   -- the entry in ShaggyBars' list (settings; nothing to move)
local plates = {}           -- the game's nameplate frame -> ours
local on = false
local function Cfg() return bar.cfg end

-- ------------------------------------------------------------------------------------------------
-- debuffs: creature (its GUID) -> { [spell number] = { icon, expires, duration, count } }
-- ------------------------------------------------------------------------------------------------
local auras, lasts, players = {}, {}, {}        -- lasts: spell -> how long it lasts; players: name -> GUID
local me

local function Mine(caster) return caster == "player" or caster == "pet" or caster == "vehicle" end

-- Guilds, titles and who is away. A nameplate carries a name and nothing else, so these are noted whenever the
-- game does say: for your target, focus and mouseover, your group, and your guild (its roster). name -> { guild, afk, dnd }
local info = {}
local LEVEL_WORD = (LEVEL or "Level"):lower()
-- Guilds and titles are also kept between sessions (ShaggyBarsDB.plateNames: name -> guild or title), so someone
-- seen once has theirs on the plate at once the next time. No more than a few thousand: then half are let go.
local KEEP = 3000
local function Saved()
	local db = SB.DB()
	if type(db.plateNames) ~= "table" then db.plateNames, db.plateCount = {}, 0 end
	return db.plateNames, db
end
local function Remember(name, guild)
	local saved, db = Saved()
	if saved[name] == guild then return end
	if guild and not saved[name] then
		db.plateCount = (db.plateCount or 0) + 1
		if db.plateCount > KEEP then
			local n = 0
			for k in pairs(saved) do n = n + 1 if n % 2 == 0 then saved[k] = nil end end
			db.plateCount = 0
			for _ in pairs(saved) do db.plateCount = db.plateCount + 1 end
		end
	elseif not guild and saved[name] then
		db.plateCount = math.max(0, (db.plateCount or 1) - 1)
	end
	saved[name] = guild
end
-- tip: the game's tooltip for that unit, when it is the one asking (its second line is a creature's title)
local function Note(unit, tip)
	if not UnitExists(unit) then return end
	local name = UnitName(unit)
	if not name then return end
	local i = info[name]
	if not i then i = {} info[name] = i end
	if UnitIsPlayer(unit) then
		i.guild = GetGuildInfo(unit)
		i.afk = UnitIsAFK(unit) and true or nil
		i.dnd = UnitIsDND(unit) and true or nil
		i.known = true
		Remember(name, i.guild)
	elseif tip then
		local line = GameTooltipTextLeft2 and GameTooltipTextLeft2:GetText()
		if line and line ~= "" and not line:lower():find(LEVEL_WORD, 1, true) then i.guild = line else i.guild = nil end
		i.known = true
		Remember(name, i.guild)
	end
end
-- Players whose guild nothing has told us yet: asked of the server, the way /who does, one name at a time and
-- no faster than one every ten seconds (slower where the server drops them), never in a fight and never while you are using /who yourself. While one
-- of ours is out, the game's own Who window is kept from hearing the answer, so nothing pops up or changes there.
local whoQueue, whoAsked, whoOut, whoNext, whoOurs = {}, {}, nil, 0, false
local whoEvery, whoAgain = 10, {}
-- (The Who window opens by itself on an answer, which closes the auction house and the like, and an answer can come
-- late: so it does not hear of any until you type a /who or open it yourself.)
-- (where answers of three or fewer go: with the Who window open into it, as the game has it, else into the chat)
local function ToWindow() return WhoFrame and WhoFrame:IsShown() and 1 or 0 end
local function WhoRestore()
	whoOut = nil
	if SetWhoToUI then SetWhoToUI(ToWindow()) end
	if FriendsFrame and FriendsFrame.RegisterEvent then FriendsFrame:RegisterEvent("WHO_LIST_UPDATE") end
end
if WhoFrame and WhoFrame.HookScript then WhoFrame:HookScript("OnShow", WhoRestore) end
local function WhoWant(name)
	if whoAsked[name] or not SendWho then return end
	whoAsked[name] = true
	whoQueue[#whoQueue + 1] = name
	-- (in a crowd more come by than can be asked for: those waiting longest are let go of, they have walked on by now)
	if #whoQueue > 30 then whoAsked[tremove(whoQueue, 1)] = nil end
end
local function WhoStep(now)
	if whoOut then
		if now - whoOut.at > 10 then
			-- no answer, the server dropped it: once more later, and more time between them
			local name = whoOut.name
			whoOut = nil
			whoEvery = min(60, whoEvery + 5)
			whoNext = now + whoEvery
			if not whoAgain[name] then whoAgain[name] = true whoQueue[#whoQueue + 1] = name end
		end
		return
	end
	if #whoQueue == 0 or now < whoNext or InCombatLockdown() then return end
	if (WhoFrame and WhoFrame:IsShown()) then whoNext = now + 10 return end
	local ah = rawget(_G, "ShaggyAuctions")
	if ah and ah.Scanning and ah.Scanning() then whoNext = now + 5 return end
	local name = tremove(whoQueue)              -- (the newest first: the one in front of you)
	local i = info[name]
	if i and i.known then return end           -- learned some other way meanwhile
	whoOut = { name = name, at = now }
	whoNext = now + whoEvery
	if FriendsFrame and FriendsFrame.UnregisterEvent then FriendsFrame:UnregisterEvent("WHO_LIST_UPDATE") end
	SetWhoToUI(1)
	whoOurs, ShaggyWhoQuiet = true, true
	SendWho('n-"' .. name .. '"')
	whoOurs, ShaggyWhoQuiet = false, nil
end
local function WhoAnswer()
	-- (any answer is good for this, also one another addon asked for)
	local want = whoOut and whoOut.name
	-- (a late answer to something else says nothing about the one asked for)
	local ours = want ~= nil
	for n = 1, GetNumWhoResults() do
		local name, guild = GetWhoInfo(n)
		if name then
			if ours and not name:lower():find(want:lower(), 1, true) then ours = false end
			local i = info[name]
			if not i then i = {} info[name] = i end
			i.guild = (guild and guild ~= "") and guild or nil
			i.known = true
			Remember(name, i.guild)
		end
	end
	if not ours then return end
	-- (asked for and not in the answer: the server does not show them; not asked again, and what was known stays)
	local i = info[want]
	if not i then i = {} info[want] = i end
	if not i.known then i.known, i.guild = true, i.guild or Saved()[want] end
	whoOut = nil
	if SetWhoToUI then SetWhoToUI(ToWindow()) end
end
-- your own /who while one of ours is out: ours is dropped at once, and none are sent for a while
if hooksecurefunc and SendWho then
	hooksecurefunc("SendWho", function()
		if whoOurs then return end
		if rawget(_G, "ShaggyWhoQuiet") then whoOut = nil else WhoRestore() end
		-- (a quiet one of another Shaggy addon is not you asking)
		whoNext = GetTime() + (rawget(_G, "ShaggyWhoQuiet") and whoEvery or max(20, whoEvery))
	end)
end

-- The game's floating names (the ones over heads where there is no nameplate): switched off, and put back as
-- they were when the tick comes off again.
local NAME_CVARS = { "UnitNameNPC", "UnitNameNonCombatCreatureName", "UnitNameFriendlyPlayerName", "UnitNameFriendlyPetName",
	"UnitNameFriendlyGuardianName", "UnitNameFriendlyTotemName", "UnitNameEnemyPlayerName", "UnitNameEnemyPetName",
	"UnitNameEnemyGuardianName", "UnitNameEnemyTotemName" }
function SB.PlatesHideNames(hide)
	if not GetCVar or not SetCVar then return end
	local db = SB.DB()
	if hide then
		if not db.plateNamesWere then
			db.plateNamesWere = {}
			for _, cv in ipairs(NAME_CVARS) do
				local ok, v = pcall(GetCVar, cv)
				if ok and v ~= nil then db.plateNamesWere[cv] = v end
			end
		end
		for cv in pairs(db.plateNamesWere) do pcall(SetCVar, cv, "0") end
	elseif db.plateNamesWere then
		for cv, v in pairs(db.plateNamesWere) do pcall(SetCVar, cv, v) end
		db.plateNamesWere = nil
	end
end

local function NoteGroup()
	for n = 1, GetNumRaidMembers and GetNumRaidMembers() or 0 do Note("raid" .. n) end
	for n = 1, GetNumPartyMembers and GetNumPartyMembers() or 0 do Note("party" .. n) end
end
local function NoteGuild()
	local mine = GetGuildInfo and GetGuildInfo("player")
	if not mine or not GetNumGuildMembers then return end
	for n = 1, GetNumGuildMembers() do
		local name, _, _, _, _, _, _, _, online, status = GetGuildRosterInfo(n)
		if name and online then
			local i = info[name]
			if not i then i = {} info[name] = i end
			i.guild, i.known = mine, true
			i.afk = (status == "<AFK>" or status == 1) and true or nil
			i.dnd = (status == "<DND>" or status == 2) and true or nil
		end
	end
end

-- your target, focus or mouseover: what is on it is read off it, and is certain
local function Look(unit)
	if on then Note(unit) end
	if not on or not UnitExists(unit) or UnitIsFriend("player", unit) then return end
	local guid = UnitGUID(unit)
	if not guid then return end
	local all = Cfg().allAuras
	local set = {}
	for i = 1, 40 do
		local name, _, icon, count, _, duration, expires, caster, _, _, id = UnitDebuff(unit, i)
		if not name then break end
		id = id or name
		if duration and duration > 0 then lasts[id] = duration end
		if all or Mine(caster) then
			set[id] = { icon = icon, expires = (expires and expires > 0) and expires or nil, duration = duration, count = count or 0 }
		end
	end
	auras[guid] = next(set) and set or nil
	if UnitIsPlayer(unit) then players[UnitName(unit)] = guid end
end

local PLAYER_FLAG = COMBATLOG_OBJECT_TYPE_PLAYER or 0x00000400
local function Log(_, sub, srcGUID, _, _, dstGUID, dstName, dstFlags, id, _, _, auraType, amount)
	if not on or not dstGUID then return end
	if sub == "UNIT_DIED" or sub == "UNIT_DESTROYED" then auras[dstGUID] = nil return end
	if srcGUID ~= me or auraType ~= "DEBUFF" then return end
	if dstName and dstFlags and bit.band(dstFlags, PLAYER_FLAG) > 0 then players[dstName] = dstGUID end
	if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH" then
		local set = auras[dstGUID]
		if not set then set = {} auras[dstGUID] = set end
		local d = lasts[id]
		local old = set[id]
		set[id] = { icon = select(3, GetSpellInfo(id)), duration = d, expires = d and (GetTime() + d) or nil, count = old and old.count or 0 }
	elseif sub == "SPELL_AURA_APPLIED_DOSE" or sub == "SPELL_AURA_REMOVED_DOSE" then
		local a = auras[dstGUID] and auras[dstGUID][id]
		if a then a.count = amount or a.count end
	elseif sub == "SPELL_AURA_REMOVED" then
		local set = auras[dstGUID]
		if set then
			set[id] = nil
			if not next(set) then auras[dstGUID] = nil end
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- one plate
-- ------------------------------------------------------------------------------------------------
local function SetFont(fs, size, font)
	if font == NAME_FONT then size = size * 0.82 end
	local ok = pcall(fs.SetFont, fs, font or FONT, size, "OUTLINE")
	if (not ok or not fs:GetFont()) and font then ok = pcall(fs.SetFont, fs, FONT, size, "OUTLINE") end
	if not ok or not fs:GetFont() then fs:SetFont([[Fonts\FRIZQT__.TTF]], size, "OUTLINE") end
end

-- the game's colours for a plate, in the darker tones of the Diablo bars
local function Tone(r, g, b)
	if r > 0.9 and g < 0.2 and b < 0.2 then return 0.78, 0.08, 0.06 end          -- hostile
	if r > 0.9 and g > 0.9 and b < 0.2 then return 0.85, 0.62, 0.10 end          -- neutral
	if r < 0.2 and g > 0.9 and b < 0.2 then return 0.20, 0.58, 0.14 end          -- friendly creature
	if r < 0.2 and g < 0.2 and b > 0.9 then return 0.22, 0.36, 0.85 end          -- friendly player
	return r * 0.9, g * 0.9, b * 0.9                                             -- class colours, tapped grey
end

-- Is this your target's plate? It is the only one the game leaves at full strength while you have a target. What the game
-- wanted is noted each frame, before a plate that needs you is made as strong (see "wake").
local function IsTarget(p)
	if p.fake then return p.fake.target or false end         -- (a made-up one: see "the test")
	if not UnitExists("target") or (p.faded or p.plate:GetAlpha() or 1) <= 0.99 then return false end
	return not p.wake or p.o.name:GetText() == UnitName("target")
end

-- Which creature a plate stands for is known only for your target and for what the mouse is on. Creatures often share
-- a name, and for a moment after you take a target the plates beside it are still at full strength as well: so a plate
-- is taken for the target only when it is the only one that could be, and not in the first moment. And a creature
-- has one plate: when a plate is found to be it, no other plate keeps it (and its debuffs).
local targetPlate, targetAt = nil, 0
local function Claim(p, guid)
	if not guid then return end
	for _, other in pairs(plates) do
		if other ~= p and other.guid == guid and not other.fake then other.guid = nil end
	end
	p.guid = guid
end
local function OnlyTarget(p)
	if GetTime() - targetAt < 0.25 then return false end
	for f, other in pairs(plates) do
		if other ~= p and not other.fake and f:IsShown() and IsTarget(other) then return false end
	end
	return true
end

-- Threat. Which way round the colours go: as a tank, or as anyone else.
local FURY, FROST = GetSpellInfo(25780), GetSpellInfo(48263)
local playerClass = select(2, UnitClass("player"))
local roleAt, roleNow = -9, nil
local function Detect()
	-- looked at once a second
	local now = GetTime()
	if now - roleAt > 1 then
		roleAt = now
		local tank = false
		if playerClass == "PALADIN" then tank = FURY ~= nil and UnitBuff("player", FURY) ~= nil
		elseif playerClass == "DEATHKNIGHT" then tank = FROST ~= nil and UnitBuff("player", FROST) ~= nil
		elseif playerClass == "WARRIOR" then tank = GetShapeshiftForm and GetShapeshiftForm() == 2
		elseif playerClass == "DRUID" then tank = GetShapeshiftForm and GetShapeshiftForm() == 1 end
		roleNow = tank and "tank" or "dps"
	end
	return roleNow
end
local function Role()
	local set = Cfg().role
	if set == "tank" or set == "dps" then return set end
	return Detect()
end
local function ThreatMode()
	local mode = Cfg().threat
	if mode == "off" or not mode then return nil end
	if mode == "auto" then return Role() end
	return mode
end
-- whether you have aggro, as a colour: red it is on you, yellow you are losing it, green it is not on you.
-- status: 3 on you, 2 on you but slipping, 1 not on you but close, 0 not on you
local HAVE, LOSING, LOST = { 0.95, 0.10, 0.08 }, { 1, 0.82, 0.08 }, { 0.20, 0.62, 0.16 }
local function AggroColor(status) return status == 3 and HAVE or status == 2 and LOSING or LOST end
-- the same for the glow of the target frame; nothing when another way of colouring is chosen
function SB.AggroGlow(status)
	if not on or Cfg().threat ~= "aggro" then return end
	local col = AggroColor(status)
	return col[1], col[2], col[3]
end
local THREAT_COLOR = { good = { 0.20, 0.62, 0.16 }, warn = { 0.95, 0.55, 0.08 }, bad = { 0.95, 0.10, 0.08 } }

local function TimeText(t)
	if t >= 60 then return floor(t / 60 + 0.5) .. "m" end
	if t >= 10 then return floor(t + 0.5) end
	return string.format("%.1f", t)
end

local function Size(p)
	local c = Cfg()
	local k = (c.w or WIDE) / 346
	p.k = k
	p:SetWidth(346 * k) p:SetHeight(24 * k)
	p.hp:SetWidth(305 * k) p.hp:SetHeight(15 * k)
	for _, t in ipairs({ p.back, p.border, p.high, p.glow }) do
		t:SetWidth(512 * k) t:SetHeight(128 * k)
	end
	-- what stands beside, over and under the bar keeps clear of its ornaments at any size
	local side = max(8, floor(27.7 * k + 0.5)) + 6 + (c.sideGap or 0)
	p.level:SetPoint("LEFT", p.hp, "RIGHT", side, 0)
	p.threatText:SetPoint("RIGHT", p.hp, "LEFT", -side, 0)
	p.up = max(4, floor(13.8 * k + 0.5))
	p.cast:SetPoint("TOP", p.hp, "BOTTOM", 0, -p.up)
	-- (all the texts go by the text size of the settings alone, not by the size of the plate)
	local nameSize = 10
	local ts = c.textSize or TEXT
	local function At(size) return max(7, floor(max(8, size) * ts + 0.5)) end
	SetFont(p.name, At(nameSize + 1), NAME_FONT)
	-- the letters of this font stand in the middle of a tall line: the name and the guild under it are moved together
	-- by most of the empty part between them (and placed again: Refresh does that when what it wrote is not known)
	p.near = floor(At(nameSize + 1) * 0.22 + At(nameSize - 2) * 0.31 + 0.5) - 1
	p.wrote = nil
	SetFont(p.info, At(nameSize - 2))
	SetFont(p.guild, At(nameSize - 2), NAME_FONT)
	SetFont(p.level, At(nameSize - 1))
	SetFont(p.threatText, At(nameSize - 1))
	p.cast:SetWidth(240 * k) p.cast:SetHeight(max(4, 12 * k))
	p.castIcon:SetWidth(max(10, 30 * k)) p.castIcon:SetHeight(max(10, 30 * k))
	SetFont(p.castName, At(nameSize - 3))
	local is = c.iconSize or 20
	for i, ic in ipairs(p.icons) do
		ic:SetWidth(is) ic:SetHeight(is)
		SetFont(ic.time, max(8, floor(is * 0.5)))
		SetFont(ic.count, max(8, floor(is * 0.45)))
	end
end

local function MakeIcon(p)
	local ic = CreateFrame("Frame", nil, p)
	ic.edge = ic:CreateTexture(nil, "BACKGROUND")
	ic.edge:SetTexture(WHITE)
	ic.edge:SetAllPoints()
	ic.edge:SetVertexColor(0, 0, 0, 1)
	ic.tex = ic:CreateTexture(nil, "ARTWORK")
	ic.tex:SetPoint("TOPLEFT", 1, -1)
	ic.tex:SetPoint("BOTTOMRIGHT", -1, 1)
	ic.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	ic.time = ic:CreateFontString(nil, "OVERLAY")
	ic.time:SetPoint("CENTER", 0, 0)
	ic.count = ic:CreateFontString(nil, "OVERLAY")
	ic.count:SetPoint("BOTTOMRIGHT", 2, -2)
	ic:Hide()
	return ic
end

local sorted = {}
local function ShowAuras(p, now)
	local c = Cfg()
	local guid = p.guid or (p.text and players[p.text])
	local set = c.auras and guid and auras[guid]
	local n = 0
	if set then
		for k in pairs(sorted) do sorted[k] = nil end
		for id, a in pairs(set) do
			if a.expires and a.expires < now - 0.5 then set[id] = nil else sorted[#sorted + 1] = a end
		end
		table.sort(sorted, function(x, y) return (x.expires or 1e12) < (y.expires or 1e12) end)
		local most = min(c.icons or 5, #p.icons)
		local is = c.iconSize or 20
		local shown = min(#sorted, most)
		for i = 1, shown do
			local a, ic = sorted[i], p.icons[i]
			ic.tex:SetTexture(a.icon)
			if a.expires then
				local left = a.expires - now
				ic.time:SetText(left > 0 and TimeText(left) or "")
				if left < 3 then ic.time:SetTextColor(1, 0.3, 0.25) else ic.time:SetTextColor(1, 0.95, 0.6) end
			else
				ic.time:SetText("")
			end
			ic.count:SetText((a.count or 0) > 1 and a.count or "")
			ic:ClearAllPoints()
			ic:SetPoint("BOTTOM", p.name, "TOP", (i - (shown + 1) / 2) * (is + 2), 3)
			ic:Show()
		end
		n = shown
	end
	for i = n + 1, #p.icons do p.icons[i]:Hide() end
end

local function Refresh(p)
	local o = p.o
	local c = Cfg()
	-- life
	local lo, hi = o.hb:GetMinMaxValues()
	local v = o.hb:GetValue()
	p.hp:SetMinMaxValues(lo or 0, hi or 1)
	p.hp:SetValue(v or 0)
	ShaggyBars.SetSpark(p.hp, (v or 0) - (lo or 0), (hi or 1) - (lo or 0))
	local r, g, b = o.hb:GetStatusBarColor()
	r, g, b = r or 1, g or 0, b or 0
	local r0, g0, b0 = r, g, b
	-- an enemy creature (red, or yellow once it fights) that is in the fight: the game writes its name in red then
	local foe = (r > 0.9 and b < 0.2) and (g < 0.2 or g > 0.9)
	local nr, ng = o.name:GetTextColor()
	local fighting = foe and (nr or 0) > 0.5 and (ng or 1) < 0.5
	r, g, b = Tone(r, g, b)
	local mode = fighting and ThreatMode() or nil
	local grow, aggro = 1, nil
	-- the game's aggro glow: none; yellow, you are catching up; orange, it is on you but slipping; red, on you
	local status = 0
	if fighting and o.threat:IsShown() then
		local _, tg = o.threat:GetVertexColor()
		tg = tg or 0
		status = tg < 0.3 and 3 or (tg < 0.8 and 2 or 1)
	end
	-- it needs you: as a tank what is not on you, as anyone else what is (whatever the colours are set to)
	p.wake = fighting and c.wake ~= false and ((Role() == "tank") == (status <= 1)) or false
	if mode then
		local kind
		if mode == "tank" then kind = status == 3 and "good" or (status == 2 and "warn" or "bad")
		else kind = status == 0 and "good" or (status == 1 and "warn" or "bad") end
		local col = THREAT_COLOR[kind]
		if mode == "aggro" then
			aggro = AggroColor(status)
			col = aggro
			-- bigger is what needs you: as a tank what is not on you, as anyone else what is
			if Role() == "tank" then kind = status <= 1 and "bad" or nil else kind = status >= 2 and "bad" or nil end
		end
		r, g, b = col[1], col[2], col[3]
		if kind == "bad" and c.threatBig then grow = 1.25 end
	end
	p.hp:SetStatusBarColor(r, g, b)
	if c.percent and hi and hi > 0 and v then p.info:SetText(floor(v / hi * 100 + 0.5) .. "%") else p.info:SetText("") end
	-- who: the name above the frame, in the Diablo font. The game's own name and level must not show beside it:
	-- the game brings them back by itself now and then, so they are put away again every time.
	if o.name:IsShown() then o.name:Hide() end
	if o.level:IsShown() then o.level:Hide() end
	o.name:SetAlpha(0) o.level:SetAlpha(0)
	local text = o.name:GetText()
	if text ~= p.text then p.text = text p.guid = nil p.wrote = nil end
	local i = text and info[text]
	local flag = (c.away and i and ((i.afk and "|cffb0b0b0<Away>|r ") or (i.dnd and "|cffb0b0b0<Busy>|r "))) or ""
	-- (what was learned this session, else what was kept from an earlier one)
	local gname = nil
	if c.guild and text then
		if i and i.known then gname = i.guild else gname = i and i.guild or Saved()[text] end
		-- a player (not one of the creature colours) nothing is known of yet: the server is asked
		if c.who and not foe and not (i and i.known) and not (r0 < 0.2 and g0 > 0.9 and b0 < 0.2) then WhoWant(text) end
	end
	local guild = gname and ("<" .. gname .. ">") or ""
	-- Name only: a friend (the game's green or blue) who is unhurt and is not your target is drawn as a name with
	-- the guild under it and no bar, like the game's own floating names, in the Diablo font.
	local friend = (r0 < 0.2 and b0 < 0.2 and g0 > 0.9) or (r0 < 0.2 and g0 < 0.2 and b0 > 0.9)
	-- (and the game's yellow, a creature that is neither friend nor foe, as long as it is not fighting you:
	-- most of a city's shopkeepers are that)
	if not friend and (r0 > 0.9 and g0 > 0.9 and b0 < 0.2) and not fighting then friend = true end
	local isTarget = IsTarget(p)
	local bare = (c.namesOnly and friend and not isTarget and not (hi and v and v < hi)) and true or false
	local wrote = flag .. (text or "") .. "\n" .. guild .. (bare and "\n1" or "")
	if wrote ~= p.wrote then
		p.wrote = wrote
		p.name:SetText(flag .. (text or ""))
		p.guild:SetText(guild)
		p.name:ClearAllPoints()
		p.guild:ClearAllPoints()
		if bare then
			p.name:SetPoint("CENTER", p.hp, "CENTER", 0, guild ~= "" and 6 or 0)
			p.guild:SetPoint("TOP", p.name, "BOTTOM", 0, p.near - 1)
		else
			-- the name stands on the guild's line when there is one
			p.guild:SetPoint("BOTTOM", p.hp, "TOP", 0, p.up)
			if guild ~= "" then p.name:SetPoint("BOTTOM", p.guild, "TOP", 0, 1 - p.near) else p.name:SetPoint("BOTTOM", p.hp, "TOP", 0, p.up + 1) end
		end
	end
	if bare then p.info:SetText("") end
	if bare ~= p.bare then
		p.bare = bare
		if bare then p.hp:Hide() p.back:Hide() p.border:Hide() else p.hp:Show() p.back:Show() p.border:Show() end
	end
	if c.level and not bare then
		local boss = o.boss:IsShown()
		local lvl = boss and "??" or ((o.level:GetText() or "") .. (o.elite:IsShown() and "+" or ""))
		p.level:SetText(lvl)
		if boss then
			p.level:SetTextColor(1, 0.2, 0.15, 1)
		else
			-- (the game's colour for that level, but never its see-through: its own level text is kept unseen)
			local lr, lg, lb = o.level:GetTextColor()
			p.level:SetTextColor(lr or 1, lg or 0.82, lb or 0, 1)
		end
	else
		p.level:SetText("")
	end
	-- your target (the only plate at full strength while you have one), and what the mouse is on
	local target = isTarget
	local over = o.highlight:IsShown()
	if target and not p.fake and text == UnitName("target") then
		local guid = UnitGUID("target")
		if (targetPlate ~= p or p.guid ~= guid) and OnlyTarget(p) then Claim(p, guid) targetPlate = p end
	elseif over and UnitExists("mouseover") and text == UnitName("mouseover") then
		local guid = UnitGUID("mouseover")
		if p.guid ~= guid then Claim(p, guid) end
	end
	if p.fake then p.guid = p.fake.guid end
	if (target or over) and not bare then p.high:Show() else p.high:Hide() end
	local scale = min(1.3, ((target and c.big) and 1.15 or 1) * grow)
	-- your threat on your target, as the game counts it
	local pct = (c.threatPct and target and fighting and UnitDetailedThreatSituation) and select(3, UnitDetailedThreatSituation("player", "target")) or nil
	if p.fake then pct = c.threatPct and p.fake.pct or nil end
	if pct then
		p.threatText:SetText(floor(pct + 0.5) .. "%")
		if pct >= 100 then p.threatText:SetTextColor(1, 0.25, 0.2) elseif pct >= 80 then p.threatText:SetTextColor(1, 0.65, 0.15) else p.threatText:SetTextColor(0.75, 0.75, 0.75) end
	else
		p.threatText:SetText("")
	end
	if p.scaleNow ~= scale then p.scaleNow = scale p:SetScale(scale) end
	-- threat: the game's own glow says so, and in what colour
	if o.threat:IsShown() and not bare then
		if aggro then p.glow:SetVertexColor(aggro[1], aggro[2], aggro[3]) else p.glow:SetVertexColor(o.threat:GetVertexColor()) end
		p.glow:Show()
	else
		p.glow:Hide()
	end
	-- casting
	if c.cast and o.cb:IsShown() and not bare then
		local clo, chi = o.cb:GetMinMaxValues()
		p.cast:SetMinMaxValues(clo or 0, chi or 1)
		p.cast:SetValue(o.cb:GetValue() or 0)
		if o.shield:IsShown() then p.cast:SetStatusBarColor(0.55, 0.55, 0.6) else p.cast:SetStatusBarColor(0.95, 0.72, 0.15) end
		p.castIcon:SetTexture(o.spell:GetTexture())
		local spell = target and (UnitCastingInfo("target") or UnitChannelInfo("target")) or nil
		p.castName:SetText(p.fake and p.fake.cast or spell or "")
		p.cast:Show()
	else
		p.cast:Hide()
	end
	ShowAuras(p, GetTime())
end

-- the game's own art: out of sight (still there to be read), and put back when the plates are switched off
local function HideOwn(p)
	local o = p.o
	-- (unseen as well: with nothing of its picture left, the game's spell icon would still be a dark square while a
	-- spell is cast)
	for _, t in ipairs({ o.threat, o.border, o.castBorder, o.shield, o.spell, o.highlight, o.boss, o.elite }) do t:SetTexCoord(0, 0, 0, 0) t:SetAlpha(0) end
	o.name:SetAlpha(0) o.level:SetAlpha(0)
	o.name:Hide() o.level:Hide()
	o.hb:SetAlpha(0) o.cb:SetAlpha(0)
	-- (the bars' own art too: a bar made unseen can still leave its texture showing)
	for _, sb in ipairs({ o.hb, o.cb }) do
		local t = sb.GetStatusBarTexture and sb:GetStatusBarTexture()
		if t and t.SetAlpha then t:SetAlpha(0) end
	end
	o.raid:ClearAllPoints()
	o.raid:SetPoint("BOTTOMRIGHT", p.hp, "TOPLEFT", -6, 2)
end
local function ShowOwn(p)
	local o = p.o
	for t, tc in pairs(p.coords) do t:SetTexCoord(unpack(tc)) t:SetAlpha(1) end
	o.name:SetAlpha(1) o.level:SetAlpha(1)
	o.name:Show() o.level:Show()
	o.hb:SetAlpha(1) o.cb:SetAlpha(1)
	for _, sb in ipairs({ o.hb, o.cb }) do
		local t = sb.GetStatusBarTexture and sb:GetStatusBarTexture()
		if t and t.SetAlpha then t:SetAlpha(1) end
	end
	o.raid:ClearAllPoints()
	if p.raidPoint then o.raid:SetPoint(unpack(p.raidPoint)) end
end

-- given: the parts of a made-up plate
local function Make(f, given)
	local o = given or {}
	if not given then
	o.hb, o.cb = f:GetChildren()
	o.threat, o.border, o.castBorder, o.shield, o.spell, o.highlight, o.name, o.level, o.boss, o.raid, o.elite = f:GetRegions()
	end
	if not (o.hb and o.cb and o.elite and o.name.GetText and o.hb.GetStatusBarColor) then return nil end
	local p = CreateFrame("Frame", nil, f)
	p.plate, p.o = f, o
	p.coords = {}
	for _, t in ipairs({ o.threat, o.border, o.castBorder, o.shield, o.spell, o.highlight, o.boss, o.elite }) do p.coords[t] = { t:GetTexCoord() } end
	if o.raid:GetPoint() then p.raidPoint = { o.raid:GetPoint() } end
	p:SetPoint("CENTER", f, "CENTER", 0, 0)
	p:SetFrameLevel(f:GetFrameLevel() + 1)
	p.back = p:CreateTexture(nil, "BACKGROUND")
	p.back:SetTexture(TARGET .. "Backdrop")
	p.hp = CreateFrame("StatusBar", nil, p)
	p.hp:SetStatusBarTexture(BAR)
	ShaggyBars.AddSpark(p.hp)
	p.hp:SetPoint("CENTER", 0, 0)
	p.hp:SetFrameLevel(p:GetFrameLevel() + 1)
	local over = CreateFrame("Frame", nil, p)
	over:SetAllPoints()
	over:SetFrameLevel(p:GetFrameLevel() + 2)
	p.glow = over:CreateTexture(nil, "BACKGROUND")
	p.glow:SetTexture(TARGET .. "Glow")
	p.border = over:CreateTexture(nil, "BORDER")
	p.border:SetTexture(TARGET .. "Border")
	p.high = over:CreateTexture(nil, "ARTWORK")
	p.high:SetTexture(TARGET .. "BorderHighlight")
	for _, t in ipairs({ p.back, p.border, p.high, p.glow }) do t:SetPoint("CENTER", p.hp, "CENTER", 0, 0) end
	p.glow:Hide() p.high:Hide()
	p.name = over:CreateFontString(nil, "OVERLAY")
	p.name:SetPoint("BOTTOM", p.hp, "TOP", 0, 7)
	p.name:SetTextColor(1, 0.82, 0)
	p.guild = over:CreateFontString(nil, "OVERLAY")
	p.guild:SetPoint("BOTTOM", p.hp, "TOP", 0, 6)
	p.guild:SetTextColor(0.80, 0.74, 0.58)
	p.info = over:CreateFontString(nil, "OVERLAY")
	p.info:SetPoint("CENTER", p.hp, "CENTER", 0, 0)
	p.level = over:CreateFontString(nil, "OVERLAY")
	p.level:SetPoint("LEFT", p.hp, "RIGHT", 12, 0)
	p.threatText = over:CreateFontString(nil, "OVERLAY")
	p.threatText:SetPoint("RIGHT", p.hp, "LEFT", -12, 0)
	p.cast = CreateFrame("StatusBar", nil, p)
	p.cast:SetStatusBarTexture(BAR)
	p.cast:SetPoint("TOP", p.hp, "BOTTOM", 0, -6)
	p.cast.back = p.cast:CreateTexture(nil, "BACKGROUND")
	p.cast.back:SetTexture(WHITE)
	p.cast.back:SetPoint("TOPLEFT", -1, 1)
	p.cast.back:SetPoint("BOTTOMRIGHT", 1, -1)
	p.cast.back:SetVertexColor(0, 0, 0, 0.85)
	p.castIcon = p.cast:CreateTexture(nil, "ARTWORK")
	p.castIcon:SetPoint("RIGHT", p.cast, "LEFT", -3, 0)
	p.castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	p.castName = p.cast:CreateFontString(nil, "OVERLAY")
	p.castName:SetPoint("TOP", p.cast, "BOTTOM", 0, -1)
	p.cast:Hide()
	p.icons = {}
	for i = 1, 8 do p.icons[i] = MakeIcon(p) end
	Size(p)
	-- looked at ten times a second while it is on screen (and at once when it comes on, or its life changes)
	p.wait = 0
	p:SetScript("OnUpdate", function(self, e)
		-- the game's own name and level: put away the moment the game brings them back (looked at every frame,
		-- so they never flash up behind ours)
		if on then
			local n, l = self.o.name, self.o.level
			if n:IsShown() then n:Hide() end
			if l:IsShown() then l:Hide() end
			-- the game fades the plates anew on every frame, so this has to be done as often
			if self.fake then f:SetAlpha(self.fake.target and 1 or 0.5) end
			self.faded = f:GetAlpha()
			if self.wake and (self.faded or 1) < 1 then f:SetAlpha(1) end
		end
		self.wait = self.wait + e
		if self.wait < 0.1 then return end
		self.wait = 0
		if on then Refresh(self) end
	end)
	f:HookScript("OnShow", function()
		p.text, p.guid, p.wrote, p.faded, p.wake = nil, nil, nil, nil, nil
		if on then HideOwn(p) Refresh(p) end
	end)
	f:HookScript("OnHide", function() p.guid = nil if targetPlate == p then targetPlate = nil end end)
	o.hb:HookScript("OnValueChanged", function() if on then Refresh(p) end end)
	-- the cast bar: it moves with the game's own, in every frame, and is there (and gone) the moment that one is
	o.cb:HookScript("OnValueChanged", function(_, v) if on and p.cast:IsShown() then p.cast:SetValue(v) end end)
	o.cb:HookScript("OnShow", function() if on then Refresh(p) end end)
	o.cb:HookScript("OnHide", function() if on then p.cast:Hide() end end)
	plates[f] = p
	return p
end

local function IsPlate(f)
	if f.GetName and f:GetName() then return false end
	local _, r = f:GetRegions()
	return r and r.GetTexture and r:GetTexture() == PLATE_ART
end

-- New nameplates: the game makes them as children of the world, a few at a time. Looked for whenever their number
-- changes, and all of them once a second besides (a plate can be made before its art is on it, and would be
-- passed over for good if it were looked at only once).
local seen, since = 0, 0
local finder = CreateFrame("Frame")
finder:Hide()
finder:SetScript("OnUpdate", function(self, e)
	since = since + e
	if on then WhoStep(GetTime()) end
	local n = WorldFrame:GetNumChildren()
	if n == seen and since < 1 then return end
	since, seen = 0, n
	local kids = { WorldFrame:GetChildren() }
	for i = 1, n do
		local f = kids[i]
		if f and not plates[f] and IsPlate(f) then
			local p = Make(f)
			if p then
				if on then HideOwn(p) p:Show() Refresh(p) else p:Hide() end
			end
		end
	end
end)

-- ------------------------------------------------------------------------------------------------
-- the test: four made-up enemies beside the settings window. Each is built from the same parts as one of the game's plates,
-- so what is seen is what the real ones look like, whatever is changed meanwhile.
-- ------------------------------------------------------------------------------------------------
local WOLF, BOAR, MAGE, GOLEM = "Test Wolf", "Test Boar", "Test Mage", "Test Golem"
local FAKES = {
	{ name = WOLF, level = "80", life = 0.84, target = true, threat = 3, pct = 100, title = "Your target",
		debuffs = { { [[Interface\Icons\Spell_Holy_HealingAura]], 20 }, { [[Interface\Icons\Ability_Warrior_Sunder]], 30, 5 }, { [[Interface\Icons\Spell_Holy_InnerFire]], 8 } } },
	{ name = BOAR, level = "80", life = 0.55, threat = 3, turns = true, title = "On you, then not" },
	{ name = MAGE, level = "81", life = 1, elite = true, threat = 2, cast = "Fireball", title = "Slipping, casting" },
	{ name = GOLEM, boss = true, life = 1, calm = true, title = "Not in the fight" },
}
local tests, testing
local function MakeFake(i, d)
	-- (it has a name of its own, so that it is not taken for one of the game's when those are looked for)
	local f = CreateFrame("Frame", "ShaggyBarsTestPlate" .. i, WorldFrame)
	f:Hide()
	f:SetWidth(128) f:SetHeight(32)
	local o = {}
	for _, k in ipairs({ "hb", "cb" }) do
		o[k] = CreateFrame("StatusBar", nil, f)
		o[k]:SetWidth(100) o[k]:SetHeight(8)
		o[k]:SetPoint("CENTER")
		o[k]:SetStatusBarTexture(BAR)
		o[k]:SetMinMaxValues(0, k == "hb" and 1000 or 3)
	end
	o.hb:SetStatusBarColor(1, 0, 0)
	o.hb:SetValue(1000 * d.life)
	for _, k in ipairs({ "threat", "border", "castBorder", "shield", "spell", "highlight", "boss", "raid", "elite" }) do o[k] = f:CreateTexture(nil, "ARTWORK") end
	o.spell:SetTexture([[Interface\Icons\Spell_Fire_FlameBolt]])
	for _, k in ipairs({ "shield", "highlight", "raid" }) do o[k]:Hide() end
	if not d.boss then o.boss:Hide() end
	if not d.elite then o.elite:Hide() end
	if not d.cast then o.cb:Hide() end
	o.name, o.level = f:CreateFontString(nil, "ARTWORK", "GameFontNormal"), f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	o.name:SetText(d.name) o.level:SetText(d.level or "")
	-- (the game writes the name in red once it is in the fight)
	if d.calm then o.name:SetTextColor(1, 1, 1) else o.name:SetTextColor(1, 0, 0) end
	o.level:SetTextColor(1, 0.82, 0)
	local p = Make(f, o)
	p.fake = { target = d.target, pct = d.pct, cast = d.cast, guid = "ShaggyBarsTest" .. i }
	return f
end
local function FakeThreat(o, status)
	if status == 0 then o.threat:Hide() return end
	o.threat:SetVertexColor(1, status == 3 and 0 or status == 2 and 0.6 or 1, status == 1 and 0.47 or 0)
	o.threat:Show()
end
local function EndTest()
	testing = nil
	for _, f in ipairs(tests or {}) do f:Hide() auras[plates[f].fake.guid] = nil end
	for _, d in ipairs(FAKES) do info[d.name] = nil end
end
local player = CreateFrame("Frame")
player:SetScript("OnUpdate", function(self)
	if not testing then return end
	if not on then EndTest() return end
	local now = GetTime()
	for i, d in ipairs(FAKES) do
		local p = plates[tests[i]]
		if d.turns then
			local have = floor((now - testing) / 4) % 2 == 0
			if have ~= p.fake.have then p.fake.have = have FakeThreat(p.o, have and 3 or 0) end
		end
		if d.cast then p.o.cb:SetValue((now - testing) % 3) end
		-- the debuffs start again when they have run out
		if d.debuffs then
			local set = auras[p.fake.guid]
			if not set then set = {} auras[p.fake.guid] = set end
			for k, b in ipairs(d.debuffs) do
				if not set[k] or set[k].expires <= now then set[k] = { icon = b[1], duration = b[2], expires = now + b[2], count = b[3] or 0 } end
			end
		end
	end
end)
function SB.PlatesTest()
	if testing then EndTest() return end
	if not on then SB.Print("nameplates: these are switched off, so there is nothing to test.") return end
	local win = rawget(_G, "ShaggyBarsOptions")
	if not tests then
		tests = {}
		for i, d in ipairs(FAKES) do tests[i] = MakeFake(i, d) end
		if win then win:HookScript("OnHide", function() if testing then EndTest() end end) end
	end
	-- beside the window, where there is room
	local size = win and win:GetEffectiveScale() / tests[1]:GetEffectiveScale() or 1
	local right = not win or (win:GetRight() or 0) * size + 300 < WorldFrame:GetWidth()
	for i, f in ipairs(tests) do
		local d, y = FAKES[i], (2.5 - i) * 105
		f:ClearAllPoints()
		if not win then f:SetPoint("CENTER", WorldFrame, "CENTER", 0, y)
		elseif right then f:SetPoint("CENTER", win, "RIGHT", 170, y)
		else f:SetPoint("CENTER", win, "LEFT", -170, y) end
		info[d.name] = { known = true, guild = d.title }
		plates[f].fake.have = nil
		FakeThreat(plates[f].o, d.calm and 0 or d.threat)
		f:Show()
	end
	testing = GetTime()
end
function SB.PlatesTesting() return testing and true or false end

-- ------------------------------------------------------------------------------------------------
-- on and off, and the settings
-- ------------------------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(self, event, a1, ...)
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then Log(a1, ...)
	elseif event == "PLAYER_TARGET_CHANGED" then targetPlate, targetAt = nil, GetTime() Look("target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then Look("mouseover")
	elseif event == "PLAYER_FOCUS_CHANGED" then Look("focus")
	elseif event == "UNIT_AURA" then if a1 == "target" or a1 == "focus" then Look(a1) end
	elseif event == "PLAYER_FLAGS_CHANGED" then if a1 then Note(a1) end
	elseif event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then NoteGroup()
	elseif event == "GUILD_ROSTER_UPDATE" then NoteGuild()
	elseif event == "WHO_LIST_UPDATE" then WhoAnswer()
	elseif event == "PLAYER_ENTERING_WORLD" then
		me = UnitGUID("player")
		-- a new place: nothing kept from the last one
		for k in pairs(auras) do auras[k] = nil end
		NoteGroup()
		NoteGuild()
		if GuildRoster and IsInGuild and IsInGuild() then GuildRoster() end
	end
end)

local function Switch(want)
	me = UnitGUID("player")
	if want and (rawget(_G, "TidyPlates") or rawget(_G, "TidyPlatesThreat")) then want = false end
	on = want
	for _, e in ipairs({ "COMBAT_LOG_EVENT_UNFILTERED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_FOCUS_CHANGED", "UNIT_AURA", "PLAYER_ENTERING_WORLD",
		"PLAYER_FLAGS_CHANGED", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "GUILD_ROSTER_UPDATE", "WHO_LIST_UPDATE" }) do
		if want then ev:RegisterEvent(e) else ev:UnregisterEvent(e) end
	end
	if want then finder:Show() end      -- (left running once started: plates made later must still be found)
	-- (once: "by itself" was how it came before this way of colouring was made)
	if want and not Cfg().threatNew then
		Cfg().threatNew = true
		if Cfg().threat == "auto" then Cfg().threat = "aggro" end
	end
	-- (what 100% is was changed: the text a fifth smaller, and the plates a tenth bigger for a while (sized = true). The
	-- sizes that were set go along)
	if want and Cfg().sized ~= 4 then
		local c = Cfg()
		if c.sized == true then c.w = c.w and floor(c.w / 1.1 + 0.5)
		elseif not c.sized and c.textSize and c.textSize ~= TEXT then c.textSize = c.textSize * 0.8 end
		-- (0 for the numbers at the sides is 3 further out than it was: a distance that was set stays where it is)
		local gap = c.sideGap or 0
		if c.sized == 3 or gap ~= 0 then c.sideGap = max(-10, gap - 3) end
		c.sized = 4
	end
	-- (the role was part of the colours before)
	local was = Cfg().threat
	if want and (was == "tank" or was == "dps") then Cfg().threat, Cfg().role = "auto", was end
	if want then SB.PlatesThreatCheck() end
	if not want then WhoRestore() end
	-- the floating names follow the tick while the plates are on, and come back when they are off
	SB.PlatesHideNames(want and Cfg().hideNames)
	for f, p in pairs(plates) do
		if want then
			Size(p)
			HideOwn(p)
			p:Show()
			if f:IsShown() then Refresh(p) end
		else
			p:Hide()
			ShowOwn(p)
		end
	end
end

-- Threat goes by the game's aggro glow on a nameplate, and the game only draws that with its aggro warning on
-- (Interface options, Display). With threat colours wanted and that warning off, it is switched on, and said so.
function SB.PlatesThreatCheck()
	if not bar or (Cfg().threat == "off" and Cfg().wake == false) or not GetCVar or not SetCVar then return end
	if GetCVar("threatWarning") == "0" then
		SetCVar("threatWarning", "3")
		SB.Print("nameplates: the game's aggro warning was off, and threat on the plates needs it, so it is now on (Interface, Display, Display Aggro Warning).")
	end
end

function SB.BuildPlates()
	-- whenever the game's tooltip shows a unit, its guild or title is noted: the tooltip is complete by then, so
	-- it is on the plate the moment your mouse is on them
	if GameTooltip and GameTooltip.HookScript then
		GameTooltip:HookScript("OnTooltipSetUnit", function(self)
			if not on then return end
			local _, unit = self:GetUnit()
			if unit then Note(unit, self) end
		end)
	end
	bar = CreateFrame("Frame", "ShaggyBarsPlates", UIParent)
	bar:SetWidth(1) bar:SetHeight(1)
	SB.Register(bar, "plates", "Nameplates")
	-- The names the game itself draws over heads (where there is no nameplate) cannot be touched, with one
	-- exception: the font they are drawn in. The game reads it from UNIT_NAME_FONT once, as it starts, so it is
	-- set here, while the addons load; a change to the tick shows the next time the game is started.
	if bar.cfg.enabled ~= false and bar.cfg.nameFont then UNIT_NAME_FONT = FLOAT_FONT end
	bar.canDisable = true
	bar.NoMover = function() return true end       -- nothing to move: the game puts nameplates over heads
	bar.Enable = function() Switch(true) end
	bar.Disable = function() Switch(false) end
	bar.ExtraOptions = function(self, w)
		local c = self.cfg
		local function Again() for _, p in pairs(plates) do Size(p) if on and p.plate:IsShown() then HideOwn(p) Refresh(p) end end end
		local function Percent(v) return floor(v * 100 + 0.5) .. "%" end
		w.Slider("Nameplate size", 0.5, 2.5, 0.05, function() return (c.w or WIDE) / WIDE end, function(v) c.w = floor(v * WIDE + 0.5) Again() end, Percent)
		w.Slider("Nameplate text size", 0.5, 2.5, 0.05, function() return (c.textSize or TEXT) / TEXT end, function(v) c.textSize = v * TEXT Again() end, Percent)
		w.Slider("Text distance (threat % and level)", -10, 60, 1, function() return c.sideGap or 0 end, function(v) c.sideGap = v Again() end,
			function(v) return (v > 0 and "+" or "") .. v .. " px" end)
		w.Button(SB.PlatesTesting() and "End the test" or "Test enemy nameplates", function() SB.PlatesTest() w.Refresh() end, 210)
		w.Text("The game's nameplates in the Diablo look. The game decides who gets one: V is for enemies (the other faction too, even where you cannot fight them), Shift+V for friends, Ctrl+V for both. The two ticks below are the same switches.", "|cffaaaaaa")
		local function Shown(cv) return GetCVar and GetCVar(cv) == "1" end
		local function Show(cv, v)
			if InCombatLockdown() then SB.Print("not while you are fighting.") w.Refresh() return end
			pcall(SetCVar, cv, v and "1" or "0")
		end
		w.Check("Plates for enemies (V)", function() return Shown("nameplateShowEnemies") end, function(v) Show("nameplateShowEnemies", v) end)
		w.Check("Plates for friends (Shift+V)", function() return Shown("nameplateShowFriends") end, function(v) Show("nameplateShowFriends", v) end)
		w.Check("Life as a percentage on the bar", function() return c.percent end, function(v) c.percent = v Again() end)
		w.Check("Level beside the bar", function() return c.level end, function(v) c.level = v Again() end,
			"The creature's or player's level, to the right of the bar, in the game's colour for how hard it is. A + marks an elite, ?? a boss.")
		w.Check("Cast bar under the bar", function() return c.cast end, function(v) c.cast = v Again() end)
		w.Check("Your target's plate a little bigger", function() return c.big end, function(v) c.big = v Again() end)
		w.Check("Guild under the name", function() return c.guild end, function(v) c.guild = v Again() end,
			"A player's guild, or a creature's title. The game does not put it on a nameplate, so it shows once it is known: the moment your mouse is on them or you target them, and always for your group and your own guild. It is remembered, so the next time it is there at once.")
		w.Check("Ask the server for players' guilds", function() return c.who end, function(v) c.who = v end,
			"So a player's guild shows without your mouse going near them: a quiet /who for each player not yet known, one every ten seconds at most, never in a fight. Nothing shows in chat or in the Who window.")
		w.Check("The game's own floating names in the Diablo font", function() return c.nameFont end, function(v)
			c.nameFont = v
			SB.Print("floating names: the font changes the next time you log in (log out to the character screen and back).")
		end, "The names the game draws over heads where there is no nameplate. Their font is the one thing about them that can be changed (not their colour or place), and the game only reads it as you log in: log out to the character screen and back in after changing this.")
		w.Check("Hide the game's own floating names", function() return c.hideNames end, function(v) c.hideNames = v SB.PlatesHideNames(on and v) end,
			"The names the game draws over heads where there is no nameplate (further away) cannot be given the Diablo look. This switches them off, so the plates are the only names; anyone too far for a plate then has no name. Untick to bring them back as they were.")
		w.Check("Friends as a name only, no bar", function() return c.namesOnly end, function(v) c.namesOnly = v Again() end,
			"Friendly players and creatures, and creatures that are neither friend nor foe (most shopkeepers), show just their name, with the guild or title under it, in the Diablo font: like the game's floating names. The bar comes back for one who is hurt, and for your target.")
		w.Check("<Away> and <Busy> before a player's name", function() return c.away end, function(v) c.away = v Again() end,
			"Known the same way as the guild, so it can be a little out of date for someone you pointed at a while ago.")
		w.Text("Your role", "|cffffd100")
		for _, k in ipairs({
			{ "auto", "By itself", "Tank while you have Righteous Fury, Defensive Stance, bear form or Frost Presence, damage or healing otherwise." },
			{ "tank", "Tank" },
			{ "dps", "Damage or healing" } }) do
			w.Check(k[2] .. (k[1] == "auto" and " (now: " .. (Detect() == "tank" and "tank" or "damage or healing") .. ")" or ""),
				function() return (c.role or "auto") == k[1] end, function() c.role = k[1] Again() w.Refresh() end, k[3])
		end
		w.Check("Enemies that need you are not faded", function() return c.wake ~= false end, function(v) c.wake = v SB.PlatesThreatCheck() Again() end,
			"The game fades every plate but your target's. With this, as a tank a plate goes to full strength when you lose its aggro (or do not have it yet); as damage or healing, when you get it.")
		w.Text("Threat", "|cffffd100")
		w.Text("Colours the bars of the enemies you are fighting.", "|cffaaaaaa")
		for _, k in ipairs({
			{ "off", "Off (the game's colours)" },
			{ "aggro", "By aggro: red when you have it, yellow when you are losing it, green when it is not on you" },
			{ "auto", "By your role: green as it should be, red act now (a tank wants aggro, anyone else does not)" } }) do
			w.Check(k[2], function() return (c.threat or "auto") == k[1] end, function() c.threat = k[1] SB.PlatesThreatCheck() Again() w.Refresh() end)
		end
		w.Check("Plates that need you are bigger (as a tank those not on you, else those that are)", function() return c.threatBig end, function(v) c.threatBig = v Again() end)
		w.Check("Your threat on your target as a percentage, left of its plate", function() return c.threatPct end, function(v) c.threatPct = v Again() end)
		w.Text("Debuffs", "|cffffd100")
		w.Check("Your debuffs above the name, with the time left", function() return c.auras end, function(v) c.auras = v Again() end,
			"Shown once the plate is known: your target, what your mouse is on, or any player. A creature you have never targeted or pointed at shows none.")
		w.Check("Everyone's debuffs, not only yours", function() return c.allAuras end, function(v) c.allAuras = v Look("target") Look("focus") Again() end,
			"Other players' debuffs are known only for your target, your focus and what your mouse is on.")
		w.Slider("How many", 1, 8, 1, function() return c.icons or 5 end, function(v) c.icons = v Again() end)
		w.Slider("Their size", 12, 36, 1, function() return c.iconSize or 20 end, function(v) c.iconSize = v Again() end)
	end
	SB.Apply(bar)
end
