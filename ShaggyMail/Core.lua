--[[
	ShaggyMail: the mailbox made quicker (new code by Shaggy; it does the jobs Postal by Xinhuan did, written fresh).

	  Open All      one button takes every item and coin from the inbox, with filters for each kind of auction
	                house mail, a pause you choose between mails, free bag slots kept, and the next batch of mail
	                fetched when the 50 shown are done (or one click to reload and carry on). Shift-click takes
	                everything, filters or not. A total of what was collected when it is done.
	  Select        a tick on every mail, then Open or Return the ticked ones. Shift-click a tick for a range.
	  Quick clicks  Shift-click a mail to take what is in it, Ctrl-click to send it back, Alt-click an item in your
	                bags to attach it (and send it straight away if a name is filled in). The mouse wheel turns
	                the inbox pages. A mail with several items lists them in its tooltip.
	  Address book  a button by the name box: your characters on this realm, the people you mailed last, friends
	                and guild. Names complete from the same lists as you type; the last name stays filled in.
	  Expiry button each mail shows what happens when it runs out (sent back or deleted); click to do it now.
	  Money subject a mail with only money gets the amount as its subject.
	  Trade block   trade requests and guild charters are turned away while the mailbox is open.
	Settings: the gear next to Open All, or /smail.
	It wears the Shaggy look (skin\ShaggySkin.lua).
]]
if ShaggyMail then return end
ShaggyMail = {}
local SM = ShaggyMail
SM.name = ...

local DEFAULTS = {
	speed = 0.20,             -- seconds between mails
	keepFree = 1,             -- bag slots left free
	verbose = true,           -- a chat line for each mail
	reloadForMore = true,     -- "Get more mail": reload instead of waiting for the next batch
	rake = true,              -- the total in chat when Open All is done
	open = {
		AHSuccess = true, AHExpired = true, AHCancelled = true, AHOutbid = true, AHWon = true,
		NeutralAHSuccess = true, NeutralAHExpired = true, NeutralAHCancelled = true, NeutralAHOutbid = true, NeutralAHWon = true,
		attachments = true,   -- player mail with items
		money = true,         -- player mail with only money
	},
	select = true,
	shiftTake = true, ctrlReturn = true, altAttach = true, autoSend = true, wheel = true, tooltip = true,
	autoFill = true, complete = true,
	expiry = true,
	wire = true,
	tradeBlock = true,
}

local function Fill(t, d)
	for k, v in pairs(d) do
		if type(v) == "table" then
			if type(t[k]) ~= "table" then t[k] = {} end
			Fill(t[k], v)
		elseif t[k] == nil then
			t[k] = v
		end
	end
end

function SM.DB()
	ShaggyMailDB = type(ShaggyMailDB) == "table" and ShaggyMailDB or {}
	if not SM.filled then Fill(ShaggyMailDB, DEFAULTS) SM.filled = true end
	return ShaggyMailDB
end

-- this character's address book (alts and recent names are kept per realm)
function SM.Book()
	local db = SM.DB()
	db.book = type(db.book) == "table" and db.book or {}
	local realm = GetRealmName() or "?"
	local b = db.book[realm]
	if type(b) ~= "table" then b = {} db.book[realm] = b end
	b.alts = type(b.alts) == "table" and b.alts or {}
	b.recent = type(b.recent) == "table" and b.recent or {}
	return b
end

function SM.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyMail|r: " .. msg) end

function SM.Money(c)
	c = math.floor((c or 0) + 0.5)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	local out = {}
	if g > 0 then out[#out + 1] = string.format("|cffffd700%d|rg", g) end
	if s > 0 or g > 0 then out[#out + 1] = string.format("|cffc7c7cf%d|rs", s) end
	out[#out + 1] = string.format("|cffeda55f%d|rc", k)
	return table.concat(out, " ")
end

-- what kind of mail a subject is: "AHSuccess", "AHExpired"... or nil for a player's mail
local PATTERNS
function SM.MailType(subject)
	if not PATTERNS then
		PATTERNS = {}
		for key, global in pairs({ AHCancelled = "AUCTION_REMOVED_MAIL_SUBJECT", AHExpired = "AUCTION_EXPIRED_MAIL_SUBJECT",
			AHOutbid = "AUCTION_OUTBID_MAIL_SUBJECT", AHSuccess = "AUCTION_SOLD_MAIL_SUBJECT", AHWon = "AUCTION_WON_MAIL_SUBJECT" }) do
			local s = _G[global]
			if type(s) == "string" then
				-- the subject with %s replaced by "anything", and its other magic characters made plain
				local p = s:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", ".*"):gsub("%%d", "%%d+")
				PATTERNS[key] = "^" .. p .. "$"
			end
		end
	end
	if subject then
		for key, p in pairs(PATTERNS) do
			if subject:find(p) then return key end
		end
	end
	return nil
end

-- the auction house a mail came from: the neutral one's sender is not your faction's
function SM.IsNeutral(sender)
	local _, factionLocal = UnitFactionGroup("player")
	return sender and factionLocal and not sender:find(factionLocal, 1, true) or false
end

function SM.FreeSlots()
	local free = 0
	for bag = 0, NUM_BAG_SLOTS do
		local n, family = GetContainerNumFreeSlots(bag)
		if family == 0 then free = free + (n or 0) end
	end
	return free
end

-- ------------------------------------------------------------------------------------------------
-- the mailbox session
-- ------------------------------------------------------------------------------------------------
SM.onShow, SM.onClose, SM.onUpdate = {}, {}, {}
local ev = CreateFrame("Frame")
SM.ev = ev
for _, e in ipairs({ "MAIL_SHOW", "MAIL_CLOSED", "PLAYER_LEAVING_WORLD", "MAIL_INBOX_UPDATE", "UI_ERROR_MESSAGE",
	"PLAYER_LOGIN", "MAIL_SEND_SUCCESS", "TRADE_SHOW", "PETITION_SHOW" }) do
	ev:RegisterEvent(e)
end
SM.handlers = {}
ev:SetScript("OnEvent", function(self, event, ...)
	if event == "MAIL_SHOW" then
		SM.open = true
		for _, f in ipairs(SM.onShow) do pcall(f) end
	elseif event == "MAIL_CLOSED" or event == "PLAYER_LEAVING_WORLD" then
		if SM.open then
			SM.open = false
			for _, f in ipairs(SM.onClose) do pcall(f) end
		end
	end
	local h = SM.handlers[event]
	if h then for _, f in ipairs(h) do f(...) end end
end)
function SM.On(event, f)
	SM.handlers[event] = SM.handlers[event] or {}
	tinsert(SM.handlers[event], f)
end

-- a skinned button on one of the game's mail windows
function SM.Button(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(24)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	if ShaggySkin and ShaggySkin.Apply then pcall(ShaggySkin.Apply, nil, "button", b, true) end
	return b
end

SM.On("PLAYER_LOGIN", function()
	SM.DB()
	-- this character in the address book
	local name, faction = UnitName("player"), UnitFactionGroup("player")
	if name then SM.Book().alts[name] = faction or "?" end
end)
