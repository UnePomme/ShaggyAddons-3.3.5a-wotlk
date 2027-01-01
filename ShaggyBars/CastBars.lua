--[[
	ShaggyBars: cast bars (in place of the game's and Quartz's), new code by Shaggy.
	  Player, target, focus and pet cast bars: spell icon, name, time, and for your own casts the latency
	  (the part at the end where the next spell can already be pressed) and a gap for each pushback.
	  GCD: a thin bar under your cast bar for the global cooldown.
	  Swing: your melee swing (and auto shot) timer.
	  Mirror bars: breath, fatigue and feign death.
	Extras:
	  - A target's or focus's cast that cannot be interrupted is grey, with a steel frame round its icon; one you CAN interrupt right
	    now (your interrupt is ready and in range) gets a bright, pulsing border.
	  - When your cast is interrupted, the bar says by whom.
	  - Casts flash green when they go off and red when they fail.
	The first time, positions come from Quartz (the ShaggyAIO pack keeps its settings).
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor, max, min = math.floor, math.max, math.min

local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
local BAR = MEDIA .. [[statusbars\DiabolicUI_StatusBar_512x64_Dark_Warcraft]]
local SPARK = MEDIA .. [[statusbars\DiabolicUI_StatusBar_128x128_Spark_Warcraft]]
local EDGE = MEDIA .. [[textures\DiabolicUI_Tooltip_Small]]
local FONT = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
-- (a skin setup may have another font for all of ShaggyBars: Core.lua)
SB.OnFont(function(f) FONT = f end)

local COLORS = {
	cast = { 1, 0.68, 0.1 }, channel = { 0.35, 0.8, 0.3 }, locked = { 0.55, 0.55, 0.55 },
	done = { 0.2, 0.9, 0.2 }, fail = { 0.9, 0.15, 0.1 }, gcd = { 0.85, 0.85, 0.85 }, swing = { 0.75, 0.3, 0.15 },
	breath = { 0.1, 0.45, 1 }, fatigue = { 1, 0.7, 0 }, feign = { 1, 0.7, 0 },
}

local d = SB.defaults
d.castplayer = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = 0, y = 230, width = 260, height = 22, scale = 1 }
d.casttarget = { enabled = true, p = "CENTER", rp = "CENTER", x = 0, y = 140, width = 240, height = 18, scale = 1 }
d.castfocus = { enabled = true, p = "CENTER", rp = "CENTER", x = 0, y = 190, width = 200, height = 16, scale = 1 }
d.castpet = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = 0, y = 262, width = 180, height = 14, scale = 1 }
d.swing = { enabled = true, p = "BOTTOM", rp = "BOTTOM", x = 0, y = 210, width = 260, height = 8, scale = 1 }
d.mirror = { enabled = true, p = "TOP", rp = "TOP", x = 0, y = -120, width = 240, height = 16, scale = 1 }

-- one bar: frame (border), status bar, icon, texts, spark
local function MakeBar(name, parent)
	local f = CreateFrame("Frame", name, parent or UIParent)
	f:SetBackdrop({ bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = EDGE, edgeSize = 12,
		insets = { left = 2, right = 2, top = 2, bottom = 2 } })
	f:SetBackdropColor(0.03, 0.02, 0.02, 0.85)
	f:SetBackdropBorderColor(1, 1, 1, 1)
	local s = CreateFrame("StatusBar", nil, f)
	s:SetPoint("TOPLEFT", 3, -3)
	s:SetPoint("BOTTOMRIGHT", -3, 3)
	s:SetStatusBarTexture(BAR)
	s:SetMinMaxValues(0, 1)
	f.bar = s
	f.spark = s:CreateTexture(nil, "OVERLAY")
	f.spark:SetTexture(SPARK)
	f.spark:SetBlendMode("ADD")
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.icon:SetPoint("RIGHT", f, "LEFT", -3, 0)
	f.text = s:CreateFontString(nil, "OVERLAY")
	f.text:SetPoint("LEFT", 5, 0)
	f.text:SetJustifyH("LEFT")
	f.time = s:CreateFontString(nil, "OVERLAY")
	f.time:SetPoint("RIGHT", -5, 0)
	f.time:SetJustifyH("RIGHT")
	f.text:SetPoint("RIGHT", f.time, "LEFT", -4, 0)
	f.lag = s:CreateTexture(nil, "ARTWORK")
	f.lag:SetTexture(0.8, 0.1, 0.1, 0.55)
	f.lag:Hide()
	-- a steel frame round the icon: this cast cannot be interrupted
	f.shield = CreateFrame("Frame", nil, f)
	f.shield:SetPoint("TOPLEFT", f.icon, "TOPLEFT", -2, 2)
	f.shield:SetPoint("BOTTOMRIGHT", f.icon, "BOTTOMRIGHT", 2, -2)
	f.shield:SetBackdrop({ edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 2 })
	f.shield:SetBackdropBorderColor(0.72, 0.76, 0.82, 1)
	f.shield:Hide()
	f.glow = f:CreateTexture(nil, "OVERLAY")
	f.glow:SetTexture([[Interface\Buttons\WHITE8X8]])
	f.glow:SetPoint("TOPLEFT", -2, 2)
	f.glow:SetPoint("BOTTOMRIGHT", 2, -2)
	f.glow:SetVertexColor(1, 0.85, 0.2, 0)
	f.glow:SetBlendMode("ADD")
	f.Layout = function(self)
		local c = self.cfg
		local w, h = c.width or 240, c.height or 18
		self:SetWidth(w) self:SetHeight(h)
		self.icon:SetWidth(h + 2) self.icon:SetHeight(h + 2)
		local size = max(9, min(14, floor(h * 0.62)))
		local ok = pcall(self.text.SetFont, self.text, FONT, size, "OUTLINE")
		if not ok then self.text:SetFontObject(GameFontHighlightSmall) end
		ok = pcall(self.time.SetFont, self.time, FONT, size, "OUTLINE")
		if not ok then self.time:SetFontObject(GameFontHighlightSmall) end
	end
	f:Hide()
	return f
end

local function SetSpark(f, frac)
	local w = f.bar:GetWidth()
	-- (kept inside the bar: as high as it is, and cut off at its two ends)
	local at = w * max(0, min(1, frac))
	local left, right = max(0, at - 8), min(w, at + 8)
	if right - left < 1 then f.spark:Hide() return end
	f.spark:ClearAllPoints()
	f.spark:SetPoint("TOPLEFT", f.bar, "TOPLEFT", left, 0)
	f.spark:SetPoint("BOTTOMRIGHT", f.bar, "BOTTOMLEFT", right, 0)
	f.spark:SetTexCoord((left - at + 8) / 16, (right - at + 8) / 16, 0, 1)
end

local function Time(v) return v >= 10 and string.format("%.0f", v) or string.format("%.1f", v) end

-- ------------------------------------------------------------------------------------------------
-- cast bars
-- ------------------------------------------------------------------------------------------------
local casters = {}     -- unit -> bar
local sentAt           -- when you last pressed a spell (latency)

-- your class's interrupt (or stun) for the "you can interrupt this now" border
local INTERRUPTS = { ROGUE = 1766, WARRIOR = 6552, SHAMAN = 57994, MAGE = 2139, DEATHKNIGHT = 47528, PALADIN = 853,
	HUNTER = 34490, PRIEST = 15487, DRUID = 5211, WARLOCK = 19647 }
local interruptName
local function InterruptReady(unit)
	if not interruptName then return false end
	local usable = IsUsableSpell(interruptName)
	if not usable then return false end
	local start, duration = GetSpellCooldown(interruptName)
	if start and start > 0 and duration > 1.5 then return false end
	return IsSpellInRange(interruptName, unit) == 1
end

local function Start(f, channel)
	local unit = f.unit
	local name, _, text, icon, startMs, endMs, id, locked
	if channel then
		name, _, text, icon, startMs, endMs, _, locked = UnitChannelInfo(unit)
	else
		name, _, text, icon, startMs, endMs, _, id, locked = UnitCastingInfo(unit)
	end
	if not name then return false end
	f.channel, f.castID, f.said = channel, id, nil
	f.startTime, f.endTime = startMs / 1000, endMs / 1000
	f.locked = locked and true or false
	f.fading = nil
	f.text:SetText(text ~= "" and text or name)
	f.icon:SetTexture(icon)
	f.icon:Show()
	local c = f.locked and COLORS.locked or (channel and COLORS.channel or COLORS.cast)
	f.bar:SetStatusBarColor(c[1], c[2], c[3])
	f.bar:SetMinMaxValues(0, f.endTime - f.startTime)
	if f.locked then f.shield:Show() else f.shield:Hide() end
	-- latency: from pressing the key to the cast starting, drawn at the end of the bar
	if unit == "player" and sentAt then
		local lag = min(GetTime() - sentAt, (f.endTime - f.startTime) * 0.5)
		sentAt = nil
		local w = f.bar:GetWidth() * lag / max(0.01, f.endTime - f.startTime)
		f.lag:ClearAllPoints()
		f.lag:SetHeight(f.bar:GetHeight())
		f.lag:SetWidth(max(1, w))
		if channel then f.lag:SetPoint("LEFT", f.bar, "LEFT", 0, 0) else f.lag:SetPoint("RIGHT", f.bar, "RIGHT", 0, 0) end
		f.lag:Show()
	else
		f.lag:Hide()
	end
	f:SetAlpha(1)
	f:Show()
	return true
end

local function Finish(f, ok, msg)
	if not f:IsShown() or f.fading then return end
	local c = ok and COLORS.done or COLORS.fail
	f.bar:SetStatusBarColor(c[1], c[2], c[3])
	f.bar:SetValue(select(2, f.bar:GetMinMaxValues()))
	if msg then f.text:SetText(msg) end
	f.time:SetText("")
	f.spark:Hide()
	f.lag:Hide()
	f.fading = GetTime() + (ok and 0.3 or 0.8)
end

local function CastUpdate(f, e)
	if f.unlockedShow then return end
	local now = GetTime()
	if f.fading then
		local left = f.fading - now
		if left <= 0 then f.fading = nil f:Hide() f.glow:SetVertexColor(1, 0.85, 0.2, 0) return end
		f:SetAlpha(min(1, left / 0.3))
		return
	end
	if not f.endTime then return end
	local total = f.endTime - f.startTime
	local value = f.channel and (f.endTime - now) or (now - f.startTime)
	if now >= f.endTime then
		if f.channel then Finish(f, true) else f.time:SetText("") end
		-- (the game always says how a cast ended; should that ever be missed, the bar does not stay for it)
		if now >= f.endTime + 2 then Finish(f, true) end
		return
	end
	f.bar:SetValue(value)
	f.spark:Show()
	SetSpark(f, value / max(0.01, total))
	-- (written anew ten times a second, not in every frame)
	local tenth = floor((f.endTime - now) * 10)
	if tenth ~= f.said then f.said = tenth f.time:SetText(Time(f.endTime - now) .. " / " .. Time(total)) end
	-- target / focus: pulse the border when your interrupt can stop this cast right now
	if f.unit ~= "player" and f.unit ~= "pet" then
		f.t = (f.t or 0) + e
		if f.t > 0.2 then
			f.t = 0
			f.canKick = not f.locked and InterruptReady(f.unit)
		end
		if f.canKick then
			f.glow:SetVertexColor(1, 0.85, 0.2, 0.25 + 0.2 * math.sin(now * 8))
		else
			f.glow:SetVertexColor(1, 0.85, 0.2, 0)
		end
	end
end

local function CastBar(id, unit, label)
	local f = MakeBar("ShaggyBarsCast" .. unit:gsub("^%l", string.upper), UIParent)
	f.unit = unit
	SB.Register(f, id, label)
	f.canDisable = true
	f:Layout()
	f.Enable = function(self) self.active = true end
	f.Disable = function(self) self.active = false self:Hide() end
	f.Unlocked = function(self, on)
		self.unlockedShow = on
		if on then
			self.text:SetText(label) self.time:SetText("1.5 / 2.5")
			self.bar:SetMinMaxValues(0, 1) self.bar:SetValue(0.6)
			local c = COLORS.cast self.bar:SetStatusBarColor(c[1], c[2], c[3])
			self.icon:SetTexture([[Interface\Icons\Spell_Holy_HolyBolt]]) self.icon:Show()
			self:SetAlpha(1) self:Show()
		else
			self:Hide()
		end
	end
	f:SetScript("OnUpdate", CastUpdate)
	casters[unit] = f
	SB.Apply(f)
	return f
end

local function Refresh(unit)
	local f = casters[unit]
	if not f or not f.active then return end
	f.fading = nil
	if not Start(f, false) and not Start(f, true) then f:Hide() end
end

-- ------------------------------------------------------------------------------------------------
-- GCD (under your cast bar) and swing timer
-- ------------------------------------------------------------------------------------------------
local gcd, swing
local function GCDBar()
	gcd = CreateFrame("StatusBar", "ShaggyBarsGCD", casters.player)
	gcd:SetPoint("TOPLEFT", casters.player, "BOTTOMLEFT", 3, -1)
	gcd:SetPoint("TOPRIGHT", casters.player, "BOTTOMRIGHT", -3, -1)
	gcd:SetHeight(3)
	gcd:SetStatusBarTexture(BAR)
	gcd:SetStatusBarColor(unpack(COLORS.gcd))
	gcd:Hide()
	gcd:SetScript("OnUpdate", function(self)
		if not self.endTime then return end
		local left = self.endTime - GetTime()
		if left <= 0 then self:Hide() return end
		self:SetValue(self.duration - left)
	end)
	-- the GCD shows even with no cast bar showing
	gcd:SetParent(UIParent)
end

local function StartGCD(spell)
	if not gcd or not spell then return end
	local start, duration = GetSpellCooldown(spell)
	if start and duration and duration > 0 and duration <= 1.6 then
		gcd.endTime, gcd.duration = start + duration, duration
		gcd:SetMinMaxValues(0, duration)
		gcd:Show()
	end
end

local function SwingBar()
	swing = MakeBar("ShaggyBarsSwing", UIParent)
	SB.Register(swing, "swing", "Swing timer")
	swing.canDisable = true
	swing:Layout()
	swing.icon:Hide()
	swing.text:Hide()
	swing.bar:SetStatusBarColor(unpack(COLORS.swing))
	swing.Enable = function(self) self.active = true end
	swing.Disable = function(self) self.active = false self:Hide() end
	swing.Unlocked = function(self, on)
		self.unlockedShow = on
		if on then self.bar:SetMinMaxValues(0, 1) self.bar:SetValue(0.4) self.time:SetText("1.4") self:Show() else self:Hide() end
	end
	swing:SetScript("OnUpdate", function(self)
		if self.unlockedShow or not self.endTime then return end
		local left = self.endTime - GetTime()
		if left <= 0 then
			-- (full for a moment: the next swing is due. When none comes, the bar goes, also in a fight: you may be running
			-- to the next enemy, or your group may still be fighting. The next swing brings it back)
			if left <= -1 or not UnitAffectingCombat("player") then self:Hide() end
			self.time:SetText("")
			self.spark:Hide()
			return
		end
		self.bar:SetValue(self.duration - left)
		self.time:SetText(Time(left))
	end)
	SB.Apply(swing)
end

local function StartSwing(ranged)
	if not swing or not swing.active then return end
	local speed = ranged and UnitRangedDamage("player") or UnitAttackSpeed("player")
	if not speed or speed <= 0 then return end
	swing.duration = speed
	swing.endTime = GetTime() + speed
	swing.bar:SetMinMaxValues(0, speed)
	swing:SetAlpha(1)
	swing:Show()
end

-- ------------------------------------------------------------------------------------------------
-- mirror bars: breath, fatigue, feign death
-- ------------------------------------------------------------------------------------------------
local mirror, mirrors = nil, {}
local function MirrorBars()
	mirror = CreateFrame("Frame", "ShaggyBarsMirror", UIParent)
	SB.Register(mirror, "mirror", "Breath / fatigue")
	mirror.canDisable = true
	mirror.Layout = function(self)
		local c = self.cfg
		self:SetWidth(c.width or 240)
		self:SetHeight((c.height or 16) * 3 + 8)
		for i, b in ipairs(mirrors) do
			b.cfg = c
			b:Layout()
			b:ClearAllPoints()
			b:SetPoint("TOP", self, "TOP", 0, -(i - 1) * ((c.height or 16) + 4))
		end
	end
	for i = 1, 3 do
		local b = MakeBar("ShaggyBarsMirror" .. i, mirror)
		b.icon:Hide()
		b:SetScript("OnUpdate", function(self)
			if not self.timer then return end
			local v = GetMirrorTimerProgress(self.timer) / 1000
			self.bar:SetValue(v)
			self.time:SetText(Time(max(0, v)))
		end)
		mirrors[i] = b
	end
	mirror:Layout()
	-- the game's own
	for i = 1, MIRRORTIMER_NUMTIMERS or 3 do
		local m = _G["MirrorTimer" .. i]
		if m then m:UnregisterAllEvents() m:Hide() end
	end
	if UIParent then UIParent:UnregisterEvent("MIRROR_TIMER_START") end
end

local function MirrorStart(timer, value, maxValue, scale, paused, label)
	if not mirror or mirror.cfg.enabled == false then return end
	local b
	for _, x in ipairs(mirrors) do if x.timer == timer then b = x end end
	if not b then for _, x in ipairs(mirrors) do if not x.timer then b = x break end end end
	if not b then return end
	b.timer = timer
	b.bar:SetMinMaxValues(0, maxValue / 1000)
	b.bar:SetValue(value / 1000)
	local c = COLORS[(timer or ""):lower():gsub("exhaustion", "fatigue")] or (timer == "BREATH" and COLORS.breath) or COLORS.fatigue
	b.bar:SetStatusBarColor(c[1], c[2], c[3])
	b.text:SetText(label or timer)
	b:Show()
end

local function MirrorStop(timer)
	for _, b in ipairs(mirrors) do
		if b.timer == timer then b.timer = nil b:Hide() end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the game's own cast bars stay quiet
-- ------------------------------------------------------------------------------------------------
local function HideBlizzardCastBars()
	-- (unless the setup picked them)
	if SB.Char().gameCast then return end
	for _, f in ipairs({ CastingBarFrame, PetCastingBarFrame }) do
		if f then f:UnregisterAllEvents() f:Hide() end
	end
	for _, f in ipairs({ TargetFrameSpellBar, FocusFrameSpellBar }) do
		if f then f:UnregisterAllEvents() f:Hide() f.showCastbar = false end
	end
end

-- ------------------------------------------------------------------------------------------------
-- Quartz positions, the first time
-- ------------------------------------------------------------------------------------------------
local function ImportQuartz()
	local c = SB.Char()
	if c.quartzImported then return end
	c.quartzImported = true
	local db = Quartz3DB
	if type(db) ~= "table" or type(db.namespaces) ~= "table" then return end
	local key = UnitName("player") .. " - " .. GetRealmName()
	local prof = type(db.profileKeys) == "table" and db.profileKeys[key] or "Default"
	for q, id in pairs({ Player = "castplayer", Target = "casttarget", Focus = "castfocus", Pet = "castpet" }) do
		local ns = db.namespaces[q]
		local p = ns and ns.profiles and ns.profiles[prof]
		if type(p) == "table" and p.x and p.y then
			local cfg = c.bars[id] or {}
			cfg.p, cfg.rp, cfg.x, cfg.y = "BOTTOMLEFT", "BOTTOMLEFT", p.x, p.y
			if p.w then cfg.width = p.w end
			if p.h then cfg.height = p.h end
			if p.scale then cfg.scale = p.scale end
			c.bars[id] = cfg
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- build and events
-- ------------------------------------------------------------------------------------------------
function SB.BuildCastBars()
	-- Quartz (the ShaggyAIO pack's module) draws cast bars too: two sets would show
	if Quartz3 then
		SB.Print("Quartz is on, so ShaggyBars' cast bars stay off. Switch Quartz off in Shaggy_Hub (/shub) to use them.")
		return
	end
	ImportQuartz()
	local _, class = UnitClass("player")
	interruptName = INTERRUPTS[class] and GetSpellInfo(INTERRUPTS[class])
	CastBar("castplayer", "player", "Player cast bar")
	CastBar("casttarget", "target", "Target cast bar")
	CastBar("castfocus", "focus", "Focus cast bar")
	CastBar("castpet", "pet", "Pet cast bar")
	GCDBar()
	SwingBar()
	MirrorBars()
	HideBlizzardCastBars()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
	"UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
	"PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_PET", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP",
	"MIRROR_TIMER_PAUSE", "COMBAT_LOG_EVENT_UNFILTERED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
	ev:RegisterEvent(e)
end

local ENDS = { UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_SUCCEEDED = true }
local interruptedBy
ev:SetScript("OnEvent", function(self, event, unit, a2, a3, a4, a5, a6, a7, a8, a9)
	if not SB.built then return end
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then
		-- (timestamp, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, ...)
		local sub, srcGUID, srcName, dstGUID = a2, a3, a4, a6
		local me = UnitGUID("player")
		if srcGUID == me and (sub == "SWING_DAMAGE" or sub == "SWING_MISSED") then
			StartSwing(false)
		elseif dstGUID == me and sub == "SPELL_INTERRUPT" then
			interruptedBy = srcName
		end
		return
	elseif event == "MIRROR_TIMER_START" then MirrorStart(unit, a2, a3, a4, a5, a6) return
	elseif event == "MIRROR_TIMER_STOP" then MirrorStop(unit) return
	elseif event == "MIRROR_TIMER_PAUSE" then return
	elseif event == "PLAYER_TARGET_CHANGED" then Refresh("target") return
	elseif event == "PLAYER_FOCUS_CHANGED" then Refresh("focus") return
	elseif event == "UNIT_PET" then Refresh("pet") return
	elseif event == "PLAYER_REGEN_ENABLED" then if swing and not swing.unlockedShow then swing:Hide() end return
	elseif event == "PLAYER_ENTERING_WORLD" then for u in pairs(casters) do Refresh(u) end return
	end
	if event == "UNIT_SPELLCAST_SENT" then
		if unit == "player" then sentAt = GetTime() end
		return
	end
	if unit == "player" and (event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_SPELLCAST_START") then
		StartGCD(a2)
		if event == "UNIT_SPELLCAST_SUCCEEDED" and a2 == (GetSpellInfo(75)) then StartSwing(true) end -- Auto Shot
	end
	local f = casters[unit]
	if not f or not f.active then return end
	-- the end of another spell than the one on the bar (a key pressed while you cast, an instant in between): not ours
	if ENDS[event] and not f.channel and f.castID and a4 and a4 ~= f.castID then return end
	if event == "UNIT_SPELLCAST_START" then Start(f, false)
	elseif event == "UNIT_SPELLCAST_CHANNEL_START" then Start(f, true)
	elseif event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
		local name, _, startMs, endMs
		if f.channel then name, _, _, _, startMs, endMs = UnitChannelInfo(unit) else name, _, _, _, startMs, endMs = UnitCastingInfo(unit) end
		if name then
			f.startTime, f.endTime = startMs / 1000, endMs / 1000
			f.bar:SetMinMaxValues(0, f.endTime - f.startTime)
		end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if not f.channel then Finish(f, true) end
	elseif event == "UNIT_SPELLCAST_FAILED" then
		if not f.channel then Finish(f, false, FAILED or "Failed") end
	elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
		local who = unit == "player" and interruptedBy
		interruptedBy = nil
		Finish(f, false, who and ((INTERRUPTED or "Interrupted") .. " by " .. who) or (INTERRUPTED or "Interrupted"))
	elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
		if f.endTime and GetTime() < f.endTime - 0.1 and not f.fading then
			if f.channel then Finish(f, true) else Finish(f, false) end
		elseif not f.fading then
			Finish(f, true)
		end
	elseif event == "UNIT_SPELLCAST_INTERRUPTIBLE" then
		f.locked = false f.shield:Hide()
		local c = f.channel and COLORS.channel or COLORS.cast
		f.bar:SetStatusBarColor(c[1], c[2], c[3])
	elseif event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
		f.locked = true f.shield:Show()
		f.bar:SetStatusBarColor(unpack(COLORS.locked))
	end
end)
