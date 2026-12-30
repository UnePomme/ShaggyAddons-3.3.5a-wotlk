--[[
	ShaggyMaps: the arrow (new code by Shaggy; it does what TomTom does, written fresh). It points to one thing at a time:
	  a quest      the nearest place to do what is left of it, then whom to hand it in to. Right-click the quest in the
	               tracker, or by itself the nearest of the tracked quests (a setting)
	  a mark       left-click any quest mark on the map
	  a place      /way 45 60 name, /way Elwynn Forest 45 60 name, or Ctrl + right-click on the map. Several: one after the other
	  your body    while you are a ghost
	It is green when you walk the right way and red when you walk away from it; there, it becomes the mark of what to do.
	Left-drag moves it, right-click ends it.
]]
local SM = ShaggyMaps
local A = {}
SM.Arrow = A
local Q = SM.Q
local floor, sqrt, pi, atan2, abs, min, max = math.floor, math.sqrt, math.pi, math.atan2, math.abs, math.min, math.max
local STAR = [[Interface\TargetingFrame\UI-RaidTargetingIcon_1]]
local SKULL = [[Interface\TargetingFrame\UI-RaidTargetingIcon_8]]

-- each zone: the number of its map, the land it is on (a straight line leads from one to the other only on the same land),
-- its west and north edge, how wide and how high it is, in yards. From the game's own table (WorldMapArea.dbc)
local EDGE = {
	["Alterac Mountains"]={15,0,783.3,1500.0,2800.0,1866.7}, ["Arathi Highlands"]={16,0,-866.7,-133.3,3600.0,2400.0},
	["Ashenvale"]={43,1,1700.0,4672.9,5766.7,3843.7}, ["Azshara"]={181,1,-3277.1,5341.7,5070.8,3381.2},
	["Azuremyst Isle"]={464,5301,-10500.0,-2793.8,4070.8,2714.6}, ["Badlands"]={17,0,-2079.2,-5889.6,2487.5,1658.3},
	["Blade's Edge Mountains"]={475,530,8845.8,4408.3,5425.0,3616.7},
	["Blasted Lands"]={19,0,-1241.7,-10566.7,3350.0,2233.3}, ["Bloodmyst Isle"]={476,5301,-10075.0,-758.3,3262.5,2175.0},
	["Borean Tundra"]={486,571,8570.8,4897.9,5764.6,3843.7}, ["Burning Steppes"]={29,0,-266.7,-7031.2,2929.2,1952.1},
	["Crystalsong Forest"]={510,571,1443.8,6502.1,2722.9,1814.6}, ["Dalaran"]={504,571,1052.5,6066.7,830.0,553.4},
	["Darkshore"]={42,1,2941.7,8333.3,6550.0,4366.7}, ["Darnassus"]={381,1,2938.4,10238.3,1058.3,705.7},
	["Deadwind Pass"]={32,0,-833.3,-9866.7,2500.0,1666.7}, ["Desolace"]={101,1,4233.3,452.1,4495.8,2997.9},
	["Dragonblight"]={488,571,3627.1,5575.0,5608.3,3739.6}, ["Dun Morogh"]={27,0,1802.1,-3877.1,4925.0,3283.3},
	["Durotar"]={4,1,-1962.5,1808.3,5287.5,3525.0}, ["Duskwood"]={34,0,833.3,-9716.7,2700.0,1800.0},
	["Dustwallow Marsh"]={141,1,-975.0,-2033.3,5250.0,3500.0},
	["Eastern Plaguelands"]={23,0,-2287.5,3704.2,4031.2,2687.5}, ["Elwynn Forest"]={30,0,1535.4,-7939.6,3470.8,2314.6},
	["Eversong Woods"]={462,5300,-4487.5,11041.7,4925.0,3283.3}, ["Felwood"]={182,1,1641.7,7133.3,5750.0,3833.3},
	["Feralas"]={121,1,5441.7,-2366.7,6950.0,4633.3}, ["Ghostlands"]={463,5300,-5283.3,8266.7,3300.0,2200.0},
	["Grizzly Hills"]={490,571,-1110.4,5516.7,5250.0,3500.0},
	["Hellfire Peninsula"]={465,530,5539.6,1481.2,5164.6,3443.7},
	["Hillsbrad Foothills"]={24,0,1066.7,400.0,3200.0,2133.3}, ["Howling Fjord"]={491,571,-1397.9,3116.7,6045.8,4031.2},
	["Hrothgar's Landing"]={541,571,2797.9,10781.2,3677.1,2452.1}, ["Icecrown"]={492,571,5443.8,9427.1,6270.8,4181.2},
	["Ironforge"]={341,0,-713.6,-4569.2,790.6,527.6}, ["Isle of Quel'Danas"]={499,5300,-5302.1,13568.7,3327.1,2218.7},
	["Loch Modan"]={35,0,-1993.7,-4487.5,2758.3,1839.6}, ["Moonglade"]={241,1,-1381.2,8491.7,2308.3,1539.6},
	["Mulgore"]={9,1,2047.9,-272.9,5137.5,3425.0}, ["Nagrand"]={477,530,10295.8,41.7,5525.0,3683.3},
	["Netherstorm"]={479,530,5483.3,5456.2,5575.0,3716.7}, ["Orgrimmar"]={321,1,-3680.6,2273.9,1402.6,935.4},
	["Redridge Mountains"]={36,0,-1570.8,-8575.0,2170.8,1447.9}, ["Searing Gorge"]={28,0,-322.9,-6100.0,2231.2,1487.5},
	["Shadowmoon Valley"]={473,530,4225.0,-1947.9,5500.0,3666.7},
	["Sholazar Basin"]={493,571,6929.2,7287.5,4356.2,2904.2}, ["Silithus"]={261,1,2537.5,-5958.3,3483.3,2322.9},
	["Silvermoon City"]={480,5300,-6400.8,10153.7,1211.5,806.8},
	["Silverpine Forest"]={21,0,3450.0,1666.7,4200.0,2800.0},
	["Stonetalon Mountains"]={81,1,3245.8,2916.7,4883.3,3256.2}, ["Stormwind City"]={301,0,1722.9,-7995.8,1737.5,1158.3},
	["Stranglethorn Vale"]={37,0,2220.8,-11168.8,6381.2,4254.2},
	["Swamp of Sorrows"]={38,0,-2222.9,-9620.8,2293.8,1529.2}, ["Tanaris"]={161,1,-218.7,-5875.0,6900.0,4600.0},
	["Teldrassil"]={41,1,3814.6,11831.2,5091.7,3393.8}, ["Terokkar Forest"]={478,530,7083.3,-1000.0,5400.0,3600.0},
	["The Barrens"]={11,1,2622.9,1612.5,10133.3,6756.2}, ["The Exodar"]={471,5301,-11066.4,-3609.7,1056.8,704.7},
	["The Hinterlands"]={26,0,-1575.0,1466.7,3850.0,2566.7}, ["The Storm Peaks"]={495,571,1841.7,10197.9,7112.5,4741.7},
	["Thousand Needles"]={61,1,-433.3,-3966.7,4400.0,2933.3}, ["Thunder Bluff"]={362,1,516.7,-850.0,1043.7,695.8},
	["Tirisfal Glades"]={20,0,3033.3,3837.5,4518.7,3012.5}, ["Un'Goro Crater"]={201,1,533.3,-5966.7,3700.0,2466.7},
	["Undercity"]={382,0,873.2,1877.9,959.4,640.1}, ["Western Plaguelands"]={22,0,416.7,3366.7,4300.0,2866.7},
	["Westfall"]={39,0,3016.7,-9400.0,3500.0,2333.3}, ["Wetlands"]={40,0,-389.6,-2147.9,4135.4,2756.2},
	["Wintergrasp"]={501,571,4329.2,5716.7,2975.0,1983.3}, ["Winterspring"]={281,1,-316.7,8533.3,7100.0,4733.3},
	["Zangarmarsh"]={467,530,9475.0,1935.4,5027.1,3352.1}, ["Zul'Drak"]={496,571,-600.0,7668.7,4993.8,3329.2},
}
A.EDGE = EDGE
local byMap = {}
for name, e in pairs(EDGE) do byMap[e[1]] = name end
-- (under Dalaran: the second floor of its map)
local UNDER = { 504, 571, 915.9, 5975.3, 563.2, 375.5 }

local myKey
function A.Key()
	if myKey then return myKey end
	local realm, name = GetRealmName(), UnitName("player")
	local key = (realm or "?") .. "-" .. (name or "?")
	if realm and name and name ~= UNKNOWNOBJECT then myKey = key end
	return key
end
local function Mine(what)
	local db = SM.DB()
	if type(db[what]) ~= "table" then db[what] = {} end
	return db[what]
end
-- the places set with /way, of this character
function A.Ways()
	local all, key = Mine("ways"), A.Key()
	all[key] = type(all[key]) == "table" and all[key] or {}
	return all[key]
end
-- what is followed: { quest = number } or a place { zone, x, y, text }
function A.Followed() return Mine("follow")[A.Key()] end

-- ------------------------------------------------------------------------------------------------
-- places, in yards
-- ------------------------------------------------------------------------------------------------
-- a place on a zone's map (0 to 1) -> land, yards west, yards north
function A.Yards(zone, x, y)
	local e = EDGE[zone or ""]
	if not e or not x then return nil end
	return e[2], e[3] - x * e[5], e[4] - y * e[6]
end

-- where you are: read off the map, open or not. (Not told while the open map shows a place you are not in: then the last
-- known is kept)
local here, asked = { at = -100 }, -10
local function OnThisMap(x, y)
	if not x or (x == 0 and y == 0) then return nil end
	local zone = byMap[(GetCurrentMapAreaID() or 0) - 1]
	if not zone then return nil end
	local level = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
	local e = zone == "Dalaran" and level == 2 and UNDER or EDGE[zone]
	return e[2], e[3] - x * e[5], e[4] - y * e[6], zone
end
function A.Here()
	local land, w, n, zone = OnThisMap(GetPlayerMapPosition("player"))
	local now = GetTime()
	if land then
		here.land, here.w, here.n, here.zone, here.at = land, w, n, zone, now
	elseif not (WorldMapFrame and WorldMapFrame:IsVisible()) then
		-- (closed, the map is where you are: asked for again now and then. In a dungeon there is no answer)
		if now - asked > 2 and not IsInInstance() then asked = now SetMapToCurrentZone() end
		if now - here.at > 3 then here.land = nil end
	end
	if here.land then return here.land, here.w, here.n, here.zone end
end

-- ------------------------------------------------------------------------------------------------
-- where a quest's marks are: quest -> list of { mark, zone, land, west, north }
-- ------------------------------------------------------------------------------------------------
local spots = {}
function A.Reindex()
	spots = {}
	if not Q then return end
	for zone, list in pairs(Q.zones) do
		for _, m in ipairs(list) do
			if m.kind ~= "take" then
				local land, w, n = A.Yards(zone, m.x, m.y)
				if land then
					local last
					for _, e in ipairs(m) do
						if e.id ~= last then
							last = e.id
							local s = spots[e.id]
							if not s then s = {} spots[e.id] = s end
							s[#s + 1] = { m, zone, land, w, n }
						end
					end
				end
			end
		end
	end
	A.looked = nil
end

-- the nearest of them: the spot, and how many yards. Where there is none on your land: the first of another, and nil
function A.Nearest(id)
	local list = spots[id]
	if not list or #list == 0 then return nil end
	local land, w, n = A.Here()
	local best, far
	for _, s in ipairs(list) do
		if s[3] == land then
			local d = (s[4] - w) ^ 2 + (s[5] - n) ^ 2
			if not far or d < far then best, far = s, d end
		end
	end
	if best then return best, sqrt(far) end
	return list[1], nil
end
function A.InZone(id, zone)
	for _, s in ipairs(spots[id] or {}) do if s[2] == zone then return true end end
	return false
end

-- ------------------------------------------------------------------------------------------------
-- what to point to
-- ------------------------------------------------------------------------------------------------
local target            -- { zone, land, west, north, title, text, icon, near, way, id }
local function Icon(m)
	if m.kind ~= "todo" then return Q.IconOf(m) end
	return Q.JOB[m[1].job or ""] or Q.GEAR
end
local function FromSpot(id, s)
	local m = s[1]
	local entry
	for _, e in ipairs(m) do if e.id == id then entry = e break end end
	local log = Q.log[id]
	local text
	if m.kind == "hand" then text = "Hand in: " .. (entry and entry.who or "?")
	else
		local part = log and entry and log.parts[entry.part or 0]
		text = part and part.text or entry and entry.who
	end
	if entry and entry.inside then text = (text and text .. "\n" or "") .. "inside: " .. entry.inside end
	return { zone = s[2], land = s[3], w = s[4], n = s[5], title = Q.Get(id) and Q.Get(id).title or log and log.title or "?", text = text, icon = Icon(m), near = m.kind == "hand" and 6 or 12, id = id, mark = m }
end

-- the way to your body, while you are a ghost. nil: the arrow shows it; "off": you sent the arrow away (nothing is
-- shown until you are alive again); "other": you picked something else to follow
local body
local function Choose()
	local db = SM.DB()
	if not UnitIsGhost("player") then body = nil
	elseif body == "off" then return nil
	elseif db.qCorpse and not body then
		local x, y = GetCorpseMapPosition()
		local land, w, n, zone = OnThisMap(x, y)
		if land then return { zone = zone, land = land, w = w, n = n, title = "Your body", icon = { SKULL }, near = 30, body = true } end
	end
	local f = A.Followed()
	if f and f.quest and Q then
		local s, far = A.Nearest(f.quest)
		-- (no jumping to and fro between two that are as near: another only when it is clearly nearer)
		if s and target and target.id == f.quest and far then
			for _, old in ipairs(spots[f.quest]) do
				if old[1] == target.mark then
					local land, w, n = A.Here()
					if old[3] == land and sqrt((old[4] - w) ^ 2 + (old[5] - n) ^ 2) - far < 15 then s = old end
					break
				end
			end
		end
		if s then return FromSpot(f.quest, s) end
		if Q.log[f.quest] then return { title = Q.log[f.quest].title, text = "No place is known for it.", id = f.quest } end
	elseif f and f[1] then
		local land, w, n = A.Yards(f[1], f[2], f[3])
		return { zone = f[1], land = land, w = w, n = n, title = f[4] or ("%.0f, %.0f"):format(f[2] * 100, f[3] * 100), text = f.text, icon = f.icon or { STAR }, near = 8, way = f }
	end
	if db.qNear and Q and SM.Watched then
		local best, far, which
		for _, id in ipairs(SM.Watched()) do
			local s, d = A.Nearest(id)
			if s and d and (not far or d < far - (target and target.id == which and 15 or 0)) then best, far, which = s, d, id end
		end
		if best then return FromSpot(which, best) end
	end
end

local function Told() if SM.TrackerSoon then SM.TrackerSoon() end end
function A.Follow(what)
	if what and not SM.DB().qArrow then
		SM.DB().qArrow = true
	end
	if what and UnitIsGhost("player") then body = "other" end
	Mine("follow")[A.Key()] = what
	target, A.looked = nil, nil
	Told()
	if Q then Q.WorldPins() end
end
function A.FollowQuest(id)
	local f = A.Followed()
	A.Follow(not (f and f.quest == id) and { quest = id } or nil)
end

-- the next of the places set: the nearest
local function NextWay()
	local best, far
	local land, w, n = A.Here()
	for _, way in ipairs(A.Ways()) do
		local l, ww, nn = A.Yards(way[1], way[2], way[3])
		local d = l and l == land and (ww - w) ^ 2 + (nn - n) ^ 2 or 1e12
		if not far or d < far then best, far = way, d end
	end
	return best
end
local peeks = {}              -- the places the finder has shown on the map: they stay until taken away, or until a reload
function A.Drop(way)
	-- (after a reload the one followed and the one in the list are copies of each other)
	local function Same(a) return a and a[1] and a[1] == way[1] and a[2] == way[2] and a[3] == way[3] end
	for i, other in ipairs(A.Ways()) do if Same(other) then tremove(A.Ways(), i) break end end
	for i = #peeks, 1, -1 do if Same(peeks[i]) then tremove(peeks, i) end end
	if Same(A.Followed()) then A.Follow(NextWay()) end
	if Q then Q.WorldPins() end
	A.Stars()
end
function A.AddWay(zone, x, y, text)
	local way = { zone, x, y, text ~= "" and text or nil }
	tinsert(A.Ways(), way)
	A.Follow(way)
	A.Stars()
	SM.Print(("the arrow points to %s, %.1f, %.1f%s."):format(zone, x * 100, y * 100, way[4] and " (" .. way[4] .. ")" or ""))
	return way
end

-- ------------------------------------------------------------------------------------------------
-- the arrow itself. Its picture holds 128 of them, 16 in a row, each turned a little further to the left
-- ------------------------------------------------------------------------------------------------
local frame
local function Place()
	local p = SM.DB().arrowPos
	frame:SetScale(SM.Size("arrow"))
	frame:ClearAllPoints()
	if p then frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", p[1] / frame:GetScale(), p[2] / frame:GetScale())
	else frame:SetPoint("CENTER", UIParent, "CENTER", 0, -47 / frame:GetScale()) end
end

local function Create()
	frame = CreateFrame("Frame", "ShaggyMapsArrow", UIParent)
	A.frame = frame
	frame:SetWidth(64) frame:SetHeight(64)
	frame:SetFrameStrata("MEDIUM")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self) if not SM.DB().qLock then self:StartMoving() end end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local x, y = self:GetCenter()
		if x then SM.DB().arrowPos = { x * self:GetScale(), y * self:GetScale() } end
		Place()
	end)
	frame:SetScript("OnMouseUp", function(_, mouse)
		if mouse == "RightButton" and target and target.body then
			-- (what you were following stays as it is)
			body, target, A.looked = "off", nil, nil
			GameTooltip:Hide()
			frame:Hide()
			SM.Print("the arrow is off until you are alive again.")
		elseif mouse == "RightButton" and target then
			if target.way then A.Drop(target.way) else A.Follow(nil) end
			if SM.DB().qNear and not A.Followed() then SM.Print("the arrow goes to the nearest quest by itself; /smaps can switch that off.") end
			GameTooltip:Hide()
		end
	end)
	frame:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(target and target.title or "The arrow")
		if target and target.zone then GameTooltip:AddLine(target.zone, 1, 1, 1) end
		GameTooltip:AddLine((SM.DB().qLock and "" or "Drag to move. ") .. "Right-click: stop pointing.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
	frame.tex = frame:CreateTexture(nil, "ARTWORK")
	frame.tex:SetTexture([[Interface\AddOns\ShaggyMaps\Arrow]])
	frame.tex:SetAllPoints()
	frame.icon = CreateFrame("Frame", nil, frame)
	frame.icon.tex = frame.icon:CreateTexture(nil, "ARTWORK")
	frame.icon.tex:SetAllPoints()
	frame.icon:SetWidth(36) frame.icon:SetHeight(36)
	frame.icon:SetPoint("CENTER")
	local above
	for i, k in ipairs({ { "title", 16, 1, 0.82, 0 }, { "text", 13, 0.95, 0.92, 0.85 }, { "far", 14, 1, 1, 1 } }) do
		local t = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		t.skinSize = k[2]
		t:SetWidth(240)
		t:SetJustifyH("CENTER")
		t:SetPoint("TOP", above or frame, "BOTTOM", 0, above and -2 or 0)
		t:SetTextColor(k[3], k[4], k[5])
		t:SetShadowColor(0, 0, 0, 1)
		t:SetShadowOffset(1, -1)
		frame[k[1]] = t
		above = t
	end
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, frame) end
	Place()
	frame:Hide()
end

local shownCell
local function Turn(angle)
	-- (angle: to the left of straight ahead)
	local cell = floor((angle / (2 * pi)) * 128 + 0.5) % 128
	if cell ~= shownCell then
		shownCell = cell
		local c, r = cell % 16, floor(cell / 16)
		frame.tex:SetTexCoord(c / 16, (c + 1) / 16, r / 8, (r + 1) / 8)
	end
	local off = abs((angle + pi) % (2 * pi) - pi) / pi        -- 0: straight ahead, 1: behind you
	if off < 0.5 then frame.tex:SetVertexColor(min(1, off * 2.4), 1, 0.1) else frame.tex:SetVertexColor(1, max(0, 1.8 - off * 1.8), 0.1) end
end

local function Clock(s) return s < 60 and ("%d s"):format(s) or ("%d:%02d"):format(floor(s / 60), s % 60) end
local speed, wasFar, wasAt, wroteAt = 0, nil, 0, 0
local function Say(t, v) if t.said ~= v then t.said = v t:SetText(v) end end

local function Step()
	local now = GetTime()
	if not SM.DB().qArrow then if frame then frame:Hide() end return end
	if not A.looked or now - A.looked > 0.5 then
		A.looked = now
		local was = target
		target = Choose()
		if not (was and target and was.w == target.w and was.n == target.n) then speed, wasFar, wroteAt = 0, nil, 0 end
	end
	if not target then if frame then frame:Hide() end return end
	if not frame then Create() end
	local land, w, n = A.Here()
	-- (inside a dungeon there is nothing to point at)
	if not land and IsInInstance() then frame:Hide() return end
	frame:Show()
	Say(frame.title, target.title or "")
	if land and target.land == land then
		local west, north = target.w - w, target.n - n
		local far = sqrt(west * west + north * north)
		if far <= target.near then
			if target.way then
				local way = target.way
				PlaySound("MapPing")
				SM.Print("you are there" .. (way[4] and ": " .. way[4] or "") .. ".")
				A.Drop(way)
				return
			end
			frame.tex:Hide()
			SM.Paint(frame.icon, target.icon, 36)
			frame.icon:Show()
		else
			frame.icon:Hide()
			frame.tex:Show()
			Turn(atan2(west, north) - (GetPlayerFacing() or 0))
		end
		if now - wasAt >= 0.5 then
			if wasFar then speed = speed * 0.6 + (wasFar - far) / (now - wasAt) * 0.4 end
			wasFar, wasAt = far, now
		end
		-- (it turns in every frame; what is written under it is worked out ten times a second)
		if now - wroteAt < 0.1 then return end
		wroteAt = now
		Say(frame.far, far <= target.near and "here" or ("%d yards"):format(far + 0.5) .. (speed > 1.5 and "   " .. Clock(far / speed) or ""))
	else
		frame.tex:Hide()
		frame.icon:Hide()
		Say(frame.far, target.zone and "in " .. target.zone or "")
	end
	Say(frame.text, target.text or "")
end

function A.Resize() if frame then Place() end end

-- ------------------------------------------------------------------------------------------------
-- the places set, as stars on the map and the minimap
-- ------------------------------------------------------------------------------------------------
local stars, minis = {}, {}
local function Star(list, i, parent, size)
	local s = list[i]
	if not s then
		s = CreateFrame("Button", nil, parent)
		s.shaggyPin = true
		s:SetWidth(size) s:SetHeight(size)
		s.tex = s:CreateTexture(nil, "OVERLAY")
		s.tex:SetAllPoints()
		s.tex:SetTexture(STAR)
		s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		s:SetScript("OnEnter", function(self)
			local t = parent == Minimap and GameTooltip or SM.Tip()
			t:SetOwner(self, "ANCHOR_RIGHT")
			t:SetText(self.way[4] or ("%.1f, %.1f"):format(self.way[2] * 100, self.way[3] * 100))
			t:AddLine("Click: the arrow goes here. Right-click: take it away.", 0.6, 0.6, 0.6)
			t:Show()
		end)
		s:SetScript("OnLeave", function() SM.Tip():Hide() GameTooltip:Hide() end)
		s:SetScript("OnClick", function(self, mouse)
			SM.Tip():Hide() GameTooltip:Hide()
			if mouse == "RightButton" then A.Drop(self.way) else A.Follow(self.way) end
		end)
		list[i] = s
	end
	return s
end
function A.Stars()
	local map, n = rawget(_G, "WorldMapDetailFrame"), 0
	if map and map:IsVisible() then
		local zone = SM.MapZone()
		local parent = rawget(_G, "WorldMapButton") or map
		for _, way in ipairs(A.Ways()) do
			if way[1] == zone then
				n = n + 1
				local s = Star(stars, n, parent, 18)
				s.way = way
				s:SetFrameLevel(parent:GetFrameLevel() + 9)
				s:ClearAllPoints()
				s:SetWidth(18 * SM.PinScale()) s:SetHeight(18 * SM.PinScale())
				s:SetPoint("CENTER", map, "TOPLEFT", way[2] * map:GetWidth(), -way[3] * map:GetHeight())
				s:Show()
			end
		end
		-- (the places the finder has shown)
		for _, p in ipairs(peeks) do if p[1] == zone then
			n = n + 1
			local s = Star(stars, n, parent, 18)
			s.way = p
			s:SetFrameLevel(parent:GetFrameLevel() + 9)
			s:ClearAllPoints()
			s:SetWidth(18 * SM.PinScale()) s:SetHeight(18 * SM.PinScale())
			s:SetPoint("BOTTOM", map, "TOPLEFT", p[2] * map:GetWidth(), -p[3] * map:GetHeight() + 8 * SM.PinScale())
			s:Show()
		end end
	end
	for i = n + 1, #stars do stars[i]:Hide() end
end
local function MiniStars()
	local n = 0
	local ways = A.Ways()
	if #ways > 0 then
		local land, w, no = A.Here()
		if land then
			local radius, half = SM.Across() / 2, Minimap:GetWidth() / 2
			local face = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or 0
			local c, s = math.cos(face), math.sin(face)
			for _, way in ipairs(ways) do
				local l, ww, nn = A.Yards(way[1], way[2], way[3])
				if l == land then
					local east, north = w - ww, nn - no
					if east * east + north * north < (radius * 0.94) ^ 2 then
						n = n + 1
						local p = Star(minis, n, Minimap, 14)
						p.way = way
						p:SetFrameLevel(Minimap:GetFrameLevel() + 5)
						p:ClearAllPoints()
						p:SetPoint("CENTER", Minimap, "CENTER", (east * c + north * s) / radius * half, (north * c - east * s) / radius * half)
						p:Show()
					end
				end
			end
		end
	end
	for i = n + 1, #minis do minis[i]:Hide() end
end

-- ------------------------------------------------------------------------------------------------
-- the map opened on a quest: on its nearest place, the marks of other quests faint for a while
-- ------------------------------------------------------------------------------------------------
local only, untilWhen
local function Faint()
	if not only then return end
	local over = GetTime() > untilWhen or not WorldMapFrame:IsVisible()
	for _, p in ipairs(Q.pins) do
		local mine = over
		if not mine and p.mark then for _, e in ipairs(p.mark) do if e.id == only then mine = true break end end end
		p:SetAlpha(mine and 1 or 0.2)
	end
	if over then only = nil end
end
function A.OpenMap(zone)
	if not WorldMapFrame:IsShown() then
		if InCombatLockdown() and WorldMapFrame:IsProtected() then SM.Print("the map cannot be opened from here in combat.") return false end
		ShowUIPanel(WorldMapFrame)
	end
	for c = 1, select("#", GetMapContinents()) do
		for z, name in ipairs({ GetMapZones(c) }) do
			if name == zone then SetMapZoom(c, z) return true end
		end
	end
	return false
end
function A.ShowQuest(id)
	local s = A.Nearest(id)
	if not s then SM.Print("no place is known for " .. (Q and Q.log[id] and Q.log[id].title or "that quest") .. ".") return end
	if A.OpenMap(s[2]) then
		only, untilWhen = id, GetTime() + 8
		Q.WorldPins()
		Faint()
	end
end

-- the map opened on any place: a star there. id: the quest whose marks stay clear, if it has any there
function A.ShowPlace(way, id)
	if not A.OpenMap(way[1]) then return end
	local known = false
	for _, p in ipairs(peeks) do if p[1] == way[1] and p[2] == way[2] and p[3] == way[3] then known = true p[4] = way[4] end end
	if not known then tinsert(peeks, way) end
	if id then only, untilWhen = id, GetTime() + 8 end
	Q.WorldPins()
	A.Stars()
	Faint()
end

-- ------------------------------------------------------------------------------------------------
-- /way
-- ------------------------------------------------------------------------------------------------
local function ZoneCalled(text)
	text = text:lower()
	local found, several
	for name in pairs(EDGE) do
		local low = name:lower()
		if low == text then return name end
		if low:find(text, 1, true) == 1 then several = found found = name end
	end
	return not several and found or nil, several
end
function A.Way(msg)
	msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local low = msg:lower()
	if low == "clear" or low == "reset" or low == "reset all" then
		local f = A.Followed()
		wipe(A.Ways())
		wipe(peeks)
		if f and f[1] then A.Follow(nil) end
		A.Stars()
		SM.Print("the places are gone.")
		return
	end
	local zone, x, y, text = msg:match("^(.-)%s*(%d+%.?%d*)%s*[,%s]%s*(%d+%.?%d*)%s*(.*)$")
	x, y = tonumber(x), tonumber(y)
	if not x or x > 100 or y > 100 then
		SM.Print("/way 45 60 name  |  /way Elwynn Forest 45 60 name  |  /way clear")
		return
	end
	if zone ~= "" then
		local name, several = ZoneCalled(zone)
		if not name then SM.Print(several and ("\"" .. zone .. "\" could be several zones.") or ("no zone is called \"" .. zone .. "\".")) return end
		zone = name
	else
		zone = select(4, A.Here()) or GetRealZoneText()
		if not EDGE[zone or ""] then SM.Print("not here: name the zone, as in /way Elwynn Forest 45 60.") return end
	end
	A.AddWay(zone, x / 100, y / 100, text)
end

-- ------------------------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("WORLD_MAP_UPDATE")
ev:SetScript("OnEvent", function(_, event)
	if event == "WORLD_MAP_UPDATE" then A.Stars() return end
	-- (with TomTom on, /way stays its own)
	if not IsAddOnLoaded("TomTom") then
		SLASH_SHAGGYWAY1 = "/way"
		SlashCmdList["SHAGGYWAY"] = A.Way
	end
	-- a quest that is no longer in the log is not followed any more: seen to when the log is read (Tracker.lua)
	local map = rawget(_G, "WorldMapButton")
	local theirs = map and map:GetScript("OnMouseUp")
	if theirs then
		map:SetScript("OnMouseUp", function(self, mouse, ...)
			local zone = mouse == "RightButton" and IsControlKeyDown() and SM.MapZone()
			if zone and EDGE[zone] then
				local x, y = GetCursorPosition()
				local s, on = self:GetEffectiveScale(), WorldMapDetailFrame
				x, y = (x / s - on:GetLeft()) / on:GetWidth(), (on:GetTop() - y / s) / on:GetHeight()
				if x >= 0 and x <= 1 and y >= 0 and y <= 1 then A.AddWay(zone, x, y) return end
			end
			return theirs(self, mouse, ...)
		end)
	end
end)
local wait = 0
ev:SetScript("OnUpdate", function(_, e)
	Step()
	MiniStars()
	wait = wait + e
	if wait < 0.1 then return end
	wait = 0
	Faint()
end)
