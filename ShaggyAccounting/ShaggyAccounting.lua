-- ShaggyAccounting (standalone): when the ShaggyAIO pack is loaded with its own ShaggyAccounting module switched on, this copy
-- stays off (switch that module off in Shaggy_Hub to use this one)
if Shaggy_ModuleIsOn and Shaggy_ModuleIsOn("ShaggyAccounting") then return end
--[[
	ShaggyAccounting: where your gold comes from and where it goes (new code by Shaggy).

	What it records, per realm and faction:
	  - Sales, purchases, expired and cancelled auctions, read from the auction house mail as you (or Postal)
	    take it. Items you sell to a merchant are recorded as sales too.
	  - Every change in your gold, sorted by source: auction sales, vendor sales, loot, quests, mail, trade,
	    and on the other side auction buys, deposits, vendor buys, repairs, flights, training, postage...
	  - Your gold per character per day, and by the minute for the last two days.
	The first time it runs it brings in TradeSkillMaster Accounting's saved history (data only, no TSM code).

	The window (/sacc or /shaggyaccounting) has four pages:
	  Summary  gold per character and in total, this session (and gold per hour), income and expenses by source
	  Ledger   every sale, purchase, expired and cancelled auction; search, sort by any column, export as CSV
	  Items    per item: sold, average sale, bought, average buy, profit each, sell-through, total earned;
	           sort by earned for top earners or by sell-through for slow movers
	  Gold     gold over time as a line chart, for the characters picked
	The time buttons at the bottom and the character list at the top apply to every page.

	ShaggyTooltips shows "You sold N, average X" from here.
	Data lives in ShaggyAccountingDB.accounting (your SavedVariables only).
]]
if ShaggyAccounting then return end
ShaggyAccounting = {}
local SA = ShaggyAccounting

local floor, abs, max, min = math.floor, math.abs, math.max, math.min
local tinsert, tsort, tconcat, tremove = table.insert, table.sort, table.concat, table.remove
local DAY = 86400

local function Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100ShaggyAccounting|r: " .. msg)
end

local function Money(c)
	c = floor((c or 0) + 0.5)
	if ShaggyPrices and ShaggyPrices.Money then
		if c < 0 then return "|cffff4040-|r" .. ShaggyPrices.Money(-c) end
		return ShaggyPrices.Money(c)
	end
	return tostring(c)
end

-- plain gold text for CSV
local function Gold(c) return string.format("%.4f", (c or 0) / 10000) end

-- ------------------------------------------------------------------------------------------------
-- storage
-- ------------------------------------------------------------------------------------------------
local function RealmKey() return (UnitFactionGroup("player") or "?") .. " - " .. (GetRealmName() or "?") end
local function Me() return UnitName("player") or "?" end
local function Today(t) return date("%Y-%m-%d", t or time()) end

local LISTS = { "sales", "buys", "expired", "cancelled", "names", "gold", "flow", "posts", "ticks", "recent" }

local function R()
	ShaggyAccountingDB = ShaggyAccountingDB or {}
	local a = ShaggyAccountingDB.accounting
	if type(a) ~= "table" then
		a = {}
		ShaggyAccountingDB.accounting = a
	end
	a.realms = type(a.realms) == "table" and a.realms or {}
	local k = RealmKey()
	local r = a.realms[k]
	if type(r) ~= "table" then
		r = {}
		a.realms[k] = r
	end
	for _, n in ipairs(LISTS) do
		if type(r[n]) ~= "table" then r[n] = {} end
	end
	return r
end

-- anything that changes the data bumps this, so the pages and the tooltip summary rebuild
local version = 0
local function Changed() version = version + 1 end

-- item keys: "36506" or, for random-suffix items, "36506:-14"
local function KeyOf(link)
	if not link then return nil end
	local id, suffix = link:match("item:(%-?%d+):%-?%d+:%-?%d+:%-?%d+:%-?%d+:%-?%d+:(%-?%d+)")
	if not id then
		id = link:match("item:(%-?%d+)")
		suffix = "0"
	end
	if not id then return nil end
	if suffix and suffix ~= "0" then return id .. ":" .. suffix end
	return id
end
SA.KeyOf = KeyOf

local function LinkOf(key)
	if not key then return nil end
	local id, suffix = key:match("^(%d+):?(%-?%d*)$")
	if not id then return nil end
	return "item:" .. id .. ":0:0:0:0:0:" .. (suffix ~= "" and suffix or "0")
end

local reverse -- name -> key
local function Remember(key, name)
	if not key or not name or name == "" then return end
	local names = R().names
	if names[key] ~= name then
		names[key] = name
		if reverse then reverse[name] = reverse[name] or key end
	end
end

local function KeyFromName(name)
	if not name then return nil end
	local names = R().names
	if not reverse then
		reverse = {}
		for k, n in pairs(names) do
			if not reverse[n] or not k:find("^n:") then reverse[n] = k end
		end
	end
	if reverse[name] and not reverse[name]:find("^n:") then return reverse[name] end
	local _, link = GetItemInfo(name)
	local key = KeyOf(link)
	if key then
		Remember(key, name)
		reverse[name] = key
		return key
	end
	key = "n:" .. name
	Remember(key, name)
	return key
end

local function NameOf(key)
	local n = R().names[key]
	if n then return n end
	local link = LinkOf(key)
	return link and GetItemInfo(link) or key
end

-- rows (strings keep SavedVariables small):
--   sales / buys        key;count;each;time;who;character;source
--   expired / cancelled key;count;time;character
local function AddTrade(list, key, count, each, t, who, char, source)
	tinsert(R()[list], tconcat({ key, count, floor(each + 0.5), t, who or "?", char or Me(), source or "Auction" }, ";"))
	Changed()
end

local function AddGone(list, key, count, t, char)
	tinsert(R()[list], tconcat({ key, count, t, char or Me() }, ";"))
	Changed()
end

local function ParseTrade(row)
	local key, count, each, t, who, char, source = row:match("^([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")
	if not key then return nil end
	return key, tonumber(count) or 1, tonumber(each) or 0, tonumber(t) or 0, who, char, source
end

local function ParseGone(row)
	local key, count, t, char = row:match("^([^;]*);([^;]*);([^;]*);([^;]*)$")
	if not key then return nil end
	return key, tonumber(count) or 1, tonumber(t) or 0, char
end

-- money flow per day: flow[day]["+Loot;Name"] = copper (income), "-Repair;Name" (expense)
local function Flow(kind, amount, t, char)
	if not amount or amount == 0 then return end
	local day = Today(t)
	local f = R().flow
	f[day] = f[day] or {}
	local k = (amount > 0 and "+" or "-") .. kind .. ";" .. (char or Me())
	f[day][k] = (f[day][k] or 0) + abs(amount)
	-- and by the minute, for the last two days: "minute;+Loot;Name;copper"
	local minute, now = floor((t or time()) / 60), floor(time() / 60)
	if minute >= now - 2 * 24 * 60 then
		local recent = R().recent
		local head = minute .. ";" .. k .. ";"
		local last = recent[#recent]
		if last and last:sub(1, #head) == head then
			recent[#recent] = head .. floor((tonumber(last:sub(#head + 1)) or 0) + abs(amount) + 0.5)
		else
			recent[#recent + 1] = head .. floor(abs(amount) + 0.5)
		end
	end
	Changed()
end

-- money: what you have. As the game shuts a character down it says 0 for a moment: then the last amount known is used.
local function LogGold(money)
	money = money or GetMoney()
	local g = R().gold
	local me = Me()
	g[me] = type(g[me]) == "table" and g[me] or {}
	g[me][Today()] = money
	-- and by the minute, for the "1H" and "1D" charts: "minute;copper" lines, the last two days of them
	local ticks = R().ticks
	local mine = type(ticks[me]) == "table" and ticks[me] or {}
	ticks[me] = mine
	local minute = floor(time() / 60)
	local lastMinute, lastMoney = (mine[#mine] or ""):match("^(%d+);(%d+)$")
	if tonumber(lastMinute) == minute then
		mine[#mine] = minute .. ";" .. money
	elseif tonumber(lastMoney) ~= money or #mine == 0 then
		mine[#mine + 1] = minute .. ";" .. money
	end
	-- old ones go, but the newest one before the two days stays: it is where the chart starts from
	local cut = minute - 2 * 24 * 60
	while #mine > 1 and (tonumber(mine[2]:match("^(%d+)")) or 0) < cut do tremove(mine, 1) end
	while #mine > 3000 do tremove(mine, 1) end
end

-- Once: puts right what older versions kept. A logout or a reload was written down as 0 gold, for that minute and for the
-- day. The day gets its last real amount from the by-the-minute record, or else what the next day began with (its last
-- amount less what came in and went out on it). TradeSkillMaster's own gold log counts in whole thousands only: those
-- days go too. Everything taken out is kept in goldOld.
local function RepairGold(r)
	if r.goldFixed or type(r.gold) ~= "table" then return end
	r.goldFixed = 1
	r.goldOld = {}
	for char, days in pairs(r.gold) do
		if type(days) == "table" then
			local old = {}
			for d, v in pairs(days) do old[d] = v end
			r.goldOld[char] = old
			local ticks, real, lastOf = type(r.ticks) == "table" and r.ticks[char], {}, {}
			if type(ticks) == "table" then
				for _, line in ipairs(ticks) do
					local minute, v = line:match("^(%d+);(%d+)$")
					if minute and tonumber(v) > 0 then
						real[#real + 1] = line
						lastOf[Today(tonumber(minute) * 60)] = tonumber(v)
					end
				end
				r.ticks[char] = real
			end
			local order = {}
			for d in pairs(old) do order[#order + 1] = d end
			tsort(order, function(a, b) return a > b end)
			-- from the newest day back
			local nextDay
			for _, d in ipairs(order) do
				local v = old[d]
				if v == 0 then
					v = lastOf[d]
					if not v and nextDay then
						local net = 0
						for day, f in pairs(type(r.flow) == "table" and r.flow or {}) do
							if day > d and day <= nextDay and type(f) == "table" then
								for k, amount in pairs(f) do
									if k:match(";(.*)$") == char then net = net + (k:sub(1, 1) == "+" and amount or -amount) end
								end
							end
						end
						v = days[nextDay] - net
						if v < 0 then v = nil end
					end
				elseif v % 10000000 == 0 then
					v = nil
				end
				days[d] = v
				if v then nextDay = d end
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- TSM Accounting history (once per realm and faction)
-- ------------------------------------------------------------------------------------------------
local function SplitLines(text)
	local out = {}
	for line in (text or ""):gmatch("[^\n]+") do tinsert(out, line) end
	return out
end

-- itemString first, then the name (which can hold commas), then `tail` fixed fields
local function SplitRow(line, tail)
	local f = {}
	for v in (line .. ","):gmatch("([^,]*),") do tinsert(f, v) end
	if #f < tail + 2 then return nil end
	local itemString = f[1]
	local name = tconcat(f, ",", 2, #f - tail)
	local rest = {}
	for i = #f - tail + 1, #f do tinsert(rest, f[i]) end
	return itemString, name, rest
end

local BUY_KIND = { Auction = "Auction buys", COD = "COD buys", Vendor = "Vendor buys", Trade = "Trade" }
local SALE_KIND = { Auction = "Auction sales", COD = "COD sales", Vendor = "Vendor sales", Trade = "Trade" }
local INCOME_KIND = { ["Money Transfer"] = "Mail", ["Garrison"] = "Other" }
local EXPENSE_KIND = { ["Repair Bill"] = "Repairs", ["Postage"] = "Postage", ["Money Transfer"] = "Mail sent" }

function SA.ImportTSM()
	local r = R()
	if r.tsmImported then return 0 end
	local db = TradeSkillMaster_AccountingDB
	local src = type(db) == "table" and type(db.factionrealm) == "table" and db.factionrealm[RealmKey()]
	if type(src) ~= "table" then return 0 end
	local strings = type(db.global) == "table" and type(db.global.itemStrings) == "table" and db.global.itemStrings or {}
	for name, s in pairs(strings) do
		local key = KeyOf(s)
		if key then Remember(key, name) end
	end
	local n = 0
	local function Trades(text, list, kinds)
		local lines = SplitLines(text)
		for i = 2, #lines do
			-- stackSize, quantity, price, other, player, time, source
			local s, name, f = SplitRow(lines[i], 7)
			local key = s and KeyOf(s)
			local qty, price, t = f and tonumber(f[2]), f and tonumber(f[3]), f and tonumber(f[6])
			if key and qty and price and t then
				Remember(key, name)
				tinsert(r[list], tconcat({ key, qty, floor(price + 0.5), t, f[4] ~= "" and f[4] or "?", f[5], f[7] ~= "" and f[7] or "Auction" }, ";"))
				local kind = kinds[f[7]] or (list == "sales" and "Auction sales" or "Auction buys")
				Flow(kind, (list == "sales" and 1 or -1) * qty * price, t, f[5])
				n = n + 1
			end
		end
	end
	local function Gone(text, list)
		local lines = SplitLines(text)
		for i = 2, #lines do
			-- stackSize, quantity, player, time
			local s, name, f = SplitRow(lines[i], 4)
			local key = s and KeyOf(s)
			local qty, t = f and tonumber(f[2]), f and tonumber(f[4])
			if key and qty and t then
				Remember(key, name)
				tinsert(r[list], tconcat({ key, qty, t, f[3] }, ";"))
				n = n + 1
			end
		end
	end
	local function Cash(text, sign, kinds)
		local lines = SplitLines(text)
		for i = 2, #lines do
			local kind, amount, _, player, t = lines[i]:match("^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)$")
			amount, t = tonumber(amount), tonumber(t)
			if amount and t then
				Flow(kinds[kind] or kind, sign * amount, t, player)
				n = n + 1
			end
		end
	end
	Trades(src.csvSales, "sales", SALE_KIND)
	Trades(src.csvBuys, "buys", BUY_KIND)
	Gone(src.csvExpired, "expired")
	Gone(src.csvCancelled, "cancelled")
	Cash(src.csvIncome, 1, INCOME_KIND)
	Cash(src.csvExpense, -1, EXPENSE_KIND)
	-- (its gold log is left out: it counts in whole thousands of gold only)
	r.tsmImported = time()
	Changed()
	return n
end

-- ------------------------------------------------------------------------------------------------
-- auction house: what you have posted (sale mail does not say how many were sold)
-- ------------------------------------------------------------------------------------------------
local function Posts()
	local p = R().posts
	local me = Me()
	p[me] = type(p[me]) == "table" and p[me] or {}
	return p[me]
end

local function PrunePosts()
	local cut = time() - 3 * DAY
	for k, v in pairs(Posts()) do
		local t = tonumber(v:match(";(%d+)$"))
		if not t or t < cut then Posts()[k] = nil end
	end
end

local function ReadOwned()
	local posts = Posts()
	local now = time()
	for i = 1, GetNumAuctionItems("owner") do
		local name, _, count, _, _, _, minBid, _, buyout = GetAuctionItemInfo("owner", i)
		if name and count and count > 0 then
			local key = KeyOf(GetAuctionItemLink("owner", i))
			if key then Remember(key, name) end
			if buyout and buyout > 0 then
				posts[name .. ";" .. buyout] = count .. ";" .. now
				posts[name .. ";u"] = floor(buyout / count) .. ";" .. now
			elseif minBid and minBid > 0 then
				posts[name .. ";u"] = posts[name .. ";u"] or (floor(minBid / count) .. ";" .. now)
			end
		end
	end
end

local function SoldCount(name, total)
	local posts = Posts()
	local exact = posts[name .. ";" .. total]
	if exact then return tonumber(exact:match("^(%d+)")) or 1 end
	local unit = posts[name .. ";u"]
	unit = unit and tonumber(unit:match("^(%d+)"))
	if unit and unit > 0 then return max(1, floor(total / unit + 0.5)) end
	return 1
end

-- ------------------------------------------------------------------------------------------------
-- mail: read each mail just before it is taken
-- ------------------------------------------------------------------------------------------------
local function Pattern(fmt)
	if not fmt then return nil end
	return "^" .. fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$"
end
local SOLD = Pattern(AUCTION_SOLD_MAIL_SUBJECT or "Auction successful: %s")
local WON = Pattern(AUCTION_WON_MAIL_SUBJECT or "Auction won: %s")
local EXPIRED = Pattern(AUCTION_EXPIRED_MAIL_SUBJECT or "Auction expired: %s")
local CANCELLED = Pattern(AUCTION_REMOVED_MAIL_SUBJECT or "Auction cancelled: %s")
local OUTBID = Pattern(AUCTION_OUTBID_MAIL_SUBJECT or "Outbid on %s")

local function Kind(subject)
	if not subject then return nil end
	if SOLD and subject:match(SOLD) then return "sold", subject:match(SOLD) end
	if WON and subject:match(WON) then return "won", subject:match(WON) end
	if EXPIRED and subject:match(EXPIRED) then return "expired", subject:match(EXPIRED) end
	if CANCELLED and subject:match(CANCELLED) then return "cancelled", subject:match(CANCELLED) end
	if OUTBID and subject:match(OUTBID) then return "outbid", subject:match(OUTBID) end
	return nil
end

-- the money that comes in at the mailbox, in the order it was taken, so PLAYER_MONEY can name it
local mailQueue = {}
local lastTake = {}

local function Invoice(i)
	local invoiceType, itemName, player, bid = GetInboxInvoiceInfo(i)
	if not invoiceType and GetInboxText then
		GetInboxText(i) -- some clients only fill the invoice once the mail has been read
		invoiceType, itemName, player, bid = GetInboxInvoiceInfo(i)
	end
	return invoiceType, itemName, player, bid
end

local function BeforeTake(i, what)
	if not i then return end
	local _, _, sender, subject, money, cod, daysLeft, itemCount = GetInboxHeaderInfo(i)
	if not subject then return end
	-- a double click on the same mail is one take
	local sig = i .. ";" .. subject .. ";" .. (money or 0) .. ";" .. (itemCount or 0) .. ";" .. what
	local now = GetTime()
	if lastTake.sig == sig and now - lastTake.at < 0.5 then return end
	lastTake.sig, lastTake.at = sig, now

	local kind, item = Kind(subject)
	local t = time()
	if daysLeft and daysLeft > 0 and daysLeft <= 30 then t = time() - floor((30 - daysLeft) * DAY) end

	local takesMoney = (what == "money" or what == "all") and money and money > 0
	local takesItem = (what == "item" or what == "all") and itemCount and itemCount > 0

	if kind == "sold" and takesMoney then
		local _, itemName, buyer, bid = Invoice(i)
		itemName = itemName or item
		local total = bid and bid > 0 and bid or money
		local count = SoldCount(itemName, total)
		AddTrade("sales", KeyFromName(itemName), count, total / count, t, buyer, Me(), "Auction")
		tinsert(mailQueue, "Auction sales")
	elseif kind == "won" and takesItem then
		local _, itemName, seller, bid = Invoice(i)
		local name, _, count = GetInboxItem(i, 1)
		local link = GetInboxItemLink and GetInboxItemLink(i, 1)
		local key = KeyOf(link) or KeyFromName(name or itemName or item)
		Remember(key, name or itemName or item)
		count = count or 1
		if bid and bid > 0 then AddTrade("buys", key, count, bid / count, t, seller, Me(), "Auction") end
	elseif (kind == "expired" or kind == "cancelled") and takesItem then
		local name, _, count = GetInboxItem(i, 1)
		local link = GetInboxItemLink and GetInboxItemLink(i, 1)
		local key = KeyOf(link) or KeyFromName(name or item)
		Remember(key, name or item)
		AddGone(kind, key, count or 1, t, Me())
	elseif kind == "outbid" and takesMoney then
		tinsert(mailQueue, "Auction refunds")
	elseif takesMoney then
		tinsert(mailQueue, "Mail")
	end

	-- cash on delivery: taking the item pays for it
	if cod and cod > 0 and takesItem then
		local name, _, count = GetInboxItem(i, 1)
		local link = GetInboxItemLink and GetInboxItemLink(i, 1)
		local key = KeyOf(link) or KeyFromName(name)
		if key then
			Remember(key, name)
			count = count or 1
			AddTrade("buys", key, count, cod / count, time(), sender, Me(), "COD")
		end
		tinsert(mailQueue, "COD buys")
	end
end

-- ------------------------------------------------------------------------------------------------
-- where gold changes come from: the window that is open when it changes
-- ------------------------------------------------------------------------------------------------
local context, contextUntil = nil, 0
local function Open(name) context, contextUntil = name, math.huge end
local function Close(name, grace)
	if context == name then contextUntil = GetTime() + (grace or 1.5) end
end
local function Context()
	if context and GetTime() <= contextUntil then return context end
	return nil
end

local repairAt, bidAt, sendAt = 0, 0, 0
local lastMoney

local function Name(delta)
	local c = Context()
	local now = GetTime()
	if c == "merchant" then
		if delta < 0 then return now - repairAt < 3 and "Repairs" or "Vendor buys" end
		return "Vendor sales"
	elseif c == "mail" then
		if delta > 0 then return table.remove(mailQueue, 1) or "Mail" end
		if mailQueue[1] == "COD buys" then return table.remove(mailQueue, 1) end
		return "Mail sent"
	elseif c == "auction" then
		if delta < 0 then return now - bidAt < 3 and "Auction buys" or "Auction deposits" end
		return "Auction refunds"
	elseif c == "loot" then return "Loot"
	elseif c == "quest" then return "Quests"
	elseif c == "taxi" then return "Flights"
	elseif c == "trainer" then return "Training"
	elseif c == "trade" then return "Trade"
	elseif c == "guildbank" then return "Guild bank"
	elseif c == "barber" then return "Barber"
	end
	return "Other"
end

local session = {}

local function OnMoney()
	local now = GetMoney()
	if lastMoney then
		local delta = now - lastMoney
		if delta ~= 0 then Flow(Name(delta), delta) end
	end
	lastMoney = now
	LogGold()
end

-- selling to a merchant: one sale row per item sold
local function OnUseItem(bag, slot)
	if Context() ~= "merchant" or not MerchantFrame or not MerchantFrame:IsShown() then return end
	local link = GetContainerItemLink(bag, slot)
	if not link then return end
	local _, count = GetContainerItemInfo(bag, slot)
	local name, _, _, _, _, _, _, _, _, _, sell = GetItemInfo(link)
	if not sell or sell <= 0 then return end
	local key = KeyOf(link)
	Remember(key, name)
	AddTrade("sales", key, count or 1, sell, time(), "Merchant", Me(), "Vendor")
end

-- ------------------------------------------------------------------------------------------------
-- reading the data for the pages
-- ------------------------------------------------------------------------------------------------
local view = { page = "summary", chars = nil, ledger = "sales", search = "", group = 1, range = 4 }
-- the time ranges, for every page: { button, days, label, minutes between points on the chart (the two short ones) }
local RANGES = { { "1H", nil, "Past hour", 1 }, { "1D", nil, "Past day", 15 }, { "1W", 7, "Past week" }, { "1M", 30, "Past month" }, { "3M", 91, "Past 3 months" }, { "1Y", 365, "Past year" },
	{ "All", nil, "All time" } }

local function Since()
	local range = RANGES[view.range]
	if range[4] then return time() - (range[4] == 1 and 3600 or DAY) end
	local days = range[2]
	if days == nil then return 0 end
	local d = date("*t")
	local midnight = time({ year = d.year, month = d.month, day = d.day, hour = 0 })
	return midnight - days * DAY
end

local function Chars()
	local set, out = {}, {}
	local r = R()
	for c in pairs(r.gold) do set[c] = true end
	for _, list in ipairs({ "sales", "buys" }) do
		for _, row in ipairs(r[list]) do
			local _, _, _, _, _, char = ParseTrade(row)
			if char then set[char] = true end
		end
	end
	set[Me()] = true
	for c in pairs(set) do tinsert(out, c) end
	tsort(out)
	return out
end

-- view.chars: the characters picked, [name] = true (nil: all of them)
local function Want(char) return view.chars == nil or view.chars[char] == true end
-- picks one more or one less; nil: all of them. None left, or every one picked, is all of them again.
local function PickChar(char)
	if not char then view.chars = nil return end
	local set = view.chars or {}
	set[char] = not set[char] or nil
	local every = true
	for _, c in ipairs(Chars()) do if not set[c] then every = false end end
	view.chars = not every and next(set) and set or nil
end
local function CharsText()
	if not view.chars then return "All characters" end
	local n, one = 0, nil
	for c in pairs(view.chars) do n, one = n + 1, c end
	return n == 1 and one or n .. " characters"
end

local function Match(name)
	if view.search == "" then return true end
	return name and name:lower():find(view.search:lower(), 1, true) ~= nil
end

-- latest gold per character on or before `day`
local function GoldOn(char, day)
	local g = R().gold[char]
	if type(g) ~= "table" then return nil end
	local best, bestDay
	for d, v in pairs(g) do
		if d <= day and (not bestDay or d > bestDay) then best, bestDay = v, d end
	end
	return best
end

-- per numeric item ID: sold count, sale total, last sale (for the tooltip)
local summaryVersion, summary = -1, {}
function SA.ItemSummary(id)
	if not id then return nil end
	if summaryVersion ~= version then
		summary = {}
		for _, row in ipairs(R().sales) do
			local key, count, each, t, _, _, source = ParseTrade(row)
			local n = key and tonumber(key:match("^(%d+)"))
			if n and source ~= "Vendor" then
				local s = summary[n] or { count = 0, total = 0, last = 0 }
				s.count = s.count + count
				s.total = s.total + count * each
				if t > s.last then s.last = t end
				summary[n] = s
			end
		end
		summaryVersion = version
	end
	local s = summary[id]
	if not s or s.count == 0 then return nil end
	return s.count, s.total / s.count, s.last
end

-- ------------------------------------------------------------------------------------------------
-- window
-- ------------------------------------------------------------------------------------------------
local frame, pages, lists = nil, {}, {}
local Refresh

local function Backdrop(f, a)
	f:SetBackdrop({ bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	f:SetBackdropColor(0, 0, 0, a or 0.5)
	f:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
end

local function Button(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w, 22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

local function Text(parent, size, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY", size == "small" and "GameFontHighlightSmall" or (size == "head" and "GameFontNormal" or "GameFontHighlight"))
	fs:SetJustifyH(justify or "LEFT")
	return fs
end

-- a button that opens a list to pick from, several if wanted: it stays open until there is a click outside it.
-- options(): the lines as { text, value }; isOn(value): is it picked; pick(value): a click on it
local function Dropdown(parent, w, options, isOn, pick)
	local list, catcher
	local b, Fill
	b = Button(parent, "", w, function()
		if list and list:IsShown() then list:Hide() return end
		if not list then
			-- a click anywhere else closes it
			catcher = CreateFrame("Button", nil, parent)
			catcher:SetFrameStrata("FULLSCREEN")
			catcher:SetAllPoints(UIParent)
			catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			catcher:SetScript("OnClick", function() list:Hide() end)
			list = CreateFrame("Frame", nil, parent)
			list:SetFrameStrata("FULLSCREEN_DIALOG")
			list:SetClampedToScreen(true)
			list:EnableMouse(true)
			Backdrop(list, 0.95)
			list.rows = {}
			list:SetScript("OnHide", function(self) self:Hide() catcher:Hide() end)
			b.list = list
		end
		Fill()
		catcher:Show()
		list:Show()
	end)
	Fill = function()
		local lines, wide = options(), 0
		for i, o in ipairs(lines) do
			local r = list.rows[i]
			if not r then
				r = CreateFrame("Button", nil, list)
				r:SetHeight(20)
				local hl = r:CreateTexture(nil, "HIGHLIGHT")
				hl:SetAllPoints()
				hl:SetTexture(1, 0.82, 0.55, 0.18)
				r.text = Text(r)
				r.text:SetPoint("LEFT", 26, 0)
				r.mark = r:CreateTexture(nil, "ARTWORK")
				r.mark:SetTexture([[Interface\Buttons\UI-CheckBox-Check]])
				r.mark:SetSize(18, 18)
				r.mark:SetPoint("LEFT", 4, 0)
				if ShaggySkin and ShaggySkin.Font then pcall(ShaggySkin.Font, r.text, 14, true) end
				r:SetPoint("TOPLEFT", 4, -6 - (i - 1) * 20)
				r:SetPoint("RIGHT", list, "RIGHT", -4, 0)
				r:SetScript("OnClick", function(self) pick(self.value) Fill() end)
				list.rows[i] = r
			end
			r.value = o[2]
			local on = isOn(o[2])
			r.text:SetText((on and "|cffffffff" or "|cffffd100") .. o[1] .. "|r")
			if on then r.mark:Show() else r.mark:Hide() end
			wide = max(wide, r.text:GetStringWidth() or 0)
			r:Show()
		end
		for i = #lines + 1, #list.rows do list.rows[i]:Hide() end
		list:ClearAllPoints()
		list:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, 2)
		list:SetWidth(max(b:GetWidth() or w, wide + 44))
		list:SetHeight(#lines * 20 + 12)
	end
	return b
end

local function TimeText(t) return t and t > 0 and date("%m/%d %H:%M", t) or "" end

local function ItemText(key)
	local name = NameOf(key)
	local link = LinkOf(key)
	local quality = link and select(3, GetItemInfo(link))  -- ("a and f()" would keep only f's first value)
	local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	-- this client's ITEM_QUALITY_COLORS has no ready-made colour text: built from r, g, b
	if c and c.r then
		return string.format("|cff%02x%02x%02x", floor(c.r * 255 + 0.5), floor(c.g * 255 + 0.5), floor(c.b * 255 + 0.5)) .. name .. "|r"
	end
	return name
end

-- a sortable list: cols = { { title, width, justify } }, rows = { { cells = {...}, sort = {...}, key = itemKey } }
local LIST_ROWS, ROW_H = 17, 18
local function MakeList(parent, name, cols, defaultSort, defaultDesc)
	local L = { cols = cols, data = {}, sortCol = defaultSort or 1, desc = defaultDesc }
	local box = CreateFrame("Frame", nil, parent)
	box:SetPoint("TOPLEFT", 0, -26)
	box:SetPoint("BOTTOMRIGHT", 0, 26)
	Backdrop(box)
	L.box = box

	local x = 8
	L.heads = {}
	for c, col in ipairs(cols) do
		local h = CreateFrame("Button", nil, parent)
		h:SetSize(col[2], 20)
		h:SetPoint("TOPLEFT", x, -4)
		local fs = Text(h, "head", col[3])
		fs:SetAllPoints()
		h.fs = fs
		h:SetScript("OnClick", function()
			if L.sortCol == c then L.desc = not L.desc else L.sortCol, L.desc = c, c ~= 1 end
			L:Sort()
			L:Update()
		end)
		h:SetScript("OnEnter", function() fs:SetTextColor(1, 1, 1) end)
		h:SetScript("OnLeave", function() fs:SetTextColor(1, 0.82, 0) end)
		col.x = x
		x = x + col[2] + 6
		L.heads[c] = h
	end

	local scroll = CreateFrame("ScrollFrame", name, box, "FauxScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -4)
	scroll:SetPoint("BOTTOMRIGHT", -26, 4)
	scroll:SetScript("OnVerticalScroll", function(self, offset)
		FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, function() L:Update() end)
	end)
	L.scroll = scroll

	L.rows = {}
	for i = 1, LIST_ROWS do
		local r = CreateFrame("Button", nil, box)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
		r:SetPoint("RIGHT", box, "RIGHT", -26, 0)
		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetTexture(1, 1, 1, 0.08)
		r.cells = {}
		for c, col in ipairs(cols) do
			local fs = Text(r, "small", col[3])
			fs:SetPoint("LEFT", r, "LEFT", col.x - 4, 0)
			fs:SetWidth(col[2])
			fs:SetHeight(ROW_H)
			r.cells[c] = fs
		end
		r:SetScript("OnEnter", function(self)
			local link = self.key and LinkOf(self.key)
			if link then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetHyperlink(link)
				GameTooltip:Show()
			end
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function(self)
			local link = self.key and LinkOf(self.key)
			if link and IsShiftKeyDown() then
				local _, full = GetItemInfo(link)
				if full and ChatEdit_InsertLink then ChatEdit_InsertLink(full) end
			end
		end)
		L.rows[i] = r
	end

	function L:Sort()
		local c, desc = self.sortCol, self.desc
		tsort(self.data, function(a, b)
			local x, y = a.sort[c], b.sort[c]
			if x == y then return (a.sort[1] or "") < (b.sort[1] or "") end
			if type(x) ~= type(y) then x, y = tostring(x), tostring(y) end
			if desc then return x > y end
			return x < y
		end)
		for i, h in ipairs(self.heads) do
			local t = self.cols[i][1]
			if i == c then t = t .. (desc and " v" or " ^") end
			h.fs:SetText(t)
		end
	end

	function L:Set(data)
		self.data = data
		self:Sort()
		self:Update()
	end

	function L:Update()
		local offset = FauxScrollFrame_GetOffset(self.scroll)
		FauxScrollFrame_Update(self.scroll, #self.data, LIST_ROWS, ROW_H)
		for i, r in ipairs(self.rows) do
			local d = self.data[offset + i]
			if d then
				for c, fs in ipairs(r.cells) do fs:SetText(d.cells[c] or "") end
				r.key = d.key
				r:Show()
			else
				r:Hide()
			end
		end
	end

	return L
end

-- the copy box for CSV export
local exportFrame
local function Export(title, text)
	if not exportFrame then
		exportFrame = CreateFrame("Frame", "ShaggyAccountingExport", UIParent)
		exportFrame:SetSize(620, 380)
		exportFrame:SetPoint("CENTER")
		exportFrame:SetFrameStrata("DIALOG")
		Backdrop(exportFrame, 0.95)
		exportFrame:EnableMouse(true)
		tinsert(UISpecialFrames, "ShaggyAccountingExport")
		exportFrame.title = Text(exportFrame, "head")
		exportFrame.title:SetPoint("TOPLEFT", 12, -10)
		local hint = Text(exportFrame, "small")
		hint:SetPoint("TOPRIGHT", -34, -12)
		hint:SetText("Ctrl+C to copy, then paste into a spreadsheet")
		local close = CreateFrame("Button", nil, exportFrame, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 2, 2)
		local scroll = CreateFrame("ScrollFrame", "ShaggyAccountingExportScroll", exportFrame, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 12, -32)
		scroll:SetPoint("BOTTOMRIGHT", -32, 12)
		local edit = CreateFrame("EditBox", nil, scroll)
		edit:SetMultiLine(true)
		edit:SetAutoFocus(false)
		edit:SetFontObject(ChatFontNormal)
		edit:SetWidth(560)
		edit:SetScript("OnEscapePressed", function() exportFrame:Hide() end)
		scroll:SetScrollChild(edit)
		exportFrame.edit = edit
		if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(exportFrame) end
	end
	exportFrame.title:SetText(title)
	exportFrame.edit:SetText(text)
	exportFrame:Show()
	exportFrame.edit:SetFocus()
	exportFrame.edit:HighlightText()
end

local function CSV(v)
	v = tostring(v or "")
	if v:find("[,\"]") then v = "\"" .. v:gsub("\"", "\"\"") .. "\"" end
	return v
end

-- ------------------------------------------------------------------------------------------------
-- pages
-- ------------------------------------------------------------------------------------------------
local SUM_ROWS = 40        -- lines a column can have; what does not fit in the frame is reached with the mouse wheel
local function BuildSummary(p)
	-- the same frame as the lists on the other pages, with the headings above it
	local box = CreateFrame("Frame", nil, p)
	box:SetPoint("TOPLEFT", 0, -26)
	box:SetPoint("BOTTOMRIGHT", 0, 26)
	Backdrop(box)
	local scroll = CreateFrame("ScrollFrame", "ShaggyAccountingSummaryScroll", box)
	scroll:SetPoint("TOPLEFT", 4, -4)
	scroll:SetPoint("BOTTOMRIGHT", -4, 4)
	-- (no bar: only the wheel, and only when there is more than fits)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local most = max(0, (p.inner:GetHeight() or 0) - (self:GetHeight() or 0))
		self:SetVerticalScroll(max(0, min(most, (self:GetVerticalScroll() or 0) - delta * 54)))
	end)
	p.scroll = scroll
	local inner = CreateFrame("Frame", nil, scroll)
	inner:SetSize(890, 300)
	scroll:SetScrollChild(inner)
	p.inner = inner
	local function Column(x, w, title)
		local c = { lines = {} }
		-- (placed just as the headings of the lists on the other pages are)
		local place = CreateFrame("Frame", nil, p)
		place:SetSize(w, 20)
		place:SetPoint("TOPLEFT", x, -4)
		local h = Text(place, "head")
		h:SetAllPoints()
		h:SetText(title)
		c.head = h
		for i = 1, SUM_ROWS do
			local l = Text(inner, nil)
			l:SetPoint("TOPLEFT", x - 4, 12 - i * 18)
			l:SetWidth(w * 0.55)
			local r = Text(inner, nil, "RIGHT")
			r:SetPoint("TOPLEFT", x - 4 + w * 0.55, 12 - i * 18)
			r:SetWidth(w * 0.45)
			c.lines[i] = { l, r }
		end
		function c:Fill(rows)
			for i, pair in ipairs(self.lines) do
				local row = rows[i]
				pair[1]:SetText(row and row[1] or "")
				pair[2]:SetText(row and row[2] or "")
			end
		end
		return c
	end
	p.gold = Column(8, 230, "Gold")
	p.income = Column(270, 220, "Income")
	p.expense = Column(520, 220, "Expenses")
end

local function FillSummary(p)
	local r = R()
	local today = Today()
	-- gold per character
	local rows, total, has = {}, 0, {}
	for _, c in ipairs(Chars()) do
		local v = c == Me() and GetMoney() or GoldOn(c, today)
		if v and Want(c) then
			tinsert(rows, { c, Money(v) })
			total = total + v
			has[c] = v
		end
	end
	tsort(rows, function(a, b) return a[1] < b[1] end)
	while #rows > SUM_ROWS - 5 do tremove(rows) end
	tinsert(rows, { "|cffffd100Total|r", Money(total) })
	local netRow = { "|cffffd100Net|r", "" }          -- (filled in below)
	tinsert(rows, netRow)
	tinsert(rows, { " ", "" })
	local gained = GetMoney() - (session.money or GetMoney())
	local hours = max((time() - (session.start or time())) / 3600, 1 / 60)
	tinsert(rows, { "|cffffd100This session|r", Money(gained) })
	tinsert(rows, { "Per hour", hours >= 1 / 6 and Money(gained / hours) or "|cff999999after 10 minutes|r" })

	-- income and expenses by source in the period
	local inc, exp = {}, {}
	local net = {}         -- per character: what came in less what went out
	local function Count(sign, kind, char, v)
		if sign and Want(char) then
			net[char] = (net[char] or 0) + (sign == "+" and v or -v)
			local t = sign == "+" and inc or exp
			t[kind] = (t[kind] or 0) + v
		end
	end
	if RANGES[view.range][4] then
		-- the last hour or day: from the by-the-minute record
		local from = Since() / 60
		for _, line in ipairs(r.recent) do
			local minute, sign, kind, char, v = line:match("^(%d+);([%+%-])([^;]*);([^;]*);(%d+)$")
			if minute and tonumber(minute) >= from then Count(sign, kind, char, tonumber(v)) end
		end
	else
		local since = Today(Since())
		for day, kinds in pairs(r.flow) do
			if day >= since then
				for k, v in pairs(kinds) do
					local sign, kind, char = k:match("^([%+%-])([^;]*);(.*)$")
					Count(sign, kind, char, v)
				end
			end
		end
		-- The records start at 0, as the chart on the Gold page does: for a character whose first day is in this range,
		-- what it had to begin with counts as income. So the net comes to what there is now.
		for c, now in pairs(has) do
			local first
			for d in pairs(type(r.gold[c]) == "table" and r.gold[c] or {}) do if not first or d < first then first = d end end
			if first and first >= since then
				local start = now - (net[c] or 0)
				if start > 0 then inc["Starting gold"] = (inc["Starting gold"] or 0) + start
				elseif start < 0 then exp["Not recorded"] = (exp["Not recorded"] or 0) - start end
			end
		end
	end
	local function Rows(t)
		local out, sum = {}, 0
		for k, v in pairs(t) do tinsert(out, { k, Money(v), v }) sum = sum + v end
		tsort(out, function(a, b) return a[3] > b[3] end)
		while #out > SUM_ROWS - 2 do tremove(out) end
		tinsert(out, { "|cffffd100Total|r", Money(sum) })
		return out, sum
	end
	local ir, isum = Rows(inc)
	local er, esum = Rows(exp)
	netRow[2] = Money(isum - esum)
	p.gold:Fill(rows)
	p.income:Fill(ir)
	p.expense:Fill(er)
	p.inner:SetHeight(max(#rows, #ir, #er) * 18 + 12)
	-- (fewer lines than before: not left scrolled past the end)
	local most = max(0, (p.inner:GetHeight() or 0) - (p.scroll:GetHeight() or 0))
	if (p.scroll:GetVerticalScroll() or 0) > most then p.scroll:SetVerticalScroll(most) end
	p.income.head:SetText("Income (" .. RANGES[view.range][3]:lower() .. ")")
	p.expense.head:SetText("Expenses (" .. RANGES[view.range][3]:lower() .. ")")
end

local LEDGERS = {
	{ "sales", "Sales" }, { "buys", "Purchases" }, { "expired", "Expired" }, { "cancelled", "Cancelled" },
}

local function LedgerRows()
	local r = R()
	local since = Since()
	local out, total, qty = {}, 0, 0
	local list = view.ledger
	for _, row in ipairs(r[list]) do
		if list == "sales" or list == "buys" then
			local key, count, each, t, who, char, source = ParseTrade(row)
			local name = key and NameOf(key)
			if key and t >= since and Want(char) and Match(name) then
				tinsert(out, { key = key, raw = { name, count, each, count * each, who, char, t, source },
					cells = { ItemText(key), count, Money(each), Money(count * each), who, char, TimeText(t), source },
					sort = { name, count, each, count * each, who, char, t, source } })
				total, qty = total + count * each, qty + count
			end
		else
			local key, count, t, char = ParseGone(row)
			local name = key and NameOf(key)
			if key and t >= since and Want(char) and Match(name) then
				tinsert(out, { key = key, raw = { name, count, char, t },
					cells = { ItemText(key), count, char, TimeText(t) }, sort = { name, count, char, t } })
				qty = qty + count
			end
		end
	end
	return out, total, qty
end

local TRADE_COLS = { { "Item", 220, "LEFT" }, { "Qty", 44, "RIGHT" }, { "Each", 110, "RIGHT" }, { "Total", 120, "RIGHT" },
	{ "Who", 100, "LEFT" }, { "Character", 100, "LEFT" }, { "When", 96, "LEFT" }, { "Via", 60, "LEFT" } }
local GONE_COLS = { { "Item", 340, "LEFT" }, { "Qty", 60, "RIGHT" }, { "Character", 140, "LEFT" }, { "When", 120, "LEFT" } }

local function BuildLedger(p)
	p.trade = MakeList(p, "ShaggyAccountingLedgerScroll", TRADE_COLS, 7, true)
	p.gone = MakeList(p, "ShaggyAccountingGoneScroll", GONE_COLS, 4, true)
	-- (top right, on the line of the page buttons)
	p.foot = Text(p, nil, "RIGHT")
	p.foot:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -8, 10)
	p.export = Button(p, "Export CSV", 100, function()
		local rows = ((view.ledger == "sales" or view.ledger == "buys") and p.trade or p.gone).data
		local out
		if view.ledger == "sales" or view.ledger == "buys" then
			out = { "Item,Quantity,Each (gold),Total (gold)," .. (view.ledger == "sales" and "Buyer" or "Seller") .. ",Character,Date,Via" }
			for _, d in ipairs(rows) do
				local x = d.raw
				tinsert(out, tconcat({ CSV(x[1]), x[2], Gold(x[3]), Gold(x[4]), CSV(x[5]), CSV(x[6]), date("%Y-%m-%d %H:%M", x[7]), CSV(x[8]) }, ","))
			end
		else
			out = { "Item,Quantity,Character,Date" }
			for _, d in ipairs(rows) do
				local x = d.raw
				tinsert(out, tconcat({ CSV(x[1]), x[2], CSV(x[3]), date("%Y-%m-%d %H:%M", x[4]) }, ","))
			end
		end
		Export("Export: " .. view.ledger .. " (" .. #rows .. " rows)", tconcat(out, "\n"))
	end)
	p.export:SetPoint("BOTTOMRIGHT", -4, 2)
end

local function FillLedger(p)
	local rows, total, qty = LedgerRows()
	local trade = view.ledger == "sales" or view.ledger == "buys"
	local L = trade and p.trade or p.gone
	local other = trade and p.gone or p.trade
	other.box:Hide()
	for _, h in ipairs(other.heads) do h:Hide() end
	L.box:Show()
	for _, h in ipairs(L.heads) do h:Show() end
	if trade then
		L.heads[5].fs:SetText(view.ledger == "sales" and "Buyer" or "Seller")
		L.cols[5][1] = view.ledger == "sales" and "Buyer" or "Seller"
	end
	L:Set(rows)
	if trade then
		p.foot:SetText(#rows .. " rows, " .. qty .. " items, " .. Money(total))
	else
		p.foot:SetText(#rows .. " rows, " .. qty .. " items")
	end
end

local ITEM_COLS = { { "Item", 210, "LEFT" }, { "Sold", 46, "RIGHT" }, { "Avg sale", 104, "RIGHT" }, { "Bought", 60, "RIGHT" },
	{ "Avg buy", 104, "RIGHT" }, { "Profit each", 104, "RIGHT" }, { "Sell-through", 100, "RIGHT" }, { "Earned", 112, "RIGHT" } }

local function ItemRows()
	local r = R()
	local since = Since()
	local items = {}
	local function I(key)
		local it = items[key]
		if not it then
			it = { sold = 0, soldTotal = 0, bought = 0, boughtTotal = 0, listed = 0, sales = 0 }
			items[key] = it
		end
		return it
	end
	for _, row in ipairs(r.sales) do
		local key, count, each, t, _, char, source = ParseTrade(row)
		if key and t >= since and Want(char) then
			local it = I(key)
			it.sold, it.soldTotal = it.sold + count, it.soldTotal + count * each
			if source ~= "Vendor" then it.sales, it.listed = it.sales + 1, it.listed + 1 end
		end
	end
	for _, row in ipairs(r.buys) do
		local key, count, each, t, _, char = ParseTrade(row)
		if key and t >= since and Want(char) then
			local it = I(key)
			it.bought, it.boughtTotal = it.bought + count, it.boughtTotal + count * each
		end
	end
	for _, list in ipairs({ "expired", "cancelled" }) do
		for _, row in ipairs(r[list]) do
			local key, _, t, char = ParseGone(row)
			if key and t >= since and Want(char) then
				local it = I(key)
				it.listed = it.listed + 1
			end
		end
	end
	local out = {}
	for key, it in pairs(items) do
		local name = NameOf(key)
		if Match(name) then
			local avgSale = it.sold > 0 and it.soldTotal / it.sold or nil
			local avgBuy = it.bought > 0 and it.boughtTotal / it.bought or nil
			local profit = avgSale and avgBuy and avgSale - avgBuy or nil
			local through = it.listed > 0 and it.sales / it.listed or nil
			tinsert(out, { key = key,
				raw = { name, it.sold, avgSale, it.bought, avgBuy, profit, through, it.soldTotal },
				cells = { ItemText(key), it.sold, avgSale and Money(avgSale) or "", it.bought, avgBuy and Money(avgBuy) or "",
					profit and Money(profit) or "", through and (floor(through * 100 + 0.5) .. "%") or "", Money(it.soldTotal) },
				sort = { name, it.sold, avgSale or -1, it.bought, avgBuy or -1, profit or -math.huge, through or -1, it.soldTotal } })
		end
	end
	return out
end

local function BuildItems(p)
	p.list = MakeList(p, "ShaggyAccountingItemsScroll", ITEM_COLS, 8, true)
	-- what all the items listed below earned together, over the Earned column
	p.total = Text(p, nil, "RIGHT")
	p.total:SetPoint("BOTTOMRIGHT", p.list.heads[8], "TOPRIGHT", 0, 4)
	p.foot = Text(p, "small", "RIGHT")
	p.foot:SetText("Sell-through: sold out of all listed. Click a column to sort.")
	p.export = Button(p, "Export CSV", 100, function()
		local out = { "Item,Sold,Average sale (gold),Bought,Average buy (gold),Profit each (gold),Sell-through %,Earned (gold)" }
		for _, d in ipairs(p.list.data) do
			local x = d.raw
			tinsert(out, tconcat({ CSV(x[1]), x[2], x[3] and Gold(x[3]) or "", x[4], x[5] and Gold(x[5]) or "",
				x[6] and Gold(x[6]) or "", x[7] and floor(x[7] * 100 + 0.5) or "", Gold(x[8]) }, ","))
		end
		Export("Export: items (" .. (#out - 1) .. " rows)", tconcat(out, "\n"))
	end)
	p.export:SetPoint("BOTTOMRIGHT", -4, 2)
	p.foot:SetPoint("RIGHT", p.export, "LEFT", -10, 0)
end

local function FillItems(p)
	local rows, sum = ItemRows(), 0
	for _, d in ipairs(rows) do sum = sum + (d.raw[8] or 0) end
	p.total:SetText("|cffffd100Total earned:|r " .. Money(sum))
	p.list:Set(rows)
end

-- gold over time: a line chart in the style of a stock app. Green when the range ended up, red when down; the big
-- number is the gold now (or where the mouse is), with the change since the start of the range under it.
local GROUPS = { "Days", "Weeks", "Months" }
local UP, DOWN = { 0, 0.78, 0.02 }, { 1, 0.31, 0 }
local STEP = 2   -- the line is drawn in slices this many pixels wide

-- the short ranges: the gold at each step of the last hour (every minute) or day (every 15 minutes), from the
-- by-the-minute record. A character without one in that time counts with the gold of its last recorded day.
local function TickSeries(step, count)
	local r = R()
	local nowMin = floor(time() / 60)
	local chars = {}
	for c, g in pairs(r.gold) do
		if type(g) == "table" and Want(c) then
			local base, baseDay
			for d, v in pairs(g) do if not baseDay or d > baseDay then baseDay, base = d, v end end
			local ticks = type(r.ticks[c]) == "table" and r.ticks[c] or {}
			-- is its first minute kept also the first there ever was? (no day before that one)
			local at = ticks[1] and tonumber(ticks[1]:match("^(%d+)"))
			local fresh = at ~= nil
			if at then for d in pairs(g) do if d < Today(at * 60) then fresh = false end end end
			chars[#chars + 1] = { name = c, ticks = ticks, i = 0, v = base, fresh = fresh }
		end
	end
	if #chars == 0 then return {} end
	local out = {}
	for k = count, 0, -1 do
		local m = nowMin - k * step
		local sum = 0
		for _, c in ipairs(chars) do
			-- walk on to the last record at or before this minute
			while c.ticks[c.i + 1] do
				local tm, tv = c.ticks[c.i + 1]:match("^(%d+);(%d+)$")
				if not tm or tonumber(tm) > m then break end
				c.i = c.i + 1
				c.v = tonumber(tv)
				c.have = true
			end
			local v = c.v or 0
			-- before its first record: what that record says (the gold did not change before it was written). Before the
			-- very first one of all: nothing, so what it had then counts as a gain
			if not c.have and c.fresh then v = 0
			elseif not c.have and c.ticks[1] then v = tonumber((c.ticks[1]:match(";(%d+)$"))) or v end
			if k == 0 and c.name == Me() then v = GetMoney() end
			sum = sum + v
		end
		local t = m * 60
		tinsert(out, { t = t, v = sum, label = step == 1 and date("%I:%M %p", t) or date("%b %d, %I:%M %p", t) })
	end
	return out
end

local function GoldSeries()
	local short = RANGES[view.range or 4][4]
	if short then return TickSeries(short, short == 1 and 60 or 96) end
	local r = R()
	local first
	for c, g in pairs(r.gold) do
		if type(g) == "table" and Want(c) then
			for d in pairs(g) do if not first or d < first then first = d end end
		end
	end
	if not first then return {} end
	local y, m, d = first:match("(%d+)-(%d+)-(%d+)")
	local t = time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
	local now = time()
	local days = RANGES[view.range or 4][2]
	local from = days and (now - days * DAY) or 0
	local last, out = {}, {}
	while t <= now + DAY / 2 do
		local day = Today(t)
		local sum, any = 0, false
		for c, g in pairs(r.gold) do
			if type(g) == "table" and Want(c) then
				if g[day] then last[c] = g[day] end
				if c == Me() and day == Today() then last[c] = GetMoney() end
				if last[c] then sum, any = sum + last[c], true end
			end
		end
		-- (the records start at 0: what you had when they began counts as a gain)
		if any and #out == 0 and day == first and t >= from - DAY / 2 then tinsert(out, { t = t - DAY, v = 0, label = "Before the first record" }) end
		if any and t >= from - DAY / 2 then tinsert(out, { t = t, v = sum, label = date("%b %d, %Y", t) }) end
		t = t + DAY
	end
	return out
end

-- gold with thousands marks, silver and copper, for the big number and the change: 12,345g 67s 89c (a part that is
-- nothing is left out). colour: the letters in the colours of the coins
local function BigMoney(c, colour)
	c = c or 0
	local neg = c < 0
	c = floor(abs(c) + 0.5)
	local gold, silver, copper = floor(c / 10000), floor(c / 100) % 100, c % 100
	local g = tostring(gold):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	local out = {}
	if gold > 0 or c == 0 then out[#out + 1] = g .. (colour and "|cffffd70ag|r" or "g") end
	if silver > 0 then out[#out + 1] = silver .. (colour and "|cffc7c7cfs|r" or "s") end
	if copper > 0 then out[#out + 1] = copper .. (colour and "|cffeda55fc|r" or "c") end
	return (neg and "-" or "") .. tconcat(out, " ")
end

local function ChangeText(from, to, label)
	local diff = to - from
	local pct = from > 0 and (diff / from * 100) or 0
	local col = diff >= 0 and "|cff00c805" or "|cffff5000"
	-- (from nothing there is no percentage)
	if from <= 0 then return string.format("%s%s%s|r  |cff999999%s|r", col, diff >= 0 and "+" or "-", BigMoney(math.abs(diff)), label) end
	return string.format("%s%s%s (%s%.2f%%)|r  |cff999999%s|r", col, diff >= 0 and "+" or "-", BigMoney(math.abs(diff)),
		diff >= 0 and "+" or "-", math.abs(pct), label)
end

local function BuildGold(p)
	local box = CreateFrame("Frame", nil, p)
	box:SetPoint("TOPLEFT", 0, -26)
	box:SetPoint("BOTTOMRIGHT", 0, 26)
	Backdrop(box)
	p.box = box
	p.big = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	p.big.skinSize = 30
	p.big:SetPoint("TOPLEFT", 16, -14)
	p.change = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	p.change:SetPoint("TOPLEFT", p.big, "BOTTOMLEFT", 0, -6)
	-- the highest of the range
	p.span = Text(box, "small", "RIGHT")
	p.span:SetPoint("TOPRIGHT", -16, -20)
	p.empty = Text(box, nil, "CENTER")
	p.empty:SetPoint("CENTER")

	-- the chart area, under the numbers
	local plot = CreateFrame("Frame", nil, box)
	plot:SetPoint("TOPLEFT", 16, -86)
	plot:SetPoint("BOTTOMRIGHT", -16, 14)
	plot:EnableMouse(true)
	p.plot = plot
	p.slices, p.dots = {}, {}
	p.base = plot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	-- the starting value: a dotted line across
	for i = 1, 120 do
		local d = plot:CreateTexture(nil, "BACKGROUND")
		d:SetTexture(0.6, 0.6, 0.6, 0.5)
		d:SetSize(2, 1)
		p.dots[i] = d
	end
	-- where the mouse is: a thin line down, a dot on the chart and the date above it
	p.cursor = plot:CreateTexture(nil, "OVERLAY")
	p.cursor:SetTexture(0.7, 0.7, 0.7, 0.6)
	p.cursor:SetWidth(1)
	p.cursor:Hide()
	p.dot = plot:CreateTexture(nil, "OVERLAY")
	p.dot:SetTexture([[Interface\Buttons\WHITE8X8]])
	p.dot:SetSize(7, 7)
	p.dot:Hide()
	p.when = plot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	p.when:Hide()

	plot:SetScript("OnUpdate", function(self)
		local pts = p.points
		if not (pts and #pts > 0 and MouseIsOver(self)) then
			if p.hovering then
				p.hovering = nil
				p.cursor:Hide() p.dot:Hide() p.when:Hide()
				p.ShowValue()
			end
			return
		end
		local x = GetCursorPosition() / self:GetEffectiveScale() - self:GetLeft()
		local i = max(1, min(#pts, floor(x / max(1, p.dx) + 1.5)))
		if p.hovering == i then return end
		p.hovering = i
		local pt = pts[i]
		p.cursor:ClearAllPoints()
		p.cursor:SetPoint("TOP", self, "TOPLEFT", pt.x, 0)
		p.cursor:SetPoint("BOTTOM", self, "BOTTOMLEFT", pt.x, 0)
		p.cursor:Show()
		p.dot:ClearAllPoints()
		p.dot:SetPoint("CENTER", self, "BOTTOMLEFT", pt.x, pt.y)
		p.dot:Show()
		p.when:SetText(pt.e.label)
		p.when:ClearAllPoints()
		local half = (p.when:GetStringWidth() or 0) / 2
		p.when:SetPoint("BOTTOM", self, "TOPLEFT", max(half, min(self:GetWidth() - half, pt.x)), 4)
		p.when:Show()
		p.ShowValue(pt.e)
	end)

	p.note = Text(p, "small", "RIGHT")
	p.note:SetPoint("BOTTOMRIGHT", -8, 8)
	p.note:SetText("Gold of the characters chosen above, at the end of each day.")
end

local function FillGold(p)
	local series = GoldSeries()
	local n = #series
	local plot = p.plot
	local w, h = plot:GetWidth(), plot:GetHeight()
	if not w or w <= 0 then w, h = 896, 260 end
	for _, t in ipairs(p.slices) do t:Hide() end
	for _, d in ipairs(p.dots) do d:Hide() end
	p.points = {}
	p.cursor:Hide() p.dot:Hide() p.when:Hide()
	p.hovering = nil
	local label = RANGES[view.range or 4][3]
	local short = RANGES[view.range or 4][4]
	p.note:SetText("Gold of the characters chosen above, " .. (short == 1 and "minute by minute." or short and "every 15 minutes."
		or "at the end of each day."))
	if n == 0 then
		p.empty:SetText("No gold recorded yet for this choice.")
		p.big:SetText("") p.change:SetText("") p.span:SetText("") p.base:SetText("")
		p.ShowValue = function() end
		return
	end
	p.empty:SetText("")
	local lo, hi = series[1].v, series[1].v
	for _, e in ipairs(series) do lo, hi = min(lo, e.v), max(hi, e.v) end
	p.span:SetText("Highest " .. BigMoney(hi))
	if hi == lo then lo, hi = lo - 1, hi + 1 end
	local pad = (hi - lo) * 0.08
	lo, hi = lo - pad, hi + pad
	local first, lastV = series[1].v, series[n].v
	local col = lastV >= first and UP or DOWN
	local function Y(v) return (v - lo) / (hi - lo) * h end

	-- the points, spread over the width
	p.dx = n > 1 and w / (n - 1) or w
	for i, e in ipairs(series) do
		p.points[i] = { x = n > 1 and (i - 1) * p.dx or w / 2, y = Y(e.v), e = e }
	end

	-- the line: thin vertical slices, each reaching from the line's height at its left edge to its right edge
	local function At(x)
		if n == 1 then return p.points[1].y end
		local f = x / p.dx
		local i = min(n - 1, floor(f) + 1)
		local a, b = p.points[i], p.points[i + 1]
		return a.y + (b.y - a.y) * (x - a.x) / max(1, b.x - a.x)
	end
	local k = 0
	local x = 0
	while x < w do
		local y1, y2 = At(x), At(min(w, x + STEP))
		k = k + 1
		local t = p.slices[k]
		if not t then
			t = plot:CreateTexture(nil, "ARTWORK")
			t:SetTexture([[Interface\Buttons\WHITE8X8]])
			p.slices[k] = t
		end
		t:SetVertexColor(col[1], col[2], col[3], 1)
		t:ClearAllPoints()
		t:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", x, min(y1, y2) - 1)
		t:SetWidth(STEP)
		t:SetHeight(math.abs(y2 - y1) + 2)
		t:Show()
		x = x + STEP
	end
	p.dot:SetVertexColor(col[1], col[2], col[3], 1)

	-- the starting value, dotted
	local by = Y(first)
	local gap = w / #p.dots
	for i, d in ipairs(p.dots) do
		d:ClearAllPoints()
		d:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", (i - 1) * gap, by)
		d:Show()
	end

	p.base:SetText("Started at " .. BigMoney(first))
	p.base:ClearAllPoints()
	-- (on the side of the dotted line that the chart leaves free at the start)
	local early = p.points[min(n, 2)].y
	if early > by then p.base:SetPoint("TOPLEFT", plot, "BOTTOMLEFT", 2, by - 4) else p.base:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 2, by + 4) end

	p.ShowValue = function(e)
		local v = e and e.v or lastV
		p.big:SetText(BigMoney(v, true))
		p.change:SetText(ChangeText(first, v, e and e.label or label))
	end
	p.ShowValue()
end

local PAGES = {
	{ "summary", "Summary", BuildSummary, FillSummary },
	{ "ledger", "Ledger", BuildLedger, FillLedger },
	{ "items", "Items", BuildItems, FillItems },
	{ "gold", "Gold", BuildGold, FillGold },
}

local function Build()
	frame = CreateFrame("Frame", "ShaggyAccountingFrame", UIParent)
	frame:SetSize(960, 520)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	frame:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background-Dark]], edgeFile = [[Interface\DialogFrame\UI-DialogBox-Border]],
		tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
	frame:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetScript("OnShow", function() Refresh() end)
	tinsert(UISpecialFrames, "ShaggyAccountingFrame")

	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyAccounting")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	-- page tabs
	frame.tabs = {}
	local prev
	for i, pg in ipairs(PAGES) do
		local b = Button(frame, pg[2], 80, function()
			view.page = pg[1]
			Refresh()
		end)
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("TOPLEFT", 16, -40) end
		b.id = pg[1]
		frame.tabs[i] = b
		prev = b
	end

	-- the time range: along the bottom, the same on every page
	frame.ranges = {}
	local before
	for i, rg in ipairs(RANGES) do
		local b = Button(frame, rg[1], 46, function()
			view.range = i
			Refresh()
		end)
		if before then b:SetPoint("LEFT", before, "RIGHT", 4, 0) else b:SetPoint("BOTTOMLEFT", 18, 14) end
		frame.ranges[i] = b
		before = b
	end

	-- the characters
	frame.char = Dropdown(frame, 130, function()
		local out = { { "All characters" } }          -- (no value: all of them)
		for _, c in ipairs(Chars()) do out[#out + 1] = { c, c } end
		return out
	end, function(c) if not c then return view.chars == nil end return view.chars ~= nil and view.chars[c] == true end,
		function(c) PickChar(c) Refresh() end)
	frame.char:SetPoint("TOPRIGHT", -40, -10)

	-- page content
	for _, pg in ipairs(PAGES) do
		local p = CreateFrame("Frame", nil, frame)
		p:SetPoint("TOPLEFT", 14, -68)
		p:SetPoint("BOTTOMRIGHT", -14, 12)
		pg[3](p)
		p:Hide()
		pages[pg[1]] = p
	end

	-- page-specific controls along the top of the content
	local search = CreateFrame("EditBox", "ShaggyAccountingSearch", frame, "InputBoxTemplate")
	search:SetSize(150, 20)
	search:SetAutoFocus(false)
	search:SetPoint("LEFT", frame.tabs[#frame.tabs], "RIGHT", 16, 0)
	search:SetScript("OnTextChanged", function(self)
		view.search = self:GetText() or ""
		Refresh()
	end)
	search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	local hint = Text(search, "small")
	hint:SetPoint("LEFT", 6, 0)
	hint:SetTextColor(0.5, 0.5, 0.5)
	hint:SetText("Search items")
	search:SetScript("OnEditFocusGained", function() hint:Hide() end)
	search:SetScript("OnEditFocusLost", function(self) if (self:GetText() or "") == "" then hint:Show() end end)
	frame.search = search

	frame.ledger = Button(frame, "", 90, function()
		local idx = 1
		for i, l in ipairs(LEDGERS) do if l[1] == view.ledger then idx = i end end
		view.ledger = LEDGERS[idx % #LEDGERS + 1][1]
		Refresh()
	end)
	frame.ledger:SetPoint("LEFT", search, "RIGHT", 6, 0)

	frame.group = Button(frame, "", 80, function()
		view.group = view.group % #GROUPS + 1
		Refresh()
	end)
	frame.group:SetPoint("LEFT", frame.tabs[#frame.tabs], "RIGHT", 16, 0)
end

Refresh = function()
	if not frame or not frame:IsShown() then return end
	for _, b in ipairs(frame.tabs) do
		if b.id == view.page then b:LockHighlight() else b:UnlockHighlight() end
	end
	for i, b in ipairs(frame.ranges) do if i == view.range then b:LockHighlight() else b:UnlockHighlight() end end
	frame.char:SetText(CharsText())
	local listPage = view.page == "ledger" or view.page == "items"
	if listPage then frame.search:Show() else frame.search:Hide() end
	if view.page == "ledger" then frame.ledger:Show() else frame.ledger:Hide() end
	for _, l in ipairs(LEDGERS) do if l[1] == view.ledger then frame.ledger:SetText(l[2]) end end
	frame.group:Hide()
	for _, pg in ipairs(PAGES) do
		local p = pages[pg[1]]
		if pg[1] == view.page then
			p:Show()
			pg[4](p)
		else
			p:Hide()
		end
	end
end

local shownVersion = -1
function ShaggyAccounting_Toggle()
	if not frame then
		Build()
		-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
		if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(frame) end
		-- a new window starts shown: hidden here, so the first click opens it instead of closing it
		frame:Hide()
	end
	if frame:IsShown() then
		frame:Hide()
	else
		SA.ImportTSM()
		frame:Show()
	end
end

-- keep an open window current (at most twice a second)
local tick = CreateFrame("Frame")
local elapsed = 0
tick:SetScript("OnUpdate", function(_, e)
	elapsed = elapsed + e
	if elapsed < 0.5 then return end
	elapsed = 0
	if frame and frame:IsShown() and (shownVersion ~= version or view.page == "summary") then
		shownVersion = version
		Refresh()
	end
end)

-- ------------------------------------------------------------------------------------------------
-- events and hooks
-- ------------------------------------------------------------------------------------------------
local OPEN = {
	MERCHANT_SHOW = "merchant", MAIL_SHOW = "mail", AUCTION_HOUSE_SHOW = "auction", LOOT_OPENED = "loot",
	QUEST_COMPLETE = "quest", TAXIMAP_OPENED = "taxi", TRAINER_SHOW = "trainer", TRADE_SHOW = "trade",
	GUILDBANKFRAME_OPENED = "guildbank", BARBER_SHOP_OPEN = "barber",
}
local CLOSE = {
	MERCHANT_CLOSED = { "merchant", 1 }, MAIL_CLOSED = { "mail", 1.5 }, AUCTION_HOUSE_CLOSED = { "auction", 1 },
	LOOT_CLOSED = { "loot", 1 }, QUEST_FINISHED = { "quest", 2 }, TAXIMAP_CLOSED = { "taxi", 2 },
	TRAINER_CLOSED = { "trainer", 1 }, TRADE_CLOSED = { "trade", 3 }, GUILDBANKFRAME_CLOSED = { "guildbank", 1 },
	BARBER_SHOP_CLOSE = { "barber", 1 },
}

local started = false
local function Start()
	if started then return end
	started = true
	R()
	RepairGold(R())
	-- the by-the-minute record of what came in and went out: begun with what today had so far; older than two days goes
	do
		local r = R()
		if not r.recentFrom then
			r.recentFrom = time()
			local d = date("*t")
			local minute = floor(time({ year = d.year, month = d.month, day = d.day, hour = 0 }) / 60) + 1
			for k, v in pairs(type(r.flow[Today()]) == "table" and r.flow[Today()] or {}) do r.recent[#r.recent + 1] = minute .. ";" .. k .. ";" .. floor(v + 0.5) end
		end
		local cut, keep = floor(time() / 60) - 2 * 24 * 60, {}
		for _, line in ipairs(r.recent) do if (tonumber(line:match("^(%d+)")) or 0) >= cut then keep[#keep + 1] = line end end
		r.recent = keep
	end
	lastMoney = GetMoney()
	session.money, session.start = GetMoney(), time()
	LogGold()
	PrunePosts()
	local n = SA.ImportTSM()
	if n > 0 then Print("brought in " .. n .. " records from TradeSkillMaster Accounting (once). /sacc opens the window.") end

	-- read a mail just before the game takes from it (Postal and the mailbox both go through these)
	local origMoney, origItem, origAuto = TakeInboxMoney, TakeInboxItem, AutoLootMailItem
	if origMoney then TakeInboxMoney = function(i, ...) pcall(BeforeTake, i, "money") return origMoney(i, ...) end end
	if origItem then TakeInboxItem = function(i, ...) pcall(BeforeTake, i, "item") return origItem(i, ...) end end
	if origAuto then AutoLootMailItem = function(i, ...) pcall(BeforeTake, i, "all") return origAuto(i, ...) end end

	if RepairAllItems then hooksecurefunc("RepairAllItems", function(guild) if not guild then repairAt = GetTime() end end) end
	if RepairItem then hooksecurefunc("RepairItem", function() repairAt = GetTime() end) end
	if PlaceAuctionBid then hooksecurefunc("PlaceAuctionBid", function() bidAt = GetTime() end) end
	if UseContainerItem then hooksecurefunc("UseContainerItem", function(bag, slot) pcall(OnUseItem, bag, slot) end) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_MONEY")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:RegisterEvent("AUCTION_OWNED_LIST_UPDATE")
for e in pairs(OPEN) do ev:RegisterEvent(e) end
for e in pairs(CLOSE) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		Start()
	elseif not started then
		return
	elseif event == "PLAYER_MONEY" then
		OnMoney()
	elseif event == "PLAYER_LOGOUT" then
		local now = GetMoney()
		if (now or 0) == 0 then now = lastMoney end
		LogGold(now)
	elseif event == "AUCTION_OWNED_LIST_UPDATE" then
		pcall(ReadOwned)
	elseif OPEN[event] then
		if event == "MAIL_SHOW" then wipe(mailQueue) end
		Open(OPEN[event])
	elseif CLOSE[event] then
		Close(CLOSE[event][1], CLOSE[event][2])
	end
end)
if IsLoggedIn and IsLoggedIn() then Start() end

SLASH_SHAGGYACCOUNTING1 = "/sacc"
SLASH_SHAGGYACCOUNTING2 = "/shaggyaccounting"
SlashCmdList.SHAGGYACCOUNTING = function() ShaggyAccounting_Toggle() end

