--[[
	ShaggyJournal: in two of the game's own windows (on the character window): a search box on the page of pets and
	mounts, right of its "Mounts" tab (what you type stays until the page is closed), and the journal's own list of
	reputations on the Reputation page, in place of the game's. And a "Journal" button on the character page. In combat the pets page is left as it is: the game does not let its buttons be changed then.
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
-- reputations. The game's list on the Reputation page is put away, and the journal's own is there in its place: the
-- search box and the two ticks, the list with its bars and numbers, and the details of the one you click in a pane
-- at the right of the character window. Made the first time the page is shown: only then is it known where the
-- game's own list lies, which ours covers exactly.
-- ------------------------------------------------------------------------------------------------
local PANE_W = 400
local host, pane

local function HideGame()
	for i = 1, (NUM_FACTIONS_DISPLAYED or 15) do
		local row = _G["ReputationBar" .. i]
		if row then row:Hide() end
	end
	for _, name in ipairs({ "ReputationListScrollFrame", "ReputationFrameFactionLabel", "ReputationFrameStandingLabel", "ReputationFrameTopTreeTexture",
		"ReputationFrameTopTreeTexture2", "ReputationDetailFrame" }) do
		local f = _G[name]
		if f then f:Hide() end
	end
end

local function MakeReps()
	if host then return end
	local page = ReputationFrame
	-- where the game's list lies, from the page's top left corner (the numbers after "or": where it lies as the game ships)
	local L, T = page:GetLeft(), page:GetTop()
	local label, scroll, bar, first = ReputationFrameFactionLabel, ReputationListScrollFrame, ReputationListScrollFrameScrollBar, ReputationBar1
	local left = L and first and first:GetLeft() and (first:GetLeft() - L - 4) or 20
	local top = T and label and label:GetTop() and (label:GetTop() - T + 6) or -72
	local right = L and ((bar and bar:GetRight()) or (scroll and scroll:GetRight() and scroll:GetRight() + 22))
	right = right and (right - L) or 348
	local bottom = T and scroll and scroll:GetBottom() and (scroll:GetBottom() - T) or -432
	if right - left < 250 or top - bottom < 200 then left, top, right, bottom = 20, -72, 348, -432 end
	host = CreateFrame("Frame", nil, page)
	host:SetPoint("TOPLEFT", page, "TOPLEFT", left, top)
	host:SetWidth(right - left) host:SetHeight(top - bottom)
	host:SetFrameLevel((page:GetFrameLevel() or 1) + 5)
	pane = CreateFrame("Frame", "ShaggyJournalRepPane", page)
	pane:SetPoint("TOPLEFT", host, "TOPRIGHT", 18, 44)
	pane:SetWidth(PANE_W) pane:SetHeight(top - bottom + 44)
	pane:SetFrameLevel((page:GetFrameLevel() or 1) + 5)
	pane:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	pane:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	pane:EnableMouse(true)
	pane:SetClampedToScreen(true)
	pane:Hide()
	local close = CreateFrame("Button", nil, pane, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	local view = SJ.RepView(host, { listW = right - left, searchW = 96, narrow = true, detailsIn = pane, onPick = function() pane:Show() end })
	view.Shown = function() return host:IsVisible() end
	SJ.repPage = view
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, host) pcall(ShaggySkin.Dress, pane) end
end

local function BuildReps()
	if not ReputationFrame or not ReputationFrame_Update or not SJ.RepView then return end
	hooksecurefunc("ReputationFrame_Update", function() if host then HideGame() end end)
	ReputationFrame:HookScript("OnShow", function()
		MakeReps()
		HideGame()
		SJ.repPage.Refresh(true)
	end)
	ReputationFrame:HookScript("OnHide", function() if pane then pane:Hide() end end)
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
