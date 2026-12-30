--[[
	ShaggyBars: Overlay (new code by Shaggy; moved here from ShaggyOverlay, which it replaces).
	The Diablo look for the rest of the game, each part on its own:
	  Tooltips       a dark panel with DiabolicUI's thin frame on item, spell and unit tooltips
	  Game windows   the game's own windows (character, spellbook, quest log, mail, merchant, talents...) with their
	                 frame art in warm brown (pick a tone), and bronze borders on dialog boxes. Icons, portraits,
	                 buttons and bars are left alone.
	  Title font     A title face as if cut in stone, for window titles, zone names and other large headings
	  Buttons        the framed buttons of all Shaggy windows: worn grey stone, or dark (with its own lit art)
	Everything is undone when its part is switched off. Settings: ShaggyBars options > Overlay.
	Artwork from DiabolicUI by Lars Norberg (Goldpaw), MIT License (media\LICENSE-DiabolicUI.txt).
]]
local SB = ShaggyBars
if not SB or SB.off then return end

local MEDIA = [[Interface\AddOns\ShaggyBars\media\]]
-- The title font with a plain round O: the original draws every O with a cross in it, which reads badly in titles
local TITLE_FACE = MEDIA .. [[fonts\ShaggyReliquary.ttf]]

-- the settings: ShaggyBarsDB.overlay = { tooltips, windows, fonts, tone, buttons }
local function OV()
	local db = SB.DB()
	if type(db.overlay) ~= "table" then db.overlay = { tooltips = true, windows = true, fonts = true, tone = "bronze" } end
	return db.overlay
end

-- A font file added while the game is running cannot be read until the game is restarted, and text given a
-- font that cannot be read throws "Font not set". So a font is tried on a spare text first and only used
-- when the game can read it; until the restart the text simply keeps the font it had.
local fontProbe, fontSeen = nil, {}
local function FontOK(path)
	if fontSeen[path] then return true end
	fontProbe = fontProbe or UIParent:CreateFontString()
	local ok = pcall(fontProbe.SetFont, fontProbe, [[Fonts\FRIZQT__.TTF]], 12)
	ok = pcall(fontProbe.SetFont, fontProbe, path, 12)
	-- text with no usable font refuses SetText: the surest sign
	ok = ok and pcall(fontProbe.SetText, fontProbe, "a")
	local file = ok and fontProbe:GetFont()
	if type(file) == "string" and file:lower():find(path:lower():match("[^\\]+$"), 1, true) then
		fontSeen[path] = true
		return true
	end
	return false
end


------------------------------------------------------------------------
-- tooltips
------------------------------------------------------------------------
-- The frame round a tooltip is drawn here, piece by piece, and not left to the game's own backdrop edge: the game
-- now and then drew that edge from the wrong parts of the art on a small tooltip (a sign's one line came out with
-- ticks and corners all along its top and bottom). The tooltip itself only keeps the dark panel.
local TIP_EDGE = MEDIA .. [[textures\DiabolicUI_Tooltip_Small.tga]]     -- eight pieces side by side: L R T B, then the corners
local TIP_BACK = [[Interface\ChatFrame\ChatFrameBackground]]
local TIPS = {
	"GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ShoppingTooltip3",
	"ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "ItemRefShoppingTooltip3", "WorldMapTooltip",
	"WorldMapCompareTooltip1", "WorldMapCompareTooltip2", "WorldMapCompareTooltip3", "FriendsTooltip",
}
local tipsOn, tipOld = false, {}

-- The art is drawn for 32 pixels; the frame is shown at half that. A one-line tooltip (a name on the map, a sign,
-- a flight master) is lower than two such corners, so low tooltips get the same frame drawn finer.
local EDGE_NORMAL, EDGE_LOW = 16, 10
local function PanelFor(edge)
	local i = edge == EDGE_LOW and 2 or 3
	return { bgFile = TIP_BACK, tile = false, tileSize = 0, insets = { left = i, right = i, top = i, bottom = i } }
end
local PANEL = { [EDGE_NORMAL] = PanelFor(EDGE_NORMAL), [EDGE_LOW] = PanelFor(EDGE_LOW) }
local tipKind = setmetatable({}, { __mode = "k" })     -- tooltip -> the edge size it wears now
local tipFrame = setmetatable({}, { __mode = "k" })    -- tooltip -> its frame of eight pieces
local painting

local function Piece(f, n)
	local t = f:CreateTexture(nil, "BORDER")
	t:SetTexture(TIP_EDGE)
	local u0, u1 = (n - 1) / 8, n / 8
	if n == 3 or n == 4 then
		-- top and bottom lie on their side in the art: turned a quarter (corners given as UL, LL, UR, LR)
		t:SetTexCoord(u0, 1, u1, 1, u0, 0, u1, 0)
	else
		t:SetTexCoord(u0, u1, 0, 1)
	end
	return t
end

local function FrameOf(tip)
	local f = tipFrame[tip]
	if f then return f end
	f = CreateFrame("Frame", nil, tip)
	f:SetAllPoints(tip)
	f:SetFrameLevel(tip:GetFrameLevel())
	f.l, f.r, f.t, f.b = Piece(f, 1), Piece(f, 2), Piece(f, 3), Piece(f, 4)
	f.tl, f.tr, f.bl, f.br = Piece(f, 5), Piece(f, 6), Piece(f, 7), Piece(f, 8)
	f.tl:SetPoint("TOPLEFT") f.tr:SetPoint("TOPRIGHT") f.bl:SetPoint("BOTTOMLEFT") f.br:SetPoint("BOTTOMRIGHT")
	-- the sides run from corner to corner (plain lines: stretched, never tiled)
	f.t:SetPoint("TOPLEFT", f.tl, "TOPRIGHT") f.t:SetPoint("BOTTOMRIGHT", f.tr, "BOTTOMLEFT")
	f.b:SetPoint("TOPLEFT", f.bl, "TOPRIGHT") f.b:SetPoint("BOTTOMRIGHT", f.br, "BOTTOMLEFT")
	f.l:SetPoint("TOPLEFT", f.tl, "BOTTOMLEFT") f.l:SetPoint("BOTTOMRIGHT", f.bl, "TOPRIGHT")
	f.r:SetPoint("TOPLEFT", f.tr, "BOTTOMLEFT") f.r:SetPoint("BOTTOMRIGHT", f.br, "TOPRIGHT")
	tipFrame[tip] = f
	return f
end

local function EdgeFor(tip)
	local h = tip:GetHeight() or 0
	return (h > 0 and h < 40) and EDGE_LOW or EDGE_NORMAL
end

local function PaintTip(tip)
	if not tipsOn then return end
	local edge = EdgeFor(tip)
	tipKind[tip] = edge
	-- set every time it is shown: the game, or another addon, can put a frame of its own back
	painting = true
	tip:SetBackdrop(PANEL[edge])
	painting = nil
	tip:SetBackdropColor(0.03, 0.02, 0.02, 0.92)
	local f = FrameOf(tip)
	for _, k in ipairs({ "tl", "tr", "bl", "br" }) do f[k]:SetWidth(edge) f[k]:SetHeight(edge) end
	f:Show()
end

-- Looked at while the tooltip is up as well: when it is shown its height can still be the last tooltip's, and
-- anything else that gives it a frame of its own in the meantime (see the hook below) is put right again.
local function TipResized(tip)
	if not tipsOn or not tip:IsShown() then return end
	if tipKind[tip] ~= EdgeFor(tip) then PaintTip(tip) end
end

local function Tooltips(on)
	tipsOn = on
	for _, name in ipairs(TIPS) do
		local tip = _G[name]
		if tip and tip.SetBackdrop then
			if on then
				if tipOld[tip] == nil then
					tipOld[tip] = tip:GetBackdrop() or false
					tip:HookScript("OnShow", PaintTip)
					tip:HookScript("OnSizeChanged", TipResized)
					tip:HookScript("OnUpdate", TipResized)
					-- someone else's frame on it: ours goes back on at the next look
					hooksecurefunc(tip, "SetBackdrop", function(self) if tipsOn and not painting then tipKind[self] = nil end end)
				end
				if tip:IsShown() then PaintTip(tip) end
			elseif tipOld[tip] ~= nil then
				if tipFrame[tip] then tipFrame[tip]:Hide() end
				tipKind[tip] = nil
				tip:SetBackdrop(tipOld[tip] or nil)
				local b, c = TOOLTIP_DEFAULT_BACKGROUND_COLOR, TOOLTIP_DEFAULT_COLOR
				if b then tip:SetBackdropColor(b.r, b.g, b.b) end
				if c then tip:SetBackdropBorderColor(c.r, c.g, c.b) end
			end
		end
	end
end


------------------------------------------------------------------------
-- the game's own windows
------------------------------------------------------------------------
local WINDOWS = {
	"CharacterFrame", "SpellBookFrame", "QuestLogFrame", "QuestLogDetailFrame", "QuestFrame", "GossipFrame", "FriendsFrame",
	"MailFrame", "OpenMailFrame", "MerchantFrame", "BankFrame", "TradeFrame", "TaxiFrame", "ItemTextFrame",
	"PetStableFrame", "TabardFrame", "GuildRegistrarFrame", "PetitionFrame", "HelpFrame", "WorldStateScoreFrame",
	"PVPParentFrame", "PVPFrame", "LFDParentFrame", "LFRParentFrame", "DressUpFrame", "LootFrame", "StackSplitFrame",
	"StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "InterfaceOptionsFrame", "VideoOptionsFrame",
	"AudioOptionsFrame", "ChatConfigFrame", "ColorPickerFrame", "ReadyCheckFrame", "RaidInfoFrame", "GuildInfoFrame",
	"GuildControlPopupFrame", "ChannelFrameDaughterFrame", "OpacityFrame", "RolePollPopup",
	-- loaded on demand by the game
	"PlayerTalentFrame", "AchievementFrame", "AuctionFrame", "ClassTrainerFrame", "TradeSkillFrame", "InspectFrame",
	"KeyBindingFrame", "MacroFrame", "CalendarFrame", "GuildBankFrame", "BarberShopFrame", "ItemSocketingFrame",
	"GlyphFrame", "TimeManagerFrame", "GMSurveyFrame", "AuctionDressUpFrame",
}
-- frame art that is recoloured; anything not listed (icons, portraits, buttons, bars, models) is left alone
local ART = {
	"paperdollinfoframe\\ui-character", "paperdollinfoframe\\skillframe", "\\framegeneral\\", "dialogframe\\ui-dialogbox",
	"questframe\\ui-quest", "spellbook\\ui-spellbook", "spellbook\\spellbook-", "talentframe\\ui-talentframe",
	"friendsframe\\", "mailframe\\ui-", "merchantframe\\ui-merchant", "merchantframe\\ui-buyback",
	"bankframe\\ui-bankframe", "tradeframe\\ui-tradeframe", "taxiframe\\ui-taxi", "itemtextframe\\",
	"petstableframe\\ui-petstable", "auctionframe\\ui-auctionframe", "auctionframe\\auctionhouse",
	"classtrainerframe\\ui-classtrainer", "tradeskillframe\\ui-tradeskill", "helpframe\\helpframe",
	"helpframe\\ui-help", "optionsframe\\ui-optionsframe", "lootframe\\ui-lootpanel", "glyphframe\\ui-glyphframe",
	"pvpframe\\ui-character-pvp", "lfgframe\\ui-lfg-frame", "lfgframe\\ui-lfr", "guildbankframe\\ui-guildbankframe",
	"macroframe\\macroframe", "keybindingframe\\ui-keybinding", "worldstateframe\\worldstatefinalscore",
	"petpaperdollframe\\ui-petframe", "tabardframe\\", "guildregistrar", "petitionframe\\", "moneyframe\\ui-moneyframe-border",
	"timemanager\\", "calendar\\calendarbackground", "calendar\\calendarframe", "barbershop\\ui-barbershop",
	"itemsocketingframe\\ui-itemsockets", "achievementframe\\ui-achievement-metalborder", "achievementframe\\ui-achievement-woodborder",
	"achievementframe\\ui-achievement-header", "achievementframe\\ui-achievement-category-background",
	"stacksplit\\", "common\\ui-characterframe", "chatframe\\ui-chatinputborder",
}
-- tones for the frame art: { grey first?, r, g, b }. "/soverlay tone <name>" switches between them at once.
local TONES = {
	-- no greying first: on this client a greyed texture ignores its colour, so every tone came out grey
	bronze = { false, 0.80, 0.62, 0.42 },   -- brown frames, tan parchment
	ember  = { false, 0.88, 0.56, 0.38 },   -- warmer, more orange
	dark   = { false, 0.50, 0.40, 0.30 },   -- deep brown, parchment much darker
	blood  = { false, 0.78, 0.42, 0.34 },   -- red-brown
	stone  = { true, 1, 1, 1 },             -- grey stone (the first version)
}
local TONE_ORDER = { "bronze", "ember", "dark", "blood", "stone" }
local function ToneName()
	local name = OV().tone
	return TONES[name] and name or "bronze"
end
local function Tone() return TONES[ToneName()] end
local BRONZE = { 0.62, 0.50, 0.33 }     -- border of dialog boxes and option panels
local windowsOn = false
local painted = setmetatable({}, { __mode = "k" })   -- texture -> { r, g, b, a } before painting
local borders = setmetatable({}, { __mode = "k" })   -- frame -> { r, g, b, a } before painting
local hooked = {}

-- art that sits in the same folders as the frames but must keep its own colours
local NOT_ART = {
	"repairicons",   -- the vendor's repair buttons (repair one, repair all, guild repair)
	"ui-taxi-icon",  -- flight points on the flight map (white, green, yellow, grey tell them apart)
	"ui-taxi-line",  -- the route lines between them
}
local function IsArt(path)
	if type(path) ~= "string" then return false end
	path = path:lower()
	if path:sub(1, 10) ~= "interface\\" then return false end
	for _, key in ipairs(NOT_ART) do
		if path:find(key, 1, true) then return false end
	end
	for _, key in ipairs(ART) do
		if path:find(key, 1, true) then return true end
	end
	return false
end

local function PaintFrame(f, depth)
	if depth > 7 or type(f) ~= "table" or not f.GetRegions then return end
	for _, r in ipairs({ f:GetRegions() }) do
		if r.GetObjectType and r:GetObjectType() == "Texture" and not painted[r] and IsArt(r:GetTexture()) then
			painted[r] = { r:GetVertexColor() }
			local tone = Tone()
			r:SetDesaturated(tone[1])
			r:SetVertexColor(tone[2], tone[3], tone[4], painted[r][4] or 1)
		end
	end
	if f.GetBackdrop and not borders[f] then
		local bd = f:GetBackdrop()
		local edge = bd and bd.edgeFile and bd.edgeFile:lower() or ""
		if edge:find("ui-dialogbox-border", 1, true) or edge:find("ui-tooltip-border", 1, true) then
			borders[f] = { f:GetBackdropBorderColor() }
			f:SetBackdropBorderColor(BRONZE[1], BRONZE[2], BRONZE[3], 1)
		end
	end
	if f.GetChildren then
		for _, child in ipairs({ f:GetChildren() }) do PaintFrame(child, depth + 1) end
	end
end

local function PaintWindow(f)
	if windowsOn then PaintFrame(f, 1) end
end

local function ScanWindows()
	for _, name in ipairs(WINDOWS) do
		local f = _G[name]
		if type(f) == "table" and f.GetRegions then
			if not hooked[name] then
				hooked[name] = true
				-- parts of a window are often made the first time it opens: look again each time it is shown
				if f.HookScript then f:HookScript("OnShow", PaintWindow) end
			end
			PaintFrame(f, 1)
		end
	end
end

-- The pages that are read (quests, talk, books): the tone darkens their paper with the rest of the art (it is one picture),
-- and the text on it is dark. So a light patch with soft edges is laid on the paper, behind the text: several plain
-- pieces, each a little smaller than the one before. The darker the tone, the stronger the patch.
local PAGES = { "QuestLogDetailScrollFrame", "QuestDetailScrollFrame", "QuestProgressScrollFrame", "QuestRewardScrollFrame",
	"QuestGreetingScrollFrame", "GossipGreetingScrollFrame", "ItemTextScrollFrame" }
local LIGHT = { bronze = 0.40, ember = 0.40, blood = 0.45, dark = 0.55, stone = 0 }
local PIECES = 6
local pages = {}
local function Page(f)
	local name = f:GetName()
	local a = windowsOn and LIGHT[ToneName()] or 0
	-- (some pages are of stone or marble, with light text: left as they are)
	local paper
	if name == "ItemTextScrollFrame" then paper = ItemTextGetMaterial and ItemTextGetMaterial()
	elseif name:find("^Quest") and name ~= "QuestLogDetailScrollFrame" then paper = GetQuestBackgroundMaterial and GetQuestBackgroundMaterial() end
	if paper and paper ~= "" and paper ~= "Parchment" then a = 0 end
	local one = 1 - (1 - a) ^ (1 / PIECES)
	for _, t in ipairs(pages[name]) do
		if a > 0 then t:SetTexture(0.97, 0.89, 0.72, one) t:Show() else t:Hide() end
	end
end
local function Pages()
	for _, name in ipairs(PAGES) do
		local f = _G[name]
		if type(f) == "table" and f.CreateTexture then
			if not pages[name] then
				pages[name] = {}
				for i = 1, PIECES do
					local t = f:CreateTexture(nil, "BACKGROUND")
					local inset = (i - 1) * 3 - 3
					t:SetPoint("TOPLEFT", inset, -inset)
					t:SetPoint("BOTTOMRIGHT", -inset, inset)
					pages[name][i] = t
				end
				f:HookScript("OnShow", Page)
			end
			Page(f)
		end
	end
end

local winWatch = CreateFrame("Frame")
winWatch:SetScript("OnEvent", function(self, event, addon)
	if windowsOn and type(addon) == "string" and addon:find("^Blizzard_") then ScanWindows() end
end)

local function Windows(on)
	windowsOn = on
	if on then
		winWatch:RegisterEvent("ADDON_LOADED")
		ScanWindows()
	else
		winWatch:UnregisterEvent("ADDON_LOADED")
		for tex, old in pairs(painted) do
			tex:SetDesaturated(false)
			tex:SetVertexColor(old[1] or 1, old[2] or 1, old[3] or 1, old[4] or 1)
			painted[tex] = nil
		end
		for f, old in pairs(borders) do
			f:SetBackdropBorderColor(old[1] or 1, old[2] or 1, old[3] or 1, old[4] or 1)
			borders[f] = nil
		end
	end
	Pages()
end


------------------------------------------------------------------------
-- fonts
------------------------------------------------------------------------
local FONTS = {
	"GameFontNormalLarge", "GameFontHighlightLarge", "GameFontDisableLarge", "GameFontGreenLarge", "GameFontRedLarge",
	"GameFontNormalHuge", "GameFontHighlightHuge", "ZoneTextFont", "SubZoneTextFont", "PVPInfoTextFont",
	"QuestTitleFont", "QuestTitleFontBlackShadow", "BossEmoteNormalHuge", "WorldMapTextFont", "PVPArenaTextString",
	"SystemFont_Shadow_Huge1", "SystemFont_Shadow_Huge3", "SystemFont_OutlineThick_Huge2", "SystemFont_OutlineThick_Huge4",
	"SystemFont_OutlineThick_WTF", "QuestFont_Shadow_Huge", "QuestFont_Super_Huge",
}
-- window titles are plain text in the standard small face: these named ones get the title face too
local TITLES = {
	"CharacterNameText", "SpellBookTitleText", "QuestLogTitleText", "FriendsFrameTitleText", "MerchantNameText",
	"InboxTitleText", "SendMailTitleText", "OpenMailTitleText", "BankFrameTitleText", "TaxiMerchant",
	"GossipFrameNpcNameText", "QuestFrameNpcNameText", "TradeFramePlayerNameText", "TradeFrameRecipientNameText",
	"PlayerTalentFrameTitleText", "AuctionFrameTitleText", "ClassTrainerNameText", "TradeSkillFrameTitleText",
	"InspectNameText", "MacroFrameTitleText", "GuildBankFrameTitleText", "PetStableTitleLabel", "ItemTextTitleText",
	"DressUpFrameTitleText", "PVPFrameTitleText", "HelpFrameTitleText", "ItemSocketingFrameTitleText",
}
local fontsOn, fontOld = false, {}

local function Face(obj, key)
	if not (obj and obj.GetFont) then return end
	local file, size, flags = obj:GetFont()
	if not file then return end
	if not FontOK(TITLE_FACE) then return end
	if fontOld[key] == nil then fontOld[key] = { obj, file, size, flags } end
	obj:SetFont(TITLE_FACE, size, flags)
end

local function ApplyFonts()
	if not fontsOn then return end
	for _, name in ipairs(FONTS) do
		if fontOld[name] == nil then Face(_G[name], name) end
	end
	for _, name in ipairs(TITLES) do
		if fontOld[name] == nil then Face(_G[name], name) end
	end
end

local fontWatch = CreateFrame("Frame")
fontWatch:SetScript("OnEvent", function(self, event, addon)
	if fontsOn and type(addon) == "string" and addon:find("^Blizzard_") then ApplyFonts() end
end)

local function Fonts(on)
	fontsOn = on
	if on then
		fontWatch:RegisterEvent("ADDON_LOADED")
		ApplyFonts()
	else
		fontWatch:UnregisterEvent("ADDON_LOADED")
		for key, old in pairs(fontOld) do
			old[1]:SetFont(old[2], old[3], old[4])
			fontOld[key] = nil
		end
	end
end


-- ------------------------------------------------------------------------------------------------
-- switching the parts, and the tone
-- ------------------------------------------------------------------------------------------------
local PARTS = {
	{ "tooltips", "Tooltips", "A dark panel with a thin Diablo frame on item, spell and unit tooltips.", Tooltips },
	{ "windows", "Game windows", "Character, spellbook, quests, mail, vendor, talents and other windows in warm brown. Pick the tone below.", Windows },
	{ "fonts", "Title font", "A title face as if cut in stone, for window titles, zone names and other large headings.", Fonts },
}
SB.OverlayParts = PARTS
SB.OverlayTones = TONE_ORDER

function SB.OverlayToneColour(name) return TONES[name] end

function SB.OverlayGet(id) return OV()[id] and true or false end

function SB.OverlaySet(id, on)
	OV()[id] = on and true or false
	for _, p in ipairs(PARTS) do
		if p[1] == id then pcall(p[4], on and true or false) end
	end
end

function SB.OverlayTone(name)
	if name then
		if not TONES[name] then return end
		OV().tone = name
		local tone = TONES[name]
		for tex, old in pairs(painted) do
			tex:SetDesaturated(tone[1])
			tex:SetVertexColor(tone[2], tone[3], tone[4], old[4] or 1)
		end
		Pages()
	end
	return ToneName()
end

-- the framed buttons of the Shaggy windows (skin\ShaggySkin.lua draws them, one for all the Shaggy addons)
SB.OverlayButtonLooks = { { "stone", "Grey stone" }, { "dark", "Dark" } }
local LIT = MEDIA .. [[textures\DiabolicUI_UIButton_300x51_Highlight.tga]]
function SB.OverlayButtons(look)
	local o = OV()
	if look then o.buttons = look end
	look = o.buttons == "dark" and "dark" or "stone"
	if ShaggySkin and ShaggySkin.Buttons then ShaggySkin.Buttons(look, LIT) end
	return look
end

function SB.BuildOverlay()
	local o = OV()
	SB.OverlayButtons()
	for _, p in ipairs(PARTS) do
		if o[p[1]] then pcall(p[4], true) end
	end
end
