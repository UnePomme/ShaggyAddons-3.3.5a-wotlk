--[[
	ShaggyBars: a small damage meter in the Diablo look (new code; a simple take on what Details does).
	One window of bars, a line for each player of your group (pets count for their owners):
	  Damage     how much each has done, and a second
	  Healing    how much each has healed (what was really healed: overhealing is left out), and a second
	  Threat     who stands where on your target's threat list
	For the fight in hand or for everything since the last reset. Drag it by its title or body to move it; the X
	puts it away (/sbars damage brings it back). Click the title for the next chart; right-click it for the menu (chart, fight or overall, reset, a made-up group to see how it looks, and the log).

	The log: every blow and heal the meter counted is also kept as a line (time, what, who, on whom, spell, amount),
	the last few thousand of them. "Copy the log" puts them in a box to copy out for a parser or a spreadsheet.
	The menu can also switch on the game's own combat log file (Logs\WoWCombatLog.txt), which log sites read.
]]
local SB = ShaggyBars
if not SB or SB.off then return end
local floor, max, min = math.floor, math.max, math.min

local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
local BAR = MEDIA .. [[statusbars\DiabolicUI_StatusBar_512x64_Dark_Warcraft]]
local EDGE = MEDIA .. [[textures\DiabolicUI_Tooltip_Small]]
local FONT = MEDIA .. [[fonts\ReliquaryWorn.ttf]]
-- (a skin setup may have another font for all of ShaggyBars: Core.lua)
SB.OnFont(function(f) FONT = f end)
local BACKDROP = { bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = EDGE, edgeSize = 10,
	insets = { left = 2, right = 2, top = 2, bottom = 2 } }

SB.defaults.meter = {
	enabled = true, p = "BOTTOMRIGHT", rp = "BOTTOMRIGHT", x = -20, y = 210, scale = 1,
	w = 220, rows = 8, rowH = 16,
	mode = "damage",        -- "damage", "healing", "threat"
	overall = false,        -- the fight in hand, or everything since the last reset
	frame = true,           -- the window itself (off: only the header and the text; the grip comes back under the mouse)
	names = true,           -- the player's name on each line
	total = true,           -- the amount on each line
	rate = true,            -- the amount a second on each line (threat: the percentage)
	keepLog = true,         -- keep the lines for "Copy the log"
}
local LOG_KEEP = 4000
local MIN_W = 90          -- the narrowest the meter goes
local MODES = { "damage", "healing", "threat" }
local MODE_NAME = { damage = "Damage", healing = "Healing", threat = "Threat" }

local bar, title, rows, export = nil, nil, {}, nil
local offset, dirty, test = 0, true, nil
local function Cfg() return bar.cfg end

-- ------------------------------------------------------------------------------------------------
-- who is in the group: GUID -> name (a pet's GUID -> its owner's name), and each name's class
-- ------------------------------------------------------------------------------------------------
local who, class = {}, {}
local function Add(unit, owner)
	local guid = UnitGUID(unit)
	if not guid then return end
	if owner then
		who[guid] = UnitName(owner)
	else
		local name = UnitName(unit)
		who[guid] = name
		if name then class[name] = select(2, UnitClass(unit)) end
	end
end
local function Group()
	for k in pairs(who) do who[k] = nil end
	Add("player")
	if UnitExists("pet") then Add("pet", "player") end
	local raid = GetNumRaidMembers and GetNumRaidMembers() or 0
	if raid > 0 then
		for i = 1, raid do
			Add("raid" .. i)
			if UnitExists("raidpet" .. i) then Add("raidpet" .. i, "raid" .. i) end
		end
	else
		for i = 1, GetNumPartyMembers and GetNumPartyMembers() or 0 do
			Add("party" .. i)
			if UnitExists("partypet" .. i) then Add("partypet" .. i, "party" .. i) end
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- what was done: a fight in hand and the overall. each: { start, last, damage = { name -> { total, spells } }, healing = ... }
-- ------------------------------------------------------------------------------------------------
local function NewSeg() return { damage = {}, healing = {} } end
local current, overall = NewSeg(), NewSeg()
local fighting = false
local function NewLog() return { stamp = {}, sub = {}, src = {}, dst = {}, spell = {}, amount = {}, extra = {}, crit = {} } end
local log, logAt = NewLog(), 0

local function Count(seg, kind, name, amount, spell, now)
	seg.start = seg.start or now
	seg.last = now
	local t = seg[kind][name]
	if not t then t = { total = 0, spells = {} } seg[kind][name] = t end
	t.total = t.total + amount
	t.spells[spell] = (t.spells[spell] or 0) + amount
end

local function Length(seg)
	if not seg.start then return 0 end
	-- a fight still going is counted up to now; one that is over, up to its last blow
	local to = (seg == current and fighting) and GetTime() or seg.last
	return max(1, (to or seg.start) - seg.start)
end

local DAMAGE = { SWING_DAMAGE = 1, RANGE_DAMAGE = 2, SPELL_DAMAGE = 2, SPELL_PERIODIC_DAMAGE = 2, DAMAGE_SHIELD = 2, DAMAGE_SPLIT = 2 }
local HEAL = { SPELL_HEAL = true, SPELL_PERIODIC_HEAL = true }
local MELEE = "Melee"

local function Keep(stamp, sub, src, dst, spell, amount, extra, crit)
	if not Cfg().keepLog then return end
	logAt = logAt % LOG_KEEP + 1
	-- (kept as it came, and written out only when the log is copied: in a raid this happens hundreds of times a second)
	local l = log
	l.stamp[logAt], l.sub[logAt], l.src[logAt], l.dst[logAt] = stamp, sub, src or "", dst or ""
	l.spell[logAt], l.amount[logAt], l.extra[logAt], l.crit[logAt] = spell or "", amount or 0, extra or 0, crit and true or false
end

local function OnLog(stamp, sub, srcGUID, srcName, _, dstGUID, dstName, _, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10)
	local kind = DAMAGE[sub]
	if kind then
		local name = who[srcGUID]
		if not name or who[dstGUID] then return end        -- not one of ours, or one of ours hit by one of ours
		local spell, amount, over, crit
		if kind == 1 then spell, amount, over, crit = MELEE, a1, a2, a7
		else spell, amount, over, crit = a2, a4, a5, a10 end
		amount = amount or 0
		if amount <= 0 then return end
		local now = GetTime()
		if not fighting and not current.start then current = NewSeg() end
		Count(current, "damage", name, amount, spell or "?", now)
		Count(overall, "damage", name, amount, spell or "?", now)
		Keep(stamp, sub, srcName, dstName, spell, amount, (over and over > 0) and over or 0, crit)
		dirty = true
	elseif HEAL[sub] then
		local name = who[srcGUID]
		if not name then return end
		local amount, over, crit = a4 or 0, a5 or 0, a7
		local real = amount - over
		Keep(stamp, sub, srcName, dstName, a2, amount, over, crit)
		if real <= 0 then return end
		local now = GetTime()
		Count(current, "healing", name, real, a2 or "?", now)
		Count(overall, "healing", name, real, a2 or "?", now)
		dirty = true
	end
end

-- ------------------------------------------------------------------------------------------------
-- the lines to show: { name, value, perSecond or percent, text }
-- ------------------------------------------------------------------------------------------------
local function Short(v)
	if v >= 1000000 then return string.format("%.2fm", v / 1000000) end
	if v >= 10000 then return string.format("%.1fk", v / 1000) end
	return tostring(floor(v + 0.5))
end

local FAKE = { { "Shaggy", "PALADIN" }, { "Morwen", "MAGE" }, { "Kargath", "WARRIOR" }, { "Lirael", "PRIEST" }, { "Thornpaw", "DRUID" },
	{ "Vex", "ROGUE" }, { "Brakka", "HUNTER" }, { "Nyx", "WARLOCK" }, { "Stormcall", "SHAMAN" }, { "Mordrain", "DEATHKNIGHT" },
	{ "Aldric", "WARRIOR" }, { "Seraphine", "PRIEST" }, { "Quillon", "MAGE" }, { "Dusk", "ROGUE" }, { "Halvard", "PALADIN" },
	{ "Ysolde", "DRUID" }, { "Grimtusk", "HUNTER" }, { "Malveth", "WARLOCK" }, { "Tidewatcher", "SHAMAN" }, { "Korgan", "DEATHKNIGHT" },
	{ "Elowen", "MAGE" }, { "Bram", "WARRIOR" }, { "Sable", "ROGUE" }, { "Oriel", "PRIEST" }, { "Fenwick", "HUNTER" } }

local list = {}
local function Build()
	for k in pairs(list) do list[k] = nil end
	local c = Cfg()
	local mode = c.mode or "damage"
	if test then
		-- a made-up raid of twenty-five, the same every time
		for i, f in ipairs(FAKE) do
			class[f[1]] = f[2]
			local v
			if mode == "damage" then v = 3600000 * (0.35 + ((i * 37) % 23) / 23 * 0.65) * ((f[2] == "PRIEST" or f[2] == "DRUID") and 0.08 or 1)
			elseif mode == "healing" then v = ((f[2] == "PRIEST" or f[2] == "DRUID" or f[2] == "SHAMAN" or f[2] == "PALADIN") and 1 or 0.04) * 1500000 * (0.4 + ((i * 13) % 7) / 7 * 0.6)
			else v = 900000 * (f[2] == "PALADIN" and 1 or (0.2 + ((i * 29) % 17) / 17 * 0.7)) end
			v = v + i * 977       -- (no two alike)
			list[#list + 1] = { name = f[1], value = v, rate = v / 300 }
		end
	elseif mode == "threat" then
		if UnitExists("target") and UnitCanAttack("player", "target") then
			local function One(unit)
				if not UnitExists(unit) then return end
				local _, _, pct, _, value = UnitDetailedThreatSituation(unit, "target")
				if value and value > 0 then
					local name = UnitName(unit)
					class[name] = class[name] or select(2, UnitClass(unit))
					list[#list + 1] = { name = name, value = value, pct = pct }
				end
			end
			local raid = GetNumRaidMembers and GetNumRaidMembers() or 0
			if raid > 0 then for i = 1, raid do One("raid" .. i) One("raidpet" .. i) end
			else
				One("player") One("pet")
				for i = 1, GetNumPartyMembers and GetNumPartyMembers() or 0 do One("party" .. i) One("partypet" .. i) end
			end
		end
	else
		local seg = c.overall and overall or current
		local len = Length(seg)
		for name, t in pairs(seg[mode]) do list[#list + 1] = { name = name, value = t.total, rate = t.total / len, spells = t.spells } end
	end
	table.sort(list, function(a, b) return a.value > b.value end)
	return list
end

-- a name as its letters (a letter with an accent is more than one byte)
local letters = {}
local function Letters(name)
	local l = letters[name]
	if not l then
		l = {}
		for ch in name:gmatch("[%z\1-\127\194-\244][\128-\191]*") do l[#l + 1] = ch end
		letters[name] = l
	end
	return l
end

local function SetFont(fs, size)
	local ok = pcall(fs.SetFont, fs, FONT, size, "OUTLINE")
	if not ok or not fs:GetFont() then fs:SetFontObject(GameFontHighlightSmall) end
end

local function Paint()
	if not bar or not bar:IsShown() then return end
	dirty = false
	local c = Cfg()
	local data = Build()
	local mode = c.mode or "damage"
	local total = 0
	for _, d in ipairs(data) do total = total + d.value end
	local head = MODE_NAME[mode]
	if test then head = head .. " (test)"
	elseif mode ~= "threat" then
		local seg = c.overall and overall or current
		head = head .. (c.overall and "  overall" or "") .. (seg.start and ("  " .. Short(total) .. string.format("  %d:%02d", floor(Length(seg) / 60), floor(Length(seg) % 60))) or "")
	elseif UnitExists("target") then head = head .. "  " .. (UnitName("target") or "") end
	title.text:SetText(head)
	offset = max(0, min(offset, #data - #rows))
	local top = data[1] and data[1].value or 1
	local wideA, wideB = 0, 0       -- the widest total and the widest amount a second: the two columns
	for i, r in ipairs(rows) do
		local d = data[i + offset]
		if d then
			r.data = d
			r:SetMinMaxValues(0, top > 0 and top or 1)
			r:SetValue(d.value)
			local col = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[class[d.name] or ""]
			local bare = c.frame == false
			if col then r:SetStatusBarColor(col.r * 0.8, col.g * 0.8, col.b * 0.8, bare and 0 or 1) else r:SetStatusBarColor(0.55, 0.42, 0.2, bare and 0 or 1) end
			r.back:SetAlpha(bare and 0 or 1)
			-- without the bars the name carries the class colour
			if bare and col then r.name:SetTextColor(col.r, col.g, col.b) else r.name:SetTextColor(1, 1, 1) end
			r.rank:SetText((i + offset) .. ".")
			local a, b = "", ""
			if mode == "threat" then
				if c.total ~= false then a = Short(d.value / 100) end
				if c.rate ~= false and d.pct then b = string.format("%d%%", d.pct) end
			else
				if c.total ~= false then a = Short(d.value) end
				if c.rate ~= false then b = "(" .. Short(d.rate or 0) .. ")" end
			end
			r.total:SetText(a)
			r.rate:SetText(b)
			wideA = max(wideA, a ~= "" and (r.total:GetStringWidth() or 0) or 0)
			wideB = max(wideB, b ~= "" and (r.rate:GetStringWidth() or 0) or 0)
			r:Show()
		else
			r.data = nil
			r:Hide()
		end
	end
	-- the place in the list and the name run from the left, the total and the amount a second keep to the right; each
	-- column starts at the same place on every line. The name has the room the numbers leave: a long one is cut short
	local wideRank = 0
	for _, r in ipairs(rows) do if r.data then wideRank = max(wideRank, r.rank:GetStringWidth() or 0) end end
	local xName = 4 + wideRank
	local wide = c.w or 220
	if wide ~= bar.wideNow then
		bar.wideNow = wide
		bar:SetWidth(wide)
		for _, r in ipairs(rows) do r:SetWidth(wide - 10) end
	end
	local inner = wide - 10
	local xB = inner - 4 - wideB
	-- too narrow for both numbers: the total goes, the amount a second stays
	if wideA > 0 and wideB > 0 and xB - 8 - wideA < xName then
		wideA = 0
		for _, r in ipairs(rows) do if r.data then r.total:SetText("") end end
	end
	local xA = xB - (wideB > 0 and wideA > 0 and 8 or 0) - wideA
	local room, over = xA - 6 - xName, false
	for _, r in ipairs(rows) do
		local d = r.data
		if d then
			-- the names start at the same place on every line, after the widest number
			r.name:ClearAllPoints()
			r.name:SetPoint("LEFT", r, "LEFT", xName, 0)
			r.name:SetText(c.names ~= false and d.name or "")
			if (r.name:GetStringWidth() or 0) > room then over = true end
		end
	end
	-- names that do not fit are cut short with dots, every one of them to the same number of letters (letters differ
	-- in width: cut each by its own width, and some names would go while others stay); with no room for a letter
	-- and the dots on every line, no names at all
	if over then
		local keep = 0
		for _, r in ipairs(rows) do if r.data then keep = max(keep, #Letters(r.data.name)) end end
		while keep > 0 do
			local fits = true
			for _, r in ipairs(rows) do
				if r.data then
					-- (a name that fits whole stays whole)
					local l = Letters(r.data.name)
					r.name:SetText(r.data.name)
					if #l > keep and (r.name:GetStringWidth() or 0) > room then
						r.name:SetText(table.concat(l, "", 1, keep) .. "...")
					end
					if (r.name:GetStringWidth() or 0) > room then fits = false break end
				end
			end
			if fits then break end
			keep = keep - 1
		end
		if keep == 0 then for _, r in ipairs(rows) do if r.data then r.name:SetText("") end end end
	end
	-- the two number columns keep to the right side of the meter (each starting at the same place on every line)
	local xTotal, xRate = xA, xB
	for _, r in ipairs(rows) do
		if r.data then
			r.total:ClearAllPoints()
			r.total:SetPoint("LEFT", r, "LEFT", xTotal, 0)
			r.rate:ClearAllPoints()
			r.rate:SetPoint("LEFT", r, "LEFT", xRate, 0)
		end
	end
end

local function Layout()
	local c = Cfg()
	local w, rh, n = c.w or 220, c.rowH or 16, c.rows or 8
	bar.wideNow = w
	bar:SetWidth(w) bar:SetHeight(22 + n * (rh + 1) + 5)
	SetFont(title.text, 12)
	for i = 1, max(n, #rows) do
		local r = rows[i]
		if not r and i <= n then
			r = CreateFrame("StatusBar", nil, bar)
			r:SetStatusBarTexture(BAR)
			r.back = r:CreateTexture(nil, "BACKGROUND")
			r.back:SetTexture(BAR)
			r.back:SetAllPoints()
			r.back:SetVertexColor(0.12, 0.1, 0.08, 0.8)
			-- the place in the list is its own piece of text: it is never cut short
			r.rank = r:CreateFontString(nil, "OVERLAY")
			r.rank:SetPoint("LEFT", 4, 0)
			r.name = r:CreateFontString(nil, "OVERLAY")
			r.total = r:CreateFontString(nil, "OVERLAY")
			r.total:SetJustifyH("LEFT")
			r.rate = r:CreateFontString(nil, "OVERLAY")
			r.rate:SetJustifyH("LEFT")
			r.name:SetJustifyH("LEFT")
			r:EnableMouse(true)
			r:SetScript("OnEnter", function(self)
				local d = self.data
				if not d then return end
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:SetText(d.name)
				if d.spells then
					local s = {}
					for name, v in pairs(d.spells) do s[#s + 1] = { name, v } end
					table.sort(s, function(a, b) return a[2] > b[2] end)
					for k = 1, min(8, #s) do
						GameTooltip:AddDoubleLine(s[k][1], Short(s[k][2]) .. string.format("  %d%%", s[k][2] / max(1, d.value) * 100), 1, 1, 1, 1, 1, 1)
					end
				end
				GameTooltip:Show()
			end)
			r:SetScript("OnLeave", function() GameTooltip:Hide() end)
			r:RegisterForDrag("LeftButton")
			r:SetScript("OnDragStart", function() bar.DragStart() end)
			r:SetScript("OnDragStop", function() bar.DragStop() end)
			rows[i] = r
		end
		if r then
			if i <= n then
				r:SetWidth(w - 10) r:SetHeight(rh)
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", 5, -22 - (i - 1) * (rh + 1))
				SetFont(r.name, max(8, min(13, rh - 4)))
				SetFont(r.total, max(8, min(13, rh - 4)))
				SetFont(r.rate, max(8, min(13, rh - 4)))
				SetFont(r.rank, max(8, min(13, rh - 4)))
			else
				r:Hide()
				rows[i] = nil
			end
		end
	end
	dirty = true
	Paint()
end

-- ------------------------------------------------------------------------------------------------
-- the log, to copy out
-- ------------------------------------------------------------------------------------------------
local function LogText()
	local out = { "time,event,source,target,spell,amount,overkill_or_overheal,crit" }
	local n = #log.stamp
	-- oldest first: the lines after the newest one, then round to it
	for i = 1, n do
		local k = (logAt + i - 1) % n + 1
		local stamp = log.stamp[k]
		out[#out + 1] = string.format("%s.%03d,%s,%s,%s,%s,%d,%d,%s", date("%H:%M:%S", stamp), floor((stamp % 1) * 1000), log.sub[k], log.src[k],
			log.dst[k], log.spell[k], log.amount[k], log.extra[k], log.crit[k] and "crit" or "")
	end
	return table.concat(out, "\n"), #out - 1
end

function SB.MeterExport()
	if not export then
		export = CreateFrame("Frame", "ShaggyBarsMeterLog", UIParent)
		export:SetWidth(620) export:SetHeight(420)
		export:SetPoint("CENTER")
		export:SetFrameStrata("DIALOG")
		export:SetBackdrop(BACKDROP)
		export:SetBackdropColor(0.03, 0.02, 0.02, 0.95)
		export:EnableMouse(true)
		export:SetMovable(true)
		export:RegisterForDrag("LeftButton")
		export:SetScript("OnDragStart", export.StartMoving)
		export:SetScript("OnDragStop", export.StopMovingOrSizing)
		tinsert(UISpecialFrames, "ShaggyBarsMeterLog")
		export.head = export:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		export.head:SetPoint("TOPLEFT", 12, -10)
		local close = CreateFrame("Button", nil, export, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 2, 2)
		local sf = CreateFrame("ScrollFrame", "ShaggyBarsMeterLogScroll", export, "UIPanelScrollFrameTemplate")
		sf:SetPoint("TOPLEFT", 12, -32)
		sf:SetPoint("BOTTOMRIGHT", -32, 12)
		local eb = CreateFrame("EditBox", nil, sf)
		eb:SetMultiLine(true)
		eb:SetFontObject(ChatFontNormal)
		eb:SetWidth(570)
		eb:SetAutoFocus(false)
		eb:SetScript("OnEscapePressed", function() export:Hide() end)
		sf:SetScrollChild(eb)
		export.box = eb
	end
	local text, n = LogText()
	export.head:SetText(n .. " lines. Ctrl+A selects them all, Ctrl+C copies.")
	export.box:SetText(text)
	export:Show()
	export.box:SetFocus()
	export.box:HighlightText()
end

-- ------------------------------------------------------------------------------------------------
-- the menu, and the events
-- ------------------------------------------------------------------------------------------------
function SB.MeterReset()
	current, overall = NewSeg(), NewSeg()
	log = NewLog()
	logAt = 0
	dirty = true
	Paint()
end

function SB.MeterTest()
	test = (not test) and true or nil
	offset = 0
	dirty = true
	Paint()
end

-- on, off, or the other of the two (the X, /sbars damage)
function SB.MeterToggle(on)
	if not bar then return end
	if on == nil then on = bar.cfg.enabled == false end
	bar.cfg.enabled = on and true or false
	SB.Apply(bar)
	SB.UpdateMover(bar)
	if not on then SB.Print("the damage meter is hidden. /sbars damage brings it back.") end
end

-- the chart as it stands, to a chat: a heading and the first SEND of the list, one line each
local SEND = 5
function SB.MeterSend(chat)
	if test then SB.Print("that is the made-up group: end the test first.") return end
	local c = Cfg()
	local data = Build()
	local mode = c.mode or "damage"
	if #data == 0 then SB.Print("the meter has nothing to send yet.") return end
	local head = MODE_NAME[mode]
	if mode == "threat" then
		head = head .. (UnitExists("target") and (" on " .. (UnitName("target") or "")) or "")
	else
		local seg = c.overall and overall or current
		local total = 0
		for _, d in ipairs(data) do total = total + d.value end
		head = head .. (c.overall and ", overall" or ", this fight") .. string.format(" (%d:%02d, %s)", floor(Length(seg) / 60), floor(Length(seg) % 60), Short(total))
	end
	SendChatMessage(head .. ":", chat)
	for i = 1, min(SEND, #data) do
		local d = data[i]
		local line
		if mode == "threat" then line = string.format("%d. %s  %s%s", i, d.name, Short(d.value / 100), d.pct and string.format(" (%d%%)", d.pct) or "")
		else line = string.format("%d. %s  %s (%s a second)", i, d.name, Short(d.value), Short(d.rate or 0)) end
		SendChatMessage(line, chat)
	end
end

local menuFrame
local function Menu()
	local c = Cfg()
	menuFrame = menuFrame or CreateFrame("Frame", "ShaggyBarsMeterMenu", UIParent, "UIDropDownMenuTemplate")
	local m = { { text = "Meter", isTitle = true, notCheckable = true } }
	for _, mode in ipairs(MODES) do
		m[#m + 1] = { text = MODE_NAME[mode], checked = c.mode == mode, func = function() c.mode = mode offset = 0 dirty = true Paint() end }
	end
	m[#m + 1] = { text = "", disabled = true, notCheckable = true }
	m[#m + 1] = { text = "This fight", checked = not c.overall, func = function() c.overall = false dirty = true Paint() end }
	m[#m + 1] = { text = "Overall", checked = c.overall and true or false, func = function() c.overall = true dirty = true Paint() end }
	m[#m + 1] = { text = "", disabled = true, notCheckable = true }
	m[#m + 1] = { text = "Show the frame", checked = c.frame ~= false, keepShownOnClick = 1, func = function() c.frame = (c.frame == false) dirty = true Paint() end }
	m[#m + 1] = { text = "Show the player name", checked = c.names ~= false, keepShownOnClick = 1, func = function() c.names = (c.names == false) dirty = true Paint() end }
	m[#m + 1] = { text = "Show the total damage", checked = c.total ~= false, keepShownOnClick = 1, func = function() c.total = (c.total == false) dirty = true Paint() end }
	m[#m + 1] = { text = "Show the damage per second", checked = c.rate ~= false, keepShownOnClick = 1, func = function() c.rate = (c.rate == false) dirty = true Paint() end }
	m[#m + 1] = { text = "", disabled = true, notCheckable = true }
	m[#m + 1] = { text = "Reset", notCheckable = true, func = SB.MeterReset }
	m[#m + 1] = { text = test and "End the test" or "Test: a made-up group", notCheckable = true, func = SB.MeterTest }
	-- (to a chat you are in: the chart shown, its first five)
	local inRaid, inParty = GetNumRaidMembers() > 0, GetNumPartyMembers() > 0
	local function To(words, chat, can)
		return { text = words, notCheckable = true, disabled = not can, func = function() CloseDropDownMenus() SB.MeterSend(chat) end }
	end
	m[#m + 1] = { text = "Send to chat", notCheckable = true, hasArrow = true, menuList = {
		To("Party", "PARTY", inParty or inRaid), To("Raid", "RAID", inRaid), To("Guild", "GUILD", IsInGuild() and true or false), To("Say", "SAY", true) } }
	m[#m + 1] = { text = "Copy the log", notCheckable = true, func = SB.MeterExport }
	m[#m + 1] = { text = "The game's combat log file", checked = LoggingCombat and LoggingCombat() and true or false, func = function()
		if not LoggingCombat then return end
		local onNow = not LoggingCombat()
		LoggingCombat(onNow)
		SB.Print(onNow and "the game is writing every combat event to Logs\\WoWCombatLog.txt (in the game's folder)." or "the game's combat log file is off.")
	end }
	m[#m + 1] = { text = "Settings", notCheckable = true, func = function() if SB.OpenOptionsAt then SB.OpenOptionsAt("meter") end end }
	m[#m + 1] = { text = CANCEL or "Cancel", notCheckable = true, func = function() end }
	SB.Menu(m, menuFrame)
end

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(self, event, ...)
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then OnLog(...)
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- a new fight: the last one's numbers go (the overall keeps them); a test ends
		fighting = true
		current = NewSeg()
		test = nil
		dirty = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		fighting = false
		dirty = true
	else
		Group()
	end
end)
local EVENTS = { "COMBAT_LOG_EVENT_UNFILTERED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "UNIT_PET", "PLAYER_ENTERING_WORLD" }

function SB.BuildMeter()
	bar = CreateFrame("Frame", "ShaggyBarsMeter", UIParent)
	bar:SetBackdrop(BACKDROP)
	-- the window's own parts: all there, or (frame off) the background and edge gone, and the grip only while
	-- the mouse is over the meter
	local function Chrome()
		local bare = Cfg().frame == false
		local over = (not bare) or bar.sizing or (MouseIsOver and MouseIsOver(bar)) and true or false
		local key = (bare and "b" or "f") .. (over and "1" or "0")
		if key == bar.chrome then return end
		bar.chrome = key
		bar:SetBackdropColor(0.03, 0.02, 0.02, bare and 0 or 0.85)
		bar:SetBackdropBorderColor(0.75, 0.7, 0.62, bare and 0 or 1)
		-- the header (the title and the X) always shows; the grip only under the mouse
		if title then title:SetAlpha(1) end
		if bar.closeX then bar.closeX:SetAlpha(1) end
		if bar.grip then bar.grip:SetAlpha(over and 1 or 0) end
	end
	bar.Chrome = Chrome
	local look = CreateFrame("Frame", nil, bar)
	look.t = 0
	look:SetScript("OnUpdate", function(self, e)
		self.t = self.t + e
		if self.t < 0.1 then return end
		self.t = 0
		Chrome()
	end)
	bar:EnableMouseWheel(true)
	bar:SetScript("OnMouseWheel", function(self, delta) offset = max(0, offset - delta) Paint() end)
	-- drag it anywhere by its title or its body, without unlocking the bars
	local function DragStart() bar:SetMovable(true) bar:StartMoving() end
	local function DragStop()
		bar:StopMovingOrSizing()
		SB.SavePosition(bar)
		SB.Place(bar)
		SB.UpdateMover(bar)
	end
	bar.DragStart, bar.DragStop = DragStart, DragStop
	bar:SetClampedToScreen(true)
	bar:EnableMouse(true)
	bar:RegisterForDrag("LeftButton")
	bar:SetScript("OnDragStart", DragStart)
	bar:SetScript("OnDragStop", DragStop)
	-- the little X: puts the meter away (/sbars damage, or its tick in /sbars, brings it back)
	local x = CreateFrame("Button", nil, bar)
	bar.closeX = x
	x:SetWidth(14) x:SetHeight(14)
	x:SetPoint("TOPRIGHT", -5, -5)
	x.text = x:CreateFontString(nil, "OVERLAY")
	x.text:SetPoint("CENTER", 0, 0)
	SetFont(x.text, 12)
	x.text:SetText("x")
	x.text:SetTextColor(0.7, 0.62, 0.5)
	x:SetScript("OnEnter", function(self)
		self.text:SetTextColor(1, 0.3, 0.2)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Hide the meter")
		GameTooltip:AddLine("/sbars damage brings it back.", 1, 1, 1)
		GameTooltip:Show()
	end)
	x:SetScript("OnLeave", function(self) self.text:SetTextColor(0.7, 0.62, 0.5) GameTooltip:Hide() end)
	x:SetScript("OnClick", function() SB.MeterToggle(false) end)
	-- the corner grip: drag it to make the meter wider or narrower, and to show more or fewer lines
	local grip = CreateFrame("Button", nil, bar)
	grip:SetWidth(14) grip:SetHeight(14)
	grip:SetPoint("BOTTOMRIGHT", -1, 1)
	grip:SetFrameLevel((bar:GetFrameLevel() or 1) + 10)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	local function Sizing(self)
		local c = Cfg()
		local scale = bar:GetEffectiveScale() or 1
		local x, y = GetCursorPosition()
		local w = floor((self.w0 + (x - self.x0) / scale) / 2 + 0.5) * 2
		local h = self.h0 - (y - self.y0) / scale
		local n = floor((h - 27) / ((c.rowH or 16) + 1) + 0.5)
		w, n = max(MIN_W, min(400, w)), max(1, min(25, n))
		if w ~= c.w or n ~= c.rows then
			c.w, c.rows = w, n
			Layout()
		end
		-- the size, while it is being dragged
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Width " .. c.w .. ", lines " .. c.rows)
		GameTooltip:Show()
	end
	grip:SetScript("OnMouseDown", function(self, mouse)
		if mouse ~= "LeftButton" then return end
		-- held by its top left corner, so that it grows to the right and downward
		SB.SavePosition(bar)
		self.x0, self.y0 = GetCursorPosition()
		self.w0, self.h0 = bar:GetWidth(), bar:GetHeight()
		bar.sizing = true
		self:SetScript("OnUpdate", Sizing)
	end)
	grip:SetScript("OnMouseUp", function(self)
		self:SetScript("OnUpdate", nil)
		bar.sizing = nil
		SB.UpdateMover(bar)
	end)
	grip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Drag to resize")
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	bar.grip = grip
	title = CreateFrame("Button", nil, bar)
	title:SetPoint("TOPLEFT", 4, -3)
	title:SetPoint("TOPRIGHT", -22, -3)
	title:RegisterForDrag("LeftButton")
	title:SetScript("OnDragStart", DragStart)
	title:SetScript("OnDragStop", DragStop)
	title:SetHeight(18)
	title:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	title.text = title:CreateFontString(nil, "OVERLAY")
	title.text:SetPoint("LEFT", 4, 0)
	title.text:SetPoint("RIGHT", -2, 0)
	title.text:SetJustifyH("LEFT")
	title.text:SetHeight(14)
	title.text:SetTextColor(1, 0.82, 0)
	title:SetScript("OnClick", function(self, mouse)
		if mouse == "RightButton" then Menu() return end
		local c = Cfg()
		for i, mode in ipairs(MODES) do if mode == c.mode then c.mode = MODES[i % #MODES + 1] break end end
		offset = 0
		dirty = true
		Paint()
	end)
	title:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Meter")
		GameTooltip:AddLine("Click: the next chart (damage, healing, threat).\nRight-click: the menu.", 1, 1, 1)
		GameTooltip:Show()
	end)
	title:SetScript("OnLeave", function() GameTooltip:Hide() end)
	SB.Register(bar, "meter", "Damage meter")
	bar.canDisable = true
	bar.Layout = Layout
	bar.Enable = function(self)
		for _, e in ipairs(EVENTS) do ev:RegisterEvent(e) end
		Group()
		self:Show()
		Layout()
	end
	bar.Disable = function(self)
		for _, e in ipairs(EVENTS) do ev:UnregisterEvent(e) end
		self:Hide()
	end
	-- read again twice a second while there is something new (threat: always, it sends no word of its own)
	local wait = 0
	bar:SetScript("OnUpdate", function(self, e)
		wait = wait + e
		if wait < 0.5 then return end
		wait = 0
		if dirty or fighting or Cfg().mode == "threat" then Paint() end
	end)
	bar.ExtraOptions = function(self, w)
		local c = self.cfg
		local function Again() Layout() SB.UpdateMover(self) end
		w.Text("Click the meter's title for the next chart; right-click it for the menu.", "|cffaaaaaa")
		w.Button(test and "End the test" or "Test: a made-up group", function() SB.MeterTest() w.Refresh() end, 220)
		w.Button("Reset", SB.MeterReset, 220)
		w.Button("Copy the log", SB.MeterExport, 220)
		w.Slider("Width", MIN_W, 400, 2, function() return c.w or 220 end, function(v) c.w = v Again() end)
		w.Slider("Lines", 1, 25, 1, function() return c.rows or 8 end, function(v) c.rows = v Again() end)
		w.Slider("Height of a line", 10, 28, 1, function() return c.rowH or 16 end, function(v) c.rowH = v Again() end)
		w.Check("Show the frame", function() return c.frame ~= false end, function(v) c.frame = v and true or false dirty = true Paint() end,
			"Without it only the text shows: the place in the list, the names (in their class colour) and the numbers. The header stays; the grip comes back while the mouse is over the meter.")
		w.Check("Show the player name", function() return c.names ~= false end, function(v) c.names = v and true or false dirty = true Paint() end,
			"Without it a line is its place in the list, its class colour and its numbers. Point at a line for the name.")
		w.Check("Show the total damage", function() return c.total ~= false end, function(v) c.total = v and true or false dirty = true Paint() end)
		w.Check("Show the damage per second", function() return c.rate ~= false end, function(v) c.rate = v and true or false dirty = true Paint() end,
			"On the threat chart this is the percentage.")
		w.Check("Keep the lines for \"Copy the log\"", function() return c.keepLog end, function(v) c.keepLog = v end,
			"Every blow and heal the meter counts is kept as a line of text, the last " .. LOG_KEEP .. " of them, until the reset or a reload.")
	end
	Layout()   -- (switched off too: its box, while the bars are unlocked, has its size)
	SB.Apply(bar)
end
