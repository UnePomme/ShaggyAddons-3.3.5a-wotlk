--[[
	ShaggyLoot: the loot feed.
	The floating list (off unless ticked; the game's own lines in chat say the same): what you just received (icon, name, how many, and how many you carry
	now), money picked up, and the rare or better items others in your group receive. Each line fades after a few
	seconds. The same item again within a moment adds to its line. Place it with /sloot anchors.
]]
local SL = ShaggyLoot
if not SL or not SL.standalone or SL.feedLoaded then return end
SL.feedLoaded = true

local LINES, LINE_H, STAY, FADE = 7, 20, 6, 1.5
local anchor
local lines = {}
local shown = {}   -- newest first

local P_SELF_MULTI = SL.Pattern(LOOT_ITEM_SELF_MULTIPLE)
local P_SELF = SL.Pattern(LOOT_ITEM_SELF)
local P_PUSH_MULTI = SL.Pattern(LOOT_ITEM_PUSHED_SELF_MULTIPLE)
local P_PUSH = SL.Pattern(LOOT_ITEM_PUSHED_SELF)
local P_OTHER_MULTI = SL.Pattern(LOOT_ITEM_MULTIPLE)
local P_OTHER = SL.Pattern(LOOT_ITEM)

local function Line(i)
	local l = lines[i]
	if l then return l end
	l = CreateFrame("Frame", nil, UIParent)
	l:SetWidth(320) l:SetHeight(LINE_H)
	l:SetFrameStrata("LOW")
	l.icon = l:CreateTexture(nil, "ARTWORK")
	l.icon:SetWidth(LINE_H - 2) l.icon:SetHeight(LINE_H - 2)
	l.icon:SetPoint("LEFT")
	l.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	l.text = l:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	l.text:SetPoint("LEFT", l.icon, "RIGHT", 5, 0)
	l.text:SetShadowOffset(1, -1)
	l:Hide()
	lines[i] = l
	return l
end

local function Draw()
	for i = 1, LINES do
		local e, l = shown[i], Line(i)
		if e then
			l:ClearAllPoints()
			l:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -(i - 1) * LINE_H)
			l.icon:SetTexture(e.icon)
			l.text:SetText(e.text)
			l:SetAlpha(e.alpha or 1)
			l:Show()
		else
			l:Hide()
		end
	end
end

local ticker = CreateFrame("Frame")
ticker:Hide()
ticker:SetScript("OnUpdate", function(self, elapsed)
	local now = GetTime()
	for i = #shown, 1, -1 do
		local e = shown[i]
		local age = now - e.at
		if age > STAY + FADE then
			tremove(shown, i)
		elseif age > STAY then
			e.alpha = 1 - (age - STAY) / FADE
		else
			e.alpha = 1
		end
	end
	Draw()
	if #shown == 0 then self:Hide() end
end)

local function Push(key, icon, text, count)
	local now = GetTime()
	-- the same thing again: its line is kept up to date
	for i, e in ipairs(shown) do
		if e.key == key and now - e.at < STAY then
			e.count = (e.count or 0) + (count or 0)
			e.at = now
			e.text = type(text) == "function" and text(e.count) or text
			tremove(shown, i)
			tinsert(shown, 1, e)
			ticker:Show()
			return
		end
	end
	tinsert(shown, 1, { key = key, icon = icon, count = count or 0, at = now, text = type(text) == "function" and text(count or 0) or text })
	while #shown > LINES do tremove(shown) end
	ticker:Show()
end

local function ItemLine(link, count, who)
	local name, _, quality, _, _, _, _, _, _, texture = GetItemInfo(link)
	if not name then return end
	if who and (quality or 0) < 3 then return end
	local r, g, b = SL.QualityColor(quality)
	local hex = string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
	Push((who or "") .. name, texture, function(total)
		local t = hex .. name .. "|r"
		if total > 1 then t = t .. " x" .. total end
		if who then
			t = "|cffaaaaaa" .. who .. ":|r " .. t
		else
			-- the bags have not counted it yet when the line arrives: what was there plus this
			local have = (GetItemCount(link) or 0)
			if have > total then t = t .. "  |cff8c8c8c(" .. have .. ")|r" end
		end
		return t
	end, count)
end

SL.On("CHAT_MSG_LOOT", function(msg)
	local db = SL.DB()
	if not db.feed or not anchor or type(msg) ~= "string" then return end
	local link, n = msg:match(P_SELF_MULTI or "\001")
	if not link then link, n = msg:match(P_PUSH_MULTI or "\001") end
	if not link then link = msg:match(P_SELF or "\001") or msg:match(P_PUSH or "\001") end
	if link then
		-- the count line reads the bags a moment later, when they have it
		local count = tonumber(n) or 1
		SL.After(0.3, function() ItemLine(link, count) end)
		return
	end
	if not db.feedGroup then return end
	local who, l2, n2 = msg:match(P_OTHER_MULTI or "\001")
	if not who then who, l2 = msg:match(P_OTHER or "\001") end
	if who and l2 then ItemLine(l2, tonumber(n2) or 1, who) end
end)

-- money: the amount is worked out from your purse, so several coins in a row add up on one line
local lastMoney
SL.On("PLAYER_MONEY", function()
	local now = GetMoney()
	local was = lastMoney
	lastMoney = now
	local db = SL.DB()
	if not was or not db.feed or not db.feedMoney or not anchor then return end
	local gain = now - was
	-- only what was picked up: not sales, mail or trades
	if gain <= 0 or (MerchantFrame and MerchantFrame:IsShown()) or (MailFrame and MailFrame:IsShown())
		or (TradeFrame and TradeFrame:IsShown()) or (AuctionFrame and AuctionFrame:IsShown()) then return end
	Push("\001money", [[Interface\Icons\INV_Misc_Coin_01]], function(total) return SL.Money(total) end, gain)
end)

tinsert(SL.onLogin, function()
	lastMoney = GetMoney()
	anchor = SL.Anchor("feed", "Loot feed", 220, LINE_H, "BOTTOM", 330, 200)
end)
