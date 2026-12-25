--[[
	ShaggyStats: the panel beside the character sheet. A heading for each part (click to fold it away), a line for
	each stat with its value at the right; point at a line for how it is made up. A small button at the top right
	of the character sheet puts the panel away and brings it back.
]]
local SS = ShaggyStats

local WIDTH, ROW_H, HEAD_H = 214, 16, 22
local WHITE8 = [[Interface\Buttons\WHITE8X8]]
local panel, toggle
local dirty = true

-- a row of a panel, made as needed and used again
local function Line(p, i)
	local l = p.lines[i]
	if l then return l end
	l = CreateFrame("Button", nil, p.content)
	l:SetWidth(WIDTH - 30)
	l.hl = l:CreateTexture(nil, "HIGHLIGHT")
	l.hl:SetTexture(WHITE8)
	l.hl:SetAllPoints()
	l.hl:SetVertexColor(1, 1, 1, 0.08)
	l.label = l:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	l.label:SetPoint("LEFT", 4, 0)
	l.label:SetJustifyH("LEFT")
	l.value = l:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	l.value:SetPoint("RIGHT", -4, 0)
	l.value:SetJustifyH("RIGHT")
	l.rule = l:CreateTexture(nil, "BACKGROUND")
	l.rule:SetTexture(WHITE8)
	l.rule:SetPoint("BOTTOMLEFT", 0, 1)
	l.rule:SetPoint("BOTTOMRIGHT", 0, 1)
	l.rule:SetHeight(1)
	l.rule:SetVertexColor(0.55, 0.42, 0.2, 0.6)
	l:SetScript("OnClick", function(self)
		if self.section then
			SS.Fold(self.section)
			p.again()
		end
	end)
	l:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if self.section then
			GameTooltip:SetText(self.title)
			GameTooltip:AddLine(SS.Folded(self.section) and "Click to open." or "Click to fold away.", 1, 1, 1)
		elseif self.row then
			GameTooltip:SetText(self.row[1] .. ": " .. (self.value:GetText() or ""))
			if self.row[3] then
				local ok, err = pcall(self.row[3], GameTooltip)
				if not ok then GameTooltip:AddLine(tostring(err), 1, 0.3, 0.3, true) end
			end
		end
		GameTooltip:Show()
	end)
	l:SetScript("OnLeave", function() GameTooltip:Hide() end)
	if ShaggySkin and ShaggySkin.Font then
		pcall(ShaggySkin.Font, l.label, 13, true)
		pcall(ShaggySkin.Font, l.value, 13, true)
	end
	p.lines[i] = l
	return l
end

function SS.FillPanel(p, sections)
	local n, y = 0, 0
	for _, sec in ipairs(sections) do
		if not sec.show or sec.show() then
			local folded = SS.Folded(sec.key)
			n = n + 1
			local h = Line(p, n)
			h.section, h.title, h.row = sec.key, sec.title, nil
			h:SetHeight(HEAD_H)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", 0, -y)
			h.label:SetText((folded and "+ " or "") .. sec.title)
			h.label:SetTextColor(1, 0.82, 0)
			h.value:SetText("")
			h.rule:Show()
			h:Show()
			y = y + HEAD_H
			if not folded then
				for _, row in ipairs(sec.rows) do
					if not row[4] or row[4]() then
						n = n + 1
						local l = Line(p, n)
						l.section, l.row = nil, row
						l:SetHeight(ROW_H)
						l:ClearAllPoints()
						l:SetPoint("TOPLEFT", 0, -y)
						l.label:SetText(row[1])
						l.label:SetTextColor(0.85, 0.8, 0.7)
						local ok, text, color = pcall(row[2])
						if not ok then text, color = "?", nil end
						l.value:SetText(text or "")
						color = color or { 1, 1, 1 }
						l.value:SetTextColor(color[1], color[2], color[3])
						l.rule:Hide()
						l:Show()
						y = y + ROW_H
					end
				end
				y = y + 4
			end
		end
	end
	for i = n + 1, #p.lines do p.lines[i]:Hide() end
	p.content:SetHeight(math.max(10, y))
	local scroll = p.scroll
	-- taller than the panel: the mouse wheel moves it
	local room = scroll:GetHeight() or 0
	local most = math.max(0, y - room)
	if (scroll:GetVerticalScroll() or 0) > most then scroll:SetVerticalScroll(most) end
	scroll.most = most
end

local function Fill()
	if not panel or not panel:IsShown() then return end
	dirty = false
	SS.FillPanel(panel, SS.SECTIONS)
end

-- The game's own two stat boxes under the model say less than the panel: they are put away for good, and the model
-- is made as tall as the frame it stands in, so that nothing is left empty above or below it.
local TALL, TALL_SHORT = 318, 302            -- (the whole frame; or down to the weapons only)
local tall = {}
-- model: the figure; doll: the page it stands on; over: the names of what stands on the model and stays over it
function SS.StretchModel(model, doll, names)
	if not model or not doll or tall[model] or not model.SetHeight then return end
	tall[model] = true
	local base = doll:GetFrameLevel() or 1
	-- the frame around the weapons is part of the window's picture and reaches up into the model: that piece of the
	-- picture (whichever one the game has loaded) is drawn once more, over the model
	local file
	for _, r in ipairs({ doll:GetRegions() }) do
		local t = r.IsObjectType and r:IsObjectType("Texture") and r:GetTexture()
		if type(t) == "string" and t:lower():find("charactertab%-bottomleft") then file = t end
	end
	model:SetHeight(file and TALL or TALL_SHORT)
	model:SetFrameLevel(base + 1)
	if file then
		local L, R, T, B = 113, 251, 380, 397     -- (in the window, from its top left corner; the picture starts at 0, 256)
		local over = CreateFrame("Frame", nil, doll)
		over:SetFrameLevel(base + 3)
		over:SetPoint("TOPLEFT", doll, "TOPLEFT", L, -T)
		over:SetWidth(R - L) over:SetHeight(B - T)
		local t = over:CreateTexture(nil, "ARTWORK")
		t:SetAllPoints()
		t:SetTexture(file)
		t:SetTexCoord(L / 256, R / 256, (T - 256) / 256, (B - 256) / 256)
	end
	for _, n in ipairs(names) do
		local f = rawget(_G, n)
		if f and f.SetFrameLevel then f:SetFrameLevel(base + 4) end
	end
end

local function PutBoxesAway()
	local own = rawget(_G, "CharacterAttributesFrame")
	if own then own:Hide() end
	-- (and each piece of it by name, in case the block as a whole does not go)
	for _, side in ipairs({ "Left", "Right" }) do
		local names = { "PlayerStatFrame" .. side .. "DropDown" }
		for i = 1, 6 do names[#names + 1] = "PlayerStatFrame" .. side .. i end
		for _, n in ipairs(names) do
			local f = rawget(_G, n)
			if f then f:Hide() end
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the model with the mouse, in place of the game's two turn buttons: hold the left button and pull left or right to
-- turn it, up or down for bigger or smaller; with the right button it is moved about; a right-click puts it back.
-- ------------------------------------------------------------------------------------------------
local ZOOM, STILL, START = 2, 4, 0.61        -- (STILL: a pull shorter than this is a click; START: how the game turns it)
local FAR, UP = -0.4, 0.1                    -- (a little further off and higher than the game has it: the feet stay clear of the buttons)
local function Pose(model, pose)
	model.rotation = pose.turn               -- (the game's own note of it)
	model:SetFacing(pose.turn)
	model:SetPosition(pose.zoom, pose.x, pose.y)
end
local function Mouse()
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	return x / s, y / s
end

local mouse = {}
-- far, up: where the figure stands at first. Gives back what puts it there again.
function SS.MouseModel(model, left, right, far, up)
	if not model or mouse[model] or not model.SetPosition then return mouse[model] end
	for _, name in ipairs({ left, right }) do
		local b = rawget(_G, name)
		if b then b:Hide() end
	end
	local pose = { turn = START, zoom = far, x = 0, y = up }
	local function Reset() pose.turn, pose.zoom, pose.x, pose.y = START, far, 0, up Pose(model, pose) end
	mouse[model] = Reset
	local pull = CreateFrame("Frame")
	pull:Hide()
	pull:SetScript("OnUpdate", function(self)
		if not IsMouseButtonDown(self.button) then self:Hide() return end
		local x, y = Mouse()
		local dx, dy = x - self.x, y - self.y
		if not self.on then
			if math.abs(dx) < STILL and math.abs(dy) < STILL then return end
			self.on = true
			self.x, self.y = x, y
			return
		end
		if dx == 0 and dy == 0 then return end
		self.x, self.y = x, y
		if self.button == "RightButton" then
			pose.x = math.max(-1.5, math.min(1.5, pose.x + dx * 0.006))
			pose.y = math.max(-1.5, math.min(1.5, pose.y + dy * 0.006))
		else
			pose.turn = (pose.turn + dx * 0.012) % (2 * math.pi)
			pose.zoom = math.max(-ZOOM, math.min(ZOOM, pose.zoom + dy * 0.012))
		end
		Pose(model, pose)
	end)
	model:EnableMouse(true)
	model:HookScript("OnMouseDown", function(_, button)
		-- (an item on the mouse is being put on: that is the game's)
		if (button ~= "LeftButton" and button ~= "RightButton") or (CursorHasItem and CursorHasItem()) then return end
		pull.button, pull.on = button, nil
		pull.x, pull.y = Mouse()
		pull:Show()
	end)
	model:HookScript("OnMouseUp", function(_, button)
		if pull.button ~= button then return end
		pull:Hide()
		if button == "RightButton" and not pull.on then Reset() end
	end)
	-- the game puts you into the model anew when your looks change: it keeps the way you turned it
	local again = CreateFrame("Frame")
	again:Hide()
	again:SetScript("OnUpdate", function(self) self:Hide() Pose(model, pose) end)
	for _, what in ipairs({ "SetUnit", "RefreshUnit" }) do
		if model[what] then hooksecurefunc(model, what, function() again:Show() end) end
	end
	model:HookScript("OnShow", function() again:Show() end)
	return Reset
end

local function Place()
	if not panel then return end
	if SS.DB().shown then panel:Show() Fill() else panel:Hide() end
	PutBoxesAway()
	local model = rawget(_G, "CharacterModelFrame")
	pcall(SS.StretchModel, model, rawget(_G, "PaperDollFrame"),
		{ "CharacterMainHandSlot", "CharacterSecondaryHandSlot", "CharacterRangedSlot", "CharacterAmmoSlot", "CharacterResistanceFrame", "GearManagerToggleButton" })
	SS.MouseModel(model, "CharacterModelFrameRotateLeftButton", "CharacterModelFrameRotateRightButton", FAR, UP)
	if toggle then toggle:SetText(SS.DB().shown and "<" or ">") end
end
SS.PanelRefresh = function() dirty = true Place() end

-- a panel beside one of the game's character windows; again() is called when a part is folded or opened
function SS.NewPanel(name, parent, window, heading, again)
	local p = CreateFrame("Frame", name, parent)
	p.lines, p.again = {}, again
	p:SetWidth(WIDTH) p:SetHeight(424)
	-- beside the sheet: the game's character window is drawn with an empty strip down its right side
	p:SetPoint("TOPLEFT", window, "TOPRIGHT", -34, -14)
	p:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	p:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	p:EnableMouse(true)
	local title = p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title.skinSize = 16
	title:SetPoint("TOPLEFT", 14, -12)
	title:SetText(heading)
	local scroll = CreateFrame("ScrollFrame", name .. "Scroll", p)
	scroll:SetPoint("TOPLEFT", 12, -34)
	scroll:SetPoint("BOTTOMRIGHT", -12, 10)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetWidth(WIDTH - 30) content:SetHeight(10)
	scroll:SetScrollChild(content)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local at = (self:GetVerticalScroll() or 0) - delta * ROW_H * 3
		self:SetVerticalScroll(math.max(0, math.min(self.most or 0, at)))
	end)
	p.scroll, p.content = scroll, content
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, p) end
	return p
end

-- the small button that puts a panel away and brings it back
function SS.NewToggle(name, parent, window, shown, click)
	local b = CreateFrame("Button", name, parent, "UIPanelButtonTemplate")
	b:SetWidth(22) b:SetHeight(20)
	-- (at the bottom right, beside the weapons: the top right corner is the game's equipment manager button)
	b:SetPoint("TOPRIGHT", window, "TOPRIGHT", -44, -405)
	b:SetFrameLevel((parent:GetFrameLevel() or 1) + 5)
	b:SetScript("OnClick", click)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("ShaggyStats")
		GameTooltip:AddLine(shown() and "Put the stats panel away." or "Show every stat in a panel beside the sheet.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

local function Create()
	if panel or not PaperDollFrame then return end
	panel = SS.NewPanel("ShaggyStatsPanel", PaperDollFrame, CharacterFrame, "Stats", function() SS.PanelRefresh() end)
	toggle = SS.NewToggle("ShaggyStatsToggle", PaperDollFrame, CharacterFrame, function() return SS.DB().shown end, function()
		local db = SS.DB()
		db.shown = not db.shown
		Place()
	end)

	PaperDollFrame:HookScript("OnShow", function() dirty = true Place() end)
	-- what changes a stat: read again a moment later, and only while the panel is on show
	local wait = 0
	panel:SetScript("OnUpdate", function(self, e)
		wait = wait + e
		if wait < 0.3 then return end
		wait = 0
		if dirty then Fill() end
	end)
	Place()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "UNIT_STATS", "UNIT_ATTACK_POWER", "UNIT_RANGED_ATTACK_POWER", "UNIT_DAMAGE", "UNIT_RANGEDDAMAGE",
	"UNIT_ATTACK_SPEED", "UNIT_RESISTANCES", "UNIT_AURA", "UNIT_INVENTORY_CHANGED", "UNIT_MAXHEALTH", "UNIT_MAXMANA", "UNIT_DEFENSE",
	"COMBAT_RATING_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_DAMAGE_DONE_MODS",
	"PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED" }) do
	ev:RegisterEvent(e)
end
ev:SetScript("OnEvent", function(self, event, unit)
	if event == "PLAYER_LOGIN" then
		SS.DB() SS.Char()
		Create()
	elseif not unit or unit == "player" or event == "COMBAT_RATING_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
		dirty = true
	end
end)
