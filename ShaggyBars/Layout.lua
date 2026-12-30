--[[
	ShaggyBars: the layout a character starts with. Every bar's place, size and settings, the Diablo art, orbs,
	target bar and menu, as Shaggy has them set up. A character that has no layout of its own yet gets this one
	(after anything taken over from Bartender4); "Back to its default place" and /sbars reset go back to it.

	The places were set on a screen 1685.63 wide and 948.15 high (the game's own measure). On a screen of another
	shape, whatever was counted from the bottom left corner and sits in the middle of the screen is moved along,
	so it stays in the middle; whatever is counted from the top left corner by its distance from the top stays
	that far from the top. Bars counted from the right, the top or the middle need nothing.
]]
local SB = ShaggyBars
if not SB or SB.off then return end

local W0, H0 = 1685.63, 948.15

local BARS = {
		[1] = { buttons = 12, enabled = true, p = "TOPLEFT", padding = 4, perRow = 12, rp = "BOTTOMLEFT", scale = 1, x = 364.8, y = 46 },
		[2] = { buttons = 12, enabled = true, p = "TOPLEFT", padding = 4, perRow = 12, rp = "BOTTOMLEFT", scale = 1, x = 844.8, y = 46 },
		[3] = { buttons = 12, enabled = true, p = "TOPLEFT", padding = 4, perRow = 12, rp = "BOTTOMLEFT", scale = 1, x = 364.8, y = 86 },
		[4] = { buttons = 12, enabled = true, p = "TOPLEFT", padding = 4, perRow = 12, rp = "BOTTOMLEFT", scale = 1, x = 844.8, y = 86 },
		[5] = { buttons = 12, enabled = true, p = "TOPLEFT", padding = 2, perRow = 1, rp = "RIGHT", scale = 1, x = -37, y = 174.01 },
		[6] = { buttons = 12, enabled = true, p = "TOPLEFT", padding = 2, perRow = 1, rp = "RIGHT", scale = 1, x = -77, y = 174.01 },
		[7] = { buttons = 12, enabled = false, p = "TOPLEFT", padding = 2, perRow = 6, rp = "BOTTOMRIGHT", scale = 1, x = -227, y = 77 },
		[8] = { buttons = 12, enabled = false, p = "TOPLEFT", padding = 2, perRow = 6, rp = "BOTTOMLEFT", scale = 1, x = 2, y = 77 },
		[9] = { buttons = 9, enabled = true, p = "TOPLEFT", padding = 2, perRow = 9, rp = "BOTTOMLEFT", scale = 0.75, x = 500.15, y = 186.47 },
		[10] = { buttons = 12, enabled = false, p = "TOPLEFT", padding = 2, perRow = 12, rp = "BOTTOM", scale = 0.75, x = 203.74, y = 146.67 },
		bags = { enabled = false, p = "BOTTOMLEFT", padding = 2, perRow = 6, rp = "BOTTOMRIGHT", scale = 1, x = -316, y = 7 },
		castfocus = { enabled = true, height = 16, p = "BOTTOMLEFT", rp = "BOTTOMLEFT", scale = 1, width = 200, x = 735.78, y = 188.55 },
		castpet = { enabled = true, height = 14, p = "BOTTOMLEFT", rp = "BOTTOMLEFT", scale = 1, width = 180, x = 735.78, y = 160.41 },
		castplayer = { enabled = true, height = 22, p = "BOTTOMLEFT", rp = "BOTTOMLEFT", scale = 1, width = 260, x = 717.8, y = 125.57 },
		casttarget = { enabled = true, height = 18, p = "BOTTOMLEFT", rp = "BOTTOMLEFT", scale = 1, width = 240, x = 736.65, y = 214.01 },
		combo = { empty = true, enabled = true, gap = 10, p = "BOTTOM", rp = "BOTTOM", scale = 1, size = 26, x = 0, y = 240 },
		heal = { across = false, blocker = true, bw = 130, byGroup = true, color = "class", cure = true, enabled = true, gap = 3, gapX = 20, gapY = 3, h = 38, headers = true, hideParty = true, iconSize = 14, icons = 4, incoming = true, longBuffs = false, look = "bar", p = "TOPLEFT", party = true, perLine = 3, pets = false, power = true, raid = true, range = true, rp = "BOTTOMLEFT", scale = 1.1, solo = true, split = false, text = "none", tips = true, tipsCombat = true, w = 100, x = 12.94, y = 851.94 },
		healg1 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 20, y = -140 },
		healg2 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 205, y = -140 },
		healg3 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 390, y = -140 },
		healg4 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 575, y = -140 },
		healg5 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 20, y = -440 },
		healg6 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 205, y = -440 },
		healg7 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 390, y = -440 },
		healg8 = { enabled = true, p = "TOPLEFT", rp = "TOPLEFT", scale = 1.1, x = 575, y = -440 },
		meter = { enabled = true, fade = 1, frame = false, keepLog = true, mode = "damage", names = true, overall = false, p = "TOPLEFT", rate = true, rowH = 16, rows = 5, rp = "BOTTOMRIGHT", scale = 1, total = false, w = 172, x = -172.91, y = 189.67 },
		micro = { enabled = false, p = "TOPLEFT", rp = "BOTTOM", scale = 1, x = 186, y = 45 },
		mirror = { enabled = true, height = 16, p = "TOP", rp = "TOP", scale = 1, width = 240, x = 0, y = -120 },
		pet = { enabled = true, p = "TOPLEFT", padding = 6, perRow = 10, rp = "BOTTOMLEFT", scale = 1, x = 1052, y = 180 },
		plates = { allAuras = false, auras = true, away = true, big = true, cast = true, enabled = true, guild = true, hideNames = false, iconSize = 20, icons = 5, level = true, nameFont = true, namesOnly = false, percent = true, role = "auto", sideGap = 0, sized = 4, textSize = 1.08, threat = "aggro", threatNew = true, threatBig = true, threatPct = true, w = 150, wake = true, who = true },
		rep = { enabled = false, height = 10, p = "TOPLEFT", rp = "BOTTOMLEFT", scale = 0.75, style = "diablo", width = 1000, x = 623.73, y = 140.42 },
		stance = { enabled = true, p = "TOPLEFT", padding = 6, perRow = 10, rp = "BOTTOM", scale = 1, x = 208.75, y = 135.32 },
		swing = { enabled = true, height = 8, p = "BOTTOM", rp = "BOTTOM", scale = 1, width = 260, x = 0, y = 210 },
		unitfocus = { enabled = true, p = "TOP", percent = true, power = true, rp = "TOP", scale = 1, w = 150, x = -290, y = -44 },
		unitpet = { enabled = true, p = "BOTTOM", percent = false, power = true, rp = "BOTTOM", scale = 1, w = 130, x = -571, y = 305 },
		unittot = { enabled = false, p = "TOPLEFT", percent = true, power = false, rp = "BOTTOMLEFT", scale = 1, w = 150, x = 1057.8, y = 904.15 },
		xp = { enabled = false, height = 12, p = "TOPLEFT", rp = "BOTTOMLEFT", scale = 0.93, style = "diablo", width = 1000, x = 420.21, y = 113.24 },
	}

local MODS = {
		BlizzardArt = {
			alpha = 1,
			clickthrough = false,
			enabled = false,
			fadeout = false,
			fadeoutalpha = 0.1,
			fadeoutdelay = 0.2,
			layout = "CLASSIC",
			leftCap = "GRYPHON",
			position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "BOTTOMLEFT", scale = 1, x = 170.67, y = 0 },
			rightCap = "GRYPHON",
			visibility = {
				stance = {  },
				vehicleui = false,
			},
		},
		DiabloArt = {
			alpha = 1,
			artSize = 184,
			clickthrough = false,
			enabled = true,
			fadeout = false,
			fadeoutalpha = 0.1,
			fadeoutdelay = 0.2,
			gameMenu = true,
			gameMenuScale = 0.75,
			layout = "WIDE2",
			leftArt = "DEMON",
			position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "BOTTOMLEFT", scale = 1, x = 358.8, y = 85.07 },
			rightArt = "ANGEL",
			skull = false,
			snap = true,
			version = 3,
			visibility = {
				possess = false,
				stance = {  },
				vehicleui = false,
			},
			xp = true,
		},
		DiabloMenu = {
			alpha = 1,
			buttons = { achievements = false, bag = true, bartender = false, character = false, chat = false, guild = false, help = false, layout = false, lfg = true, lock = false, mail = false, mainmenu = false, options = false, pets = false, pvp = false, questlog = false, raid = false, sidebar1 = false, sidebar2 = false, social = false, spellbook = false, talents = false, worldmap = false },
			clickthrough = false,
			enabled = true,
			fadeout = false,
			fadeoutalpha = 0.1,
			fadeoutdelay = 0.2,
			hideBartenderMenus = true,
			perRow = 2,
			position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "BOTTOMRIGHT", scale = 0.75, x = -90.78, y = 37.5 },
			version = 3,
			visibility = {
				stance = {  },
				vehicleui = false,
			},
		},
		DiabloNPC = {
			alpha = 1,
			buffs = true,
			clickthrough = false,
			debuffs = true,
			enabled = true,
			fadeout = false,
			fadeoutalpha = 0.1,
			fadeoutdelay = 0.2,
			hideBlizzard = true,
			myDebuffs = false,
			percent = true,
			position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "TOP", scale = 1, x = -172.5, y = -37.99 },
			power = true,
			version = 3,
			visibility = {
				stance = {  },
				vehicleui = false,
			},
		},
		DiabloOrbHealth = {
			alpha = 1,
			clickthrough = false,
			fadeout = false,
			fadeoutalpha = 0.1,
			fadeoutdelay = 0.2,
			position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "BOTTOMLEFT", scale = 1, x = 207.3, y = 147 },
			version = 3,
			visibility = {
				stance = {  },
				vehicleui = false,
			},
		},
		DiabloOrbPower = {
			alpha = 1,
			clickthrough = false,
			fadeout = false,
			fadeoutalpha = 0.1,
			fadeoutdelay = 0.2,
			position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "BOTTOMLEFT", scale = 1, x = 1328.3, y = 147 },
			version = 3,
			visibility = {
				stance = {  },
				vehicleui = false,
			},
		},
		DiabloOrbs = { enabled = true, hideBlizzard = true, powerColor = true, size = 150, text = "ALWAYS", underArt = true },
		ShaggyPerf = {
			alpha = 1,
			background = true,
			clickthrough = false,
			colour = true,
			diablo = true,
			enabled = true,
			fadeout = false,
			fadeoutalpha = 0.1,
			fadeoutdelay = 0.2,
			fontSize = 13,
			fps = true,
			interval = 1,
			latency = true,
			position = { growHorizontal = "RIGHT", growVertical = "DOWN", point = "BOTTOMRIGHT", scale = 0.6, x = -90.15, y = 50.25 },
			version = 3,
			visibility = {
				stance = {  },
				vehicleui = false,
			},
		},
	}

local ACCOUNT = {
		cd = { everywhere = true, flash = true, minDuration = 2.5, minSize = 20, scale = 1, tenths = 3 },
		combatLock = false,
		cooldownText = true,
		hotkeyText = true,
		macroText = true,
		overlay = { buttons = "stone", fonts = true, tone = "bronze", tooltips = true, windows = true },
		rangeColor = true,
		snap = false,
	}

local function Screen()
	local w, h = GetScreenWidth and GetScreenWidth() or 0, GetScreenHeight and GetScreenHeight() or 0
	if not w or w < 100 then w, h = W0, H0 end
	return w, h
end

-- a bar's settings in this layout (a fresh copy, moved for this screen); nil for a bar the layout does not know
function SB.LayoutBar(id)
	local src = BARS[id]
	if not src then return nil end
	local cfg = SB.Copy(src)
	local w, h = Screen()
	local s = cfg.scale or 1
	if cfg.rp == "BOTTOMLEFT" and cfg.x and cfg.y then
		-- in the middle part of the screen: kept as far from the middle as it was
		if cfg.x * s > 100 then cfg.x = cfg.x + (w - W0) / 2 / s end
		-- in the top half: kept as far from the top as it was
		if cfg.y * s > H0 / 2 then cfg.y = cfg.y + (h - H0) / s end
	end
	return cfg
end

function SB.LayoutMod(name)
	local src = MODS[name]
	if not src then return nil end
	local cfg = SB.Copy(src)
	local pos = cfg.position
	if pos and pos.point == "BOTTOMLEFT" and pos.x and pos.x > 100 then
		local w = Screen()
		pos.x = pos.x + (w - W0) / 2
	end
	return cfg
end

-- the same, all of them as they come (Setup.lua)
function SB.LayoutAccountNew() return SB.Copy(ACCOUNT) end

-- the settings that are the same for every character, where nothing has been chosen yet
function SB.LayoutAccount(db)
	for k, v in pairs(ACCOUNT) do
		if db[k] == nil then db[k] = SB.Copy(v) end
	end
end
