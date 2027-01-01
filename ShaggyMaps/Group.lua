--[[
	ShaggyMaps: two small things while you play.
	  * The world map stays on the zone you are looking at. Addons ask for "the map of my zone" while they work (to read
	    your place, when the zone changes), and that throws an open map back to where you stand. It goes to your zone
	    when it opens, as always; a later jump back is undone in the next frame, so who asked still reads what it needs.
	  * The people in your group move smoothly on the minimap. The game moves its marks about once a second; here each
	    gets a dot in the color of its class, placed anew in every frame, and the game's own are not drawn meanwhile.
	    Where the game gives no places (dungeons without a map), its own marks are shown as always.
	Both can be switched off in the settings.
]]
local SM = ShaggyMaps
local sin, cos, abs = math.sin, math.cos, math.abs
local function MapOpen() return WorldMapFrame:IsVisible() end

-- ------------------------------------------------------------------------------------------------
-- the open map stays where it is
-- ------------------------------------------------------------------------------------------------
-- (the old pack's own copy of this, when that is on, does it already)
if not rawget(_G, "ShaggyMapKeep") then
	local seen, pending, busy                     -- (seen: what is being looked at, noted in each frame)
	local function Now()
		return GetCurrentMapContinent(), GetCurrentMapZone(), GetCurrentMapAreaID() or 0, GetCurrentMapDungeonLevel() or 0
	end
	local function Back()
		local c, z, id, floor = unpack(seen, 1, 4)
		busy = true
		if c >= 0 and z and z > 0 then SetMapZoom(c, z) else SetMapZoom(c) end
		-- (dungeons and battlegrounds are not reached by continent and zone. The number the game tells is one more than
		-- the one it takes)
		if select(3, Now()) ~= id and id > 0 and SetMapByID then
			SetMapByID(id - 1)
			if select(3, Now()) ~= id then SetMapByID(id) end
		end
		if floor > 0 and select(4, Now()) ~= floor then SetDungeonMapLevel(floor) end
		busy = nil
	end
	hooksecurefunc("SetMapToCurrentZone", function()
		-- (nothing is noted yet in the frame in which the map opens: that one goes to your zone)
		if seen and not busy and MapOpen() and SM.DB().keep then pending = true end
	end)
	local watch = CreateFrame("Frame", nil, WorldMapFrame)
	watch:SetScript("OnUpdate", function()
		local c, z, id, floor = Now()
		if pending then
			pending = nil
			if c ~= seen[1] or z ~= seen[2] or id ~= seen[3] or floor ~= seen[4] then
				Back()
				c, z, id, floor = Now()
			end
		end
		seen = seen or {}
		seen[1], seen[2], seen[3], seen[4] = c, z, id, floor
	end)
	WorldMapFrame:HookScript("OnHide", function() seen, pending = nil, nil end)
end

-- ------------------------------------------------------------------------------------------------
-- the group on the minimap
-- ------------------------------------------------------------------------------------------------
if rawget(_G, "ShaggyGroupBlips") or not Minimap.SetClassBlipTexture then return end

-- how many yards wide and high each map is, by the map's number * 10 + its floor. From the game's own tables
-- (WorldMapArea.dbc and DungeonMap.dbc)
local SIZE = {
	[50]={5287.5,3525}, [100]={5137.5,3425}, [120]={10133.3,6756.2}, [160]={2800,1866.7}, [170]={3600,2400},
	[180]={2487.5,1658.3}, [200]={3350,2233.3}, [210]={4518.7,3012.5}, [220]={4200,2800}, [230]={4300,2866.7},
	[240]={4031.2,2687.5}, [250]={3200,2133.3}, [270]={3850,2566.7}, [280]={4925,3283.3}, [290]={2231.2,1487.5},
	[300]={2929.2,1952.1}, [310]={3470.8,2314.6}, [330]={2500,1666.7}, [350]={2700,1800}, [360]={2758.3,1839.6},
	[370]={2170.8,1447.9}, [380]={6381.2,4254.2}, [390]={2293.8,1529.2}, [400]={3500,2333.3}, [410]={4135.4,2756.2},
	[420]={5091.7,3393.8}, [430]={6550,4366.7}, [440]={5766.7,3843.7}, [620]={4400,2933.3}, [820]={4883.3,3256.2},
	[1020]={4495.8,2997.9}, [1220]={6950,4633.3}, [1420]={5250,3500}, [1620]={6900,4600}, [1820]={5070.8,3381.2},
	[1830]={5750,3833.3}, [2020]={3700,2466.7}, [2420]={2308.3,1539.6}, [2620]={3483.3,2322.9}, [2820]={7100,4733.3},
	[3020]={1737.5,1158.3}, [3220]={1402.6,935.4}, [3420]={790.6,527.6}, [3630]={1043.7,695.8}, [3820]={1058.3,705.7},
	[3830]={959.4,640.1}, [4020]={4237.5,2825}, [4440]={1145.8,764.6}, [4620]={1756.2,1170.8}, [4630]={4925,3283.3},
	[4640]={3300,2200}, [4650]={4070.8,2714.6}, [4660]={5164.6,3443.7}, [4680]={5027.1,3352.1}, [4720]={1056.8,704.7},
	[4740]={5500,3666.7}, [4760]={5425,3616.7}, [4770]={3262.5,2175}, [4780]={5525,3683.3}, [4790]={5400,3600},
	[4800]={5575,3716.7}, [4810]={1211.5,806.8}, [4820]={1306.2,870.8}, [4830]={2270.8,1514.6}, [4870]={5764.6,3843.7},
	[4890]={5608.3,3739.6}, [4910]={5250,3500}, [4920]={6045.8,4031.2}, [4930]={6270.8,4181.2}, [4940]={4356.2,2904.2},
	[4960]={7112.5,4741.7}, [4970]={4993.8,3329.2}, [5000]={3327.1,2218.7}, [5020]={2975,1983.3}, [5030]={3162.5,2108.3},
	[5051]={830,553.3}, [5052]={563.2,375.5}, [5110]={2722.9,1814.6}, [5130]={1743.7,1162.5}, [5211]={1101.3,734.2},
	[5220]={1825,1216.7}, [5221]={1825,1216.7}, [5222]={1125.3,750.2}, [5230]={972.9,647.9}, [5231]={972.4,648.3},
	[5241]={734.6,489.7}, [5242]={481.1,320.7}, [5243]={736.6,491.1}, [5250]={6550,4366.7}, [5251]={548.9,366},
	[5252]={756.2,504.1}, [5260]={3400,2266.7}, [5261]={566.2,377.5}, [5262]={708.2,472.2}, [5270]={3400,2266.7},
	[5271]={920.2,613.5}, [5280]={3400,2266.7}, [5281]={430.1,286.7}, [5290]={2600,1733.3}, [5291]={514.7,343.1},
	[5292]={664.7,443.1}, [5293]={514.7,343.1}, [5294]={294.7,196.5}, [5300]={3287.5,2191.7}, [5301]={3287.5,2191.7},
	[5302]={669.5,446.3}, [5303]={1328.5,885.6}, [5304]={910.5,607}, [5305]={1569.5,1046.3}, [5306]={619.5,413},
	[5310]={1143.7,762.5}, [5311]={905,603.4}, [5320]={1162.5,775}, [5330]={2600,1733.3}, [5331]={1398.3,932.2},
	[5340]={1072.9,714.6}, [5341]={753,502}, [5342]={293,195.3}, [5343]={367.5,245}, [5350]={627.1,418.8},
	[5351]={619.9,413.3}, [5352]={619.9,413.3}, [5360]={1856.2,1237.5}, [5361]={1093.8,729.2}, [5362]={1093.8,729.2},
	[5363]={1200,800}, [5364]={1200.3,800.2}, [5365]={2069.8,1379.9}, [5366]={655.9,437.3}, [5370]={383.3,256.2},
	[5371]={256.2,170.8}, [5410]={2650,1766.7}, [5420]={3677.1,2452.1}, [5430]={2600,1733.3}, [5431]={370,246.7},
	[5440]={2600,1733.3}, [5441]={370,246.7}, [5442]={740,493.3}, [6020]={11400,7600}, [6021]={1448.1,965.4},
	[6030]={1533.3,1022.9}, [6040]={13000,8666.7}, [6041]={879,586}, [6050]={12200,8133.3}, [6051]={1355.5,903.6},
	[6052]={1067,711.3}, [6053]={195.5,130.3}, [6054]={773.7,515.8}, [6055]={1148.7,765.8}, [6056]={373.7,249.1},
	[6057]={293.3,195.5}, [6058]={247.9,165.3}, [6100]={752.1,502.1},
}

local DOT, BLANK, GAME = [[Interface\AddOns\ShaggyMaps\Dot]], [[Interface\AddOns\ShaggyMaps\Blank]], [[Interface\Minimap\PartyRaidBlips]]
local frame = CreateFrame("Frame", nil, Minimap)
frame:SetAllPoints(Minimap)
frame:SetFrameLevel(Minimap:GetFrameLevel() + 5)

local dots, used, ours = {}, 0, false
local function Ours(on)
	if ours == on then return end
	ours = on
	Minimap:SetClassBlipTexture(on and BLANK or GAME)
	if not on then
		for _, d in ipairs(dots) do d:Hide() end
		used = 0
	end
end
local function MapKey() return (GetCurrentMapAreaID() or 0) * 10 + (GetCurrentMapDungeonLevel() or 0) end

local home, asked, turns, looked = nil, 0, false, -10

-- you, in the middle: the same dot instead of the game's arrow (a setting), and at its edge a small pointer to where
-- you look
local me, meOn = nil, false
local function Me(on)
	if on ~= meOn then
		meOn = on
		-- (the game's arrow goes: an empty picture in its place)
		if Minimap.SetPlayerTexture then
			Minimap:SetPlayerTexture(on and BLANK or [[Interface\Minimap\MinimapArrow]])
		end
		Minimap:SetPlayerTextureWidth(on and 1 or 40) Minimap:SetPlayerTextureHeight(on and 1 or 40)
		if me and not on then me:Hide() end
	end
	if not on then return end
	if not me then
		me = CreateFrame("Frame", nil, Minimap)
		me:SetPoint("CENTER", Minimap, "CENTER")
		me:SetFrameLevel(Minimap:GetFrameLevel() + 6)
		me.tex = me:CreateTexture(nil, "ARTWORK")
		me.tex:SetAllPoints()
		me.tex:SetTexture(DOT)
		me.point = me:CreateTexture(nil, "OVERLAY")
		me.point:SetTexture([[Interface\Minimap\Rotating-MinimapGroupArrow]])
	end
	local wide = 11.2 * SM.Size("group")
	-- (on a minimap that turns, you always look up)
	local a = turns and 0 or GetPlayerFacing() or 0
	-- (this runs in every frame: while you neither turn nor change the size, there is nothing to do)
	if me.a == a and me.wide == wide and me:IsShown() then return end
	me.a, me.wide = a, wide
	local _, class = UnitClass("player")
	local k = class and RAID_CLASS_COLORS[class]
	me.tex:SetVertexColor(k and k.r or 1, k and k.g or 1, k and k.b or 1)
	me:SetWidth(wide) me:SetHeight(wide)
	local s, c = sin(a), cos(a)
	me.point:SetWidth(wide * 1.3) me.point:SetHeight(wide * 1.3)
	me.point:SetPoint("CENTER", -s * wide * 0.62, c * wide * 0.62)
	-- the picture turned: where each corner takes it from
	local hc, hs = c / 2, s / 2
	me.point:SetTexCoord(0.5 - hc + hs, 0.5 - hs - hc, 0.5 - hc - hs, 0.5 - hs + hc, 0.5 + hc + hs, 0.5 + hs - hc, 0.5 + hc - hs, 0.5 + hs + hc)
	me:Show()
end
frame:SetScript("OnUpdate", function()
	local group, count = "raid", GetNumRaidMembers()
	if count == 0 then group, count = "party", GetNumPartyMembers() end
	local now = GetTime()
	if now - looked > 1 then
		looked = now
		turns = GetCVar("rotateMinimap") == "1"
	end
	Me(SM.DB().meDot and true or false)
	if count == 0 or not SM.DB().blips then Ours(false) return end
	-- (places are read off the map, open or not. Closed, it is kept on where you are: asked for again when it gives no
	-- place, and now and then inside, where the floor can change without a word)
	local px, py = GetPlayerMapPosition("player")
	local open = MapOpen()
	if not open then
		local nowhere = px == 0 and py == 0
		if (nowhere or IsInInstance()) and now - asked > (nowhere and 2 or 5) then
			asked = now
			SetMapToCurrentZone()
			px, py = GetPlayerMapPosition("player")
		end
		if px ~= 0 or py ~= 0 then home = MapKey() end
	end
	local key = MapKey()
	local size = SIZE[key]
	if not size or (px == 0 and py == 0) or open and key ~= home then Ours(false) return end
	Ours(true)
	local reach, wide = SM.Across() / 2, 8.4 * SM.Size("group")
	local halfW, halfH = Minimap:GetWidth() / 2, Minimap:GetHeight() / 2
	local face = turns and GetPlayerFacing() or 0
	local s, c = sin(face), cos(face)
	local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
	local n = 0
	for i = 1, count do
		local unit = group .. i
		if UnitExists(unit) and UnitIsConnected(unit) and not UnitIsUnit(unit, "player") then
			local x, y = GetPlayerMapPosition(unit)
			if x ~= 0 or y ~= 0 then
				local east, north = (x - px) * size[1] / reach, (py - y) * size[2] / reach
				if turns then east, north = east * c + north * s, north * c - east * s end
				if square and abs(east) <= 0.95 and abs(north) <= 0.95 or not square and east * east + north * north <= 0.81 then
					n = n + 1
					local d = dots[n]
					if not d then
						d = frame:CreateTexture(nil, "OVERLAY")
						d:SetTexture(DOT)
						dots[n] = d
					end
					local _, class = UnitClass(unit)
					local k = class and RAID_CLASS_COLORS[class]
					d:SetVertexColor(k and k.r or 1, k and k.g or 1, k and k.b or 1)
					d:SetWidth(wide) d:SetHeight(wide)
					d:ClearAllPoints()
					d:SetPoint("CENTER", frame, "CENTER", east * halfW, north * halfH)
					d:Show()
				end
			end
		end
	end
	for i = n + 1, used do dots[i]:Hide() end
	used = n
end)
-- (the floor or the part of a city you are in: the closed map follows)
for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS" }) do frame:RegisterEvent(e) end
frame:SetScript("OnEvent", function()
	if SM.DB().blips and not MapOpen() and GetNumPartyMembers() + GetNumRaidMembers() > 0 then SetMapToCurrentZone() end
end)

-- ------------------------------------------------------------------------------------------------
-- the mouse wheel over the minimap: nearer, further. (By the game's own + and -, so that they, too, know how far it is)
-- ------------------------------------------------------------------------------------------------
local wheel = CreateFrame("Frame")
wheel:RegisterEvent("PLAYER_LOGIN")
wheel:SetScript("OnEvent", function()
	local function Turned(_, by)
		if not SM.DB().wheel then return end
		local b = by > 0 and MinimapZoomIn or MinimapZoomOut
		if b and b:IsEnabled() == 1 then b:Click() end
	end
	Minimap:EnableMouseWheel(true)
	-- (another addon that does the same already keeps doing it)
	if not Minimap:GetScript("OnMouseWheel") then Minimap:SetScript("OnMouseWheel", Turned) end
end)
