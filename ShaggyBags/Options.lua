-- ShaggyBags: settings (/sbags, or the gear in the window)
local SB = ShaggyBags
if not SB or SB.options then return end
SB.options = true

local win
local checks, sliders = {}, {}

local function Get(path)
	local t, key = SB.DB(), path
	local a, b = path:match("^(%w+)%.(%w+)$")
	if a then t, key = t[a], b end
	return t[key]
end
local function Set(path, v)
	local t, key = SB.DB(), path
	local a, b = path:match("^(%w+)%.(%w+)$")
	if a then t, key = t[a], b end
	t[key] = v
	-- the slot size slider is for both windows: a size the bank got from its own corner gives way
	if key == "size" then t.bankSize, t.guildSize = nil, nil end
	if key == "guildWindow" and SB.GuildTake then SB.GuildTake() end
	SB.Refresh()
end

local function Check(x, y, label, path, tip)
	local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("TOPLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 1)
	c.label:SetText(label)
	c:SetHitRectInsets(0, -170, 0, 0)
	c.path = path
	c:SetScript("OnClick", function(self) Set(self.path, self:GetChecked() and true or false) end)
	if tip then
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(label)
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	c.x = x
	checks[#checks + 1] = c
end

local n = 0
local function Slider(x, y, label, path, lo, hi, step, unit)
	n = n + 1
	local s = CreateFrame("Slider", "ShaggyBagsSlider" .. n, win, "OptionsSliderTemplate")
	s:SetWidth(190) s:SetHeight(16)
	s:SetPoint("TOPLEFT", x, y)
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(step)
	s.text = _G[s:GetName() .. "Text"]
	_G[s:GetName() .. "Low"]:SetText("")
	_G[s:GetName() .. "High"]:SetText("")
	s.label, s.path, s.step, s.unit = label, path, step, unit or ""
	s:SetScript("OnValueChanged", function(self, v)
		v = math.floor(v / self.step + 0.5) * self.step
		self.text:SetText(self.label .. ": " .. v .. self.unit)
		if not self.busy then Set(self.path, v) end
	end)
	sliders[#sliders + 1] = s
end

local function Head(x, y, text)
	local h = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	h:SetPoint("TOPLEFT", x, y)
	h:SetText(text)
end

local W, H = 520, 486
local function Build()
	win = CreateFrame("Frame", "ShaggyBagsOptions", UIParent)
	win:SetWidth(W) win:SetHeight(H)
	win:SetPoint("CENTER")
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	tinsert(UISpecialFrames, "ShaggyBagsOptions")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -14)
	title:SetText("ShaggyBags")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	local x, y = 18, -44
	Head(x, y, "Layout") y = y - 40
	Slider(x + 4, y, "Bag columns", "columns", 6, 24, 1) y = y - 40
	Slider(x + 4, y, "Bank columns", "bankColumns", 6, 30, 1) y = y - 40
	Slider(x + 4, y, "Slot size", "size", 20, 64, 1) y = y - 40
	Slider(x + 4, y, "Spacing", "spacing", 0, 8, 1) y = y - 40
	Slider(x + 4, y, "Item numbers", "countSize", 50, 150, 5, "%") y = y - 30
	Check(x, y, "Bag slots above the items", "bagRow") y = y - 24
	Check(x, y, "Last slot first", "reverse") y = y - 30
	Head(x, y, "Items") y = y - 22
	Check(x, y, "Quality borders", "quality") y = y - 24
	Check(x, y, "Quest items marked", "quest") y = y - 24
	Check(x, y, "New items glow", "newGlow", "Items you got since the bags were last closed glow until you point at them.") y = y - 24
	Check(x, y, "Item level on gear", "ilvl") y = y - 24
	Check(x, y, "Red tint on what you cannot use", "unusable", "Items this character cannot use or wear (wrong class, level, skill, or a recipe already known) get a light red tint.") y = y - 24

	x, y = 270, -44
	Head(x, y, "Open the bags with") y = y - 22
	Check(x, y, "The bank", "open.bank") y = y - 24
	Check(x, y, "A vendor", "open.merchant") y = y - 24
	Check(x, y, "The mailbox", "open.mail") y = y - 24
	Check(x, y, "The auction house", "open.auction") y = y - 24
	Check(x, y, "A trade", "open.trade") y = y - 24
	Check(x, y, "The guild bank", "open.guildbank") y = y - 32
	Head(x, y, "Guild bank") y = y - 22
	Check(x, y, "In a window of ShaggyBags", "guildWindow", "Off: the game's own guild bank window.") y = y - 32
	Head(x, y, "Junk and counts") y = y - 22
	Check(x, y, "Coin mark on junk", "junkMark") y = y - 24
	Check(x, y, "Corner drag: any size", "freeResize", "On: the window takes exactly the size you pull it to, and the slots fill it as well as they can. Off: as it was before, the window is only ever as large as its slots.") y = y - 24
	Check(x, y, "Counts in item tooltips", "counts", "How many each of your characters on this realm has, in bags and bank, and how many are in the guild bank.") y = y - 24

	win:SetScript("OnShow", function()
		for _, c in ipairs(checks) do c:SetChecked(Get(c.path) and true or false) end
		for _, s in ipairs(sliders) do
			s.busy = true
			s:SetValue(Get(s.path) or 0)
			s.busy = false
			s.text:SetText(s.label .. ": " .. (Get(s.path) or 0) .. s.unit)
		end
		-- as wide as its words need, in whatever font they are; and a click on the words counts too
		local wide = W
		for _, c in ipairs(checks) do
			local w = c.label:GetStringWidth() or 0
			c:SetHitRectInsets(0, -w - 4, 0, 0)
			wide = math.max(wide, c.x + 24 + w + 20)
		end
		win:SetWidth(math.ceil(wide))
	end)
	win:Hide()
	if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(win) end
end

function ShaggyBags_Options()
	if not win then Build() end
	if win:IsShown() then win:Hide() else win:Show() end
end

-- for ShaggyHub's Open button
function ShaggyBags_Toggle() SB.Toggle("bags") end

SLASH_SHAGGYBAGS1 = "/sbags"
SLASH_SHAGGYBAGS2 = "/shaggybags"
SlashCmdList["SHAGGYBAGS"] = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "bank" then SB.Toggle("bank")
	elseif msg == "guild" then SB.Toggle("guild")
	elseif msg == "options" or msg == "config" then ShaggyBags_Options()
	elseif msg == "sort" then SB.Sort(SB.BAGS)
	else SB.Toggle("bags") end
end
