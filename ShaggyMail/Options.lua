-- ShaggyMail: the settings window (/smail, or the gear at the top right of the inbox)
local SM = ShaggyMail
if not SM or SM.options then return end
SM.options = true

local win

local function Refresh()
	if InboxFrame and InboxFrame:IsVisible() and InboxFrame_Update then InboxFrame_Update() end
end

-- the setting a path points at: "speed" or "open.AHWon"
local function Get(path)
	local t, key = SM.DB(), path
	local a, b = path:match("^(%w+)%.(%w+)$")
	if a then t, key = t[a], b end
	return t[key]
end
local function Set(path, v)
	local t, key = SM.DB(), path
	local a, b = path:match("^(%w+)%.(%w+)$")
	if a then t, key = t[a], b end
	t[key] = v
	Refresh()
end

local checks, sliders = {}, {}

local function Check(parent, x, y, label, path, tip)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetWidth(22) c:SetHeight(22)
	c:SetPoint("TOPLEFT", x, y)
	c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	c.label:SetPoint("LEFT", c, "RIGHT", 2, 1)
	c.label:SetText(label)
	c:SetHitRectInsets(0, -180, 0, 0)
	c.path = path
	c:SetScript("OnClick", function(self)
		local on = self:GetChecked() and true or false
		Set(self.path, on)
		if self.both then Set(self.both, on) end
	end)
	if tip then
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(label)
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	checks[#checks + 1] = c
	return c
end

local n = 0
local function Slider(parent, x, y, label, path, lo, hi, step, fmt)
	n = n + 1
	local s = CreateFrame("Slider", "ShaggyMailSlider" .. n, parent, "OptionsSliderTemplate")
	s:SetWidth(190) s:SetHeight(16)
	s:SetPoint("TOPLEFT", x, y)
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(step)
	s.text = _G[s:GetName() .. "Text"]
	_G[s:GetName() .. "Low"]:SetText("")
	_G[s:GetName() .. "High"]:SetText("")
	s.label, s.path, s.step, s.fmt = label, path, step, fmt
	s:SetScript("OnValueChanged", function(self, v)
		v = math.floor(v / self.step + 0.5) * self.step
		self.text:SetText(self.label .. ": " .. self.fmt(v))
		if not self.busy then Set(self.path, v) end
	end)
	sliders[#sliders + 1] = s
	return s
end

local function Head(parent, x, y, text)
	local h = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	h:SetPoint("TOPLEFT", x, y)
	h:SetText(text)
	return h
end

local function Build()
	win = CreateFrame("Frame", "ShaggyMailOptions", UIParent)
	win:SetWidth(700) win:SetHeight(470)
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
	tinsert(UISpecialFrames, "ShaggyMailOptions")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -14)
	title:SetText("ShaggyMail")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	-- left: what Open All takes
	local x, y = 18, -44
	Head(win, x, y, "Open All takes")
	y = y - 22
	local kinds = { { "AHSuccess", "Sold" }, { "AHExpired", "Expired" }, { "AHCancelled", "Cancelled" }, { "AHOutbid", "Outbid" }, { "AHWon", "Won" } }
	local sub = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	sub:SetPoint("TOPLEFT", x + 4, y)
	sub:SetText("Auction house mail (all auction houses)")
	y = y - 18
	for _, k in ipairs(kinds) do
		-- one tick for both your faction's and the neutral auction house
		local c = Check(win, x, y, k[2], "open." .. k[1])
		c.both = "open.Neutral" .. k[1]
		y = y - 24
	end
	y = y - 6
	Check(win, x, y, "Player mail with items", "open.attachments") y = y - 24
	Check(win, x, y, "Player mail with only money", "open.money") y = y - 30
	local hint = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("TOPLEFT", x + 4, y)
	hint:SetWidth(200)
	hint:SetJustifyH("LEFT")
	hint:SetText("COD mail and mail from the game are always left alone. Shift-click Open All to take everything else, whatever is ticked here.")

	-- middle: how Open All goes
	x, y = 244, -44
	Head(win, x, y, "Open All")
	y = y - 40
	Slider(win, x + 4, y, "Pause between mails", "speed", 0.01, 0.75, 0.01, function(v) return string.format("%.2f s", v) end)
	y = y - 46
	Slider(win, x + 4, y, "Bag slots kept free", "keepFree", 0, 30, 1, function(v) return tostring(v) end)
	y = y - 34
	Check(win, x, y, "Reload to get more mail", "reloadForMore",
		"The mailbox shows 50 mails at a time and the game sends the next ones about once a minute. With this on, when those are done Open All becomes \"Get more mail\": a click reloads, and Open All carries on when you open the mailbox again.")
	y = y - 24
	Check(win, x, y, "Total in chat when done", "rake", "Gold and items collected, and how many mails.") y = y - 24
	Check(win, x, y, "A chat line for each mail", "verbose") y = y - 24

	-- right: the inbox and sending
	x, y = 470, -44
	Head(win, x, y, "Mailbox")
	y = y - 22
	Check(win, x, y, "Ticks with Open / Return", "select", "A tick on every mail; Open or Return does the ticked ones. Shift-click a tick for all between.") y = y - 24
	Check(win, x, y, "Shift-click: take a mail", "shiftTake") y = y - 24
	Check(win, x, y, "Ctrl-click: send it back", "ctrlReturn") y = y - 24
	Check(win, x, y, "Mouse wheel turns pages", "wheel") y = y - 24
	Check(win, x, y, "Items listed in tooltips", "tooltip") y = y - 24
	Check(win, x, y, "Expiry button on mails", "expiry", "Shows whether a mail goes back or is deleted when it runs out; click to do it now.") y = y - 32
	Head(win, x, y, "Sending")
	y = y - 22
	Check(win, x, y, "Alt-click an item: attach", "altAttach") y = y - 24
	Check(win, x, y, "...and send if a name is in", "autoSend") y = y - 24
	Check(win, x, y, "Keep the last name filled in", "autoFill") y = y - 24
	Check(win, x, y, "Complete names as you type", "complete", "From your characters on this realm and the people you mailed lately.") y = y - 24
	Check(win, x, y, "Money as the subject", "wire") y = y - 24
	Check(win, x, y, "No trades at the mailbox", "tradeBlock", "Trade requests and guild charters are turned away while the mailbox is open.") y = y - 24

	local foot = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	foot:SetPoint("BOTTOMLEFT", 18, 14)
	foot:SetText("/smail opens this window.")

	win:SetScript("OnShow", function()
		for _, c in ipairs(checks) do c:SetChecked(Get(c.path) and true or false) end
		for _, s in ipairs(sliders) do
			s.busy = true
			s:SetValue(Get(s.path) or 0)
			s.busy = false
			s.text:SetText(s.label .. ": " .. s.fmt(Get(s.path) or 0))
		end
	end)
	win:Hide()
	-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
	if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(win) end
end

function ShaggyMail_Toggle()
	if not win then Build() end
	if win:IsShown() then win:Hide() else win:Show() end
end

SLASH_SHAGGYMAIL1 = "/smail"
SLASH_SHAGGYMAIL2 = "/shaggymail"
SlashCmdList["SHAGGYMAIL"] = function() ShaggyMail_Toggle() end
