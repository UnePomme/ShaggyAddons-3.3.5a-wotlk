--[[
	ShaggyAlert (new code by Shaggy): a sound the moment something on the ground is hurting you, so that you step out
	of it before you have read what it is. Three kinds of alert, each with its own sound:
	  Move      you are standing in something that will kill you (fire on the ground, a void zone, lava)
	  Mild      something lesser is ticking on you because of where you stand
	  Avoidable you were hit by something you could have stepped away from
	Which spell is which kind is a list (Spells.lua), by the spell's name; you can add your own and take away any
	(/salert add, /salert remove). "Move" also flashes the edge of the screen, and each alert names the spell in
	the middle of the screen. /salert opens the settings; /salert test plays a made-up fight.
	Rare creatures (Rares.lua) are a fourth kind, with a sound of their own: one of the zone's rares is near.
	Settings: ShaggyAlertDB (the account).
]]
ShaggyAlert = {}
local SA = ShaggyAlert
local floor, max, min = math.floor, math.max, math.min

SA.KINDS = { "high", "low", "fail" }
SA.KIND_NAME = { high = "Move", low = "Mild", fail = "Avoidable" }
local FILE = { high = "High", low = "Low", fail = "Fail", rare = "Rare" }
local GAP = { high = 0.9, low = 1.5, fail = 1.5 }          -- seconds between two sounds of a kind
local SOUNDS = [[Interface\AddOns\ShaggyAlert\media\sounds\]]

function SA.DB()
	if type(ShaggyAlertDB) ~= "table" then ShaggyAlertDB = {} end
	local db = ShaggyAlertDB
	if db.enabled == nil then db.enabled = true end
	for _, k in ipairs(SA.KINDS) do if db[k] == nil then db[k] = true end end
	if db.flash == nil then db.flash = true end
	if db.words == nil then db.words = true end
	if db.volume == nil then db.volume = 3 end
	if type(db.own) ~= "table" then db.own = {} end          -- your own: name (lower case) -> kind, or false for "never"
	return db
end

function SA.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyAlert|r: " .. tostring(msg)) end

-- ------------------------------------------------------------------------------------------------
-- the list: SA.spells[name in lower case] = kind. Spells.lua fills it with SA.Add.
-- ------------------------------------------------------------------------------------------------
SA.spells = {}
function SA.Add(kind, ...)
	for i = 1, select("#", ...) do SA.spells[(select(i, ...)):lower()] = kind end
end

-- the kind of a spell: your own word for it first, then the list. id, tick: what the combat log says about it
-- (its number, and whether this is a debuff ticking); without them the name alone decides
SA.targeted, SA.lingers = {}, {}
function SA.KindOf(name, id, tick)
	if not name then return nil end
	name = name:lower()
	local own = SA.DB().own[name]
	if own ~= nil then return own or nil end
	if id and (SA.targeted[id] or (tick and SA.lingers[id])) then return nil end
	return SA.spells[name]
end

-- ------------------------------------------------------------------------------------------------
-- the alert itself: a sound, words in the middle of the screen, and for "move" a flash at the edge
-- ------------------------------------------------------------------------------------------------
local last = {}
local flash, words

local function Flash()
	if not flash then
		flash = CreateFrame("Frame", nil, UIParent)
		flash:SetAllPoints(UIParent)
		flash:SetFrameStrata("BACKGROUND")
		flash.tex = flash:CreateTexture(nil, "BACKGROUND")
		flash.tex:SetAllPoints()
		flash.tex:SetTexture([[Interface\FullScreenTextures\LowHealth]])
		flash.tex:SetBlendMode("ADD")
		flash:SetScript("OnUpdate", function(self, e)
			self.left = self.left - e
			if self.left <= 0 then self:Hide() return end
			self:SetAlpha(min(1, self.left / 0.5))
		end)
	end
	flash.left = 0.6
	flash:SetAlpha(1)
	flash:Show()
end

local COLOR = { high = { 1, 0.15, 0.1 }, low = { 1, 0.82, 0 }, fail = { 1, 0.5, 0.1 }, rare = { 0.69, 0.77, 0.87 } }
local LEAD = { high = "MOVE!", low = "Standing in", fail = "Avoidable:", rare = "Rare:" }
local function Words(kind, spell)
	if not words then
		words = CreateFrame("Frame", nil, UIParent)
		words:SetWidth(600) words:SetHeight(40)
		words:SetPoint("CENTER", 0, 150)
		words:SetFrameStrata("HIGH")
		words.text = words:CreateFontString(nil, "OVERLAY")
		words.text:SetPoint("CENTER")
		local ok = pcall(words.text.SetFont, words.text, [[Interface\AddOns\ShaggyAlert\skin\ExocetSmallCaps.ttf]], 26, "OUTLINE")
		if not ok or not words.text:GetFont() then words.text:SetFontObject(GameFontNormalHuge or GameFontNormalLarge) end
		words:SetScript("OnUpdate", function(self, e)
			self.left = self.left - e
			if self.left <= 0 then self:Hide() return end
			self:SetAlpha(min(1, self.left / 0.4))
		end)
	end
	local c = COLOR[kind]
	words.text:SetTextColor(c[1], c[2], c[3])
	words.text:SetText(LEAD[kind] .. ((spell and spell ~= "") and ("  " .. spell) or ""))
	words.left = (kind == "rare" and 4) or (kind == "high" and 1.4) or 1.1
	words:SetAlpha(1)
	words:Show()
end

-- the game's sound effects are off (Ctrl+S, or in its sound options): the alerts make no sound either
function SA.Muted() return GetCVar("Sound_EnableAllSound") == "0" or GetCVar("Sound_EnableSFX") == "0" end

-- force: a test (plays whatever the settings say about being switched off or how long ago the last one was)
function SA.Alert(kind, spell, force)
	local db = SA.DB()
	if not force then
		if not db.enabled or not db[kind] then return false end
		if db.instances and not (IsInInstance and IsInInstance()) then return false end
		local now = GetTime()
		if last[kind] and now - last[kind] < GAP[kind] then return false end
		-- (a lesser alert does not talk over a "move" that has just sounded)
		if kind ~= "high" and last.high and now - last.high < 0.6 then return false end
		last[kind] = now
	end
	if not SA.Muted() then PlaySoundFile(SOUNDS .. FILE[kind] .. max(1, min(3, db.volume or 2)) .. ".wav") end
	if db.words then Words(kind, spell) end
	if kind == "high" and db.flash then Flash() end
	return true
end

-- ------------------------------------------------------------------------------------------------
-- the combat log: what hits you
-- ------------------------------------------------------------------------------------------------
local ENVIRONMENT = { LAVA = "high", SLIME = "high", FIRE = "high", DROWNING = "low", FATIGUE = "low" }
local ENV_NAME = { LAVA = "Lava", SLIME = "Slime", FIRE = "Fire", DROWNING = "Drowning", FATIGUE = "Fatigue" }
local HURT = { SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true, RANGE_DAMAGE = true }
local MISSED = { SPELL_MISSED = true, SPELL_PERIODIC_MISSED = true }
local AURA = { SPELL_AURA_APPLIED = true, SPELL_AURA_APPLIED_DOSE = true }

-- the last harmful spells that reached you, newest first (for /salert last: what was that?)
SA.seen = {}
local function Seen(name, id, kind)
	local s = SA.seen
	if s[1] and s[1].name == name then s[1].count = s[1].count + 1 return end
	tinsert(s, 1, { name = name, id = id, kind = kind, count = 1 })
	if #s > 12 then s[#s] = nil end
end

local me
local function OnLog(_, event, srcGUID, _, _, dstGUID, _, _, a1, a2, _, a4)
	me = me or UnitGUID("player")
	if dstGUID ~= me then return end
	if event == "ENVIRONMENTAL_DAMAGE" then
		local kind = ENVIRONMENT[a1 or ""]
		if kind then SA.Alert(kind, ENV_NAME[a1]) end
		return
	end
	local hit = HURT[event] or (MISSED[event] and a4 == "ABSORB") or (AURA[event] and a4 == "DEBUFF")
	if not hit or srcGUID == me then return end
	local kind = SA.KindOf(a2, a1, event:find("PERIODIC", 1, true) and true)
	if not AURA[event] then Seen(a2 or "?", a1, kind) end
	if kind then SA.Alert(kind, a2) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
ev:SetScript("OnEvent", function(self, event, ...) OnLog(...) end)

-- ------------------------------------------------------------------------------------------------
-- a made-up fight: each kind of alert in turn, the way a real one would come
-- ------------------------------------------------------------------------------------------------
local play = CreateFrame("Frame")
play:Hide()
local SCRIPT = {
	{ 0.0, "low", "Blizzard" }, { 1.6, "low", "Blizzard" },
	{ 3.4, "fail", "Shockwave" },
	{ 5.2, "high", "Defile" }, { 6.2, "high", "Defile" }, { 7.2, "high", "Defile" },
}
play:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	local step = SCRIPT[self.at]
	if not step then self:Hide() SA.Print("the test is over.") return end
	if self.t >= step[1] then
		SA.Alert(step[2], step[3], true)
		self.at = self.at + 1
	end
end)
function SA.Test(kind)
	if SA.Muted() then SA.Print("no sound: the game's sound effects are off (Ctrl+S switches them on and off).") end
	if kind then SA.Alert(kind, ({ high = "Defile", low = "Blizzard", fail = "Shockwave" })[kind], true) return end
	if play:IsShown() then play:Hide() SA.Print("the test is stopped.") return end
	play.t, play.at = 0, 1
	play:Show()
	SA.Print("a made-up fight: something mild, then a hit you could have avoided, then three \"move\" alerts.")
end

-- ------------------------------------------------------------------------------------------------
-- commands
-- ------------------------------------------------------------------------------------------------
local WORD = { high = "high", move = "high", low = "low", mild = "low", fail = "fail", avoidable = "fail" }

function ShaggyAlert_Toggle() if SA.ToggleOptions then SA.ToggleOptions() end end

SLASH_SHAGGYALERT1, SLASH_SHAGGYALERT2 = "/salert", "/shaggyalert"
SlashCmdList["SHAGGYALERT"] = function(msg)
	msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = msg:match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	local db = SA.DB()
	if cmd == "" or cmd == "options" or cmd == "config" then ShaggyAlert_Toggle()
	elseif cmd == "test" and (rest or ""):lower() == "rare" then SA.RareCommand("test")
	elseif cmd == "test" then SA.Test(WORD[(rest or ""):lower()])
	elseif cmd == "rares" then SA.RareCommand("list")
	elseif cmd == "rare" then SA.RareCommand(rest)
	elseif cmd == "on" or cmd == "off" then
		db.enabled = cmd == "on"
		SA.Print(db.enabled and "on." or "off.")
		if SA.RefreshOptions then SA.RefreshOptions() end
	elseif cmd == "add" then
		-- /salert add Defile          (a "move" alert)      /salert add Blizzard mild
		local name, kind = rest:match("^(.-)%s+(%a+)$")
		if not (name and WORD[kind:lower()]) then name, kind = rest, "high" end
		name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if name == "" then SA.Print("/salert add <the spell's name> [move | mild | avoidable]") return end
		db.own[name:lower()] = WORD[kind:lower()]
		SA.Print(("\"%s\" is now a \"%s\" alert."):format(name, SA.KIND_NAME[WORD[kind:lower()]]))
	elseif cmd == "remove" or cmd == "never" then
		if rest == "" then SA.Print("/salert remove <the spell's name>") return end
		db.own[rest:lower()] = false
		SA.Print(("\"%s\" will not sound an alert."):format(rest))
	elseif cmd == "reset" then
		if rest == "" then SA.Print("/salert reset <the spell's name>  (back to what the list says)") return end
		db.own[rest:lower()] = nil
		local kind = SA.spells[rest:lower()]
		SA.Print(("\"%s\": %s."):format(rest, kind and ("a \"" .. SA.KIND_NAME[kind] .. "\" alert, as the list has it") or "not in the list"))
	elseif cmd == "last" then
		if #SA.seen == 0 then SA.Print("nothing harmful has reached you since you logged in.") return end
		SA.Print("the last spells that hurt you, newest first:")
		for _, s in ipairs(SA.seen) do
			DEFAULT_CHAT_FRAME:AddMessage(("   %s  (%s)%s  -  %s"):format(s.name, tostring(s.id or "?"), s.count > 1 and (" x" .. s.count) or "",
				SA.KindOf(s.name, s.id) and ("|cff40ff40" .. SA.KIND_NAME[SA.KindOf(s.name, s.id)] .. "|r") or "|cff999999no alert|r"))
		end
	elseif cmd == "own" or cmd == "list" then
		local n = 0
		for name, kind in pairs(db.own) do
			n = n + 1
			DEFAULT_CHAT_FRAME:AddMessage(("   %s  -  %s"):format(name, kind and SA.KIND_NAME[kind] or "never"))
		end
		if n == 0 then SA.Print("you have added or removed no spells of your own.") end
	else
		SA.Print("/salert (settings)  |  rares  |  rare (more about rares)  |  test [move | mild | avoidable | rare]  |  on  |  off  |  last  |  add <spell> [move | mild | avoidable]  |  remove <spell>  |  reset <spell>  |  own")
	end
end
