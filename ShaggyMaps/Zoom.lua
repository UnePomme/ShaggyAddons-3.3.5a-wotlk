--[[
	ShaggyMaps: the world map seen closer (new code by Shaggy). The mouse wheel over the map brings it nearer and further, towards
	where the mouse is; held with the left button it is pulled about. Its window stays as large as it is.
	While it is near, the game's map and all that is marked on it stand in a window of their own (port) that shows only a part
	of them. At its usual size everything is back where the game has it, so that the game finds it as it left it.
	The marks grow much less than the map does: what lies close together comes apart.
	What does not belong to the ground (the zone's name, the buttons, the key of the rares) stands on SM.Over() (Core.lua).
]]
local SM = ShaggyMaps
if not rawget(_G, "WorldMapDetailFrame") or not rawget(_G, "WorldMapButton") then return end
local max, min, abs = math.max, math.min, math.abs
local map, ground, button = WorldMapFrame, WorldMapDetailFrame, WorldMapButton
local MOST, STEP = 6, 1.25
local zoom, x, y = 1, 0, 0                -- how near; how far the window's left and top edge are from the map's
local base = 1                            -- the game's own size of the map in its window
local port, holder, home, grab, page, turned
local levels = {}                         -- how high the game has the map's parts, and how high they are in the window
local moved, small = {}, {}               -- what stood beside the map; the game's marks made smaller: frame -> { as it was, as it is }

function SM.Zoom() return zoom end
function SM.PinScale() return zoom > 1 and zoom ^ -0.8 or 1 end

local function Page() return (GetCurrentMapContinent() or 0) .. ":" .. (GetCurrentMapZone() or 0) .. ":" .. (GetCurrentMapAreaID and GetCurrentMapAreaID() or 0) .. ":" .. (GetCurrentMapDungeonLevel() or 0) end
local function PinsAgain()
	SM.WorldPins()
	if SM.ZoneRefresh then SM.ZoneRefresh() end
	if SM.Q then SM.Q.WorldPins() end
	if SM.Arrow then SM.Arrow.Stars() end
	if SM.S then SM.S.WorldPins() end
	if SM.RarePins then SM.RarePins() end
end

-- the game's own marks (your group, your body, towns and towers) and those of other addons
local BIG = { WorldMapFrameAreaFrame = true, OutlandButton = true, AzerothButton = true, WorldMapPing = true, WorldMapUnitDropDown = true }
local function Shrink(k)
	for _, f in ipairs({ button:GetChildren() }) do
		if not f.shaggyPin and not BIG[f:GetName() or ""] then
			local w = f:GetWidth() or 0
			local s = small[f]
			if w > 0 and w <= 80 and (not s or abs(w - s[2]) > 0.05) then
				s = { w, 0, {} }
				small[f] = s
				for _, r in ipairs({ f:GetRegions() }) do if r:GetObjectType() == "Texture" then s[3][r] = { r:GetWidth(), r:GetHeight() } end end
				s[4] = f:GetHeight()
			end
			if s and s[5] ~= k then
				f:SetWidth(s[1] * k) f:SetHeight(s[4] * k)
				for r, was in pairs(s[3]) do r:SetWidth(was[1] * k) r:SetHeight(was[2] * k) end
				s[2], s[5] = f:GetWidth(), k
			end
		end
	end
end
-- the numbers of the game's quest view: smaller too, but on their places (the game puts them anew whenever it likes)
local poi = {}
local function Numbers(k)
	for _, b in ipairs({ WorldMapPOIFrame:GetChildren() }) do
		local p = { b:GetPoint(1) }
		if p[1] and p[2] == WorldMapPOIFrame then
			local s = poi[b]
			if not s then s = { scale = b:GetScale() } poi[b] = s end
			if not s.k or abs(p[4] - s.x / s.k) > 0.05 or abs(p[5] - s.y / s.k) > 0.05 then s.x, s.y, s.k = p[4], p[5], nil end
			if s.k ~= k then
				s.k = k
				b:SetScale(s.scale * k)
				b:SetPoint(p[1], p[2], p[3], s.x / k, s.y / k)
			end
		end
	end
	if k == 1 then wipe(poi) end
end
local function Grow()
	Numbers(1)
	for f, s in pairs(small) do
		if abs((f:GetWidth() or 0) - s[2]) < 0.05 then
			f:SetWidth(s[1]) f:SetHeight(s[4])
			for r, was in pairs(s[3]) do r:SetWidth(was[1]) r:SetHeight(was[2]) end
		end
	end
	wipe(small)
end

-- what hangs on the map without being on it (the title and the corner of the small map, the list of quests) hangs on the window
-- meanwhile
local function Hang(from, to)
	local list = { map:GetChildren() }
	for _, r in ipairs({ map:GetRegions() }) do list[#list + 1] = r end
	for _, f in ipairs(list) do
		if f ~= ground and f ~= button and f ~= port and f ~= SM.Over() and f ~= rawget(_G, "WorldMapPOIFrame") and f ~= rawget(_G, "WorldMapBlobFrame")
			and f ~= rawget(_G, "PlayerArrowFrame") and f ~= rawget(_G, "PlayerArrowEffectFrame") then
			local points, any = {}, false
			for i = 1, f:GetNumPoints() or 0 do
				local p = { f:GetPoint(i) }
				if p[2] == from and (from == ground or moved[f]) then p[2] = to any = true end
				points[i] = p
			end
			if any then
				moved[f] = from == ground or nil
				f:ClearAllPoints()
				for _, p in ipairs(points) do f:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
			end
		end
	end
end

local function Place()
	local s = base * zoom
	local w, h = port:GetWidth(), port:GetHeight()
	x, y = max(0, min(w * (zoom - 1), x)), max(0, min(h * (zoom - 1), y))
	ground:SetScale(s) button:SetScale(s)
	WorldMapPOIFrame:SetScale(zoom)
	ground:ClearAllPoints()
	ground:SetPoint("TOPLEFT", holder, "TOPLEFT", -x / s, y / s)
	port:UpdateScrollChildRect()
end

local function May() return not (InCombatLockdown() and map:IsProtected()) end
local function Under(f, parent)
	local level = f:GetFrameLevel()
	f:SetParent(parent)
	f:SetFrameLevel(level)
end
local you                                 -- your arrow while the map is near
local function Leave(theirs)
	if zoom == 1 then return end
	local ours = abs(ground:GetScale() - base * zoom) < 0.001
	zoom, x, y, grab = 1, 0, 0, nil
	-- (theirs: the game has just given the map another size and place: those stay)
	local p = { ground:GetPoint(1) }
	if p[2] == holder and p[3] == "TOPLEFT" and turned then p = home elseif p[2] == holder or not p[2] then p[2] = map end
	Under(ground, map) Under(button, map) Under(WorldMapPOIFrame, map)
	for f, l in pairs(levels) do if f:GetFrameLevel() == l[2] then f:SetFrameLevel(l[1]) end end
	if not theirs or ours then ground:SetScale(base) button:SetScale(base) end
	WorldMapPOIFrame:SetScale(1)
	if you then you:Hide() end
	ground:ClearAllPoints()
	ground:SetPoint(p[1], p[2], p[3], p[4], p[5])
	local name = WorldMapFrameAreaFrame
	Under(name, button)
	name:ClearAllPoints()
	name:SetPoint("TOP", button, "TOP", 0, -10)
	Hang(port, ground)
	wipe(moved)
	port:Hide()
	SM.OverSync()
	Grow()
	SM.Areas(true)
	PinsAgain()
end
SM.ZoomOff = Leave

local function Enter()
	if not May() then return false end
	-- (the blue areas of quests cannot be drawn in a window like this, and lock the map in a fight: away meanwhile)
	SM.Areas(false)
	home = { ground:GetPoint(1) }
	home[2] = home[2] or map
	base = ground:GetScale()
	if not port then
		port = CreateFrame("ScrollFrame", "ShaggyMapsPort", map)
		holder = CreateFrame("Frame", nil, port)
		port:SetScrollChild(holder)
		port:Hide()
		local wait, other = 0, 0
		port:SetScript("OnUpdate", function(_, e)
			-- another page of the map: at its usual size again. (Other addons turn the page for a moment, and Group.lua turns it back)
			other = Page() ~= page and other + 1 or 0
			if other > 2 then Leave() return end
			if grab then
				if not IsMouseButtonDown("LeftButton") then grab = nil
				else
					local cx, cy = GetCursorPosition()
					if grab.far or abs(cx - grab[1]) > 4 or abs(cy - grab[2]) > 4 then
						grab.far = true
						local s = port:GetEffectiveScale()
						x, y = grab[3] - (cx - grab[1]) / s, grab[4] + (cy - grab[2]) / s
						Place()
					end
				end
			end
			wait = wait + e
			if wait > 0.1 then wait = 0 Shrink(SM.PinScale()) Numbers(SM.PinScale()) end
		end)
	end
	port:SetWidth(ground:GetWidth() * base) port:SetHeight(ground:GetHeight() * base)
	holder:SetWidth(port:GetWidth()) holder:SetHeight(port:GetHeight())
	port:ClearAllPoints()
	port:SetPoint(home[1], home[2], home[3], (home[4] or 0) * base, (home[5] or 0) * base)
	Hang(ground, port)
	levels[ground], levels[button], levels[WorldMapPOIFrame] = { ground:GetFrameLevel() }, { button:GetFrameLevel() }, { WorldMapPOIFrame:GetFrameLevel() }
	Under(ground, holder) Under(button, holder) Under(WorldMapPOIFrame, holder)
	-- (all that is in the window is drawn at the window's own height: that has to be over the map frame's pictures, or it is
	-- behind them)
	local low = map:GetFrameLevel() + 1
	port:SetFrameLevel(low)
	holder:SetFrameLevel(low + 1)
	ground:SetFrameLevel(low + 2)
	button:SetFrameLevel(low + 4)
	WorldMapPOIFrame:SetFrameLevel(max(low + 14, levels[WorldMapPOIFrame][1]))
	for f, l in pairs(levels) do l[2] = f:GetFrameLevel() end
	local name = WorldMapFrameAreaFrame
	Under(name, SM.Over())
	name:ClearAllPoints()
	name:SetPoint("TOP", SM.Over(), "TOP", 0, -10)
	if rawget(_G, "WorldMapPing") then WorldMapPing:Hide() end
	page = Page()
	port:Show()
	return true
end

local function Wheel(_, by)
	if SM.DB().mapWheel == false or not May() then return end
	local want = by > 0 and min(MOST, zoom * STEP) or zoom / STEP
	if want < 1.05 then want = 1 end
	if want == zoom then return end
	if want == 1 then Leave() return end
	if zoom == 1 and not Enter() then return end
	turned = true
	-- the spot under the mouse stays there
	local cx, cy = GetCursorPosition()
	local s = port:GetEffectiveScale()
	cx, cy = cx / s - (port:GetLeft() or 0), (port:GetTop() or 0) - cy / s
	x, y = (x + cx) / zoom * want - cx, (y + cy) / zoom * want - cy
	zoom = want
	Place()
	SM.OverSync(port, base)
	PinsAgain()
	Shrink(SM.PinScale())
	Numbers(SM.PinScale())
	if grab then grab = nil end
end

local function You()
	local px, py = GetPlayerMapPosition("player")
	if (px or 0) == 0 and (py or 0) == 0 then if you then you:Hide() end return end
	if not you then
		you = CreateFrame("Frame", "ShaggyMapsYou", button)
		you.shaggyPin = true
		you.tex = you:CreateTexture(nil, "OVERLAY")
		you.tex:SetTexture([[Interface\Minimap\MinimapArrow]])
		you.tex:SetAllPoints()
	end
	you:SetFrameLevel(button:GetFrameLevel() + 12)
	-- (on the screen: 40 at the usual size, about 100 at the nearest)
	local size = 40 * zoom ^ 0.5 / (base * zoom)
	you:SetWidth(size) you:SetHeight(size)
	you:ClearAllPoints()
	you:SetPoint("CENTER", ground, "TOPLEFT", px * ground:GetWidth(), -py * ground:GetHeight())
	-- the picture turned the way you look (0: north, then to the left)
	local a = GetPlayerFacing() or 0
	local c, s = math.cos(a) / 2, math.sin(a) / 2
	you.tex:SetTexCoord(0.5 - c + s, 0.5 - s - c, 0.5 - c - s, 0.5 - s + c, 0.5 + c + s, 0.5 + s - c, 0.5 + c - s, 0.5 + s + c)
	you:Show()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
ev:SetScript("OnEvent", function(_, event)
	if event == "DISPLAY_SIZE_CHANGED" then Leave() return end
	button:EnableMouseWheel(true)
	if not button:GetScript("OnMouseWheel") then button:SetScript("OnMouseWheel", Wheel) end
	button:HookScript("OnMouseDown", function(_, mouse)
		if mouse ~= "LeftButton" or zoom == 1 then return end
		local cx, cy = GetCursorPosition()
		grab = { cx, cy, x, y }
	end)
	-- (pulled about: that was no click)
	local click = button:GetScript("OnMouseUp")
	button:SetScript("OnMouseUp", function(self, mouse, ...)
		local g = grab
		if mouse == "LeftButton" then grab = nil end
		if g and g.far then return end
		if click then return click(self, mouse, ...) end
	end)
	-- where you are: the game's own arrow keeps its size and is seen beyond the edge of the window, so while the map is near there
	-- is one of our own on it, which grows with it
	button:HookScript("OnUpdate", function()
		if zoom == 1 then return end
		ShowWorldMapArrowFrame(nil)
		You()
	end)
	map:HookScript("OnHide", function() Leave() end)
	for _, n in ipairs({ "WorldMap_ToggleSizeUp", "WorldMap_ToggleSizeDown", "WorldMapFrame_SetMiniMode", "WorldMapFrame_SetFullMapView", "WorldMapFrame_SetQuestMapView" }) do
		if rawget(_G, n) then hooksecurefunc(n, function() if zoom > 1 then turned = select(2, ground:GetPoint(1)) == holder and n ~= "WorldMapFrame_SetMiniMode" Leave(true) end SM.OverSync() end) end
	end
end)
