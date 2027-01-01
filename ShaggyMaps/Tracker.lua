--[[
	ShaggyMaps: the quest tracker (new code by Shaggy). It takes the place of the game's own list at the side of the screen and
	shows the same quests: those the game tracks for you (Shift-click a quest in the quest log).
	  * The quests of the zone you are in come first. Each says what is left (what is finished goes away), how far off the
	    nearest place is, and when it is done, whom to go back to. A quest against the clock counts down.
	  * Things to use for a quest are buttons at the left of the list. (The game lets those change only out of combat)
	  * Tracked achievements are at the end.
	Click a quest: it is shown on the map. Right-click: the arrow points to it. Shift-click: no longer tracked. Ctrl-click: the
	quest log. Drag the heading to move the list, click it to fold it. A corner at its foot
	makes it wider or higher; what does not fit scrolls (the wheel, or the bar beside it).
]]
local SM = ShaggyMaps
local Q, A = SM.Q, SM.Arrow
if not Q or not A then return end
local floor, max, min = math.floor, math.max, math.min
local WIDE, GAP = 227, 5                  -- (how wide: as the corner was dragged, db.trackW)
local frame, head, scroll, inner, bar, grip
local titles, lines = {}, {}              -- buttons with a quest's title; lines of text
local usedTitles, usedLines = 0, 0
local off, over = 0, 0                    -- how far the list is scrolled, and how far it can be
local dirty = true
local fars = {}                           -- quest -> how far, as last written (the list is drawn anew often: it must not go away meanwhile)

function SM.TrackerSoon() dirty = true end
local function Hidden()
	if not SM.DB().qTrack then return true end
	local _, kind = IsInInstance()
	return kind == "arena"
end

-- ------------------------------------------------------------------------------------------------
-- what is tracked
-- ------------------------------------------------------------------------------------------------
local function IdOf(index)
	local link = GetQuestLink(index)
	return link and tonumber(link:match("quest:(%d+)"))
end
local watched = {}
function SM.Watched() return watched end

-- "Diseased Wolf Pelt: 3/8" -> "3/8 Diseased Wolf Pelt", 3/8
local function Turned(text)
	local what, have, need = text:match("^(.-)%s*:%s*(%d+)%s*/%s*(%d+)%s*$")
	if not what then return text, 0 end
	have, need = tonumber(have), tonumber(need)
	return ("%d/%d %s"):format(have, need, what), need > 0 and have / need or 0
end

local function Timers()
	local out = {}
	local t = { GetQuestTimers() }
	for i, left in ipairs(t) do
		local index = GetQuestIndexForTimer(i)
		if index then out[index] = left end
	end
	return out
end

local function Quests()
	local out, zone = {}, GetRealZoneText()
	watched = {}
	local timers = Timers()
	for i = 1, GetNumQuestWatches() do
		local index = GetQuestIndexForWatch(i)
		local title, level, _, _, isHead, _, complete = GetQuestLogTitle(index or 0)
		local id = index and title and not isHead and IdOf(index)
		if id then
			watched[#watched + 1] = id
			local b = { id = id, index = index, title = title, level = level or 0, parts = {}, timer = timers[index] }
			local n = GetNumQuestLeaderBoards(index) or 0
			for j = 1, n do
				local text, _, ok = GetQuestLogLeaderBoard(j, index)
				if text and not ok then
					local s, share = Turned(text)
					b.parts[#b.parts + 1] = { s, share }
				end
			end
			local money = GetQuestLogRequiredMoney(index) or 0
			if money > GetMoney() then b.parts[#b.parts + 1] = { GetCoinTextureString(GetMoney()) .. " / " .. GetCoinTextureString(money), GetMoney() / money } end
			b.failed = complete == -1
			local known = Q.log[id]
			b.ready = not b.failed and (complete == 1 or #b.parts == 0 and (n > 0 or not known or known.ready))
			if b.ready then
				local q = Q.Get(id)
				local w = q and q.to[1]
				if w then
					b.back = Q.NameOf(w[1], w[2])
					local p = Q.PlacesOf(w[1], w[2])[1]
					if p and p[1] and p[1] ~= zone then b.back = b.back .. ", " .. p[1] end
				end
			end
			b.here = A.InZone(id, zone)
			if b.here or not SM.DB().qZone then out[#out + 1] = b end
		end
	end
	table.sort(out, function(a, b)
		if a.here ~= b.here then return a.here end
		if a.level ~= b.level then return a.level < b.level end
		if a.title ~= b.title then return a.title < b.title end
		return a.index < b.index
	end)
	return out
end

local clocks = {}         -- achievements against the clock: criteria -> { achievement, end }
local function Achievements(out)
	if not GetTrackedAchievements then return end
	for _, id in ipairs({ GetTrackedAchievements() }) do
		local _, name, _, done, _, _, _, about = GetAchievementInfo(id)
		if name and not done then
			local b = { achievement = id, title = name, parts = {} }
			local n, left = GetAchievementNumCriteria(id), 0
			for j = 1, n do
				local text, _, ok, have, need, _, flags, _, amount, criterion = GetAchievementCriteriaInfo(id, j)
				if not ok then
					left = left + 1
					if left <= 5 then
						if bit.band(flags or 0, 1) == 1 and amount then text = amount end
						b.parts[#b.parts + 1] = { text or "", (need or 0) > 0 and (have or 0) / need or 0 }
					end
				end
			end
			if left > 5 then b.parts[#b.parts + 1] = { "and " .. (left - 5) .. " more", 0 } end
			if n == 0 and about then b.parts[1] = { about, 0 } end
			for _, c in pairs(clocks) do if c[1] == id and c[2] > GetTime() then b.timer = c[2] - GetTime() end end
			out[#out + 1] = b
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the list
-- ------------------------------------------------------------------------------------------------
local function Text(size, parent)
	local t = (parent or inner):CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	t.skinSize = size
	t:SetJustifyH("LEFT")
	t:SetShadowColor(0, 0, 0, 1)
	t:SetShadowOffset(1, -1)
	return t
end
local function Dress(f) if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, f) end end

local function OnTitle(self, mouse)
	local b = self.block
	if not b then return end
	if b.achievement then
		if IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow() then ChatEdit_InsertLink(GetAchievementLink(b.achievement)) return end
		if IsShiftKeyDown() then RemoveTrackedAchievement(b.achievement) return end
		if not rawget(_G, "AchievementFrame") then AchievementFrame_LoadUI() end
		if not AchievementFrame:IsShown() then AchievementFrame_ToggleAchievementFrame() end
		AchievementFrame_SelectAchievement(b.achievement)
		return
	end
	if IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow() then ChatEdit_InsertLink(GetQuestLink(b.index))
	elseif IsShiftKeyDown() then
		RemoveQuestWatch(b.index)
		if rawget(_G, "QuestLog_Update") then QuestLog_Update() end
	elseif IsControlKeyDown() then
		ExpandQuestHeader(GetQuestSortIndex(b.index))
		-- (its number can be another now)
		for k = 1, (GetNumQuestLogEntries()) do
			if not select(5, GetQuestLogTitle(k)) and IdOf(k) == b.id then QuestLog_OpenToQuest(k) break end
		end
	elseif mouse == "RightButton" then A.FollowQuest(b.id)
	else A.ShowQuest(b.id) end
end
local function TitleTip(self)
	local b = self.block
	if not b then return end
	GameTooltip:SetOwner(self, (frame:GetCenter() or 0) * frame:GetScale() > UIParent:GetWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
	local link = b.achievement and GetAchievementLink(b.achievement) or not b.achievement and GetQuestLink(b.index)
	if link then GameTooltip:SetHyperlink(link:match("|H(.-)|h") or link) else GameTooltip:SetText(b.title) end
	GameTooltip:AddLine(" ")
	if b.achievement then GameTooltip:AddLine("Click: open it. Shift-click: stop tracking.", 0.6, 0.6, 0.6)
	else
		GameTooltip:AddLine("Click: on the map. Right-click: the arrow.", 0.6, 0.6, 0.6)
		GameTooltip:AddLine("Shift-click: stop tracking. Ctrl-click: quest log.", 0.6, 0.6, 0.6)
	end
	GameTooltip:Show()
end

local function Title(n)
	local t = titles[n]
	if t then return t end
	t = CreateFrame("Button", nil, inner)
	t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	t.mark = t:CreateTexture(nil, "ARTWORK")
	t.mark:SetTexture([[Interface\ChatFrame\ChatFrameExpandArrow]])
	t.mark:SetWidth(14) t.mark:SetHeight(14)
	t.mark:SetPoint("TOPLEFT", -13, -1)
	t.text = Text(15, t)
	t.text:SetPoint("TOPLEFT", 0, 0)
	t.far = Text(12, t)
	t.far:SetJustifyH("RIGHT")
	t.far:SetTextColor(0.65, 0.62, 0.55)
	t.far:SetPoint("TOPRIGHT", 0, -2)
	t.light = t:CreateTexture(nil, "HIGHLIGHT")
	t.light:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
	t.light:SetBlendMode("ADD")
	t.light:SetAllPoints()
	t:SetScript("OnClick", OnTitle)
	t:SetScript("OnEnter", TitleTip)
	t:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Dress(t)
	titles[n] = t
	return t
end
local function Line(n)
	local t = lines[n]
	if not t then
		t = Text(13)
		lines[n] = t
		Dress(inner)
	end
	return t
end

-- (nothing done yet: pale; the nearer to the end, the greener)
local function Shade(share) return 0.88 - 0.5 * share, 0.84 + 0.12 * share, 0.76 - 0.46 * share end
local function Clock(s)
	s = max(0, floor(s))
	return s >= 3600 and ("%d:%02d:%02d"):format(s / 3600, s % 3600 / 60, s % 60) or ("%d:%02d"):format(s / 60, s % 60)
end

-- the size of a text, once it is as wide as it may be
local function Tall(t) return max(t:GetHeight() or 0, 10) end

local function Place()
	local p = SM.DB().trackPos
	frame:SetScale(SM.Size("track"))
	frame:ClearAllPoints()
	if p then frame:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", p[1] / frame:GetScale(), p[2] / frame:GetScale())
	else frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -12 / frame:GetScale(), -170 / frame:GetScale()) end
end

-- moved by so much, never past an end
function SM.TrackerScroll(by)
	off = max(0, min(over, off + by))
	scroll:SetVerticalScroll(off)
	bar.busy = true
	if over > 0 then
		bar:SetMinMaxValues(0, over)
		bar:SetValue(off)
		bar:Show()
	else bar:Hide() end
	bar.busy = nil
end

local Items
local function Draw()
	dirty = false
	if Hidden() then
		watched = {}
		if frame then frame:Hide() Items({}) end
		-- (the arrow can still go to the nearest of what the game tracks)
		if SM.DB().qNear then Quests() end
		return
	end
	local list = Quests()
	local quests = #list
	Achievements(list)
	-- (a quest that is out of the log is not followed any more; Q.read: the log has been read once)
	local f = A.Followed()
	if f and f.quest and Q.read and not Q.log[f.quest] then A.Follow(nil) f = nil end
	-- (not while the corner is pulled: the list is only not read yet)
	if #list == 0 and not (grip and grip.from) then frame:Hide() Items({}) return end
	frame:Show()
	head.text:SetText(quests > 0 and ("Quests  |cffb8a888%d|r"):format(GetNumQuestWatches()) or "Achievements")
	usedTitles, usedLines = 0, 0
	local shut = SM.DB().trackShut
	WIDE = SM.DB().trackW or 227
	frame:SetWidth(WIDE)
	inner:SetWidth(WIDE + 14)
	local y = 0
	for i = shut and #list + 1 or 1, #list do
		local b = list[i]
		usedTitles = usedTitles + 1
		local t = Title(usedTitles)
		t.block, b.button = b, t
		t.text:SetWidth(WIDE - 46)
		if b.achievement then
			t.text:SetText(b.title)
			t.text:SetTextColor(1, 0.82, 0)
		else
			local c = GetQuestDifficultyColor(b.level)
			t.text:SetText(("[%d] %s"):format(b.level, b.title))
			t.text:SetTextColor(c.r, c.g, c.b)
		end
		t.far:SetText(b.id and fars[b.id] or "")
		if f and f.quest and f.quest == b.id then t.mark:Show() else t.mark:Hide() end
		t:SetWidth(WIDE) t:SetHeight(Tall(t.text) + 2)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", inner, "TOPLEFT", 14, y)
		t:Show()
		y = y - t:GetHeight()
		b.clock = nil
		local function Put(text, r, g, bl)
			usedLines = usedLines + 1
			local l = Line(usedLines)
			l:SetWidth(WIDE - 14)
			l:SetText(text)
			l:SetTextColor(r, g, bl)
			l:ClearAllPoints()
			l:SetPoint("TOPLEFT", inner, "TOPLEFT", 28, y)
			l:Show()
			y = y - Tall(l) - 1
			return l
		end
		if b.timer then
			b.ends = GetTime() + b.timer
			b.clock = Put("Time left: " .. Clock(b.timer), 1, 0.5, 0.2)
		end
		if b.failed then Put("Failed", 1, 0.2, 0.15)
		elseif b.ready then Put(b.back and "Done: back to " .. b.back or "Done", 0.3, 1, 0.3)
		else for _, p in ipairs(b.parts) do Put(p[1], Shade(p[2])) end end
		y = y - GAP
	end
	-- as high as the corner was dragged, or down to a little above the foot of the screen; what is longer scrolls
	local room = SM.DB().trackH or 101
	local tall = max(1, -y)
	local seen = shut and 1 or max(20, min(tall, room - 24))
	-- (while the corner is dragged: as high as it would be with a list long enough)
	if grip.from then seen = max(20, room - 24) end
	inner:SetHeight(tall)
	scroll:SetHeight(seen)
	frame:SetHeight(shut and 24 or 24 + seen)
	over = shut and 0 or max(0, tall - seen)
	SM.TrackerScroll(0)
	scroll:EnableMouseWheel(over > 0)
	grip.may = not shut and not SM.DB().qLock
	if not grip.may and not grip.from then grip:Hide() end
	scroll:UpdateScrollChildRect()
	for i = usedTitles + 1, #titles do titles[i]:Hide() titles[i].block = nil end
	for i = usedLines + 1, #lines do lines[i]:Hide() end
	head.fold:SetText(shut and "+" or "-")
	Items(list)
end

-- ------------------------------------------------------------------------------------------------
-- things to use: a column of buttons at the left of the list. Only the game's own secure buttons may use a thing; they
-- are placed by the screen and not by the list, because what they hang on could not be moved in combat either
-- ------------------------------------------------------------------------------------------------
local uses, waiting = {}, false
local function Use(i)
	local b = uses[i]
	if b then return b end
	b = CreateFrame("Button", "ShaggyMapsUse" .. i, UIParent, "SecureActionButtonTemplate")
	b:SetWidth(30) b:SetHeight(30)
	b:SetFrameStrata("MEDIUM")
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("type", "item")
	b.back = b:CreateTexture(nil, "BACKGROUND")
	b.back:SetTexture(0, 0, 0, 0.9)
	b.back:SetPoint("TOPLEFT", -1, 1) b.back:SetPoint("BOTTOMRIGHT", 1, -1)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.count:SetPoint("BOTTOMRIGHT", -1, 1)
	b.cool = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cool:SetAllPoints()
	b:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	b:SetScript("OnEnter", function(self)
		if not self.link then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetHyperlink(self.link)
		GameTooltip:AddLine("For: " .. (self.quest or "?"), 1, 0.82, 0)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	uses[i] = b
	return b
end
function Items(list)
	if InCombatLockdown() then waiting = true return end
	waiting = false
	local n = 0
	if frame and frame:IsShown() and not SM.DB().trackShut then
		for _, q in ipairs(list) do
			local link, icon, charges
			if q.index and not q.ready and n < 12 then link, icon, charges = GetQuestLogSpecialItemInfo(q.index) end
			if link then
				n = n + 1
				local b = Use(n)
				b.link, b.quest = link:match("|H(.-)|h") or link, q.title
				b.item = tonumber(link:match("item:(%d+)"))
				b:SetAttribute("item", link:match("%[(.-)%]") or "item:" .. (b.item or 0))
				b.icon:SetTexture(icon)
				b.count:SetText((charges or 0) > 1 and charges or "")
				b:SetScale(frame:GetScale())
				b:ClearAllPoints()
				b:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", (frame:GetLeft() or 0) - 18, (frame:GetTop() or 0) - 2 - (n - 1) * 34)
				b:Show()
			end
		end
	end
	for i = n + 1, #uses do uses[i]:Hide() end
	SM.TrackerCool()
end
function SM.TrackerCool()
	for _, b in ipairs(uses) do
		if b:IsShown() and b.item then
			local from, long, on = GetItemCooldown(b.item)
			CooldownFrame_SetTimer(b.cool, from or 0, long or 0, on or 0)
		end
	end
end

-- ------------------------------------------------------------------------------------------------
local function Create()
	frame = CreateFrame("Frame", "ShaggyMapsTracker", UIParent)
	SM.tracker = frame
	frame:SetWidth(WIDE) frame:SetHeight(24)
	frame:SetFrameStrata("LOW")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	head = CreateFrame("Button", nil, frame)
	head:SetPoint("TOPLEFT") head:SetPoint("TOPRIGHT")
	head:SetHeight(20)
	head.text = Text(17, head)
	head.text:SetPoint("LEFT", 0, 0)
	head.text:SetTextColor(1, 0.82, 0)
	head.fold = Text(17, head)
	head.fold:SetPoint("RIGHT", -2, 0)
	head.fold:SetTextColor(1, 0.82, 0)
	local rule = head:CreateTexture(nil, "ARTWORK")
	rule:SetTexture(0.85, 0.65, 0.2, 0.55)
	rule:SetHeight(1)
	rule:SetPoint("BOTTOMLEFT") rule:SetPoint("BOTTOMRIGHT")
	head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then SM.ToggleOptions() return end
		SM.DB().trackShut = not SM.DB().trackShut or nil
		dirty = true
	end)
	head:SetScript("OnDragStart", function() if not SM.DB().qLock then frame:StartMoving() end end)
	head:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		local x, y = frame:GetRight(), frame:GetTop()
		if x then SM.DB().trackPos = { x * frame:GetScale(), y * frame:GetScale() } end
		Place()
		dirty = true
	end)
	head:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Quests")
		GameTooltip:AddLine((SM.DB().qLock and "" or "Drag to move. ") .. "Click: fold. Right-click: settings.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	head:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- the list itself, seen through a window: the wheel or the bar moves it
	scroll = CreateFrame("ScrollFrame", nil, frame)
	scroll:SetPoint("TOPLEFT", -14, -24) scroll:SetPoint("RIGHT", 0, 0)
	scroll:SetHeight(20)
	inner = CreateFrame("Frame", nil, scroll)
	inner:SetWidth(WIDE + 14) inner:SetHeight(20)
	scroll:SetScrollChild(inner)
	scroll:SetScript("OnMouseWheel", function(_, d) SM.TrackerScroll(-d * 36) end)
	bar = CreateFrame("Slider", nil, frame)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(6)
	bar:SetPoint("TOPLEFT", frame, "TOPRIGHT", 4, -26) bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 4, 0)
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetTexture(0, 0, 0, 0.4)
	local thumb = bar:CreateTexture(nil, "ARTWORK")
	thumb:SetTexture(0.62, 0.47, 0.2, 0.9)
	thumb:SetWidth(6) thumb:SetHeight(24)
	bar:SetThumbTexture(thumb)
	bar:SetMinMaxValues(0, 1)
	bar:SetValueStep(1)
	bar:SetValue(0)
	bar:Hide()
	bar:SetScript("OnValueChanged", function(self, v) if not self.busy then off = v SM.TrackerScroll(0) end end)
	-- the corner, at the bottom right
	local shade = frame:CreateTexture(nil, "BACKGROUND")
	shade:SetAllPoints()
	shade:SetTexture(0, 0, 0, 0.35)
	shade:Hide()
	grip = CreateFrame("Button", nil, frame)
	grip:SetWidth(16) grip:SetHeight(16)
	grip:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 2, 4)
	-- (The list is on a low layer, so that windows and bars lie over it. The corner is not: where an action bar or
	-- another frame stands over the foot of the list - an empty button is not seen, but it takes the click - the
	-- corner must still be the one that is clicked. It is only there while the mouse is in the list.)
	grip:SetFrameStrata("HIGH")
	grip:SetFrameLevel(30)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip:SetAlpha(0.7)
	grip:Hide()
	grip:SetScript("OnMouseDown", function(self, mouse)
		if mouse ~= "LeftButton" then return end
		local x, y = GetCursorPosition()
		self.from = { x, y, WIDE, frame:GetHeight(), frame:GetRight() }
		shade:Show()
	end)
	local function Let(self)
		if not self.from then return end
		self.from = nil
		shade:Hide()
		dirty = true
	end
	grip:SetScript("OnMouseUp", function(self, mouse)
		if mouse == "RightButton" then
			SM.DB().trackW, SM.DB().trackH = nil, nil
			off, dirty = 0, true
		end
		Let(self)
	end)
	-- (The pull is not over when the corner is hidden for a moment - the list is drawn anew while it is pulled, and may
	-- be gone and back - but when the mouse button is let go, here or anywhere.)
	grip:SetScript("OnUpdate", function(self)
		local f = self.from
		if not f then return end
		if not IsMouseButtonDown("LeftButton") then Let(self) return end
		local x, y = GetCursorPosition()
		if x == f.x and y == f.y then return end
		f.x, f.y = x, y
		local s = frame:GetEffectiveScale()
		local wide = f[3] + (x - f[1]) / s
		local db = SM.DB()
		db.trackW = floor(max(170, min(520, wide)) + 0.5)
		db.trackH = floor(max(70, min((frame:GetTop() or 700) - 8, f[4] - (y - f[2]) / s)) + 0.5)
		-- (the list hangs on its right edge, which moves with the corner. At the edge of the screen it stays, and the list
		-- grows to the left instead)
		local at = min((f[5] + db.trackW - f[3]) * frame:GetScale(), UIParent:GetWidth() - 14 * frame:GetScale())
		db.trackPos = { at, (frame:GetTop() or 0) * frame:GetScale() }
		Place()
		Draw()
	end)
	grip:SetScript("OnEnter", function(self)
		self:SetAlpha(1)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Size of the list")
		GameTooltip:AddLine("Drag: wider, narrower, higher, lower. What does not fit scrolls with the wheel.", 1, 1, 1, true)
		GameTooltip:AddLine("Right-click: its own size.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function(self) self:SetAlpha(0.7) GameTooltip:Hide() end)
	Dress(frame)
	Place()
end
function SM.TrackerPlace() if frame then Place() dirty = true end end

-- the game's own list: away while this one is on
local theirsOff
local function Theirs()
	local w = rawget(_G, "WatchFrame")
	if not w then return end
	if SM.DB().qTrack then
		if not theirsOff then
			theirsOff = true
			if not w.shaggyHooked then
				w.shaggyHooked = true
				w:HookScript("OnShow", function(self) if theirsOff then self:Hide() end end)
			end
		end
		w:Hide()
	elseif theirsOff then
		theirsOff = nil
		w:Show()
		if rawget(_G, "WatchFrame_Update") then WatchFrame_Update() end
	end
end
function SM.TrackerRefresh() Theirs() SM.TrackerPlace() A.Resize() A.looked = nil dirty = true end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "TRACKED_ACHIEVEMENT_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_LEVEL_UP",
	"PLAYER_REGEN_ENABLED", "BAG_UPDATE_COOLDOWN", "PLAYER_MONEY", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "ACHIEVEMENT_EARNED", "ITEM_PUSH" }) do ev:RegisterEvent(e) end
local ready
ev:SetScript("OnEvent", function(_, event, ...)
	if event == "PLAYER_LOGIN" then Create() Theirs() ready = true dirty = true return end
	if event == "BAG_UPDATE_COOLDOWN" then SM.TrackerCool() return end
	if event == "PLAYER_REGEN_ENABLED" and not waiting then return end
	if event == "TRACKED_ACHIEVEMENT_UPDATE" then
		local id, criterion, gone, long = ...
		if criterion and gone and long then clocks[criterion] = gone < long and { id, GetTime() + long - gone } or nil end
	end
	dirty = true
end)
for _, f in ipairs({ "AddQuestWatch", "RemoveQuestWatch", "AddTrackedAchievement", "RemoveTrackedAchievement" }) do
	if rawget(_G, f) then hooksecurefunc(f, SM.TrackerSoon) end
end

local wait, turn = 0, 0
ev:SetScript("OnUpdate", function(_, e)
	if not ready then return end
	wait = wait + e
	if wait < 0.1 then return end
	wait = 0
	if dirty and not Q.Reading() then Draw() end
	if usedTitles == 0 or not frame:IsShown() then return end
	-- the corner is seen only while the mouse is in the list (or pulls it)
	if grip.may and (grip.from or frame:IsMouseOver(4, -18, -4, 14)) then grip:Show() else grip:Hide() end
	-- how far: one quest at a time, so that it costs nothing
	turn = turn % usedTitles + 1
	local t = titles[turn]
	local b = t.block
	if b and b.id then
		local _, far = A.Nearest(b.id)
		local text = far and ("%d yd"):format(far) or ""
		if fars[b.id] ~= text then
			fars[b.id] = text
			t.far:SetText(text)
		end
	end
	for i = 1, usedTitles do
		b = titles[i].block
		if b and b.clock then b.clock:SetText("Time left: " .. Clock(b.ends - GetTime())) end
	end
end)
