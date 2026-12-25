--[[
	ShaggyBars: the first time it runs on a character, it takes that character's Bartender4 layout (the
	ShaggyAIO pack keeps Bartender4's settings even while it is switched off): where each bar was, its size,
	buttons per row, spacing, and which bars were on. Key bindings made on Bartender4's buttons move to the
	ShaggyBars buttons with the same number. /sbars import does it again.
]]
local SB = ShaggyBars
if not SB or SB.off then return end

local function Profile()
	local db = Bartender4DB
	if type(db) ~= "table" or type(db.namespaces) ~= "table" then return nil end
	local key = UnitName("player") .. " - " .. GetRealmName()
	local prof = type(db.profileKeys) == "table" and db.profileKeys[key] or "Default"
	return db.namespaces, prof
end

-- Bartender4 keeps a 1-pixel frame where it was placed, its first button 5 right and 3 down from it
-- (a bar set to grow up hangs from its bottom-left corner instead)
local function Position(cfg, pos, defScale)
	if type(pos) ~= "table" or not pos.point then return end
	local s = pos.scale or defScale or 1
	cfg.scale = s
	cfg.rp = pos.point
	if pos.growVertical == "UP" then
		cfg.p = "BOTTOMLEFT"
		cfg.x, cfg.y = (pos.x or 0) / s + 5, (pos.y or 0) / s + 3
	else
		cfg.p = "TOPLEFT"
		cfg.x, cfg.y = (pos.x or 0) / s + 5, (pos.y or 0) / s - 3
	end
end

-- Bartender4's own defaults where a bar never changed them: on or off, and size
local DEFAULT_ON = { PetBar = true, StanceBar = true, BagBar = true, MicroMenu = true, XPBar = false, RepBar = false }
local DEFAULT_SCALE = { StanceBar = 1.5, MicroMenu = 0.8 }

local function FromBar(cfg, b, defaultOn, buttons, defScale)
	if b.enabled ~= nil then cfg.enabled = b.enabled and true or false else cfg.enabled = defaultOn end
	Position(cfg, b.position, defScale)
	local n = b.buttons or buttons or 12
	if buttons then
		-- action bars: Bartender4's own defaults are one row, 2 apart
		cfg.buttons = n
		cfg.perRow = math.ceil(n / math.max(1, b.rows or 1))
		cfg.padding = b.padding or 2
	else
		if b.rows and b.rows > 0 then cfg.perRow = math.ceil(n / b.rows) end
		if b.padding then cfg.padding = b.padding end
	end
	if b.fadeout and b.fadeoutalpha then cfg.fade = b.fadeoutalpha end
end

function SB.Import(force)
	local c = SB.Char()
	if c.imported and not force then return false end
	local ns, prof = Profile()
	-- nothing to take (Bartender4's settings not loaded): try again next time
	if not ns then return false end
	c.imported = true
	local got = false
	local ab = ns.ActionBars and ns.ActionBars.profiles and ns.ActionBars.profiles[prof]
	if ab and type(ab.actionbars) == "table" then
		for i = 1, 10 do
			local b = ab.actionbars[i]
			if type(b) == "table" then
				local cfg = {}
				FromBar(cfg, b, i <= 6, 12)
				c.bars[i] = cfg
				got = true
			end
		end
	end
	for bt, id in pairs({ PetBar = "pet", StanceBar = "stance", BagBar = "bags", MicroMenu = "micro", XPBar = "xp", RepBar = "rep" }) do
		local b = ns[bt] and ns[bt].profiles and ns[bt].profiles[prof]
		if type(b) == "table" then
			local cfg = {}
			FromBar(cfg, b, DEFAULT_ON[bt], nil, DEFAULT_SCALE[bt])
			c.bars[id] = cfg
			got = true
		end
	end
	c.importBindings = true
	-- (a layout of their own: the guide then starts from that; Setup.lua)
	if got then c.took = true end
	return got
end

-- bindings: at login (the game has them by then), and never in combat
function SB.ImportBindings()
	local c = SB.Char()
	if not c.importBindings or InCombatLockdown() then return end
	c.importBindings = nil
	local moved = 0
	for n = 1, 120 do
		for _, key in ipairs({ GetBindingKey("CLICK BT4Button" .. n .. ":LeftButton") }) do
			SetBinding(key, "CLICK ShaggyBarsButton" .. n .. ":LeftButton")
			moved = moved + 1
		end
	end
	if moved > 0 then
		SaveBindings(GetCurrentBindingSet())
		SB.Print(moved .. " key bindings moved from Bartender4's buttons.")
	end
end
