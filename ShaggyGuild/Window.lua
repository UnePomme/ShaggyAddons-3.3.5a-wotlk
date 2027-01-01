-- ShaggyGuild: the window with its pages, and the corner that makes it bigger
local SG = ShaggyGuild
if not SG or SG.MakeWindow then return end
local K = SG.Kit
-- (the size it comes with; the pages are laid out for W0 x H0 and make do with less or more)
local NEW_W, NEW_H = 976, 385
local LEAST_W, LEAST_H = 620, 331
local W0, H0, MOST_W, MOST_H = 940, 457, 1500, 1000
local window
local PAGES = { { "Roster", 84, "MakeRoster" }, { "History", 86, "MakeHistory" }, { "Recruiting", 104, "MakeRecruiting" }, { "Message", 90, "MakeMessage" }, { "Control", 86, "MakeControl" } }
local sheet
local WHITE = [[Interface\Buttons\WHITE8X8]]
local pages, buttons, fits = {}, {}, {}

local function Fit()
	local wide = window:GetWidth()
	-- (it may go over the edges of the screen, as long as something of its top is left to take hold of)
	window:SetClampRectInsets(wide / 2 - 50, 50 - wide / 2, 0, window:GetHeight() - 60)
	-- the line at the top: without the words there is no room for
	if wide < 664 then window.title:Hide() else window.title:Show() end
	buttons[1]:SetPoint("TOPLEFT", wide < 664 and 12 or 150, -12)
	local left = wide - 40 - 624
	if left < 150 then window.about:Hide() else window.about:Show() window.about:SetWidth(math.min(272, left)) end
	local page = pages[SG.DB().page or 1]
	if not page then return end
	local w, h = math.floor(window:GetWidth() + 0.5), math.floor(window:GetHeight() + 0.5)
	if fits[page] == w .. "x" .. h then return end
	fits[page] = w .. "x" .. h
	page.Fit(w - W0, h - H0, w, h)
end

function SG.Page(k)
	k = PAGES[k] and k or 1
	if k == 5 and not SG.IsMaster() then k = 1 end
	SG.DB().page = k
	if not pages[k] then pages[k] = SG[PAGES[k][3]](window) end
	for n, b in ipairs(buttons) do
		if n == k then b:Disable() else b:Enable() end
		if pages[n] then if n == k then pages[n]:Show() else pages[n]:Hide() end end
	end
	Fit()
	SG.Redraw()
end
function SG.Redraw()
	if not SG.IsOpen() then return end
	local g, name = SG.Guild()
	local on = 0
	for _, r in ipairs(SG.list) do if r.online then on = on + 1 end end
	window.about:SetText(g and ("|cffffd100%s|r  %d members, %d online"):format(name, #SG.list, on) or "You are not in a guild.")
	if SG.IsMaster() then buttons[5]:Show() else buttons[5]:Hide() if SG.DB().page == 5 then SG.Page(1) return end end
	local page = pages[SG.DB().page or 1]
	if page then page.Draw() end
end

-- its default size: the one set with "Set as default", else the one it comes with
function SG.DefaultSize()
	local db = SG.DB()
	db.wide, db.high = nil, nil
	window:SetWidth(db.homeWide or NEW_W) window:SetHeight(db.homeHigh or NEW_H)
	Fit()
end
local function Corner()
	local grip = CreateFrame("Button", nil, window)
	grip:SetWidth(14) grip:SetHeight(14)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip:SetFrameLevel(window:GetFrameLevel() + 40)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip.shaggyNoDress = true
	local function Size(w, h)
		w, h = math.floor(math.max(LEAST_W, math.min(MOST_W, w)) + 0.5), math.floor(math.max(LEAST_H, math.min(MOST_H, h)) + 0.5)
		if w == math.floor(window:GetWidth() + 0.5) and h == math.floor(window:GetHeight() + 0.5) then return end
		window:SetWidth(w) window:SetHeight(h)
		Fit()
	end
	local function Release(self)
		if not self.from then return end
		self.from = nil
		self:SetScript("OnUpdate", nil)
		-- (no half lines)
		Size(window:GetWidth(), H0 + math.floor((window:GetHeight() - H0) / 18 + 0.5) * 18)
		SG.DB().wide, SG.DB().high = window:GetWidth(), window:GetHeight()
	end
	local function Pull(self)
		if not IsMouseButtonDown("LeftButton") then Release(self) return end
		local x, y = GetCursorPosition()
		local s = window:GetEffectiveScale()
		Size(self.from[1] + (x - self.from[3]) / s, self.from[2] - (y - self.from[4]) / s)
	end
	grip:SetScript("OnMouseDown", function(self, mouse)
		-- (held by its top left corner, so that a change of size never moves it)
		local left, top = window:GetLeft(), window:GetTop()
		if left and top then
			window:ClearAllPoints()
			window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		if mouse == "RightButton" then SG.DefaultSize() return end
		self.from = { window:GetWidth(), window:GetHeight(), GetCursorPosition() }
		self:SetScript("OnUpdate", Pull)
	end)
	grip:SetScript("OnMouseUp", Release)
	grip:SetScript("OnHide", Release)
	K.Tip(grip, "Size of the window", "Drag for more room, or to make it small. Right-click: its default size.")
	SG.grip = grip
end

function SG.MakeWindow()
	local db = SG.DB()
	window = CreateFrame("Frame", "ShaggyGuildWindow", UIParent)
	SG.window = window
	window.shaggyOwnPlace = true            -- (ShaggyHub leaves its place to this addon)
	window:Hide()
	if not db.low then db.low, db.high = true, nil end
	window:SetWidth(math.max(LEAST_W, math.min(MOST_W, db.wide or db.homeWide or NEW_W))) window:SetHeight(math.max(LEAST_H, math.min(MOST_H, db.high or db.homeHigh or NEW_H)))
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SG.KeepPlace()
	end)
	window:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	window:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
	tinsert(UISpecialFrames, "ShaggyGuildWindow")
	local title = K.Text(window, 18, "ShaggyGuild")
	title:SetPoint("TOPLEFT", 14, -14)
	window.title = title
	title:SetTextColor(1, 0.82, 0)
	CreateFrame("Button", nil, window, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
	for k, p in ipairs(PAGES) do
		local b = K.Button(window, p[1], p[2], function() SG.Page(k) end)
		if k == 1 then b:SetPoint("TOPLEFT", 150, -12) else b:SetPoint("LEFT", buttons[k - 1], "RIGHT", 4, 0) end
		buttons[k] = b
	end
	window.about = K.Text(window, 14)
	window.about:SetPoint("TOPRIGHT", -40, -16)
	window.about:SetWidth(272) window.about:SetHeight(18)
	window.about:SetJustifyH("RIGHT")
	-- the frame every page stands in, below the buttons for the pages
	local inner = CreateFrame("Frame", nil, window)
	inner:SetPoint("TOPLEFT", 6, -36) inner:SetPoint("BOTTOMRIGHT", -6, 6)
	inner:SetFrameLevel(window:GetFrameLevel() + 1)
	inner:SetBackdrop({ bgFile = WHITE, edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]], tile = true, tileSize = 16, edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	inner:SetBackdropColor(0, 0, 0, 0.25)
	inner:SetBackdropBorderColor(0.6, 0.5, 0.35)
	window.inner = inner
	Corner()
	window:SetScript("OnShow", function()
		SG.Full(true)
		SG.Read()
		SG.Ask()
		if IsInGuild() then QueryGuildEventLog() end
		SG.Page(SG.DB().page or 1)
	end)
	window:SetScript("OnHide", function()
		if sheet and sheet:IsShown() then sheet:Hide() else SG.KeepPlace() end
		SG.Full(false)
	end)
	-- (those away change by the hour, those online by the minute)
	local wait = 0
	window:SetScript("OnUpdate", function(_, e)
		wait = wait + e
		if wait > 20 then wait = 0 SG.Ask() end
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, window) end
end

-- it stays exactly where it was dropped, whatever dropped it
function SG.KeepPlace()
	local left, top = window:GetLeft(), window:GetTop()
	if left and top then SG.DB().at = { left, top } end
end
-- where it was left, else its default spot, else where the game's guild window came up
function SG.Place()
	local db = SG.DB()
	-- (from when it stood beside the game's window)
	if db.besideAt then db.at = db.besideAt end
	db.besideAt, db.default, db.side = nil, nil, nil
	local at = db.at or db.home
	window:ClearAllPoints()
	if at then window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at[1], at[2]) else window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 9, -103) end
end
-- unlocked: a sheet over the whole window to drag it by, from anywhere. The spot it is left at becomes the default one
function SG.Lock()
	if not (sheet and sheet:IsShown()) then return end
	window:StopMovingOrSizing()
	sheet:Hide()
	SG.KeepPlace()
	SG.DB().home = SG.DB().at
	SG.DB().homeWide, SG.DB().homeHigh = math.floor(window:GetWidth() + 0.5), math.floor(window:GetHeight() + 0.5)
	SG.Print("locked. This is the default spot and size now: /sguild default puts it back here.")
end
function SG.Unlock()
	if not SG.IsOpen() then ShaggyGuild_Toggle() end
	if not sheet then
		sheet = CreateFrame("Frame", nil, window)
		sheet:SetAllPoints()
		sheet:SetFrameLevel(window:GetFrameLevel() + 60)
		sheet:EnableMouse(true)
		sheet:EnableMouseWheel(true)
		K.Fill(sheet, "BACKGROUND", 0, 0.25, 0.1, 0.6):SetAllPoints()
		local words = K.Text(sheet, 18, "Unlocked: drag from anywhere")
		words:SetPoint("CENTER", 0, 30)
		words:SetTextColor(1, 0.82, 0)
		local more = K.Text(sheet, 14, "Wheel: up or down by 1.  Shift + wheel: left or right by 1.")
		more:SetPoint("CENTER", 0, 4)
		K.Button(sheet, "Set as default", 130, SG.Lock):SetPoint("CENTER", 0, -30)
		sheet:SetScript("OnMouseDown", function(_, b) if b == "LeftButton" then window:StartMoving() end end)
		sheet:SetScript("OnMouseUp", function() window:StopMovingOrSizing() end)
		sheet:SetScript("OnMouseWheel", function(_, d)
			local left, top = window:GetLeft(), window:GetTop()
			if IsShiftKeyDown() then left = left + d else top = top + d end
			window:ClearAllPoints()
			window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end)
		-- (closed while unlocked: what was not set is not kept)
		sheet:SetScript("OnHide", function() window:StopMovingOrSizing() end)
		if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, sheet) end
	end
	sheet:Show()
end
local function Open()
	if not window then SG.MakeWindow() end
	SG.DB().page = 1          -- (it always opens on the roster, whatever page it was closed on)
	SG.Place()
	window:Show()
	-- (once more: another addon may have put it, or sized it, as it opened)
	SG.Place()
end
function ShaggyGuild_Toggle()
	if window and window:IsShown() then window:Hide() else Open() end
end
SLASH_SHAGGYGUILD1, SLASH_SHAGGYGUILD2 = "/sguild", "/shaggyguild"
SlashCmdList["SHAGGYGUILD"] = function(msg)
	msg = strtrim((msg or ""):lower())
	if msg == "stop" then SG.StopRun() return end
	if msg == "unlock" then SG.Unlock() return end
	if msg == "lock" then SG.Lock() return end
	if msg == "default" or msg == "reset" then
		local db = SG.DB()
		db.at, db.besideAt = nil, nil
		if window then SG.DefaultSize() SG.Place() else db.wide, db.high = nil, nil end
		SG.Print("back at its default spot and size.")
		return
	end
	if msg == "social" then
		local db = SG.DB()
		db.beside = db.beside == false
		SG.Print(db.beside and "opens in place of the game's guild window." or "the game's own guild window opens again. /sguild social: this one takes its place.")
		return
	end
	local who = msg:match("^forget%s*(.*)$")
	if who then SG.Forget(who) return end
	ShaggyGuild_Toggle()
end
