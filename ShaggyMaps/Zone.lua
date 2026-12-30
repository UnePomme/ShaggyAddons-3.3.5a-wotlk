--[[
	ShaggyMaps: what the map says about a zone.
	  under the zone's name (the one the mouse is on, on a continent's map): its levels, the fishing skill at which
	  nothing gets away there, and its dungeons with their levels
	  on a zone's map: a mark at the way into each dungeon (a click opens the dungeon's own map, where the game has one)
	  at the foot of the map: where you are and where the mouse is, in numbers
]]
local SM = ShaggyMaps
local D = SM.data
local floor = math.floor

local function Hex(c) return ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) end

-- "15-25", in the colour the game gives a quest of that level
function SM.Levels(lo, hi)
	if not lo or lo <= 0 then return nil end
	local c = GetQuestDifficultyColor(floor((lo + hi) / 2))
	return Hex(c) .. ((lo == hi) and tostring(lo) or (lo .. "-" .. hi)) .. "|r"
end

function SM.ZoneLines(zone)
	local z = D.zones[zone]
	local lines = {}
	if z then
		local lv = SM.Levels(z[1], z[2])
		if lv then lines[#lines + 1] = "Levels " .. lv end
		if z[3] > 0 then
			local have = SM.skill.F
			lines[#lines + 1] = ("%sFishing %d|r"):format((not have and "|cffcccccc") or (have >= z[3] and "|cff40ff40") or "|cffff4030", z[3])
		end
	end
	local seen = {}
	for _, door in ipairs(D.doors[zone] or {}) do
		local d = D.dungeons[door[1]]
		if d and not seen[door[1]] then
			seen[door[1]] = true
			lines[#lines + 1] = ("|cffffd100%s|r %s%s"):format(d[1], SM.Levels(d[2], d[3]) or "", d[4] and " |cff999999raid|r" or "")
		end
	end
	return lines
end

local info, coords, doorPins = nil, nil, {}

local function Create()
	if info or not rawget(_G, "WorldMapDetailFrame") then return end
	local parent = SM.Over()
	info = CreateFrame("Frame", "ShaggyMapsZoneInfo", parent)
	info:SetFrameLevel(parent:GetFrameLevel() + 8)
	info:SetWidth(10) info:SetHeight(10)
	info:SetPoint("TOP", parent, "TOP", 0, 0)
	info.text = info:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	local font, size = GameFontHighlightLarge:GetFont()
	if font then info.text:SetFont(font, size or 16, "OUTLINE") end
	local under = rawget(_G, "WorldMapFrameAreaDescription") or rawget(_G, "WorldMapFrameAreaLabel")
	if under then info.text:SetPoint("TOP", under, "BOTTOM", 0, -6) else info.text:SetPoint("TOP", parent, "TOP", 0, -70) end
	coords = info:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	coords:SetPoint("BOTTOM", parent, "BOTTOM", 0, 6)
	local f, s = GameFontHighlightSmall:GetFont()
	if f then coords:SetFont(f, (s or 10) + 2, "OUTLINE") end
	local wait, last = 0, nil
	info:SetScript("OnUpdate", function(self, e)
		wait = wait + e
		if wait < 0.05 then return end
		wait = 0
		local db = SM.DB()
		-- the zone under the mouse
		local label = rawget(_G, "WorldMapFrameAreaLabel")
		local name = db.zoneInfo and label and label:IsVisible() and label:GetText() or nil
		if name ~= last then
			last = name
			local lines = name and SM.ZoneLines(name)
			self.text:SetText((lines and #lines > 0) and table.concat(lines, "\n") or "")
		end
		-- where you are, where the mouse is
		if db.coords then
			local px, py = GetPlayerMapPosition("player")
			local me = (px and (px > 0 or py > 0)) and ("You  %.1f, %.1f"):format(px * 100, py * 100) or nil
			local mouse
			if parent:IsMouseOver() then
				local x, y = GetCursorPosition()
				local sc = WorldMapDetailFrame:GetEffectiveScale()
				x = (x / sc - WorldMapDetailFrame:GetLeft()) / WorldMapDetailFrame:GetWidth()
				y = (WorldMapDetailFrame:GetTop() - y / sc) / WorldMapDetailFrame:GetHeight()
				if x >= 0 and x <= 1 and y >= 0 and y <= 1 then mouse = ("Mouse  %.1f, %.1f"):format(x * 100, y * 100) end
			end
			coords:SetText((me or "") .. ((me and mouse) and "      " or "") .. (mouse or "") .. (SM.Zoom() > 1 and ("      Zoom  %d%%"):format(SM.Zoom() * 100 + 0.5) or ""))
		else
			coords:SetText("")
		end
	end)
end

local DOOR_ICON = { [false] = [[Interface\Icons\Spell_Arcane_PortalIronForge]], [true] = [[Interface\Icons\Spell_Arcane_PortalOrgrimmar]] }

local function Doors()
	local n = 0
	local zone = SM.DB().doors and WorldMapDetailFrame:IsVisible() and SM.MapZone()
	local parent = rawget(_G, "WorldMapButton") or WorldMapDetailFrame
	local w, h = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
	-- (dungeons with one way in between them stand side by side there, so that each can be clicked)
	local many, so = {}, {}
	for _, door in ipairs(zone and D.doors[zone] or {}) do
		local at = door[2] .. ":" .. door[3]
		if D.dungeons[door[1]] then many[at] = (many[at] or 0) + 1 end
	end
	for _, door in ipairs(zone and D.doors[zone] or {}) do
		local d = D.dungeons[door[1]]
		if d then
			n = n + 1
			local at = door[2] .. ":" .. door[3]
			so[at] = (so[at] or 0) + 1
			local p = doorPins[n]
			if not p then
				p = CreateFrame("Button", nil, parent)
				p.shaggyPin = true
				p.tex = p:CreateTexture(nil, "OVERLAY")
				p.tex:SetAllPoints()
				p.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				p:SetScript("OnEnter", function(self)
					SM.Tip():SetOwner(self, "ANCHOR_RIGHT")
					-- (every door under the mouse: some dungeons share a way in)
					for _, q in ipairs(doorPins) do
						if q:IsShown() and q:IsMouseOver() then
							local dd = D.dungeons[q.map]
							SM.Tip():AddLine(dd[1], 1, 0.82, 0)
							SM.Tip():AddLine((dd[4] and "Raid" or "Dungeon") .. ((SM.Levels(dd[2], dd[3]) and (", level " .. SM.Levels(dd[2], dd[3]))) or ""), 1, 1, 1)
						end
					end
					if SM.HasMap and SM.HasMap(self.map) then SM.Tip():AddLine("Click: its map", 0.6, 0.6, 0.6) end
					SM.Tip():Show()
				end)
				p:SetScript("OnLeave", function() SM.Tip():Hide() end)
				p:SetScript("OnClick", function(self) if SM.ShowDungeon then SM.ShowDungeon(self.map) end end)
				doorPins[n] = p
			end
			p.map = door[1]
			local wide = 18 * SM.Size("door") * SM.PinScale()
			p:SetWidth(wide) p:SetHeight(wide)
			p.tex:SetTexture(DOOR_ICON[d[4] and true or false])
			p:SetFrameLevel(parent:GetFrameLevel() + 7)
			p:ClearAllPoints()
			p:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", door[2] / 100 * w + (so[at] - (many[at] + 1) / 2) * wide, -door[3] / 100 * h)
			p:Show()
		end
	end
	for i = n + 1, #doorPins do doorPins[i]:Hide() end
	return n
end
SM.DoorPins = Doors
SM.DoorIcon = DOOR_ICON

function SM.ZoneRefresh()
	if not rawget(_G, "WorldMapDetailFrame") then return end
	Create()
	Doors()
end
