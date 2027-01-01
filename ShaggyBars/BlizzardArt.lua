-- ShaggyBars: the Blizzard bar (new code by Shaggy)
local Bartender4 = ShaggyBars and ShaggyBars.BT
if not Bartender4 then return end
--[[
	The game's own action bar artwork behind your bars: the stone strip with its gryphons (or lions), in three
	layouts:
	  Classic      the whole strip (room for a bar on the left, bags and the menu on the right)
	  One bar      the left half only
	  Two bars     the left half twice, one above the other
	Each end can show a gryphon, a lion or nothing. "Fit action bars" puts Bar 1 (and Bar 2 for two bars) into the
	strip. The art is the game's own (Interface\MainMenuBar), read from the game's hidden bar so it always matches.
]]

local SB = ShaggyBars
local Bar = Bartender4.Bar.prototype

local ART = [[Interface\MainMenuBar\UI-MainMenuBar-Dwarf]]
-- the four 256 x 43 pieces of the strip (left to right), as the game cuts them from the art file
local PIECES = {
	{ 0, 1, 0.83203125, 1.0 },
	{ 0, 1, 0.58203125, 0.75 },
	{ 0, 1, 0.33203125, 0.5 },
	{ 0, 1, 0.08203125, 0.25 },
}
local CAPS = {
	GRYPHON = [[Interface\MainMenuBar\UI-MainMenuBar-EndCap-Dwarf]],
	LION = [[Interface\MainMenuBar\UI-MainMenuBar-EndCap-Human]],
}
local PIECE_W, PIECE_H = 256, 43

local defaults = { profile = Bartender4:Merge({
	enabled = false,
	layout = "CLASSIC",
	leftCap = "GRYPHON",
	rightCap = "GRYPHON",
}, Bartender4.Bar.defaults) }

local BlizzMod = Bartender4:NewModule("BlizzardArt")
local BlizzBar = setmetatable({}, { __index = Bar })

function BlizzMod:OnInitialize()
	self.db = Bartender4.db:RegisterNamespace("BlizzardArt", defaults)
	self:SetEnabledState(self.db.profile.enabled)
end

-- the game's own art for a piece, if its (hidden) bar has it
local function Piece(i)
	local t = _G["MainMenuBarTexture" .. (i - 1)]
	local file = t and t.GetTexture and t:GetTexture()
	if type(file) == "string" and t.GetTexCoord then
		local a, b, c, d, e, f, g, h = t:GetTexCoord()
		if a and h then return file, { a, e, b, d } end
	end
	return ART, PIECES[i]
end

function BlizzMod:OnEnable()
	if not self.bar then
		local bar = setmetatable(Bartender4.Bar:Create("BlizzardArt", self.db.profile, "Blizzard bar"), { __index = BlizzBar })
		self.bar = bar
		local holder = CreateFrame("Frame", "ShaggyBarsBlizzardArtHolder", bar)
		holder:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
		holder:SetFrameStrata("BACKGROUND")
		holder:SetFrameLevel(1)
		holder:EnableMouse(false)
		bar.holder = holder
		bar.tex = {}
		for i = 1, 8 do bar.tex[i] = holder:CreateTexture(nil, "ARTWORK") end
		bar.leftCap = holder:CreateTexture(nil, "OVERLAY")
		bar.rightCap = holder:CreateTexture(nil, "OVERLAY")
		for _, t in ipairs({ bar.leftCap, bar.rightCap }) do t:SetWidth(128) t:SetHeight(128) end
	end
	self.bar:Enable()
	self:ApplyConfig()
	-- the first time: centred on the bottom of the screen
	if not self.db.profile.position.point then self:Centre() end
end

function BlizzMod:ApplyConfig()
	if self.bar then self.bar:ApplyConfig() end
end

function BlizzBar:ApplyConfig(config)
	Bar.ApplyConfig(self, config)
	config = self.config
	local layout = config.layout or "CLASSIC"
	-- which pieces go where: { piece, column, row }
	local plan
	if layout == "ONEBAR" then plan = { { 1, 0, 0 }, { 2, 1, 0 } }
	elseif layout == "TWOBAR" then plan = { { 1, 0, 0 }, { 2, 1, 0 }, { 1, 0, 1 }, { 2, 1, 1 } }
	else plan = { { 1, 0, 0 }, { 2, 1, 0 }, { 3, 2, 0 }, { 4, 3, 0 } } end
	local cols, rows = 0, 0
	for _, p in ipairs(plan) do cols, rows = math.max(cols, p[2] + 1), math.max(rows, p[3] + 1) end
	local w, h = cols * PIECE_W, rows * PIECE_H
	self.holder:SetWidth(w) self.holder:SetHeight(h)
	self:SetSize(w, h)
	for i, t in ipairs(self.tex) do
		local p = plan[i]
		if p then
			local file, tc = Piece(p[1])
			t:SetTexture(file)
			t:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
			t:SetWidth(PIECE_W) t:SetHeight(PIECE_H)
			t:ClearAllPoints()
			t:SetPoint("BOTTOMLEFT", self.holder, "BOTTOMLEFT", p[2] * PIECE_W, p[3] * PIECE_H)
			t:Show()
		else
			t:Hide()
		end
	end
	-- the end pieces stand on the bottom corners, a quarter of their width over the strip
	local function Cap(t, which, side)
		local file = CAPS[which]
		if not file then t:Hide() return end
		t:SetTexture(file)
		if side == "RIGHT" then t:SetTexCoord(1, 0, 0, 1) else t:SetTexCoord(0, 1, 0, 1) end
		t:ClearAllPoints()
		if side == "RIGHT" then
			t:SetPoint("BOTTOMLEFT", self.holder, "BOTTOMRIGHT", -32, 0)
		else
			t:SetPoint("BOTTOMRIGHT", self.holder, "BOTTOMLEFT", 32, 0)
		end
		t:Show()
	end
	Cap(self.leftCap, config.leftCap, "LEFT")
	Cap(self.rightCap, config.rightCap, "RIGHT")
end

-- Bar 1 (and Bar 2 on two bars) into the strip: 36 px buttons 6 apart, 8 in from the left, 4 up, as the game has them
function BlizzMod:FitActionBars(quiet)
	if InCombatLockdown() then SB.Print("Blizzard bar - try again out of combat.") return end
	if not self.bar then return end
	local AB = Bartender4:GetModule("ActionBars", true)
	if not AB then return end
	local art = self.bar.holder
	local artScale = art:GetEffectiveScale()
	local rows = self.db.profile.layout == "TWOBAR" and 2 or 1
	for slot = 1, rows do
		if not AB.actionbars[slot] or not AB.actionbars[slot].config.enabled then AB:EnableBar(slot) end
		local bar = AB.actionbars[slot]
		if bar then
			if bar.SetButtons then bar:SetButtons(12) end
			bar:SetRows(1)
			bar:SetConfigScale(self.bar:GetConfigScale() or 1)
			bar:SetPadding(6)
			local b1 = bar.buttons and bar.buttons[1]
			if b1 and b1:GetLeft() and art:GetLeft() then
				local tx = (art:GetLeft() + 8) * artScale
				local ty = (art:GetBottom() + 4 + (slot - 1) * PIECE_H) * artScale
				local bs = bar:GetEffectiveScale()
				local dx = (tx - b1:GetLeft() * b1:GetEffectiveScale()) / bs
				local dy = (ty - b1:GetBottom() * b1:GetEffectiveScale()) / bs
				local left, top = bar:GetLeft(), bar:GetTop()
				bar:ClearAllPoints()
				bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + dx, top + dy)
				bar:SavePosition()
			end
		end
	end
	if quiet then return end
	SB.Print("Blizzard bar - action bars fitted. Lock your bars (/sbars lock) when done.")
end

-- centred on the bottom of the screen
function BlizzMod:Centre()
	if InCombatLockdown() or not self.bar then return end
	local pos = self.bar.config.position
	local s = pos.scale or 1
	local w = (self.bar.holder:GetWidth() or 1024) * s
	-- (a bar's place is that of its top left corner: the strip stands on the bottom edge, so that is its height up)
	pos.point, pos.x, pos.y = "BOTTOMLEFT", (UIParent:GetWidth() - w) / 2, (self.bar.holder:GetHeight() or 43) * s
	self.bar:LoadPosition()
	SB.UpdateMover(self.bar)
end

function BlizzMod:SetupOptions()
	if not self.options then
		self.optionobject = Bar:GetOptionObject()
		local function get(key) return function() return self.db.profile[key] end end
		local function set(key) return function(info, val) self.db.profile[key] = val self:ApplyConfig() end end
		local caps = { GRYPHON = "Gryphon", LION = "Lion", NONE = "None" }
		self.optionobject:AddElement("general", "layout", {
			type = "select", order = 10, name = "Layout",
			desc = "The whole strip, its left half, or the left half twice (two bars).",
			values = { CLASSIC = "Classic (whole strip)", ONEBAR = "One bar", TWOBAR = "Two bars" },
			get = get("layout"), set = function(info, val) set("layout")(info, val) self:Centre() end,
		})
		self.optionobject:AddElement("general", "leftCap", {
			type = "select", order = 11, name = "Left end", values = caps, get = get("leftCap"), set = set("leftCap"),
		})
		self.optionobject:AddElement("general", "rightCap", {
			type = "select", order = 12, name = "Right end", values = caps, get = get("rightCap"), set = set("rightCap"),
		})
		self.optionobject:AddElement("general", "fit", {
			type = "execute", order = 20, name = "Fit action bars",
			desc = "Move Bar 1 (and Bar 2 on two bars) into the strip. Out of combat only.",
			func = function() self:FitActionBars() end,
		})
		self.optionobject:AddElement("general", "centre", {
			type = "execute", order = 21, name = "Centre at the bottom",
			func = function() self:Centre() end,
		})
		self.options = { order = 103, type = "group", name = "Blizzard bar", desc = "The game's own action bar art" }
		Bartender4:RegisterBarOptions("BlizzardArt", self.options)
	end
	self.options.args = self.optionobject.table
end
