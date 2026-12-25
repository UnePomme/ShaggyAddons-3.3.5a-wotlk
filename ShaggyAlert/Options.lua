--[[
	ShaggyAlert: the settings window (/salert).
]]
local SA = ShaggyAlert
local win, checks, slider = nil, {}, nil

local function Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end

local function Button(parent, text, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) Tip(self, text, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

local function Check(y, key, label, tip)
	local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
	c:SetWidth(24) c:SetHeight(24)
	c:SetPoint("TOPLEFT", 14, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	c.label.skinSize = 14
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.label:SetText(label)
	c.key = key
	c:SetScript("OnClick", function(self) SA.DB()[key] = self:GetChecked() and true or false end)
	if tip then
		c:SetScript("OnEnter", function(self) Tip(self, label, tip) end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	checks[#checks + 1] = c
	return c
end

local VOLUME = { "Quiet", "Normal", "Loud" }

local function Refresh()
	if not win then return end
	local db = SA.DB()
	for _, c in ipairs(checks) do c:SetChecked(db[c.key] and true or false) end
	slider.busy = true
	slider:SetValue(db.volume or 2)
	slider.busy = nil
	if slider.text then slider.text:SetText("Volume: " .. VOLUME[db.volume or 2]) end
end
SA.RefreshOptions = Refresh

local function Create()
	win = CreateFrame("Frame", "ShaggyAlertWindow", UIParent)
	win:SetWidth(400) win:SetHeight(532)
	win:SetPoint("CENTER", 0, 40)
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	win:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win:Hide()
	tinsert(UISpecialFrames, "ShaggyAlertWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyAlert")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	Check(-44, "enabled", "Alerts on", "Sounds an alert when something on the list hurts you.")
	local y = -78
	local KINDS = {
		{ "high", "Move: it will kill you", "Fire on the ground, a void zone, lava: step out now. Three rising notes." },
		{ "low", "Mild: where you stand hurts", "A lesser thing ticking on you because of where you stand. Two soft knocks." },
		{ "fail", "Avoidable: you could have dodged that", "A hit you could have stepped away from. A falling note." },
	}
	for _, k in ipairs(KINDS) do
		local c = Check(y, k[1], k[2], k[3])
		local b = Button(win, "Test", 60, function() SA.Test(k[1]) end)
		b:SetPoint("TOPRIGHT", -16, y - 1)
		y = y - 28
	end
	y = y - 8
	Check(y, "flash", "Flash the edge of the screen on \"Move\"") y = y - 28
	Check(y, "words", "Name the spell in the middle of the screen") y = y - 28
	Check(y, "instances", "Only in dungeons, raids and battlegrounds", "Out in the world nothing sounds.") y = y - 44

	slider = CreateFrame("Slider", "ShaggyAlertVolume", win, "OptionsSliderTemplate")
	slider:SetWidth(220) slider:SetHeight(16)
	slider:SetPoint("TOPLEFT", 20, y)
	slider:SetMinMaxValues(1, 3)
	slider:SetValueStep(1)
	slider.text = _G["ShaggyAlertVolumeText"]
	if slider.text then slider.text.skinSize = 14 end
	local low, high = _G["ShaggyAlertVolumeLow"], _G["ShaggyAlertVolumeHigh"]
	if low then low:SetText("") end
	if high then high:SetText("") end
	slider:SetScript("OnValueChanged", function(self, v)
		v = math.floor(v + 0.5)
		if self.text then self.text:SetText("Volume: " .. VOLUME[v]) end
		if self.busy or SA.DB().volume == v then return end
		SA.DB().volume = v
		SA.Test("low")
	end)
	y = y - 40

	local fight = Button(win, "Test: a made-up fight", 200, function() SA.Test() end,
		"Something mild, then a hit you could have avoided, then three \"move\" alerts, a few seconds apart. Click again to stop.")
	fight:SetPoint("TOPLEFT", 16, y)
	local what = Button(win, "What hit me?", 140, function() SlashCmdList["SHAGGYALERT"]("last") end,
		"Names, in chat, the last spells that hurt you and whether each sounds an alert.")
	what:SetPoint("LEFT", fight, "RIGHT", 6, 0)

	y = y - 40
	local rhead = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	rhead.skinSize = 16
	rhead:SetPoint("TOPLEFT", 16, y)
	rhead:SetText("Rare creatures")
	y = y - 20
	SA.RareDB()
	Check(y, "rare", "Alert when a rare of this zone is near", "A horn, its name on the screen, and a button that targets it.")
	local rt = Button(win, "Test", 60, function() SA.RareCommand("test") end)
	rt:SetPoint("TOPRIGHT", -16, y - 1)
	local pick = Button(win, "Choose...", 90, function() SA.ToggleRareList() end, "Every rare with a tick: unticked, a rare sounds no alert and has no skull on the map.")
	pick:SetPoint("TOPRIGHT", -16, y + 24)
	y = y - 26
	Check(y, "rareNeeded", "Only the rares I still need for an achievement", "Bloody Rare (Outland) and Frostbitten (Northrend). Everywhere else nothing sounds.") y = y - 26
	local m = Check(y, "rareMap", "Mark on the map where rares are found", "A small skull at each place a rare of the zone can be. The mouse over it names the rare.")
	m:HookScript("OnClick", function() SA.RarePins() end)
	y = y - 26
	Check(y, "rareMark", "Put a skull over the rare when I target it")

	local note = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	note.skinSize = 12
	note:SetPoint("BOTTOMLEFT", 16, 14)
	note:SetPoint("RIGHT", -16, 0)
	note:SetJustifyH("LEFT")
	note:SetText("Your own spells: /salert add <spell> [move | mild | avoidable], /salert remove <spell>.")

	win:SetScript("OnShow", Refresh)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function SA.ToggleOptions()
	if not win then Create() end
	if win:IsShown() then win:Hide() else win:Show() Refresh() end
end
