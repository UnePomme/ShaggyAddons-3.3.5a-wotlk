--[[
	ShaggyJournal: a search box in two of the game's own windows (on the character window): the page of pets and
	mounts, right of its "Mounts" tab, and the Reputation page, in the same place. What you type stays until the page
	is closed. And a "Journal" button on the character page. In combat the pets page is left as it is: the game does not let its buttons be changed then.
]]
local SJ = ShaggyJournal

local function Box(parent, w, changed)
	local e = SJ.Search(parent, w, changed)
	e:SetHeight(18)
	e:SetFrameLevel((parent:GetFrameLevel() or 1) + 6)
	if ShaggySkin and ShaggySkin.Apply then
		e.skinSize = 13
		pcall(ShaggySkin.Apply, nil, "edit", e, true)
		pcall(ShaggySkin.Font, e.hint, 12, true)
	end
	return e
end

-- ------------------------------------------------------------------------------------------------
-- pets and mounts. The game fills twelve buttons with the companions of a page, and works out which one a button is
-- from its number and the page. While something is searched for, the buttons are filled with what fits, and each is
-- given the number that leads the game to the right one: a click, a drag and the cooldown then all fit.
-- ------------------------------------------------------------------------------------------------
local PER = 12
local pets, moved
local function PetPage()
	local f = PetPaperDollFrameCompanionFrame
	return (f.mode == "MOUNT" and f.pageMount or f.mode ~= "MOUNT" and f.pageCritter) or 0
end

local function Fits(want)
	local mode, out = PetPaperDollFrameCompanionFrame.mode, {}
	for i = 1, GetNumCompanions(mode) do
		local _, name = GetCompanionInfo(mode, i)
		if name and name:lower():find(want, 1, true) then out[#out + 1] = i end
	end
	return out
end

local function PutBack()
	if not moved then return end
	moved = false
	for i = 1, PER do local b = _G["CompanionButton" .. i] if b then b:SetID(i) end end
end

local function FillPets()
	if not pets or InCombatLockdown() then return end
	local want = pets:Want()
	if want == "" then return end
	local f = PetPaperDollFrameCompanionFrame
	local fits, offset = Fits(want), PetPage() * PER
	local chosen = f.mode == "MOUNT" and f.idMount or f.mode ~= "MOUNT" and f.idCritter
	moved = true
	for i = 1, PER do
		local b, at = _G["CompanionButton" .. i], fits[offset + i]
		local creature, _, spell, icon, active
		if at then creature, _, spell, icon, active = GetCompanionInfo(f.mode, at) end
		b.creatureID, b.spellID, b.active = creature, spell, active
		b:SetID(at and at - offset or i)
		if creature then b:SetNormalTexture(icon) b:Enable() else b:Disable() end
		b:SetChecked(creature and creature == chosen and true or false)
		local out = _G["CompanionButton" .. i .. "ActiveTexture"]
		if out then if active then out:Show() else out:Hide() end end
	end
	local pages, page = math.max(1, math.ceil(#fits / PER)), PetPage() + 1
	CompanionPageNumber:SetFormattedText(MERCHANT_PAGE_NUMBER, page, pages)
	if page <= 1 then CompanionPrevPageButton:Disable() else CompanionPrevPageButton:Enable() end
	if page >= pages then CompanionNextPageButton:Disable() else CompanionNextPageButton:Enable() end
end

local function PetsChanged()
	if InCombatLockdown() or not PetPaperDollFrameCompanionFrame.mode then return end
	if pets:Want() == "" and not moved then return end
	PutBack()
	-- (this fills the buttons, and FillPets comes after it)
	PetPaperDollFrame_SetCompanionPage(0)
end

-- the room between the last tab and the edge of the page (with a hunter's or warlock's own pet there is one tab more)
local function PlacePets()
	local tab = PetPaperDollFrameTab3:IsShown() and PetPaperDollFrameTab3 or PetPaperDollFrameTab2
	local right, from = PetPaperDollFrame:GetRight(), tab:GetRight()
	pets:ClearAllPoints()
	pets:SetPoint("LEFT", tab, "RIGHT", 8, -4)
	pets:SetWidth(right and from and math.max(36, math.min(90, right - 44 - from - 8)) or 84)
end

local function BuildPets()
	if pets or not PetPaperDollFrameCompanionFrame or not PetPaperDollFrame_SetCompanionPage then return end
	pets = Box(PetPaperDollFrameCompanionFrame, 84, PetsChanged)
	hooksecurefunc("PetPaperDollFrame_UpdateCompanions", FillPets)
	hooksecurefunc("PetPaperDollFrame_SetCompanionPage", FillPets)
	hooksecurefunc("PetPaperDollFrame_UpdateTabs", PlacePets)
	-- (the other tab starts at the first page of what fits)
	hooksecurefunc("PetPaperDollFrame_SetTab", function(id) if id ~= 1 and pets:Want() ~= "" and not InCombatLockdown() then PetPaperDollFrame_SetCompanionPage(0) end end)
	PetPaperDollFrameCompanionFrame:HookScript("OnShow", PlacePets)
	PetPaperDollFrame:HookScript("OnHide", function() pets:SetText("") pets:ClearFocus() if not InCombatLockdown() then PetsChanged() end end)
	SJ.On("PLAYER_REGEN_ENABLED", function()
		if pets:Want() == "" then PutBack() end
		if pets:IsVisible() then PetPaperDollFrame_UpdateCompanions() end
	end)
	PlacePets()
end

-- ------------------------------------------------------------------------------------------------
-- reputations. While something is searched for, the folded groups are opened (and folded again afterwards), and the
-- rows are filled with what fits.
-- ------------------------------------------------------------------------------------------------
local ROWS, ROW_H = 15, 26
local reps, busy, unfolded = nil, false, nil

local function Unfold()
	if unfolded then return end
	unfolded = {}
	busy = true
	local i = 1
	while i <= GetNumFactions() do
		local name, _, _, _, _, _, _, _, header, folded = GetFactionInfo(i)
		if header and folded then unfolded[name] = true ExpandFactionHeader(i) end
		i = i + 1
	end
	busy = false
end
local function FoldAgain()
	if not unfolded then return end
	busy = true
	for i = GetNumFactions(), 1, -1 do
		local name, _, _, _, _, _, _, _, header, folded = GetFactionInfo(i)
		if header and not folded and unfolded[name] then CollapseFactionHeader(i) end
	end
	unfolded = nil
	busy = false
end

local function Part(i, name) return _G["ReputationBar" .. i .. name] end
local function Switch(t, on) if t then if on then t:Show() else t:Hide() end end end

local function FillReps()
	if busy or not reps then return end
	local want = reps:Want()
	if want == "" then return end
	busy = true
	local fits = {}
	for i = 1, GetNumFactions() do
		local name, _, _, _, _, _, _, _, header, _, has = GetFactionInfo(i)
		if name and (not header or has) and name:lower():find(want, 1, true) then fits[#fits + 1] = i end
	end
	if not FauxScrollFrame_Update(ReputationListScrollFrame, #fits, ROWS, ROW_H) then ReputationListScrollFrameScrollBar:SetValue(0) end
	local offset = FauxScrollFrame_GetOffset(ReputationListScrollFrame)
	Switch(ReputationFrameTopTreeTexture, false)
	Switch(ReputationFrameTopTreeTexture2, false)
	for i = 1, ROWS do
		local row, at = _G["ReputationBar" .. i], fits[offset + i]
		if at then
			local name, _, standing, low, high, now, war = GetFactionInfo(at)
			row.index, row.isCollapsed = at, nil
			Part(i, "FactionName"):SetText(name)
			local text = GetText and GetText("FACTION_STANDING_LABEL" .. standing, UnitSex("player")) or _G["FACTION_STANDING_LABEL" .. standing]
			Part(i, "ReputationBarFactionStanding"):SetText(text)
			row.standingText = text
			row.tooltip = (HIGHLIGHT_FONT_COLOR_CODE or "") .. " " .. (now - low) .. " / " .. (high - low) .. (FONT_COLOR_CODE_CLOSE or "")
			local bar, c = Part(i, "ReputationBar"), FACTION_BAR_COLORS[standing]
			bar:SetMinMaxValues(0, high - low)
			bar:SetValue(now - low)
			bar:SetStatusBarColor(c.r, c.g, c.b)
			ReputationFrame_SetRowType(row, 0, true)
			Switch(Part(i, "LeftLine"), false)
			Switch(Part(i, "BottomLine"), false)
			Switch(Part(i, "ReputationBarAtWarHighlight1"), war)
			Switch(Part(i, "ReputationBarAtWarHighlight2"), war)
			local picked = at == GetSelectedFaction() and ReputationDetailFrame:IsShown()
			Switch(Part(i, "ReputationBarHighlight1"), picked)
			Switch(Part(i, "ReputationBarHighlight2"), picked)
			row:Show()
		else
			row:Hide()
		end
	end
	busy = false
end

local function RepsChanged()
	if reps:Want() ~= "" then Unfold() elseif unfolded then FoldAgain() else return end
	ReputationListScrollFrameScrollBar:SetValue(0)
	ReputationFrame_Update()
end

local function BuildReps()
	if reps or not ReputationFrame or not ReputationFrame_Update then return end
	-- (the same place as on the other page: beside "Standing", which it must not cover)
	reps = Box(ReputationFrame, 68, RepsChanged)
	reps:SetPoint("TOPRIGHT", ReputationFrame, "TOPRIGHT", -44, -50)
	hooksecurefunc("ReputationFrame_Update", FillReps)
	ReputationFrame:HookScript("OnHide", function() reps:SetText("") reps:ClearFocus() FoldAgain() end)
end

-- a button on the character page, at the bottom left between the edge and the weapons (the ammunition slot is on their right)
local function BuildButton()
	if not PaperDollFrame or not CharacterFrame then return end
	local b = SJ.Button(PaperDollFrame, "Journal", 64, ShaggyJournal_Toggle, "Mounts and pets, reputations, attunements and achievements.")
	b:SetHeight(20)
	b:SetPoint("TOPLEFT", CharacterFrame, "TOPLEFT", 50, -405)
	b:SetFrameLevel((PaperDollFrame:GetFrameLevel() or 1) + 5)
	SJ.button = b
end

SJ.On("PLAYER_LOGIN", function() BuildPets() BuildReps() BuildButton() end)
