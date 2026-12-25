--[[
	ShaggyBars: the module frame for the Diablo parts (art bar, orbs, NPC bar, menu bar, performance bar).
	Those parts were written for the ShaggyAIO pack's Bartender4; this file gives them the same few calls
	(modules, bars, saved settings) on ShaggyBars' own bars, so they work unchanged here. Their settings are
	this character's; the first time, they are taken from the pack's Bartender4 settings.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor = math.floor

local BT = { modules = {}, order = {}, options = {} }
SB.BT = BT
setmetatable(BT, { __index = function(t, k)
	if k == "Locked" then return not SB.Unlocked() end
end })

function BT:Merge(target, source)
	if type(target) ~= "table" then target = {} end
	for k, v in pairs(source) do
		if type(v) == "table" then
			target[k] = self:Merge(target[k], v)
		elseif target[k] == nil then
			target[k] = v
		end
	end
	return target
end

function BT:ToggleLock() SB.ToggleLock() end
function BT:ChatCommand() if SB.OpenOptions then SB.OpenOptions() else ShaggyBars_Toggle() end end
function BT:RegisterBarOptions(name, options) self.options[name] = options end

-- ------------------------------------------------------------------------------------------------
-- saved settings: one table per module (and per orb), on this character
-- ------------------------------------------------------------------------------------------------
local function Import(name)
	local db = Bartender4DB
	if type(db) ~= "table" or type(db.namespaces) ~= "table" then return nil end
	local key = UnitName("player") .. " - " .. GetRealmName()
	local prof = type(db.profileKeys) == "table" and db.profileKeys[key] or "Default"
	local ns = db.namespaces[name]
	local p = ns and ns.profiles and ns.profiles[prof]
	return type(p) == "table" and SB.Copy(p) or nil
end

BT.db = {}
function BT.db:RegisterNamespace(name, defaults)
	local c = SB.Char()
	c.mods = type(c.mods) == "table" and c.mods or {}
	-- (Bartender4's settings for it if there are any, else the layout's: Layout.lua)
	if type(c.mods[name]) ~= "table" then
		local theirs = Import(name)
		if theirs then c.took = true end
		c.mods[name] = theirs or (SB.LayoutMod and SB.LayoutMod(name)) or {}
	end
	BT:Merge(c.mods[name], defaults and defaults.profile or {})
	return { profile = c.mods[name] }
end

-- ------------------------------------------------------------------------------------------------
-- modules
-- ------------------------------------------------------------------------------------------------
local Module = {}
Module.__index = Module
function Module:SetEnabledState(v) self.enabledState = v and true or false end
function Module:IsEnabled() return self.enabled and true or false end
-- the bars of a module (the orbs module has two)
local function EachBar(m, f)
	for _, bar in ipairs(SB.order) do if bar.module == m then f(bar) end end
end
function Module:Enable()
	self.enabled = true
	if self.OnEnable then self:OnEnable() end
	EachBar(self, function(bar) SB.Visibility(bar) SB.Fade(bar) end)
end
function Module:Disable()
	self.enabled = false
	if not InCombatLockdown() then EachBar(self, function(bar) if bar.visOK then UnregisterStateDriver(bar, "visibility") end end) end
	if self.OnDisable then self:OnDisable() end
	-- as Bartender4's modules do: a part switched off hides its bar (the Diablo bar has no OnDisable of its own)
	if self.bar and self.bar.Disable then self.bar:Disable() end
end
function Module:ToggleModule(info, on)
	if self.db and self.db.profile then self.db.profile.enabled = on and true or false end
	if on then self:Enable() else self:Disable() end
end
function Module:ToggleOptions() end

function BT:NewModule(name)
	local m = setmetatable({ name = name, enabledState = true }, Module)
	self.modules[name] = m
	self.order[#self.order + 1] = m
	return m
end

-- ShaggyBars' own bars, for the parts that ask for Bartender4's modules
local function BarModule(id)
	local bar = SB.bars[id]
	if not bar then return nil end
	return {
		db = { profile = bar.cfg },
		IsEnabled = function() return bar.cfg.enabled ~= false end,
		Enable = function() bar.cfg.enabled = true SB.Apply(bar) end,
		Disable = function() bar.cfg.enabled = false SB.Apply(bar) end,
	}
end

local function ActionBarProxy(bar)
	local cfg = bar.cfg
	local p = { config = cfg, buttons = bar.buttons }
	function p:SetButtons(n) cfg.buttons = n bar:Layout() end
	function p:SetRows(r) cfg.perRow = math.ceil((cfg.buttons or 12) / math.max(1, r)) bar:Layout() end
	function p:SetPadding(v) cfg.padding = v bar:Layout() end
	function p:GetConfigScale() return cfg.scale or 1 end
	function p:SetConfigScale(s) cfg.scale = s bar:SetScale(s) end
	function p:GetLeft() return bar:GetLeft() end
	function p:GetTop() return bar:GetTop() end
	function p:GetEffectiveScale() return bar:GetEffectiveScale() end
	function p:ClearAllPoints() bar:ClearAllPoints() end
	function p:SetPoint(...) bar:SetPoint(...) end
	function p:SavePosition() SB.SavePosition(bar, false) end
	return p
end

local function ActionBarsModule()
	local m = { actionbars = {} }
	for id = 1, 10 do if SB.bars[id] then m.actionbars[id] = ActionBarProxy(SB.bars[id]) end end
	function m:EnableBar(id)
		local bar = SB.bars[id]
		if bar then bar.cfg.enabled = true SB.Apply(bar) SB.Overrides() end
	end
	function m:DisableBar(id)
		local bar = SB.bars[id]
		if bar then bar.cfg.enabled = false SB.Apply(bar) SB.Overrides() end
	end
	return m
end

function BT:GetModule(name)
	if self.modules[name] then return self.modules[name] end
	if name == "ActionBars" then return ActionBarsModule() end
	if name == "XPBar" then return BarModule("xp") end
	if name == "RepBar" then return BarModule("rep") end
	if name == "BagBar" then return BarModule("bags") end
	if name == "MicroMenu" then return BarModule("micro") end
	return nil
end

-- ------------------------------------------------------------------------------------------------
-- bars: a 1-pixel frame where the bar is placed (as Bartender4 keeps it), with the visible area from its
-- top-left corner (SetSize). Moved and sized like every ShaggyBars bar when unlocked.
-- ------------------------------------------------------------------------------------------------
local Proto = setmetatable({}, { __index = getmetatable(CreateFrame("Frame")).__index })
BT.Bar = { prototype = Proto }
BT.Bar.defaults = {
	alpha = 1, fadeout = false, fadeoutalpha = 0.1, fadeoutdelay = 0.2, clickthrough = false,
	visibility = { vehicleui = false, stance = {} },
	position = { scale = 1, growVertical = "DOWN", growHorizontal = "RIGHT" },
}

-- a Bartender4-style option object: parts add their settings with AddElement(group, key, option)
function Proto:GetOptionObject()
	local obj = { table = {
		general = { type = "group", name = "General", order = 1, args = {} },
		position = { type = "group", name = "Position", args = {} },
	} }
	function obj:AddElement(group, key, opt)
		self.table[group] = self.table[group] or { type = "group", name = group, args = {} }
		self.table[group].args[key] = opt
	end
	return obj
end

function Proto:LoadPosition()
	local pos = self.config.position or {}
	local s = pos.scale or 1
	self:SetScale(s)
	self:ClearAllPoints()
	if pos.point and pos.x then
		self:SetPoint(pos.point, UIParent, pos.point, pos.x / s, pos.y / s)
	else
		self:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
end

function Proto:SavePosition()
	local s = self:GetScale()
	local left, bottom = self:GetLeft(), self:GetBottom()
	if not left then return end
	local pos = self.config.position
	pos.point, pos.x, pos.y = "BOTTOMLEFT", left * s, bottom * s
end

function Proto:ApplyConfig(config)
	if config then self.config = config end
	self:LoadPosition()
	self:SetAlpha(self.config.alpha or 1)
	if self.config.enabled == false then self:Hide() else self:Show() end
end

function Proto:SetSize(w, h)
	self.overlay:SetWidth(math.max(1, w))
	self.overlay:SetHeight(math.max(1, h or w))
end
function Proto:Enable() self:Show() end
function Proto:Disable() self:Hide() end
function Proto:GetConfigScale() return self.config.position.scale or 1 end
function Proto:SetConfigScale(s) self.config.position.scale = s self:LoadPosition() end
function Proto:GetConfigAlpha() return self.config.alpha or 1 end
function Proto:SetConfigAlpha(a) self.config.alpha = a self:SetAlpha(a) end
function Proto:ControlClickThrough() end
function Proto:GetAnchor() return "TOPLEFT" end

function BT.Bar:Create(id, config, name)
	local bar = CreateFrame("Frame", "ShaggyBars" .. id, UIParent)
	setmetatable(bar, { __index = Proto })
	bar:SetWidth(1) bar:SetHeight(1)
	bar:SetMovable(true)
	bar.config = config
	config.position = config.position or {}
	local ov = CreateFrame("Frame", nil, bar)
	ov:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	ov:SetWidth(1) ov:SetHeight(1)
	bar.overlay = ov
	SB.RegisterModuleBar(bar, id, name)
	bar:LoadPosition()
	return bar
end

-- ------------------------------------------------------------------------------------------------
-- start them, once ShaggyBars' own bars exist
-- ------------------------------------------------------------------------------------------------
function SB.BuildModules()
	for _, m in ipairs(BT.order) do
		local ok, err = pcall(function()
			if m.OnInitialize then m:OnInitialize() end
			if m.enabledState then
				m:Enable()
			elseif m.OnEnable then
				-- a part that is off is still built (and hidden), so it is listed in the settings and can be switched on
				m:OnEnable()
				m:Disable()
			end
		end)
		if not ok then SB.Print(m.name .. ": " .. tostring(err)) end
	end
end
