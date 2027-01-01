--[[
	ShaggyMaps: trainers and flight masters on the map and the minimap (new code by Shaggy).
	  Class trainers        your own class's (or all, or none), and for a hunter those who teach pets
	  Profession trainers   those of your professions (or all, with riding and weapons too; or none). Not of the other side's
	  Flight masters        all, or only those you have not discovered yet. Which you know is learned when you open a flight
	                        map: one opened on each continent is enough. The ones still missing are green
	  Mailboxes, repairs, innkeepers, bankers, auctioneers; stable masters for hunters; spirit healers while you are dead (or always).
	                        Each can be switched off
	Click one: the arrow points to it. /smaps flight, /smaps trainer, /smaps mining (any profession), /smaps mailbox, repair,
	inn, bank, auction, stable, healer: the nearest one.
	Who stands where comes from the server's own data (People.lua, made by build-people.py). The icons are the game's own.
]]
local SM = ShaggyMaps
local P = ShaggyMapsPeople
if not P then return end
local S = {}
SM.S = S
local sqrt, cos, sin = math.sqrt, math.cos, math.sin
local GREY = "|cff9c9c9c"
local NAME, TITLE, SIDE, KIND, KEY, RANK = 1, 2, 3, 4, 5, 6

local CLASS = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", [11] = "DRUID" }
local function Pic(f) return { [[Interface\Icons\]] .. f, 0.08, 0.92, 0.08, 0.92 } end
local PROF = {
	["Alchemy"] = Pic("Trade_Alchemy"), ["Blacksmithing"] = Pic("Trade_BlackSmithing"), ["Enchanting"] = Pic("Trade_Engraving"),
	["Engineering"] = Pic("Trade_Engineering"), ["Herbalism"] = Pic("Spell_Nature_NatureTouchGrow"), ["Inscription"] = Pic("INV_Inscription_Tradeskill01"),
	["Jewelcrafting"] = Pic("INV_Misc_Gem_01"), ["Leatherworking"] = Pic("INV_Misc_ArmorKit_17"), ["Mining"] = Pic("Trade_Mining"),
	["Skinning"] = Pic("INV_Misc_Pelt_Wolf_01"), ["Tailoring"] = Pic("Trade_Tailoring"), ["Cooking"] = Pic("INV_Misc_Food_15"),
	["First Aid"] = Pic("Spell_Holy_SealOfSacrifice"), ["Fishing"] = Pic("Trade_Fishing"), ["Riding"] = Pic("Ability_Mount_RidingHorse"),
}
local OTHER = { R = PROF["Riding"], W = Pic("INV_Sword_04"), T = Pic("Ability_Hunter_BeastTaming"), F = { [[Interface\Minimap\Tracking\FlightMaster]], 0, 1, 0, 1 } }
local function Track(f) return { [[Interface\Minimap\Tracking\]] .. f, 0, 1, 0, 1 } end
OTHER.M, OTHER.V, OTHER.I, OTHER.B, OTHER.A, OTHER.S = Track("Mailbox"), Track("Repair"), Track("Innkeeper"), Track("Banker"), Track("Auctioneer"), Track("StableMaster")
OTHER.G = Pic("Spell_Holy_Resurrection")
-- those with a switch of their own: kind, name, what /smaps calls it, a word more
S.PLACES = {
	{ "M", "Mailboxes", "mailbox" }, { "V", "Repairs", "repair" }, { "I", "Innkeepers", "inn" }, { "B", "Bankers", "bank" }, { "A", "Auctioneers", "auction" },
	{ "S", "Stable masters", "stable", "Only on a hunter." }, { "G", "Spirit healers", "healer", "While you are dead. The box beside it: always." },
}
local PLACE = {}
for _, p in ipairs(S.PLACES) do PLACE[p[1]] = p end
local CLASSES = [[Interface\Glues\CharacterCreate\UI-CharacterCreate-Classes]]
local classPic = {}
function S.Icon(kind, key)
	if kind == "C" then
		local token = CLASS[tonumber(key)]
		if not classPic[key] then
			local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
			-- (a little in from the edge: the frame painted around it goes)
			classPic[key] = c and { CLASSES, c[1] + 0.015, c[2] - 0.015, c[3] + 0.015, c[4] - 0.015 } or { [[Interface\GossipFrame\TrainerGossipIcon]], 0, 1, 0, 1 }
		end
		return classPic[key]
	end
	return kind == "P" and PROF[key] or OTHER[kind] or OTHER.W
end

-- ------------------------------------------------------------------------------------------------
-- the flight paths you know
-- ------------------------------------------------------------------------------------------------
local function Mine(what)
	local db = SM.DB()
	db[what] = type(db[what]) == "table" and db[what] or {}
	local key = (GetRealmName() or "?") .. "-" .. (UnitName("player") or "?")
	db[what][key] = type(db[what][key]) == "table" and db[what][key] or {}
	return db[what][key]
end
local function Land(zone) return SM.Arrow and SM.Arrow.EDGE[zone or ""] and SM.Arrow.EDGE[zone][2] end
-- true, false, or nil when no flight map of that land has been opened yet
function S.Knows(node, zone)
	local mine = Mine("flights")
	if mine[node] then return true end
	local land = Land(zone)
	if land and mine["@" .. land] then return false end
end
local function ReadFlights()
	local mine, any = Mine("flights"), false
	for i = 1, NumTaxiNodes() do
		local name, kind = TaxiNodeName(i), TaxiNodeGetType(i)
		if name and kind and kind ~= "NONE" then mine[name] = true any = true end
	end
	local land = Land(GetRealZoneText())
	if any and land then mine["@" .. land] = true end
end

-- "New flight path discovered!": the game says so when you first speak to a flight master, and opens no flight map
-- then. The flight master you stand at is the one: the nearest of your side, within a hundred yards.
local function NewFlight()
	local A = SM.Arrow
	if not (A and A.Here and A.Yards) then return end
	local land, w, n = A.Here()
	if not land then return end
	local side = UnitFactionGroup("player") == "Horde" and "H" or "A"
	local best, far
	for zone, at in pairs(P.at) do
		for i = 1, #at, 3 do
			local who = P.npc[at[i]]
			if who and who[KIND] == "F" and (who[SIDE] == "" or who[SIDE] == side) then
				local l, ww, nn = A.Yards(zone, at[i + 1] / 1000, at[i + 2] / 1000)
				if l and l == land then
					local d = (ww - w) ^ 2 + (nn - n) ^ 2
					if not far or d < far then best, far = who[KEY], d end
				end
			end
		end
	end
	if best and far < 100 * 100 then Mine("flights")[best] = true return true end
end

-- ------------------------------------------------------------------------------------------------
-- who is shown
-- ------------------------------------------------------------------------------------------------
local function Shown(n, zone)
	local side = UnitFactionGroup("player") == "Horde" and "H" or "A"
	if n[SIDE] ~= "" and n[SIDE] ~= side then return false end
	local show = SM.DB().people
	local kind = n[KIND]
	local _, class = UnitClass("player")
	if kind == "F" then
		if show.F == "off" then return false end
		return show.F ~= "new" or S.Knows(n[KEY], zone) ~= true
	elseif PLACE[kind] then
		if show[kind] == false then return false end
		return kind == "G" and (show.always or UnitIsDeadOrGhost("player")) or kind == "S" and class == "HUNTER" or kind ~= "G" and kind ~= "S"
	elseif kind == "C" or kind == "T" then
		if show.C == "off" then return false end
		if show.C == "all" then return true end
		return kind == "T" and class == "HUNTER" or CLASS[tonumber(n[KEY])] == class
	end
	if show.P == "off" then return false end
	if show.P == "all" then return true end
	return kind == "P" and S.Skill(n[KEY]) ~= nil
end
local skills
function S.Skill(name)
	if not skills then
		skills = {}
		for i = 1, GetNumSkillLines() do
			local n, head, _, rank = GetSkillLineInfo(i)
			if n and not head then skills[n] = rank end
		end
	end
	return skills[name]
end

-- the marks of a zone: { x, y, kind =, key =, { number, person } ... }. Those of one kind that stand together are one
local lists = {}
local function List(zone)
	local l = lists[zone]
	if l then return l end
	l = {}
	local at = P.at[zone] or {}
	for i = 1, #at, 3 do
		local n, x, y = P.npc[at[i]], at[i + 1] / 1000, at[i + 2] / 1000
		if n and Shown(n, zone) then
			local with
			-- (a market street of smiths is one mark)
			local wide = PLACE[n[KIND]] and 1.6 or 1
			for _, m in ipairs(l) do
				if m.kind == n[KIND] and m.key == n[KEY] and math.abs(m[1] - x) < 0.012 * wide and math.abs(m[2] - y) < 0.018 * wide then with = m break end
			end
			if with then
				local known
				for _, o in ipairs(with.who) do if o == n then known = true end end
				if not known then tinsert(with.who, n) end
			else l[#l + 1] = { x, y, kind = n[KIND], key = n[KEY], zone = zone, who = { n } } end
		end
	end
	lists[zone] = l
	return l
end
function S.Again() lists, skills = {}, nil S.WorldPins() S.MiniPins() end

local function Tell(tip, m)
	tip:ClearLines()
	if m.kind == "F" then
		tip:AddLine(m.key, 1, 0.82, 0)
		local know = S.Knows(m.key, m.zone)
		if know then tip:AddLine("You have this flight path.", 0.4, 0.9, 0.4)
		elseif know == false then tip:AddLine("Not discovered yet", 0.3, 1, 0.3)
		else tip:AddLine("Open a flight map on this continent once, to see which you have.", 0.6, 0.6, 0.6, true) end
	end
	if PLACE[m.kind] and m.kind ~= "M" then tip:AddLine(({ V = "Repairs", I = "Innkeeper", B = "Banker", A = "Auctioneer", S = "Stable master", G = "Spirit healer" })[m.kind], 1, 0.82, 0) end
	for i, n in ipairs(m.who) do
		if m.kind == "G" then break end
		if i > 8 then tip:AddLine(GREY .. "and " .. #m.who - 8 .. " more|r") break end
		tip:AddLine(n[NAME], 1, 1, 1)
		if n[TITLE] ~= "" and (i == #m.who or m.who[i + 1][TITLE] ~= n[TITLE]) then tip:AddLine("  " .. n[TITLE], 0.62, 0.62, 0.62) end
	end
	if m.kind == "P" then
		local have, top = S.Skill(m.key), 0
		for _, n in ipairs(m.who) do top = math.max(top, n[RANK] or 0) end
		if have and top > 0 then tip:AddLine(("Teaches up to skill %d; yours is %d"):format(top, have), have <= top and 0.4 or 0.62, have <= top and 0.9 or 0.62, have <= top and 0.4 or 0.62) end
	end
	tip:AddLine(GREY .. "Click: the arrow|r")
	tip:Show()
end
local function Go(m)
	if not SM.Arrow then return end
	local n = m.who[1]
	SM.Arrow.Follow({ m.zone, m[1], m[2], m.kind == "F" and m.key or n[NAME], text = m.kind == "F" and "Flight master" or n[TITLE] ~= "" and n[TITLE] or nil, icon = S.Icon(m.kind, m.key) })
end

local function Make(parent)
	local p = CreateFrame("Button", nil, parent)
	p.shaggyPin = true
	p.tex = p:CreateTexture(nil, "OVERLAY")
	p.tex:SetAllPoints()
	p:SetScript("OnEnter", function(self)
		local t = parent == Minimap and GameTooltip or SM.Tip()
		t:SetOwner(self, parent == Minimap and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
		Tell(t, self.mark)
	end)
	p:SetScript("OnLeave", function() SM.Tip():Hide() GameTooltip:Hide() end)
	p:SetScript("OnClick", function(self) Go(self.mark) end)
	return p
end
local function Dress(p, m, size)
	local i = S.Icon(m.kind, m.key)
	p.mark = m
	-- (a mark is used again for others: a picture the game does not have would leave the one before it standing)
	p.tex:SetTexture(nil)
	p.tex:SetTexture(i[1])
	p.tex:SetTexCoord(i[2], i[3], i[4], i[5])
	if m.kind == "F" and S.Knows(m.key, m.zone) == false then p.tex:SetVertexColor(0.3, 1, 0.3) else p.tex:SetVertexColor(1, 1, 1) end
	p:SetWidth(size) p:SetHeight(size)
end

-- ------------------------------------------------------------------------------------------------
-- on the map, on the minimap
-- ------------------------------------------------------------------------------------------------
local pins, used, mini, miniUsed = {}, 0, {}, 0
function S.WorldPins()
	local map = rawget(_G, "WorldMapDetailFrame")
	if not map then return end
	local n = 0
	local zone = SM.DB().people.world and map:IsVisible() and SM.MapZone()
	if zone and P.at[zone] then
		local parent = rawget(_G, "WorldMapButton") or map
		local w, h, size = map:GetWidth(), map:GetHeight(), 15 * SM.Size("people") * SM.PinScale()
		for _, m in ipairs(List(zone)) do
			n = n + 1
			local p = pins[n]
			if not p then p = Make(parent) pins[n] = p end
			Dress(p, m, size)
			p:SetFrameLevel(parent:GetFrameLevel() + 4)
			p:ClearAllPoints()
			p:SetPoint("CENTER", map, "TOPLEFT", m[1] * w, -m[2] * h)
			p:Show()
		end
	end
	for i = n + 1, used do pins[i]:Hide() end
	used = n
	return n
end

function S.MiniPins()
	local n = 0
	local zone = GetRealZoneText()
	local info = SM.data.zones[zone or ""]
	if SM.DB().people.mini and info and P.at[zone] and SM.MapZone() == zone then
		local px, py = GetPlayerMapPosition("player")
		if px > 0 or py > 0 then
			local radius, half, size = SM.Across() / 2, Minimap:GetWidth() / 2, 13 * SM.Size("people")
			local turn = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or 0
			local c, s = cos(turn), sin(turn)
			for _, m in ipairs(List(zone)) do
				local east, north = (m[1] - px) * info[4], (py - m[2]) * info[5]
				if east * east + north * north < (radius * 0.94) ^ 2 then
					n = n + 1
					local p = mini[n]
					if not p then p = Make(Minimap) mini[n] = p end
					if p.mark ~= m or p.size ~= size then Dress(p, m, size) p.size = size end
					p:SetFrameLevel(Minimap:GetFrameLevel() + 2)
					p:ClearAllPoints()
					p:SetPoint("CENTER", Minimap, "CENTER", (east * c + north * s) / radius * half, (north * c - east * s) / radius * half)
					p.mx, p.my, p.gone = m[1], m[2], nil
					p:Show()
				end
			end
		end
	end
	for i = n + 1, miniUsed do mini[i]:Hide() mini[i].mark = nil end
	miniUsed = n
	SM.Moves("people", mini, n)
	return n
end

-- ------------------------------------------------------------------------------------------------
-- the nearest one: /smaps flight, /smaps trainer, /smaps mining
-- ------------------------------------------------------------------------------------------------
function S.Find(what)
	local A = SM.Arrow
	if not A then return false end
	what = what:lower()
	local _, class = UnitClass("player")
	local prof
	for name in pairs(PROF) do if name:lower() == what then prof = name end end
	local place
	for _, p in ipairs(S.PLACES) do if p[3] == what or p[2]:lower() == what or p[2]:lower() == what .. "s" then place = p[1] end end
	if what ~= "flight" and what ~= "trainer" and not prof and not place then return false end
	local side = UnitFactionGroup("player") == "Horde" and "H" or "A"
	local land, w, n = A.Here()
	local best, far
	for zone, at in pairs(P.at) do
		for i = 1, #at, 3 do
			local who = P.npc[at[i]]
			local k = who[KIND]
			local fits = place and k == place or what == "flight" and k == "F" or what == "trainer" and k == "C" and CLASS[tonumber(who[KEY])] == class and who[TITLE] ~= "Portal Trainer"
				or prof and (k == "P" and who[KEY] == prof or prof == "Riding" and k == "R")
			if fits and (who[SIDE] == "" or who[SIDE] == side) then
				local l, ww, nn = A.Yards(zone, at[i + 1] / 1000, at[i + 2] / 1000)
				if l and l == land then
					local d = (ww - w) ^ 2 + (nn - n) ^ 2
					if not far or d < far then best, far = { at[i + 1] / 1000, at[i + 2] / 1000, zone = zone, kind = k, key = who[KEY], who = { who } }, d end
				end
			end
		end
	end
	if not best then SM.Print("none is known on this continent.") return true end
	Go(best)
	SM.Print(("the arrow points to %s, %s (%d yards)."):format(best.who[1][NAME], best.zone, sqrt(far)))
	return true
end

-- ------------------------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "WORLD_MAP_UPDATE", "TAXIMAP_OPENED", "SKILL_LINES_CHANGED", "ZONE_CHANGED_NEW_AREA",
	"PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "UI_INFO_MESSAGE" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, event, text)
	if event == "UI_INFO_MESSAGE" then
		if text and text == ERR_NEWTAXIPATH and NewFlight() then S.Again() end
	elseif event == "WORLD_MAP_UPDATE" then S.WorldPins()
	elseif event == "ZONE_CHANGED_NEW_AREA" then S.MiniPins()
	else
		if event == "TAXIMAP_OPENED" then ReadFlights() end
		S.Again()
	end
end)
local wait = 0
ev:SetScript("OnUpdate", function(_, e)
	wait = wait + e
	if wait < 0.15 then return end
	wait = 0
	if SM.Moved("people") then S.MiniPins() end
end)
