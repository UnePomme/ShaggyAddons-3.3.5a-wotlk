--[[
	ShaggyBuffs: the paladins, what each is to bless, and the talk with PallyPower.

	It speaks PallyPower's own messages (addon channel "PLPWR", to the party, raid or battleground), so both addons
	keep one set of assignments. What goes over the wire:
	  REQ                             "tell me about yourself"
	  SELF rtrtrtrt@ccccccccccc       rank and talent points for Wisdom, Might, Kings, Sanctuary ("nn": not known),
	                                  then the blessing number for each of the 11 classes ("n": none)
	  ASELF xxxxxxxxxxxxxx@a          the same for the seven auras (hex digits), then the aura number
	  ASSIGN name class blessing      one class of one paladin
	  MASSIGN name blessing           every class of one paladin
	  NASSIGN name class player blessing[@...]    a small blessing for one player
	  AASSIGN name aura               a paladin's aura
	  SYMCOUNT n                      how many Symbols of Kings
	  FREEASSIGN YES / NO             whether anyone may change this paladin's assignments
	  CLEAR                           wipe (everyone's, from a leader)
	A change to someone else's assignments is taken from that paladin, from the raid leader or an assistant (the party
	leader in a party), or from anyone when your own "others may change mine" is ticked.
]]
local SBF = ShaggyBuffs
local PREFIX = "PLPWR"

-- the numbers PallyPower uses
SBF.CLASSES = { "WARRIOR", "ROGUE", "PRIEST", "DRUID", "PALADIN", "HUNTER", "MAGE", "WARLOCK", "SHAMAN", "DEATHKNIGHT", "PET" }
local CLASS_ID = {}
for i, c in ipairs(SBF.CLASSES) do CLASS_ID[c] = i end
local NCLASS = #SBF.CLASSES

-- blessings: small and greater spell, by number (names in the game's language)
local BLESS = { { 19742, 25894 }, { 19740, 25782 }, { 20217, 25898 }, { 20911, 25899 } }
SBF.BLESSINGS = {}
for i, ids in ipairs(BLESS) do
	local small, _, icon = GetSpellInfo(ids[1])
	local great, _, gicon = GetSpellInfo(ids[2])
	SBF.BLESSINGS[i] = { small = small, great = great, icon = gicon or icon }
end
SBF.BLESSING_NAMES = { "Wisdom", "Might", "Kings", "Sanctuary" }

local AURA_IDS = { 465, 7294, 19746, 19876, 19888, 19891, 32223 }
SBF.AURAS = {}
for i, id in ipairs(AURA_IDS) do
	local name, _, icon = GetSpellInfo(id)
	SBF.AURAS[i] = { name = name, icon = icon }
end

local SEAL_IDS = { 20164, 20165, 20166, 21084, 53720, 31801, 20375, 53736, 31892 }
SBF.SEALS = {}
for i, id in ipairs(SEAL_IDS) do
	local name, _, icon = GetSpellInfo(id)
	SBF.SEALS[i] = { name = name, icon = icon }
end
SBF.FURY = GetSpellInfo(25780)
local SYMBOL = 21177      -- Symbol of Kings

-- name -> { skills = { [b] = { rank, talent } }, auras = { [a] = { rank, talent } }, assign = { [class] = b },
--           normal = { [class] = { [player] = b } }, aura = a, symbols = n, free = bool }
SBF.pallys = {}
local pallys = SBF.pallys
local isPaladin = select(2, UnitClass("player")) == "PALADIN"
SBF.isPaladin = isPaladin

local function Known(name) return name and GetSpellInfo(name) ~= nil end
SBF.Known = Known

local function Changed()
	if SBF.WindowUpdate then SBF.WindowUpdate() end
	if SBF.BarLayout then SBF.BarLayout() end
end

local function Entry(name)
	local p = pallys[name]
	if not p then
		p = { skills = {}, auras = {}, assign = {}, normal = {}, aura = 0, symbols = 0, free = false }
		pallys[name] = p
	end
	return p
end

-- what this character can do: read from the spellbook and the talents
local function RankOf(name)
	local n, rank = GetSpellInfo(name)
	if not n then return nil end
	return tonumber((rank or ""):match("(%d+)")) or 1
end
local function Talent(tab, index)
	local ok, _, _, _, _, points = pcall(GetTalentInfo, tab, index)
	return ok and tonumber(points) or 0
end

function SBF.ScanSelf()
	if not isPaladin then return end
	local me = Entry(SBF.me)
	local char = SBF.Char()
	me.assign, me.normal, me.aura = char.assign, char.normal, char.aura
	me.skills, me.auras = {}, {}
	for i, b in ipairs(SBF.BLESSINGS) do
		local rank = RankOf(b.great) or RankOf(b.small)
		if rank then
			local talent = 0
			if i == 1 then talent = Talent(1, 10) elseif i == 2 then talent = Talent(3, 5) end
			me.skills[i] = { rank, talent }
		end
	end
	for i, a in ipairs(SBF.AURAS) do
		local rank = RankOf(a.name)
		if rank then
			local talent = 0
			if i == 1 then talent = Talent(2, 11) elseif i == 2 then talent = Talent(3, 14) elseif i == 3 then talent = Talent(1, 9) end
			me.auras[i] = { rank, talent }
		end
	end
	me.symbols = GetItemCount and GetItemCount(SYMBOL) or 0
	me.free = SBF.DB().free and true or false
	-- an assignment for something no longer known is dropped
	for c = 1, NCLASS do
		local b = tonumber(me.assign[c]) or 0
		if b > 0 and not me.skills[b] then me.assign[c] = 0 end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the group
-- ------------------------------------------------------------------------------------------------
SBF.roster = {}           -- class number -> { { unit, name }, ... }
local names = {}          -- everyone in the group (not pets)
local leaders = {}        -- raid leader and assistants, or the party leader

local function AddUnit(unit, isPet)
	if not UnitExists(unit) then return end
	local name = UnitName(unit)
	if not name then return end
	local id
	if isPet then id = CLASS_ID.PET else id = CLASS_ID[select(2, UnitClass(unit)) or ""] end
	if not id then return end
	SBF.roster[id] = SBF.roster[id] or {}
	tinsert(SBF.roster[id], { unit, name })
	if not isPet then names[name] = unit end
end

function SBF.ScanGroup()
	wipe(SBF.roster) wipe(names) wipe(leaders)
	local pets = SBF.DB().pets
	local n = GetNumRaidMembers and GetNumRaidMembers() or 0
	if n > 0 then
		for i = 1, n do
			AddUnit("raid" .. i)
			if pets then AddUnit("raidpet" .. i, true) end
			local name, rank = GetRaidRosterInfo(i)
			if name and rank and rank > 0 then leaders[name] = true end
		end
	else
		AddUnit("player")
		if pets then AddUnit("pet", true) end
		for i = 1, GetNumPartyMembers and GetNumPartyMembers() or 0 do
			AddUnit("party" .. i)
			if pets then AddUnit("partypet" .. i, true) end
			if UnitIsPartyLeader and UnitIsPartyLeader("party" .. i) then leaders[UnitName("party" .. i) or ""] = true end
		end
		if (GetNumPartyMembers and GetNumPartyMembers() or 0) > 0 and IsPartyLeader and IsPartyLeader() then leaders[SBF.me] = true end
	end
	-- paladins who have gone are forgotten
	for name in pairs(pallys) do
		if name ~= SBF.me and not names[name] then pallys[name] = nil end
	end
end

function SBF.InGroup()
	return (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0 or (GetNumPartyMembers and GetNumPartyMembers() or 0) > 0
end
function SBF.IsLeader(name) return leaders[name or SBF.me] == true end
-- may I change this paladin's assignments?
function SBF.CanEdit(name)
	if name == SBF.me then return true end
	local p = pallys[name]
	return p ~= nil and (SBF.IsLeader(SBF.me) or p.free == true)
end

-- the paladins, in a steady order (you first)
function SBF.PallyList()
	local list = {}
	for name in pairs(pallys) do list[#list + 1] = name end
	table.sort(list, function(a, b)
		if a == SBF.me then return b ~= SBF.me end
		if b == SBF.me then return false end
		return a < b
	end)
	return list
end

-- ------------------------------------------------------------------------------------------------
-- talking
-- ------------------------------------------------------------------------------------------------
local function Send(msg)
	if not SBF.InGroup() then return end
	local channel = "PARTY"
	local inside, kind = IsInInstance()
	if inside and kind == "pvp" then channel = "BATTLEGROUND"
	elseif (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0 then channel = "RAID" end
	SendAddonMessage(PREFIX, msg, channel)
end
SBF.Send = Send

function SBF.SendSelf()
	if not isPaladin or not SBF.InGroup() then return end
	SBF.ScanSelf()
	local me = pallys[SBF.me]
	if not me then return end
	local s = ""
	for i = 1, 4 do
		local k = me.skills[i]
		s = s .. (k and (tostring(math.min(9, k[1])) .. tostring(math.min(9, k[2]))) or "nn")
	end
	s = s .. "@"
	for c = 1, NCLASS do
		local b = tonumber(me.assign[c]) or 0
		s = s .. (b > 0 and tostring(b) or "n")
	end
	Send("SELF " .. s)
	s = ""
	for i = 1, #SBF.AURAS do
		local k = me.auras[i]
		s = s .. (k and string.format("%x%x", math.min(15, k[1]), math.min(15, k[2])) or "nn")
	end
	Send("ASELF " .. s .. "@" .. (tonumber(me.aura) or 0))
	-- the small blessings for single players, five to a message
	local list = {}
	for class, t in pairs(me.normal) do
		for player, b in pairs(t) do
			if (tonumber(b) or 0) > 0 then list[#list + 1] = SBF.me .. " " .. class .. " " .. player .. " " .. b end
		end
	end
	for i = 1, #list, 5 do Send("NASSIGN " .. table.concat(list, "@", i, math.min(i + 4, #list))) end
	Send("SYMCOUNT " .. (me.symbols or 0))
	Send("FREEASSIGN " .. (SBF.DB().free and "YES" or "NO"))
end

local lastReq = 0
function SBF.Request()
	if not SBF.InGroup() then return end
	if GetTime() - lastReq < 5 then return end
	lastReq = GetTime()
	Send("REQ")
end

local asked = {}      -- who asked when: an answer at most every 15 seconds each
local function May(sender, name)
	return name == sender or leaders[sender] or SBF.DB().free
end

local function Parse(sender, msg)
	if sender == SBF.me then return end
	if msg == "REQ" then
		local now = GetTime()
		if asked[sender] and now - asked[sender] < 15 then return end
		asked[sender] = now
		SBF.SendSelf()
		return
	end
	local word, rest = msg:match("^(%u+)%s*(.*)$")
	if not word then return end
	if word == "SELF" then
		local numbers, assign = rest:match("^([0-9n]*)@([0-9n]*)")
		if not numbers then return end
		pallys[sender] = nil
		local p = Entry(sender)
		for i = 1, 4 do
			local r, t = numbers:sub(i * 2 - 1, i * 2 - 1), numbers:sub(i * 2, i * 2)
			if r ~= "n" and r ~= "" then p.skills[i] = { tonumber(r) or 1, tonumber(t) or 0 } end
		end
		for c = 1, NCLASS do p.assign[c] = tonumber(assign:sub(c, c)) or 0 end
	elseif word == "ASELF" then
		local numbers, aura = rest:match("^([0-9a-fn]*)@([0-9n]*)")
		if not numbers then return end
		local p = Entry(sender)
		p.auras = {}
		for i = 1, #SBF.AURAS do
			local r, t = numbers:sub(i * 2 - 1, i * 2 - 1), numbers:sub(i * 2, i * 2)
			if r ~= "n" and r ~= "" then p.auras[i] = { tonumber(r, 16) or 1, tonumber(t, 16) or 0 } end
		end
		p.aura = tonumber(aura) or 0
	elseif word == "ASSIGN" then
		local name, class, b = rest:match("^(.*) (%d+) (%d+)$")
		class, b = tonumber(class), tonumber(b)
		if not name or not class or not May(sender, name) then return end
		if not pallys[name] and name ~= SBF.me then return end
		Entry(name).assign[class] = b
	elseif word == "MASSIGN" then
		local name, b = rest:match("^(.*) (%d+)$")
		b = tonumber(b)
		if not name or not b or not May(sender, name) then return end
		if not pallys[name] and name ~= SBF.me then return end
		local p = Entry(name)
		for c = 1, NCLASS do p.assign[c] = b end
	elseif word == "NASSIGN" then
		for name, class, player, b in rest:gmatch("([^@ ]+) ([^@ ]+) ([^@ ]+) ([^@ ]+)") do
			class, b = tonumber(class), tonumber(b)
			if class and b and May(sender, name) and (pallys[name] or name == SBF.me) then
				local p = Entry(name)
				p.normal[class] = p.normal[class] or {}
				p.normal[class][player] = b > 0 and b or nil
			end
		end
	elseif word == "AASSIGN" then
		local name, a = rest:match("^(.*) (%d+)$")
		a = tonumber(a)
		if not name or not a or not May(sender, name) then return end
		if not pallys[name] and name ~= SBF.me then return end
		Entry(name).aura = a
		if name == SBF.me then SBF.Char().aura = a end
	elseif word == "SYMCOUNT" then
		if pallys[sender] then pallys[sender].symbols = tonumber(rest:match("(%d+)")) or 0 else SBF.Request() end
	elseif word == "FREEASSIGN" then
		if pallys[sender] then pallys[sender].free = rest == "YES" end
	elseif word == "CLEAR" then
		if not leaders[sender] then return end
		for _, p in pairs(pallys) do
			for c = 1, NCLASS do p.assign[c] = 0 end
			for k in pairs(p.normal) do p.normal[k] = nil end
		end
	else
		return
	end
	Changed()
end
SBF.Parse = Parse

-- ------------------------------------------------------------------------------------------------
-- changing assignments (from the window): done here and told to everyone
-- ------------------------------------------------------------------------------------------------
function SBF.SetAssign(name, class, b)
	if not SBF.CanEdit(name) then return end
	Entry(name).assign[class] = b
	Send("ASSIGN " .. name .. " " .. class .. " " .. b)
	Changed()
end

function SBF.SetAll(name, b)
	if not SBF.CanEdit(name) then return end
	local p = Entry(name)
	for c = 1, NCLASS do p.assign[c] = b end
	Send("MASSIGN " .. name .. " " .. b)
	Changed()
end

function SBF.SetAura(name, a)
	if not SBF.CanEdit(name) then return end
	Entry(name).aura = a
	if name == SBF.me then SBF.Char().aura = a end
	Send("AASSIGN " .. name .. " " .. a)
	Changed()
end

function SBF.ClearAll()
	local lead = SBF.IsLeader(SBF.me) or not SBF.InGroup()
	for name, p in pairs(pallys) do
		if lead or name == SBF.me then
			for c = 1, NCLASS do p.assign[c] = 0 end
			for k in pairs(p.normal) do p.normal[k] = nil end
		end
	end
	if lead then Send("CLEAR") else Send("MASSIGN " .. SBF.me .. " 0") end
	Changed()
end

-- what the next click on a cell gives: the next blessing that paladin knows, then none
function SBF.NextBlessing(name, current, back)
	local p = pallys[name]
	if not p then return 0 end
	local b = tonumber(current) or 0
	for _ = 1, 5 do
		b = b + (back and -1 or 1)
		if b > 4 then b = 0 elseif b < 0 then b = 4 end
		if b == 0 or p.skills[b] then return b end
	end
	return 0
end
function SBF.NextAura(name, current)
	local p = pallys[name]
	if not p then return 0 end
	local a = tonumber(current) or 0
	for _ = 1, #SBF.AURAS + 1 do
		a = a + 1
		if a > #SBF.AURAS then a = 0 end
		if a == 0 or p.auras[a] then return a end
	end
	return 0
end

-- ------------------------------------------------------------------------------------------------
-- sharing the blessings out (ShaggyBuffs' own): each class gets the blessings that suit it best, as many as
-- there are paladins, each from the paladin best at it. Paladins you may not change are left as they are.
-- ------------------------------------------------------------------------------------------------
local WANT = {      -- by class number: best first (1 Wisdom, 2 Might, 3 Kings, 4 Sanctuary)
	{ 3, 2, 4, 1 }, { 3, 2, 4, 1 }, { 3, 1, 4, 2 }, { 3, 1, 2, 4 }, { 3, 1, 2, 4 }, { 3, 2, 1, 4 },
	{ 3, 1, 4, 2 }, { 3, 1, 4, 2 }, { 3, 1, 2, 4 }, { 3, 2, 4, 1 }, { 3, 2, 4, 1 },
}

function SBF.AutoAssign(quiet)
	local list = SBF.PallyList()
	if #list == 0 then SBF.Print("no paladins here.") return end
	local mine, changed = {}, 0
	for _, name in ipairs(list) do if SBF.CanEdit(name) then mine[#mine + 1] = name end end
	if #mine == 0 then SBF.Print("you may not change anyone's blessings here.") return end
	for class = 1, NCLASS do
		-- what the paladins you may not change already give this class
		local taken, done = {}, {}
		for _, name in ipairs(list) do
			if not SBF.CanEdit(name) then
				local b = tonumber(pallys[name].assign[class]) or 0
				if b > 0 then taken[b] = true end
			end
		end
		for _, b in ipairs(WANT[class]) do
			if not taken[b] then
				-- the one best at it who is still free for this class
				local best, bestScore
				for _, name in ipairs(mine) do
					local k = pallys[name].skills[b]
					if k and not done[name] then
						local score = k[1] * 10 + k[2]
						if not best or score > bestScore then best, bestScore = name, score end
					end
				end
				if best then done[best] = b taken[b] = true end
			end
		end
		for _, name in ipairs(mine) do
			local b = done[name] or 0
			if (tonumber(pallys[name].assign[class]) or 0) ~= b then
				pallys[name].assign[class] = b
				Send("ASSIGN " .. name .. " " .. class .. " " .. b)
				changed = changed + 1
			end
		end
	end
	if not quiet then SBF.Print(changed > 0 and ("blessings shared out among " .. #mine .. (#mine == 1 and " paladin." or " paladins.")) or "nothing to change.") end
	Changed()
end

-- the assignments, said in group chat
function SBF.Report()
	local list = SBF.PallyList()
	if #list == 0 then SBF.Print("no paladins here.") return end
	local channel = (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0 and "RAID" or ((GetNumPartyMembers and GetNumPartyMembers() or 0) > 0 and "PARTY" or nil)
	local function Say(text) if channel then SendChatMessage(text, channel) else SBF.Print(text) end end
	Say("Blessings:")
	for _, name in ipairs(list) do
		local p = pallys[name]
		local by = {}
		for c = 1, NCLASS do
			local b = tonumber(p.assign[c]) or 0
			if b > 0 and SBF.roster[c] then
				by[b] = by[b] or {}
				local cn = SBF.CLASSES[c]
				tinsert(by[b], cn == "PET" and "Pets" or ((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cn]) or cn))
			end
		end
		local parts = {}
		for b = 1, 4 do if by[b] then parts[#parts + 1] = SBF.BLESSING_NAMES[b] .. ": " .. table.concat(by[b], ", ") end end
		local aura = SBF.AURAS[tonumber(p.aura) or 0]
		if aura and aura.name then parts[#parts + 1] = aura.name end
		Say(name .. " - " .. (#parts > 0 and table.concat(parts, "; ") or "nothing"))
	end
end

-- ------------------------------------------------------------------------------------------------
-- events
-- ------------------------------------------------------------------------------------------------
-- The first time a paladin logs in with ShaggyBuffs it sets itself up: the blessings shared out (as "Auto" does)
-- and an aura chosen, so the bar is ready without opening the window. Never again after that, and nothing that
-- was already set is touched.
local function FirstSetup(tries)
	local char = SBF.Char()
	if char.setup or not isPaladin then return end
	local me = pallys[SBF.me]
	-- the spellbook may not be readable in the first moments
	if not me or not next(me.skills) then
		SBF.ScanSelf()
		if (tries or 0) < 5 then SBF.After(2, function() FirstSetup((tries or 0) + 1) end) end
		return
	end
	if InCombatLockdown() then SBF.After(5, function() FirstSetup(tries) end) return end
	char.setup = true
	local did = false
	if not next(char.assign) then SBF.AutoAssign(true) did = true end
	if (tonumber(char.aura) or 0) == 0 then
		local a = SBF.NextAura(SBF.me, 0)
		if a > 0 then SBF.SetAura(SBF.me, a) did = true end
	end
	if did then
		SBF.Print("set up for you: blessings for every class and an aura. Right-click the gem on the bar to change them.")
		if SBF.BarLayout then SBF.BarLayout() end
	end
end

tinsert(SBF.onLogin, function()
	SBF.ScanSelf()
	SBF.ScanGroup()
	SBF.After(3, FirstSetup)
	local wasIn = SBF.InGroup()
	local known = 0

	SBF.On("CHAT_MSG_ADDON", function(prefix, msg, channel, sender)
		if prefix ~= PREFIX or type(msg) ~= "string" then return end
		if channel ~= "PARTY" and channel ~= "RAID" and channel ~= "BATTLEGROUND" then return end
		Parse(sender, msg)
	end)

	local function Roster()
		SBF.ScanGroup()
		local inGroup = SBF.InGroup()
		local n = 0
		for _ in pairs(names) do n = n + 1 end
		if inGroup and not wasIn then
			-- just joined: say who you are, ask who they are
			SBF.After(2, function() SBF.SendSelf() SBF.Request() end)
		elseif inGroup and n > known then
			SBF.After(3, SBF.Request)
		end
		wasIn, known = inGroup, n
		Changed()
	end
	SBF.On("PARTY_MEMBERS_CHANGED", Roster)
	SBF.On("RAID_ROSTER_UPDATE", Roster)
	SBF.On("UNIT_PET", Roster)
	SBF.On("PLAYER_ENTERING_WORLD", function()
		Roster()
		if SBF.InGroup() then SBF.After(4, function() SBF.SendSelf() SBF.Request() end) end
	end)

	local function Spells()
		SBF.ScanSelf()
		SBF.SendSelf()
		Changed()
	end
	SBF.On("LEARNED_SPELL_IN_TAB", Spells)
	SBF.On("ACTIVE_TALENT_GROUP_CHANGED", Spells)
	SBF.On("CHARACTER_POINTS_CHANGED", Spells)
	local symbols = -1
	SBF.On("BAG_UPDATE", function()
		if not isPaladin or not GetItemCount then return end
		local n = GetItemCount(SYMBOL) or 0
		if n == symbols then return end
		symbols = n
		if pallys[SBF.me] then pallys[SBF.me].symbols = n end
		Send("SYMCOUNT " .. n)
		if SBF.WindowUpdate then SBF.WindowUpdate() end
	end)
	known = 0
	for _ in pairs(names) do known = known + 1 end
end)
