--[[
	ShaggyBars: the settings window (/sbars config, or "Open" in ShaggyHub). In the Shaggy look.
	Left: every bar. Right: the chosen bar's settings (and for the Diablo parts, their own settings).
	(At the bottom of the list: Setup, the guide and the way back to the default; Setup.lua.)
	Top: lock / unlock, key binding, cooldown numbers, range colours, macro names, key text.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor = math.floor

local H = {}           -- skin hook (as in the other Shaggy addons)
SB.Skin = H
local skinList = {}
local function Skinnable(kind, obj, size)
	if kind == "text" then obj.skinSize = size or 14 end
	skinList[#skinList + 1] = { kind, obj }
	if H.skin then pcall(H.skin, kind, obj, true) end
	return obj
end
function H.SetSkin(fn)
	if H.skin == fn then return end
	local old = H.skin
	H.skin = fn
	if old then for _, e in ipairs(skinList) do pcall(old, e[1], e[2], false) end end
	if fn then for _, e in ipairs(skinList) do pcall(fn, e[1], e[2], true) end end
end
function H.Plain(kind, f)
	if kind == "window" then
		f:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		f:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	elseif kind == "panel" then
		f:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		f:SetBackdropColor(0, 0, 0, 0.5)
		f:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
	end
end

local frame, list, pane, selected
local LIST_ROWS, ROW_H = 20, 18

local function Button(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return Skinnable("button", b)
end

local function Check(parent, label, get, set, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c.label = Skinnable("text", c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 13)
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 1)
	c.label:SetText(label)
	c.get, c.set = get, set
	c:SetScript("OnShow", function(self) self:SetChecked(self.get() and true or false) end)
	c:SetScript("OnClick", function(self) self.set(self:GetChecked() and true or false) end)
	if tip then
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:SetText(label) GameTooltip:AddLine(tip, 1, 1, 1, true) GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return c
end

-- ------------------------------------------------------------------------------------------------
-- the right pane: rebuilt for each bar. Widgets come from pools so nothing leaks.
-- ------------------------------------------------------------------------------------------------
local pools = { check = {}, slider = {}, button = {}, text = {}, edit = {} }
local edits = 0
local used = {}
local sliders = 0

local function Take(kind)
	local p = pools[kind]
	for _, w in ipairs(p) do if not w.inUse then w.inUse = true used[#used + 1] = w w:Show() return w end end
	local w
	if kind == "check" then
		w = Check(pane, "", function() end, function() end)
	elseif kind == "slider" then
		sliders = sliders + 1
		w = CreateFrame("Slider", "ShaggyBarsOptionSlider" .. sliders, pane, "OptionsSliderTemplate")
		w:SetWidth(200) w:SetHeight(16)
		w.text = _G[w:GetName() .. "Text"]
		-- (in the look of the rest of the window from the start, also for a slider made after the window opened)
		if w.text then Skinnable("text", w.text, 13) end
		_G[w:GetName() .. "Low"]:SetText("") _G[w:GetName() .. "High"]:SetText("")
		w:SetScript("OnValueChanged", function(self, v)
			if self.busy then return end
			v = floor(v / self.step + 0.5) * self.step
			self.text:SetText(self.label .. ": " .. (self.fmt and self.fmt(v) or v))
			self.set(v)
		end)
	elseif kind == "button" then
		w = Button(pane, "", 160, function(self) if self.click then self.click(self) end end)
	elseif kind == "edit" then
		-- a label and a box to type in (a spell dropped on it from the spellbook is written in)
		edits = edits + 1
		w = CreateFrame("Frame", nil, pane)
		w:SetWidth(340) w:SetHeight(22)
		w.label = Skinnable("text", w:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 13)
		w.label:SetPoint("LEFT", 0, 0)
		w.label:SetWidth(118)
		w.label:SetJustifyH("LEFT")
		local eb = CreateFrame("EditBox", "ShaggyBarsOptionEdit" .. edits, w, "InputBoxTemplate")
		eb:SetPoint("LEFT", 126, 0)
		eb:SetWidth(200) eb:SetHeight(20)
		eb:SetAutoFocus(false)
		eb:SetMaxLetters(250)
		w.box = eb
		local function Save(self)
			if w.set and self:GetText() ~= (w.get() or "") then w.set(self:GetText()) end
		end
		local function Drop(self)
			local kind, id, book = GetCursorInfo()
			if kind ~= "spell" then return false end
			local name = GetSpellName and GetSpellName(id, book or "spell")
			if not name then return false end
			ClearCursor()
			self:SetText(name)
			Save(self)
			self:ClearFocus()
			return true
		end
		eb:SetScript("OnEnterPressed", function(self) Save(self) self:ClearFocus() end)
		eb:SetScript("OnEditFocusLost", Save)
		eb:SetScript("OnEscapePressed", function(self) self:SetText(w.get() or "") self:ClearFocus() end)
		eb:SetScript("OnReceiveDrag", Drop)
		eb:SetScript("OnMouseDown", function(self) if not Drop(self) then self:SetFocus() end end)
	else
		w = Skinnable("text", pane:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 13)
		w:SetJustifyH("LEFT")
		w:SetWidth(330)
	end
	w.inUse = true
	p[#p + 1] = w
	used[#used + 1] = w
	return w
end

local function ClearPane()
	for _, w in ipairs(used) do w.inUse = false w:Hide() w:ClearAllPoints() end
	wipe(used)
end

local y
local function Place(w, h, x)
	w:SetPoint("TOPLEFT", pane, "TOPLEFT", x or 10, y)
	y = y - h
end

local function AddText(text, color)
	local t = Take("text")
	t:SetText((color or "") .. text)
	Place(t, math.max(16, (t:GetStringHeight() or 12) + 6))
end

-- (ticks are used again for other pages: what one says when pointed at is set each time)
local function CheckTipShow(self)
	if not self.tipText then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT") GameTooltip:SetText(self.tipTitle or "") GameTooltip:AddLine(self.tipText, 1, 1, 1, true) GameTooltip:Show()
end
local function CheckTipHide() GameTooltip:Hide() end
local function CheckTip(c, label, tip)
	c.tipTitle, c.tipText = label, tip
	c:SetScript("OnEnter", CheckTipShow)
	c:SetScript("OnLeave", CheckTipHide)
end

local function AddCheck(label, get, set, tip)
	local c = Take("check")
	c.label:SetText(label)
	CheckTip(c, label, tip)
	c.get, c.set = get, set
	c:SetChecked(get() and true or false)
	-- (long words go on in a second line)
	c.label:SetJustifyH("LEFT")
	c.label:SetWidth(306)
	local more = math.max(0, math.ceil((c.label:GetStringHeight() or 12) - 16))
	y = y - more / 2
	Place(c, 24 + more / 2)
end

local function AddSlider(label, minV, maxV, step, get, set, fmt)
	local s = Take("slider")
	s.label, s.step, s.set, s.fmt = label, step, set, fmt
	s.busy = true
	s:SetMinMaxValues(minV, maxV)
	s:SetValueStep(step)
	s:SetValue(get() or minV)
	s.busy = false
	local v = get() or minV
	s.text:SetText(label .. ": " .. (fmt and fmt(v) or v))
	y = y - 12
	Place(s, 30, 14)
end

local function AddButton(label, click, w, look)
	local b = Take("button")
	b:SetText(label)
	b:SetWidth(w or 170)
	b.click = click
	-- (buttons are used again for other pages: the look is set each time)
	if ShaggySkin and ShaggySkin.ButtonLook then ShaggySkin.ButtonLook(b, look) end
	Place(b, 28)
end

local function AddEdit(label, get, set)
	local e = Take("edit")
	e.label:SetText(label)
	e.get, e.set = get, set
	e.box:SetText(get() or "")
	e.box:SetCursorPosition(0)
	Place(e, 24)
end

local function Pct(v) return floor(v * 100 + 0.5) .. "%" end

-- the Diablo parts bring their own settings (written as option tables): shown here
local function Value(v, info) if type(v) == "function" then return v(info) end return v end

-- ticks two side by side (a part asks for it with width = "half"): a long list of them stays short
local halfOpen = false
local function EndHalf() if halfOpen then halfOpen = false y = y - 24 end end
local function AddCheckHalf(label, get, set, tip)
	local c = Take("check")
	c.label:SetText(label)
	c.label:SetJustifyH("LEFT")
	c.label:SetWidth(140)
	c.get, c.set = get, set
	CheckTip(c, label, tip)
	c:SetChecked(get() and true or false)
	c:SetPoint("TOPLEFT", pane, "TOPLEFT", halfOpen and 180 or 10, y)
	if halfOpen then y = y - 24 end
	halfOpen = not halfOpen
end

local function AddOptions(args, depth)
	if type(args) ~= "table" then return end
	local keys = {}
	for k, o in pairs(args) do if type(o) == "table" then keys[#keys + 1] = k end end
	table.sort(keys, function(a, b) return (args[a].order or 100) < (args[b].order or 100) end)
	for _, k in ipairs(keys) do
		local o = args[k]
		local info = { k, option = o }
		-- "position" and "enabled" are on every pane already (Position, and the On tick)
		if not Value(o.hidden, info) and k ~= "position" and k ~= "enabled" then
			local name = Value(o.name, info) or k
			if not (o.type == "toggle" and o.width == "half") then EndHalf() end
			if o.type == "toggle" and o.width == "half" then
				AddCheckHalf(name, function() return o.get and o.get(info) end, function(v)
					if o.set then o.set(info, v) end
					SB.RefreshPane()
				end, Value(o.desc, info))
			elseif o.type == "toggle" then
				AddCheck(name, function() return o.get and o.get(info) end, function(v)
					if o.set then o.set(info, v) end
					SB.RefreshPane()
				end, Value(o.desc, info))
			elseif o.type == "range" then
				AddSlider(name, o.min or o.softMin or 0, o.max or o.softMax or 1, o.step or o.bigStep or 0.05,
					function() return o.get and o.get(info) end, function(v) if o.set then o.set(info, v) end end,
					o.isPercent and Pct or nil)
			elseif o.type == "select" then
				local values = Value(o.values, info) or {}
				local opts = {}
				for vk, vn in pairs(values) do opts[#opts + 1] = { vk, vn } end
				table.sort(opts, function(a, b) return tostring(a[2]) < tostring(b[2]) end)
				local cur = o.get and o.get(info)
				local label
				for _, e in ipairs(opts) do if e[1] == cur then label = e[2] end end
				AddButton(name .. ": " .. tostring(label or cur or "?"), function()
					local now = o.get and o.get(info)
					local idx = 1
					for i, e in ipairs(opts) do if e[1] == now then idx = i % #opts + 1 end end
					if opts[idx] and o.set then o.set(info, opts[idx][1]) end
					SB.RefreshPane()
				end, 300)
			elseif o.type == "execute" then
				AddButton(name, function() if o.func then o.func(info) end SB.RefreshPane() end, 220)
			elseif o.type == "description" then
				AddText(name, "|cffaaaaaa")
			elseif o.type == "header" then
				AddText(name, "|cffffd100")
			elseif o.type == "group" and depth < 3 then
				if o.inline or depth > 0 then AddText(name, "|cffffd100") end
				AddOptions(o.args, depth + 1)
			end
		end
	end
	EndHalf()
end

-- ------------------------------------------------------------------------------------------------
-- position: where the bar's middle is, counted from the middle of the screen, with buttons to centre it,
-- nudge it a pixel at a time, or put it back
-- ------------------------------------------------------------------------------------------------
-- the part of the screen the bar covers, in its own scale (a Diablo part is a 1x1 frame with its look on an overlay)
local function Extent(bar)
	local left, top = bar:GetLeft(), bar:GetTop()
	if not left or not top then return nil end
	local w, h = bar:GetWidth() or 1, bar:GetHeight() or 1
	if bar.module and bar.overlay then
		w, h = math.max(1, bar.overlay:GetWidth() or 1), math.max(1, bar.overlay:GetHeight() or 1)
	end
	return left, top, w, h, bar:GetScale() or 1
end

local function GetMiddle(bar)
	local left, top, w, h, sc = Extent(bar)
	if not left then return 0, 0 end
	local uw, uh = UIParent:GetWidth(), UIParent:GetHeight()
	return floor((left + w / 2) * sc - uw / 2 + 0.5), floor((top - h / 2) * sc - uh / 2 + 0.5)
end

local function SetMiddle(bar, mx, my)
	if InCombatLockdown() then SB.Print("not in combat.") return end
	local left, top, w, h, sc = Extent(bar)
	if not left then return end
	local uw, uh = UIParent:GetWidth(), UIParent:GetHeight()
	left = (uw / 2 + mx) / sc - w / 2
	top = (uh / 2 + my) / sc + h / 2
	if bar.module then
		local pos = bar.config.position
		pos.point, pos.x, pos.y = "BOTTOMLEFT", left * sc, (top - 1) * sc
		bar:LoadPosition()
	else
		local cfg = bar.cfg
		cfg.p, cfg.rp, cfg.x, cfg.y = "TOPLEFT", "BOTTOMLEFT", left, top
		SB.Place(bar)
	end
	SB.UpdateMover(bar)
end

-- four small buttons in a row
local function AddNudges(bar)
	local moves = { { "<", -1, 0 }, { ">", 1, 0 }, { "^", 0, 1 }, { "v", 0, -1 } }
	for i, m in ipairs(moves) do
		local b = Take("button")
		b:SetText(m[1])
		b:SetWidth(56)
		b.click = function()
			local x, yy = GetMiddle(bar)
			SetMiddle(bar, x + m[2], yy + m[3])
			SB.RefreshPane()
		end
		b:SetPoint("TOPLEFT", pane, "TOPLEFT", 10 + (i - 1) * 62, y)
	end
	y = y - 28
end

-- as Bartender4's bar settings: how see-through it is, and when it hides
local function AddLook(bar)
	local cfg = bar.cfg
	AddSlider("Opacity", 0.1, 1, 0.05, function() return cfg.alpha or 1 end, function(v) cfg.alpha = v SB.Fade(bar) end, Pct)
	if not bar.visOK then return end
	AddText("Hide the bar", "|cffffd100")
	for _, d in ipairs(SB.HIDES) do
		AddCheck(d[3], function() return type(cfg.hide) == "table" and cfg.hide[d[1]] end, function(v)
			cfg.hide = type(cfg.hide) == "table" and cfg.hide or {}
			cfg.hide[d[1]] = v or nil
			if InCombatLockdown() then SB.Print("the change is made when combat ends.") end
			SB.Visibility(bar)
		end)
	end
end

local function AddPosition(bar, reset)
	AddText("Position", "|cffffd100")
	local uw, uh = floor(UIParent:GetWidth() / 2), floor(UIParent:GetHeight() / 2)
	AddSlider("Across (from the middle)", -uw, uw, 1, function() return (GetMiddle(bar)) end,
		function(v) local _, my = GetMiddle(bar) SetMiddle(bar, v, my) end)
	AddSlider("Up / down (from the middle)", -uh, uh, 1, function() return select(2, GetMiddle(bar)) end,
		function(v) local mx = GetMiddle(bar) SetMiddle(bar, mx, v) end)
	AddText("Move one pixel:")
	AddNudges(bar)
	AddButton("Centre across", function() local _, my = GetMiddle(bar) SetMiddle(bar, 0, my) SB.RefreshPane() end, 220)
	AddButton("Centre up / down", function() local mx = GetMiddle(bar) SetMiddle(bar, mx, 0) SB.RefreshPane() end, 220)
	if reset then AddButton("Back to its default place", reset, 220) end
end

local function ShowCooldowns()
	local db, c = SB.DB(), SB.CD()
	AddText("Cooldown numbers", "|cffffd100")
	if SB.omnicc then AddText("OmniCC is loaded, so these stay off.", "|cffff8040") end
	AddCheck("Numbers on cooldowns", function() return db.cooldownText end, function(v) db.cooldownText = v SB.CooldownsChanged() end,
		"The time left, written on the icon.")
	AddCheck("On every cooldown in the game", function() return c.everywhere end, function(v) c.everywhere = v SB.CooldownsChanged() end,
		"Bags, the pet bar, other addons' buttons and frames too. Off: only the ShaggyBars action buttons.")
	AddCheck("Flash when one is done", function() return c.flash end, function(v) c.flash = v end)
	AddSlider("Shortest cooldown shown", 1.5, 10, 0.5, function() return c.minDuration end, function(v) c.minDuration = v end,
		function(v) return v .. " s" end)
	AddSlider("Tenths of a second below", 0, 10, 1, function() return c.tenths end, function(v) c.tenths = v end,
		function(v) return v .. " s" end)
	AddSlider("Text size", 0.6, 1.6, 0.05, function() return c.scale end, function(v) c.scale = v SB.CooldownsChanged() end, Pct)
	AddSlider("Smallest icon with a number", 10, 40, 1, function() return c.minSize end, function(v) c.minSize = v SB.CooldownsChanged() end,
		function(v) return v .. " px" end)
end

local function ShowSetup()
	AddText("Setup", "|cffffd100")
	AddText("A guide through the big choices, with a picture of each: the art behind the action bars, orbs, target bar, nameplates, group health bars, cast bars, the look of the game's windows and the extras.", "|cffaaaaaa")
	AddButton("Start the setup", function() frame:Hide() SB.SetupOpen() end, 200)
	y = y - 12
	AddText("Default", "|cffffd100")
	AddText("Sets everything in ShaggyBars back to how it comes: the bars and frames of this character, and the looks and ticks that all your characters share. You are asked first. Your key bindings and the spells for clicks on the heal frames stay. The interface reloads.", "|cffaaaaaa")
	AddButton("Default", function() SB.SetupDefault() end, 200)
	-- (the three skin setups - Setup.lua, SB.SetupUse - have no buttons here any more: kept for later)
end

local function ShowOverlay()
	AddText("Overlay", "|cffffd100")
	AddText("The Diablo look for the rest of the game. Each part switches on or off at once.", "|cffaaaaaa")
	for _, p in ipairs(SB.OverlayParts) do
		AddCheck(p[2], function() return SB.OverlayGet(p[1]) end, function(v) SB.OverlaySet(p[1], v) end, p[3])
	end
	AddText("Window tone", "|cffffd100")
	for _, name in ipairs(SB.OverlayTones) do
		local label = name:sub(1, 1):upper() .. name:sub(2)
		if SB.OverlayTone() == name then label = "> " .. label .. " <" end
		AddButton(label, function() SB.OverlayTone(name) SB.RefreshPane() end, 160)
	end
	AddText("Buttons of the Shaggy windows", "|cffffd100")
	for _, l in ipairs(SB.OverlayButtonLooks) do
		AddButton(SB.OverlayButtons() == l[1] and "> " .. l[2] .. " <" or l[2], function() SB.OverlayButtons(l[1]) SB.RefreshPane() end, 160, l[1])
	end
	AddText("A new font file needs one full restart of the game before the title font shows.", "|cffaaaaaa")
end

-- the Escape (game) menu in the Diablo look: all of its settings on one page
local function ShowEscMenu()
	AddText("Diablo Esc Menu", "|cffffd100")
	AddText("The game's Escape menu with large Diablo buttons on worn stone.", "|cffaaaaaa")
	AddCheck("On", function() return SB.EscMenu() end, function(v) SB.EscMenu(v) SB.RefreshPane() end,
		"Switching it off takes a /reload before the game's own menu is back.")
	if not SB.EscMenu() then return end
	AddSlider("Size", 0.5, 1.5, 0.05, function() return SB.EscMenuSize() end, function(v) SB.EscMenuSize(v) end, Pct)
	AddSlider("Stone and scratches", 0, 1, 0.05, function() return SB.MenuStone() or 0.15 end, function(v) SB.MenuStone(v) end, Pct)
	AddText("Press Escape to see it while you change these.", "|cffaaaaaa")
end

local function ShowBarInner(bar)
	ClearPane()
	halfOpen = false
	y = -10
	if not bar then AddText("Pick a bar on the left.") return end
	if bar.escEntry then ShowEscMenu() return end
	if bar.setupEntry then ShowSetup() return end
	if bar.overlayEntry then ShowOverlay() return end
	if bar.cdEntry then ShowCooldowns() return end
	local cfg = bar.cfg
	AddText(bar.label, "|cffffd100")
	if bar.module then
		local m = bar.module
		if m.SetupOptions then pcall(m.SetupOptions, m) end
		AddCheck("On", function() return m:IsEnabled() end, function(v) m:ToggleModule(nil, v) SB.UpdateMover(bar) end)
		local opts = m.optionstable or (m.options and m.options.args)
		if opts then
			local ok, err = pcall(AddOptions, opts, 0)
			if not ok then AddText("(settings: " .. tostring(err) .. ")", "|cffff5555") end
		end
		if bar.config and bar.config.position and bar.SetConfigScale then
			AddSlider("Size", 0.4, 2, 0.05, function() return bar.config.position.scale or 1 end, function(v)
				if InCombatLockdown() then return end
				bar:SetConfigScale(v)
				SB.UpdateMover(bar)
			end, Pct)
		end
		AddLook(bar)
		AddPosition(bar)
		return
	end
	AddCheck("On", function() return cfg.enabled ~= false end, function(v)
		cfg.enabled = v
		SB.Apply(bar)
		SB.Overrides()
		SB.UpdateMover(bar)
	end)
	if bar.styleChoice then
		local what = bar.id == "xp" and "XP" or "reputation"
		AddText("Which bar", "|cffffd100")
		local function Pick(style) cfg.style = style if SB.XPStyleChanged then SB.XPStyleChanged() end SB.RefreshPane() end
		AddCheck("Diablo bar (in the Diablo bar's groove)", function() return cfg.style ~= "blizzard" end, function() Pick("diablo") end,
			"Shows the " .. what .. " in the groove along the top of the Diablo bar. With the Diablo bar or its groove off, it shows as its own bar with the Diablo look.")
		AddCheck("Blizzard bar (its own bar)", function() return cfg.style == "blizzard" end, function() Pick("blizzard") end,
			"Shows the " .. what .. " as its own bar with the game's look. Move it and size it like any other bar.")
	end
	-- a part with settings of its own (the heal frames)
	if bar.ExtraOptions then
		bar:ExtraOptions({ Text = AddText, Check = AddCheck, Slider = AddSlider, Button = AddButton, Edit = AddEdit,
			Refresh = function() if SB.RefreshPane then SB.RefreshPane() end end })
	end
	local function Relayout() if InCombatLockdown() then return end if bar.Layout then bar:Layout() end SB.Place(bar) SB.UpdateMover(bar) end
	AddSlider("Size", 0.4, 2, 0.05, function() return cfg.scale or 1 end, function(v) cfg.scale = v Relayout() end, Pct)
	AddSlider("Out of combat", 0, 1, 0.05, function() return cfg.fade or 1 end, function(v) cfg.fade = v SB.Fade(bar) SB.UpdateMover(bar) end, Pct)
	if bar.buttons then
		AddSlider("Buttons", 1, 12, 1, function() return cfg.buttons or 12 end, function(v) cfg.buttons = v Relayout() end)
	end
	if bar.perRowMax then
		AddSlider("Buttons per row", 1, 12, 1, function() return cfg.perRow or 12 end, function(v) cfg.perRow = v Relayout() end)
		AddSlider("Spacing", -4, 20, 1, function() return cfg.padding or 2 end, function(v) cfg.padding = v Relayout() end)
		-- (the frame around each aura, stance or form: the icon keeps its size)
		if bar.Frames then AddSlider("Frame size", 0.8, 1.5, 0.02, function() return cfg.frame or 1 end, function(v) cfg.frame = v bar.Frames() end, Pct) end
	end
	if bar.buttons then
		AddCheck("Show empty slots", function() return cfg.showgrid end, function(v) cfg.showgrid = v SB.RefreshAll() end)
	end
	AddLook(bar)
	if cfg.width then
		AddSlider("Width", 60, 1400, 10, function() return cfg.width end, function(v) cfg.width = v Relayout() end)
		AddSlider("Height", 4, 40, 1, function() return cfg.height end, function(v) cfg.height = v Relayout() end)
	end
	AddPosition(bar, function()
		local def = (SB.LayoutBar and SB.LayoutBar(bar.id)) or SB.defaults[bar.id]
		if def and not InCombatLockdown() then
			cfg.p, cfg.rp, cfg.x, cfg.y = def.p, def.rp, def.x, def.y
			SB.Place(bar)
			SB.UpdateMover(bar)
			SB.RefreshPane()
		end
	end)
end

-- the pane scrolls: its height follows what was put in it
local function ShowBar(bar)
	ShowBarInner(bar)
	if not pane or not pane.scroll then return end
	local view = pane.scroll:GetHeight() or 0
	pane:SetHeight(math.max(view, -y + 10))
	pane.scroll:UpdateScrollChildRect()
	local maxV = pane.scroll:GetVerticalScrollRange() or 0
	if (pane.scroll:GetVerticalScroll() or 0) > maxV then pane.scroll:SetVerticalScroll(maxV) end
end

function SB.RefreshPane()
	if frame and frame:IsShown() then
		-- options that change layouts can change what is shown: build the pane again
		ShowBar(selected)
	end
end

-- ------------------------------------------------------------------------------------------------
-- the bar list
-- ------------------------------------------------------------------------------------------------
local entries = {}
local OVERLAY_ENTRY = { label = "Overlay", overlayEntry = true, cfg = {} }
local SETUP_ENTRY = { label = "Setup", setupEntry = true, cfg = {} }
local CD_ENTRY = { label = "Cooldown numbers", cdEntry = true, cfg = {} }
-- (grey in the list while it is off, as a bar is)
local ESC_ENTRY = { label = "Diablo Esc Menu", escEntry = true, cfg = setmetatable({}, { __index = function(_, k)
	if k == "enabled" then return SB.EscMenu and SB.EscMenu() or false end
end }) }
local function BuildList()
	wipe(entries)
	for _, bar in ipairs(SB.order) do if not bar.noList then entries[#entries + 1] = bar end end
	-- not a bar either: the Escape menu in the Diablo look (DiabloArt.lua)
	if SB.EscMenu then entries[#entries + 1] = ESC_ENTRY end
	-- not a bar: the Diablo look for the rest of the game (Overlay.lua)
	if SB.CD then entries[#entries + 1] = CD_ENTRY end
	if SB.OverlayParts then entries[#entries + 1] = OVERLAY_ENTRY end
	-- by name, from A to Z; a number in a name counts as a number ("Action bar 2" before "Action bar 10")
	for _, e in ipairs(entries) do
		e.sortKey = (e.label or ""):lower():gsub("%d+", function(n) return ("%05d"):format(tonumber(n)) end)
	end
	table.sort(entries, function(x, y) return x.sortKey < y.sortKey end)
	-- (Setup is not one of them: it stays at the bottom)
	if SB.SetupOpen then entries[#entries + 1] = SETUP_ENTRY end
end

local function RefreshList()
	local offset = FauxScrollFrame_GetOffset(list.scroll)
	for i = 1, LIST_ROWS do
		local r, bar = list.rows[i], entries[i + offset]
		r.bar = bar
		if bar then
			local off = bar.cfg.enabled == false or (bar.module and not bar.module:IsEnabled())
			r.text:SetText((bar == selected and "|cffffd100" or (off and "|cff888888" or "|cffffffff")) .. bar.label .. "|r")
			r:Show()
		else
			r:Hide()
		end
	end
	FauxScrollFrame_Update(list.scroll, #entries, LIST_ROWS, ROW_H)
end

local function Create()
	frame = CreateFrame("Frame", "ShaggyBarsOptions", UIParent)
	frame:SetWidth(600) frame:SetHeight(LIST_ROWS * ROW_H + 120)
	frame:SetPoint("CENTER", 0, 40)
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	H.Plain("window", frame)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	tinsert(UISpecialFrames, "ShaggyBarsOptions")
	local title = Skinnable("text", frame:CreateFontString(nil, "ARTWORK", "GameFontNormal"), 16)
	title:SetPoint("TOPLEFT", 14, -12)
	title:SetText("ShaggyBars")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	local lock = Button(frame, "Unlock bars", 120, function(self)
		SB.ToggleLock()
		self:SetText(SB.Unlocked() and "Lock bars" or "Unlock bars")
	end)
	lock:SetPoint("TOPLEFT", 12, -36)
	frame.lock = lock
	local bind = Button(frame, "Key binding", 110, function() frame:Hide() SB.BindMode() end)
	bind:SetPoint("LEFT", lock, "RIGHT", 6, 0)
	local db = SB.DB()
	local c1 = Check(frame, "Cooldown numbers", function() return db.cooldownText end, function(v) db.cooldownText = v SB.RefreshAll() end,
		"Seconds left on each button (off by itself when OmniCC is loaded).")
	c1:SetPoint("LEFT", bind, "RIGHT", 10, 0)
	local c2 = Check(frame, "Range colours", function() return db.rangeColor end, function(v) db.rangeColor = v SB.RefreshAll() end,
		"Red icons when the target is out of range.")
	c2:SetPoint("LEFT", c1.label, "RIGHT", 8, -1)
	local c3 = Check(frame, "Macro names", function() return db.macroText end, function(v) db.macroText = v SB.RefreshAll() end)
	c3:SetPoint("TOPLEFT", lock, "BOTTOMLEFT", 0, -2)
	local c4 = Check(frame, "Key text", function() return db.hotkeyText end, function(v) db.hotkeyText = v SB.RefreshAll() end)
	c4:SetPoint("LEFT", c3.label, "RIGHT", 8, -1)
	local c5 = Check(frame, "Snapping", function() return db.snap end, function(v) db.snap = v end,
		"While the bars are unlocked: a bar dropped close to another bar, or to the screen's edges or middle, lines up with it. Hold Shift while dropping to place it freely.")
	c5:SetPoint("LEFT", c4.label, "RIGHT", 8, -1)
	local c6 = Check(frame, "Lock bars during combat", function() return db.combatLock end,
		function(v)
			db.combatLock = v and true or false
			if InCombatLockdown() then SB.Print("the change is made when combat ends.") elseif SB.CombatDrag then SB.CombatDrag() end
		end,
		"On: spells cannot be dragged on or off the bars in a fight. Off: they can (with the game's Lock ActionBars on, hold its key as usual), and bars you had unlocked are unlocked again after the fight. Moving the bars themselves is never possible in a fight.")
	c6:SetPoint("LEFT", c5.label, "RIGHT", 8, -1)

	list = CreateFrame("Frame", nil, frame)
	list:SetPoint("TOPLEFT", 10, -86)
	list:SetWidth(190) list:SetHeight(LIST_ROWS * ROW_H + 10)
	H.Plain("panel", list)
	list.scroll = CreateFrame("ScrollFrame", "ShaggyBarsOptionsScroll", list, "FauxScrollFrameTemplate")
	list.scroll:SetPoint("TOPLEFT", 4, -5)
	list.scroll:SetPoint("BOTTOMRIGHT", -26, 5)
	list.scroll:SetScript("OnVerticalScroll", function(self, delta) FauxScrollFrame_OnVerticalScroll(self, delta, ROW_H, RefreshList) end)
	list.rows = {}
	for i = 1, LIST_ROWS do
		local r = CreateFrame("Button", nil, list)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 6, -5 - (i - 1) * ROW_H)
		r:SetPoint("RIGHT", list, "RIGHT", -28, 0)
		r.text = Skinnable("text", r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 13)
		r.text:SetAllPoints()
		r.text:SetJustifyH("LEFT")
		r:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
		r:SetScript("OnClick", function(self) selected = self.bar pane.scroll:SetVerticalScroll(0) ShowBar(selected) RefreshList() end)
		list.rows[i] = r
	end

	-- the bordered box, a scroll frame in it, and the pane (what scrolls) inside that
	local box = CreateFrame("Frame", nil, frame)
	box:SetPoint("TOPLEFT", list, "TOPRIGHT", 8, 0)
	box:SetPoint("BOTTOMRIGHT", -10, 34)
	H.Plain("panel", box)
	local scroll = CreateFrame("ScrollFrame", "ShaggyBarsOptionsPaneScroll", box, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -4)
	scroll:SetPoint("BOTTOMRIGHT", -26, 4)
	pane = CreateFrame("Frame", nil, scroll)
	pane:SetWidth(360) pane:SetHeight(10)
	scroll:SetScrollChild(pane)
	scroll:SetScript("OnSizeChanged", function(self, w) if w and w > 0 then pane:SetWidth(w) end end)
	pane.scroll = scroll

	local note = Skinnable("text", frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"), 12)
	note:SetPoint("BOTTOMLEFT", 14, 12)
	note:SetText("Unlocked: drag a bar to move it. /sbars help for the commands.")

	Skinnable("window", frame)
	Skinnable("panel", list)
	Skinnable("panel", box)
	frame:SetScript("OnShow", function()
		BuildList()
		RefreshList()
		ShowBar(selected)
		frame.lock:SetText(SB.Unlocked() and "Lock bars" or "Unlock bars")
	end)
	frame:Hide()
end

function SB.OpenOptions()
	if not frame then Create() end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end

-- open the window at one bar's settings (by its id, as "meter"; "escmenu" for the Escape menu's page)
function SB.OpenOptionsAt(id)
	local bar = SB.bars[id] or (id == "escmenu" and ESC_ENTRY)
	if not bar then return end
	if not frame then Create() end
	selected = bar
	if frame:IsShown() then
		pane.scroll:SetVerticalScroll(0)
		ShowBar(selected)
		RefreshList()
	else
		frame:Show()
	end
end

-- the same look for the setup window's parts (Setup.lua)
function H.SetupButton(b) return Skinnable("button", b) end
function H.SetupText(t, size) return Skinnable("text", t, size) end
function H.SetupWindow(f) H.Plain("window", f) return Skinnable("window", f) end

-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
if ShaggySkin then ShaggySkin.Attach(H) end
