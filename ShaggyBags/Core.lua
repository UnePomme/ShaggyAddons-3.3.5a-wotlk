--[[
	ShaggyBags: all your bags in one window, and the bank in another (new code by Shaggy; it does what Bagnon by
	Tuller does, written fresh).

	  Bags       every bag in one grid, with the bag slots above it (click a bag to hide its items, drag to swap it),
	             free slots and your gold underneath, and the keyring a click away
	  Bank       the bank and its bags in one window when you visit the banker; buy the next bag slot from it
	  Other characters  the bags and bank of your other characters on this realm, read-only, from the title button
	  Search     type to find: names, types ("cloth", "potion"), q:rare (or q:3), ilvl>200, and several words at once;
	             what does not match is dimmed
	  Sort       stacks what can be stacked, then sorts by kind, quality, item level and name (special bags are left
	             as they are)
	  Marks      quality borders, quest items, new items glowing until you point at them, item level on gear
	  Junk       junk gets a coin mark: grey items, or with ShaggyLoot whatever its junk list says (it sells it too)
	  Counts     item tooltips list how many each of your characters has, in bags and bank, and the guild bank
	  Opens      by itself at the bank, vendor, mailbox, auction house, trade window and guild bank (each its own
	             choice), and on the game's bag keys
	Settings: the gear in the window, or /sbags.
	It wears the Shaggy look (skin\ShaggySkin.lua).
]]
if ShaggyBags then return end
ShaggyBags = {}
local SB = ShaggyBags

SB.BAGS = { 0, 1, 2, 3, 4 }
SB.BANK = { -1, 5, 6, 7, 8, 9, 10, 11 }
SB.KEYRING = -2

local DEFAULTS = {
	columns = 10, bankColumns = 16, guildColumns = 14, guildWindow = true, size = 35, spacing = 2, countSize = 100, freeResize = true,
	bagRow = false, reverse = false,
	quality = true, quest = true, newGlow = true, ilvl = false, junkMark = true, unusable = true,
	counts = true,
	open = { bank = true, merchant = true, mail = true, auction = true, trade = true, guildbank = true },
	hidden = {},
}

local function Fill(t, d)
	for k, v in pairs(d) do
		if type(v) == "table" then
			if type(t[k]) ~= "table" then t[k] = {} end
			Fill(t[k], v)
		elseif t[k] == nil then t[k] = v end
	end
end

function SB.DB()
	ShaggyBagsDB = type(ShaggyBagsDB) == "table" and ShaggyBagsDB or {}
	if not SB.filled then
		Fill(ShaggyBagsDB, DEFAULTS)
		SB.filled = true
		-- the row of bag slots never drew (it only left a gap): off once, now that it works; the settings bring it back
		if not ShaggyBagsDB.bagRowFixed then
			ShaggyBagsDB.bagRowFixed = true
			ShaggyBagsDB.bagRow = false
		end
	end
	return ShaggyBagsDB
end

function SB.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyBags|r: " .. msg) end

function SB.Money(c)
	c = math.floor((c or 0) + 0.5)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	local out = {}
	if g > 0 then out[#out + 1] = string.format("|cffffd700%d|rg", g) end
	if s > 0 or g > 0 then out[#out + 1] = string.format("|cffc7c7cf%d|rs", s) end
	out[#out + 1] = string.format("|cffeda55f%d|rc", k)
	return table.concat(out, " ")
end

function SB.Me() return UnitName("player") or "?" end

-- ------------------------------------------------------------------------------------------------
-- where the windows sit and how big they are: each character has its own. The settings keep the ones in use;
-- they are put aside under the character's name, and taken from there when the character comes in. A character
-- seen for the first time starts with what was in use last.
-- ------------------------------------------------------------------------------------------------
local LAYOUT = { "columns", "bankColumns", "guildColumns", "size", "bankSize", "guildSize" }
local function Pairs(t)
	if type(t) ~= "table" then return nil end
	local out = {}
	for kind, v in pairs(t) do
		if type(v) == "table" then out[kind] = { v[1], v[2] } end
	end
	return out
end
local function LayoutKey() return (GetRealmName() or "?") .. " - " .. SB.Me() end

function SB.KeepLayout()
	if not SB.layoutOn then return end
	local db = SB.DB()
	db.layouts = type(db.layouts) == "table" and db.layouts or {}
	local l = { pos = Pairs(db.pos), free = Pairs(db.free) }
	for _, k in ipairs(LAYOUT) do l[k] = db[k] end
	db.layouts[LayoutKey()] = l
end

function SB.LoadLayout()
	local db = SB.DB()
	local l = type(db.layouts) == "table" and db.layouts[LayoutKey()]
	if type(l) == "table" then
		for _, k in ipairs(LAYOUT) do
			if type(l[k]) == "number" then db[k] = l[k] end
		end
		db.pos, db.free = Pairs(l.pos), Pairs(l.free)
	end
	SB.layoutOn = true
	SB.KeepLayout()
end
function SB.ItemID(link) return link and tonumber(link:match("item:(%d+)")) end

-- ------------------------------------------------------------------------------------------------
-- what each character carries, kept so it can be looked at later (and counted in tooltips)
-- ------------------------------------------------------------------------------------------------
function SB.Realm()
	local db = SB.DB()
	db.realms = type(db.realms) == "table" and db.realms or {}
	local r = GetRealmName() or "?"
	db.realms[r] = type(db.realms[r]) == "table" and db.realms[r] or {}
	return db.realms[r]
end

function SB.Char(name)
	local realm = SB.Realm()
	name = name or SB.Me()
	if type(realm[name]) ~= "table" then realm[name] = {} end
	local c = realm[name]
	c.bags = type(c.bags) == "table" and c.bags or {}
	return c
end

function SB.Chars()
	local out = {}
	local myFaction = UnitFactionGroup("player")
	for name, c in pairs(SB.Realm()) do
		if type(c) == "table" and (not c.faction or c.faction == myFaction) then out[#out + 1] = name end
	end
	table.sort(out)
	return out
end

-- one bag of this character into the cache: { size, link (the bag itself), items = { [slot] = "link;count" } }
function SB.SaveBag(bag)
	local c = SB.Char()
	local size = GetContainerNumSlots(bag) or 0
	local entry = { size = size, items = {} }
	if bag > 0 then
		local inv = ContainerIDToInventoryID(bag)
		entry.link = inv and GetInventoryItemLink("player", inv)
	end
	for slot = 1, size do
		local _, count, _, _, _, _, link = GetContainerItemInfo(bag, slot)
		link = link or GetContainerItemLink(bag, slot)
		if link then
			-- keep only the item string: "item:1234:0:0..." (the colour and name come back from GetItemInfo)
			local short = link:match("|H(item:[%-%d:]+)|h") or link
			entry.items[slot] = short .. ";" .. (count or 1)
		end
	end
	c.bags[bag] = entry
	c.counts = nil   -- counted again when a tooltip asks
end

function SB.SaveAll(bank)
	local c = SB.Char()
	c.class = select(2, UnitClass("player"))
	c.faction = UnitFactionGroup("player")
	c.money = GetMoney()
	c.at = time()
	for _, bag in ipairs(SB.BAGS) do SB.SaveBag(bag) end
	SB.SaveBag(SB.KEYRING)
	if bank then
		for _, bag in ipairs(SB.BANK) do SB.SaveBag(bag) end
		c.bankAt = time()
	end
end

-- an item from the cache: link (with name and colour when the game knows it), count
function SB.Cached(entry)
	if not entry then return nil end
	local s, n = entry:match("^(.-);(%d+)$")
	s = s or entry
	local _, link = GetItemInfo(s)
	return link or s, tonumber(n) or 1
end

-- how many of an item each character has: { [name] = { bags, bank } }
function SB.Counts(id)
	local out = {}
	for _, name in ipairs(SB.Chars()) do
		local c = SB.Char(name)
		if not c.counts then
			-- counted once per character, until its bags change
			local counts = {}
			for bag, entry in pairs(c.bags) do
				if type(entry) == "table" and type(entry.items) == "table" then
					local where = (bag == -1 or (bag >= 5 and bag <= 11)) and 2 or 1
					for _, e in pairs(entry.items) do
						local iid = tonumber(e:match("item:(%d+)"))
						local n = tonumber(e:match(";(%d+)$")) or 1
						if iid then
							counts[iid] = counts[iid] or { 0, 0 }
							counts[iid][where] = counts[iid][where] + n
						end
					end
				end
			end
			c.counts = counts
		end
		if c.counts[id] then out[name] = c.counts[id] end
	end
	return out
end

-- ------------------------------------------------------------------------------------------------
-- events
-- ------------------------------------------------------------------------------------------------
SB.handlers = {}
function SB.On(event, f)
	if not SB.handlers[event] then
		SB.handlers[event] = {}
		SB.ev:RegisterEvent(event)
	end
	tinsert(SB.handlers[event], f)
end
SB.ev = CreateFrame("Frame")
SB.ev:SetScript("OnEvent", function(self, event, ...)
	for _, f in ipairs(SB.handlers[event] or {}) do
		local ok, err = pcall(f, ...)
		if not ok then SB.Print(event .. ": " .. tostring(err)) end
	end
end)

SB.atBank = false
SB.On("PLAYER_LOGIN", function()
	SB.DB()
	SB.LoadLayout()
	SB.SaveAll(false)
	if SB.Hook then SB.Hook() end
end)
SB.On("PLAYER_LOGOUT", function() SB.KeepLayout() end)
SB.On("BAG_UPDATE", function(bag)
	if bag and bag >= -2 then
		if bag >= 0 and bag <= 4 or bag == -2 or SB.atBank then SB.SaveBag(bag) end
	end
	if SB.Changed then SB.Changed(bag) end
end)
SB.On("PLAYERBANKSLOTS_CHANGED", function()
	if SB.atBank then SB.SaveBag(-1) end
	if SB.Changed then SB.Changed(-1) end
end)
SB.On("PLAYER_MONEY", function()
	SB.Char().money = GetMoney()
	if SB.MoneyChanged then SB.MoneyChanged() end
end)

-- ------------------------------------------------------------------------------------------------
-- junk: what gets the coin mark
-- ------------------------------------------------------------------------------------------------
function SB.IsJunk(link)
	if not link then return false end
	-- ShaggyLoot keeps the junk and keep lists: with it installed, it says what junk is
	if ShaggyLoot and ShaggyLoot.IsJunk then return ShaggyLoot.IsJunk(link) end
	local _, _, quality, _, _, _, _, _, _, _, price = GetItemInfo(link)
	return quality == 0 and (price or 0) > 0
end

-- (selling junk is ShaggyLoot's job: its "Sell junk" button on the vendor window, and its junk list)

SB.On("MERCHANT_SHOW", function()
	SB.atMerchant = true
	if SB.Refresh then SB.Refresh() end
end)
SB.On("MERCHANT_CLOSED", function()
	SB.atMerchant = false
	if SB.Refresh then SB.Refresh() end
end)
