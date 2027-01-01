-- ShaggyMail: sending: Alt-click to attach (and send), the address book, names that complete as you type, the
-- last name kept, money as the subject, and trades turned away while the mailbox is open
local SM = ShaggyMail
if not SM or SM.send then return end
SM.send = true

-- ------------------------------------------------------------------------------------------------
-- Alt-click an item in your bags: attach it; with a name filled in (and Auto-send on), send it
-- ------------------------------------------------------------------------------------------------
local function AltAttach(self, button)
	local db = SM.DB()
	if not (db.altAttach and button == "LeftButton" and IsAltKeyDown()) then return end
	if not (SendMailFrame and SendMailFrame:IsVisible()) or CursorHasItem() then return end
	local bag, slot = self:GetParent():GetID(), self:GetID()
	local tex, count = GetContainerItemInfo(bag, slot)
	if not tex then return end
	PickupContainerItem(bag, slot)
	ClickSendMailItemButton()
	if db.autoSend and (SendMailNameEditBox:GetText() or "") ~= "" then
		for i = 1, ATTACHMENTS_MAX_SEND or 12 do
			local _, t, n = GetSendMailItem(i)
			if t == tex and n == count then
				SendMailFrame_SendMail()
				break
			end
		end
	end
end

local function TipLine(tooltip)
	local db = SM.DB()
	if not (db.altAttach and db.autoSend) then return end
	if not (SendMailFrame and SendMailFrame:IsVisible()) or CursorHasItem() then return end
	local name = SendMailNameEditBox:GetText() or ""
	if name ~= "" and tooltip:GetOwner() and tooltip:GetOwner().GetParent and tooltip:GetOwner():GetParent()
		and (tooltip:GetOwner():GetParent():GetName() or ""):find("^ContainerFrame") then
		tooltip:AddLine("|cffeda55fAlt-click|r: send this to " .. name .. ".")
		tooltip:Show()
	end
end

-- ------------------------------------------------------------------------------------------------
-- names: your characters, the people you mailed last, friends and guild
-- ------------------------------------------------------------------------------------------------
-- (All of them, of either side: whether a letter may go to the other side is the server's to say. Every character
-- that has been logged in with ShaggyMail is known; those ShaggyBags has seen are added, if it is there.)
local function Alts()
	local out, me, seen = {}, UnitName("player"), {}
	for name in pairs(SM.Book().alts) do
		if name ~= me then seen[name] = true out[#out + 1] = name end
	end
	local bags = rawget(_G, "ShaggyBagsDB")
	local theirs = type(bags) == "table" and type(bags.realms) == "table" and bags.realms[GetRealmName() or "?"]
	if type(theirs) == "table" then
		for name, c in pairs(theirs) do
			if type(name) == "string" and type(c) == "table" and type(c.bags) == "table" and name ~= me and not seen[name] then
				seen[name] = true out[#out + 1] = name
			end
		end
	end
	table.sort(out)
	return out
end

local function Friends()
	local out = {}
	for i = 1, GetNumFriends() do
		local name = GetFriendInfo(i)
		if name then out[#out + 1] = name end
	end
	table.sort(out)
	return out
end

local function Guild()
	local out = {}
	if not IsInGuild() then return out end
	local me = UnitName("player")
	for i = 1, GetNumGuildMembers(true) do
		local name, _, _, _, _, _, _, _, online = GetGuildRosterInfo(i)
		if name and name ~= me then out[#out + 1] = { name, online } end
	end
	-- the ones online first
	table.sort(out, function(a, b)
		if (a[2] and true or false) ~= (b[2] and true or false) then return a[2] and true or false end
		return a[1] < b[1]
	end)
	local names = {}
	for i = 1, #out do names[i] = out[i][1] end
	return names
end

local function Remember(name)
	name = name and strtrim(name) or ""
	if name == "" then return end
	local recent = SM.Book().recent
	for i = #recent, 1, -1 do if recent[i]:lower() == name:lower() then tremove(recent, i) end end
	tinsert(recent, 1, name)
	for i = #recent, 16, -1 do tremove(recent, i) end
end

-- The list under the book button: four columns, each showing MOST names at a time. A longer one is moved with the mouse
-- wheel over it, or with the line at its foot.
local list, rows = nil, {}
local ROW, MOST = 18, 12
local first = {}                     -- [column] = the first name shown
local spans = {}                     -- [column] = { left, right }: which column the mouse is over
local data

local function Pick(name)
	SendMailNameEditBox:SetText(name)
	if SendMailSubjectEditBox then SendMailSubjectEditBox:SetFocus() end
	list:Hide()
end

local FillList
local function Move(col, by)
	local names = data and data[col] and data[col][2]
	if not names then return end
	local to = math.max(1, math.min((first[col] or 1) + by, math.max(1, #names - MOST + 1)))
	if to ~= (first[col] or 1) then first[col] = to FillList(true) end
end

function FillList(keep)
	if not keep or not data then
		data = {
			{ "Your characters", Alts() },
			{ "Mailed lately", SM.Book().recent },
			{ "Friends", Friends() },
			{ "Guild", Guild() },
		}
		wipe(first)
	end
	local n = 0
	local ranges = {}
	for c, col in ipairs(data) do
		local names = col[2]
		local from0 = math.max(1, math.min(first[c] or 1, math.max(1, #names - MOST + 1)))
		first[c] = from0
		local entries = {}
		entries[1] = { header = col[1] .. (#names > MOST and ("  |cff808080" .. #names .. "|r") or "") }
		if #names == 0 then entries[2] = { none = true } end
		for k = from0, math.min(#names, from0 + MOST - 1) do entries[#entries + 1] = { name = names[k], recent = col[1] == "Mailed lately" } end
		if #names > MOST then
			local above, below = from0 - 1, #names - (from0 + MOST - 1)
			entries[#entries + 1] = { more = true, col = c, above = above, below = below }
		end
		if col[1] == "Mailed lately" and #names > 0 then entries[#entries + 1] = { clear = true } end
		local from = n + 1
		for _, e in ipairs(entries) do
			n = n + 1
			local r = rows[n]
			if not r then
				r = { btn = CreateFrame("Button", nil, list) }
				r.btn:SetHeight(ROW)
				r.fs = r.btn:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
				r.fs:SetPoint("LEFT", 2, 0)
				r.btn:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
				r.btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				rows[n] = r
			end
			r.e = e
			if e.header then
				r.fs:SetText("|cffffd100" .. e.header .. "|r")
				r.btn:EnableMouse(false)
			elseif e.none then
				r.fs:SetText("|cff808080(none)|r")
				r.btn:EnableMouse(false)
			elseif e.more then
				-- (left click: further down; right click: back up. The wheel does the same, a few names at a time)
				r.fs:SetText(("|cff808080%s%s|r"):format(e.above > 0 and (e.above .. " above") or "", e.below > 0 and ((e.above > 0 and ", " or "") .. e.below .. " more") or ""))
				r.btn:EnableMouse(true)
				r.btn:SetScript("OnClick", function(_, mouse) Move(e.col, (mouse == "RightButton" or e.below == 0) and -MOST or MOST) end)
			elseif e.clear then
				r.fs:SetText("|cff808080Clear this list|r")
				r.btn:EnableMouse(true)
				r.btn:SetScript("OnClick", function() wipe(SM.Book().recent) FillList() end)
			else
				r.fs:SetText(e.name)
				r.btn:EnableMouse(true)
				r.btn:SetScript("OnClick", function(_, mouse)
					if mouse == "RightButton" and e.recent then
						local recent = SM.Book().recent
						for i = #recent, 1, -1 do if recent[i] == e.name then tremove(recent, i) end end
						FillList()
					else
						Pick(e.name)
					end
				end)
			end
			r.btn:Show()
		end
		ranges[#ranges + 1] = { from, n }
	end
	for k = n + 1, #rows do rows[k].btn:Hide() end
	-- the Shaggy look first (it changes the font), then laid out in columns
	if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(list) end
	local x, tallest = 8, 0
	for c, rg in ipairs(ranges) do
		-- (as wide as its longest name of all, so that it does not change its width as it is moved)
		local w, y = math.max(110, data[c].wide or 0), -8
		for k = rg[1], rg[2] do w = math.max(w, (rows[k].fs:GetStringWidth() or 0) + 10) end
		data[c].wide = w
		for k = rg[1], rg[2] do
			local b = rows[k].btn
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", list, "TOPLEFT", x, y)
			b:SetWidth(w)
			y = y - ROW
		end
		spans[c] = { x, x + w + 8 }
		x = x + w + 8
		tallest = math.max(tallest, -y)
	end
	list:SetWidth(x)
	list:SetHeight(tallest + 10)
end

local function MakeBook()
	local b = CreateFrame("Button", "ShaggyMailBookButton", SendMailFrame)
	b:SetWidth(24) b:SetHeight(24)
	b:SetPoint("LEFT", SendMailNameEditBox, "RIGHT", 2, 0)
	b:SetNormalTexture([[Interface\Icons\INV_Misc_Book_09]])
	b:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Address book")
		GameTooltip:AddLine("Your characters, the people you mailed lately, friends and guild. A long list moves with the mouse wheel. Right-click a recent name to drop it.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	list = CreateFrame("Frame", "ShaggyMailBook", SendMailFrame)
	list:SetFrameStrata("FULLSCREEN_DIALOG")
	list:SetBackdrop({ bgFile = [[Interface\Tooltips\UI-Tooltip-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	list:SetBackdropColor(0, 0, 0, 0.95)
	list:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -2)
	list:EnableMouse(true)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(self, d)
		local x = GetCursorPosition() / self:GetEffectiveScale() - (self:GetLeft() or 0)
		for c, span in pairs(spans) do
			if x >= span[1] and x < span[2] then Move(c, d > 0 and -3 or 3) return end
		end
	end)
	list:Hide()
	if ShaggySkin and ShaggySkin.Menu then ShaggySkin.Menu(list) end
	b:SetScript("OnClick", function()
		if list:IsShown() then list:Hide() return end
		if IsInGuild() then GuildRoster() end
		FillList()
		list:Show()
	end)
	SendMailFrame:HookScript("OnHide", function() list:Hide() end)
end

-- completing a name as it is typed: your characters first, then the people you mailed lately
local function Complete(box)
	if not SM.DB().complete then return end
	local text = box:GetText() or ""
	if text == "" or box:GetUTF8CursorPosition() ~= strlenutf8(text) then return end
	local low = text:lower()
	local found
	for _, set in ipairs({ Alts(), SM.Book().recent }) do
		for _, name in ipairs(set) do
			if name:lower():sub(1, #low) == low and #name > #text then found = name break end
		end
		if found then break end
	end
	if found then
		box:SetText(found)
		box:HighlightText(#text, -1)
		box:SetCursorPosition(#text)
	end
end

-- ------------------------------------------------------------------------------------------------
-- a mail with money and no subject: the amount as its subject (changed again while it is still the amount)
-- ------------------------------------------------------------------------------------------------
local autoSubject
local function Wire()
	if not SM.DB().wire then return end
	local subject = SendMailSubjectEditBox:GetText() or ""
	if subject ~= "" and subject ~= autoSubject then return end
	local money = MoneyInputFrame_GetCopper(SendMailMoney) or 0
	local text = ""
	if money > 0 then
		local g, s, c = math.floor(money / 10000), math.floor(money / 100) % 100, money % 100
		text = g > 0 and string.format("[%dg %ds %dc]", g, s, c) or s > 0 and string.format("[%ds %dc]", s, c) or string.format("[%dc]", c)
	end
	if text ~= subject then
		autoSubject = text ~= "" and text or nil
		SendMailSubjectEditBox:SetText(text)
	end
end

-- ------------------------------------------------------------------------------------------------
-- hooks
-- ------------------------------------------------------------------------------------------------
local sentTo
local function Hook()
	if ContainerFrameItemButton_OnModifiedClick then
		hooksecurefunc("ContainerFrameItemButton_OnModifiedClick", function(self, button) pcall(AltAttach, self, button) end)
	end
	GameTooltip:HookScript("OnTooltipSetItem", function(tip) pcall(TipLine, tip) end)
	MakeBook()
	SendMailNameEditBox:HookScript("OnChar", function(self) pcall(Complete, self) end)
	SendMailNameEditBox:HookScript("OnEditFocusGained", function(self) self:HighlightText() end)
	if SendMailMoney and SendMailMoney.onValueChangedFunc then
		hooksecurefunc(SendMailMoney, "onValueChangedFunc", function() pcall(Wire) end)
	end
	-- remember who the mail went to; keep the name filled in for the next one
	hooksecurefunc("SendMail", function(name) sentTo = name end)
	if SendMailFrame_Reset then
		hooksecurefunc("SendMailFrame_Reset", function()
			autoSubject = nil
			if SM.DB().autoFill and SM.lastSent then
				SendMailNameEditBox:SetText(SM.lastSent)
				SendMailNameEditBox:HighlightText()
			end
		end)
	end
	if MailFrameTab_OnClick then
		hooksecurefunc("MailFrameTab_OnClick", function(self, tab)
			tab = tab or (self and self.GetID and self:GetID())
			if tab == 2 and SM.DB().autoFill and (SendMailNameEditBox:GetText() or "") == "" then
				local name = SM.lastSent or SM.Book().recent[1]
				if name then SendMailNameEditBox:SetText(name) SendMailNameEditBox:HighlightText() end
			end
		end)
	end
end

SM.On("PLAYER_LOGIN", function() local ok, err = pcall(Hook) if not ok then SM.Print("send part: " .. tostring(err)) end end)
SM.On("MAIL_SEND_SUCCESS", function()
	if sentTo then
		Remember(sentTo)
		SM.lastSent = sentTo
		sentTo = nil
	end
end)

-- ------------------------------------------------------------------------------------------------
-- no trades or guild charters while the mailbox is open
-- ------------------------------------------------------------------------------------------------
local blocked
tinsert(SM.onShow, function()
	if not SM.DB().tradeBlock then return end
	if GetCVar("BlockTrades") == "0" then
		SetCVar("BlockTrades", "1")
		blocked = true
	end
	if PetitionFrame then PetitionFrame:UnregisterEvent("PETITION_SHOW") end
end)
tinsert(SM.onClose, function()
	if blocked then SetCVar("BlockTrades", "0") blocked = nil end
	if PetitionFrame then PetitionFrame:RegisterEvent("PETITION_SHOW") end
	if list then list:Hide() end
end)
SM.On("PETITION_SHOW", function()
	if SM.open and SM.DB().tradeBlock then ClosePetition() end
end)
