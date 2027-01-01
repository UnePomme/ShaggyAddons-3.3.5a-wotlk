-- ShaggyAuctions (standalone): when the ShaggyAIO pack is loaded with its own ShaggyAuctions module switched on, this copy
-- stays off (switch that module off in Shaggy_Hub to use this one)
if Shaggy_ModuleIsOn and Shaggy_ModuleIsOn("ShaggyAuctions") then return end
--[[
	ShaggyAuctions 1.14: scan, buy, sell and cancel at the auction house (new code by Shaggy).

	A tab on the auction house ("ShaggyAuctions", next to Browse, Bids and Auctions) with four pages:
	  Search    search by name (with a "max % of market" filter), Vendor deals and Disenchant deals (from your last
	            full scan), and Sniper (watches the newest auctions). Select a line and click Buy.
	  Sell      what you can sell from your bags, with a suggested price: the lowest other seller minus your
	            undercut, never below "% of market" you set. Price, undercut, stack size, stacks and duration are
	            remembered per item. Post posts the selected item; Post all goes down the list, one item per click.
	  Auctions  your auctions with the lowest other price and whether you are undercut; Cancel undercut cancels
	            them one per click (auctions with a bid are left alone).
	  Scan      a full scan (the game allows one every 15 minutes) that updates market values for ShaggyPrices,
	            ShaggyTooltips and ShaggyDisenchant.
	The game only lets buying, posting and cancelling happen from a click, so those are one click each.

	Quick post (next to Buy) opens a small post box for the item you searched for (or the selected line), priced just
	under the selected auction, or under the lowest one with none selected: buyout,
	price per item, stacks, stack size, duration, filled in from the Sell page's price and settings. Clear empties the
	search box and the results.
	On the Sell page, shift-click a line to ignore that item (Post all skips it; Quick post still sells it); shift-click again to undo.
	Search with the name box empty and no filters lists every auction (one full read when the game allows it).
	"%" is a wildcard in the item name and seller name boxes: "%hagg%" finds Shaggy.
	Shift-click an item (in your bags, a chat link, anywhere) to search for it on the Search page, or to pick it on
	the Sell page. While the auction house is open, shift-click never opens the split-stack box.
	Options (next to Scan) opens a panel to the side with the settings and search filters (category, subcategory with
	the slot it is worn in, required level, rarity, seller name, usable only, exact name). The filters are used only by the Search button in
	that panel; the Search button on the Search page always searches without them.
	The auction house opens on this tab (can be switched off in Options); /sah or /shaggyauctions switches to it.
	Skins (ShaggyOverlay) can restyle it through ShaggyAuctions.SetSkin.
	Settings live in ShaggyAuctionsDB.auctions.
	ChromieCraft charges a tenth of the game's auction deposit; the game's Auctions tab shows the real figure
	(Options: "ChromieCraft: show the real deposit").
]]
if ShaggyAuctions then return end
ShaggyAuctions = { VERSION = "1.14" }
local SA = ShaggyAuctions

local floor, max, min = math.floor, math.max, math.min
local tinsert, tremove, tsort, tconcat = table.insert, table.remove, table.sort, table.concat
local PER_PAGE = 50

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffShaggyAuctions|r: " .. msg) end

-- set up once per saved table: DB() is called very often (every line of the Sell page, every price), and
-- the checks and defaults below only need to run when the saved table is new
local DEFAULTS = { undercut = 1, duration = 3, floor = 0, noComp = 150, bid = 90, autoOpen = true, deProfit = 100, vendorProfit = 30, openBags = true,
	openFilters = false, showBuyout = false, profitPct = true, depositPct = 10 }
local dbRoot, dbReady
local function DB()
	local root = ShaggyAuctionsDB
	if dbReady and root == dbRoot and root.auctions == dbReady then return dbReady end
	ShaggyAuctionsDB = ShaggyAuctionsDB or {}
	local db = ShaggyAuctionsDB.auctions
	if type(db) ~= "table" then
		db = {}
		ShaggyAuctionsDB.auctions = db
	end
	db.items = type(db.items) == "table" and db.items or {}
	db.ignore = type(db.ignore) == "table" and db.ignore or {}
	db.filters = type(db.filters) == "table" and db.filters or {}
	-- items looked at but never set up left empty entries behind (older versions): drop them
	for k, v in pairs(db.items) do if type(v) ~= "table" or not next(v) then db.items[k] = nil end end
	-- the first defaults were 80 for both; move settings still at those to the new ones (once)
	if (db.defaultsVer or 1) < 2 then
		if db.floor == 80 then db.floor = 0 end
		db.defaultsVer = 2
	end
	-- posts default to 48 hours: move the old 24-hour default over (once)
	if db.defaultsVer < 3 then
		if db.duration == 2 then db.duration = 3 end
		db.defaultsVer = 3
	end
	for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
	dbRoot, dbReady = ShaggyAuctionsDB, db
	return db
end

local function Money(c)
	if not c then return "" end
	c = floor(c + 0.5)
	if ShaggyPrices and ShaggyPrices.Money then return ShaggyPrices.Money(c) end
	return tostring(c)
end

-- "12g 34s 5c", "12.5" (gold), "34s", "5c" -> copper
local function ParseMoney(text)
	text = (text or ""):lower():gsub(",", ".")
	if text:match("^%s*$") then return nil end
	local total, any = 0, false
	for n, u in text:gmatch("([%d%.]+)%s*([gsc]?)") do
		local v = tonumber(n)
		if v then
			any = true
			if u == "s" then total = total + v * 100
			elseif u == "c" then total = total + v
			else total = total + v * 10000 end
		end
	end
	return any and floor(total + 0.5) or nil
end

-- plain text for edit boxes
local function MoneyText(c)
	if not c then return "" end
	c = floor(c + 0.5)
	local g, s, cc = floor(c / 10000), floor(c / 100) % 100, c % 100
	local out = {}
	if g > 0 then tinsert(out, g .. "g") end
	if s > 0 then tinsert(out, s .. "s") end
	if cc > 0 or #out == 0 then tinsert(out, cc .. "c") end
	return tconcat(out, " ")
end

local function ItemID(link) return link and tonumber(link:match("item:(%d+)")) end

local function KeyOf(link)
	if not link then return nil end
	local id, suffix = link:match("item:(%-?%d+):%-?%d+:%-?%d+:%-?%d+:%-?%d+:%-?%d+:(%-?%d+)")
	if not id then return link:match("item:(%-?%d+)") end
	if suffix ~= "0" then return id .. ":" .. suffix end
	return id
end

-- market values read once per item until prices change (a new search or scan clears it); ShaggyPrices keeps
-- them as text, so reading one costs a little
local marketCache = {}
local function Market(id)
	if not ShaggyPrices or not id then return nil end
	local c = marketCache[id]
	if c == nil then
		local m, b = ShaggyPrices.Get(id)
		c = m or b or false
		marketCache[id] = c
	end
	return c or nil
end

-- run fn once after a delay; one reused frame per key (no new frame each time)
local timers = {}
local function TimerUpdate(self, e)
	local fn = self.fn
	if not fn then self:Hide() return end
	self.left = self.left - e
	if self.left > 0 then return end
	self.fn = nil
	self:Hide()
	fn()
end
local function After(key, delay, fn)
	local t = timers[key]
	if not t then
		t = CreateFrame("Frame")
		t:SetScript("OnUpdate", TimerUpdate)
		timers[key] = t
	end
	t.left, t.fn = delay, fn
	t:Show()
end

local function Me() return UnitName("player") end
local function AHOpen() return AuctionFrame and AuctionFrame:IsShown() end

-- ------------------------------------------------------------------------------------------------
-- query engine: one query at a time, as fast as the game allows
-- job = { name = "Void Crystal" or "", page = 0, exact = true, all = false, onPage = function(rows, page, total) ... end }
-- onPage returns true to ask for the next page. rows = { { index, name, link, count, minBid, buyout, bid, owner, unit } }
-- ------------------------------------------------------------------------------------------------
local Q = { queue = {}, job = nil, state = "idle" }
SA.Q = Q

-- Sellers seen this session, by what the auction looks like (item, size, price). The game sends a seller's name some
-- time after the auction itself, and only while that page is still loaded: a name that came once is kept here, so an
-- auction met again (another search, another page of the same search) has its seller at once.
local sellerOf = {}
local function SellerKey(name, count, buyout) return name .. "\001" .. (count or 1) .. "\001" .. (buyout or 0) end
local function SellerSeen(name, count, buyout, owner)
	if owner and name then sellerOf[SellerKey(name, count, buyout)] = owner end
end

local function ReadList()
	local rows, missing = {}, 0
	local n, total = GetNumAuctionItems("list")
	for i = 1, n do
		local name, _, count, _, _, level, minBid, _, buyout, bid, _, owner = GetAuctionItemInfo("list", i)
		local link = GetAuctionItemLink("list", i)
		if not name or not link then missing = missing + 1 end
		if name then
			count = count or 1
			if owner then SellerSeen(name, count, buyout, owner) else owner = sellerOf[SellerKey(name, count, buyout)] end
			tinsert(rows, { index = i, name = name, link = link, count = count, minBid = minBid or 0, buyout = buyout or 0,
				bid = bid or 0, owner = owner, unit = (buyout or 0) > 0 and buyout / count or nil, level = level })
		end
	end
	local noOwner = 0
	for _, r in ipairs(rows) do if not r.owner then noOwner = noOwner + 1 end end
	return rows, total or n, missing, noOwner
end

function Q.Add(job, front)
	if front then tinsert(Q.queue, 1, job) else tinsert(Q.queue, job) end
	if Q.frame then Q.frame:Show() end
end

function Q.Clear()
	local lost = Q.job and Q.job.scan
	for _, job in ipairs(Q.queue) do lost = lost or job.scan end
	wipe(Q.queue)
	Q.job, Q.state = nil, "idle"
	-- (a scan was in there: it will not come to an end any more)
	if lost and SA.ScanLost then SA.ScanLost(AHOpen() and "something else was searched for" or "the auction house closed") end
end

function Q.Busy() return Q.job ~= nil or #Q.queue > 0 end

-- true when all that is going on is looking up sellers' names (that can be dropped: a buy comes first)
function Q.OnlyOwners()
	if Q.job and not Q.job.owners then return false end
	for _, job in ipairs(Q.queue) do if not job.owners then return false end end
	return Q.job ~= nil or #Q.queue > 0
end

-- The game's own Browse page draws itself anew each time a seller's name comes in, also while it is not seen. In a full
-- scan those are thousands, so it does not hear of them then: until it is opened, or something else is searched for.
local hushed
local function Hush(on)
	local browse = rawget(_G, "AuctionFrameBrowse")
	if not browse or (on and true or false) == (hushed or false) or on and browse:IsVisible() then return end
	hushed = on and true or false
	if on then browse:UnregisterEvent("AUCTION_ITEM_LIST_UPDATE") else browse:RegisterEvent("AUCTION_ITEM_LIST_UPDATE") end
	if on and not SA.browseHooked then
		SA.browseHooked = true
		browse:HookScript("OnShow", function() if hushed then Hush(false) if AuctionFrameBrowse_Update then AuctionFrameBrowse_Update() end end end)
	end
end
SA.Hush = Hush

local function Send()
	local job = Q.job
	local can, canAll = CanSendAuctionQuery()
	if job.all then
		if not canAll then return false end
	elseif not can then
		return false
	end
	Q.state, Q.sentAt, Q.tries = "waiting", GetTime(), 0
	Q.gen = (Q.gen or 0) + 1
	Hush(job.all)
	local f = job.f or {}
	QueryAuctionItems(job.name or "", f.minLevel, f.maxLevel, f.slot or 0, f.class or 0, f.subclass or 0, job.page or 0,
		f.usable and 1 or 0, f.quality or 0, job.all and true or false)
	return true
end

local qframe = CreateFrame("Frame")
Q.frame = qframe
qframe:SetScript("OnUpdate", function(self)
	if not AHOpen() then
		if Q.job or #Q.queue > 0 then Q.Clear() end
		self:Hide() -- nothing to do: no work each frame until the next query
		return
	end
	if not Q.job and #Q.queue == 0 then self:Hide() return end
	if not Q.job and #Q.queue > 0 then
		Q.job = tremove(Q.queue, 1)
		Q.job.page = Q.job.page or 0
		Q.state = "send"
	end
	local job = Q.job
	if not job then return end
	if Q.state == "send" then
		Send()
	elseif Q.state == "waiting" and job.all and GetTime() - Q.sentAt > 120 then
		-- (it cannot be asked again: the game allows one every 15 minutes)
		Q.job, Q.state = nil, "idle"
		SA.ScanLost("the server sent nothing for two minutes")
	elseif Q.state == "waiting" and not job.all and GetTime() - Q.sentAt > 10 then
		Q.state = "send" -- no answer: ask again
	elseif Q.state == "read" and GetTime() >= Q.readAt then
		if job.all then
			Q.state, Q.job = "idle", nil
			if job.onAll then job.onAll() end
			return
		end
		local rows, total, missing, noOwner = ReadList()
		-- seller names come from the server a moment after the list; wait a little for them
		-- (any still missing are filled in later, see FillOwners)
		-- (a look made only for the sellers waits longer on each page: ownerTries)
		if (missing > 0 or (noOwner > 0 and not job.fast)) and Q.tries < (job.ownerTries or 3) then
			Q.tries = Q.tries + 1
			Q.readAt = GetTime() + 0.4
			return
		end
		Q.state = "idle"
		if job.exact then
			local keep = {}
			for _, r in ipairs(rows) do if r.name == job.name then tinsert(keep, r) end end
			rows = keep
		end
		local more = job.onPage and job.onPage(rows, job.page, total)
		local last = floor(max((total or 0) - 1, 0) / PER_PAGE)
		if more and job.page < last and job.page < (job.maxPages or 20) - 1 then
			job.page = job.page + 1
			Q.state = "send"
		else
			Q.job = nil
			if job.done then job.done() end
		end
	end
end)

local function OnListUpdate()
	if Q.job and Q.state == "waiting" then
		if Q.job.all then
			-- (a page of an earlier search, told of again as its sellers' names come in: not the answer)
			local n, total = GetNumAuctionItems("list")
			if (n or 0) <= PER_PAGE and (total or 0) > (n or 0) then return end
		end
		Q.state = "read"
		Q.gotAt = GetTime()
		Q.readAt = GetTime() + (Q.job.all and 0.3 or 0.15)
	end
end

-- ------------------------------------------------------------------------------------------------
-- market value from a set of auctions: the cheapest 30% (by quantity), without the ones far above the rest
-- ------------------------------------------------------------------------------------------------
local function MarketOf(list)
	tsort(list, function(a, b) return a[1] < b[1] end)
	local qty = 0
	for _, e in ipairs(list) do qty = qty + e[2] end
	if qty == 0 then return nil end
	local want, take, sub = max(1, qty * 0.3), 0, {}
	for _, e in ipairs(list) do
		tinsert(sub, e)
		take = take + e[2]
		if take >= want then break end
	end
	local mid = sub[floor((#sub + 1) / 2)][1]
	local sum, n = 0, 0
	for _, e in ipairs(sub) do
		if e[1] <= mid * 1.5 then sum, n = sum + e[1] * e[2], n + e[2] end
	end
	return n > 0 and floor(sum / n + 0.5) or mid, list[1][1], qty
end
SA.MarketOf = MarketOf

-- ------------------------------------------------------------------------------------------------
-- full scan
-- ------------------------------------------------------------------------------------------------
local scan = { running = false, done = 0, total = 0, paged = false }
-- this session: [item key] = { unit, name, link }. The key keeps the random suffix ("of the Owl"): those are
-- listed under their full name, and each suffix has its own cheapest price
local scanMin = {}
function SA.Scanning() return scan.running and not scan.paged end
function SA.ScanLost(why)
	if not scan.running then return end
	local paged = scan.paged
	scan.running, scan.paged = false, false
	Print((paged and "normal scan" or "full scan") .. " stopped: " .. why .. ". Nothing was saved.")
	if SA.Refresh then SA.Refresh() end
end
local lowest = {}  -- recent price checks: [name] = { others = unit or false, mine = unit, at = time }

-- Every deal a scan comes across is kept (DB().found), for disenchanting and for the vendor: the deals searches start
-- from all of them, also after a reload. One: { link, name, count, buyout, seller, place in the list }.
local scanFound, worthOf, foundGen = nil, {}, nil
-- what one of a thing brings: disenchanted, or at a vendor (nil: nothing)
local function Worth(kind, link)
	if kind == "vendor" then
		local sell = select(11, GetItemInfo(link))
		return sell and sell > 0 and sell or nil
	end
	local id = ItemID(link)
	if id and ShaggyNoDisenchant and ShaggyNoDisenchant[id] then return nil end
	local de = ShaggyPrices.DisenchantValue and ShaggyPrices.DisenchantValue(link)
	return de or nil
end
-- is it a deal at this price? It has to bring the least profit asked for (Options, one for each kind), in % of the price
local function LeastProfit(kind) return max(0, tonumber(DB()[kind == "vendor" and "vendorProfit" or "deProfit"]) or 30) end
local function IsDeal(kind, worth, unit)
	if not worth or unit >= worth then return false end
	return worth >= unit * (1 + LeastProfit(kind) / 100)
end
local function NoteDeal(k, name, link, count, buyout, owner)
	if not scanFound or not (name and link and buyout and buyout > 0) then return end
	local w = worthOf[link]
	if not w then
		w = { disenchant = Worth("disenchant", link) or 0, vendor = Worth("vendor", link) or 0 }
		if GetItemInfo(link) then worthOf[link] = w end
	end
	count = (count or 0) > 0 and count or 1
	local unit = buyout / count
	for kind, list in pairs(scanFound) do
		if unit < w[kind] then list[#list + 1] = { link, name, count, buyout, owner, k } end
	end
end
local function KeepFound(whole)
	if not scanFound then return end
	-- (the auction house was closed in the middle of it: what the last scan had is better than half of this one)
	if not AHOpen() then scanFound = nil return end
	scanFound.at = time()
	DB().found = scanFound
	foundGen = whole and scan.gen == Q.gen and Q.gen or nil          -- (the whole auction house is the loaded list for as long as this holds)
	scanFound = nil
end

local function FinishScan(byID)
	wipe(marketCache) wipe(SA.sureWorth or {})
	KeepFound(not scan.paged)
	local now = time()
	local n = 0
	for id, list in pairs(byID) do
		local market, minBuy, qty = MarketOf(list)
		if market then
			-- (only with your own faction's older price: one borrowed from the other faction is not mixed in)
			local old, _, _, last, from = ShaggyPrices.Get(id)
			if old and last and not from and now - last < 14 * 86400 and last < now - 600 then
				market = floor(old * 0.4 + market * 0.6 + 0.5)
			end
			ShaggyPrices.Set(id, market, floor(minBuy + 0.5), qty, now)
			n = n + 1
		end
	end
	DB().lastScan = now
	-- deal leads: items whose cheapest other seller was under the vendor or disenchant price. Saved (a short list),
	-- so the deals searches still work after a reload without a new full scan (the game allows one every 15 minutes).
	local leads = {}
	for id, s in pairs(scanMin) do
		local sell = s.link and select(11, GetItemInfo(s.link))
		local de = s.link and ShaggyPrices.DisenchantValue and ShaggyPrices.DisenchantValue(s.link)
		if (sell and sell > s.unit) or (de and de > s.unit) then leads[id] = { floor(s.unit + 0.5), s.name } end
	end
	DB().dealLeads, DB().dealLeadsAt = leads, now
	scan.running = false
	-- (where the time went: the server's part, and ours)
	local took = not scan.paged and scan.askedAt and scan.gotAt and scan.readFrom and (" " .. scan.total .. " auctions: %.1f s for the server to send them, %.1f s to read them."):format(scan.gotAt - scan.askedAt, GetTime() - scan.readFrom) or ""
	Print((scan.paged and "normal scan" or "full scan") .. " done: " .. n .. " items priced." .. took)
	scan.paged = false
	if SA.Refresh then SA.Refresh() end
end

-- full scan; onRow(k, name, link, count, buyout, owner) is also called for every auction (the seller search uses it)
function SA.FullScan(onRow, onDone)
	if scan.running then return false end
	local _, canAll = CanSendAuctionQuery()
	if not canAll then
		Print("the game allows a full scan once every 15 minutes; try again later.")
		return false
	end
	scan.running, scan.paged, scan.done, scan.total = true, false, 0, 0
	scan.began, scan.reading = GetTime(), false
	wipe(scanMin)
	scanFound = { disenchant = {}, vendor = {} }
	wipe(worthOf)
	Q.Clear()
	Q.Add({ all = true, scan = true, name = "", onAll = function()
		local n = GetNumAuctionItems("list")
		scan.total, scan.reading, scan.gen = n, true, Q.gen
		scan.askedAt, scan.gotAt, scan.readFrom = Q.sentAt, Q.gotAt, GetTime()
		local byID, i = {}, 1
		local me = Me()
		scan.worker = scan.worker or CreateFrame("Frame")
		local worker = scan.worker
		-- (a thing the game has not met yet has no name at first: those are read again at the end, a few times)
		local late, rounds, rest, idle = {}, 0, 0, 0
		local function ReadOne(k)
			local name, _, count, _, _, _, _, _, buyout, _, _, owner = GetAuctionItemInfo("list", k)
			local link = GetAuctionItemLink("list", k)
			if not name or not link then return false end
			local id = ItemID(link)
			owner = owner or sellerOf[SellerKey(name, count, buyout)]
			if id and buyout and buyout > 0 and count and count > 0 then
				local unit = buyout / count
				byID[id] = byID[id] or {}
				tinsert(byID[id], { unit, count })
				local key = KeyOf(link) or id
				local s = scanMin[key]
				if (not s or unit < s.unit) and owner ~= me then scanMin[key] = { unit = unit, name = name, link = link } end
			end
			if owner then SellerSeen(name, count, buyout, owner) end
			if owner ~= me then NoteDeal(k, name, link, count, buyout, owner) end
			if onRow then onRow(k, name, link, count, buyout, owner) end
			return true
		end
		worker:SetScript("OnUpdate", function(self, elapsed)
			if i > n then
				rest = rest + (elapsed or 0)
				if rest < 0.3 then return end
				rest, rounds = 0, rounds + 1
				-- (something else was searched for meanwhile: the list the game has now is another one)
				if scan.gen ~= Q.gen or not AHOpen() then late = {} end
				local was = #late
				local still = {}
				for _, k in ipairs(late) do if not ReadOne(k) then still[#still + 1] = k end end
				late = still
				-- (twice nothing new: what is left will not come)
				idle = #late == was and idle + 1 or 0
				if #late == 0 or idle >= 2 or rounds >= 8 then
					self:SetScript("OnUpdate", nil)
					FinishScan(byID)
					if onDone then onDone() end
				end
				return
			end
			-- as many auctions per frame as fit in about 20 ms (a second or two at some 40 frames a second)
			local started = debugprofilestop and debugprofilestop()
			local stop = min(i + 99, n)
			while true do
			for k = i, stop do
				if not ReadOne(k) then late[#late + 1] = k end
			end
			i = stop + 1
			if i > n or not started or debugprofilestop() - started > 20 then break end
			stop = min(i + 99, n)
			end
			scan.done = min(i - 1, n)
			if SA.ScanShow then SA.ScanShow() end
			if onRow and SA.Status then SA.Status("Reading every auction: " .. scan.done .. " of " .. n) end
			if i > n and #late == 0 then
				self:SetScript("OnUpdate", nil)
				FinishScan(byID)
				if onDone then onDone() end
			end
		end)
	end })
	return true
end

-- normal scan: the whole auction house page by page (50 auctions a page). Much slower than a full scan, but the
-- game allows it any time (a full scan only every 15 minutes). Does the same as a full scan when it ends:
-- market values, the cheapest prices and the deal leads. Stopped (and nothing saved) if the auction house closes.
function SA.PagedScan()
	if scan.running or not AHOpen() then return false end
	scan.running, scan.paged, scan.done, scan.total, scan.page, scan.pages = true, true, 0, 0, 0, 0
	wipe(scanMin)
	scanFound = { disenchant = {}, vendor = {} }
	wipe(worthOf)
	Q.Clear()
	local byID, me = {}, Me()
	Q.Add({ name = "", scan = true, page = 0, maxPages = 100000, fast = true, onPage = function(rows, pg, total)
		if not scan.running then return false end
		for _, r in ipairs(rows) do
			local id = ItemID(r.link)
			if r.owner ~= me then NoteDeal(nil, r.name, r.link, r.count, r.buyout, r.owner) end
			if id and r.unit and r.count > 0 then
				byID[id] = byID[id] or {}
				tinsert(byID[id], { r.unit, r.count })
				local key = KeyOf(r.link) or id
				local s = scanMin[key]
				if (not s or r.unit < s.unit) and r.owner ~= me then scanMin[key] = { unit = r.unit, name = r.name, link = r.link } end
			end
		end
		scan.done, scan.total = scan.done + #rows, total or 0
		scan.page, scan.pages = pg + 1, floor(max((total or 0) - 1, 0) / PER_PAGE) + 1
		return true
	end, done = function()
		if scan.running then FinishScan(byID) end
	end })
	return true
end

function SA.StopScan()
	if not scan.running or not scan.paged then return end
	scan.running, scan.paged = false, false
	Q.Clear()
	Print("normal scan stopped; nothing was saved.")
	if SA.Refresh then SA.Refresh() end
end

-- whether a line found is your own auction. The server sometimes leaves the seller's name out: then the game's list of
-- your auctions says whether you have one of that name at that price
local function Own(r)
	if r.owner then return r.owner == Me() end
	for i = 1, GetNumAuctionItems("owner") or 0 do
		local name, _, count, _, _, _, _, _, buyout, _, _, _, sale = GetAuctionItemInfo("owner", i)
		if name == r.name and sale ~= 1 and (buyout or 0) > 0 and floor(buyout / (count or 1)) == floor(r.unit) then return true end
	end
	return false
end

-- price check for one item name: lowest other seller and your own lowest
local function PriceCheck(name, key, done)
	local others, mine
	Q.Add({ name = name, exact = true, maxPages = 10,
		onPage = function(rows)
			for _, r in ipairs(rows) do
				if r.unit and (not key or not r.link or KeyOf(r.link) == key) then
					if Own(r) then
						if not mine or r.unit < mine then mine = r.unit end
					elseif not others or r.unit < others then
						others = r.unit
					end
				end
			end
			return true
		end,
		done = function()
			lowest[name] = { others = others or false, mine = mine, at = time() }
			if done then done(others, mine) end
		end })
end

-- ------------------------------------------------------------------------------------------------
-- UI helpers, and the hook for skins: every window, panel, button and edit box is listed, and a skin set with
-- ShaggyAuctions.SetSkin(fn) is called as fn(kind, object, on) for each ("window", "panel", "button", "edit",
-- "text"; text carries .skinSize, 15 for small text and 16 for the rest).
-- Switching a skin off calls it with on = false; ShaggyAuctions.Plain(kind, object) puts the plain look back.
-- ------------------------------------------------------------------------------------------------
local skinList = {}

local function Skinnable(kind, obj)
	tinsert(skinList, { kind, obj })
	if SA.skin then pcall(SA.skin, kind, obj, true) end
	return obj
end

function SA.SetSkin(fn)
	if SA.skin == fn then return end
	local old = SA.skin
	SA.skin = nil
	if old then for _, e in ipairs(skinList) do pcall(old, e[1], e[2], false) end end
	SA.skin = fn
	if fn then for _, e in ipairs(skinList) do pcall(fn, e[1], e[2], true) end end
end

local PLAIN_PANEL = { bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
local PLAIN_WINDOW = { bgFile = [[Interface\DialogFrame\UI-DialogBox-Background-Dark]], edgeFile = [[Interface\DialogFrame\UI-DialogBox-Border]],
	tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } }

function SA.Plain(kind, f)
	if kind == "panel" then
		f:SetBackdrop(PLAIN_PANEL)
		f:SetBackdropColor(0, 0, 0, 0.5)
		f:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
	elseif kind == "window" then
		f:SetBackdrop(PLAIN_WINDOW)
		f:SetBackdropColor(0.05, 0.05, 0.05, 0.97)
	end
end

local function Backdrop(f)
	SA.Plain("panel", f)
	return Skinnable("panel", f)
end

local function Button(parent, text, w, onClick, h)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w, h or 22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return Skinnable("button", b)
end

local function Text(parent, kind, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY", kind == "small" and "GameFontHighlightSmall" or (kind == "head" and "GameFontNormal" or "GameFontHighlight"))
	fs:SetJustifyH(justify or "LEFT")
	fs.skinSize = kind == "small" and 15 or 16
	return Skinnable("text", fs)
end

local boxes = 0
local function Edit(parent, w, onChange)
	boxes = boxes + 1
	local e = CreateFrame("EditBox", "ShaggyAuctionsEdit" .. boxes, parent, "InputBoxTemplate")
	e:SetSize(w, 20)
	e:SetAutoFocus(false)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	if onChange then e:SetScript("OnTextChanged", function(self, user) if user ~= false then onChange(self) end end) end
	return Skinnable("edit", e)
end

-- a money cell: gold, silver and copper each in their own place, so the amounts line up down a column;
-- the g / s / c letters a little smaller than the numbers. cell:SetMoney(copper) (nil: empty)
local MONEY_COLORS = { { 1, 0.84, 0 }, { 0.78, 0.78, 0.81 }, { 0.93, 0.65, 0.37 } }
local LETTER_W, DIGITS_W = 9, 25 -- room for a small "g", and for "00" in the skin's wide font
-- a text too long for its place (a very long number of gold, item or seller name) in smaller letters, so that none of
-- it is cut off
local function FitText(fs, w)
	local file, size, flags = fs:GetFont()
	if not size then return end
	if size ~= fs.fitted then fs.full = size end   -- (the skin gave it its size)
	if size ~= fs.full then size = fs.full fs:SetFont(file, size, flags) end
	fs:SetWidth(0)
	while size > 8 and fs:GetStringWidth() > w - 1 do
		size = size - 0.5
		fs:SetFont(file, size, flags)
	end
	fs:SetWidth(w)
	fs.fitted = select(2, fs:GetFont())
end
local function MoneyCell(parent, x, w, h)
	local cell = { parts = {}, parent = parent }
	for k = 3, 1, -1 do
		local letter = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		local font, size, flags = letter:GetFont()
		if font and size then letter:SetFont(font, size - 2, flags) end
		letter.skinSize = 12
		letter:SetJustifyH("LEFT")
		letter:SetWidth(LETTER_W)
		letter:SetHeight(h)
		letter:SetText(k == 1 and "g" or (k == 2 and "s" or "c"))
		letter:SetTextColor(unpack(MONEY_COLORS[k]))
		Skinnable("text", letter)
		local num = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		num.skinSize = 15
		num:SetJustifyH("RIGHT")
		num:SetHeight(h)
		num:SetTextColor(unpack(MONEY_COLORS[k]))
		Skinnable("text", num)
		cell.parts[k] = { num = num, letter = letter }
	end
	-- copper at the right edge, then silver, then gold (which gets the rest)
	function cell:Place(x, w)
		local right = x + w
		for k = 3, 1, -1 do
			local part = self.parts[k]
			local nw = k == 1 and max(right - LETTER_W - x, 10) or DIGITS_W
			part.letter:ClearAllPoints()
			part.letter:SetPoint("LEFT", self.parent, "LEFT", right - LETTER_W, -1)
			part.num:ClearAllPoints()
			part.num:SetWidth(nw)
			part.w = nw
			part.num:SetPoint("LEFT", self.parent, "LEFT", right - LETTER_W - nw, 0)
			right = right - LETTER_W - nw - 2
		end
	end
	function cell:Hide()
		for k = 1, 3 do self.parts[k].num:Hide() self.parts[k].letter:Hide() end
	end
	cell:Place(x, w)
	function cell:SetMoney(c)
		local v
		if c and c >= 0 then
			c = floor(c + 0.5)
			v = { floor(c / 10000), floor(c / 100) % 100, c % 100 }
			-- from the first part that is not zero on, every part shows ("1500g 00s 00c", "50s 00c"),
			-- so every line has the same shape
			if v[1] == 0 then
				v[1] = nil
				if v[2] == 0 then v[2] = nil end
			end
		end
		for k = 1, 3 do
			local part, n = self.parts[k], v and v[k]
			if n then
				-- keep the colours (a skin may have changed the font, not the colour)
				part.num:SetTextColor(unpack(MONEY_COLORS[k]))
				part.letter:SetTextColor(unpack(MONEY_COLORS[k]))
				part.num:SetText(k > 1 and (v[1] or (k == 3 and v[2])) and string.format("%02d", n) or n)
				if k == 1 then FitText(part.num, part.w) end
				part.num:Show() part.letter:Show()
			else
				part.num:Hide() part.letter:Hide()
			end
		end
	end
	function cell:SetText() self:SetMoney(nil) end
	return cell
end

local function Label(parent, text, anchor, x, y)
	local fs = Text(parent, "small")
	fs:SetPoint("TOPLEFT", anchor or parent, "TOPLEFT", x or 0, y or 0)
	fs:SetText(text)
	return fs
end

-- a drop-down: a button showing the choice with an arrow, and a list under it
local dropList
local function DropList()
	if dropList then return dropList end
	dropList = CreateFrame("Frame", "ShaggyAuctionsDropList", UIParent)
	dropList:SetFrameStrata("FULLSCREEN_DIALOG")
	dropList:EnableMouse(true)
	dropList:Hide()
	SA.Plain("window", dropList)
	Skinnable("window", dropList)
	dropList.rows = {}
	if ShaggySkin and ShaggySkin.Menu then ShaggySkin.Menu(dropList) end
	tinsert(UISpecialFrames, "ShaggyAuctionsDropList")
	return dropList
end

-- the lines of a list (a drop-down's, or the one beside it), under each other; the list is as wide as its longest line
local function ListRows(L, labels, minW)
	local widest = 0
	for i, label in ipairs(labels) do
		local r = L.rows[i]
		if not r then
			r = CreateFrame("Button", nil, L)
			r:SetHeight(20)
			local hl = r:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetTexture(1, 0.82, 0.55, 0.18)
			r.text = Text(r, nil, "LEFT")
			r.text:SetPoint("LEFT", 10, 0)
			r.more = r:CreateTexture(nil, "OVERLAY")
			r.more:SetTexture([[Interface\ChatFrame\ChatFrameExpandArrow]])
			r.more:SetSize(14, 14)
			r.more:SetPoint("RIGHT", -4, 0)
			L.rows[i] = r
		end
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 4, -7 - (i - 1) * 20)
		r:SetPoint("TOPRIGHT", -4, -7 - (i - 1) * 20)
		r.text:SetText(label)
		widest = math.max(widest, r.text:GetStringWidth() or 0)
		r.more:Hide()
		r:SetScript("OnEnter", nil)
		r:Show()
	end
	for i = #labels + 1, #L.rows do L.rows[i]:Hide() end
	L:SetWidth(math.max(minW, widest + 44))
	L:SetHeight(#labels * 20 + 14)
end

-- the list beside a line of the drop-down that has more to choose from (Cloth: Head, Chest ...)
local sideList
local function SideList()
	if sideList then return sideList end
	sideList = CreateFrame("Frame", nil, DropList())
	sideList:EnableMouse(true)
	sideList:Hide()
	SA.Plain("window", sideList)
	Skinnable("window", sideList)
	sideList.rows = {}
	dropList:HookScript("OnHide", function() sideList:Hide() end)
	return sideList
end

-- more(i): the labels beside line i and which of them is chosen now, or nil; setMore(i, k): one of those was picked
local function Dropdown(parent, w, options, get, set, more, setMore)
	local b = Button(parent, "", w, nil)
	local arrow = b:CreateTexture(nil, "OVERLAY")
	arrow:SetTexture([[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Up]])
	arrow:SetSize(18, 18)
	arrow:SetPoint("RIGHT", b, "RIGHT", -4, 0)
	function b:Refresh()
		self:SetText(options[get()] or "")
		-- a long choice in smaller letters, clear of the arrow
		local fs = self:GetFontString()
		local file, size, flags = fs:GetFont()
		if not size then return end
		if size ~= self.fitted then self.full = size end
		size = self.full
		fs:SetFont(file, size, flags)
		while size > 8 and fs:GetStringWidth() > w - 46 do
			size = size - 0.5
			fs:SetFont(file, size, flags)
		end
		self.fitted = select(2, fs:GetFont())
	end
	local function Colored(label, on) return (on and "|cffffffff" or "|cffffd100") .. label .. "|r" end
	b:SetScript("OnClick", function(self)
		local L = DropList()
		if L:IsShown() and L.owner == self then L:Hide() return end
		L.owner = self
		if sideList then sideList:Hide() end
		L:ClearAllPoints()
		L:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, 2)
		local labels, now = {}, get()
		for i, label in ipairs(options) do labels[i] = Colored(label, i == now) end
		ListRows(L, labels, self:GetWidth())
		for i = 1, #labels do
			local r = L.rows[i]
			r:SetScript("OnClick", function()
				L:Hide()
				set(i)
				b:Refresh()
			end)
			if more then
				local names, chosen = more(i)
				if names then r.more:Show() end
				r:SetScript("OnEnter", function(row)
					if not names then if sideList then sideList:Hide() end return end
					local side = SideList()
					local lines = {}
					for k, label in ipairs(names) do lines[k] = Colored(label, k == chosen) end
					ListRows(side, lines, 90)
					for k = 1, #lines do
						side.rows[k]:SetScript("OnClick", function()
							L:Hide()
							setMore(i, k)
							b:Refresh()
						end)
					end
					side:SetFrameLevel(L:GetFrameLevel() + 10)
					side:ClearAllPoints()
					-- (at the left when there is no room at the right)
					if (L:GetRight() or 0) + side:GetWidth() > UIParent:GetWidth() then
						side:SetPoint("TOPRIGHT", row, "TOPLEFT", -2, 7)
					else
						side:SetPoint("TOPLEFT", row, "TOPRIGHT", 2, 7)
					end
					side:Show()
				end)
			end
		end
		L:Show()
	end)
	b:HookScript("OnHide", function(self) if dropList and dropList.owner == self then dropList:Hide() end end)
	return b
end
local DURATIONS = { "12 hours", "24 hours", "48 hours" }

-- the item's name in its rarity colour: the colour in the link itself, or from its rarity
-- (this client's ITEM_QUALITY_COLORS has no ready-made colour text, so it is built from r, g, b)
local function QualityHex(link)
	local hex = link and link:match("|c(%x%x%x%x%x%x%x%x)")
	if hex then return hex end
	local quality = link and select(3, GetItemInfo(link))  -- ("a and f()" would keep only f's first value)
	local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	if c and c.r then return string.format("ff%02x%02x%02x", floor(c.r * 255 + 0.5), floor(c.g * 255 + 0.5), floor(c.b * 255 + 0.5)) end
	return nil
end

local function ItemText(link, name)
	local hex = QualityHex(link)
	if hex then return "|c" .. hex .. (name or "?") .. "|r" end
	return name or "?"
end

local function PctText(p)
	if not p then return "" end
	local v = floor(p * 100 + 0.5)
	local color = v <= 60 and "|cff40ff40" or (v <= 100 and "|cffffffff" or "|cffff8040")
	return color .. v .. "%|r"
end

-- sortable list with a selected line
local ROW_H = 18

-- one comparator for every list (no new function per sort); ties go by name
local byCol, byDesc = 1, false
local function SortRows(a, b)
	local x1, y1 = a.sort[byCol], b.sort[byCol]
	if x1 == y1 then
		x1, y1 = a.sort[1], b.sort[1]
		if x1 == y1 then return false end
		if type(x1) ~= type(y1) then x1, y1 = tostring(x1), tostring(y1) end
		return x1 < y1
	end
	if type(x1) ~= type(y1) then x1, y1 = tostring(x1), tostring(y1) end
	if byDesc then return x1 > y1 end
	return x1 < y1
end
local EXTRA = 180 -- the tab is this much wider than the window was; the item column gets it
local function MakeList(parent, name, cols, rowsShown, onSelect, sortCol, desc)
	cols[1][2] = cols[1][2] + EXTRA
	local L = { cols = cols, data = {}, sortCol = sortCol or 1, desc = desc, shown = rowsShown, hidden = {} }
	for _, col in ipairs(cols) do col.w0 = col[2] end
	local box = CreateFrame("Frame", nil, parent)
	Backdrop(box)
	L.box = box
	L.heads = {}
	local x = 6
	for c, col in ipairs(cols) do
		local h = CreateFrame("Button", nil, box)
		h:SetSize(col[2], 18)
		h:SetPoint("BOTTOMLEFT", box, "TOPLEFT", x, 1)
		h.fs = Text(h, "head", col[3])
		h.fs:SetPoint("LEFT")
		h.fs:SetWidth(col[2])
		h:SetScript("OnClick", function()
			if L.sortCol == c then L.desc = not L.desc else L.sortCol, L.desc = c, c ~= 1 end
			L:Sort()
			L:Update()
		end)
		col.x = x
		x = x + col[2] + 4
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
	for i = 1, rowsShown do
		local r = CreateFrame("Button", nil, box)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
		r:SetPoint("RIGHT", box, "RIGHT", -26, 0)
		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetTexture(1, 1, 1, 0.08)
		local sel = r:CreateTexture(nil, "BACKGROUND")
		sel:SetAllPoints()
		sel:SetTexture(0.2, 0.6, 1, 0.25)
		sel:Hide()
		r.sel = sel
		r.cells = {}
		-- the item's icon in front of its name (only the lines on screen are drawn, so this costs next to nothing)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(ROW_H - 2, ROW_H - 2)
		r.icon:SetPoint("LEFT", r, "LEFT", cols[1].x - 2, 0)
		r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		for c, col in ipairs(cols) do
			local fs
			if col.money then
				fs = MoneyCell(r, col.x - 2, col[2], ROW_H)
			else
				fs = Text(r, "small", col[3])
			end
			if col.money then
				-- placed by MoneyCell
			elseif c == 1 then
				fs:SetPoint("LEFT", r, "LEFT", col.x + ROW_H + 1, 0)
				fs:SetWidth(col[2] - ROW_H - 3)
			else
				fs:SetPoint("LEFT", r, "LEFT", col.x - 2, 0)
				fs:SetWidth(col[2])
			end
			if not col.money then fs:SetHeight(ROW_H) end
			r.cells[c] = fs
		end
		r:SetScript("OnEnter", function(self)
			if self.d and self.d.link then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetHyperlink(self.d.link:match("|H(.-)|h") or self.d.link)
				GameTooltip:Show()
			end
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function(self)
			if not self.d then return end
			if IsShiftKeyDown() and L.onShift then
				L.onShift(self.d)
				return
			end
			if IsShiftKeyDown() and self.d.link and ChatEdit_InsertLink then
				ChatEdit_InsertLink(self.d.link)
				return
			end
			L.selected = self.d
			L:Update()
			if onSelect then onSelect(self.d) end
		end)
		L.rows[i] = r
	end
	function L:Sort()
		local c, d = self.sortCol, self.desc
		byCol, byDesc = c, d
		tsort(self.data, SortRows)
		for i, h in ipairs(self.heads) do
			h.fs:SetText(self.cols[i][1] .. (i == c and (d and " v" or " ^") or ""))
			FitText(h.fs, self.cols[i][2])
		end
	end
	-- columns can be hidden (Options); the item column takes the room they leave
	function L:Layout()
		local spare = 0
		for c, col in ipairs(self.cols) do if self.hidden[c] then spare = spare + col.w0 + 4 end end
		local x = 6
		for c, col in ipairs(self.cols) do
			local h = self.heads[c]
			if self.hidden[c] then
				h:Hide()
			else
				col[2] = col.w0 + (c == 1 and spare or 0)
				col.x = x
				h:ClearAllPoints()
				h:SetSize(col[2], 18)
				h:SetPoint("BOTTOMLEFT", self.box, "TOPLEFT", x, 1)
				FitText(h.fs, col[2])
				h:Show()
				for _, r in ipairs(self.rows) do
					local fs = r.cells[c]
					if fs.Place then
						fs:Place(x - 2, col[2])
					elseif c == 1 then
						fs:ClearAllPoints()
						fs:SetPoint("LEFT", r, "LEFT", x + ROW_H + 1, 0)
						fs:SetWidth(col[2] - ROW_H - 3)
					else
						fs:ClearAllPoints()
						fs:SetPoint("LEFT", r, "LEFT", x - 2, 0)
						fs:SetWidth(col[2])
					end
				end
				x = x + col[2] + 4
			end
		end
		self:Update()
	end
	function L:SetHidden(c, hide)
		hide = hide and true or nil
		if self.hidden[c] == hide then return end
		self.hidden[c] = hide
		self:Layout()
	end

	function L:Set(data, keepSel)
		self.data = data
		if not keepSel then self.selected = nil end
		self:Sort()
		self:Update()
	end
	function L:Update()
		local offset = FauxScrollFrame_GetOffset(self.scroll)
		FauxScrollFrame_Update(self.scroll, #self.data, self.shown, ROW_H)
		for i, r in ipairs(self.rows) do
			local d = self.data[offset + i]
			if d then
				local cells = d.cells or d.build(d)
				for c, fs in ipairs(r.cells) do
					if self.hidden[c] then
						fs:Hide()
					elseif fs.SetMoney then
						fs:SetMoney(d[self.cols[c].money])
					else
						fs:SetText(cells[c] or "")
						FitText(fs, self.cols[c][2] - (c == 1 and ROW_H + 3 or 0))
						fs:Show()
					end
				end
				local id = d.link and ItemID(d.link)
				local icon = id and (GetItemIcon and GetItemIcon(id) or select(10, GetItemInfo(id)))
				if icon then r.icon:SetTexture(icon) r.icon:Show() else r.icon:Hide() end
				r.d = d
				if d == self.selected then r.sel:Show() else r.sel:Hide() end
				r:Show()
			else
				r.d = nil
				r:Hide()
			end
		end
	end
	return L
end

-- ------------------------------------------------------------------------------------------------
-- window
-- ------------------------------------------------------------------------------------------------
local frame, pages, page = nil, {}, "search"
local status

local function Status(text)
	if not status then return end
	status:SetText(text or "")
	-- long messages: shrink the text until it fits in two lines
	local font, size, flags = status:GetFont()
	if not font or not size then return end
	if status.fitSet ~= size or status.fitFont ~= font then status.fitBase = size end -- the skin set a new font
	size = status.fitBase
	status:SetFont(font, size, flags)
	local room = (status:GetWidth() or 0) * 1.8 -- two lines, less what word wrapping loses
	while room > 0 and size > 9 and (status:GetStringWidth() or 0) > room do
		size = size - 1
		status:SetFont(font, size, flags)
	end
	status.fitSet, status.fitFont = select(2, status:GetFont()), font
end
SA.Status = Status

-- ---------- Search ----------
local OwnerPass, DropResult -- below
local search = { results = {}, seen = {}, noOwner = {}, sniping = false }

-- profit: in gold, or as % of what you pay ("Show profit as %" in Options); a loss in red
local function ProfitCell(d)
	local p = d.profit
	if not p then return "", -math.huge end
	if DB().profitPct then
		local pct = d.buyout > 0 and p / d.buyout * 100 or 0
		local n = floor(pct + 0.5)
		return n > 0 and "|cff40ff40+" .. n .. "%|r" or (n < 0 and "|cffff6060" or "|cffaaaaaa") .. n .. "%|r", pct
	end
	if p < 0 then return "|cffff6060-|r" .. Money(-p), p end
	return "|cff40ff40+|r" .. Money(p), p
end

-- what buying one of these to make money of it can bring: sold again at its market value (the auction house keeps 5%),
-- to a vendor, or disenchanted, whichever is most (nil: nothing is known)
local AH_CUT = 0.05
local sureWorth = {}   -- [link] = the vendor's or the disenchanted, read once until prices change
SA.sureWorth = sureWorth
local function BestWorth(link)
	if not link then return nil end
	local sure = sureWorth[link]
	if not sure then
		sure = max(Worth("vendor", link) or 0, Worth("disenchant", link) or 0)
		if GetItemInfo(link) then sureWorth[link] = sure end
	end
	local m = Market(ItemID(link))
	local best = max(sure, m and m * (1 - AH_CUT) or 0)
	return best > 0 and best or nil
end

-- item level and GearScore, for gear only (empty for other items). The score is worked out here, on the scale that
-- 3.3.5 players know (credits: CREDITS.md), the same as ShaggyTooltips shows it; no other addon is needed for it.
local GearCells
do
	-- how much a slot counts
	local SLOT = {
		INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1, INVTYPE_2HWEAPON = 2,
		INVTYPE_WEAPON = 1, INVTYPE_WEAPONMAINHAND = 1, INVTYPE_WEAPONOFFHAND = 1, INVTYPE_SHIELD = 1, INVTYPE_HOLDABLE = 1,
		INVTYPE_SHOULDER = 0.75, INVTYPE_HAND = 0.75, INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75,
		INVTYPE_NECK = 0.5625, INVTYPE_WRIST = 0.5625, INVTYPE_FINGER = 0.5625, INVTYPE_CLOAK = 0.5625, INVTYPE_TRINKET = 0.5625,
		INVTYPE_RANGED = 0.3164, INVTYPE_RANGEDRIGHT = 0.3164, INVTYPE_THROWN = 0.3164, INVTYPE_RELIC = 0.3164,
	}
	-- the scale: (item level - a) / b, by quality; one set for item levels above 120, one for those up to it
	local HIGH = { [4] = { 91.45, 0.65 }, [3] = { 81.375, 0.8125 }, [2] = { 73, 1 } }
	local LOW = { [4] = { 26, 1.2 }, [3] = { 0.75, 1.8 }, [2] = { 8, 2 } }
	local function Score(quality, level, loc)
		local slot = SLOT[loc]
		if not slot then return 0 end
		local bonus = 1
		if quality == 5 then bonus, quality = 1.3, 4                       -- legendary: as an epic, and a third more
		elseif quality == 0 or quality == 1 then bonus, quality = 0.005, 2  -- grey and white: next to nothing
		elseif quality == 7 then quality, level = 3, 187.05 end             -- heirloom: as a level 80 blue
		local s = (level > 120 and HIGH or LOW)[quality]
		return s and max(0, floor((level - s[1]) / s[2] * slot * 1.8618 * bonus)) or 0
	end
	-- grey, white, green, blue, purple, orange, red: one step per thousand (an item is about a twelfth of a full set)
	local STEPS = { { 0.55, 0.55, 0.55 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.5, 1 }, { 0.69, 0.28, 0.97 }, { 1, 0.5, 0 }, { 1, 0.25, 0.25 } }
	local function Colored(score)
		local at = score * 12 / 1000
		local i = floor(at)
		local a, b, t = STEPS[min(#STEPS, i + 1)], STEPS[min(#STEPS, i + 2)], at - i
		local function Part(k) return floor((a[k] + (b[k] - a[k]) * t) * 255 + 0.5) end
		return string.format("|cff%02x%02x%02x%d|r", Part(1), Part(2), Part(3), score)
	end
	function GearCells(link)
		if not link then return "", -1, "", -1 end
		local _, _, quality, ilvl, _, _, _, _, equipLoc = GetItemInfo(link)
		if not ilvl or not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_BAG" then return "", -1, "", -1 end
		local score = Score(quality, ilvl, equipLoc)
		if score <= 0 then return tostring(ilvl), ilvl, "", -1 end
		return tostring(ilvl), ilvl, Colored(score), score
	end
	SA.GearCells = GearCells
end

-- per item link: coloured name, item level and GearScore (the same item shows up on many lines);
-- kept only once the game knows the item
local linkCache = {}
local function LinkInfo(link, name)
	local c = link and linkCache[link]
	if c then return c end
	local lvl, lvlSort, gs, gsSort = GearCells(link)
	c = { text = ItemText(link, name), lvl = lvl, lvlSort = lvlSort, gs = gs, gsSort = gsSort }
	if link and GetItemInfo(link) then linkCache[link] = c end
	return c
end

-- the text of a line, made when the line is first shown (Each and Buyout are drawn from d.unit and d.buyout)
local function ResultCells(d)
	local li = LinkInfo(d.link, d.name)
	d.cells = { li.text, d.count, li.lvl, li.gs, "", "", PctText(d.pct), d.mine and "|cff40c0ffYou|r" or (d.owner or "?"), (ProfitCell(d)) }
	return d.cells
end

local function ResultRow(r, profit)
	if not r.owner then
		r.owner = sellerOf[SellerKey(r.name, r.count, r.buyout)]
		if r.owner and r.owner == Me() then r.mine = true end
	end
	local id = ItemID(r.link)
	local m = Market(id)
	local pct = m and r.unit and r.unit / m or nil
	-- (deals and the Sniper say what they bring; for any other auction it is worked out here)
	if not profit and r.unit and not r.mine then
		local worth = BestWorth(r.link)
		profit = worth and (worth - r.unit) * r.count or nil
	end
	local d = { link = r.link, name = r.name, count = r.count, buyout = r.buyout, unit = r.unit, owner = r.owner, mine = r.mine,
		page = r.page, query = r.query, f = r.f, profit = profit, index = r.index, gen = Q.gen, pct = pct, build = ResultCells }
	local _, ps = ProfitCell(d)
	local li = LinkInfo(r.link, r.name)
	d.sort = { r.name, r.count, li.lvlSort, li.gsSort, r.unit or 0, r.buyout, pct or 99, r.owner or "", ps }
	return d
end

local function AddResult(r, profit)
	-- seller not known yet: the same item, size and price from two unknown sellers are still two auctions
	local sig = r.name .. ";" .. r.count .. ";" .. r.buyout .. ";" .. (r.owner or ("?" .. (r.page or 0) .. ":" .. (r.index or 0)))
	-- one seller can have several auctions that look exactly alike (same item, size and price): all of them are kept.
	-- Only the same auction seen again by another query (deals search several names, the Sniper looks at the same
	-- page again and again) is dropped: per look (query), count the alike ones; keep the most any one look found.
	local pass = Q.job or search
	local s = search.seen[sig]
	if not s then s = { n = 0, by = {} } search.seen[sig] = s end
	local c = (s.by[pass] or 0) + 1
	s.by[pass] = c
	if c <= s.n then return end
	s.n = c
	local d = ResultRow(r, profit)
	tinsert(search.results, d)
	if not d.owner and d.index then
		tinsert(search.noOwner, d)
		if SA.ownerTick then SA.ownerTick:Show() end
	end
end

-- after "Show profit as %" changes
function SA.RefreshProfit()
	for _, d in ipairs(search.results) do
		local _, ps = ProfitCell(d)
		d.sort[9], d.cells = ps, nil -- text made again when shown
	end
end

-- the list is sorted again each time it is shown; with thousands of results that is kept to once a second
-- (ShowResults(true) shows it right away)
local lastShown, showPending = 0, false
local function ShowResults(now)
	local p = pages.search
	if not p then return end
	if not now and #search.results > 300 and GetTime() - lastShown < 1 then
		showPending = true
		return
	end
	showPending, lastShown = false, GetTime()
	p.list:Set(search.results, true)
end

-- sellers the game had not sent yet when the page was read: filled in when they arrive, as long as the
-- game still has that page (same query) loaded
-- where a line's auction is in the list the game has loaded now (nil when that is another list, or it has gone).
-- An auction bought out of the list moves the ones after it up a place: looked for at its place and a little before.
local function Locate(d)
	if not d.index or d.gen ~= Q.gen then return nil end
	local n = GetNumAuctionItems("list")
	for i = min(d.index, n), max(1, d.index - 80), -1 do
		local name, _, count, _, _, _, _, _, buyout = GetAuctionItemInfo("list", i)
		if name == d.name and count == d.count and buyout == d.buyout then
			d.index = i
			return i
		end
	end
end

-- a seller found later is kept with the deal, for the next search
local function KeepSeller(d) local e = d.kept or d.still if e then e[5] = d.owner end end

local function FillOwners()
	if #search.noOwner == 0 or not AHOpen() or Q.state == "waiting" then return end
	local changed = false
	local me = Me()
	for k = #search.noOwner, 1, -1 do
		local d = search.noOwner[k]
		if d.owner or d.gen ~= Q.gen then
			tremove(search.noOwner, k)
		else
			-- (asking the game for the auction is also what makes it fetch the seller's name)
			local i = Locate(d)
			local owner = i and select(12, GetAuctionItemInfo("list", i)) or sellerOf[SellerKey(d.name, d.count, d.buyout)]
			if owner then
				SellerSeen(d.name, d.count, d.buyout, owner)
				d.owner, d.mine = owner, owner == me
				d.sort[8] = owner
				d.cells = nil
				KeepSeller(d)
				tremove(search.noOwner, k)
				changed = true
			end
		end
	end
	if changed and pages.search and frame and frame:IsShown() then pages.search.list:Update() end
end
SA.FillOwners = FillOwners

local ownerTick = CreateFrame("Frame")
local ownerWait = 0
SA.ownerTick = ownerTick
ownerTick:SetScript("OnUpdate", function(self, elapsed)
	ownerWait = ownerWait + elapsed
	if ownerWait < 1 then return end
	ownerWait = 0
	FillOwners()
	if #search.noOwner == 0 then self:Hide() end -- runs only while sellers are still missing
end)

-- sellers still missing when a search ends (the game sends names a moment after the list, and a search that
-- moves on to the next item cannot wait for them): those items are looked up once more, when the names are known
OwnerPass = function()
	-- (each thing is asked for twice at most: a name that has not come by then is one the server does not give)
	if not AHOpen() then return end
	search.asked = search.asked or {}
	local asked = search.asked
	local want, order = {}, {}
	-- (in the order of the list on the screen: the lines at the top get their names first)
	local shown = pages.search and pages.search.list and pages.search.list.data
	for _, d in ipairs((shown and #shown > 0) and shown or search.results) do
		local q = d.query or d.name
		if not d.owner and q ~= "" and (asked[q] or 0) < 2 then
			if not want[q] then want[q] = {} order[#order + 1] = q end
			tinsert(want[q], d)
		end
	end
	if #order == 0 then return end
	local me = Me()
	for k = 1, min(#order, 15) do
		local q = order[k]
		local list = want[q]
		local first = list[1]
		local met = {}
		-- (ownerTries: stay on each page up to about five seconds while names are still arriving, since a page
		-- that has been left can no longer be read)
		Q.Add({ owners = true, name = q, exact = q == first.name, f = first.f, maxPages = 100000, ownerTries = asked[q] and 12 or 5, onPage = function(rows)
			local left = false
			local used = {}
			for _, r in ipairs(rows) do
				for _, d in ipairs(list) do
					if not d.owner and not used[d] and d.name == r.name and d.count == r.count and d.buyout == r.buyout then
						used[d], met[d] = true, true
						if r.owner then
							d.owner, d.mine = r.owner, r.owner == me
							d.sort[8], d.cells = r.owner, nil
							KeepSeller(d)
						else
							-- still on its way: point the line at this page, so it is filled in when the name arrives
							d.index, d.gen = r.index, Q.gen
							tinsert(search.noOwner, d)
							if SA.ownerTick then SA.ownerTick:Show() end
						end
						break
					end
				end
			end
			for _, d in ipairs(list) do if not d.owner then left = true end end
			return left
		end, done = function()
			if pages.search and frame and frame:IsShown() then pages.search.list:Update() end
			asked[q] = (asked[q] or 0) + 1
			-- (deals of a scan that were not met on any page of their item are gone)
			local gone = false
			for _, d in ipairs(list) do
				if d.kept and not d.owner and not met[d] and pages.search.list.selected ~= d then DropResult(d, true) gone = true end
			end
			if gone then ShowResults() end
			-- some still unknown after the last of these looks: on with the next ones
			if k == min(#order, 15) and search.mode == "deals" and SA.ReadyAgain then SA.ReadyAgain() end
			if k == min(#order, 15) then After("owners", 1, function() if not Q.Busy() and not search.sniping then OwnerPass() end end) end
		end })
	end
end

local function StopSniper()
	search.sniping = false
	if pages.search then pages.search.sniper:SetText("Sniper") end
end

-- the search filters (Options panel), as query values: class / subclass 0 = any, quality 0 = any (poor or better)
-- "%" is a wildcard in the item name and seller name: "%hagg%" finds Shaggy, "void%" anything starting "void".
-- Returns a pattern for the whole (lower-case) name, or nil when there is no "%".
local MAGIC = "[%^%$%(%)%.%[%]%*%+%-%?]"
local function Wild(text)
	if not text or not text:find("%", 1, true) then return nil end
	local out = { "^" }
	for c in text:lower():gmatch(".") do
		if c == "%" then
			out[#out + 1] = ".*"
		elseif c:find(MAGIC) then
			out[#out + 1] = "%" .. c
		else
			out[#out + 1] = c
		end
	end
	out[#out + 1] = "$"
	return table.concat(out)
end

-- the longest piece between the "%"s: the auction house is searched for that, the rest is checked here
local function LongestPiece(text)
	local best = ""
	for piece in text:gmatch("[^%%]+") do
		piece = piece:match("^%s*(.-)%s*$")
		if #piece > #best then best = piece end
	end
	return best
end

local NO_FILTERS = { class = 0, subclass = 0, quality = 0 }
local function Filters(use)
	if not use then return NO_FILTERS end
	local fl = DB().filters
	return { class = fl.class or 0, subclass = (fl.class or 0) > 0 and fl.subclass or 0,
		slot = (fl.class or 0) > 0 and fl.subclass and fl.slot or 0, minLevel = fl.minLevel,
		maxLevel = fl.maxLevel, quality = fl.quality or 0, usable = fl.usable, exact = fl.exact,
		seller = fl.seller and fl.seller ~= "" and fl.seller:lower() or nil, sellerWild = Wild(fl.seller) }
end

local function SellerMatch(f, owner)
	if not f.seller then return true end
	if not owner then return false end
	owner = owner:lower()
	if f.sellerWild then return owner:match(f.sellerWild) ~= nil end
	return owner:find(f.seller, 1, true) ~= nil
end

-- the required level, looked at here as well: the server only keeps to the highest level when a lowest one above 0 is
-- given with it ("0 - 20" came back with everything), so what it sends is gone through again. 0 or nothing: no limit
local function LevelFits(f, level)
	level = level or 0
	if f.minLevel and f.minLevel > 0 and level < f.minLevel then return false end
	if f.maxLevel and f.maxLevel > 0 and level > f.maxLevel then return false end
	return true
end

local function FiltersOn(f)
	return f.class > 0 or f.minLevel or f.maxLevel or f.quality > 0 or f.usable or f.seller
end

-- the deals kept from the last scan. live: the whole auction house is still loaded, so each is looked at where it is
-- and can be bought with one click. Otherwise all are listed as they were; each is looked up when it is picked (Fetch).
local function ListFound(kind, live)
	local found, me = DB().found, Me()
	local order, gain = {}, {}
	for _, e in ipairs(found[kind]) do
		local v = Worth(kind, e[1])
		local unit = e[4] / e[3]
		local owner = e[5] or sellerOf[SellerKey(e[2], e[3], e[4])]
		if IsDeal(kind, v, unit) and owner ~= me then
			local at = live and Locate({ index = e[6], gen = Q.gen, name = e[2], count = e[3], buyout = e[4] })
			if at or not live then
				local d = ResultRow({ index = at or nil, name = e[2], link = e[1], count = e[3], buyout = e[4], owner = owner, unit = unit, page = 0, query = e[2] }, (v - unit) * e[3])
				d.kept = e
				tinsert(search.results, d)
				if live and not d.owner then
					tinsert(search.noOwner, d)
					if SA.ownerTick then SA.ownerTick:Show() end
				end
				if not gain[e[2]] then gain[e[2]] = 0 order[#order + 1] = e[2] end
				gain[e[2]] = max(gain[e[2]], (v - unit) * e[3])
			end
		end
	end
	tsort(order, function(a, b) if gain[a] ~= gain[b] then return gain[a] > gain[b] end return a < b end)
	return order
end

-- the things still to be checked, the best first. Like the looks for sellers these stand back for a buy (owners = true),
-- and go on when it has been quiet for a while.
local function CheckNext()
	local c = search.check
	if not c or not AHOpen() or Q.Busy() or search.sniping then return end
	local name = c.order[c.at]
	if not name then
		search.check = nil
		if c.list then
			-- (made from the older kind of memory: from now on kept like a scan's)
			local found = DB().found
			if type(found) ~= "table" or time() - (found.at or 0) >= 3 * 86400 then found = { at = c.time } DB().found = found end
			found[c.kind] = c.list
		end
		ShowResults(true)
		Status(#search.results .. " deals found.")
		if SA.ReadyAgain then SA.ReadyAgain() end
		After("owners", 2, function() if not Q.Busy() then OwnerPass() end end)
		return
	end
	local me, first = Me(), true
	local list = c.list or DB().found[c.kind]
	Q.Add({ owners = true, name = name, exact = true, maxPages = 100000, onPage = function(rows, pg)
		if first then
			first = false
			-- what the scan had of this thing makes way for what is there now
			for k = #search.results, 1, -1 do if search.results[k].kept and search.results[k].name == name then tremove(search.results, k) end end
			for k = #list, 1, -1 do if list[k][2] == name then tremove(list, k) end end
		end
		local picked = pages.search.list.selected
		for _, r in ipairs(rows) do
			local v = r.unit and r.link and Worth(c.kind, r.link)
			if v and r.unit < v and r.owner ~= me then
				r.page, r.query = pg, name
				local before = #search.results
				if IsDeal(c.kind, v, r.unit) then AddResult(r, (v - r.unit) * r.count) end
				local d = #search.results > before and search.results[#search.results]
				local e = { r.link, r.name, r.count, r.buyout, r.owner }
				list[#list + 1] = e
				if d then
					d.still = e
					if picked and picked.kept and picked.name == r.name and picked.count == r.count and picked.buyout == r.buyout then
						pages.search.list.selected, picked = d, nil
					end
				end
			end
		end
		return true
	end, done = function()
		c.at = c.at + 1
		ShowResults()
		Status(("Checking what is still there: %d of %d items, %d deals."):format(c.at - 1, #c.order, #search.results))
		CheckNext()
	end })
end
SA.CheckNext = CheckNext

-- useFilters: only the Search button in the filters (Options panel) uses the filters
local function StartSearch(kind, exact, useFilters, scanned)
	-- remembered so the search after posting runs the same way (exact name, filters)
	search.last = { kind = kind, exact = exact, useFilters = useFilters, text = pages.search and pages.search.name:GetText() }
	-- name searches and deals each keep their own sort: deals start with the most profit on top
	local list = pages.search and pages.search.list
	local mode = kind == "name" and "name" or "deals"
	search.mode = search.mode or "name" -- the list starts with the name-search sort
	if list and search.mode ~= mode then
		search.sorts = search.sorts or { deals = { 9, true } }
		if search.mode then search.sorts[search.mode] = { list.sortCol, list.desc } end
		local s = search.sorts[mode]
		if s then list.sortCol, list.desc = s[1], s[2] end
		search.mode = mode
	end
	StopSniper()
	search.sniped = nil
	Q.Clear()
	wipe(search.results)
	wipe(search.seen)
	wipe(search.noOwner)
	search.asked, search.check = nil, nil
	wipe(marketCache) wipe(SA.sureWorth or {})
	if pages.search and pages.search.list then pages.search.list.selected = nil end
	ShowResults()
	local db = DB()
	local me = Me()
	local p = pages.search
	local maxPct = tonumber(p.maxPct:GetText() or "")
	db.maxPct = maxPct
	if kind == "name" then
		local text = p.name:GetText() or ""
		local f = Filters(useFilters)
		local nameWild = Wild(text)
		local query = text
		if nameWild then
			query, exact = LongestPiece(text), false
		else
			exact = exact or (f.exact and text ~= "")
		end
		local what = text ~= "" and ("\"" .. text .. "\"") or (FiltersOn(f) and "the filters" or "everything")
		-- nothing for the game to narrow by (no name, no category, level, rarity or usable): every page of the auction house
		local whole = query == "" and not (f.class > 0 or f.minLevel or f.maxLevel or f.quality > 0 or f.usable)
		if f.seller then what = what .. ", seller \"" .. f.seller .. "\"" end
		Status("Searching " .. what .. "...")
		-- the whole auction house: one full read of the auction house when the game allows it (once per 15 minutes) is far faster
		-- than going page by page; it also updates the market values
		if whole then
			local _, canAll = CanSendAuctionQuery()
			if canAll and not scan.running then
				SA.FullScan(function(k, name, link, count, buyout, owner)
					if buyout and buyout > 0 and SellerMatch(f, owner) and (not nameWild or name:lower():match(nameWild)) then
						count = count or 1
						local r = { index = k, name = name, link = link, count = count, buyout = buyout, owner = owner, unit = buyout / count,
							mine = owner == me }
						local m = Market(ItemID(link))
						if not maxPct or not m or r.unit <= m * maxPct / 100 then
							r.page, r.query, r.f = 0, name, nil
							AddResult(r)
						end
					end
				end, function()
					ShowResults(true)
					Status(#search.results .. " auctions found (whole auction house).")
				end)
				return
			end
			Status("Searching " .. what .. " page by page (a full read is allowed every 15 minutes)...")
		end
		Q.Add({ name = query, exact = exact, f = f, maxPages = 100000, onPage = function(rows, pg, total)
			for _, r in ipairs(rows) do
				-- your own auctions are listed too (marked "You"); they are left out of the lowest price below
				if r.unit and SellerMatch(f, r.owner) and LevelFits(f, r.level) and (not nameWild or r.name:lower():match(nameWild)) then
					r.mine = r.owner == me
					local m = Market(ItemID(r.link))
					if not maxPct or not m or r.unit <= m * maxPct / 100 then
						r.page, r.query, r.f = pg, query, f
						AddResult(r)
					end
				end
			end
			ShowResults()
			local pages = floor(max((total or 0) - 1, 0) / PER_PAGE) + 1
			Status("Searching " .. what .. ": page " .. (pg + 1) .. " of " .. pages .. ", " .. #search.results .. " found")
			return true
		end, done = function()
			-- the lowest price per item seen, others' and your own, so Quick post can price from this search. (Not from one
			-- kept to a seller. And with a "max % of market" what is missing may only be too dear: nothing is concluded from that)
			if not f.seller then
				local low = {}
				for _, r in ipairs(search.results) do
					if r.unit then
						local l = low[r.name] or {}
						low[r.name] = l
						local who = Own(r) and "mine" or "others"
						if not l[who] or r.unit < l[who] then l[who] = r.unit end
					end
				end
				for name, l in pairs(low) do
					if l.others or not maxPct then lowest[name] = { others = l.others or false, mine = l.mine, at = time() } end
				end
			end
			ShowResults(true)
			Status(#search.results .. " auctions found.")
			After("owners", 2, function() if not Q.Busy() then OwnerPass() end end)
		end })
		return
	end
	-- Disenchant deals: a full read of the auction house first, when the game allows one (once in 15 minutes), so the
	-- deals come from prices that are right now and not from the last scan
	if kind == "disenchant" and not scanned then
		local started = false
		if AHOpen() and not scan.running then
			local _, canAll = CanSendAuctionQuery()
			if canAll then
				-- The deals come straight out of that read (NoteDeal): every auction cheaper than what it disenchants into.
				-- The whole auction house stays the loaded list for a while, so each deal can be bought with one click and
				-- the sellers' names come in as the game sends them. Those that do not come are looked up afterwards.
				Status("Reading every auction first...")
				started = SA.FullScan(function() end, function()
					if not (search.last and search.last.kind == "disenchant") then return end
					ListFound(kind, true)
					ShowResults(true)
					Status(#search.results .. " deals found (whole auction house).")
					After("owners", 10, function() if not Q.Busy() and not search.sniping then OwnerPass() end end)
				end)
			end
		end
		if started then
			Print("Running Full Scan for Disenchant Search.")
			return
		end
		Print("Unable to run Full Scan. Using cached data for Disenchant Search.")
	end
	-- every deal the last scan came across, when there was one in the last three days
	local found = db.found
	if type(found) == "table" and found[kind] and time() - (found.at or 0) < 3 * 86400 then
		local live = foundGen ~= nil and foundGen == Q.gen and AHOpen() and GetNumAuctionItems("list") > 0
		local order = ListFound(kind, live)
		ShowResults(true)
		if #order == 0 then
			Status("No " .. kind .. " deals" .. (#found[kind] > 0 and (" with %d%% profit or more"):format(LeastProfit(kind)) or "") .. " in the last full scan.")
			return
		end
		if live then
			Status(("%d deals found (full scan of %d min ago)."):format(#search.results, floor((time() - found.at) / 60)))
			After("owners", 10, function() if not Q.Busy() and not search.sniping then OwnerPass() end end)
		else
			-- (not looked through again: the game sends 50 auctions at a time, which takes minutes. Each deal is looked
			-- up when it is picked or bought; one that is gone leaves the list and the next one is picked.)
			Status(("%d deals from the scan %d min ago. Each is checked when you pick it."):format(#search.results, floor((time() - (found.at or time())) / 60)))
			After("owners", 3, function() if not Q.Busy() and not search.sniping then OwnerPass() end end)
		end
		return
	end
	-- deals: which items to look at comes from the cheapest prices seen. This session's full scan when there was one,
	-- otherwise the saved lowest buyouts of the last full scan (kept in ShaggyPrices, so they survive a reload or restart).
	-- Only items seen in that last scan: older entries are mostly auctions long gone, and they took the places of real deals.
	local source = scanMin
	local leads = db.dealLeads
	if not next(source) and type(leads) == "table" and next(leads) and time() - (db.dealLeadsAt or 0) < 3 * 86400 then
		-- after a reload: the deal leads saved by the last full scan
		source = {}
		for key, l in pairs(leads) do
			-- the saved name is the full listed name (with its "of the Owl"); the game's name for the item id has no suffix
			local id = tonumber(tostring(key):match("^(%d+)"))
			local name, link = GetItemInfo(id or 0)
			name = l[2] or name
			if name and id then source[key] = { unit = l[1], name = name, link = link or ("item:" .. id) } end
		end
	end
	if not next(source) and ShaggyPrices and ShaggyPrices.All then
		source = {}
		local now = time()
		local lastScan = db.lastScan or 0
		for id in pairs(ShaggyPrices.All()) do
			local _, minBuy, _, last = ShaggyPrices.Get(id)
			if minBuy and minBuy > 0 and last and last >= lastScan - 60 and now - last < 3 * 86400 then
				local name, link = GetItemInfo(id)
				if name then source[id] = { unit = minBuy, name = name, link = link } end
			end
		end
	end
	if not next(source) then Status("No recent prices yet: run a full scan (Scan page) or a search with the name box empty.") return end
	local cands = {}
	for id, s in pairs(source) do
		local value, label
		if kind == "vendor" then
			local sell = select(11, GetItemInfo(s.link))
			value, label = sell and sell > 0 and sell or nil, "vendor"
		else
			-- (items that cannot be disenchanted are left out: NoDisenchant.lua)
			local item = tonumber(tostring(id):match("^(%d+)")) or ItemID(s.link)
			local de = not (ShaggyNoDisenchant and item and ShaggyNoDisenchant[item]) and ShaggyPrices.DisenchantValue(s.link)
			value, label = de or nil, "disenchant"
		end
		if value and s.unit < value then tinsert(cands, { id = id, name = s.name, value = value, gain = value - s.unit, label = label }) end
	end
	tsort(cands, function(a, b) return a.gain > b.gain end)
	if #cands == 0 then Status("No " .. (kind == "vendor" and "vendor" or "disenchant") .. " deals in the last full scan.") return end
	-- all of them are looked at, the best first
	local order, had = {}, {}
	for _, c in ipairs(cands) do if c.name and not had[c.name] then had[c.name] = true order[#order + 1] = c.name end end
	Status("Checking " .. #order .. " items...")
	search.check = { kind = kind, order = order, at = 1, list = {}, time = db.lastScan or time() }
	CheckNext()
end

-- sniper: the newest auctions are on the last page of a blank search
local function SnipeStep()
	if not search.sniping or Q.Busy() or not AHOpen() then return end
	local me = Me()
	local maxPct = tonumber(pages.search.maxPct:GetText() or "") or 60
	Q.Add({ name = "", page = search.snipePage or 0, onPage = function(rows, pg, total)
		local last = floor(max((total or 0) - 1, 0) / PER_PAGE)
		if pg ~= last then search.snipePage = last end
		for _, r in ipairs(rows) do
			if r.unit and r.owner ~= me then
				local id = ItemID(r.link)
				local m = Market(id)
				local sell = select(11, GetItemInfo(r.link or r.name))
				if (m and r.unit <= m * maxPct / 100) or (sell and sell > 0 and r.unit < sell) then
					r.page, r.query = pg, ""
					-- profit: against market value for a cheap one, against the vendor price for a vendor deal
					local worth = (m and r.unit <= m * maxPct / 100) and m or sell
					AddResult(r, (worth - r.unit) * r.count)
				end
			end
		end
		ShowResults()
		Status("Sniper: watching the newest auctions (page " .. (pg + 1) .. "), " .. #search.results .. " found.")
		return false
	end })
end

local function OnGamePage(d)
	local me = Me()
	local at = Locate(d)
	if at and select(12, GetAuctionItemInfo("list", at)) ~= me then return at end
	for i = 1, GetNumAuctionItems("list") do
		local name, _, count, _, _, _, _, _, buyout, _, _, owner = GetAuctionItemInfo("list", i)
		if name == d.name and count == d.count and buyout == d.buyout and owner ~= me then return i end
	end
end

-- quiet: more are going, the list is shown after the last
DropResult = function(d, quiet)
	-- (gone from what the last scan found, too)
	local e, found = d.kept or d.still, DB().found
	if e and type(found) == "table" then
		for _, kind in ipairs({ "disenchant", "vendor" }) do
			for k, x in ipairs(found[kind] or {}) do
				if x == e or x[2] == e[2] and x[3] == e[3] and x[4] == e[4] and (x[5] or "") == (e[5] or "") then tremove(found[kind], k) break end
			end
		end
	end
	for k, r in ipairs(search.results) do if r == d then tremove(search.results, k) break end end
	if pages.search.list.selected == d then pages.search.list.selected = nil end
	-- (at once: what is picked next is picked from the list as it is now)
	if not quiet then ShowResults(true) end
end

local SelectTop, SelectNext, PreFetch -- below
-- sellers still unknown are looked up again once the window has been quiet for a few seconds
local function OwnersSoon(wait)
	After("owners", wait or 6, function()
		if Q.Busy() or search.sniping or not AHOpen() then return end
		local d = pages.search and pages.search.list and pages.search.list.selected
		if d and d.fetching then return end
		if search.check then SA.CheckNext() else OwnerPass() end
	end)
end
-- load the game page that holds this auction, so one Buy click is enough
local Fetch
Fetch = function(d, quiet)
	if not d or d.fetching or OnGamePage(d) then return end
	d.fetching = true
	if not quiet then Status("Finding that auction...") end
	local me, found = Me(), false
	local used
	local from, there = d.page or 0, {}
	-- (fast: not held up by sellers' names)
	Q.Add({ fast = true, name = d.query or d.name, page = d.page or 0, maxPages = (d.query or "") ~= "" and 100000 or nil, exact = d.query == d.name, f = d.f, onPage = function(rows)
		used = used or {}
		for _, r in ipairs(rows) do
			if r.name == d.name and r.count == d.count and r.buyout == d.buyout and r.owner ~= me then found = true end
			if r.name == d.name and r.owner ~= me then
				local key = r.count .. ";" .. r.buyout
				there[key] = (there[key] or 0) + 1
			end
			-- (sellers on this page that the list still lacks: those not here yet are filled in as they come)
			for _, x in ipairs(search.results) do
				if not x.owner and not used[x] and x.name == r.name and x.count == r.count and x.buyout == r.buyout then
					used[x] = true
					if r.owner then
						x.owner, x.mine = r.owner, r.owner == me
						x.sort[8], x.cells = r.owner, nil
						KeepSeller(x)
					else
						x.index, x.gen = r.index, Q.gen
						tinsert(search.noOwner, x)
						if SA.ownerTick then SA.ownerTick:Show() end
					end
					break
				end
			end
		end
		-- (which page it is on is not always known: on to the next until it is met)
		return not found and (d.query or "") ~= ""
	end, done = function()
		d.fetching = nil
		if next(used or {}) and pages.search and frame and frame:IsShown() then pages.search.list:Update() end
		-- (the game lets an auction be bought only from a click itself, never a moment after one: so when the auction
		-- had to be found first, the Buy that asked for it is clicked once more)
		local asked = d.buyWhenReady
		d.buyWhenReady = nil
		if found then
			if pages.search.list.selected == d then
				Status(asked and "Found it: click Buy once more." or "Ready: click Buy.")
			end
		else
			if from > 0 and (d.query or "") ~= "" then
				-- (others that were sold move it to an earlier page: looked for from the first one before it is given up)
				d.page = 0
				Fetch(d, quiet)
				if asked then d.buyWhenReady = asked end
				return
			end
			local picked = pages.search.list.selected == d
			-- the lines after it, in the order of the list
			local after, past = {}, false
			for _, x in ipairs(pages.search.list.data or {}) do
				if past then after[#after + 1] = x elseif x == d then past = true end
			end
			DropResult(d, true)
			-- every page of this item was read: the others of it that are not there any more go as well
			if d.query == d.name then
				for k = #search.results, 1, -1 do
					local x = search.results[k]
					if x.name == d.name and not x.mine then
						local key = x.count .. ";" .. x.buyout
						if (there[key] or 0) > 0 then there[key] = there[key] - 1 else DropResult(x, true) end
					end
				end
			end
			ShowResults(true)
			Status("That auction is gone (sold or cancelled).")
			if picked then SelectNext(after) end
		end
		-- (deals: long enough for the Buy that this was made ready for)
		if search.mode == "deals" then OwnersSoon(12) end
	end })
end

PreFetch = function(d)
	if d.mine then Status("That is your own auction (cancel it on the Auctions page).") return end
	if Q.Busy() and Q.OnlyOwners() then Q.Clear() end
	if search.sniping or Q.Busy() or not AHOpen() then return end
	Fetch(d, true)
	if d.fetching then Status("Getting that auction ready...") end
end

SA.ReadyAgain = function()
	local d = pages.search and pages.search.list and pages.search.list.selected
	if d and not d.mine and not d.fetching and not Q.Busy() and AHOpen() and not search.sniping then Fetch(d, true) end
end

-- deals: after a buy (or a gone auction), the top line is selected and made ready, so the next Buy is one click too
SelectTop = function()
	if search.mode ~= "deals" or search.sniping then return end
	local list = pages.search.list
	for _, d in ipairs(list.data) do
		if not d.mine then
			list.selected = d
			list:Update()
			PreFetch(d)
			return
		end
	end
end

-- deals: the picked auction was gone, so the one that came after it in the list is picked and made ready
SelectNext = function(after)
	if search.mode ~= "deals" or search.sniping then return end
	local still = {}
	for _, d in ipairs(search.results) do still[d] = true end
	for _, d in ipairs(after) do
		if still[d] and not d.mine then
			pages.search.list.selected = d
			pages.search.list:Update()
			PreFetch(d)
			return
		end
	end
	SelectTop()
end

-- A search by name (plain or with filters) asks before it buys: a small window with the item and what it costs.
-- Deals and the sniper buy at once (there the click has to be quick).
local confirm
local function ConfirmBuy(d, go)
	if not confirm then
		confirm = CreateFrame("Frame", "ShaggyAuctionsConfirm", UIParent)
		confirm:SetSize(340, 132)
		confirm:SetPoint("CENTER", 0, 120)
		confirm:SetFrameStrata("DIALOG")
		confirm:SetToplevel(true)
		confirm:EnableMouse(true)
		confirm:SetMovable(true)
		confirm:RegisterForDrag("LeftButton")
		confirm:SetScript("OnDragStart", confirm.StartMoving)
		confirm:SetScript("OnDragStop", confirm.StopMovingOrSizing)
		SA.Plain("window", confirm)
		Skinnable("window", confirm)
		tinsert(UISpecialFrames, "ShaggyAuctionsConfirm")
		confirm.head = Text(confirm, "head")
		confirm.head:SetPoint("TOPLEFT", 16, -14)
		confirm.head:SetText("Buy this auction?")
		confirm.item = CreateFrame("Button", nil, confirm)
		confirm.item:SetPoint("TOPLEFT", 14, -36)
		confirm.item:SetPoint("RIGHT", -14, 0)
		confirm.item:SetHeight(34)
		confirm.icon = confirm.item:CreateTexture(nil, "ARTWORK")
		confirm.icon:SetSize(32, 32)
		confirm.icon:SetPoint("LEFT", 2, 0)
		confirm.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		confirm.name = Text(confirm.item)
		confirm.name:SetPoint("LEFT", confirm.icon, "RIGHT", 8, 0)
		confirm.name:SetPoint("RIGHT", -2, 0)
		confirm.name:SetHeight(32)
		confirm.item:SetScript("OnEnter", function(self)
			if not confirm.d or not confirm.d.link then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetHyperlink(confirm.d.link)
			GameTooltip:Show()
		end)
		confirm.item:SetScript("OnLeave", function() GameTooltip:Hide() end)
		confirm.cost = Text(confirm)
		confirm.cost:SetPoint("TOPLEFT", 16, -76)
		confirm.cost:SetPoint("RIGHT", -16, 0)
		confirm.buy = Button(confirm, "Buy", 110, function()
			local dd, fn = confirm.d, confirm.go
			confirm:Hide()
			if dd and fn then fn(dd) end
		end)
		confirm.buy:SetPoint("BOTTOMRIGHT", confirm, "BOTTOM", -4, 12)
		confirm.cancel = Button(confirm, CANCEL or "Cancel", 110, function() confirm:Hide() end)
		confirm.cancel:SetPoint("BOTTOMLEFT", confirm, "BOTTOM", 4, 12)
		confirm:SetScript("OnHide", function(self) self.d, self.go = nil, nil end)
		-- the auction house closing puts it away
		confirm:RegisterEvent("AUCTION_HOUSE_CLOSED")
		confirm:SetScript("OnEvent", function(self) self:Hide() end)
	end
	confirm:Hide()
	confirm.d, confirm.go = d, go
	local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(d.link or d.name or "")
	confirm.icon:SetTexture(texture or [[Interface\Icons\INV_Misc_QuestionMark]])
	local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
	confirm.name:SetText((color and color.hex or "") .. (d.name or "?") .. "|r" .. ((d.count or 1) > 1 and ("  x" .. d.count) or ""))
	local cost = "For " .. Money(d.buyout)
	if (d.count or 1) > 1 then cost = cost .. "   (" .. Money(d.buyout / d.count) .. " each)" end
	confirm.cost:SetText(cost)
	confirm:Show()
end

local Buy
local function BuyNow(d)
	-- (asked first: what was picked may have gone, or the search moved on, while the question stood)
	local p = pages.search
	local still = false
	for _, x in ipairs(p.list.data or {}) do if x == d then still = true break end end
	if not still then Status("That auction is gone (sold or cancelled).") return end
	if p.list.selected ~= d then p.list.selected = d p.list:Update() end
	Buy(true)
end

Buy = function(sure)
	local p = pages.search
	local d = p.list.selected
	if not d then Status("Select an auction first.") return end
	if d.mine then Status("That is your own auction (cancel it on the Auctions page).") return end
	if search.sniping then StopSniper() end
	if d.fetching then Status("Still getting that auction ready; one moment.") return end
	-- (sellers' names being looked up do not hold a buy up: that is dropped, and taken up again afterwards)
	if Q.Busy() and Q.OnlyOwners() then Q.Clear() end
	if Q.Busy() then Status("Still searching; click Buy again in a moment.") return end
	if GetMoney() < d.buyout then Status("Not enough gold.") return end
	if sure ~= true and search.mode == "name" and not search.sniped then ConfirmBuy(d, BuyNow) return end
	local i = OnGamePage(d)
	if i then
		PlaceAuctionBid("list", i, d.buyout)
		DropResult(d)
		Status("Bought " .. d.count .. " x " .. d.name .. " for " .. Money(d.buyout) .. ".")
		-- deals: the top line is selected and made ready for the next Buy
		SelectTop()
		OwnersSoon()
		return
	end
	-- not on the page the game has now: found first, then bought (this one click, this one auction)
	d.buyWhenReady = GetTime()
	Fetch(d)
end
local function BuildSearch(p)
	Label(p, "Item name", p, 0, 2)
	p.name = Edit(p, 170)
	p.name:SetPoint("TOPLEFT", 4, -16)
	p.name:SetScript("OnEnterPressed", function(self) self:ClearFocus() StartSearch("name") end)
	Label(p, "Max % of market", p, 186, 2)
	p.maxPct = Edit(p, 50)
	p.maxPct:SetPoint("TOPLEFT", 190, -16)
	local go = Button(p, "Search", 90, function() StartSearch("name") end, 25)
	go:SetPoint("TOPLEFT", 252, -13)
	local vendor = Button(p, "Vendor deals", 130, function() StartSearch("vendor") end, 25)
	vendor:SetPoint("LEFT", go, "RIGHT", 4, 0)
	local de = Button(p, "Disenchant deals", 160, function() StartSearch("disenchant") end, 25)
	de:SetPoint("LEFT", vendor, "RIGHT", 4, 0)
	p.sniper = Button(p, "Sniper", 90, function()
		if search.sniping then
			StopSniper()
			Status("Sniper stopped.")
		else
			Q.Clear()
			search.check = nil
			wipe(search.results)
			wipe(search.seen)
			ShowResults()
			search.sniping, search.snipePage = true, nil
			search.sniped = true          -- what is listed now came from the sniper: bought at once, without asking
			p.sniper:SetText("Stop")
			Status("Sniper: starting...")
		end
	end, 25)
	p.sniper:SetPoint("LEFT", de, "RIGHT", 4, 0)
	p.list = MakeList(p, "ShaggyAuctionsSearchScroll", {
		{ "Item", -62, "LEFT" }, { "Qty", 36, "RIGHT" }, { "iLvl", 38, "RIGHT" }, { "GS", 36, "RIGHT" },
		{ "Each", 134, "RIGHT", money = "unit" }, { "Buyout", 134, "RIGHT", money = "buyout" }, { "Market", 64, "RIGHT" },
		{ "Seller", 96, "LEFT" }, { "Profit", 72, "RIGHT" } }, 14, PreFetch, 7, false)
	p.list:SetHidden(6, not DB().showBuyout)
	p.list.box:SetPoint("TOPLEFT", 0, -60)
	p.list.box:SetPoint("BOTTOMRIGHT", 0, 28)
	-- your gold, at the bottom left: goes down as you buy
	p.money = Text(p)
	p.money.skinSize = 20          -- (a quarter larger than the other text)
	if ShaggySkin and ShaggySkin.Font then pcall(ShaggySkin.Font, p.money, 20, true) end
	p.money:SetPoint("LEFT", p, "BOTTOMLEFT", 4, 13)
	local purse = CreateFrame("Frame", nil, p)
	local function ShowMoney() p.money:SetText(Money(GetMoney())) end
	purse:RegisterEvent("PLAYER_MONEY")
	purse:SetScript("OnEvent", ShowMoney)
	purse:SetScript("OnShow", ShowMoney)
	ShowMoney()
	local buy = Button(p, "Buy", 100, function() Buy() end)
	buy:SetPoint("BOTTOMRIGHT", 0, 2)
	p.quick = Button(p, "Quick post", 110, function() if SA.QuickPost then SA.QuickPost() end end)
	p.quick:SetPoint("RIGHT", buy, "LEFT", -6, 0)
	p.clear = Button(p, "Clear", 90, function() if SA.ClearSearch then SA.ClearSearch() end end)
	p.clear:SetPoint("RIGHT", p.quick, "LEFT", -6, 0)
	p.maxPct:SetText(DB().maxPct and tostring(DB().maxPct) or "")
end

local function FillSearch(p) p.list:Update() end

-- ---------- Sell ----------
local sell = { items = {}, checked = {}, posting = false, postedAt = 0 }

local tip = CreateFrame("GameTooltip", "ShaggyAuctionsTip", nil, "GameTooltipTemplate")
tip:SetOwner(WorldFrame, "ANCHOR_NONE")
local BoundNow
local boundCache = {} -- [bag * 100 + slot] = { link, bound }
local function Bound(bag, slot, link)
	local c = boundCache[bag * 100 + slot]
	if c and c[1] == link then return c[2] end
	local b = BoundNow(bag, slot)
	boundCache[bag * 100 + slot] = { link, b }
	return b
end
BoundNow = function(bag, slot)
	tip:ClearLines()
	tip:SetBagItem(bag, slot)
	for i = 1, tip:NumLines() do
		local fs = _G["ShaggyAuctionsTipTextLeft" .. i]
		local t = fs and fs:GetText()
		if t and (t == ITEM_SOULBOUND or t == ITEM_BIND_QUEST or t == ITEM_CONJURED or t == ITEM_BIND_TO_ACCOUNT
			or t == ITEM_ACCOUNTBOUND or t == ITEM_BNETACCOUNTBOUND) then
			return true
		end
	end
	return false
end

-- Settings(key) is for changing an item's settings; Saved(key) only reads them (no empty entry is saved
-- for every item looked at)
local function Settings(key)
	local db = DB()
	local s = db.items[key]
	if type(s) ~= "table" then
		s = {}
		db.items[key] = s
	end
	return s
end
local NOTHING = {}
local function Saved(key) return DB().items[key] or NOTHING end

-- suggested price per item, and why
local function Suggest(it)
	local s = Saved(it.key)
	local db = DB()
	local undercut = s.undercut or db.undercut
	local floorPct = s.floor or db.floor
	local m = Market(it.id)
	local low = lowest[it.name]
	if not low or time() - low.at > 1800 then
		return s.price, "not checked"
	end
	if low.others == false then
		-- (yours are the only ones there: the new one goes beside them)
		if low.mine then return floor(low.mine), "only you are selling it: your own price" end
		if m then return floor(m * db.noComp / 100), "none listed: " .. db.noComp .. "% of market" end
		return s.price, "none listed"
	end
	if low.mine and low.mine <= low.others then
		return floor(low.mine), "you are lowest: your own price"
	end
	local price = floor(low.others - undercut)
	if m and price < m * floorPct / 100 then
		return nil, "too low: lowest is " .. floor(low.others / m * 100 + 0.5) .. "% of market"
	end
	return max(price, 1), "lowest " .. Money(low.others) .. " - undercut"
end

local function ScanBags()
	local items, order = {}, {}
	for bag = 0, 4 do
		for slot = 1, GetContainerNumSlots(bag) do
			local link = GetContainerItemLink(bag, slot)
			if link then
				local _, count = GetContainerItemInfo(bag, slot)
				local key = KeyOf(link)
				local it = items[key]
				if it then
					it.count = it.count + (count or 1)
				elseif not Bound(bag, slot, link) then
					local name, _, _, _, _, _, _, maxStack = GetItemInfo(link)
					if name then
						it = { key = key, id = ItemID(link), link = link, name = name, count = count or 1, bag = bag, slot = slot, maxStack = maxStack or 1 }
						items[key] = it
						tinsert(order, it)
					end
				end
			end
		end
	end
	return order
end

local function SellRows()
	local out = {}
	local ignore = DB().ignore
	for _, it in ipairs(sell.items) do
		local m = Market(it.id)
		local price, why = Suggest(it)
		it.price, it.why = price, why
		if ignore[it.key] then
			tinsert(out, { it = it, link = it.link, name = it.name, ignored = true,
				cells = { "|cff707070" .. it.name .. "|r", "|cff707070" .. it.count .. "|r", "|cff707070" .. (m and MoneyText(m) or "") .. "|r", "|cff707070ignored|r" },
				sort = { it.name, it.count, m or 0, -1 } })
		else
			tinsert(out, { it = it, link = it.link, name = it.name,
				cells = { ItemText(it.link, it.name), it.count, Money(m), price and Money(price) or "|cff999999" .. (why == "not checked" and "?" or "-") .. "|r" },
				sort = { it.name, it.count, m or 0, price or 0 } })
		end
	end
	return out
end

local function Selected() local p = pages.sell return p and p.list.selected and p.list.selected.it end

local function StackPlan(it)
	local s = Saved(it.key)
	local size = min(tonumber(s.stack or "") or it.maxStack, it.maxStack, it.count)
	size = max(size, 1)
	local most = floor(it.count / size)
	local stacks = min(tonumber(s.stacks or "") or most, most)
	return size, max(stacks, 1)
end

-- what the auction house asks for posting (its deposit, which comes back if it sells): a part of what a vendor pays for the
-- item, for every 12 hours. 15%, or 75% at the goblins' auction houses; ChromieCraft asks a tenth of that. nil: not known
local GOBLINS = { ["Stranglethorn Vale"] = true, ["Tanaris"] = true, ["Winterspring"] = true }
local function PostingCost(it, size, stacks, duration)
	local vendor = it and select(11, GetItemInfo(it.link or it.id))
	if not vendor then return nil end
	local learned = DB().depositPart
	local part = learned and learned[GetRealZoneText() or ""] or GOBLINS[GetRealZoneText() or ""] and 0.75 or 0.15
	local tenth = SA.DepositFixOn() and (tonumber(DB().depositPct) or 10) / 100 or 1
	-- (each stack is an auction of its own, and none costs less than a silver, or a tenth of that)
	local one = max(floor(100 * tenth + 0.5), floor(vendor * size * part * 2 ^ ((duration or 3) - 1) * tenth + 0.001))
	return one * stacks
end
SA.PostingCost = PostingCost
-- with an item in the game's own sell slot the game says which of the two it is here: kept for this place
local function LearnPart(it, count, duration)
	local vendor = select(11, GetItemInfo(it.link or it.id))
	local full = CalculateAuctionDeposit and CalculateAuctionDeposit(duration, count)
	-- (a cheap item says nothing: its deposit is rounded)
	if not vendor or not full or vendor * count < 1000 or full <= 0 then return end
	local part = full / (vendor * count * 2 ^ (duration - 1))
	local db = DB()
	db.depositPart = db.depositPart or {}
	db.depositPart[GetRealZoneText() or ""] = part > 0.4 and 0.75 or 0.15
end
local function CostWords(it, size, stacks, duration)
	local cost = PostingCost(it, size, stacks, duration)
	return cost and "Price to post:  " .. Money(cost) or ""
end

local function ShowCost()
	local p, it = pages.sell, Selected()
	if not it then p.deposit:SetText("") return end
	local size, stacks = StackPlan(it)
	p.deposit:SetText(CostWords(it, size, stacks, Saved(it.key).duration or DB().duration))
end

local function ShowSelected()
	local p = pages.sell
	local it = Selected()
	p.loading = true
	if not it then
		p.title:SetText("Select an item on the left.")
		for _, e in ipairs({ p.price, p.undercut, p.stack, p.stacks, p.floor }) do e:SetText("") end
		p.deposit:SetText("")
		p.why:SetText("")
		p.loading = false
		return
	end
	local s = Saved(it.key)
	local db = DB()
	p.title:SetText(ItemText(it.link, it.name) .. "  |cff999999(" .. it.count .. " in bags)|r")
	local price, why = Suggest(it)
	p.price:SetText(MoneyText(s.manual or price))
	p.undercut:SetText(MoneyText(s.undercut or db.undercut))
	local size, stacks = StackPlan(it)
	p.stack:SetText(tostring(size))
	p.stacks:SetText(tostring(stacks))
	p.floor:SetText(tostring(s.floor or db.floor))
	p.duration:Refresh()
	p.why:SetText(s.manual and "your own price (clear the box to use the suggestion)" or (why or ""))
	local m = Market(it.id)
	p.market:SetText(m and ("Market value: " .. Money(m)) or "Market value: unknown (scan first)")
	ShowCost()
	p.loading = false
end

local function NextToPost()
	local ignore = DB().ignore
	for _, d in ipairs(pages.sell.list.data) do
		local it = d.it
		local s = Saved(it.key)
		local low = lowest[it.name]
		if ignore[it.key] then
			-- shift-clicked to keep: Post all leaves it alone
		elseif not sell.checked[it.key] and (not low or time() - low.at > 1800) then return it, "check" end
		local price = s.manual or Suggest(it)
		if not ignore[it.key] and price and not sell.checked[it.key .. ";posted"] then return it, "post" end
	end
	return nil
end

local function RefreshSell(keepSel)
	local p = pages.sell
	if not p then return end
	local sel = Selected()
	p.list:Set(SellRows(), true)
	if keepSel and sel then
		for _, d in ipairs(p.list.data) do if d.it.key == sel.key then p.list.selected = d end end
		if p.list.selected and p.list.selected.it.key ~= sel.key then p.list.selected = nil end
	end
	p.list:Update()
	ShowSelected()
	local it, what = NextToPost()
	p.postAll:SetText(it and (what == "check" and "Check: " or "Post: ") .. it.name:sub(1, 16) or "Post all (done)")
end

local function Check(it, after)
	sell.checked[it.key] = true
	Status("Checking the price of " .. it.name .. "...")
	PriceCheck(it.name, it.key, function(others)
		Status(it.name .. ": " .. (others and ("lowest other " .. Money(others)) or "nobody else is selling it") .. ".")
		RefreshSell(true)
		if after then after() end
	end)
end

-- o (optional, from the post box): { price = each, size = stack size, stacks = number of stacks, duration = 1-3 }
local function Post(it, o)
	if sell.posting and GetTime() - sell.postedAt < (sell.wait or 2) then Status("Still posting; one moment.") return false end
	if Q.Busy() then Status("Still checking prices; one moment.") return false end
	local s = Settings(it.key)
	local db = DB()
	local price = o and o.price or s.manual or Suggest(it)
	if not price then Status(it.name .. ": no price (" .. (it.why or "check it first") .. "). Type one to post anyway.") return false end
	local size, stacks = StackPlan(it)
	if o then
		size = max(1, min(floor(o.size or size), it.maxStack, it.count))
		stacks = max(1, min(floor(o.stacks or stacks), floor(it.count / size)))
		-- the box's stack size and duration are kept for next time
		s.stack, s.duration = size, o.duration or s.duration
	end
	-- find a stack of it in the bags (it may have moved)
	local bag, slot
	for b = 0, 4 do
		for sl = 1, GetContainerNumSlots(b) do
			if KeyOf(GetContainerItemLink(b, sl)) == it.key then bag, slot = b, sl break end
		end
		if bag then break end
	end
	if not bag then Status(it.name .. " is no longer in your bags.") return false end
	ClearCursor()
	if GetAuctionSellItemInfo() then ClickAuctionSellItemButton() ClearCursor() end
	PickupContainerItem(bag, slot)
	ClickAuctionSellItemButton()
	ClearCursor()
	if not GetAuctionSellItemInfo() then Status("The game did not take " .. it.name .. " (open the Auctions tab once and try again).") return false end
	local buyout = price * size
	local bid = max(1, floor(buyout * (db.bid or 90) / 100))
	local duration = s.duration or db.duration
	pcall(LearnPart, it, size * stacks, duration)
	StartAuction(bid, buyout, duration, size, stacks)
	s.price = price
	sell.posting, sell.postedAt, sell.wait = true, GetTime(), stacks > 1 and 30 or 2
	sell.checked[it.key .. ";posted"] = true
	Status("Posted " .. stacks .. " x " .. size .. " " .. it.name .. " at " .. Money(price) .. " each.")
	-- on the Search page, each new auction is added to the list (no new search) once the game says it was
	-- created ("Auction created.", or the count while posting several), so a post the game refused never shows
	if page == "search" and pages.search and #search.results > 0 then
		sell.pending = { it = it, size = size, price = price, buyout = buyout, stacks = stacks, added = 0, said = 0, made = 0,
			at = GetTime() }
	else
		sell.pending = nil
	end
	return true
end

-- a posted auction the game confirmed: added to the Search list
local function PostConfirmed()
	local pp = sell.pending
	if not pp then return end
	if GetTime() - pp.at > 120 then sell.pending = nil return end
	local want = min(max(pp.said, pp.made), pp.stacks)
	local me, it = Me(), pp.it
	while pp.added < want do
		pp.added = pp.added + 1
		tinsert(search.results, ResultRow({ link = it.link, name = it.name, count = pp.size, buyout = pp.buyout, unit = pp.price,
			owner = me, mine = true, query = it.name }))
	end
	if pp.added >= pp.stacks then sell.pending = nil end
	local old = lowest[it.name]
	if old then old.mine = min(pp.price, old.mine or pp.price) end
	if pages.search and frame and frame:IsShown() and page == "search" then ShowResults(true) end
end
SA.PostConfirmed = PostConfirmed

-- Quick post (Search page): the item searched for (or the selected line), from your bags, at the Sell price
-- the post box (Quick post): the item, buyout for a stack and per item, stacks, duration, Post / Close
local box
local function BoxCost()
	if not box.it then return end
	box.cost:SetText(CostWords(box.it, max(1, tonumber(box.size:GetText() or "") or 1), max(1, tonumber(box.stacks:GetText() or "") or 1), box.dur))
end
local function BoxUpdate(from)
	if box.loading then return end
	box.loading = true
	local size = max(1, tonumber(box.size:GetText() or "") or 1)
	if from == "buyout" then
		local v = ParseMoney(box.buyout:GetText())
		if v then box.each:SetText(MoneyText(v / size)) end
	else
		local v = ParseMoney(box.each:GetText())
		if v then box.buyout:SetText(MoneyText(v * size)) end
	end
	box.loading = false
	BoxCost()
end

local function BuildBox()
	box = CreateFrame("Frame", "ShaggyAuctionsPostBox", frame)
	box:SetSize(300, 284)
	box:SetPoint("CENTER", frame, "CENTER", 0, 0)
	box:SetFrameLevel(frame:GetFrameLevel() + 40)
	box:EnableMouse(true)
	box:Hide()
	SA.Plain("window", box)
	Skinnable("window", box)
	tinsert(UISpecialFrames, "ShaggyAuctionsPostBox")
	box.title = Text(box, "head", "CENTER")
	box.title:SetPoint("TOP", 0, -16)
	box.title:SetWidth(270)
	box.why = Text(box, "small", "CENTER")
	box.why:SetPoint("TOP", box.title, "BOTTOM", 0, -4)
	box.why:SetWidth(270)
	box.why:SetTextColor(0.7, 0.7, 0.7)
	local function Row(label, y)
		local l = Text(box, nil)
		l:SetPoint("TOPLEFT", 18, y)
		l:SetText(label)
	end
	Row("Auction buyout:", -62)
	box.buyout = Edit(box, 130, function() BoxUpdate("buyout") end)
	box.buyout:SetPoint("TOPRIGHT", -20, -58)
	Row("Per item:", -90)
	box.each = Edit(box, 130, function() BoxUpdate("each") end)
	box.each:SetPoint("TOPRIGHT", -20, -86)
	box.stacks = Edit(box, 50, function(self)
		if box.loading then return end
		local v = tonumber(self:GetText() or "")
		if v and box.it and v > floor(box.it.count / max(1, tonumber(box.size:GetText() or "") or 1)) then
			box.loading = true
			self:SetText(tostring(floor(box.it.count / max(1, tonumber(box.size:GetText() or "") or 1))))
			box.loading = false
		end
		BoxCost()
	end)
	box.stacks:SetPoint("TOPLEFT", 24, -122)
	local of = Text(box, nil, "CENTER")
	of:SetPoint("TOP", 0, -126)
	of:SetText("stacks of")
	box.size = Edit(box, 50, function(self)
		if box.loading or not box.it then return end
		local v = tonumber(self:GetText() or "")
		if v and v > min(box.it.maxStack, box.it.count) then
			box.loading = true
			self:SetText(tostring(min(box.it.maxStack, box.it.count)))
			box.loading = false
		end
		-- no more stacks than this size allows
		local size = max(1, tonumber(self:GetText() or "") or 1)
		local most = max(1, floor(box.it.count / size))
		if (tonumber(box.stacks:GetText() or "") or 0) > most then box.stacks:SetText(tostring(most)) end
		BoxUpdate("each")
	end)
	box.size:SetPoint("TOPRIGHT", -26, -122)
	-- the most stacks at this stack size; when that is already filled in, stacks of 1 (as many stacks as items)
	box.maxStacks = Button(box, "Max", 60, function()
		if not box.it then return end
		local size = max(1, tonumber(box.size:GetText() or "") or 1)
		local most = max(1, floor(box.it.count / size))
		if size > 1 and (tonumber(box.stacks:GetText() or "") or 0) >= most then
			size, most = 1, box.it.count
			box.size:SetText("1")
		end
		box.stacks:SetText(tostring(most))
		BoxUpdate("each") -- the buyout for a stack follows the stack size (text set here does not count as typing)
	end)
	box.maxStacks:SetPoint("TOP", box.stacks, "BOTTOM", 0, -2)
	-- the biggest stack size, and as many stacks of it as you have
	box.maxSize = Button(box, "Max", 60, function()
		if not box.it then return end
		local size = max(1, min(box.it.maxStack, box.it.count))
		box.size:SetText(tostring(size))
		box.stacks:SetText(tostring(max(1, floor(box.it.count / size))))
		BoxUpdate("each")
	end)
	box.maxSize:SetPoint("TOP", box.size, "BOTTOM", 0, -2)
	Row("Duration:", -186)
	box.duration = Dropdown(box, 120, DURATIONS, function() return box.dur or 3 end, function(v) box.dur = v BoxCost() end)
	box.duration:SetPoint("TOPRIGHT", -20, -182)
	box.cost = Text(box, nil)
	box.cost:SetPoint("TOPLEFT", 18, -214)
	local post = Button(box, "Post", 110, function()
		local it = box.it
		if not it then return end
		local each = ParseMoney(box.each:GetText())
		if not each or each < 1 then Status("Type a price first.") return end
		sell.checked[it.key .. ";posted"] = nil
		if Post(it, { price = each, size = tonumber(box.size:GetText() or ""), stacks = tonumber(box.stacks:GetText() or ""), duration = box.dur }) then
			box:Hide()
		end
	end)
	post:SetPoint("BOTTOMLEFT", 20, 16)
	local close = Button(box, "Close", 110, function() box:Hide() end)
	close:SetPoint("BOTTOMRIGHT", -20, 16)
end

-- the price the post box opens with: under the auction that is selected in the results, or else under the lowest there is.
-- (Beside your own when that is the one. With nobody to undercut it is the Sell page's price for the item.)
local function QuickPrice(it, d)
	local s = Saved(it.key)
	local undercut = s.undercut or DB().undercut
	local low = lowest[it.name]
	local from, what
	if d and d.unit then
		if d.mine then return floor(d.unit), "the same as your selected auction" end
		from, what = d.unit, "selected "
	elseif low and time() - low.at <= 1800 and low.others then
		if low.mine and low.mine <= low.others then return floor(low.mine), "you are lowest: your own price" end
		from, what = low.others, "lowest "
	else
		local price, why = Suggest(it)
		if s.manual then return s.manual, "your own price from the Sell page" end
		return price, why
	end
	local m = Market(it.id)
	return max(1, floor(from - undercut)), what .. Money(from) .. " - undercut" .. (m and (" (%d%% of market)"):format(from / m * 100 + 0.5) or "")
end

local function OpenBox(it, d)
	if not box then BuildBox() end
	local s = Saved(it.key)
	local db = DB()
	box.it = it
	box.loading = true
	box.title:SetText(ItemText(it.link, it.name) .. "  |cff999999(" .. it.count .. ")|r")
	local price, why = QuickPrice(it, d)
	box.why:SetText(why or "")
	local size, stacks = StackPlan(it)
	box.size:SetText(tostring(size))
	box.stacks:SetText(tostring(stacks))
	box.each:SetText(MoneyText(price))
	box.buyout:SetText(price and MoneyText(price * size) or "")
	box.dur = s.duration or db.duration
	box.duration:Refresh()
	box.loading = false
	BoxCost()
	box:Show()
end

function SA.QuickPost()
	local p = pages.search
	local d = p.list.selected
	local current = false
	for _, r in ipairs(search.results) do if r == d then current = true break end end
	local name = current and d.name or nil
	if not name then
		-- what was typed; if every result is the same item and it matches what was typed, that item
		local typed = p.name:GetText() or ""
		for _, r in ipairs(search.results) do
			if name == nil then name = r.name elseif name ~= r.name then name = false break end
		end
		if not name or typed == "" or not name:lower():find(typed:lower(), 1, true) then name = typed end
	end
	if name == "" then Status("Search for an item first.") return end
	sell.items = ScanBags()
	local it, partial, count = nil, nil, 0
	for _, x in ipairs(sell.items) do
		if x.name:lower() == name:lower() then it = x break end
		if x.name:lower():find(name:lower(), 1, true) then partial, count = x, count + 1 end
	end
	if not it and count == 1 then it = partial end
	if not it and count > 1 then Status("Several items in your bags match \"" .. name .. "\": select a line first.") return end
	if not it then Status("No " .. name .. " in your bags to sell.") return end
	-- the Sell page's ignore list only applies to Post all there; posting from here is a choice made on purpose
	if current and d.unit and d.name == it.name then OpenBox(it, d) return end
	local low = lowest[it.name]
	if not low or time() - low.at > 1800 then
		Status("Checking the price of " .. it.name .. "...")
		PriceCheck(it.name, it.key, function(others)
			Status(it.name .. ": " .. (others and ("lowest other " .. Money(others)) or "nobody else is selling it") .. ".")
			if frame:IsShown() and page == "search" then OpenBox(it) end
		end)
		return
	end
	OpenBox(it)
end

function SA.ClearSearch()
	StopSniper()
	Q.Clear()
	search.check = nil
	wipe(search.results)
	wipe(search.seen)
	local p = pages.search
	p.name:SetText("")
	p.name:ClearFocus()
	p.list.selected = nil
	ShowResults()
	if box then box:Hide() end
	Status("")
end

local function BuildSell(p)
	p.list = MakeList(p, "ShaggyAuctionsSellScroll", {
		{ "Item", 90, "LEFT" }, { "Have", 40, "RIGHT" }, { "Market", 86, "RIGHT" }, { "Price", 86, "RIGHT" } },
		16, function() ShowSelected() end, 1, false)
	p.list.box:SetPoint("TOPLEFT", 0, -20)
	p.list.box:SetPoint("BOTTOMRIGHT", -262, 28)
	-- shift-click a line: keep that item (Post all skips it); shift-click again to sell it again
	p.list.onShift = function(d)
		local ignore = DB().ignore
		if ignore[d.it.key] then
			ignore[d.it.key] = nil
			Status(d.it.name .. ": back on the list for Post all.")
		else
			ignore[d.it.key] = true
			Status(d.it.name .. ": ignored; Post all will skip it (shift-click again to undo).")
		end
		RefreshSell(true)
	end
	local panel = CreateFrame("Frame", nil, p)
	panel:SetPoint("TOPLEFT", p.list.box, "TOPRIGHT", 6, 0)
	panel:SetPoint("BOTTOMRIGHT", 0, 28)
	Backdrop(panel)
	p.title = Text(panel, "head")
	p.title:SetPoint("TOPLEFT", 8, -8)
	p.title:SetWidth(240)
	p.market = Text(panel, "small")
	p.market:SetPoint("TOPLEFT", 8, -28)
	local function Field(label, y, w, key, parse)
		Label(panel, label, panel, 8, y)
		local e = Edit(panel, w, function(self)
			if p.loading then return end
			local it = Selected()
			if not it then return end
			local s = Settings(it.key)
			local v = parse(self:GetText())
			if key == "manual" then s.manual = v else s[key] = v end
			sell.checked[it.key .. ";posted"] = nil
			local price = Suggest(it)
			p.why:SetText(s.manual and "your own price (clear the box to use the suggestion)" or (it.why or ""))
			if key ~= "manual" and not s.manual then
				p.loading = true
				p.price:SetText(MoneyText(price))
				p.loading = false
			end
			ShowCost()
		end)
		e:SetPoint("TOPLEFT", panel, "TOPLEFT", 128, y + 4)
		return e
	end
	local num = function(t) return tonumber(t) end
	p.price = Field("Price each", -52, 110, "manual", ParseMoney)
	p.why = Text(panel, "small")
	p.why:SetPoint("TOPLEFT", 8, -70)
	p.why:SetWidth(240)
	p.why:SetTextColor(0.7, 0.7, 0.7)
	p.undercut = Field("Undercut by", -92, 110, "undercut", ParseMoney)
	p.floor = Field("Min % of market", -116, 50, "floor", num)
	p.stack = Field("Stack size", -140, 50, "stack", num)
	p.stacks = Field("Number of stacks", -164, 50, "stacks", num)
	Label(panel, "Duration", panel, 8, -190)
	p.duration = Dropdown(panel, 120, DURATIONS,
		function() local it = Selected() return it and (Saved(it.key).duration or DB().duration) or DB().duration end,
		function(v)
			local it = Selected()
			if not it then return end
			Settings(it.key).duration = v
			ShowSelected()
		end)
	p.duration:SetPoint("TOPLEFT", 124, -186)
	p.deposit = Text(panel, "small")
	p.deposit:SetPoint("TOPLEFT", 8, -218)
	local check = Button(panel, "Check price", 110, function()
		local it = Selected()
		if it then Check(it) end
	end)
	check:SetPoint("BOTTOMLEFT", 8, 8)
	check:SetPoint("RIGHT", panel, "RIGHT", -8, 0)
	-- Post: the selected item, on the bar under the list (Post all is at the other end)
	p.post = Button(p, "Post", 140, function()
		local it = Selected()
		if not it then Status("Select an item first (click it, or shift-click it in your bags).") return end
		if Post(it) then RefreshSell(true) end
	end)
	p.post:SetPoint("BOTTOMRIGHT", 0, 2)
	p.postAll = Button(p, "Post all", 180, function()
		local it, what = NextToPost()
		if not it then Status("Everything is posted or has no price.") return end
		for _, d in ipairs(p.list.data) do if d.it == it then p.list.selected = d end end
		if what == "check" then Check(it) else if Post(it) then RefreshSell(true) end end
	end)
	p.postAll:SetPoint("BOTTOMLEFT", 0, 2)
	local rescan = Button(p, "Refresh bags", 100, function()
		sell.items = ScanBags()
		RefreshSell(true)
	end)
	rescan:SetPoint("LEFT", p.postAll, "RIGHT", 4, 0)
	local hint = Text(p, "small")
	hint:SetPoint("LEFT", rescan, "RIGHT", 8, 0)
	hint:SetPoint("RIGHT", p.post, "LEFT", -8, 0)
	hint:SetHeight(30) -- room for two lines
	hint:SetText("Post all: one item per click. Shift-click a line to ignore it.")
	local reset = Button(panel, "Use suggestion", 110, function()
		local it = Selected()
		if not it then return end
		Settings(it.key).manual = nil
		ShowSelected()
	end)
	reset:SetPoint("BOTTOMLEFT", check, "TOPLEFT", 0, 4)
	reset:SetPoint("RIGHT", panel, "RIGHT", -8, 0)
end

local function FillSell(p)
	sell.items = ScanBags()
	RefreshSell(true)
end

-- ---------- My auctions ----------
local TIME_LEFT = { "< 30 min", "30 min - 2 h", "2 - 12 h", "12 - 48 h" }

local function OwnedRows()
	local out = {}
	for i = 1, GetNumAuctionItems("owner") do
		local name, _, count, _, _, _, minBid, _, buyout, bid, _, _, saleStatus = GetAuctionItemInfo("owner", i)
		if name then
			local link = GetAuctionItemLink("owner", i)
			count = count or 1
			local unit = buyout and buyout > 0 and buyout / count or nil
			local low = lowest[name]
			local state
			if saleStatus == 1 then state = "|cff40ff40Sold|r"
			elseif bid and bid > 0 then state = "has a bid"
			elseif not low or time() - low.at > 1800 then state = "not checked"
			elseif low.others == false then state = "only you"
			elseif unit and low.others < unit then state = "|cffff4040Undercut|r"
			else state = "lowest" end
			tinsert(out, { index = i, link = link, name = name, unit = unit, undercut = state == "|cffff4040Undercut|r",
				count = count, buyout = buyout or 0, sold = saleStatus == 1,
				cells = { ItemText(link, name), count, Money(unit), low and low.others and Money(low.others) or "", state,
					TIME_LEFT[GetAuctionItemTimeLeft("owner", i) or 0] or "" },
				sort = { name, count, unit or 0, low and low.others or 0, state, GetAuctionItemTimeLeft("owner", i) or 0 } })
		end
	end
	return out
end

local function FillAuctions(p)
	p.list:Set(OwnedRows(), true)
	local n = 0
	for _, d in ipairs(p.list.data) do if d.undercut then n = n + 1 end end
	p.cancel:SetText(n > 0 and ("Cancel undercut (" .. n .. ")") or "Cancel undercut")
end

local function BuildAuctions(p)
	p.list = MakeList(p, "ShaggyAuctionsOwnedScroll", {
		{ "Item", 168, "LEFT" }, { "Qty", 42, "RIGHT" }, { "Your price", 90, "RIGHT" }, { "Others", 90, "RIGHT" },
		{ "Status", 90, "LEFT" }, { "Time left", 80, "LEFT" } }, 16, nil, 5, false)
	p.list.box:SetPoint("TOPLEFT", 0, -20)
	p.list.box:SetPoint("BOTTOMRIGHT", 0, 28)
	local check = Button(p, "Check prices", 110, function()
		local names, seen = {}, {}
		for i = 1, GetNumAuctionItems("owner") do
			local name = GetAuctionItemInfo("owner", i)
			if name and not seen[name] then seen[name] = true tinsert(names, name) end
		end
		if #names == 0 then Status("You have no auctions.") return end
		for n, name in ipairs(names) do
			PriceCheck(name, nil, function()
				Status("Checked " .. n .. " of " .. #names .. ".")
				if pages.auctions:IsShown() then FillAuctions(pages.auctions) end
			end)
		end
		Status("Checking " .. #names .. " items...")
	end)
	check:SetPoint("BOTTOMLEFT", 0, 2)
	p.cancel = Button(p, "Cancel undercut", 150, function()
		for _, d in ipairs(OwnedRows()) do
			if d.undercut then
				CancelAuction(d.index)
				Status("Cancelled " .. d.name .. ".")
				return
			end
		end
		Status("Nothing undercut (check prices first).")
	end)
	p.cancel:SetPoint("BOTTOMRIGHT", 0, 2)
	-- the highlighted auction (found again by item, size and price: the list moves after each cancel)
	local one = Button(p, "Cancel auction", 140, function()
		local d = p.list.selected
		if not d then Status("Click one of your auctions first.") return end
		if d.sold then Status("That one has sold.") return end
		local index
		for i = 1, GetNumAuctionItems("owner") do
			local name, _, count, _, _, _, _, _, buyout, _, _, _, saleStatus = GetAuctionItemInfo("owner", i)
			if name == d.name and (count or 1) == d.count and (buyout or 0) == d.buyout and saleStatus ~= 1 then
				index = i
				if i == d.index then break end
			end
		end
		if not index then Status("That auction is gone.") return end
		CancelAuction(index)
		p.list.selected = nil
		Status("Cancelled " .. d.count .. " x " .. d.name .. ".")
	end)
	one:SetPoint("RIGHT", p.cancel, "LEFT", -6, 0)
	local hint = Text(p, "small")
	hint:SetPoint("LEFT", check, "RIGHT", 8, 0)
	hint:SetPoint("RIGHT", one, "LEFT", -8, 0)
	hint:SetHeight(30) -- room for two lines
	hint:SetText("Cancel undercut: one per click. Auctions with a bid are skipped.")
end

-- ---------- Scan ----------
local FillScan -- below
local function BuildScan(p)
	p.info = Text(p, nil)
	p.info:SetPoint("TOPLEFT", 4, -8)
	p.info:SetPoint("RIGHT", p, "RIGHT", -4, 0)
	p.info:SetJustifyV("TOP")
	local go = Button(p, "Full scan", 120, function() SA.FullScan() end)
	go:SetPoint("TOPLEFT", 4, -100)
	p.paged = Button(p, "Normal scan", 130, function()
		if scan.running and scan.paged then SA.StopScan() else SA.PagedScan() end
		FillScan(p)
	end)
	p.paged:SetPoint("LEFT", go, "RIGHT", 6, 0)
	local hint = Text(p, "small")
	hint:SetPoint("TOPLEFT", 4, -136)
	hint:SetText("Settings and search filters are under Options (next to Scan).")
end

-- ---------- Options: a panel out to the side of the window ----------
local options
local CLASSES = { GetAuctionItemClasses() }
local QUALITIES = { "Any", "Poor", "Common", "Uncommon", "Rare", "Epic" }

local function BuildOptions()
	local o = CreateFrame("Frame", "ShaggyAuctionsOptions", UIParent)
	o:SetSize(310, 427)
	o:EnableMouse(true)
	o:SetToplevel(true)
	o:SetClampedToScreen(true)
	o:SetMovable(true)
	o:RegisterForDrag("LeftButton")
	o:SetScript("OnDragStart", function(self) if self.away then self:StartMoving() end end)
	o:SetScript("OnDragStop", o.StopMovingOrSizing)
	o.close = CreateFrame("Button", nil, o, "UIPanelCloseButton")
	o.close:SetPoint("TOPRIGHT", 0, 0)
	o:Hide()
	SA.Plain("window", o)
	Skinnable("window", o)
	options = o
	local db = DB()
	local fl = db.filters

	local function Head(parent, text, y)
		local h = Text(parent, "head")
		h:SetPoint("TOPLEFT", 14, y)
		h:SetText(text)
	end
	-- the settings are in smaller letters than the rest, so that their words fit in the scrolling box
	local function Small(fs)
		fs.skinSize = 13
		if SA.skin then pcall(SA.skin, "text", fs, true) end
	end
	local function Check(parent, label, get, set, y)
		local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
		c:SetSize(24, 24)
		c:SetPoint("TOPLEFT", 10, y)
		local fs = Text(c, nil)
		if parent ~= o then Small(fs) end
		fs:SetPoint("LEFT", c, "RIGHT", 2, 0)
		fs:SetText(label)
		c:SetScript("OnShow", function(self) self:SetChecked(get()) end)
		c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
		c:SetChecked(get())
		return c
	end

	-- search filters (top)
	Head(o, "Search filters", -14)
	local sub
	Label(o, "Category", o, 14, -40)
	local cats = { "Any" }
	for _, c in ipairs(CLASSES) do tinsert(cats, c) end
	local cat = Dropdown(o, 150, cats, function() return (fl.class or 0) + 1 end, function(v)
		fl.class = v > 1 and v - 1 or nil
		fl.subclass, fl.slot = nil, nil
		sub:Refresh()
	end)
	cat:SetPoint("TOPRIGHT", -16, -34)
	Label(o, "Subcategory", o, 14, -68)
	-- the subcategory list follows the category; it is filled in when opened. Those with slots (Miscellaneous,
	-- Cloth, Leather ...) have them in a list beside them. A line is { sub = the game's subcategory, names = its slots,
	-- places = their places in the game's list }
	local ARMOR, ARMOR_MISC = 2, 1
	local subs, lines = { "Any" }, { {} }
	-- the slots of a subcategory: names, and their places in the game's list (it gives a name and whether to show it)
	local function Slots(class, i)
		local names, places = {}, {}
		if not GetAuctionInvTypes then return names, places end
		local t = { n = select("#", GetAuctionInvTypes(class, i)), GetAuctionInvTypes(class, i) }
		for k = 1, t.n, 2 do
			local name = t[k] and _G[t[k]]
			if name and t[k + 1] then tinsert(names, name) tinsert(places, (k + 1) / 2) end
		end
		return names, places
	end
	local function FillSubs()
		wipe(subs) wipe(lines)
		tinsert(subs, "Any") tinsert(lines, {})
		if not fl.class then return end
		for i, n in ipairs({ GetAuctionItemSubClasses(fl.class) }) do
			local names, places = Slots(fl.class, i)
			local line = { sub = i }
			if #names > 1 then line.names, line.places = names, places end
			tinsert(subs, n) tinsert(lines, line)
		end
	end
	local function Chosen()
		for i, line in ipairs(lines) do
			if line.sub == fl.subclass then
				for k, place in ipairs(line.places or {}) do if place == fl.slot then return i, k end end
				return i
			end
		end
		return 1
	end
	sub = Dropdown(o, 150, subs, function() return (Chosen()) end,
		function(v) fl.subclass, fl.slot = lines[v].sub, nil end,
		function(v)
			local at, k = Chosen()
			return lines[v].names, at == v and k or nil
		end,
		function(v, k) fl.subclass, fl.slot = lines[v].sub, lines[v].places[k] end)
	sub:SetPoint("TOPRIGHT", -16, -62)
	sub:HookScript("PreClick", FillSubs)
	local refreshSub = sub.Refresh
	function sub:Refresh()
		FillSubs()
		local i, k = Chosen()
		-- the button says both ("Cloth: Chest"), but of Armor's Miscellaneous only the slot (nothing else has a Finger)
		if k then
			local misc = fl.class == ARMOR and fl.subclass == ARMOR_MISC
			subs[i] = (misc and "" or subs[i] .. ": ") .. lines[i].names[k]
		end
		refreshSub(self)
	end
	Label(o, "Required level", o, 14, -96)
	local function Level(key, x)
		local e = Edit(o, 36, function(self) fl[key] = tonumber(self:GetText() or "") end)
		e:SetPoint("TOPRIGHT", x, -92)
		e:SetScript("OnShow", function(self) self:SetText(fl[key] and tostring(fl[key]) or "") end)
		e:SetText(fl[key] and tostring(fl[key]) or "")
		return e
	end
	local minL = Level("minLevel", -76)
	local dash = Text(o, nil, "CENTER")
	dash:SetPoint("TOPRIGHT", -60, -96)
	dash:SetText("-")
	local maxL = Level("maxLevel", -16)
	Label(o, "Rarity", o, 14, -124)
	-- the game's rarity numbers: Poor 0, Common 1, Uncommon 2, Rare 3, Epic 4 (that rarity or better)
	local rar = Dropdown(o, 150, QUALITIES, function() return fl.quality and fl.quality + 2 or 1 end, function(v) fl.quality = v > 1 and v - 2 or nil end)
	rar:SetPoint("TOPRIGHT", -16, -118)
	Label(o, "Seller name", o, 14, -152)
	local seller = Edit(o, 150, function(self) fl.seller = (self:GetText() or ""):match("^%s*(.-)%s*$") end)
	seller:SetPoint("TOPRIGHT", -16, -148)
	seller:SetScript("OnShow", function(self) self:SetText(fl.seller or "") end)
	seller:SetText(fl.seller or "")
	local usable = Check(o, "Usable items only", function() return fl.usable end, function(v) fl.usable = v or nil end, -172)
	local exact = Check(o, "Exact name only", function() return fl.exact end, function(v) fl.exact = v or nil end, -196)
	local go = Button(o, "Search", 130, function()
		if not AHOpen() then Print("open the auction house to search.") return end
		if page ~= "search" then page = "search" SA.Refresh() end
		StartSearch("name", nil, true)
	end)
	go:SetPoint("TOPLEFT", 16, -228)
	local reset = Button(o, "Clear filters", 130, function()
		wipe(fl)
		cat:Refresh() sub:Refresh() rar:Refresh()
		minL:SetText("") maxL:SetText("") seller:SetText("")
		usable:SetChecked(false) exact:SetChecked(false)
	end)
	reset:SetPoint("TOPRIGHT", -16, -228)

	-- settings (bottom, in a scrolling box)
	Head(o, "Settings", -266)
	local box = CreateFrame("Frame", nil, o)
	box:SetPoint("TOPLEFT", 8, -284)
	box:SetPoint("BOTTOMRIGHT", -8, 10)
	Backdrop(box)
	local scroll = CreateFrame("ScrollFrame", "ShaggyAuctionsOptionsScroll", box, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -6)
	scroll:SetPoint("BOTTOMRIGHT", -26, 6)
	local c = CreateFrame("Frame", nil, scroll)
	c:SetSize(260, 390)
	scroll:SetScrollChild(c)
	local function Num(label, key, y)
		local l = Label(c, label, c, 4, y)
		l:SetWidth(196)
		Small(l)
		local e = Edit(c, 48, function(self) local v = tonumber(self:GetText() or "") if v then DB()[key] = v end end)
		e:SetPoint("TOPRIGHT", -4, y + 4)
		e:SetScript("OnShow", function(self) self:SetText(tostring(DB()[key])) end)
		e:SetText(tostring(db[key]))
	end
	Check(c, "Open the auction house on this tab", function() return DB().autoOpen end, function(v) DB().autoOpen = v end, -2)
	Check(c, "Open bags with the auction house", function() return DB().openBags end, function(v) DB().openBags = v end, -26)
	Check(c, "Open the filters with the auction house", function() return DB().openFilters end, function(v) DB().openFilters = v and true or false end, -50)
	Check(c, "Show profit as %", function() return DB().profitPct end, function(v)
		DB().profitPct = v and true or false
		SA.RefreshProfit()
		if pages.search and pages.search.list then pages.search.list:Set(search.results, true) end
	end, -74)
	Check(c, "Show the Buyout column", function() return DB().showBuyout end, function(v)
		DB().showBuyout = v and true or false
		if pages.search and pages.search.list then pages.search.list:SetHidden(6, not v) end
	end, -98)
	Num("Undercut by (copper), new items", "undercut", -134)
	Num("Not below % of market, new items", "floor", -166)
	Num("Nobody else selling: % of market", "noComp", -198)
	Num("Starting bid: % of buyout", "bid", -230)
	Num("Disenchant deals: profit % threshold", "deProfit", -262)
	Num("Vendor deals: profit % threshold", "vendorProfit", -294)
	-- ChromieCraft charges a tenth of the game's deposit: the Auctions tab can show what is really charged
	Check(c, "ChromieCraft: show the real deposit", function() return SA.DepositFixOn() end, function(v)
		DB().depositFix = v and true or false
		if SA.DepositRefresh then SA.DepositRefresh() end
	end, -328)
	Num("Real deposit: % of the game's figure", "depositPct", -362)

	o:SetScript("OnShow", function()
		cat:Refresh() sub:Refresh() rar:Refresh()
		if not o.away and frame and frame.optionsButton then frame.optionsButton:LockHighlight() end
	end)
	o:SetScript("OnHide", function() if frame and frame.optionsButton then frame.optionsButton:UnlockHighlight() end end)
end

-- beside the ShaggyAuctions tab; away from the auction house a window of its own
local function PlaceOptions(away)
	local o = options
	o.away = away
	-- (Escape closes it when it is on its own; beside the tab it goes with the auction house)
	for i = #UISpecialFrames, 1, -1 do if UISpecialFrames[i] == "ShaggyAuctionsOptions" then tremove(UISpecialFrames, i) end end
	if away then tinsert(UISpecialFrames, "ShaggyAuctionsOptions") end
	o:StopMovingOrSizing()
	o:ClearAllPoints()
	o:SetParent(away and UIParent or frame)
	o:SetFrameStrata(away and "HIGH" or frame:GetFrameStrata())
	if away then o:SetPoint("CENTER") o.close:Show()
	else o:SetPoint("TOPLEFT", frame, "TOPRIGHT", -2, 0) o.close:Hide() end
end

function SA.ToggleOptions()
	if not options then BuildOptions() end
	local away = not (AHOpen() and frame and frame:IsShown())
	if options:IsShown() and options.away == away then options:Hide() return end
	PlaceOptions(away)
	options:Show()
	if not away then frame.optionsButton:LockHighlight() end
end

FillScan = function(p)
	local db = DB()
	local last = db.lastScan and (date("%m/%d %H:%M", db.lastScan)) or "never"
	local _, canAll = CanSendAuctionQuery()
	local state
	if scan.running and scan.paged then
		state = "Normal scan: page " .. (scan.page or 0) .. " of " .. ((scan.pages or 0) > 0 and scan.pages or "?") .. ", " .. scan.done .. " auctions read"
	elseif scan.running then
		-- (how many there are is not known before all of them have come)
		if not scan.reading then
			state = "Full scan: waiting for the server to send every auction, " .. floor(GetTime() - (scan.began or GetTime())) .. " s. Keep the auction house open."
		elseif scan.done >= scan.total then
			state = "Full scan: " .. scan.total .. " auctions read, looking again for the few without a name."
		else
			state = "Full scan: " .. scan.done .. " of " .. scan.total .. " auctions read."
		end
	else
		state = canAll and "A full scan is available now." or "A full scan is allowed every 15 minutes (not yet); a normal scan works any time."
	end
	local lines = {
		"Last scan: " .. last .. "   Items with a price: " .. (ShaggyPrices and ShaggyPrices.Count() or 0),
		state,
		"Both update market values (tooltips, Sell, deals). Full scan: every auction at once, every 15 minutes.",
		"Normal scan: page by page, slower, but any time. Click it again to stop.",
	}
	p.info:SetText(tconcat(lines, "\n"))
	if p.paged then p.paged:SetText(scan.running and scan.paged and "Stop" or "Normal scan") end
end

function SA.ScanShow() if frame and frame:IsShown() and page == "scan" then FillScan(pages.scan) end end

local PAGES = {
	{ "search", "Search", BuildSearch, FillSearch },
	{ "sell", "Sell", BuildSell, FillSell },
	{ "auctions", "Auctions", BuildAuctions, FillAuctions },
	{ "scan", "Scan", BuildScan, FillScan },
}

local function Refresh()
	if not frame or not frame:IsShown() then return end
	for _, b in ipairs(frame.tabs) do
		local fs = b:GetFontString()
		if b.id == page then
			b:LockHighlight()
			if fs then fs:SetTextColor(1, 1, 1) end
		else
			b:UnlockHighlight()
			if fs then fs:SetTextColor(1, 0.82, 0) end
		end
	end
	for _, pg in ipairs(PAGES) do
		if pg[1] == page then
			pages[pg[1]]:Show()
			pg[4](pages[pg[1]])
		else
			pages[pg[1]]:Hide()
		end
	end
end
SA.Refresh = Refresh

local function Build()
	-- inside the auction house frame, over Blizzard's pages (they are hidden while this tab is chosen)
	frame = CreateFrame("Frame", "ShaggyAuctionsFrame", AuctionFrame)
	frame:SetPoint("TOPLEFT", AuctionFrame, "TOPLEFT", 8, -8)
	frame:SetSize(824, 427)
	-- reach down to the tabs, so there is no open band between the window and them: the height is measured
	-- (anchoring to the tabs made the window jump when the auction house was dragged)
	frame.FitHeight = function(self)
		local top, tabTop = AuctionFrame:GetTop(), AuctionFrameTab1 and AuctionFrameTab1:GetTop()
		if top and tabTop and top - tabTop > 300 then self:SetHeight(top - tabTop - 8 + 4) end
	end
	frame:SetFrameLevel(AuctionFrame:GetFrameLevel() + 20)
	frame:EnableMouse(true)
	frame:Hide()
	-- dragging (and Ctrl + mouse wheel to scale) moves the auction house, the same as on its other tabs: passed on to
	-- whatever handles the auction house frame (the pack's window drag / MoveAnything keeps the position)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function()
		local fn = AuctionFrame:GetScript("OnDragStart")
		if fn then
			fn(AuctionFrame, "LeftButton")
		else
			AuctionFrame:SetMovable(true)
			AuctionFrame:StartMoving()
			frame.dragging = true
		end
	end)
	frame:SetScript("OnDragStop", function()
		local fn = AuctionFrame:GetScript("OnDragStop")
		if fn then
			fn(AuctionFrame)
		elseif frame.dragging then
			frame.dragging = nil
			AuctionFrame:StopMovingOrSizing()
		end
	end)
	frame:EnableMouseWheel(true)
	frame:SetScript("OnMouseWheel", function(_, dir)
		local fn = AuctionFrame:GetScript("OnMouseWheel")
		if fn and IsControlKeyDown() then fn(AuctionFrame, dir) end
	end)
	SA.Plain("window", frame)
	Skinnable("window", frame)
	-- the window is a little see-through: hide the auction house's own art and money line behind it while it shows
	local hidden = {}
	frame:SetScript("OnShow", function(self)
		self:FitHeight()
		for _, r in ipairs({ AuctionFrame:GetRegions() }) do
			if r:IsShown() then r:Hide() tinsert(hidden, r) end
		end
		for _, n in ipairs({ "AuctionFrameMoneyFrame", "AuctionFrameCloseButton" }) do
			local f = _G[n]
			if f and f:IsShown() then f:Hide() tinsert(hidden, f) end
		end
		Refresh()
		-- the options and filters with it, the first time it is seen at this visit (a setting)
		if SA.filtersDue then
			SA.filtersDue = nil
			if DB().openFilters and not (options and options:IsShown() and not options.away) then SA.ToggleOptions() end
		end
	end)
	frame:SetScript("OnHide", function()
		StopSniper()
		for _, r in ipairs(hidden) do r:Show() end
		wipe(hidden)
	end)

	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyAuctions")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)
	close:SetScript("OnClick", function() CloseAuctionHouse() end)

	frame.tabs = {}
	local prev
	for i, pg in ipairs(PAGES) do
		local b = Button(frame, pg[2], 104, function()
			StopSniper()
			page = pg[1]
			Refresh()
		end, 25)
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("TOPLEFT", 16, -38) end
		b.id = pg[1]
		frame.tabs[i] = b
		prev = b
	end
	frame.optionsButton = Button(frame, "Options", 104, function() SA.ToggleOptions() end, 25)
	frame.optionsButton:SetPoint("LEFT", prev, "RIGHT", 2, 0)
	prev = frame.optionsButton
	status = Text(frame, "small")
	status:SetPoint("LEFT", prev, "RIGHT", 10, 0)
	status:SetPoint("RIGHT", frame, "RIGHT", -34, 0)
	status:SetHeight(30)
	status:SetJustifyV("MIDDLE")

	for _, pg in ipairs(PAGES) do
		local p = CreateFrame("Frame", nil, frame)
		p:SetPoint("TOPLEFT", 14, -68)
		p:SetPoint("BOTTOMRIGHT", -14, 10)
		pages[pg[1]] = p
		pg[3](p)
		p:Hide()
	end
end

-- the tab on the auction house
local function SetupTab()
	if SA.tab or not AuctionFrame or not AuctionFrameTab_OnClick then return end
	local n = (AuctionFrame.numTabs or 3) + 1
	local tab = CreateFrame("Button", "AuctionFrameTab" .. n, AuctionFrame, "AuctionTabTemplate")
	tab:SetID(n)
	tab:SetText("ShaggyAuctions")
	tab:SetPoint("LEFT", _G["AuctionFrameTab" .. (n - 1)], "RIGHT", -15, 0)
	PanelTemplates_SetNumTabs(AuctionFrame, n)
	PanelTemplates_EnableTab(AuctionFrame, n)
	SA.tab = tab
	-- the window reaches down over the top of the tabs; while this tab is selected its art stands a little
	-- higher than the others and would show through the see-through window: trim 4 pixels off its top
	local cut = 4
	for _, piece in ipairs({ "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do
		local t = _G["AuctionFrameTab" .. n .. piece]
		local h = t and t.GetHeight and t:GetHeight()
		if h and h > cut * 2 then
			local ulx, uly, llx, lly, urx, ury, lrx, lry = t:GetTexCoord()
			local p1, rel, p2, x, y = t:GetPoint(1)
			if p1 and uly and lly then
				t:SetTexCoord(ulx, urx, uly + (lly - uly) * cut / h, lly)
				t:SetHeight(h - cut)
				-- anchored by the top: move it down; by the bottom: the bottom stays where it is
				if p1:find("TOP") then t:SetPoint(p1, rel, p2, x or 0, (y or 0) - cut) end
			end
		end
	end
	hooksecurefunc("AuctionFrameTab_OnClick", function(self, _, _, index)
		local id = index or (self and self.GetID and self:GetID())
		if id == n then
			if not frame then Build() end
			frame:Show()
		elseif frame then
			frame:Hide()
		end
	end)
end

local function ShowTab()
	SetupTab()
	if SA.tab and AHOpen() then AuctionFrameTab_OnClick(SA.tab) return true end
	return false
end

function ShaggyAuctions_Toggle()
	if not AHOpen() then
		SA.ToggleOptions()
		if options:IsShown() then Print("these are the options and filters; the rest is a tab in the auction house.") end
		return
	end
	if frame and frame:IsShown() then
		AuctionFrameTab_OnClick(AuctionFrameTab1)
	else
		ShowTab()
	end
end

-- ------------------------------------------------------------------------------------------------
-- events
-- ------------------------------------------------------------------------------------------------
local tick, elapsed = CreateFrame("Frame"), 0
tick:SetScript("OnUpdate", function(_, e)
	elapsed = elapsed + e
	if elapsed < 1 then return end
	elapsed = 0
	if sell.posting and GetTime() - sell.postedAt > (sell.wait or 2) then sell.posting = false end
	if search.sniping then SnipeStep() end
	if showPending then ShowResults() end
	if frame and frame:IsShown() and page == "scan" then FillScan(pages.scan) end
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:RegisterEvent("AUCTION_ITEM_LIST_UPDATE")
ev:RegisterEvent("AUCTION_OWNED_LIST_UPDATE")
ev:RegisterEvent("AUCTION_MULTISELL_UPDATE")
ev:RegisterEvent("AUCTION_MULTISELL_FAILURE")
ev:RegisterEvent("CHAT_MSG_SYSTEM")
ev:RegisterEvent("BAG_UPDATE")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, a, b)
	if event == "ADDON_LOADED" then
		if a == "Blizzard_AuctionUI" then SetupTab() end
	elseif event == "AUCTION_HOUSE_SHOW" then
		SA.filtersDue = true
		-- the game shows its Browse tab as the frame opens; switch a moment later
		After("open", 0, function()
			SetupTab()
			-- the auction house's own Auctions tab starts at 24 hours each time the game loads: use your default (48 hours)
			if AuctionsRadioButton_OnClick then pcall(AuctionsRadioButton_OnClick, DB().duration or 3) end
			if DB().autoOpen then ShowTab() end
		end)
		tick:Show()
		-- bags open with the auction house (and close with it, when it was this that opened them)
		if DB().openBags and OpenAllBags then
			local was = false
			for b = 0, 4 do if IsBagOpen and IsBagOpen(b) then was = true end end
			if not was then
				OpenAllBags(true)
				SA.openedBags = true
			end
		end
	elseif event == "AUCTION_HOUSE_CLOSED" then
		Hush(false)
		if SA.openedBags then
			SA.openedBags = nil
			if CloseAllBags then CloseAllBags() end
		end
		Q.Clear()
		StopSniper()
		sell.pending = nil
		sell.checked = {}
		tick:Hide() -- its once-a-second work is only for an open auction house
	elseif event == "AUCTION_ITEM_LIST_UPDATE" then
		OnListUpdate()
		FillOwners()
	elseif event == "AUCTION_OWNED_LIST_UPDATE" then
		if frame and frame:IsShown() and page == "auctions" then FillAuctions(pages.auctions) end
	elseif event == "AUCTION_MULTISELL_UPDATE" then
		if a and b and a >= b then sell.posting = false end
		if sell.pending and a then
			sell.pending.made = max(sell.pending.made, a)
			PostConfirmed()
		end
	elseif event == "CHAT_MSG_SYSTEM" then
		if sell.pending and a and ERR_AUCTION_STARTED and a == ERR_AUCTION_STARTED then
			sell.pending.said = sell.pending.said + 1
			PostConfirmed()
		end
	elseif event == "AUCTION_MULTISELL_FAILURE" then
		sell.posting = false
	elseif event == "BAG_UPDATE" then
		if frame and frame:IsShown() and page == "sell" and not sell.bagPending then
			sell.bagPending = true
			After("bags", 0.5, function()
				sell.bagPending = false
				if frame:IsShown() and page == "sell" then
					sell.items = ScanBags()
					RefreshSell(true)
				end
			end)
		end
	end
end)

-- shift-click an item anywhere: search for it (Search page) or pick it (Sell page)
if ChatEdit_InsertLink then
	hooksecurefunc("ChatEdit_InsertLink", function(text)
		if type(text) ~= "string" or not frame or not frame:IsShown() then return end
		if ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then return end -- typing in chat: leave it there
		local name = text:match("|Hitem:.-|h%[(.-)%]|h")
		if not name then return end
		if page == "search" then
			pages.search.name:SetText(name)
			pages.search.name:ClearFocus()
			StartSearch("name", true)
		elseif page == "sell" then
			local p = pages.sell
			for _, d in ipairs(p.list.data) do
				if d.name == name then
					p.list.selected = d
					p.list:Update()
					ShowSelected()
					return
				end
			end
			Status(name .. " is not in the list (soulbound or not in your bags).")
		end
	end)
end

-- a shift-click on a stack also opens the "how many?" box (split stack): while the auction house is open,
-- shift-click is for searching and picking, so the box is closed again at once
if OpenStackSplitFrame then
	hooksecurefunc("OpenStackSplitFrame", function()
		if AHOpen() and StackSplitFrame and StackSplitFrame:IsShown() then
			StackSplitFrame:Hide()
		end
	end)
end

-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
if ShaggySkin then ShaggySkin.Attach(SA) end

-- ---------- the deposit on the game's own Auctions tab ----------
-- ChromieCraft charges a tenth of the deposit the game works out, so the figure on the Auctions tab is ten times
-- too high. With the setting on (it is, on a realm called ChromieCraft, until you say otherwise) the figure shown
-- is the one really charged. Only the number on screen changes.
function SA.DepositFixOn()
	local on = DB().depositFix
	if on == nil then on = (GetRealmName() or ""):lower():find("chromie", 1, true) ~= nil end
	return on and true or false
end

local function ShowRealDeposit()
	if not SA.DepositFixOn() then return end
	-- (the ShaggyAIO pack's own module does the same: left to it while it is on)
	if type(Shaggy_ModuleIsOn) == "function" then
		local ok, on = pcall(Shaggy_ModuleIsOn, "AHDepositFix")
		if ok and on then return end
	end
	if not (AuctionFrameAuctions and AuctionsStackSizeEntry and AuctionsNumStacksEntry and CalculateAuctionDeposit and MoneyFrame_Update) then return end
	local count = (AuctionsStackSizeEntry:GetNumber() or 0) * (AuctionsNumStacksEntry:GetNumber() or 0)
	local full = CalculateAuctionDeposit(AuctionFrameAuctions.duration, count)
	if not full then return end
	local real = full * (tonumber(DB().depositPct) or 10) / 100
	-- part of a copper still costs a copper
	if real > 0 and real < 1 then real = 1 else real = floor(real) end
	MoneyFrame_Update("AuctionsDepositMoneyFrame", real)
end

-- after a change of the setting: the game works its own figure out again, and ours goes over it
function SA.DepositRefresh()
	if AuctionFrameAuctions and AuctionFrameAuctions:IsShown() and UpdateDeposit then UpdateDeposit() end
end

do
	local hooked
	local function HookDeposit()
		if hooked or not UpdateDeposit then return end
		hooked = true
		hooksecurefunc("UpdateDeposit", ShowRealDeposit)
		if AuctionFrameTab_OnClick then
			hooksecurefunc("AuctionFrameTab_OnClick", function(self) if self and self.GetID and self:GetID() == 3 then ShowRealDeposit() end end)
		end
	end
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:RegisterEvent("AUCTION_HOUSE_SHOW")
	f:SetScript("OnEvent", function() HookDeposit() end)
	HookDeposit()
end

SLASH_SHAGGYAUCTIONS1 = "/sah"
SLASH_SHAGGYAUCTIONS2 = "/shaggyauctions"
SlashCmdList.SHAGGYAUCTIONS = function() ShaggyAuctions_Toggle() end

