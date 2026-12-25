--[[
	ShaggyJournal: mounts and pets. All of them, which you have, what they look like, and where the others come from.
	Click one to see it; double-click (or "Call it") calls it. Right-click makes it a favorite: the random button, and
	/sj mount and /sj pet, choose among your favorites when you have any.
]]
local SJ = ShaggyJournal
local list, details, model, search, count, callButton, favButton
local picked
local own = {}        -- spell -> { type, index, icon, name, active }

local function ReadOwn()
	own = {}
	for _, kind in ipairs({ "MOUNT", "CRITTER" }) do
		for i = 1, GetNumCompanions(kind) do
			local creature, name, spell, icon, active = GetCompanionInfo(kind, i)
			if spell then own[spell] = { kind = kind, index = i, icon = icon, name = name, active = active, creature = creature } end
		end
	end
end

local all
local function Everything()
	if all then return all end
	all = {}
	for _, d in ipairs(SJ.DATA.companions) do
		local name, _, icon = GetSpellInfo(d[1])
		if name then
			all[#all + 1] = { key = d[1], spell = d[1], kind = d[2] == "P" and "P" or "M", flies = d[2] == "F", creature = d[3], item = d[4] > 0 and d[4] or nil,
				side = d[5], class = d[6], from = d[7], name = name, icon = icon }
			all[d[1]] = all[#all]
		end
	end
	return all
end

-- (for the page about another player)
function SJ.OwnCompanions() ReadOwn() return own end
SJ.AllCompanions = Everything

local function Filter()
	local db, want, out = SJ.DB(), search:Want(), {}
	local side, class = SJ.Side(), SJ.Class()
	local have, total = 0, 0
	local function Take(e)
		if db.kind ~= "all" and e.kind ~= db.kind then return end
		local mine = own[e.spell] ~= nil
		-- (what your side or class can never have is left out, unless you have it anyway)
		if db.mine and not mine and ((e.side ~= "" and e.side ~= side) or (e.class ~= "" and e.class ~= class)) then return end
		total = total + 1
		if mine then have = have + 1 end
		if db.have ~= db.lack and (db.have and not mine or db.lack and mine) then return end
		if want ~= "" then
			local text = e.name:lower()
			for _, l in ipairs(e.from) do text = text .. " " .. l:lower() end
			if not text:find(want, 1, true) then return end
		end
		out[#out + 1] = e
	end
	for _, e in ipairs(Everything()) do Take(e) end
	-- something you have that the list does not know
	for spell, o in pairs(own) do
		if not all[spell] then
			all[spell] = { key = spell, spell = spell, kind = o.kind == "MOUNT" and "M" or "P", creature = o.creature, side = "", class = "", from = {}, name = o.name, icon = o.icon }
		end
		if all[spell].from and #all[spell].from == 0 then Take(all[spell]) end
	end
	table.sort(out, function(a, b)
		local fa, fb = db.fav[a.spell] and true or false, db.fav[b.spell] and true or false
		if fa ~= fb then return fa end
		if a.name ~= b.name then return a.name < b.name end
		return a.spell < b.spell
	end)
	return out, have, total
end

local function Call(e)
	local o = e and own[e.spell]
	if not o then return end
	if InCombatLockdown() then SJ.Print("not in combat.") return end
	if o.active then DismissCompanion(o.kind) else CallCompanion(o.kind, o.index) end
end

function SJ.Random(kind)
	ReadOwn()
	Everything()
	local fav, any, fly = {}, {}, {}
	local flyable = IsFlyableArea and IsFlyableArea()
	for spell, o in pairs(own) do
		if (o.kind == "MOUNT") == (kind == "M") and not o.active then
			any[#any + 1] = o
			if SJ.DB().fav[spell] then fav[#fav + 1] = o end
			if all[spell] and all[spell].flies then fly[#fly + 1] = o o.flies = true end
		end
	end
	if kind == "M" and IsMounted() then Dismount() return end
	local from = #fav > 0 and fav or any
	if kind == "M" then
		-- where one can fly a flying mount, and elsewhere one that walks (when there is one to choose)
		local fit = {}
		for _, o in ipairs(from) do if (o.flies or false) == (flyable and true or false) then fit[#fit + 1] = o end end
		if #fit > 0 then from = fit elseif flyable and #fly > 0 then from = fly end
	end
	if #from == 0 then SJ.Print(kind == "M" and "you have no mount yet." or "you have no pet yet.") return end
	local o = from[math.random(#from)]
	if InCombatLockdown() then SJ.Print("not in combat.") return end
	CallCompanion(o.kind, o.index)
end

-- the model: the game shows a creature only once it has met it, so it is asked for and tried again for a while
local ask, tries = nil, 0
local function ShowModel(e, again)
	if not again then tries = 0 model.turn = 0.4 end
	model:ClearModel()
	if not e or not e.creature or e.creature == 0 then return end
	if not own[e.spell] then
		ask = ask or CreateFrame("GameTooltip", "ShaggyJournalAsk", nil, "GameTooltipTemplate")
		ask:SetOwner(UIParent, "ANCHOR_NONE")
		ask:SetHyperlink(("unit:0xF5300%05X000000"):format(e.creature))
		ask:Hide()
	end
	model:SetCreature(e.creature)
	model:SetFacing(model.turn or 0)
	tries = tries + 1
	if not own[e.spell] and tries < 4 then SJ.Later("model", 0.7, function() if picked == e and model:IsVisible() then ShowModel(e, true) end end) end
end

local function Detail(e, keep)
	local lines = {}
	if not e then details:Set({ { "Pick a mount or a pet on the left.", size = 14 } }) model:ClearModel() callButton:Hide() favButton:Hide() return end
	local mine = own[e.spell]
	lines[1] = { "|cffffd100" .. e.name .. "|r", size = 17 }
	lines[2] = { mine and SJ.YES .. "You have it.|r" or SJ.NO .. "You do not have it.|r" }
	local extra = {}
	if e.flies then extra[#extra + 1] = "flies" end
	if e.side ~= "" then extra[#extra + 1] = e.side == "A" and "Alliance only" or "Horde only" end
	if #extra > 0 then lines[#lines + 1] = { "|cff8c8c8c" .. table.concat(extra, ", ") .. "|r" } end
	lines[#lines + 1] = { "|cffffd100Where it comes from|r", size = 14, gap = 8 }
	for _, l in ipairs(e.from) do lines[#lines + 1] = { l, indent = 8 } end
	if #e.from == 0 then lines[#lines + 1] = { "|cff8c8c8cNot known.|r", indent = 8 } end
	if e.item then
		lines[#lines + 1] = { "Taught by: " .. SJ.ItemName(e.item), item = e.item, gap = 8 }
	end
	details:Set(lines, keep)
	if mine then callButton:SetText(mine.active and "Send it away" or "Call it") callButton:Show() else callButton:Hide() end
	favButton:SetText(SJ.DB().fav[e.spell] and "No favorite" or "Favorite")
	if mine then favButton:Show() else favButton:Hide() end
end

local function Refresh(keep)
	ReadOwn()
	local data, have, total = Filter()
	count:SetText(("%d of %d"):format(have, total))
	list:Set(data, keep)
	Detail(picked, keep)
	if picked and not keep then ShowModel(picked) end
end

local function Fav(e)
	if not own[e.spell] then return end
	local fav = SJ.DB().fav
	fav[e.spell] = not fav[e.spell] or nil
	Refresh(true)
end

local lastClick, lastEntry = 0, nil
local function Click(e, button)
	if button == "RightButton" then Fav(e) return end
	if IsShiftKeyDown() then
		local link = e.item and select(2, GetItemInfo(e.item)) or GetSpellLink(e.spell)
		if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
		return
	end
	local now = GetTime()
	if lastEntry == e and now - lastClick < 0.4 then Call(e) end
	lastClick, lastEntry = now, e
	if picked ~= e then
		picked, list.picked = e, e
		ShowModel(e)
	end
	list.Paint()
	Detail(e)
end

local KIND = { all = "Mounts and pets", M = "Mounts", P = "Pets" }
local NEXT = { all = "M", M = "P", P = "all" }

tinsert(SJ.tabs, { name = "Mounts & Pets", Refresh = Refresh, Build = function(page)
	local db = SJ.DB()
	search = SJ.Search(page, 150, function() Refresh() end)
	search:SetPoint("TOPLEFT", 8, 0)
	local kind = SJ.Button(page, KIND[db.kind], 150, function(self) db.kind = NEXT[db.kind] self:SetText(KIND[db.kind]) Refresh() end, "Click for mounts, pets, or both.")
	kind:SetPoint("LEFT", search, "RIGHT", 14, 0)
	count = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	count.skinSize = 13
	count:SetPoint("LEFT", kind, "RIGHT", 10, 0)
	-- (one or the other: ticking one takes the tick off the other)
	local a, b
	if db.have then db.lack = false end
	a = SJ.Check(page, "Collected", function() return db.have end, function(on) db.have = on if on then db.lack = false b:Sync() end Refresh() end)
	a:SetPoint("TOPLEFT", 0, -26)
	b = SJ.Check(page, "Not collected", function() return db.lack end, function(on) db.lack = on if on then db.have = false a:Sync() end Refresh() end)
	b:SetPoint("LEFT", a, "RIGHT", 82, 0)
	local c = SJ.Check(page, "Only for me", function() return db.mine end, function(on) db.mine = on Refresh() end, "Leaves out what your side or your class cannot have.")
	c:SetPoint("LEFT", b, "RIGHT", 106, 0)

	list = SJ.List(page, 22, function(row, e)
		list.Lay(row, e.icon)
		local mine = own[e.spell]
		row.text:SetText((mine and "|cffffffff" or "|cff8c8c8c") .. e.name .. "|r")
		row.icon:SetVertexColor(mine and 1 or 0.5, mine and 1 or 0.5, mine and 1 or 0.5)
		row.right:SetText((SJ.DB().fav[e.spell] and "|cffffd100favorite|r" or "") .. (mine and mine.active and "  |cff4dff4dout|r" or ""))
	end, Click, function(row, e)
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		GameTooltip:SetText(e.name)
		if e.from[1] then GameTooltip:AddLine(e.from[1], 1, 1, 1, true) end
		GameTooltip:AddLine(own[e.spell] and "Double-click: call it.  Right-click: favorite.  Shift-click: chat." or "Shift-click: chat.", 0.6, 0.6, 0.6, true)
		GameTooltip:Show()
	end)
	list:SetPoint("TOPLEFT", 0, -52)
	list:SetPoint("BOTTOMLEFT", 0, 0)
	list:SetWidth(SJ.LIST_W)
	list:SetHeight(page:GetHeight() - 52)
	list:Build()

	local right = page:GetWidth() - SJ.LIST_W - 12
	model = CreateFrame("PlayerModel", nil, page)
	model:SetPoint("TOPLEFT", SJ.LIST_W + 12, 0)
	model:SetWidth(right) model:SetHeight(240)
	local bg = model:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(0, 0, 0, 0.45)
	model.turn = 0.4
	model:EnableMouse(true)
	model:SetScript("OnMouseDown", function(self) self.x = GetCursorPosition() end)
	model:SetScript("OnMouseUp", function(self) self.x = nil end)
	model:SetScript("OnHide", function(self) self.x = nil end)
	model:SetScript("OnUpdate", function(self)
		if not self.x then return end
		local x = GetCursorPosition()
		if x ~= self.x then
			self.turn = (self.turn or 0) + (x - self.x) / UIParent:GetEffectiveScale() * 0.012
			self.x = x
			self:SetFacing(self.turn)
		end
	end)
	details = SJ.Details(page)
	details:SetPoint("TOPLEFT", model, "BOTTOMLEFT", 0, -6)
	details:SetWidth(right) details:SetHeight(page:GetHeight() - 240 - 36)
	callButton = SJ.Button(page, "Call it", 110, function() Call(picked) end)
	callButton:SetPoint("BOTTOMLEFT", SJ.LIST_W + 16, 2)
	favButton = SJ.Button(page, "Favorite", 110, function() if picked then Fav(picked) end end, "The random button chooses among your favorites, when you have any.")
	favButton:SetPoint("LEFT", callButton, "RIGHT", 8, 0)
	local random = SJ.Button(page, "Random", 110, function() SJ.Random(SJ.DB().kind == "P" and "P" or "M") end,
		"Calls one of your mounts (or pets, when the list shows pets) by chance. In a macro: /sj mount or /sj pet.")
	random:SetPoint("BOTTOMRIGHT", -4, 2)
end })

SJ.On("COMPANION_LEARNED", function() SJ.Later("refresh", 0.3, SJ.Refresh) end)
SJ.On("COMPANION_UPDATE", function() SJ.Later("refresh", 0.3, SJ.Refresh) end)
