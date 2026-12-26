-- ShaggyMail: taking from and returning mail, one step at a time (Open All and Select both use it)
local SM = ShaggyMail
if not SM or SM.openAll then return end

-- ------------------------------------------------------------------------------------------------
-- the worker: a list of mail numbers, highest first (a mail that empties and disappears only moves the ones
-- after it, which are done already). After each take it waits for the inbox to change, then the pause.
-- ------------------------------------------------------------------------------------------------
local job
local worker = CreateFrame("Frame")
worker:Hide()

local function Snapshot()
	local n = GetInboxNumItems()
	local items, money = 0, 0
	for i = 1, n do
		local _, _, _, _, m, _, _, c = GetInboxHeaderInfo(i)
		money, items = money + (m or 0), items + (c or 0)
	end
	return n .. ":" .. items .. ":" .. money, n
end

local function Busy(on)
	SM.busy = on and true or nil
	for i = 1, INBOXITEMS_TO_DISPLAY or 7 do
		local b = _G["MailItem" .. i .. "Button"]
		if b then if on then b:Disable() else b:Enable() end end
	end
end
SM.Busy = Busy

local function Finish(stopped)
	local j = job
	job = nil
	worker:Hide()
	Busy(false)
	if InboxFrame_Update and InboxFrame:IsVisible() then InboxFrame_Update() end
	if j and j.done then j.done(j, stopped) end
end

function SM.Stop()
	if job then Finish(true) end
end

function SM.Running() return job ~= nil end

-- mode "take" (items and money) or "return"; list: mail numbers; done(job, stopped) when finished
function SM.Run(list, mode, done)
	if job or not SM.open then return false end
	table.sort(list, function(a, b) return a > b end)
	job = { list = list, pos = 1, mode = mode, done = done, skip = {}, mails = 0, items = 0, money = GetMoney(),
		skipped = 0, delay = 0, took = {} }
	Busy(true)
	worker:Show()
	return true
end

local function Next()
	job.pos = job.pos + 1
end

-- the inbox as it was before the action, so the change can be seen when it comes
local function Act(j, n, action, ...)
	j.snap, j.before, j.waited = Snapshot(), n, 0
	action(...)
	j.wait = true
	j.delay = math.max(0.01, SM.DB().speed or 0.1)
end

local function Step()
	local j = job
	if not SM.open then Finish(true) return end
	-- waiting for the last take or return to show in the inbox
	if j.wait then
		local snap, n = Snapshot()
		if snap == j.snap then
			if j.waited < 4 then return end
			-- nothing happened: leave that part where it is
			if j.attach then j.skip[j.cur .. ":" .. j.attach] = true else j.skipped = j.skipped + 1 Next() end
			j.wait = false
		else
			j.wait = false
			if j.mode == "return" or n < j.before then
				-- the mail is gone (sent back, or emptied and removed)
				j.mails = j.mails + 1
				j.took[j.cur] = nil
				Next()
			end
		end
	end
	local idx = j.list[j.pos]
	if not idx then Finish(false) return end
	local n = GetInboxNumItems()
	if idx > n then Next() return end
	local _, _, sender, subject, money, cod, _, count, _, wasReturned, _, canReply, isGM = GetInboxHeaderInfo(idx)
	j.cur = idx

	if j.mode == "return" then
		if canReply and not wasReturned and not isGM then
			if SM.DB().verbose then SM.Print("Sending back " .. idx .. ": " .. (subject or "")) end
			j.attach = nil
			Act(j, n, ReturnInboxItem, idx)
		else
			j.skipped = j.skipped + 1
			Next()
		end
		return
	end

	-- take: never pays a COD, never touches a GM's mail
	if (cod and cod > 0) or isGM then
		j.skipped = j.skipped + 1
		Next()
		return
	end
	-- the last attachment still there (and not one that would not come)
	local attach
	for a = ATTACHMENTS_MAX_RECEIVE or 12, 1, -1 do
		if GetInboxItemLink(idx, a) and not j.skip[idx .. ":" .. a] then attach = a break end
	end
	if attach and not j.full then
		local keep = SM.DB().keepFree or 0
		if keep > 0 and SM.FreeSlots() <= keep then
			j.full = true
			SM.Print(string.format("Bags nearly full: %d slot%s kept free, no more items taken.", keep, keep == 1 and "" or "s"))
		end
	end
	if attach and not j.full then
		if SM.DB().verbose and j.said ~= -idx then
			j.said = -idx
			SM.Print(string.format("Mail %d: %s%s", idx, subject or "", (money or 0) > 0 and (" (" .. SM.Money(money) .. ")") or ""))
		end
		local _, _, cnt = GetInboxItem(idx, attach)
		j.items = j.items + (cnt or 1)
		j.took[idx] = true
		j.attach = attach
		Act(j, n, TakeInboxItem, idx, attach)
	elseif (money or 0) > 0 then
		if SM.DB().verbose and j.said ~= -idx then
			j.said = -idx
			SM.Print(string.format("Mail %d: %s (%s)", idx, subject or "", SM.Money(money)))
		end
		j.attach = nil
		j.took[idx] = true
		Act(j, n, TakeInboxMoney, idx)
	else
		-- nothing (more) to take here
		if j.took[idx] then j.mails = j.mails + 1 elseif (count or 0) > 0 then j.skipped = j.skipped + 1 end
		Next()
	end
end

worker:SetScript("OnUpdate", function(self, elapsed)
	local j = job
	if not j then self:Hide() return end
	if j.wait then j.waited = j.waited + elapsed end
	j.delay = j.delay - elapsed
	if j.delay > 0 then return end
	j.delay = 0.05
	local ok, err = pcall(Step)
	if not ok then
		SM.Print("stopped: " .. tostring(err))
		Finish(true)
	end
end)

SM.On("UI_ERROR_MESSAGE", function(msg)
	if not job then return end
	if msg == ERR_INV_FULL then
		job.full = true
		job.wait = false
		SM.Print("Bags full: no more items taken.")
	elseif msg == ERR_ITEM_MAX_COUNT then
		if job.attach and job.cur then job.skip[job.cur .. ":" .. job.attach] = true end
		job.wait = false
	end
end)

-- ------------------------------------------------------------------------------------------------
-- Open All
-- ------------------------------------------------------------------------------------------------
SM.openAll = true
local button, gear
local refresh = CreateFrame("Frame")
refresh:Hide()
local reloadReady

local function Wanted(idx, everything)
	local _, _, sender, subject, money, cod, _, count, _, _, _, _, isGM = GetInboxHeaderInfo(idx)
	if (cod and cod > 0) or isGM then return false end
	if everything then return true end
	local db = SM.DB().open
	local kind = SM.MailType(subject)
	if kind then
		if SM.IsNeutral(sender) then kind = "Neutral" .. kind end
		return db[kind] and true or false
	end
	if (count or 0) > 0 then return db.attachments and true or false end
	if (money or 0) > 0 then return db.money and true or false end
	return false
end

local Summary

-- more mail is waiting on the server than the mailbox shows, and nothing shown is left to open: the next ones
-- only come after a reload (or the game's own slow refresh), so the button offers that
local function MoreWaiting()
	if not SM.open or SM.Running() or not SM.DB().reloadForMore then return false end
	local shown, total = GetInboxNumItems()
	if (total or 0) <= (shown or 0) then return false end
	for i = 1, shown do
		if Wanted(i) then return false end
	end
	return true
end

local function SetLabel()
	if not button then return end
	reloadReady = MoreWaiting()
	if reloadReady then button:SetText("Get more mail")
	elseif SM.Running() then button:SetText("Stop")
	else button:SetText("Open All") end
end

local OpenAll
local function Done(j, stopped)
	SetLabel()
	local got = GetMoney() - (j.money or GetMoney())
	if SM.DB().rake and (j.mails > 0 or got > 0 or j.items > 0) then
		local what = {}
		if got > 0 then what[#what + 1] = SM.Money(got) end
		if j.items > 0 then what[#what + 1] = j.items .. " item" .. (j.items == 1 and "" or "s") end
		if #what == 0 then what[1] = "nothing" end
		SM.Print(string.format("Collected %s from %d mail%s.", table.concat(what, " and "), j.mails, j.mails == 1 and "" or "s"))
	end
	if j.skipped > 0 then SM.Print(j.skipped .. " mail" .. (j.skipped == 1 and " was" or "s were") .. " left (COD, filtered or no room).") end
	if SM.MailIcon then SM.MailIcon() end
	if stopped then return end
	-- more mail waiting than the 50 shown
	local shown, total = GetInboxNumItems()
	if total > shown and not j.full then
		local more = total - shown
		local waiting = more .. " more mail" .. (more == 1 and " is" or "s are") .. " waiting"
		if SM.DB().reloadForMore and not InCombatLockdown() then
			SetLabel()
			SM.Print(waiting .. ". Click \"Get more mail\" to reload, then open the mailbox again to carry on.")
		else
			SM.Print(waiting .. ": fetching it, then carrying on (the game sends it about once a minute).")
			refresh.t, refresh.everything = 0, j.everything
			refresh:Show()
		end
	end
end

OpenAll = function(everything)
	refresh:Hide()
	local list = {}
	for i = 1, GetInboxNumItems() do
		if Wanted(i, everything) then list[#list + 1] = i end
	end
	if #list == 0 then
		local _, total = GetInboxNumItems()
		if total == 0 then SM.Print("The mailbox is empty.") else SM.Print("Nothing to take with the filters you have (Shift-click takes everything).") end
		return
	end
	if SM.Run(list, "take", Done) then
		job.everything = everything
		SetLabel()
	end
end
SM.OpenAll = OpenAll

-- waiting for the next batch: ask the server every 10 seconds
refresh:SetScript("OnUpdate", function(self, elapsed)
	if not SM.open then self:Hide() return end
	self.t = self.t + elapsed
	if self.t < 10 then return end
	self.t = 0
	CheckInbox()
	local shown, total = GetInboxNumItems()
	if shown > 0 and (shown >= 50 or shown == total) then
		self:Hide()
		OpenAll(self.everything)
	end
end)

-- after "Get more mail": carry on once the inbox has filled (within ten minutes of the reload)
local resume = CreateFrame("Frame")
resume:Hide()
resume:SetScript("OnUpdate", function(self, elapsed)
	self.t = self.t + elapsed
	if self.t < 0.5 then return end
	if not (SM.open and InboxFrame:IsVisible()) then self:Hide() return end
	local shown = GetInboxNumItems()
	if shown > 0 or self.t > 5 then
		self:Hide()
		if shown > 0 then SM.Print("Carrying on with Open All.") OpenAll() end
	end
end)

-- the summary in the button's tooltip: what is in the mails shown
Summary = function()
	local shown, total = GetInboxNumItems()
	local money, items, cod, ah = 0, 0, 0, 0
	for i = 1, shown do
		local _, _, _, subject, m, c, _, n = GetInboxHeaderInfo(i)
		money, items = money + (m or 0), items + (n or 0)
		if (c or 0) > 0 then cod = cod + 1 end
		if SM.MailType(subject) then ah = ah + 1 end
	end
	return shown, total, money, items, cod, ah
end

local function Create()
	button = SM.Button(InboxFrame, "Open All", 120, function()
		if reloadReady then
			-- Open All carries on by itself when the mailbox is opened again after the reload
			SM.DB().resumeAt = time()
			ReloadUI()
			return
		end
		if SM.Running() then SM.Stop() SetLabel() return end
		OpenAll(IsShiftKeyDown())
	end)
	button:SetPoint("CENTER", InboxFrame, "TOP", -22, -410)
	button:SetFrameLevel((button:GetFrameLevel() or 1) + 2)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		if reloadReady then
			local shown, total = GetInboxNumItems()
			GameTooltip:AddLine("Get more mail")
			GameTooltip:AddLine((total - shown) .. " more mail" .. (total - shown == 1 and " is" or "s are") .. " waiting. The mailbox shows 50 at a time; a click reloads the interface to fetch the next ones, and Open All carries on when you open the mailbox again.", 1, 1, 1, true)
			GameTooltip:Show()
			return
		end
		GameTooltip:AddLine("Open All")
		local shown, total, money, items, cod, ah = Summary()
		GameTooltip:AddDoubleLine("Mails", total > shown and (shown .. " shown of " .. total) or tostring(shown), 1, 1, 1, 1, 1, 1)
		GameTooltip:AddDoubleLine("Money", SM.Money(money), 1, 1, 1, 1, 1, 1)
		GameTooltip:AddDoubleLine("Items", items, 1, 1, 1, 1, 1, 1)
		if ah > 0 then GameTooltip:AddDoubleLine("From the auction house", ah, 1, 1, 1, 1, 1, 1) end
		if cod > 0 then GameTooltip:AddDoubleLine("COD (left alone)", cod, 1, .5, .5, 1, .5, .5) end
		GameTooltip:AddLine("Shift-click: everything, whatever the filters.", .7, .7, .7, true)
		GameTooltip:AddLine("Click again while it runs to stop.", .7, .7, .7, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- settings: top right, under the close button
	gear = CreateFrame("Button", nil, InboxFrame)
	gear:SetWidth(22) gear:SetHeight(22)
	gear:SetPoint("LEFT", InboxFrame, "TOP", 128, -53)
	gear:SetNormalTexture([[Interface\Icons\INV_Misc_Gear_01]])
	gear:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	gear:SetFrameLevel(button:GetFrameLevel())
	gear:SetScript("OnClick", function() if ShaggyMail_Toggle then ShaggyMail_Toggle() end end)
	gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine("ShaggyMail settings")
		GameTooltip:Show()
	end)
	gear:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

tinsert(SM.onShow, function()
	if not button then Create() end
	reloadReady = nil
	SetLabel()
	local db = SM.DB()
	local at = db.resumeAt
	db.resumeAt = nil
	if db.reloadForMore and at and time() - at < 600 then resume.t = 0 resume:Show() end
end)
-- the mail icon at the minimap: the game leaves it up after the last mail was opened, until the next mail check.
-- With nothing unread left in the mailbox (and no more waiting), it goes; new mail brings it back.
--
-- The server keeps counting a mail that was emptied and removed without being read, until the mailbox is opened the next
-- time. The game asks for that count after every loading screen (a reload, a portal, the way into a dungeon) and when the
-- mailbox closes: the icon comes back for mail that is not there. So it is remembered (for each character) that the
-- mailbox was left clean, and then the icon is kept away at those moments. Mail that really arrives is told apart by when it is
-- announced: in play, not in the first seconds after the loading screen.
local SETTLE = 10        -- seconds after the loading screen in which the server's word is the old one
local AFTER = 3          -- and after the mailbox was closed
local enteredAt, closedAt, ghost, before = nil, nil, false, false

local function Clean(set)
	local db = SM.DB()
	db.clean = type(db.clean) == "table" and db.clean or {}
	local key = (GetRealmName() or "?") .. "-" .. (UnitName("player") or "?")
	if set ~= nil then db.clean[key] = set and true or nil end
	return db.clean, key
end

local function WasClean() local t, key = Clean() return t[key] end

function SM.MailIcon()
	if not MiniMapMailFrame then return end
	local shown, total = GetInboxNumItems()
	if (total or 0) > (shown or 0) then Clean(false) return end
	for i = 1, shown or 0 do
		local _, _, _, _, _, _, _, _, wasRead = GetInboxHeaderInfo(i)
		-- a sale that is still on its way cannot be opened yet: it does not keep the icon up
		if not wasRead and not (SM.Pending and SM.Pending(i)) then Clean(false) return end
	end
	MiniMapMailFrame:Hide()
	Clean(true)
end

local watch = CreateFrame("Frame")
watch:Hide()
watch.t = 0
watch:SetScript("OnUpdate", function(self, e)
	self.t = self.t + e
	if self.t < 0.2 then return end
	self.t = 0
	if not ghost or not enteredAt or GetTime() - enteredAt > SETTLE then self:Hide() return end
	if MiniMapMailFrame and MiniMapMailFrame:IsShown() then MiniMapMailFrame:Hide() end
end)

for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "UPDATE_PENDING_MAIL" }) do SM.ev:RegisterEvent(e) end
SM.On("PLAYER_LOGOUT", function()
	-- when the game was left, to tell a reload (back within the minute) from a later login
	local t, key = Clean()
	local db = SM.DB()
	db.cleanAt = type(db.cleanAt) == "table" and db.cleanAt or {}
	db.cleanAt[key] = t[key] and time() or nil
end)
SM.On("PLAYER_ENTERING_WORLD", function()
	local t, key = Clean()
	local db = SM.DB()
	local at = type(db.cleanAt) == "table" and db.cleanAt[key]
	if type(db.cleanAt) == "table" then db.cleanAt[key] = nil end
	enteredAt = GetTime()
	-- (the first time: only a reload. After that no login lies between, and it is the same count as before)
	ghost = t[key] and (before or (at and time() - at < 60)) and true or false
	before = true
	if ghost then watch.t = 0 watch:Show() end
end)
SM.On("UPDATE_PENDING_MAIL", function()
	if not (HasNewMail and HasNewMail()) then return end
	if ghost and enteredAt and GetTime() - enteredAt <= SETTLE then
		if MiniMapMailFrame then MiniMapMailFrame:Hide() end
		return
	end
	if not SM.open and closedAt and GetTime() - closedAt <= AFTER and WasClean() then
		if MiniMapMailFrame then MiniMapMailFrame:Hide() end
		return
	end
	-- announced in play: real mail. The mailbox is no longer clean (at the mailbox itself, MailIcon decides)
	if not SM.open then Clean(false) end
end)

-- whenever the server has told what is in the mailbox (also after each mail taken)
SM.On("MAIL_INBOX_UPDATE", function()
	if SM.open and not SM.Running() then
		pcall(SM.MailIcon)
		SetLabel()
	end
end)

tinsert(SM.onClose, function()
	if SM.MailIcon then pcall(SM.MailIcon) end
	closedAt = GetTime()
	SM.Stop()
	refresh:Hide()
	resume:Hide()
	reloadReady = nil
	SetLabel()
end)
