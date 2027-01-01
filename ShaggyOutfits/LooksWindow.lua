--[[
	ShaggyOutfits: Looks. Every thing you can wear that shows, by where it is worn and what it is made of; things
	that look the same are one look. (LooksData.lua, made from the server's own item list.)
	  the top       the kind of thing; a search by name; "Show Only Collected"; and a row of colours, to find
	                looks of one colour
	  the corner    pull it for more looks across and down
	  the grid      your character in each look of the kind chosen. Click one: it goes into the look you are
	                putting together (at the left). Ctrl-click: the game's dressing room. Shift-click: into chat.
	  at the left   the look so far, on your character, and under it a list of its things, to scroll: click one to take
	                it out of the look. "Save" keeps what the model has on (your own gear too, when "My gear" is on)
	                under a name. "Load" fills the grid with the looks you have saved, each on your
	                character: click one to have it back.
	  "Suggest"     whole looks that go together, on your character: see Ideas.lua. "Any style" keeps the grid to one style.
	                "Suggest weapons": the look at the left, or one right-clicked, with weapons that go with it.
	With ShaggyTooltips, a look you have not collected yet is marked "new", and the list can be kept to the ones you have.
	The game knows a thing only once the server has told it: things you have never met are asked for as you go,
	and fill in after a moment.
]]
local SO = ShaggyOutfits
local DATA = rawget(_G, "ShaggyOutfitsLooks") or {}
local COLS, ROWS, CELL_W, CELL_H = 4, 2, 128, 190
local PER = COLS * ROWS
local LEFT, TOP, FOOT = 250, 88, 44            -- where the grid starts, and what is under it
local MAX_COLS, MAX_ROWS = 9, 4
-- the colours a look can have (LooksData.lua: a letter before the look)
local COLORS = { { "k", "Black", 0.12, 0.12, 0.12 }, { "w", "White", 0.95, 0.95, 0.95 }, { "s", "Grey", 0.6, 0.62, 0.66 }, { "r", "Red", 0.8, 0.12, 0.1 },
	{ "o", "Orange", 0.95, 0.5, 0.1 }, { "y", "Yellow", 0.95, 0.82, 0.2 }, { "g", "Green", 0.2, 0.7, 0.2 }, { "t", "Teal", 0.15, 0.7, 0.7 },
	{ "b", "Blue", 0.2, 0.4, 0.9 }, { "p", "Purple", 0.6, 0.3, 0.8 }, { "i", "Pink", 0.95, 0.5, 0.7 }, { "n", "Brown", 0.5, 0.33, 0.18 } }
local QUALITY = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "e6cc80" }

local win, cells, preview, parsed = nil, {}, nil, {}
local ideas, basis, tries = false, nil, 0               -- the grid shows ideas ("Suggest"); the look they were asked for with
local arms = nil                                        -- weapons for one look: { base = its things, name = what it is saved as, back = where "Back" goes }
local style = nil                                       -- the style looked for (a letter: Ideas.lua)
local saved = false                                     -- the grid shows your saved looks ("Load")
local cat, page, list, look, text, bare = 1, 1, {}, {}, "", true
local showHave, colour = false, nil     -- "Show Only Collected", the colour looked for
local quality = nil                                     -- the qualities looked for: { [3] = true, ... } (nil: any)
local QUALITY_NAME = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary", [7] = "Heirloom" }
local asker, waiting

local function Has(id)
	local theirs = rawget(_G, "ShaggyTooltips")
	if theirs and theirs.HasLook then return theirs.HasLook(id) end
	return nil
end
-- how many looks you have collected: while it stays the same, so do the ideas for what you have
local function HasCount()
	local theirs = rawget(_G, "ShaggyTooltips")
	return theirs and theirs.LookCount and theirs.LookCount() or nil
end

-- the looks of a kind: read from its line of LooksData.lua the first time it is opened
local function Parse(index)
	if not parsed[index] then
		local out = {}
		for one in (DATA[index] and DATA[index][4] or ""):gmatch("[^;]+") do
			-- "4kr:50661,51255" (quality, colours, the things); older lists have no quality: "kr50661,51255"
			-- "4kr~12.3:50661,51255": of design 12, the third colouring of it
			local q, c, design, shade, rest = one:match("^(%d)(%a*)~?(%d*)%.?(%d*):(.*)$")
			if not q then c, rest = one:match("^(%a*)(.*)$") end
			local items = { colour = c, quality = tonumber(q), design = tonumber(design), shade = tonumber(shade) }
			for id in rest:gmatch("%d+") do items[#items + 1] = tonumber(id) end
			if items[1] then out[#out + 1] = items items.at = #out end
		end
		-- the rarest first; those equally rare stay in the order of the file (the highest item level first)
		table.sort(out, function(a, b)
			local x, y = a.quality or 0, b.quality or 0
			if x ~= y then return x > y end
			return a.at < b.at
		end)
		parsed[index] = out
	end
	return parsed[index]
end

-- for Ideas.lua: the looks of one kind for one place; and the look a thing has
function SO.LooksOf(group, part, name)
	for i, d in ipairs(DATA) do if d[1] == group and (d[3] == part or d[2] == name) then return Parse(i) end end
	return {}
end
function SO.LookByItem(id, part)
	for i, d in ipairs(DATA) do
		if d[3] == part then
			for _, items in ipairs(Parse(i)) do
				for _, other in ipairs(items) do
					if other == id then
						return { id = id, a = items.colour:sub(1, 1), b = items.colour:sub(2, 2), design = items.design, shade = items.shade }
					end
				end
			end
		end
	end
end

-- the server is asked about a thing the game does not know yet
local function Ask(id)
	if not asker then
		asker = CreateFrame("GameTooltip", "ShaggyOutfitsAsk", nil, "GameTooltipTemplate")
		asker:SetOwner(WorldFrame, "ANCHOR_NONE")
	end
	if not asker:IsOwned(WorldFrame) then asker:SetOwner(WorldFrame, "ANCHOR_NONE") end
	pcall(asker.SetHyperlink, asker, "item:" .. id)
end

local function Filter()
	saved, tries = false, 0          -- (whatever is looked for, it is among all the looks again)
	if ideas then
		list = (arms and SO.WeaponIdeas or SO.Ideas)({ look = arms and arms.base or basis, colour = colour, style = style, quality = quality, has = Has, stamp = HasCount(),
			only = showHave and "have" or nil }) or {}
		return
	end
	local all = Parse(cat)
	local want = text:lower()
	-- (weapons, shirts and tabards have no style)
	local styled = style and (DATA[cat][1] ~= "Weapons" and DATA[cat][3] ~= "SHIRT" and DATA[cat][3] ~= "TABARD")
	-- (both ticks, or neither: everything)
	local only = showHave and "have" or nil
	-- (the ruleset's transmogrifier takes nothing grey or white: a look that only such things have is left out)
	local rules = SO.Pricing()
	if want == "" and not only and not colour and not quality and not rules and not styled then list = all return end
	list = {}
	for _, items in ipairs(all) do
		-- (a look has one colour or two)
		local ok = (not colour) or (items.colour ~= nil and items.colour:find(colour, 1, true) ~= nil)
		if ok and styled then
			local d = SO.Design(items.design)
			ok = d ~= nil and d.style == style
		end
		if ok and (quality or rules) then
			-- (the list says each look's quality, that of its best thing; an older list does not, and then the game is asked)
			local q = items.quality or select(3, GetItemInfo(items[1]))
			if quality then ok = q ~= nil and quality[q] == true end
			if rules and q and q < 2 then ok = false end
		end
		if ok and only then
			-- (a look is collected when any of the things that have it is)
			local have = false
			for _, id in ipairs(items) do if Has(id) then have = true break end end
			ok = (only == "have") == have
		end
		if ok and want ~= "" then
			ok = false
			for _, id in ipairs(items) do
				local name = GetItemInfo(id)
				if name and name:lower():find(want, 1, true) then ok = true break end
			end
		end
		if ok then list[#list + 1] = items end
	end
end

-- ------------------------------------------------------------------------------------------------
-- turning and sizing the models with the mouse: hold the left button and pull left or right to turn, up or down for
-- bigger or smaller; with the right button the model is moved about; a right-click puts it back.
-- The models of the grid all follow the one that is pulled, so the looks are seen from the same side.
-- ------------------------------------------------------------------------------------------------
local gridPose, lookPose = { turn = 0, zoom = 0, x = 0, y = 0 }, { turn = 0, zoom = 0, x = 0, y = 0 }
local ZOOM_MIN, ZOOM_MAX, STILL = -2, 2, 4     -- (STILL: a pull shorter than this is a click)

local function Pose(model, pose)
	model:SetFacing(pose.turn)
	model:SetPosition(pose.zoom, pose.x, pose.y)     -- (toward you, to the side, up)
end

local function PoseAll(pose)
	if pose == lookPose then Pose(preview, pose) return end
	for _, cell in ipairs(cells) do if cell:IsShown() then Pose(cell.model, pose) end end
end

local function Mouse()
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	return x / s, y / s
end

local pull = CreateFrame("Frame")
pull:Hide()
pull:SetScript("OnUpdate", function(self)
	if not IsMouseButtonDown(self.button) then self:Hide() return end
	local x, y = Mouse()
	if not self.way then
		local dx, dy = math.abs(x - self.x), math.abs(y - self.y)
		if dx < STILL and dy < STILL then return end
		self.way = self.button == "RightButton" and "move" or "turn"
		self.from.pulled = true
		self.x, self.y = x, y
		GameTooltip:Hide()
		return
	end
	local dx, dy, pose = x - self.x, y - self.y, self.pose
	if dx == 0 and dy == 0 then return end
	self.x, self.y = x, y
	if self.way == "turn" then
		-- (turned and sized in one pull)
		pose.turn = (pose.turn + dx * 0.012) % (2 * math.pi)
		pose.zoom = math.max(ZOOM_MIN, math.min(ZOOM_MAX, pose.zoom + dy * 0.012))
	else
		pose.x = math.max(-1.5, math.min(1.5, pose.x + dx * 0.006))
		pose.y = math.max(-1.5, math.min(1.5, pose.y + dy * 0.006))
	end
	PoseAll(pose)
end)

local function Pullable(frame, pose)
	frame:SetScript("OnMouseDown", function(self, button)
		self.pulled = nil
		if button ~= "LeftButton" and button ~= "RightButton" then return end
		pull.button, pull.from, pull.pose, pull.way = button, self, pose, nil
		pull.x, pull.y = Mouse()
		pull:Show()
	end)
	frame:SetScript("OnMouseUp", function(self, button)
		if pull.from == self and pull.button == button then pull:Hide() end
		if button == "RightButton" and not self.pulled then
			if self.look then self.onMenu(self.look) return end      -- (a saved look or an idea: its menu instead)
			pose.turn, pose.zoom, pose.x, pose.y = 0, 0, 0, 0
			PoseAll(pose)
		end
	end)
end

local function Dress(model, items, strip)
	model:SetPosition(0, 0, 0)
	model:SetUnit("player")
	if strip or bare then model:Undress() end
	for _, part in ipairs(SO.PARTS) do
		if items[part] then model:TryOn("item:" .. items[part]) end
	end
end

-- the list under the model: as tall as the window leaves it, with a bar when there is more than fits
local PARTS_TOP, PARTS_FOOT, PARTS_W = 348, 42, 212
local function FitParts()
	local f = win and win.parts
	if not f then return end
	local room = win:GetHeight() - PARTS_TOP - PARTS_FOOT
	if room < 24 then f:Hide() f.bar:Hide() return end          -- (a window pulled so small that the model takes it all)
	f:Show()
	f:SetHeight(room) f.bar:SetHeight(room)
	local over = math.max(0, math.ceil(f.tall - room))
	local at = math.max(0, math.min(f.at, over))
	f.at = at
	f.bar.busy = true
	f.bar:SetMinMaxValues(0, over)
	f.bar:SetValue(at)
	f.bar.busy = nil
	f:SetVerticalScroll(at)
	f.bar.thumb:SetHeight(math.max(20, room * room / math.max(room, f.tall)))
	if over > 0 then f.bar:Show() else f.bar:Hide() end
end

-- things: { { part, words }, ... }; foot: what is said under them
local function FillParts(things, foot)
	local f = win.parts
	local y = 0
	for k, row in ipairs(f.rows) do
		local t = things[k]
		row.part = t and t[1]
		if t then
			row.text:SetText(t[2])
			local h = math.max(16, (row.text:GetStringHeight() or 14) + 4)
			row:SetHeight(h)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", 0, -y)
			row:Show()
			y = y + h
		else
			row:Hide()
		end
	end
	f.foot:SetText(foot)
	f.foot:ClearAllPoints()
	f.foot:SetPoint("TOPLEFT", 2, -y - 2)
	f.tall = y + (foot ~= "" and (f.foot:GetStringHeight() or 14) + 6 or 0)
	f.child:SetHeight(math.max(1, f.tall))
	FitParts()
end

local PaintLook
local function MakeParts()
	local f = CreateFrame("ScrollFrame", nil, win)
	f:SetPoint("TOPLEFT", 12, -PARTS_TOP)
	f:SetWidth(PARTS_W) f:SetHeight(60)
	f.at, f.tall, f.rows = 0, 0, {}
	f.child = CreateFrame("Frame", nil, f)
	f.child:SetWidth(PARTS_W) f.child:SetHeight(60)
	f:SetScrollChild(f.child)
	for k = 1, #SO.PARTS do
		local row = CreateFrame("Button", nil, f.child)
		row:SetWidth(PARTS_W) row:SetHeight(16)
		row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		row.text.skinSize = 14
		row.text:SetPoint("TOPLEFT", 2, -2)
		row.text:SetWidth(PARTS_W - 4)
		row.text:SetJustifyH("LEFT")
		local hi = row:CreateTexture(nil, "HIGHLIGHT")
		hi:SetAllPoints()
		hi:SetTexture(1, 0.25, 0.15, 0.18)
		row:SetScript("OnClick", function(self)
			if not self.part then return end
			look[self.part] = nil
			GameTooltip:Hide()
			PaintLook()
		end)
		row:SetScript("OnEnter", function(self)
			local id = self.part and look[self.part]
			if not id then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetHyperlink("item:" .. id)
			GameTooltip:AddLine("Click: out of the look.", 1, 0.5, 0.4)
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		row:Hide()
		f.rows[k] = row
	end
	f.foot = f.child:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	f.foot.skinSize = 14
	f.foot:SetWidth(PARTS_W - 4)
	f.foot:SetJustifyH("LEFT")
	local bar = CreateFrame("Slider", nil, win)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(10) bar:SetHeight(60)
	bar:SetPoint("TOPLEFT", f, "TOPRIGHT", 3, 0)
	local groove = bar:CreateTexture(nil, "BACKGROUND")
	groove:SetAllPoints()
	groove:SetTexture(0, 0, 0, 0.5)
	bar.thumb = bar:CreateTexture(nil, "ARTWORK")
	bar.thumb:SetTexture(0.62, 0.47, 0.2, 0.9)
	bar.thumb:SetWidth(10) bar.thumb:SetHeight(30)
	bar:SetThumbTexture(bar.thumb)
	bar:SetMinMaxValues(0, 0)
	bar:SetValueStep(1)
	bar:SetValue(0)
	bar:SetScript("OnValueChanged", function(self, v)
		if self.busy then return end
		f.at = v
		f:SetVerticalScroll(v)
	end)
	bar:Hide()
	f.bar = bar
	-- (the wheel over the list moves the list, not the pages of the grid)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, d)
		local _, over = bar:GetMinMaxValues()
		local to = math.max(0, math.min(over or 0, f.at - d * 30))
		if to ~= f.at then f.at = to FitParts() end
	end)
	win.parts = f
end

PaintLook = function()
	Dress(preview, look)
	Pose(preview, lookPose)
	local things, foot = {}, {}
	for _, part in ipairs(SO.PARTS) do
		local id = look[part]
		if id then
			local name, _, quality = GetItemInfo(id)
			local cost = SO.PartCost(part, id)
			local words = ("|cff999999%s|r  |cff%s%s|r"):format(SO.PART_NAME[part], QUALITY[quality or 1] or "ffffff", name or ("item " .. id))
			-- (its cost on a line of its own, so that a long name and the coins never share one)
			if SO.Pricing() and cost ~= 0 then words = words .. "\n      " .. (cost and SO.CoinWords(cost) or "|cffff4030nothing worn|r") end
			things[#things + 1] = { part, words }
		end
	end
	-- the whole look's cost: under the window's title, above the model
	if SO.Pricing() then
		local total = SO.LookCost(look)      -- (a piece with nothing worn under it says so in the list)
		win.cost:SetText("|cffffd100Transmog Cost:|r  " .. SO.Coins(total))
		if #things > 0 then
			foot[#foot + 1] = ("|cff999999Kept as a set (x%d)|r"):format(SO.Ruleset().cost.set)
			foot[#foot + 1] = "      " .. SO.CoinWords(total * SO.Ruleset().cost.set)
			foot[#foot + 1] = "|cff999999Once you've saved a set, applying it is free every time.|r"
		end
	else
		win.cost:SetText("")
	end
	FillParts(things, #things == 0 and "|cff999999Click a look in the grid to put it in.|r" or table.concat(foot, "\n"))
end

-- the names under the saved looks: green for the one at the left
local function SavedNames()
	for _, cell in ipairs(cells) do
		if cell.look and cell:IsShown() then
			cell.name:SetText((win.editing == cell.look.name and "|cff40ff40" or "|cffffd100") .. cell.look.name .. "|r")
		end
	end
end

local function PaintSaved(cell, set)
	cell.look = set
	if not set then cell:Hide() return end
	cell:Show()
	local n = 0
	for _, id in pairs(set.items) do
		n = n + 1
		if not GetItemInfo(id) then waiting = true Ask(id) end
	end
	Dress(cell.model, set.items, true)
	Pose(cell.model, gridPose)
	cell.more:SetText(n .. (n == 1 and " piece" or " pieces"))
	-- (an idea: its name, and how much of it is still to be found)
	local new = 0
	if ideas then
		for _, id in pairs(set.arms or set.items) do if Has(id) == false then new = new + 1 end end
		if set.arms then
			-- (weapons: what they are called)
			local words = {}
			for k, id in ipairs(set.arms) do
				local name, _, q = GetItemInfo(id)
				words[k] = ("|cff%s%s|r"):format(QUALITY[q or 1] or "ffffff", name or "...")
			end
			cell.name:SetText(table.concat(words, "\n"))
			cell.more:SetText("")
		else
			cell.name:SetText("|cffffd100" .. set.name .. "|r")
		end
	end
	cell.new:SetText(new > 0 and ("|cffffd100" .. new .. " new|r") or "")
end

local function Paint()
	if not win or not win:IsShown() then return end
	local d = DATA[cat]
	win.load:SetText((saved or ideas) and "Back" or "Load")
	-- (a suggestion is not of one kind: no button for it)
	win.kind:Show(not ideas)
	win.kind:SetText(saved and "Saved looks" or d and (d[1] == "Other" or d[1] == "Weapons") and d[2] or (d and (d[1] .. ": " .. d[2])) or "?")
	local pages = math.max(1, math.ceil(#list / PER))
	page = math.max(1, math.min(page, pages))
	win.pageText:SetText((ideas and "%d / %d   (%d ideas)" or "%d / %d   (%d looks)"):format(page, pages, #list))
	if page > 1 then win.prev:Enable() else win.prev:Disable() end
	if page < pages then win.nxt:Enable() else win.nxt:Disable() end
	waiting = false
	for k, cell in ipairs(cells) do
		local items = k <= PER and list[(page - 1) * PER + k] or nil
		cell.name:SetHeight(arms and 40 or 26)      -- (two weapons, and either name may take two lines)
		cell.items, cell.look = (not saved and not ideas) and items or nil, nil
		if saved or ideas then
			PaintSaved(cell, items)
		elseif items then
			local id = items[1]
			local name, link, quality = GetItemInfo(id)
			cell:Show()
			cell.model:SetPosition(0, 0, 0)
			cell.model:SetUnit("player")
			Pose(cell.model, gridPose)
			if bare then cell.model:Undress() end
			if name then
				cell.model:TryOn("item:" .. id)
				cell.name:SetText(("|cff%s%s|r"):format(QUALITY[quality or 1] or "ffffff", name))
				cell.known = true
			else
				cell.name:SetText("|cff999999...|r")
				cell.known = false
				waiting = true
				Ask(id)
			end
			cell.more:SetText(#items > 1 and ("x" .. #items) or "")
			local has = Has(id)
			if has == false then
				for _, other in ipairs(items) do if Has(other) then has = true break end end
			end
			cell.new:SetText(has == false and "|cffffd100new|r" or "")
		else
			cell:Hide()
		end
	end
	if saved then SavedNames() end
	PaintLook()
end

-- ------------------------------------------------------------------------------------------------
-- saving and loading
-- ------------------------------------------------------------------------------------------------
local function TwoHands(id) return id and select(9, GetItemInfo(id)) == "INVTYPE_2HWEAPON" end

-- what the model at the left has on: the look, and under it your own gear when "My gear" is on
local function OnModel()
	local out = {}
	if not bare then
		out = SO.WornLook()
		-- (a two-handed weapon put in the look: your shield is not held beside it)
		if look.MAINHAND and not look.OFFHAND and TwoHands(look.MAINHAND) and not TwoHands(out.MAINHAND) then out.OFFHAND = nil end
	end
	for part, id in pairs(look) do out[part] = id end
	return out
end

-- a saved look, back at the left just as it was saved (so without your own gear under it)
local function Load(set)
	look = {}
	for part, id in pairs(set.items) do look[part] = id end
	win.editing = (not ideas) and set.name or arms and arms.name or nil          -- (an idea has no name of its own yet: "Save" asks for one)
	-- (... and offers the idea's own: it is written into the box, to keep or to change)
	if ideas and not arms then win.suggested = set.name elseif not ideas then win.suggested = nil end
	bare = true
	PaintLook()
	if saved then SavedNames() end
end

-- the grid with your saved looks, or back to all looks
local function ShowSaved(on)
	if on and #SO.Looks() == 0 then
		SO.Print("you have no saved looks yet. \"Save\" keeps what the model at the left has on.")
		on = false
	end
	page, ideas, arms, tries = 1, false, nil, 0
	if on then saved, list = true, SO.Looks() else Filter() end
	Paint()
end

-- whole looks that go together. The look they go with is the one that was there when they were first asked for (one of
-- the ideas, clicked, is only looked at): asked for again, they stay as they are
local function Suggest()
	local before = arms and arms.back
	arms = nil
	if before and before.ideas then page = before.page end
	if not ideas or (before and not before.ideas) then
		basis, page = nil, 1
		for part, id in pairs(look) do basis = basis or {} basis[part] = id end
	end
	ideas = true
	Filter()
	if #list == 0 then
		SO.Print("nothing goes together with what is asked for: try another colour or style, or \"Show Only Collected\" without its tick.")
	end
	Paint()
end

-- one look with weapons that go with it, a different one in each picture. set: a look of the grid (nil: the one at the left)
local function SuggestArms(set)
	if not (arms and not set) then
		local base = {}
		local from = set and set.items or OnModel()
		if not next(from) then from = SO.WornLook() end
		for part, id in pairs(from) do base[part] = id end
		base.MAINHAND, base.OFFHAND, base.RANGED = nil, nil, nil
		-- (from the weapons of one look to those of another, "Back" still goes to where the first was)
		arms = { base = base, name = set and (saved and set.name or arms and arms.name) or not set and win.editing or nil, back = arms and arms.back or { ideas = ideas, saved = saved, list = list, page = page, basis = basis } }
		page = 1
	end
	ideas = true
	Filter()
	if #list == 0 then
		SO.Print("no weapons found for this look. They are of the kinds you hold now, so hold some; or try another colour, or \"Show Only Collected\" without its tick.")
	end
	Paint()
end

-- "Load", which is "Back" while there is something to go back from
local function LoadOrBack()
	if arms then
		local b = arms.back
		arms = nil
		ideas, saved, list, page, basis, tries = b.ideas, b.saved, b.list, b.page, b.basis, 0
		if saved then list = SO.Looks() end
		Paint()
	else
		ShowSaved(not saved and not ideas)
	end
end

local function PutBack()
	gridPose.turn, gridPose.zoom, gridPose.x, gridPose.y = 0, 0, 0, 0
	PoseAll(gridPose)
end

-- a right-click on an idea
local ideaMenu
local function IdeaMenu(set)
	ideaMenu = ideaMenu or CreateFrame("Frame", "ShaggyOutfitsIdeaMenu", UIParent, "UIDropDownMenuTemplate")
	local menu = {
		{ text = set.arms and "This look" or set.name, isTitle = true, notCheckable = true },
		{ text = "Put it at the left", notCheckable = true, func = function() Load(set) end },
	}
	if not set.arms then menu[#menu + 1] = { text = "Suggest weapons", notCheckable = true, func = function() SuggestArms(set) end } end
	menu[#menu + 1] = { text = "Reset the view", notCheckable = true, func = PutBack }
	menu[#menu + 1] = { text = CANCEL or "Cancel", notCheckable = true }
	EasyMenu(menu, ideaMenu, "cursor", 0, 0, "MENU")
end

local function Keep(name, items)
	local ok, why = SO.SaveLook(name, items)
	if not ok then SO.Print(why) return end
	-- (from here on the look at the left is the one that was saved, piece by piece)
	look, bare, win.editing, win.suggested = items, true, why, nil
	SO.Print(("the look \"%s\" has been saved. \"Load\" in the Looks window brings it back."):format(why))
	SO.Refresh()
end

local function Save()
	local items = OnModel()
	if not next(items) then
		SO.Print("the model has nothing on: click looks in the grid, or \"My gear\" for what you are wearing.")
		return
	end
	-- (said where it is seen: in the box that asks for the name)
	local ask = "A name for this look:"
	if not bare and not SO.Char().overRead then
		ask = "Your transmogs are not known yet, so this saves the gear under them.\nTo save the transmogs: cancel, open the transmogrifier's menu once, then save.\n\n" .. ask
	end
	SO.AskName(ask, win.editing or (win.suggested or ""):sub(1, SO.LOOK_NAME_MAX), function(name)
		local there = SO.FindLook((name or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, SO.LOOK_NAME_MAX))
		if there and there.name ~= win.editing then
			SO.AskSure(("There is a look called \"%s\" already. Replace it?"):format(there.name), function() Keep(name, items) end)
		else
			Keep(name, items)
		end
	end, SO.LOOK_NAME_MAX)
end

-- a right-click on a saved look
local savedMenu
local function SavedMenu(set)
	savedMenu = savedMenu or CreateFrame("Frame", "ShaggyOutfitsSavedMenu", UIParent, "UIDropDownMenuTemplate")
	EasyMenu({
		{ text = set.name, isTitle = true, notCheckable = true },
		{ text = "Load", notCheckable = true, func = function() Load(set) end },
		{ text = "Dressing room", notCheckable = true, func = function() SO.TryLook(set.name) end },
		{ text = "Suggest weapons", notCheckable = true, func = function() SuggestArms(set) end },
		{ text = "Reset the view", notCheckable = true, func = PutBack },
		{ text = "Rename", notCheckable = true, func = function()
			SO.AskName("Another name for \"" .. set.name .. "\":", set.name, function(name)
				local ok, why = SO.RenameLook(set.name, name)
				if not ok then SO.Print(why) end
				SO.Refresh()
			end, SO.LOOK_NAME_MAX)
		end },
		{ text = "Delete", notCheckable = true, func = function() SO.AskDeleteLook(set.name) end },
		{ text = CANCEL or "Cancel", notCheckable = true },
	}, savedMenu, "cursor", 0, 0, "MENU")
end
function SO.LookRenamed(was, new) if win and win.editing == was then win.editing = new end end

-- a page on or back. At the first and the last one nothing happens (painting it again would make all the models blink)
local function Turn(by)
	local to = math.max(1, math.min(math.max(1, math.ceil(#list / PER)), page + by))
	if to == page then return end
	page, tries = to, 0
	Paint()
end
-- (something was saved, renamed or deleted, or your gear changed)
SO.LooksRefresh = function()
	if not win then return end
	if win.editing and not SO.FindLook(win.editing) then win.editing = nil end
	if not win:IsShown() then return end
	if not saved then PaintLook() return end
	if #SO.Looks() == 0 then page = 1 Filter() else list = SO.Looks() end
	Paint()
end

local function SetKind(index)
	cat, page, ideas, arms = index, 1, false, nil
	Filter()
	Paint()
end

local kindMenu
local function KindMenu()
	kindMenu = kindMenu or CreateFrame("Frame", "ShaggyOutfitsKindMenu", UIParent, "UIDropDownMenuTemplate")
	local groups, order = {}, {}
	for i, d in ipairs(DATA) do
		if not groups[d[1]] then groups[d[1]] = {} order[#order + 1] = d[1] end
		tinsert(groups[d[1]], { text = d[2], notCheckable = true, func = function() SetKind(i) CloseDropDownMenus() end })
	end
	local menu = {}
	for _, g in ipairs(order) do menu[#menu + 1] = { text = g, notCheckable = true, hasArrow = true, menuList = groups[g] } end
	menu[#menu + 1] = { text = CANCEL or "Cancel", notCheckable = true }
	EasyMenu(menu, kindMenu, "cursor", 0, 0, "MENU")
end

local function Cell(k)
	if cells[k] then return cells[k] end
	local cell = CreateFrame("Button", nil, win)
	cell:SetWidth(CELL_W) cell:SetHeight(CELL_H)
	local bg = cell:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(0, 0, 0, 0.5)
	cell.model = CreateFrame("DressUpModel", nil, cell)
	cell.model:SetPoint("TOPLEFT", 2, -2)
	cell.model:SetPoint("BOTTOMRIGHT", -2, 30)
	cell.name = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	cell.name.skinSize = 11
	cell.name:SetPoint("BOTTOMLEFT", 3, 3)
	cell.name:SetPoint("BOTTOMRIGHT", -3, 3)
	cell.name:SetHeight(26)
	cell.more = cell:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	cell.more:SetPoint("TOPRIGHT", -4, -4)
	cell.new = cell:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	cell.new:SetPoint("TOPLEFT", 4, -4)
	local hi = cell:CreateTexture(nil, "HIGHLIGHT")
	hi:SetAllPoints()
	hi:SetTexture(1, 1, 1, 0.08)
	cell.onMenu = function(set) if ideas then IdeaMenu(set) else SavedMenu(set) end end
	cell:SetScript("OnEnter", function(self)
		if self.look then SO.LookTip(self, ideas and "Click: to the left, to look at it, change it or save it.  Right-click: suggest weapons, reset the view." or "Click: load it.  Right-click: suggest weapons, rename, delete.") return end
		if not self.items then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetHyperlink("item:" .. self.items[1])
		if #self.items > 1 then GameTooltip:AddLine(("%d things have this look."):format(#self.items), 0.6, 0.6, 0.6) end
		GameTooltip:AddLine("Click: into the look.  Ctrl-click: dressing room.  Shift-click: chat.", 0.6, 0.6, 0.6, true)
		GameTooltip:AddLine("Pull left or right: turn.  Up or down: size.  Right button: move; right-click: put back.", 0.6, 0.6, 0.6, true)
		GameTooltip:Show()
	end)
	cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Pullable(cell, gridPose)
	cell:SetScript("OnClick", function(self)
		if self.pulled then return end     -- (the end of a pull is no click)
		if self.look then Load(self.look) return end
		if not self.items then return end
		local id = self.items[1]
		local _, link = GetItemInfo(id)
		if IsControlKeyDown() then
			if link and DressUpItemLink then DressUpItemLink(link) end
		elseif IsShiftKeyDown() then
			if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
		else
			local part = DATA[cat] and DATA[cat][3]
			if part then
				-- (the same thing clicked again comes out)
				if look[part] == id then look[part] = nil else look[part] = id end
				PaintLook()
			end
		end
	end)
	cells[k] = cell
	return cell
end

-- as many looks across and down as the window has room for, each made a little wider and taller so that together
-- they fill the window exactly (whatever size it is pulled to). Returns true when the number across or down changed.
local function Layout()
	local w, h = win:GetWidth(), win:GetHeight()
	local wide, tall = w - LEFT - 12, h - TOP - FOOT
	local cols = math.max(2, math.min(MAX_COLS, math.floor((wide + 4) / (CELL_W + 4))))
	local rows = math.max(1, math.min(MAX_ROWS, math.floor((tall + 4) / (CELL_H + 4))))
	local changed = cols ~= COLS or rows ~= ROWS
	COLS, ROWS = cols, rows
	PER = COLS * ROWS
	local cw, ch = (wide + 4) / cols, (tall + 4) / rows
	for k = 1, PER do
		local cell = Cell(k)
		cell:SetWidth(cw - 4) cell:SetHeight(ch - 4)
		cell:ClearAllPoints()
		cell:SetPoint("TOPLEFT", LEFT + ((k - 1) % COLS) * cw, -TOP - math.floor((k - 1) / COLS) * ch)
	end
	-- the pages: in the middle of the foot, or as far right of "My gear" as they must be in a narrow window
	win.pageText:ClearAllPoints()
	win.pageText:SetPoint("BOTTOM", win, "BOTTOM", math.max(0, 792 - w / 2), 16)      -- (clear of the six buttons)
	local db = SO.DB()
	db.looksW, db.looksH = math.floor(w + 0.5), math.floor(h + 0.5)
	FitParts()
	return changed
end

local function Button(parent, label, w, click, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(22)
	b:SetText(label)
	b:SetScript("OnClick", click)
	if tip then
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(label)
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

-- ------------------------------------------------------------------------------------------------
-- Where the transmogrifier of the ruleset stands: a mark on the world map, always there
-- ------------------------------------------------------------------------------------------------
local pin, comeBack

-- the place for your side (nil: not known)
local function Vendor()
	local rules = SO.Ruleset()
	return rules.vendor and rules.vendor[UnitFactionGroup("player") or ""], rules
end

local function PlacePin()
	if not pin then return end
	local target = Vendor()
	-- (only on the map it belongs to: turn to another and it goes, turn back and it is there again)
	if not target or GetMapInfo() ~= target.map or (GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0) > 0 then pin:Hide() return end
	local map = WorldMapDetailFrame
	pin:ClearAllPoints()
	pin:SetPoint("CENTER", map, "TOPLEFT", target.x / 100 * map:GetWidth(), -target.y / 100 * map:GetHeight())
	pin:Show()
end

local function Pin()
	if pin or not rawget(_G, "WorldMapButton") or not rawget(_G, "WorldMapDetailFrame") then return end
	pin = CreateFrame("Frame", nil, WorldMapButton)
	pin:SetWidth(19) pin:SetHeight(19)
	pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + 6)
	pin:EnableMouse(true)
	local edge = pin:CreateTexture(nil, "BORDER")
	edge:SetAllPoints()
	edge:SetTexture(1, 0.82, 0, 1)
	local icon = pin:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", 1, -1) icon:SetPoint("BOTTOMRIGHT", -1, 1)
	icon:SetTexture([[Interface\Icons\INV_Chest_Cloth_17]])
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	pin:SetScript("OnEnter", function(self)
		local target, rules = Vendor()
		if not target then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Transmogrifier (" .. rules.name .. ")")
		GameTooltip:AddLine(("%s, %.1f, %.1f"):format(target.city, target.x, target.y), 1, 1, 1)
		if target.near then GameTooltip:AddLine(target.near, 0.6, 0.6, 0.6, true) end
		GameTooltip:Show()
	end)
	pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
	pin:RegisterEvent("WORLD_MAP_UPDATE")
	pin:SetScript("OnEvent", PlacePin)
	-- the map is closed: the Looks window comes back, if it had stepped aside
	WorldMapFrame:HookScript("OnHide", function()
		if comeBack and win then
			comeBack = nil
			win:Show()
			PaintLook()
			Paint()
		end
	end)
	PlacePin()
end
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", Pin)

-- turns the world map to a place's map: by its number, and by looking through the zones if that is another map here
local function TurnTo(place)
	SetMapByID(place.id)
	if GetMapInfo() == place.map then return true end
	for continent = 1, select("#", GetMapContinents()) do
		for zone = 1, select("#", GetMapZones(continent)) do
			SetMapZoom(continent, zone)
			if GetMapInfo() == place.map then return true end
		end
	end
	return false
end

local function ShowVendor()
	local place, rules = Vendor()
	if not place then SO.Print(("where the %s transmogrifier of your side stands is not known yet."):format(rules.name)) return end
	if InCombatLockdown() then SO.Print("the map can be opened once you are out of combat.") return end
	Pin()
	if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
	if not TurnTo(place) then SO.Print(("the map of %s could not be opened."):format(place.city)) end
	PlacePin()
	-- (this window would lie over the map: it steps aside until the map is closed)
	if WorldMapFrame:IsShown() and win:IsShown() then win:Hide() comeBack = true end
end

local function Create()
	win = CreateFrame("Frame", "ShaggyOutfitsLooksWindow", UIParent)
	local db = SO.DB()
	-- (the smallest: as wide as the row at the foot needs, and as tall as leaves the list
	-- under the model some room)
	local minW, minH = 944, 456
	local maxW, maxH = LEFT + MAX_COLS * (CELL_W + 4) + 8 + 120, TOP + MAX_ROWS * (CELL_H + 4) + FOOT - 4 + 180
	win:SetWidth(math.max(minW, math.min(maxW, db.looksW or 947)))
	win:SetHeight(math.max(minH, math.min(maxH, db.looksH or 572)))
	win:SetResizable(true)
	win:SetMinResize(minW, minH)
	win:SetMaxResize(maxW, maxH)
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
	tinsert(UISpecialFrames, "ShaggyOutfitsLooksWindow")
	local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title.skinSize = 20
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("Looks")
	win.cost = win:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	win.cost.skinSize = 14
	win.cost:SetPoint("TOPLEFT", 16, -37)      -- (under the title: beside it, a long one went under the buttons)
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)

	-- at the left: the look so far
	preview = CreateFrame("DressUpModel", nil, win)
	preview:SetWidth(226) preview:SetHeight(290)
	preview:SetPoint("TOPLEFT", 12, -54)
	local pb = preview:CreateTexture(nil, "BACKGROUND")
	pb:SetAllPoints()
	pb:SetTexture(0, 0, 0, 0.5)
	preview:EnableMouse(true)
	preview:EnableMouseWheel(true)
	preview:SetScript("OnMouseWheel", function(self, delta) lookPose.turn = lookPose.turn + delta * 0.4 Pose(self, lookPose) end)
	Pullable(preview, lookPose)
	MakeParts()
	local save = Button(win, "Save", 58, Save, "Keeps what the model at the left has on, under a name.")
	save:SetPoint("BOTTOMLEFT", 12, 12)
	-- (a server's own rules: off unless asked for)
	local price = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
	price:SetWidth(22) price:SetHeight(22)
	price.label = price:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	price.label.skinSize = 13
	price.label:SetPoint("LEFT", price, "RIGHT", 2, 0)
	price.label:SetJustifyH("LEFT")
	price.label:SetText("Show " .. SO.Ruleset().name .. " Transmog Ruleset")
	price:SetChecked(SO.Pricing())
	price:SetScript("OnClick", function(self) SO.DB().tmogPrice = self:GetChecked() and true or false
		win.ShowRules()
		win.QualityRules()
		page = 1
		Filter()
		Paint()
	end)
	price:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(SO.Ruleset().name .. " transmog ruleset")
		GameTooltip:AddLine("What each piece of a look costs to put on at the transmogrifier on ChromieCraft: what a vendor gives for the thing you are wearing there, one gold at least. Grey and white things are left out of the list, as the transmogrifier does not take them. Also a button that shows where the transmogrifier stands. Other servers have rules of their own.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	price:SetScript("OnLeave", function() GameTooltip:Hide() end)
	local load = Button(win, "Load", 58, LoadOrBack, "Your saved looks, in the grid: click one to have it at the left again. Click this once more for all looks.")
	load:SetPoint("LEFT", save, "RIGHT", 4, 0)
	win.load = load
	local clear = Button(win, "Clear", 62, function()
		-- (everything goes: the look, and your own gear if "My gear" had put it on)
		look, basis = {}, nil
		win.editing, win.suggested = nil, nil
		bare = true
		if ideas then page = 1 Filter() end
		Paint()
	end, "Takes everything out of the look, and your own gear off the models.")
	clear:SetPoint("LEFT", load, "RIGHT", 4, 0)
	local own = Button(win, "My gear", 78, function() bare = not bare PaintLook() Paint() end, "With or without what you are wearing under the look. With it on, \"Save\" keeps your gear as well, with the looks it is transmogrified to. (Those are read each time you open the transmogrifier's menu.)")
	own:SetPoint("LEFT", clear, "RIGHT", 4, 0)
	local ask = Button(win, "Suggest", 78, Suggest, "Whole looks that go together, in the grid. What is in the look at the left stays, and the rest is made to go with it; a look that is nearly whole gives others like it. The colours, the style and \"Show Only Collected\" at the top are kept to. The sets made for your class come first, then the ones in the colours of your class and your people.")
	ask:SetPoint("LEFT", own, "RIGHT", 4, 0)
	local armed = Button(win, "Suggest weapons", 130, function() SuggestArms() end, "The look at the left with weapons that go with its colours, different ones in each picture. They are of the kinds you hold now: the look of a sword goes on a sword only. By name, from A to Z. For a look in the grid (a suggestion, or one you have saved): right-click it.")
	armed:SetPoint("LEFT", ask, "RIGHT", 4, 0)

	-- at the top: the kind, the search, the pages
	local kind = Button(win, "", 200, KindMenu, "Where it is worn and what it is made of.")
	kind:SetPoint("TOPLEFT", LEFT, -34)
	win.kind = { SetText = function(_, t) kind:SetText(t) end, Show = function(_, on) if on then kind:Show() else kind:Hide() end end }
	local box = CreateFrame("EditBox", "ShaggyOutfitsLooksSearch", win, "InputBoxTemplate")
	box:SetWidth(150) box:SetHeight(20)
	box:SetPoint("LEFT", kind, "RIGHT", 16, 0)
	box:SetAutoFocus(false)
	box:SetScript("OnTextChanged", function(self) text = self:GetText() or "" page = 1 if text ~= "" then ideas, arms = false, nil end Filter() Paint() end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Search")
		GameTooltip:AddLine("Part of a thing's name. Only things the game already knows are found.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	box:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- the ruleset's tick: under the one that follows
	-- (right under "Show Only Collected"; in its place when that one is not there)
	price:SetPoint("TOPLEFT", box, "TOPRIGHT", 12, rawget(_G, "ShaggyTooltips") and 2 or 24)
	-- "Show Only Collected": only the looks you have, in the grid and in what is suggested; without the tick, every
	-- look (with ShaggyTooltips, which knows what you have). Level with the row of buttons at the top.
	if rawget(_G, "ShaggyTooltips") then
		local function Tick(label, y, set)
			local c = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
			c:SetWidth(22) c:SetHeight(22)
			c:SetPoint("TOPLEFT", box, "TOPRIGHT", 12, y)
			c.label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
			c.label.skinSize = 13
			c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
			c.label:SetText(label)
			c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) page = 1 Filter() Paint() end)
			return c
		end
		Tick("Show Only Collected", 24, function(on) showHave = on end)
	end
	-- the colour finder: a row of colours under the kind. Click one: only looks of that colour. Again: all.
	local swatches = {}
	local function Swatches()
		for _, sw in ipairs(swatches) do
			if colour == sw.code then sw.ring:Show() else sw.ring:Hide() end
		end
	end
	for n, c in ipairs(COLORS) do
		local sw = CreateFrame("Button", nil, win)
		sw:SetWidth(18) sw:SetHeight(18)
		sw:SetPoint("TOPLEFT", LEFT + 2 + (n - 1) * 22, -62)
		sw.code = c[1]
		sw.ring = sw:CreateTexture(nil, "BACKGROUND")
		sw.ring:SetPoint("TOPLEFT", -2, 2) sw.ring:SetPoint("BOTTOMRIGHT", 2, -2)
		sw.ring:SetTexture(1, 0.82, 0, 1)
		sw.ring:Hide()
		local edge = sw:CreateTexture(nil, "BORDER")
		edge:SetAllPoints()
		edge:SetTexture(0, 0, 0, 1)
		local fill = sw:CreateTexture(nil, "ARTWORK")
		fill:SetPoint("TOPLEFT", 1, -1) fill:SetPoint("BOTTOMRIGHT", -1, 1)
		fill:SetTexture(c[3], c[4], c[5], 1)
		sw.shaggyNoDress = true
		sw:SetScript("OnClick", function(self)
			colour = (colour ~= self.code) and self.code or nil
			page = 1
			Swatches()
			Filter()
			Paint()
		end)
		sw:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(c[2])
			GameTooltip:AddLine("Only looks of this colour (as their main colour, or their second). Click again for every colour.", 1, 1, 1, true)
			GameTooltip:Show()
		end)
		sw:SetScript("OnLeave", function() GameTooltip:Hide() end)
		swatches[n] = sw
	end

	-- after the colours: where the ruleset's transmogrifier is (there while the ruleset is shown)
	local vendor = Button(win, "Find Vendor", 104, ShowVendor, "Opens the world map where the transmogrifier of this ruleset stands. This window comes back when you close the map.")
	-- (held at both sides: its right end is level with the search box above it, whose frame has no points to stick out)
	vendor:SetPoint("LEFT", win, "TOPLEFT", LEFT + #COLORS * 22 + 1, -71)
	vendor:SetPoint("RIGHT", box, "RIGHT", 2, -26)
	win.vendor = vendor
	function win.ShowRules() if SO.Pricing() then vendor:Show() else vendor:Hide() end end
	win.ShowRules()

	-- the quality: a button above the kind of thing; a click lists the qualities, and any number of them can be ticked
	local qMenu
	local qButton
	local QUALITIES = { 0, 1, 2, 3, 4, 5, 7 }
	local function QLabel()
		local names = {}
		for _, q in ipairs(QUALITIES) do
			if quality and quality[q] then names[#names + 1] = "|cff" .. (QUALITY[q] or "ffffff") .. QUALITY_NAME[q] .. "|r" end
		end
		qButton:SetText(#names == 0 and "Any quality" or #names <= 2 and table.concat(names, ", ") or (#names .. " qualities"))
	end
	-- (grey and white cannot be picked while the ruleset leaves them out)
	function win.QualityRules()
		if not SO.Pricing() or not quality then return end
		quality[0], quality[1] = nil, nil
		if not next(quality) then quality = nil end
		QLabel()
	end
	local function QChanged() page = 1 QLabel() Filter() Paint() end
	qButton = Button(win, "", 120, function()
		qMenu = qMenu or CreateFrame("Frame", "ShaggyOutfitsQualityMenu", UIParent, "UIDropDownMenuTemplate")
		local menu = { { text = "Any quality", notCheckable = true, func = function() quality = nil QChanged() end } }
		for _, q in ipairs(QUALITIES) do
			-- (the menu stays open, so that several can be ticked one after another)
			if q > 1 or not SO.Pricing() then menu[#menu + 1] = { text = "|cff" .. QUALITY[q] .. QUALITY_NAME[q] .. "|r", checked = (quality and quality[q]) and true or nil,
				keepShownOnClick = 1, func = function()
					quality = quality or {}
					quality[q] = not quality[q] and true or nil
					if not next(quality) then quality = nil end
					QChanged()
				end } end
		end
		menu[#menu + 1] = { text = CLOSE or "Close", notCheckable = true }
		EasyMenu(menu, qMenu, "cursor", 0, 0, "MENU")
	end, "Only looks of the qualities you tick (the quality of the best thing that has the look).")
	qButton:SetPoint("BOTTOMLEFT", kind, "TOPLEFT", 0, 1)
	qButton:SetWidth(kind:GetWidth())
	QLabel()

	-- the style: above the search box
	local sMenu, sButton
	local function SLabel()
		local name
		for _, s in ipairs(SO.STYLES) do if s[1] == style then name = s[2] end end
		sButton:SetText(name or "Any style")
	end
	sButton = Button(win, "", 120, function()
		sMenu = sMenu or CreateFrame("Frame", "ShaggyOutfitsStyleMenu", UIParent, "UIDropDownMenuTemplate")
		local function Pick(to) style = to page = 1 SLabel() Filter() Paint() end
		local menu = { { text = "Any style", checked = not style and true or nil, func = function() Pick(nil) end } }
		for _, s in ipairs(SO.STYLES) do
			menu[#menu + 1] = { text = s[2], checked = (style == s[1]) and true or nil, func = function() Pick(s[1]) end }
		end
		menu[#menu + 1] = { text = CANCEL or "Cancel", notCheckable = true }
		EasyMenu(menu, sMenu, "cursor", 0, 0, "MENU")
	end, "Only armour and cloaks of one style: where the design comes from.")
	-- (level with the quality, and as wide as the search box under it)
	sButton:SetPoint("LEFT", qButton, "RIGHT", 10, 0)
	sButton:SetPoint("RIGHT", box, "RIGHT", 2, 23)
	SLabel()

	-- the pages: in the middle of the window's foot
	win.pageText = win:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	win.pageText.skinSize = 14
	win.pageText:SetWidth(130)
	local prev = Button(win, "<", 30, function() Turn(-1) end)
	prev:SetPoint("RIGHT", win.pageText, "LEFT", -4, 0)
	local nxt = Button(win, ">", 30, function() Turn(1) end)
	nxt:SetPoint("LEFT", win.pageText, "RIGHT", 4, 0)
	-- the corner: pull it for more looks across and down (the looks stay the size they are)
	local grip = CreateFrame("Button", nil, win)
	grip:SetWidth(18) grip:SetHeight(18)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	grip.shaggyNoDress = true
	-- (while it is pulled the grid follows: the looks grow to fill the window, and there is one more across or down
	-- as soon as there is room for it)
	grip:SetScript("OnMouseDown", function(self)
		win:StartSizing("BOTTOMRIGHT")
		self:SetScript("OnUpdate", function() if Layout() then Paint() end end)
	end)
	local function Release(self)
		self:SetScript("OnUpdate", nil)
		win:StopMovingOrSizing()
		Layout()
		Paint()
	end
	grip:SetScript("OnMouseUp", Release)
	grip:SetScript("OnHide", function(self) if self:GetScript("OnUpdate") then Release(self) end end)
	grip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Size of the window")
		GameTooltip:AddLine("Drag for more looks across and down.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- (every look the window can ever hold is made now, so that all of them get the window's own look)
	for k = 1, MAX_COLS * MAX_ROWS do Cell(k):Hide() end
	COLS, ROWS = 0, 0
	Layout()
	win:EnableMouseWheel(true)
	win:SetScript("OnMouseWheel", function(self, delta) Turn(-delta) end)
	win.prev, win.nxt = prev, nxt
	-- things the server was asked about: looked at again in a moment
	local wait = 0
	win:SetScript("OnUpdate", function(self, e)
		if not waiting then return end
		wait = wait + e
		if wait < 0.6 then return end
		wait, tries = 0, tries + 1
		if tries > 25 then waiting = false return end          -- (what the server does not tell by now, it does not have)
		Paint()
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, win) end
	-- (smaller words than the other buttons have, to fit)
	if ShaggySkin and ShaggySkin.Font then pcall(ShaggySkin.Font, win.vendor:GetFontString(), 13, true) end
end

function SO.ToggleLooks()
	if #DATA == 0 then SO.Print("the list of looks (LooksData.lua) is missing.") return end
	if not win then Create() end
	comeBack = nil
	if win:IsShown() then win:Hide() return end
	-- beside the outfits when they are open, or else in the middle
	win:ClearAllPoints()
	local outfits = rawget(_G, "ShaggyOutfitsWindow")
	if outfits and outfits:IsShown() then win:SetPoint("TOPLEFT", outfits, "TOPRIGHT", 4, 0) else win:SetPoint("CENTER", UIParent, "CENTER", 0, 20) end
	win:Show()
	Filter()
	Paint()
end
