-- ShaggyMail: the inbox: ticks with Open / Return, quick clicks, the mouse wheel, item lists in tooltips and the
-- expiry button on each mail
local SM = ShaggyMail
if not SM or SM.inbox then return end
SM.inbox = true

local ROWS = INBOXITEMS_TO_DISPLAY or 7
local selected = {}       -- mail number -> true
local lastClicked
local checks, expiry = {}, {}
local openBtn, returnBtn

local function IndexOf(row) return row + ((InboxFrame.pageNum or 1) - 1) * ROWS end

-- ------------------------------------------------------------------------------------------------
-- ticks, Open and Return
-- ------------------------------------------------------------------------------------------------
local function Selected()
	local list = {}
	local n = GetInboxNumItems()
	for idx in pairs(selected) do if idx <= n then list[#list + 1] = idx end end
	return list
end

local function UpdateButtons()
	if not openBtn then return end
	local any = #Selected() > 0 and not SM.Running()
	if any then openBtn:Enable() returnBtn:Enable() else openBtn:Disable() returnBtn:Disable() end
end

local function AfterSelect(j, stopped)
	wipe(selected)
	lastClicked = nil
	local what = j.mode == "return" and "Sent back" or "Opened"
	SM.Print(string.format("%s %d mail%s.", what, j.mails, j.mails == 1 and "" or "s"))
	if j.skipped > 0 then SM.Print(j.skipped .. " left alone (COD, from the game, or cannot be sent back).") end
	if InboxFrame:IsVisible() then InboxFrame_Update() end
	UpdateButtons()
end

local function Run(mode)
	local list = Selected()
	if #list == 0 then return end
	if SM.Run(list, mode, AfterSelect) then UpdateButtons() end
end

local function MakeChecks()
	openBtn = SM.Button(InboxFrame, "Open", 100, function() Run("take") end)
	openBtn:SetPoint("RIGHT", InboxFrame, "TOP", 0, -53)
	returnBtn = SM.Button(InboxFrame, "Return", 100, function() Run("return") end)
	returnBtn:SetPoint("LEFT", InboxFrame, "TOP", 10, -53)
	for _, b in ipairs({ openBtn, returnBtn }) do b:SetFrameLevel((b:GetFrameLevel() or 1) + 2) end
	openBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine("Take everything from the ticked mails (COD mail is left alone).", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	returnBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine("Send the ticked mails back to whoever sent them.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	openBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	returnBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	-- room on the left of each mail for its tick
	MailItem1:ClearAllPoints()
	MailItem1:SetPoint("TOPLEFT", InboxFrame, "TOPLEFT", 48, -80)
	for i = 1, ROWS do
		local row = _G["MailItem" .. i]
		row:SetWidth(280)
		local exp = _G["MailItem" .. i .. "ExpireTime"]
		if exp then exp:ClearAllPoints() exp:SetPoint("TOPRIGHT", row, "TOPRIGHT", 10, -4) end
		local c = CreateFrame("CheckButton", "ShaggyMailCheck" .. i, row, "UICheckButtonTemplate")
		c:SetWidth(24) c:SetHeight(24)
		c:SetPoint("RIGHT", row, "LEFT", 1, -5)
		c.row = i
		c.num = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		c.num:SetPoint("BOTTOM", c, "TOP", 0, -2)
		c:SetScript("OnClick", function(self)
			local idx = IndexOf(self.row)
			local on = self:GetChecked() and true or false
			-- Shift-click: everything between the last tick and this one
			if IsShiftKeyDown() and lastClicked and lastClicked ~= idx then
				local a, b = math.min(lastClicked, idx), math.max(lastClicked, idx)
				for k = a, b do selected[k] = on or nil end
			else
				selected[idx] = on or nil
			end
			lastClicked = idx
			InboxFrame_Update()
		end)
		checks[i] = c
	end
	-- the game's "Not all of your mail could be delivered" note sits under these buttons: said in chat instead
	if InboxTooMuchMail then
		InboxTooMuchMail:Hide()
		InboxTooMuchMail.Show = function()
			if not SM.saidTooMuch then
				SM.saidTooMuch = true
				SM.Print("Not all of your mail could be delivered: the inbox shows 50 at a time.")
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the expiry button: what happens to the mail when it runs out, and a click to do it now
-- ------------------------------------------------------------------------------------------------
StaticPopupDialogs["SHAGGYMAIL_DELETE"] = {
	text = "Delete this mail? It still holds %s.",
	button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel",
	OnAccept = function(self, data) if data then DeleteInboxItem(data) end end,
	showAlert = 1, timeout = 0, hideOnEscape = 1,
}

-- a sale the auction house has not paid out yet ("Sale Pending"): it counts down to its delivery, it does not run out
local function Pending(idx)
	if not GetInboxInvoiceInfo then return false end
	local kind = GetInboxInvoiceInfo(idx)
	return kind == "seller_temp_invoice"
end
SM.Pending = Pending

local function WillReturn(idx)
	local _, _, _, _, _, _, _, _, _, wasReturned, _, canReply = GetInboxHeaderInfo(idx)
	return canReply and not wasReturned
end

local function MakeExpiry(i)
	local row = _G["MailItem" .. i]
	local b = CreateFrame("Button", nil, row)
	b:SetWidth(16) b:SetHeight(16)
	b:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 8, 6)
	b.tex = b:CreateTexture(nil, "ARTWORK")
	b.tex:SetAllPoints()
	b:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	b:SetScript("OnEnter", function(self)
		local idx = IndexOf(i)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if WillReturn(idx) then
			GameTooltip:AddLine("Goes back to the sender when it runs out.")
			GameTooltip:AddLine("Click: send it back now.", 1, 1, 1)
		else
			GameTooltip:AddLine("Is deleted when it runs out.")
			GameTooltip:AddLine("Click: delete it now.", 1, 1, 1)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", function()
		if SM.Running() then return end
		local idx = IndexOf(i)
		if idx > GetInboxNumItems() then return end
		if WillReturn(idx) then ReturnInboxItem(idx) return end
		if not InboxItemCanDelete(idx) then SM.Print("That mail cannot be deleted.") return end
		local money = select(5, GetInboxHeaderInfo(idx)) or 0
		local first
		for a = 1, ATTACHMENTS_MAX_RECEIVE or 12 do first = GetInboxItem(idx, a) if first then break end end
		if first or money > 0 then
			local dlg = StaticPopup_Show("SHAGGYMAIL_DELETE", first or SM.Money(money))
			if dlg then dlg.data = idx end
		else
			DeleteInboxItem(idx)
		end
	end)
	expiry[i] = b
end

-- ------------------------------------------------------------------------------------------------
-- after the game draws the inbox: ticks, expiry buttons, numbers
-- ------------------------------------------------------------------------------------------------
local function AfterUpdate()
	if not checks[1] and SM.DB().select then MakeChecks() end
	local db = SM.DB()
	local n = GetInboxNumItems()
	for i = 1, ROWS do
		local idx = IndexOf(i)
		local c = checks[i]
		if c then
			if db.select and idx <= n then
				c:Show()
				c:SetChecked(selected[idx] and true or false)
				c.num:SetText(idx)
			else
				c:Hide()
			end
		end
		local pending = idx <= n and Pending(idx)
		if pending then
			-- the time shown is when the money arrives: green, so it is not taken for a mail running out
			local exp = _G["MailItem" .. i .. "ExpireTime"]
			if exp and exp.SetTextColor then exp:SetTextColor(0.3, 1, 0.3) end
		end
		if db.expiry then
			if not expiry[i] then MakeExpiry(i) end
			local b = expiry[i]
			if idx <= n and not pending then
				b.tex:SetTexture(WillReturn(idx) and [[Interface\ChatFrame\ChatFrameExpandArrow]] or [[Interface\Buttons\UI-GroupLoot-Pass-Up]])
				b:Show()
			else
				b:Hide()
			end
		elseif expiry[i] then
			expiry[i]:Hide()
		end
		if SM.busy then
			local btn = _G["MailItem" .. i .. "Button"]
			if btn then btn:Disable() end
		end
	end
	if openBtn then
		if db.select then openBtn:Show() returnBtn:Show() else openBtn:Hide() returnBtn:Hide() end
		UpdateButtons()
	end
end
SM.InboxUpdated = AfterUpdate

-- ------------------------------------------------------------------------------------------------
-- quick clicks on a mail: Shift takes it all, Ctrl sends it back
-- ------------------------------------------------------------------------------------------------
local function Quick(index)
	local db = SM.DB()
	if IsShiftKeyDown() and db.shiftTake then
		local cod = select(6, GetInboxHeaderInfo(index)) or 0
		if cod > 0 then SM.Print("That mail is COD: open it to pay and take it.") return true end
		AutoLootMailItem(index)
		return true
	elseif IsControlKeyDown() and db.ctrlReturn then
		if WillReturn(index) then ReturnInboxItem(index) else SM.Print("That mail cannot be sent back.") end
		return true
	end
	return false
end

local function Hook()
	local origClick = InboxFrame_OnClick
	if origClick then
		InboxFrame_OnClick = function(self, index, ...)
			if SM.busy then return end
			if index and Quick(index) then
				if self and self.SetChecked then self:SetChecked(nil) end
				return
			end
			return origClick(self, index, ...)
		end
	end
	local origMod = InboxFrame_OnModifiedClick
	if origMod then
		InboxFrame_OnModifiedClick = function(self, index, ...)
			if SM.busy then return end
			if index and Quick(index) then return end
			return origMod(self, index, ...)
		end
	end
	-- several items: list them in the mail's tooltip, and say what the clicks do
	if InboxFrameItem_OnEnter then
		hooksecurefunc("InboxFrameItem_OnEnter", function(self)
			local idx = self and self.index
			if not idx then return end
			local db = SM.DB()
			local _, _, _, _, money, cod, _, count, _, wasReturned, _, canReply = GetInboxHeaderInfo(idx)
			if Pending(idx) then
				local _, _, _, _, _, _, _, delay, h, m = GetInboxInvoiceInfo(idx)
				GameTooltip:AddLine("Sale pending: the money arrives" .. ((h and m) and string.format(" at %d:%02d", h, m) or " soon") .. ".", .3, 1, .3, true)
			end
			if db.tooltip and (count or 0) > 1 then
				for a = 1, ATTACHMENTS_MAX_RECEIVE or 12 do
					local name, tex, n = GetInboxItem(idx, a)
					if name then
						local link = GetInboxItemLink(idx, a) or name
						GameTooltip:AddLine((n or 1) > 1 and (link .. " x" .. n) or link)
						GameTooltip:AddTexture(tex)
					end
				end
			end
			if db.shiftTake and ((money or 0) > 0 or (count or 0) > 0) and (cod or 0) == 0 then
				GameTooltip:AddLine("|cffeda55fShift-click|r: take what is in it.")
			end
			if db.ctrlReturn and canReply and not wasReturned then
				GameTooltip:AddLine("|cffeda55fCtrl-click|r: send it back.")
			end
			GameTooltip:Show()
		end)
	end
	hooksecurefunc("InboxFrame_Update", function() pcall(AfterUpdate) end)
	-- the mouse wheel turns the pages
	MailFrame:EnableMouseWheel(true)
	MailFrame:HookScript("OnMouseWheel", function(self, delta)
		if not SM.DB().wheel or not InboxFrame:IsVisible() then return end
		if delta < 0 then
			if math.ceil(GetInboxNumItems() / ROWS) > (InboxFrame.pageNum or 1) then InboxNextPage() end
		elseif (InboxFrame.pageNum or 1) > 1 then
			InboxPrevPage()
		end
	end)
end

SM.On("PLAYER_LOGIN", function()
	pcall(Hook)
	-- the ticks (and the room the mails make for them) are set up now, not when the mailbox first opens:
	-- done then, the mails were seen jumping to the right
	if not checks[1] and SM.DB().select then pcall(MakeChecks) end
end)
tinsert(SM.onClose, function() wipe(selected) lastClicked = nil end)
SM.On("MAIL_INBOX_UPDATE", function() UpdateButtons() end)
