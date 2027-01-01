--[[
	ShaggyBars: cooldown numbers on everything (new code by Shaggy; does what OmniCC by Tuller does, written fresh).
	Every cooldown in the game (action buttons of any bar addon, bags, the pet bar, items, unit frames...) gets the
	time left written on it: hours and minutes in grey and white, seconds in yellow, the last seconds in red with
	tenths. A flash when a cooldown is done. Small icons (buffs) get no number unless you allow it.
	Settings: ShaggyBars options > Cooldown numbers. Off by itself while OmniCC is loaded.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor = math.floor

local DEFAULTS = { everywhere = true, minDuration = 2.5, scale = 1, tenths = 3, minSize = 20, flash = true }
function SB.CD()
	local db = SB.DB()
	if type(db.cd) ~= "table" then db.cd = {} end
	for k, v in pairs(DEFAULTS) do if db.cd[k] == nil then db.cd[k] = v end end
	return db.cd
end

-- on when the numbers are on, OmniCC is not, and this is wanted everywhere
function SB.CDActive()
	return SB.DB().cooldownText and not SB.omnicc and SB.CD().everywhere
end

-- The game counts time from when the computer was started, in a number that goes round at 2^32 milliseconds (1193 hours).
-- A cooldown begun before the last restart of the computer has its start on the wrong side of that: weeks ahead.
local ROUND = 2 ^ 32 / 1000
function SB.RealStart(start)
	if start and start - GetTime() > ROUND / 2 then return start - ROUND end
	return start
end

local timers = {}      -- cooldown frame -> timer
local active = {}      -- timer -> true
local FONT = STANDARD_TEXT_FONT

local function Timer(cd)
	local t = timers[cd]
	if t then return t end
	t = CreateFrame("Frame", nil, cd)
	t:SetAllPoints(cd)
	t:SetFrameLevel((cd:GetFrameLevel() or 1) + 5)
	t.text = t:CreateFontString(nil, "OVERLAY")
	-- a font from the start: text cannot be set (not even cleared) on a font string without one
	t.text:SetFont(FONT, 12, "OUTLINE")
	t.text:SetPoint("CENTER", 0, 1)
	t.flash = t:CreateTexture(nil, "OVERLAY")
	t.flash:SetAllPoints(t)
	t.flash:SetTexture([[Interface\Cooldown\star4]])
	t.flash:SetBlendMode("ADD")
	t.flash:Hide()
	t.cd = cd
	timers[cd] = t
	return t
end

local function Size(t)
	local w = t.cd:GetWidth() or 0
	local c = SB.CD()
	if w < (c.minSize or 20) then return nil end
	return math.max(8, floor(w * 0.42 * (c.scale or 1) + 0.5))
end

local function Show(t, left)
	local c = SB.CD()
	-- (looked at ten times a second: the words are made anew only when what they say has changed)
	local tenths = c.tenths or 0
	local key
	if left >= 3600 then key = 3e6 + floor(left / 3600 + 0.5)
	elseif left >= 60 then key = 2e6 + floor(left / 60 + 0.5)
	elseif left >= tenths then key = 1e6 + floor(left + 0.5) + (left < 5 and 0.5 or 0)
	else key = floor(left * 10 + 0.5) end
	if t.key == key then return end
	t.key = key
	local txt, r, g, b
	if left >= 3600 then txt, r, g, b = floor(left / 3600 + 0.5) .. "h", 0.7, 0.7, 0.7
	elseif left >= 60 then txt, r, g, b = floor(left / 60 + 0.5) .. "m", 1, 1, 1
	elseif left >= tenths then txt, r, g, b = tostring(floor(left + 0.5)), 1, 0.9, 0.3
	else txt, r, g, b = string.format("%.1f", left), 1, 0.25, 0.2 end
	if left < 5 and left >= tenths then r, g, b = 1, 0.25, 0.2 end
	if t.shown ~= txt then
		t.shown = txt
		t.text:SetText(txt)
	end
	t.text:SetTextColor(r, g, b)
end

local function Flash(t)
	if not SB.CD().flash then return end
	t.flash:SetAlpha(1)
	t.flash:Show()
	t.flashLeft = 0.5
end

-- one ticker for every number on screen
local ticker = CreateFrame("Frame")
ticker:Hide()
ticker.t = 0
ticker:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	-- flashes fade smoothly; numbers change ten times a second
	for t in pairs(active) do
		if t.flashLeft then
			t.flashLeft = t.flashLeft - e
			if t.flashLeft <= 0 then t.flashLeft = nil t.flash:Hide() if not t.endAt then active[t] = nil end
			else t.flash:SetAlpha(t.flashLeft / 0.5) end
		end
	end
	if self.t < 0.1 then return end
	self.t = 0
	local now = GetTime()
	local any = false
	for t in pairs(active) do
		any = true
		if t.endAt then
			local left = t.endAt - now
			if left <= 0 then
				t.endAt = nil
				t.text:SetText("")
				t.shown, t.key = nil, nil
				if t.long and t:IsVisible() then Flash(t) else active[t] = nil end
			elseif t:IsVisible() then
				Show(t, left)
			end
		end
	end
	if not any then self:Hide() end
end)

local function Start(cd, start, duration)
	if not SB.CDActive() then
		local t = timers[cd]
		if t then t.endAt = nil t.text:SetText("") t.shown, t.key = nil, nil active[t] = nil end
		return
	end
	local t = Timer(cd)
	local size = Size(t)
	if not size or not start or start <= 0 or not duration or duration < (SB.CD().minDuration or 2.5) then
		t.endAt = nil
		t.text:SetText("")
		t.shown, t.key = nil, nil
		active[t] = t.flashLeft and true or nil
		return
	end
	if t.size ~= size then
		t.size = size
		t.text:SetFont(FONT, size, "OUTLINE")
		-- (in a Shaggy window the look writes it in its own font, whose letters are wider: not a third bigger, as other text)
		t.text.skinSize = size * 1.08
		if t.text.shaggyFontObj ~= nil and ShaggySkin and ShaggySkin.Font then ShaggySkin.Font(t.text, t.text.skinSize, true) end
	end
	t.endAt = SB.RealStart(start) + duration
	t.long = duration >= 2.5
	active[t] = true
	ticker:Show()
end

function SB.BuildCooldowns()
	SB.omnicc = SB.omnicc or OmniCC ~= nil or IsAddOnLoaded("OmniCC")
	local probe = CreateFrame("Cooldown", nil, UIParent)
	local meta = getmetatable(probe)
	meta = meta and meta.__index
	if type(meta) == "table" and meta.SetCooldown then
		hooksecurefunc(meta, "SetCooldown", function(cd, start, duration) Start(cd, start, duration) end)
	end
	probe:Hide()
end

-- the settings changed: numbers off where they are no longer wanted, new sizes on the next update
function SB.CooldownsChanged()
	for _, t in pairs(timers) do
		t.size, t.key = nil, nil
		if not SB.CDActive() then t.endAt = nil t.text:SetText("") t.shown = nil active[t] = nil end
	end
	if SB.RefreshAll then SB.RefreshAll() end
end
