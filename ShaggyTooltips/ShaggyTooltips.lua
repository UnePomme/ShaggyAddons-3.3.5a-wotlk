-- ShaggyTooltips (standalone): when the ShaggyAIO pack is loaded with its own ShaggyTooltips module switched on, this copy
-- stays off (switch that module off in Shaggy_Hub to use this one)
if Shaggy_ModuleIsOn and Shaggy_ModuleIsOn("ShaggyTooltips") then return end
--[[
	ShaggyTooltips: auction prices and GearScore on tooltips (new code by Shaggy). GearScore is in GearScore.lua.
	Lines added under an item's tooltip, from the ShaggyPrices store:
	  Market value     what the item usually sells for
	  Stack of N       the whole stack at market value, when you point at a stack in your bags, loot or guild bank
	  Min buyout       the cheapest one at the last scan, and how long ago that was (off unless switched on)
	  Disenchant       about what disenchanting it gives, priced at market value, with what it gives underneath
	                   (each material, the average amount, and its value)
	  Sell Price       what a merchant pays, where the game does not show it
	  Your sales       how many you have sold at the auction house, the average price and when (from ShaggyAccounting;
	                   off unless switched on)
	  Appearance       "New appearance" on something you could wear whose look you have not collected (Transmog.lua)
	  Where from       the main source: who drops it, who sells it, which quest gives it, what makes it; Shift shows
	                   every source (the list is Sources.lua)
	/stt (or /shaggytooltips) picks which lines show, and whether they show only while Shift is held.
	Settings live in ShaggyTooltipsDB.tooltips.
]]
if ShaggyTooltips then return end
ShaggyTooltips = {}

local LINES = {
	{ key = "market", label = "Market value", tip = "What the item usually sells for at the auction house. With no price from your own faction's auction house, the other faction's on this realm is shown, with its name." },
	{ key = "minbuy", label = "Min buyout", tip = "The cheapest one at the last scan, and how long ago that was." },
	{ key = "disenchant", label = "Disenchant value", tip = "About what disenchanting it gives, priced at market value." },
	{ key = "deDetail", label = "Disenchant materials", tip = "Under the disenchant value: each material it gives, the average amount, and what that is worth." },
	{ key = "vendor", label = "Sell Price", tip = "What a merchant pays for it, where the game does not say so itself, or \"Cannot Vendor\" when none takes it." },
	{ key = "sales", label = "Your sales", tip = "How many you have sold at the auction house, at what average price, and how long ago (from ShaggyAccounting)." },
	{ key = "stack", label = "Stack totals", tip = "When you point at a stack in your bags, loot or guild bank, also show the whole stack at market value." },
	{ key = "shift", label = "Only while Shift is held", tip = "Keep tooltips short: the price lines show only while you hold Shift." },
	{ key = "source", label = "Where it comes from", tip = "Who drops the item (and how often), which vendor sells it, which quest rewards it, which chest holds it or which profession makes it. One \"Source\" line with the main source, always the last line of the tooltip; hold Shift for every source. From the list in Sources.lua." },
	{ key = "learned", label = "Mounts and pets: learned or not", tip = "An item that teaches a mount or a companion pet says whether this character has it." },
	{ key = "gs", label = "GearScore of items", tip = "An item's GearScore on its tooltip, and how it compares with what you wear in that slot." },
	{ key = "gsPlayers", label = "GearScore of players", tip = "A player's GearScore and average item level on their tooltip. It appears a moment after you point at someone close enough to inspect, and is remembered for the session." },
	{ key = "specPlayers", label = "Talents of players", tip = "A player's talent tree and points on their tooltip. Like the GearScore, it appears a moment after you point at someone close enough to inspect, and is remembered for the session." },
	{ key = "gsSheet", label = "GearScore on the inspect window", tip = "The GearScore of the player you inspect, under their model." },
	{ key = "plHealth", label = "Max health of players", tip = "A player's most health on their tooltip, and a pet's." },
	{ key = "look", label = "New appearance (transmog)", tip = "On a server with a transmog collection: an item you could wear whose look you have not collected says so. The button below asks the server what you have." },
	{ key = "lookHave", label = "... and when it is collected", tip = "Also say \"Appearance collected\" on the ones you have." },
	{ mob = true, key = "mobDrops", label = "Drops (hold Shift)", tip = "While you hold Shift: what it drops, how often, and what that is worth." },
	{ mob = true, key = "mobDamage", label = "Damage and DPS", tip = "What it hits for, before your armor, how often, and what that makes a second. Its spells are not counted." },
	{ mob = true, key = "mobLow", label = "Low health action", tip = "What it does when it is nearly dead: runs away, calls for help, or the spells it casts then, and at how much health." },
	{ mob = true, key = "mobGold", label = "Gold per kill", tip = "The coins it has, on average." },
	{ mob = true, key = "mobCan", label = "Stuns, fears, silences and so on", tip = "What it can do to you: stun, fear, silence, root, slow, disarm, interrupt, knock back and more, and the spell that does it. Hold Shift for all of its spells." },
	{ mob = true, key = "mobImmune", label = "Immunities and resistances", tip = "To which stuns, slows, fears and so on it is immune, and to which kinds of magic." },
	{ mob = true, key = "mobRep", label = "Reputation", tip = "What killing it gives or takes." },
	{ mob = true, key = "mobSkin", label = "Skinning", tip = "The skill it asks, when you can skin (or for herbs, ore or scrap, when you have that profession)." },
	{ mob = true, key = "mobPockets", label = "Pockets (rogues)", tip = "What can be picked from its pockets." },
	{ mob = true, key = "mobXP", label = "Kills to level", tip = "How many of it you still need for your next level, and the experience each gives, on corpses too. Rested experience, heirlooms and the experience rate of your character are counted in (the rate is read off your own kills, alone: right from your second kill on). Not shown at the highest level." },
	{ mob = true, key = "mobKills", label = "How often you killed it", tip = "You or your group, counted for each character." },
	{ mob = true, key = "mobHealth", label = "Max health and mana", tip = "In numbers." },
	{ mob = true, key = "mobMouse", label = "At the mouse", tip = "The tooltip of a creature or a player in the world is shown at the bottom right of the mouse. Off: where the game puts it." },
	{ mob = true, key = "mobNoBar", label = "Hide the health bar", tip = "The green bar under the tooltip of creatures and players." },
}

local function DB()
	ShaggyTooltipsDB = ShaggyTooltipsDB or {}
	local db = ShaggyTooltipsDB.tooltips
	if type(db) ~= "table" then
		db = { market = true, minbuy = false, disenchant = true, vendor = true, stack = true, shift = false, sales = false }
		ShaggyTooltipsDB.tooltips = db
	end
	-- Min buyout and Your sales are off by default now (market value is enough); switched off once for older settings
	if (db.defaultsVer or 1) < 2 then
		db.minbuy, db.sales = false, false
		db.defaultsVer = 2
	end
	if db.sales == nil then db.sales = false end
	if db.gs == nil then db.gs = true end
	if db.source == nil then db.source = true end
	if db.learned == nil then db.learned = true end
	if db.gsPlayers == nil then db.gsPlayers = true end
	if db.gsSheet == nil then db.gsSheet = true end
	if db.deDetail == nil then db.deDetail = true end
	if db.plHealth == nil then db.plHealth = true end
	for _, l in ipairs(LINES) do if l.mob and db[l.key] == nil then db[l.key] = true end end
	return db
end

ShaggyTooltips.Settings = DB
local LABEL = { 1, 0.82, 0 }
local VALUE = { 1, 1, 1 }

local function Ago(t)
	if not t or t <= 0 then return nil end
	local s = time() - t
	if s < 3600 then return "under an hour ago" end
	if s < 86400 then
		local h = math.floor(s / 3600)
		return h .. (h == 1 and " hour ago" or " hours ago")
	end
	local d = math.floor(s / 86400)
	return d .. (d == 1 and " day ago" or " days ago")
end

-- what comes from disenchanting: one line in place of the list, with the level needed to wear the gear that gives it
-- (worked out from the server's own disenchant list: uncommon gear for the dusts and essences)
local DISENCHANT = {
	[10940] = "1-20", [11083] = "21-30", [11137] = "31-40", [11176] = "41-50", [16204] = "51-60",      -- dusts
	[22445] = "57-70", [34054] = "67-80",
	[10938] = "5-10", [10939] = "11-15", [10998] = "16-20", [11082] = "21-25", [11134] = "26-30",      -- essences
	[11135] = "31-35", [11174] = "36-40", [11175] = "41-45", [16202] = "46-50", [16203] = "51-60",
	[22447] = "57-63", [22446] = "64-70", [34056] = "67-74", [34055] = "73-80",
	[10978] = "13-20 rare", [11084] = "21-25 rare", [11138] = "26-30 rare", [11139] = "31-35 rare",   -- shards
	[11177] = "36-40 rare", [11178] = "41-45 rare", [14343] = "46-50 rare", [14344] = "51-60 rare",
	[22448] = "60-64 rare", [22449] = "65-70 rare", [34053] = "69-77 rare", [34052] = "73-80 rare",
	[20725] = "51-60 epic", [22450] = "70 epic", [34057] = "80 epic",                                  -- crystals
}

-- where an item comes from: its lines from the list in Sources.lua (text in blocks of a thousand item numbers)
local sourceCache = {}
function ShaggyTooltips.ItemSource(id)
	if not id or not ShaggyItemSources then return nil end
	local got = sourceCache[id]
	if got ~= nil then return got or nil end
	if DISENCHANT[id] then
		got = { "Disenchanting level " .. DISENCHANT[id] .. " gear" }
		sourceCache[id] = got
		return got
	end
	local found = false
	local block = ShaggyItemSources[math.floor(id / 1000)]
	if block then
		local key = id .. "="
		local from
		if block:sub(1, #key) == key then
			from = #key + 1
		else
			local _, e = block:find("\n" .. key, 1, true)
			from = e and e + 1
		end
		if from then
			local to = block:find("\n", from, true)
			local text = block:sub(from, to and to - 1 or -1)
			found = {}
			for part in text:gmatch("[^|]+") do found[#found + 1] = part end
			if #found == 0 then found = false end
			-- a vendor comes first (you can go and buy it); the "+3 more" that ends the list stays at its end
			if found and #found > 1 then
				local more
				for i, part in ipairs(found) do
					local head, tail = part:match("^(.-)(%s+%+%d+ more)$")
					if head then found[i], more = head, tail end
				end
				local first, rest = {}, {}
				for _, part in ipairs(found) do
					if part:find("^Vendors?:") then first[#first + 1] = part else rest[#rest + 1] = part end
				end
				for _, part in ipairs(rest) do first[#first + 1] = part end
				if more then first[#first] = first[#first] .. more end
				found = first
			end
		end
	end
	sourceCache[id] = found
	return found or nil
end

-- how a line of the list reads after "Source:"
local function SourceText(text)
	local kind, rest = text:match("^([%a ]+):%s*(.*)$")
	if not kind then return text end                       -- "World drop (12 kinds of creature)"
	if kind == "Drop" then
		if rest:find("^%l") then return "Dropped by " .. rest end   -- "dungeon and raid creatures (9 kinds)"
		return rest                                         -- "Ghoul Ravener (Stratholme) 2%"
	elseif kind == "Vendors" then
		return (rest:gsub("^sold by (%d+)", "Sold by %1 vendors"))
	elseif kind == "Vendor" or kind == "Quest" then
		return kind .. ", " .. rest
	end
	return kind .. " " .. rest                             -- "Found in ...", "Inside ...", "Made with ..."
end

-- The main source is the one line shown; with Shift held, every source. Returns how many lines were added.
local function AddSource(tip, id, from)
	local lines = ShaggyTooltips.ItemSource(id)
	if not lines then return 0 end
	local all = IsShiftKeyDown() and true or false
	local last = all and #lines or 1
	local n = 0
	for i = from or 1, last do
		local text = "|cffffd100Source:|r " .. SourceText(lines[i])
		if not all and #lines > 1 then text = text .. "  |cff808080(Shift: " .. (#lines - 1) .. " more)|r" end
		-- (a long one goes on to the next line at the tooltip's own width: it does not make the tooltip wider)
		tip:AddLine(text, 0.75, 0.85, 1, true)
		n = n + 1
	end
	return n
end

-- Recipes fill the tooltip in two goes (the item they teach, then the rest) and the game calls us after each.
-- Our lines belong after the second, so the first is let go by. A recipe that turns out to be filled in one go
-- (nothing came by the next frame) is done then, and remembered so it is done at once the next time.
local RECIPE = select(9, GetAuctionItemClasses())
local oneGo, waiting = {}, {}
local late = CreateFrame("Frame")
late:Hide()
late:SetScript("OnUpdate", function(self)
	self:Hide()
	local list = waiting
	waiting = {}
	for _, w in ipairs(list) do
		local tip, half, done, id, again = w[1], w[2], w[3], w[4], w[5]
		if tip[half] and not tip[done] and tip:IsShown() then
			local _, link = tip:GetItem()
			if link and tonumber(link:match("item:(%d+)")) == id then
				oneGo[id] = true
				again(tip)
			end
		end
	end
end)

local function FirstOfTwo(tip, link, id, half, done, again)
	if not RECIPE or oneGo[id] or tip[half] then return false end
	if select(6, GetItemInfo(link)) ~= RECIPE then return false end
	tip[half] = true
	waiting[#waiting + 1] = { tip, half, done, id, again }
	late:Show()
	return true
end

-- a line put in at a place among those that are there: what is from there on moves one down
local function Insert(tip, first, label, right)
	local n, name = tip:NumLines(), tip:GetName()
	if not first or first > n or not name then return false end
	tip:AddLine(" ")
	for i = n + 1, first + 1, -1 do
		local to, from = _G[name .. "TextLeft" .. i], _G[name .. "TextLeft" .. (i - 1)]
		local toR, fromR = _G[name .. "TextRight" .. i], _G[name .. "TextRight" .. (i - 1)]
		if not (to and from) then return true end
		to:SetText(from:GetText())
		to:SetTextColor(from:GetTextColor())
		if toR then
			if fromR and fromR:IsShown() then
				toR:SetText(fromR:GetText())
				toR:SetTextColor(fromR:GetTextColor())
				toR:Show()
			else
				toR:Hide()
			end
		end
	end
	local l, r = _G[name .. "TextLeft" .. first], _G[name .. "TextRight" .. first]
	if l then l:SetText(label) l:SetTextColor(LABEL[1], LABEL[2], LABEL[3]) end
	if r then r:SetText(right) r:SetTextColor(VALUE[1], VALUE[2], VALUE[3]) r:Show() end
	if tip.shaggySrcFirst and tip.shaggySrcFirst >= first then tip.shaggySrcFirst = tip.shaggySrcFirst + 1 end
	if tip.shaggySrcMain and tip.shaggySrcMain >= first then tip.shaggySrcMain = tip.shaggySrcMain + 1 end
	return true
end

-- a price line added after the source lines goes above them: the source stays at the bottom
local function AboveSource(tip, label, right) return Insert(tip, tip.shaggySrcFirst, label, right) end

local function Add(tip, label, copper, extra)
	local right = ShaggyPrices.Money(copper)
	if extra then right = right .. "  |cff999999" .. extra .. "|r" end
	if AboveSource(tip, label, right) then return end
	tip:AddDoubleLine(label, right, LABEL[1], LABEL[2], LABEL[3], VALUE[1], VALUE[2], VALUE[3])
end

local OnItem
OnItem = function(tip)
	if tip.shaggyPrices or not ShaggyPrices then return end
	local _, link = tip:GetItem()
	if not link then return end
	local id = tonumber(link:match("item:(%d+)"))
	if id and FirstOfTwo(tip, link, id, "shaggyHalf", "shaggyPrices", OnItem) then return end
	tip.shaggyPrices = true
	local db = DB()
	local scored = false
	if db.shift and not IsShiftKeyDown() then
		if scored then tip:Show() end
		return
	end
	if not id then return end
	local market, minBuy, _, last, from = ShaggyPrices.Get(id)
	local added = scored and true or false
	-- what a merchant pays, or that none takes it: only when the game has not written its own "Sell Price:" line, and then
	-- the way it does (with its own coins) and in the same place (first)
	local sell = db.vendor and (tip.shownMoneyFrames or 0) == 0 and select(11, GetItemInfo(link))
	if sell then
		local label = (SELL_PRICE or "Sell Price") .. ":"
		local text = "|cffffffff" .. label .. " " .. (sell > 0 and ShaggyPrices.Money(sell) or "Cannot Vendor") .. "|r"
		if not AboveSource(tip, text, "") then
			if sell > 0 and SetTooltipMoney and tip:GetName() then SetTooltipMoney(tip, sell, nil, label) else tip:AddLine(text, 1, 1, 1) end
		end
		added = true
	end
	if db.market and market then
		local above = tip.shaggySrcFirst
		-- (a price from the other faction's auction house, for want of one from yours: it says so)
		Add(tip, from and ("Market value (" .. from .. ")") or "Market value", market)
		tip.shaggyMarket = above or tip:NumLines()
		added = true
	end
	if db.minbuy and minBuy then
		Add(tip, "Min buyout", minBuy, Ago(last))
		added = true
	end
	if db.disenchant then
		local de = ShaggyPrices.DisenchantValue(link)
		if de then
			Add(tip, "Disenchant value", de, "about")
			added = true
			-- what it gives: "  Strange Dust x 0.75    1s 32c" (average amount = amount x chance)
			local parts = db.deDetail and ShaggyPrices.DisenchantResult and ShaggyPrices.DisenchantResult(link)
			if parts then
				for _, part in ipairs(parts) do
					local id, amount, chance = part[1], part[2] or 1, part[3] or 1
					local avg = amount * chance
					local name, _, quality = GetItemInfo(id)
					local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
					local market, minBuy = ShaggyPrices.Get(id)
					local each = market or minBuy
					local count = string.format("%.3f", avg):gsub("0+$", ""):gsub("%.$", "")
					tip:AddDoubleLine("   " .. (name or ("item " .. id)) .. " x" .. count,
						each and ShaggyPrices.Money(each * avg) or "|cff999999?|r",
						c and c.r or 0.8, c and c.g or 0.8, c and c.b or 0.8, VALUE[1], VALUE[2], VALUE[3])
				end
			end
		end
	end
	if db.sales and ShaggyAccounting and ShaggyAccounting.ItemSummary then
		local count, avg, lastSale = ShaggyAccounting.ItemSummary(id)
		if count then
			Add(tip, "You sold " .. count, avg, "average, " .. (Ago(lastSale) or "?"))
			added = true
		end
	end
	if added then tip:Show() end
end

-- The last lines of the tooltip: the item's GearScore (GearScore.lua), then where it comes from. This is hooked
-- after everyone else (see below) so that it runs last, and a line we add later ourselves (the stack total) is
-- put above them. Neither is a price: they show whether or not Shift is held.
-- An item that teaches a mount or a pet: whether this character has it. (Which item teaches what is at the end of
-- Sources.lua. What you have is read once and again when you learn one.)
local companions
local learn = CreateFrame("Frame")
learn:RegisterEvent("COMPANION_LEARNED")
learn:RegisterEvent("COMPANION_UPDATE")
learn:SetScript("OnEvent", function() companions = nil end)
local function AddLearned(tip, id)
	local spell = DB().learned and ShaggyCompanionItems and ShaggyCompanionItems[id]
	if not spell then return false end
	if not companions then
		companions = {}
		for _, kind in ipairs({ "MOUNT", "CRITTER" }) do
			for i = 1, GetNumCompanions(kind) do
				local _, _, known = GetCompanionInfo(kind, i)
				if known then companions[known] = true end
			end
		end
	end
	if companions[spell] then tip:AddLine("Learned", 0.3, 1, 0.3) else tip:AddLine("Not Learned", 1, 0.3, 0.25) end
	return true
end

local OnSource
OnSource = function(tip)
	if tip.shaggySource then return end
	local _, link = tip:GetItem()
	local id = link and tonumber(link:match("item:(%d+)"))
	if not id then return end
	if FirstOfTwo(tip, link, id, "shaggySrcHalf", "shaggySource", OnSource) then return end
	tip.shaggySource = true
	local before = tip:NumLines()
	-- the look (Transmog.lua), then the score (GearScore.lua), then where it comes from
	local scored = AddLearned(tip, id)
	if ShaggyTooltips.AddLook and ShaggyTooltips.AddLook(tip, link) then scored = true end
	if ShaggyTooltips.AddItemScore and ShaggyTooltips.AddItemScore(tip, link) then scored = true end
	local main = tip:NumLines() + 1
	local n = DB().source and AddSource(tip, id) or 0
	if n > 0 then
		tip.shaggySrcMain = main
		tip.shaggySrcShown = n
	end
	if scored or n > 0 then
		tip.shaggySrcFirst = before + 1
		tip:Show()
	end
end

-- Shift pressed while the tooltip is up: the other sources are added under the main one (the hint on the main
-- line goes). They stay until the tooltip is drawn again.
local function ShiftSources(tip)
	if not tip or not tip:IsShown() or not tip.shaggySrcMain or tip.shaggySrcShown ~= 1 then return end
	local _, link = tip:GetItem()
	local id = link and tonumber(link:match("item:(%d+)"))
	local lines = id and ShaggyTooltips.ItemSource(id)
	if not lines or #lines < 2 then return end
	local name = tip:GetName()
	local main = name and _G[name .. "TextLeft" .. tip.shaggySrcMain]
	-- only when the source is still the last line (nobody added one under it)
	if tip.shaggySrcMain ~= tip:NumLines() or not main then return end
	main:SetText("|cffffd100Source:|r " .. SourceText(lines[1]))
	tip.shaggySrcShown = 1 + AddSource(tip, id, 2)
	tip:Show()
end

local function OnCleared(tip)
	-- (a tooltip an addon made may not put its coins away by itself)
	if GameTooltip_ClearMoney then GameTooltip_ClearMoney(tip) end
	tip.shaggyPrices = nil
	tip.shaggyStack = nil
	tip.shaggyMarket = nil
	tip.shaggyHalf = nil
	tip.shaggySource = nil
	tip.shaggySrcHalf = nil
	tip.shaggySrcFirst = nil
	tip.shaggySrcShown = nil
	tip.shaggySrcMain = nil
end

-- the item's line is added while the game fills the tooltip; the stack size is known only after, so the
-- stack total comes as one more line
local function Stack(tip, count)
	if not count or count < 2 or tip.shaggyStack or not tip.shaggyPrices then return end
	local db = DB()
	if not db.stack or (db.shift and not IsShiftKeyDown()) then return end
	local _, link = tip:GetItem()
	local id = link and tonumber(link:match("item:(%d+)"))
	local market, minBuy = ShaggyPrices.Get(id)
	local each = market or minBuy
	if not each then return end
	tip.shaggyStack = true
	-- (right under the market value, when that is shown)
	if not (tip.shaggyMarket and Insert(tip, tip.shaggyMarket + 1, "Stack of " .. count, ShaggyPrices.Money(each * count))) then
		Add(tip, "Stack of " .. count, each * count)
	end
	tip:Show()
end

local function HookTip(tip)
	if not tip or tip.shaggyHooked then return end
	tip.shaggyHooked = true
	tip:HookScript("OnTooltipSetItem", OnItem)
	tip:HookScript("OnTooltipCleared", OnCleared)
	hooksecurefunc(tip, "SetBagItem", function(self, bag, slot)
		Stack(self, select(2, GetContainerItemInfo(bag, slot)))
	end)
	hooksecurefunc(tip, "SetLootItem", function(self, slot)
		Stack(self, select(3, GetLootSlotInfo(slot)))
	end)
	if tip.SetGuildBankItem then
		hooksecurefunc(tip, "SetGuildBankItem", function(self, tab, slot)
			Stack(self, select(2, GetGuildBankItemInfo(tab, slot)))
		end)
	end
end

HookTip(GameTooltip)
HookTip(ItemRefTooltip)

-- another addon's own tooltip (one it made itself, such as the one ShaggyMaps shows over the world map) gets the
-- same lines once it is handed over: ShaggyTooltips.Hook(tooltip)
local others = {}
local OnSourceLater
function ShaggyTooltips.Hook(tip)
	if not tip or tip.shaggyHooked or not tip.HookScript then return end
	HookTip(tip)
	others[#others + 1] = tip
	if OnSourceLater and not tip.shaggySrcHooked then
		tip.shaggySrcHooked = true
		tip:HookScript("OnTooltipSetItem", OnSourceLater)
	end
end

-- the source lines: hooked one frame after login, when every addon loaded by then has hooked the tooltips,
-- so ours is called last and its lines are the last ones
local srcHook = CreateFrame("Frame")
srcHook:RegisterEvent("PLAYER_LOGIN")
srcHook:RegisterEvent("MODIFIER_STATE_CHANGED")
srcHook:SetScript("OnEvent", function(self, event, key, down)
	if event == "MODIFIER_STATE_CHANGED" then
		if down == 1 and (key == "LSHIFT" or key == "RSHIFT") and DB().source then
			ShiftSources(GameTooltip)
			ShiftSources(ItemRefTooltip)
			for _, tip in ipairs(others) do ShiftSources(tip) end
		end
		return
	end
	self:UnregisterEvent("PLAYER_LOGIN")
	self:SetScript("OnUpdate", function(self)
		self:SetScript("OnUpdate", nil)
		OnSourceLater = OnSource
		local tips = { GameTooltip, ItemRefTooltip }
		for _, tip in ipairs(others) do tips[#tips + 1] = tip end
		for _, tip in ipairs(tips) do
			if tip and not tip.shaggySrcHooked then
				tip.shaggySrcHooked = true
				tip:HookScript("OnTooltipSetItem", OnSource)
			end
		end
	end)
end)

-- ------------------------------------------------------------------------------------------------
-- options window
-- ------------------------------------------------------------------------------------------------
local win
local function Window()
	if win then return win end
	win = CreateFrame("Frame", "ShaggyTooltipsFrame", UIParent)
	local rows, mobs = 0, 0
	for _, l in ipairs(LINES) do if l.mob then mobs = mobs + 1 else rows = rows + 1 end end
	win:SetWidth(660) win:SetHeight(64 + math.max(rows, mobs) * 26 + 94)
	win:SetPoint("CENTER", 0, 80)
	win:SetFrameStrata("HIGH")
	win:SetBackdrop({
		bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
	})
	win:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	win:EnableMouse(true) win:SetMovable(true) win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	tinsert(UISpecialFrames, "ShaggyTooltipsFrame")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText("ShaggyTooltips")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	local sub = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	sub:SetPoint("TOPLEFT", 12, -28)
	sub:SetPoint("RIGHT", -12, 0)
	sub:SetJustifyH("LEFT")
	win.sub = sub
	for k, text in ipairs({ "Items and players", "Creatures" }) do
		local h = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		h:SetPoint("TOPLEFT", 14 + (k - 1) * 330, -48)
		h:SetText(text)
	end
	local at, other = 0, 0
	for _, l in ipairs(LINES) do
		local i, x
		if l.mob then other = other + 1 i, x = other, 340 else at = at + 1 i, x = at, 10 end
		local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
		c:SetWidth(24) c:SetHeight(24)
		c:SetPoint("TOPLEFT", x, -68 - (i - 1) * 26)
		local t = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		t:SetPoint("LEFT", c, "RIGHT", 2, 1)
		t:SetText(l.label)
		c:SetHitRectInsets(0, -t:GetStringWidth() - 4, 0, 0)
		c:SetScript("OnShow", function(self) self:SetChecked(DB()[l.key]) end)
		c:SetScript("OnClick", function(self)
			DB()[l.key] = self:GetChecked() and true or false
			if l.key == "gsSheet" and ShaggyTooltips.InspectSheet then ShaggyTooltips.InspectSheet() end
		end)
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(l.label)
			GameTooltip:AddLine(l.tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	-- appearances: ask the server what is collected
	local sync = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
	sync:SetWidth(300) sync:SetHeight(22)
	sync:SetPoint("BOTTOM", 0, 20)
	local function SyncText() sync:SetText("Appearances: ask the server (" .. (ShaggyTooltips.LookCount and ShaggyTooltips.LookCount() or 0) .. " known)") end
	sync:SetScript("OnClick", function()
		if ShaggyTooltips.LookSync then
			ShaggyTooltips.LookSync(SyncText)
		else
			-- Transmog.lua is a new file: the game only reads the list of files when it starts
			DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyTooltips|r: the appearances part is not loaded yet. Close the game completely and start it again (a /reload is not enough for a new file).")
		end
	end)
	sync:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Ask the server")
		GameTooltip:AddLine("Sends \".transmog sync\": the server answers with every look you have collected (on a server with a transmog collection, such as ChromieCraft). New looks are noted by themselves after that. /stt sync does the same.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	sync:SetScript("OnLeave", function() GameTooltip:Hide() end)
	win:SetScript("OnShow", function(self)
		SyncText()
		local n = ShaggyPrices and ShaggyPrices.Count() or 0
		self.sub:SetText(n > 0 and ("Prices known for " .. n .. " items on this realm and faction.")
			or "No prices yet: scan the auction house first.")
	end)
	win:Hide()
	return win
end

function ShaggyTooltips_Toggle()
	local w = Window()
	-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
	if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(w) end
	if w:IsShown() then w:Hide() else w:Show() end
end

SLASH_SHAGGYTOOLTIPS1 = "/stt"
SLASH_SHAGGYTOOLTIPS2 = "/shaggytooltips"
SlashCmdList["SHAGGYTOOLTIPS"] = function(msg)
	if (msg or ""):lower():match("^%s*sync") and ShaggyTooltips.LookSync then ShaggyTooltips.LookSync() return end
	ShaggyTooltips_Toggle()
end
