--[[
	ShaggyTalents: the window (/stalents, the N key). On the left what there is to look at: your talents as they are
	(each spec) and your builds. On the right the three trees. In a build, click a talent to add a point and
	right-click to take one back (with Shift: as many as go).
]]
local ST = ShaggyTalents
local max, min = math.max, math.min

local WHITE = [[Interface\Buttons\WHITE8X8]]
local CELL, ICON, COLS = 44, 34, 4
local LIST_W, ROW_H, LIST_ROWS = 152, 20, 13      -- the list; the buttons under it are centred on it
local COL_W = LIST_W                               -- the left column
local HEAD_H, GAP = 30, 10
local PAD = 12                -- room left and right of the talents in a tree
local TREE_W = COLS * CELL + 2 * PAD

local win, list, trees, rows, bar = nil, nil, {}, {}, {}
local status
local specs = {}

-- the name of a spec: "Main Spec" and "Off Spec", or what this character has called them
local function SpecName(g)
	local names = ST.Char().specNames
	local n = type(names) == "table" and names[g]
	return (n and n ~= "") and n or (g == 1 and "Main Spec" or "Off Spec")
end
local function NameSpec(g, name)
	local char = ST.Char()
	char.specNames = type(char.specNames) == "table" and char.specNames or {}
	name = (name or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, ST.NAME_MAX)
	char.specNames[g] = (name ~= "") and name or nil
end
local view = { kind = "actual", group = nil }      -- or { kind = "build", build = b }
local plan                                          -- the build being worked on
local offset = 0

local function Tip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title)
	if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
	GameTooltip:Show()
end

local function Button(parent, text, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(text)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self) Tip(self, self:GetText() or text, tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

local function Say(msg)
	if UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 0.3, 0.2) else ST.Print(msg) end
end

-- ------------------------------------------------------------------------------------------------
-- small boxes to type in: a name, a link to read, a link to copy; and a yes / no
-- ------------------------------------------------------------------------------------------------
local function Box(dialog, wide) return _G[dialog:GetName() .. (wide and "WideEditBox" or "EditBox")] end

StaticPopupDialogs["SHAGGYTALENTS_NAME"] = {
	text = "%s", button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel", hasEditBox = 1, maxLetters = ST.NAME_MAX,
	OnShow = function(self, data)
		local eb = Box(self)
		if eb.SetMaxLetters then eb:SetMaxLetters(ST.NAME_MAX) end
		eb:SetText(data and data.text or "")
		eb:SetFocus()
		eb:HighlightText()
	end,
	OnAccept = function(self, data) if data and data.fn then data.fn(Box(self):GetText() or "") end end,
	EditBoxOnEnterPressed = function(self, data)
		local dialog = self:GetParent()
		if data and data.fn then data.fn(self:GetText() or "") end
		dialog:Hide()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs["SHAGGYTALENTS_LINK"] = {
	text = "%s", button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel", hasEditBox = 1, hasWideEditBox = 1, maxLetters = 400,
	OnShow = function(self, data)
		local eb = Box(self, true)
		eb:SetText(data and data.text or "")
		eb:SetFocus()
		eb:HighlightText()
	end,
	OnAccept = function(self, data) if data and data.fn then data.fn(Box(self, true):GetText() or "") end end,
	EditBoxOnEnterPressed = function(self, data)
		local dialog = self:GetParent()
		if data and data.fn then data.fn(self:GetText() or "") end
		dialog:Hide()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs["SHAGGYTALENTS_SURE"] = {
	text = "%s", button1 = YES or "Yes", button2 = NO or "No",
	OnAccept = function(self, data) if data and data.fn then data.fn() end end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
local function Ask(which, text, data)
	local d = StaticPopup_Show(which, text, nil, data)
	if d then d.data = data end
	-- (the box is filled when it opens; opened before the data was there, it is filled now)
	local info = StaticPopupDialogs[which]
	if d and info.OnShow then info.OnShow(d, data) end
end

-- ------------------------------------------------------------------------------------------------
-- what is shown
-- ------------------------------------------------------------------------------------------------
local Update, RowMenu

-- (your own talents with points put in that are not learned yet: those are kept in "plan" as well, until Save)
local function Shown()
	if view.kind == "build" then return plan end
	return plan or ST.Actual(view.group)
end

local function Select(kind, what)
	if kind == "build" then
		view = { kind = "build", build = what }
		plan = ST.PlanOf(what)
	else
		view = { kind = "actual", group = what }
		plan = nil
	end
	if Update then Update() end
end
ST.Select = Select

local function Keep()
	if view.kind == "build" and view.build and plan then view.build.code = ST.Encode(plan) end
end

-- Your own talents, in the spec you are in: points are put in first and learned together with Save, so a slip of the
-- mouse costs nothing.
local function Drafting()
	if view.kind ~= "actual" then return false end
	local active = GetActiveTalentGroup and GetActiveTalentGroup() or 1
	return (view.group or active) == active
end
local function Pending()
	if view.kind ~= "actual" or not plan then return 0 end
	return ST.Total(plan) - ST.Total(ST.Actual())
end
local function Editable() return (view.kind == "build" or Drafting()) and not ST.Applying() end

local WHY = {
	full = "That talent is full.", points = "A level 80 has no more points than that.",
	row = "That row is not open yet: five points in the rows above for each row.",
	needs = "Another talent has to be full first.", none = "No point there to take back.",
	needed = "Another talent in the build needs that one.",
}

local function Add(tab, i, all)
	if not Editable() then return end
	-- (your own talents: on top of what you have, and no more than your free points)
	local cap
	if view.kind == "actual" then
		local have = ST.Actual()
		cap = ST.Total(have) + ST.Free()
		plan = plan or have
	end
	local did = false
	repeat
		local ok, why, other = ST.CanAdd(plan, tab, i, cap)
		if not ok then
			if not did then
				local msg = WHY[why] or "That point cannot go there."
				if why == "points" and cap then msg = "You have no more free talent points." end
				if why == "needs" and other then msg = ST.Trees()[tab].talents[other].name .. " has to be full first." end
				Say(msg)
			end
			break
		end
		plan[tab][i] = (plan[tab][i] or 0) + 1
		did = true
	until not all
	if did then Keep() Update() end
end

local function Remove(tab, i, all)
	if not Editable() then return end
	-- (your own talents: only a point that is not learned yet comes back)
	local have = view.kind == "actual" and ST.Actual()
	if have and not plan then Say("A talent you have learned stays. Only points you have just put in can be taken back.") return end
	local did = false
	repeat
		if have and (plan[tab][i] or 0) <= (have[tab][i] or 0) then
			if not did then Say("A talent you have learned stays. Only points you have just put in can be taken back.") end
			break
		end
		local ok, why, other = ST.CanRemove(plan, tab, i)
		if not ok then
			if not did then
				local msg = WHY[why] or "That point cannot be taken back."
				if why == "row" then msg = "The rows below need the points above them." end
				if why == "needed" and other then msg = ST.Trees()[tab].talents[other].name .. " needs that talent." end
				Say(msg)
			end
			break
		end
		local v = (plan[tab][i] or 0) - 1
		plan[tab][i] = v > 0 and v or nil
		did = true
	until not all
	if have and Pending() <= 0 then plan = nil end
	if did then Keep() Update() end
end

-- ------------------------------------------------------------------------------------------------
-- the trees
-- ------------------------------------------------------------------------------------------------
local function CellTip(self)
	local tab, i = self.tab, self.index
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local group = view.kind == "actual" and view.group or nil
	if not pcall(GameTooltip.SetTalent, GameTooltip, tab, i, false, false, group) then
		GameTooltip:SetText(ST.Trees()[tab].talents[i].name)
	end
	if view.kind == "build" then
		local t = ST.Trees()[tab].talents[i]
		local have = ST.Actual()[tab][i] or 0
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(("In this build: %d / %d    (you have %d)"):format(plan[tab][i] or 0, t.max, have), 1, 0.82, 0)
		if Editable() then
			GameTooltip:AddLine("Click: a point. Right-click: take one back. With Shift: as many as go.", 0.6, 0.6, 0.6, true)
		end
	elseif Drafting() then
		local more = plan and (plan[tab][i] or 0) - (ST.Actual()[tab][i] or 0) or 0
		GameTooltip:AddLine(" ")
		if more > 0 then GameTooltip:AddLine(("Put in, not learned yet: %d"):format(more), 1, 0.82, 0) end
		GameTooltip:AddLine("Click: put a point in. Right-click: take it back. Nothing is learned until you click Save.", 0.6, 0.6, 0.6, true)
	end
	GameTooltip:Show()
end

local function MakeCell(tree, tab, i, t)
	local b = CreateFrame("Button", nil, tree)
	b:SetWidth(ICON) b:SetHeight(ICON)
	b:SetPoint("TOPLEFT", tree, "TOPLEFT", PAD + (t.col - 1) * CELL + (CELL - ICON) / 2, -HEAD_H - (t.tier - 1) * CELL - (CELL - ICON) / 2)
	b.tab, b.index = tab, i
	b.edge = b:CreateTexture(nil, "BACKGROUND")
	b.edge:SetTexture(WHITE)
	b.edge:SetPoint("TOPLEFT", -2, 2)
	b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.icon:SetTexture(t.icon)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture(WHITE)
	hl:SetAllPoints()
	hl:SetVertexColor(1, 1, 1, 0.15)
	b.plate = b:CreateTexture(nil, "OVERLAY")
	b.plate:SetTexture(WHITE)
	b.plate:SetVertexColor(0, 0, 0, 0.8)
	b.rank = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.rank.skinSize = 12
	b.rank:SetPoint("BOTTOMRIGHT", 3, -4)
	b.plate:SetPoint("TOPLEFT", b.rank, "TOPLEFT", -2, 1)
	b.plate:SetPoint("BOTTOMRIGHT", b.rank, "BOTTOMRIGHT", 1, -1)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(self, mouse)
		if ST.Applying() then return end
		if view.kind ~= "build" and not Drafting() then Say("Switch to this spec to put points into it.") return end
		if mouse == "RightButton" then Remove(self.tab, self.index, IsShiftKeyDown()) else Add(self.tab, self.index, IsShiftKeyDown()) end
		if GameTooltip:IsOwned(self) then CellTip(self) end
	end)
	b:SetScript("OnEnter", CellTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

-- a line from a talent to the one that needs it: down, or across, or down and then across
local function Line(tree, from, to)
	local set = {}
	local function Piece(x, y, w, h)
		local l = tree:CreateTexture(nil, "BORDER")
		l:SetTexture(WHITE)
		l:SetWidth(max(1, w)) l:SetHeight(max(1, h))
		l:SetPoint("TOPLEFT", tree, "TOPLEFT", x, -y)
		set[#set + 1] = l
	end
	local function Mid(t) return PAD + (t.col - 1) * CELL + CELL / 2, HEAD_H + (t.tier - 1) * CELL + CELL / 2 end
	local x1, y1 = Mid(from)
	local x2, y2 = Mid(to)
	local half = ICON / 2
	if from.col == to.col then
		Piece(x1 - 1.5, y1 + half, 3, (y2 - half) - (y1 + half))
	elseif from.tier == to.tier then
		local a, b = min(x1, x2) + half, max(x1, x2) - half
		Piece(a, y1 - 1.5, b - a, 3)
	else
		Piece(x1 - 1.5, y1 + half, 3, y2 - (y1 + half) + 1.5)
		if x2 > x1 then Piece(x1, y2 - 1.5, (x2 - half) - x1, 3) else Piece(x2 + half, y2 - 1.5, x1 - (x2 + half), 3) end
	end
	return set
end

local function BuildTrees()
	local T = ST.Trees()
	if not T or trees[1] then return T ~= nil end
	local tiers = 1
	for _, tree in ipairs(T) do for _, t in pairs(tree.talents) do tiers = max(tiers, t.tier) end end
	local w, h = TREE_W, HEAD_H + tiers * CELL + 6
	for tab, tree in ipairs(T) do
		local f = CreateFrame("Frame", nil, win)
		f:SetWidth(w) f:SetHeight(h)
		f:SetPoint("TOPLEFT", win, "TOPLEFT", 14 + COL_W + 12 + (tab - 1) * (w + GAP), -44)
		f:SetBackdrop({ bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
			edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		f:SetBackdropColor(0, 0, 0, 0.5)
		-- the game's own painting for this tree, behind the talents. It is kept in pieces (the top left one 256 x 256,
		-- the bottom left one under it) and is wider than a tree here: a strip from its middle is shown, at its
		-- own proportions, dimmed so that the icons stand out.
		if tree.background then
			local ART_W, ART_H = 300, 331              -- the painted part of the whole picture
			local inW, inH = w - 6, h - 6
			local strip = inW * ART_H / inH             -- how wide a strip of the picture fits
			local u1, u2 = (ART_W / 2 - strip / 2) / 256, (ART_W / 2 + strip / 2) / 256
			if u1 >= 0 and u2 <= 1 then
				local topH = inH * 256 / ART_H
				local base = [[Interface\TalentFrame\]] .. tree.background
				local top = f:CreateTexture(nil, "BACKGROUND")
				top:SetTexture(base .. "-TopLeft")
				top:SetTexCoord(u1, u2, 0, 1)
				top:SetPoint("TOPLEFT", 3, -3)
				top:SetWidth(inW) top:SetHeight(topH)
				local bottom = f:CreateTexture(nil, "BACKGROUND")
				bottom:SetTexture(base .. "-BottomLeft")
				bottom:SetTexCoord(u1, u2, 0, (ART_H - 256) / 128)
				bottom:SetPoint("TOPLEFT", 3, -3 - topH)
				bottom:SetWidth(inW) bottom:SetHeight(inH - topH)
				top:SetVertexColor(0.55, 0.55, 0.55)
				bottom:SetVertexColor(0.55, 0.55, 0.55)
				f.art = { top, bottom }
			end
		end
		f.icon = f:CreateTexture(nil, "ARTWORK")
		f.icon:SetWidth(20) f.icon:SetHeight(20)
		f.icon:SetPoint("TOPLEFT", 8, -6)
		f.icon:SetTexture(tree.icon)
		f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		f.name = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		f.name.skinSize = 14
		f.name:SetPoint("LEFT", f.icon, "RIGHT", 6, 0)
		f.name:SetText(tree.name)
		f.points = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		f.points.skinSize = 14
		f.points:SetPoint("TOPRIGHT", -8, -9)
		f.cells, f.lines = {}, {}
		for i, t in pairs(tree.talents) do f.cells[i] = MakeCell(f, tab, i, t) end
		for i, t in pairs(tree.talents) do
			for _, need in ipairs(t.needs) do
				f.lines[#f.lines + 1] = { need = need, to = i, set = Line(f, tree.talents[need], t) }
			end
		end
		trees[tab] = f
	end
	return true
end

local function PaintTrees()
	local T = ST.Trees()
	local shown = Shown()
	local have = (view.kind == "build" or plan) and ST.Actual() or nil
	local edit = Editable()
	-- (your own talents: no further than your free points go)
	local cap = view.kind == "actual" and (ST.Total(ST.Actual()) + ST.Free()) or nil
	for tab, f in ipairs(trees) do
		for i, b in pairs(f.cells) do
			local t = T[tab].talents[i]
			local v = shown[tab][i] or 0
			b.rank:SetText(v .. "/" .. t.max)
			if v >= t.max then b.rank:SetTextColor(0.3, 1, 0.3) elseif v > 0 then b.rank:SetTextColor(1, 0.82, 0) else b.rank:SetTextColor(0.6, 0.6, 0.6) end
			local open = v > 0 or (edit and ST.CanAdd(plan or shown, tab, i, cap))
			if b.icon.SetDesaturated then b.icon:SetDesaturated(not open) end
			b.icon:SetVertexColor(open and 1 or 0.55, open and 1 or 0.55, open and 1 or 0.55)
			-- the edge: in a build, what is still to learn (gold), what you have that the build does not (red)
			local a = have and (have[tab][i] or 0)
			if a and a > v then b.edge:SetVertexColor(1, 0.15, 0.1, 1)
			elseif a and a < v then b.edge:SetVertexColor(1, 0.82, 0, 0.9)
			elseif v > 0 then b.edge:SetVertexColor(0.25, 0.8, 0.25, 0.8)
			else b.edge:SetVertexColor(0.25, 0.22, 0.18, 1) end
		end
		for _, l in ipairs(f.lines) do
			local full = (shown[tab][l.need] or 0) >= T[tab].talents[l.need].max
			for _, piece in ipairs(l.set) do
				if full then piece:SetVertexColor(1, 0.82, 0, 0.9) else piece:SetVertexColor(0.45, 0.42, 0.38, 0.9) end
			end
		end
		f.points:SetText(ST.TabTotal(shown, tab))
	end
end

-- ------------------------------------------------------------------------------------------------
-- the list on the left, and the buttons
-- ------------------------------------------------------------------------------------------------
local function Entries()
	local out = {}
	local groups = GetNumTalentGroups and GetNumTalentGroups() or 1
	local active = GetActiveTalentGroup and GetActiveTalentGroup() or 1
	for g = 1, max(1, groups) do
		out[#out + 1] = { kind = "actual", group = g,
			label = SpecName(g) .. ((g == active) and " (Active)" or ""),
			sum = ST.Summary(ST.Actual(g)) }
	end
	for _, b in ipairs(ST.Builds()) do
		local p = ST.PlanOf(b)
		out[#out + 1] = { kind = "build", build = b, label = b.name, sum = ST.Summary(p) }
	end
	return out
end

local function PaintList()
	local entries = Entries()
	offset = max(0, min(offset, #entries - LIST_ROWS))
	local activeGroup = GetActiveTalentGroup and GetActiveTalentGroup() or 1
	for i, r in ipairs(rows) do
		local e = entries[i + offset]
		r.entry = e
		if e then
			local sel = (e.kind == "build" and view.kind == "build" and view.build == e.build)
				or (e.kind == "actual" and view.kind == "actual" and (view.group or activeGroup) == e.group)
			if sel then r.sel:Show() else r.sel:Hide() end
			r.name:SetText((e.kind == "actual" and "|cffffd100" or "|cffffffff") .. e.label .. "|r")
			r.sum:SetText(e.sum)
			r:Show()
		else
			r:Hide()
		end
	end
end

local function Layout(buttons)
	for _, b in pairs(bar) do b:Hide() end
	local prev
	for _, key in ipairs(buttons) do
		local b = bar[key]
		b:ClearAllPoints()
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", trees[1] or win, "BOTTOMLEFT", 0, -8) end
		b:Show()
		prev = b
	end
end

local function PaintBar()
	if not trees[1] then return end
	local done, of = ST.Applying()
	if view.kind == "build" then
		Layout({ "apply", "copy", "share", "clear" })
		bar.apply:SetText(done and "Stop" or "Apply")
		local total = ST.Total(plan)
		local _, missing, extra = ST.Queue(plan)
		local s = ("Points %d / %d"):format(total, ST.MAX_POINTS)
		if total > 0 then s = s .. ("   level %d"):format(total + 9) end
		if done then s = ("Spending %d / %d ..."):format(done, of)
		elseif extra then s = s .. "   |cffff4030not from your talents (" .. extra .. ")|r"
		elseif missing > 0 then s = s .. ("   |cffffd100%d to learn, %d free|r"):format(missing, ST.Free())
		elseif total > 0 then s = s .. "   |cff40ff40you have this build|r" end
		status:SetText(s)
	else
		local active = GetActiveTalentGroup and GetActiveTalentGroup() or 1
		local other = (view.group or active) ~= active
		local more = Pending()
		if more > 0 and not done then Layout({ "learn", "undo", "save", "share" }) else Layout({ "save", "share" }) end
		local s = ("Points spent %d"):format(ST.Total(ST.Actual(view.group)))
		if not other then s = s .. ("   free %d"):format(ST.Free()) end
		if done then s = ("Learning %d / %d ..."):format(done, of)
		elseif more > 0 then s = s .. ("   |cffffd100%d put in: Save learns %s|r"):format(more, more == 1 and "it" or "them") end
		status:SetText(s)
	end
end

function Update()
	if not win or not win:IsShown() then return end
	if not BuildTrees() then status:SetText("The talents are not known yet. Close this window and open it again in a moment.") return end
	-- a build that was deleted from under the window
	if view.kind == "build" and not ST.Find(view.build.name) then view, plan = { kind = "actual" }, nil end
	-- points put into your own talents: what has been learned since is no longer waiting, and with nothing left
	-- waiting (or in the other spec) there is nothing to keep
	if view.kind == "actual" and plan then
		if not Drafting() then plan = nil
		else
			local have = ST.Actual()
			for tab in ipairs(have) do
				for i, rank in pairs(have[tab]) do if (plan[tab][i] or 0) < rank then plan[tab][i] = rank end end
			end
			if ST.Total(plan) <= ST.Total(have) then plan = nil end
		end
	end
	PaintTrees()
	PaintList()
	PaintBar()
	-- the spec buttons: only with two specs; the one in use is lit and cannot be clicked
	local groups = GetNumTalentGroups and GetNumTalentGroups() or 1
	local active = GetActiveTalentGroup and GetActiveTalentGroup() or 1
	for g, b in ipairs(specs) do
		if groups > 1 then
			b:Show()
			specs.head:Show() specs.rule:Show()
			b:SetText(SpecName(g))
			if g == active then b:LockHighlight() b.active:Show() else b:UnlockHighlight() b.active:Hide() end
		else
			b:Hide()
			specs.head:Hide() specs.rule:Hide()
		end
	end
end
ST.Refresh = function() if win and win:IsShown() then Update() end end

-- a new name for a line of the list: a build, or a spec (its name here and on its button; an empty name gives a
-- spec back its own)
local function Rename(e)
	if e.kind == "build" then
		local b = e.build
		Ask("SHAGGYTALENTS_NAME", "A new name:", { text = b.name, fn = function(name) ST.Rename(b, name) Update() end })
	else
		local g = e.group
		Ask("SHAGGYTALENTS_NAME", "A name for this spec (empty for \"" .. (g == 1 and "Main Spec" or "Off Spec") .. "\"):",
			{ text = SpecName(g), fn = function(name) NameSpec(g, name) Update() end })
	end
end

-- right-click on a line: a small menu (a click anywhere else closes it)
local menuFrame, sheet
RowMenu = function(e)
	menuFrame = menuFrame or CreateFrame("Frame", "ShaggyTalentsMenu", UIParent, "UIDropDownMenuTemplate")
	if not sheet then
		sheet = CreateFrame("Button", nil, UIParent)
		sheet:SetAllPoints(UIParent)
		sheet:SetFrameStrata("FULLSCREEN")
		sheet:RegisterForClicks("AnyUp")
		sheet:SetScript("OnClick", function(self) self:Hide() CloseDropDownMenus() end)
		sheet:Hide()
		local drop = rawget(_G, "DropDownList1")
		if drop and drop.HookScript then drop:HookScript("OnHide", function() sheet:Hide() end) end
	end
	local m = {
		{ text = e.label, isTitle = true, notCheckable = true },
		{ text = "Rename", notCheckable = true, func = function() Rename(e) end },
	}
	-- (a build can be deleted; a spec cannot)
	if e.kind == "build" then
		local b = e.build
		m[#m + 1] = { text = "Delete", notCheckable = true, func = function()
			Ask("SHAGGYTALENTS_SURE", ("Delete the build \"%s\"?"):format(b.name), { fn = function()
				ST.Delete(b)
				Select("actual")
			end })
		end }
	end
	m[#m + 1] = { text = CANCEL or "Cancel", notCheckable = true, func = function() end }
	EasyMenu(m, menuFrame, "cursor", 0, 0, "MENU")
	sheet:Show()
end

local function Create()
	win = CreateFrame("Frame", "ShaggyTalentsWindow", UIParent)
	win:SetWidth(14 + COL_W + 12 + 3 * TREE_W + 2 * GAP + 14)
	win:SetHeight(44 + HEAD_H + 11 * CELL + 6 + 8 + 22 + 14)
	win:SetPoint("CENTER", 0, 20)
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	win:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	win:EnableMouse(true)
	win:SetMovable(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", win.StartMoving)
	win:SetScript("OnDragStop", win.StopMovingOrSizing)
	win:Hide()
	tinsert(UISpecialFrames, "ShaggyTalentsWindow")
	-- a small screen: the whole window still fits
	local room = (UIParent:GetHeight() or 768) - 30
	if win:GetHeight() > room then win:SetScale(room / win:GetHeight()) end
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("ShaggyTalents")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	status = win:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	status.skinSize = 14
	status:SetPoint("TOPLEFT", 14 + COL_W + 12, -18)
	status:SetJustifyH("LEFT")

	-- the list
	list = CreateFrame("Frame", nil, win)
	list:SetWidth(LIST_W) list:SetHeight(LIST_ROWS * ROW_H + 6)
	list:SetPoint("TOPLEFT", 14, -44)
	list:SetBackdrop({ bgFile = [[Interface\ChatFrame\ChatFrameBackground]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	list:SetBackdropColor(0, 0, 0, 0.5)
	-- the picture behind the builds: the Lich King, from the game's own loading screen of Northrend, dimmed so that the
	-- names read
	list.art = list:CreateTexture(nil, "BACKGROUND")
	list.art:SetTexture([[Interface\Glues\LoadingScreens\LoadScreenNorthrend]])
	list.art:SetTexCoord(0, 0.3841, 0.0799, 0.9939)
	list.art:SetPoint("TOPLEFT", 3, -3)
	list.art:SetPoint("BOTTOMRIGHT", -3, 3)
	list.art:SetVertexColor(0.62, 0.62, 0.62)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(self, delta) offset = max(0, offset - delta) PaintList() end)
	for i = 1, LIST_ROWS do
		local r = CreateFrame("Button", nil, list)
		r:SetWidth(LIST_W - 6) r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 3, -3 - (i - 1) * ROW_H)
		r.sel = r:CreateTexture(nil, "BACKGROUND")
		r.sel:SetTexture(WHITE)
		r.sel:SetAllPoints()
		r.sel:SetVertexColor(1, 0.82, 0, 0.18)
		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetTexture(WHITE)
		hl:SetAllPoints()
		hl:SetVertexColor(1, 1, 1, 0.10)
		r.sum = r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		r.sum.skinSize = 11
		r.sum:SetPoint("RIGHT", -4, 0)
		r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		r.name.skinSize = 12
		r.name:SetPoint("LEFT", 4, 0)
		r.name:SetPoint("RIGHT", r.sum, "LEFT", -4, 0)
		r.name:SetJustifyH("LEFT")
		r.name:SetHeight(ROW_H - 4)
		r:SetScript("OnClick", function(self, mouse)
			local e = self.entry
			if not e then return end
			if e.kind == "build" then Select("build", e.build) else Select("actual", e.group) end
			if mouse == "RightButton" then RowMenu(e) end
		end)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		rows[i] = r
	end
	local new = Button(win, "New build", 110, function()
		Ask("SHAGGYTALENTS_NAME", "A name for the new build:", { text = "", fn = function(name)
			Select("build", ST.Save(name, ST.NewPlan()))
		end })
	end, "An empty build to plan in.")
	new:SetPoint("TOP", list, "BOTTOM", 0, -8)
	local from = Button(win, "From a link", 110, function()
		Ask("SHAGGYTALENTS_LINK", "Paste a talent link or a build's text for your class:", { text = "", fn = function(text)
			local p, why = ST.Decode(text)
			if not p then ST.Print(why) return end
			Select("build", ST.Save("From a link", p))
		end })
	end, "Makes a build from a talent site's link (the kind that ends in digits and dashes), or from the text \"Share\" gives.")
	from:SetPoint("TOP", new, "BOTTOM", 0, -4)

	-- the buttons under the trees (which of them show depends on what is looked at)
	bar.apply = Button(win, "Apply", 76, function()
		if ST.Applying() then ST.Stop() return end
		local queue, missing, extra = ST.Queue(plan)
		if extra or #queue == 0 then ST.Apply(plan) return end
		local p = plan
		Ask("SHAGGYTALENTS_SURE", ("Spend %d talent %s as \"%s\" has them?%s\n\nOnly a trainer can undo this."):format(#queue, #queue == 1 and "point" or "points",
			view.build.name, missing > #queue and ("\n(The build needs %d more: those wait for more levels.)"):format(missing - #queue) or ""),
			{ fn = function() ST.Apply(p) Update() end })
	end, "Spends your free talent points the way this build has them. With fewer free points than the build needs, it spends what you have.")
	bar.copy = Button(win, "Copy", 66, function()
		Select("build", ST.Save(view.build.name .. " copy", plan))
	end, "A second build like this one, to change.")
	bar.share = Button(win, "Share", 70, function()
		Ask("SHAGGYTALENTS_LINK", "Ctrl+C copies it. It opens on the talent site, and \"From a link\" reads it:", { text = ST.Link(Shown()) })
	end, "This build as a link.")
	bar.clear = Button(win, "Clear", 66, function()
		local b = view.build
		Ask("SHAGGYTALENTS_SURE", ("Take every point out of \"%s\"?"):format(b.name), { fn = function()
			if view.build == b then plan = ST.NewPlan() Keep() Update() end
		end })
	end)
	bar.learn = Button(win, "Save", 70, function()
		local more = Pending()
		if more < 1 or ST.Applying() then return end
		local p = plan
		Ask("SHAGGYTALENTS_SURE", (more == 1 and "Learn this talent point?" or ("Learn these %d talent points?"):format(more)) .. " Only a trainer can take them back.",
			{ fn = function() if plan == p and Pending() > 0 then ST.Apply(p) Update() end end })
	end, "Learns the points you have put in. Until then nothing is spent.")
	bar.undo = Button(win, "Undo", 66, function() if view.kind == "actual" then plan = nil Update() end end,
		"Takes back every point you have put in and not saved.")
	bar.save = Button(win, "Save as a build", 130, function()
		local p = Shown()
		Ask("SHAGGYTALENTS_NAME", "A name for the build:", { text = "", fn = function(name) Select("build", ST.Save(name, p)) end })
	end, "These talents as a build of your own, to keep or change.")

	-- the two specs, under the list: one click makes that spec the one in use (and shows it)
	-- (the buttons start at the list's left edge: that leaves room for "(Active)" beside them)
	local midX = 14 + LIST_W / 2
	specs.head = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	specs.head.skinSize = 14
	specs.head:SetPoint("BOTTOM", win, "BOTTOMLEFT", midX, 216)
	specs.head:SetText("Activate a spec")
	specs.rule = win:CreateTexture(nil, "ARTWORK")
	specs.rule:SetTexture(WHITE)
	specs.rule:SetVertexColor(1, 0.82, 0, 0.8)
	specs.rule:SetHeight(1)
	specs.rule:SetPoint("TOPLEFT", specs.head, "BOTTOMLEFT", 0, -2)
	specs.rule:SetPoint("TOPRIGHT", specs.head, "BOTTOMRIGHT", 0, -2)
	for g = 1, 2 do
		local b = Button(win, g == 1 and "Main Spec" or "Off Spec", 130, function()
			local active = GetActiveTalentGroup and GetActiveTalentGroup() or 1
			if g == active or not SetActiveTalentGroup then Select("actual", g) return end
			if InCombatLockdown and InCombatLockdown() then Say("Not in a fight.") return end
			SetActiveTalentGroup(g)
			Select("actual", g)
		end, "Makes this spec the one in use (the game takes a few seconds to do it; not in a fight). To rename it, right-click its line in the list.")
		-- (room above each for "(Active)")
		b:SetPoint("BOTTOM", win, "BOTTOMLEFT", midX, 172 - (g - 1) * 40)
		b.active = win:CreateFontString(nil, "ARTWORK", "GameFontGreenSmall")
		b.active.skinSize = 10
		b.active:SetPoint("BOTTOM", b, "TOP", 0, 1)
		b.active:SetText("(Active)")
		b.active:SetTextColor(0.3, 1, 0.3)
		b.active:Hide()
		specs[g] = b
	end

	win:SetScript("OnShow", function()
		-- back to your talents when the build shown is gone; otherwise as it was left
		Update()
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
end

function ST.ToggleWindow(open)
	if not win then Create() end
	if open == nil then open = not win:IsShown() end
	if open then
		win:Show()
		Update()
	else
		win:Hide()
	end
end
