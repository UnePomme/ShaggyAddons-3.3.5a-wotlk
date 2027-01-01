--[[
	ShaggyMessenger: the messenger window.
	Tabs along the top: Whispers, then Guild, Party or Raid, and each numbered channel you are in. As folder tabs they
	share the room: the more there are, the narrower, their names cut off with "..." (hold the mouse on one for the whole
	name). Or (a setting) as buttons, where those that do not fit in the row are under "More" at its end. The ShaggyGames channel has one too. A chat tab shows
	what was said there since you logged in and lets you answer; All but the Whispers also list who is there
	(click a name to whisper). The rest of this is about the Whispers tab.
	Left: the people you have whispered with, newest first (a number: unread lines; S or W: they run
	ShaggyMessenger or WIM). Shift + right-click a name to forget that conversation. Right: the conversation, and the box to type in.
	  Enter sends, Up / Down bring back what you typed before, Tab goes to the next person (unread ones first),
	  Esc leaves the box (again: closes the window). A line starting with / is run as a chat command.
	  Shift-click an item, quest or spell to link it. Click a web address to copy it.
	A round button on the chat window, above the chat menu button, opens the messenger and shows what is unread.
	Without it, a small "SME" button appears when something is unread while the window is closed.
]]
local SME = ShaggyMessenger
if not SME or SME.Open then return end

local floor = math.floor
local ROWS, ROW_H = 14, 22           -- (how many rows: as the window is tall, see Size)
local LIST_W = 205                     -- the list on the left
local OWN_W, OWN_H = 660, 413         -- the window as it comes; the corner at the bottom right makes it any size
local frame, rows, scroll, log, box, head, sub, button, chatButton, gem

-- who is that: the game's own /who for one name
local function Who(name)
	if not name or name == "" or not SendWho then return end
	SendWho((WHO_TAG_NAME or "n-") .. '"' .. name .. '"')
end

-- the chat gem: lit or dark, shown or put away (a setting)
local function GemLook()
	if not gem then return end
	local db = SME.DB()
	if not db.gemShow then gem:Hide() return end
	gem:Show()
	-- two 112 x 112 pictures in the 256 x 128 file: lit on the left, dark on the right
	if db.gem then
		gem.mount:SetTexCoord(0, 112 / 256, 0, 112 / 128)
	else
		gem.mount:SetTexCoord(128 / 256, 240 / 256, 0, 112 / 128)
	end
end

-- what was said: in the Diablo font, or (the setting off, or the font not readable yet) the game's chat font
local logFont
local function LogFont()
	if not log then return end
	local db = SME.DB()
	local want = db.diabloFont and ShaggySkin and ShaggySkin.Font and true or false
	local size = tonumber(db.fontSize) or 14
	if size < 10 then size = 10 elseif size > 20 then size = 20 end
	local key = (want and "d" or "c") .. size
	if key == logFont then return end
	logFont = key
	if ShaggySkin and ShaggySkin.Font then ShaggySkin.Font(log, size, false) end
	log:SetFontObject(ChatFontNormal)
	-- the game's chat font at the size asked for; then the Diablo font over it (left as it is when that
	-- font cannot be read yet)
	local file, _, flags
	if ChatFontNormal.GetFont then file, _, flags = ChatFontNormal:GetFont() end
	if type(file) == "string" then log:SetFont(file, size, flags) end
	if want then ShaggySkin.Font(log, size, true) end
end
local selected
local shownFor, shownCount = nil, 0   -- what the conversation area holds now
local view = "WHISPERS"      -- the tab: "WHISPERS", or the key of a chat (GUILD, PARTY, RAID, CH2...)
local tabs, tabButtons = {}, {}
local roster = {}

local function Tab() for _, t in ipairs(tabs) do if t.key == view then return t end end end
local Tabs

local function Skin(fs, size) fs.skinSize = size return fs end

-- ------------------------------------------------------------------------------------------------
-- the conversation
-- ------------------------------------------------------------------------------------------------
local function NameText(name)
	if name == SME.MENTIONS then return "Mentions" end
	return name
end

local function LineText(name, line, talk, lastDay)
	local t, dir, text = SME.Split(line)
	local out = {}
	local day = date("%Y-%m-%d", t)
	local dayLine
	if day ~= lastDay then dayLine = "|cff8c7a5a--- " .. date("%A, %B %d", t) .. " ---|r" end
	if SME.DB().stamp then out[#out + 1] = "|cff8c8c8c" .. date("%H:%M", t) .. "|r " end
	text = SME.Linkify(text)
	-- names are links, as in the game's chat: Shift-click one to /who them
	if dir == "i" then
		out[#out + 1] = "|c" .. SME.ClassColor(talk.class) .. "|Hplayer:" .. name .. "|h" .. name .. "|h|r: " .. text
	elseif dir == "o" then
		local me = SME.me
		out[#out + 1] = "|cffb0b0b0" .. (me and ("|Hplayer:" .. me .. "|h" .. me .. "|h") or "You") .. ":|r " .. text
	elseif name == SME.MENTIONS or dir == "n" then
		out[#out + 1] = text
	else
		out[#out + 1] = "|cff999999" .. name .. " " .. text .. "|r"
	end
	return table.concat(out), dir, day, dayLine
end

local function Colour(dir)
	local c = ChatTypeInfo and ChatTypeInfo.WHISPER or { r = 1, g = 0.5, b = 1 }
	if dir == "o" then return 0.82, 0.82, 0.82 end
	if dir == "n" then return c.r, c.g, c.b end
	if dir == "s" then return 0.8, 0.8, 0.7 end
	return c.r, c.g, c.b
end

-- fill the conversation area: from scratch when the person changed, else only what is new
local function ShowChat(force)
	local lines = SME.ChatLines(view)
	local id = "\001" .. view
	if force or shownFor ~= id or #lines < (shownCount or 0) then
		log:Clear()
		shownFor, shownCount = id, 0
		log.lastDay = nil
	end
	local stamp = SME.DB().stamp
	for i = shownCount + 1, #lines do
		local l = lines[i]
		log:AddMessage((stamp and ("|cff8c8c8c" .. date("%H:%M", l[5]) .. "|r ") or "") .. SME.Linkify(SME.WithLevels and SME.WithLevels(l[1]) or l[1]), l[2], l[3], l[4])
	end
	shownCount = #lines
	SME.chatUnread[view] = nil
end

local function ShowTalk(force)
	if not frame then return end
	if view ~= "WHISPERS" then return ShowChat(force) end
	local talk = selected and SME.Talk(selected)
	local lines = talk and talk.lines or {}
	if force or shownFor ~= selected or #lines < (shownCount or 0) then
		log:Clear()
		shownFor, shownCount = selected, 0
		log.lastDay = nil
	end
	for i = shownCount + 1, #lines do
		local text, dir, day, dayLine = LineText(selected, lines[i], talk, log.lastDay)
		if dayLine then log:AddMessage(dayLine, 0.55, 0.48, 0.35) end
		log.lastDay = day
		if SME.WithLevels then text = SME.WithLevels(text) end
		log:AddMessage(text, Colour(dir))
	end
	shownCount = #lines
end

local function Header()
	if not frame then return end
	if view ~= "WHISPERS" then
		local t = Tab()
		head:SetText(t and t.label or "")
		if t and t.kind == "LEFT" then sub:SetText("|cff808080You left this channel. Right-click its tab to join again or to forget it.|r")
		elseif view == "GUILD" then sub:SetText(#roster .. " online. Right-click a name for the menu.")
		elseif roster.here then
			local gm = roster.gms > 0 and (", |cff40c0ff" .. roster.gms .. " GM" .. (roster.gms == 1 and "" or "s") .. " online|r") or ""
			sub:SetText(roster.here .. (roster.lately and " here lately" or " here") .. gm .. ". Right-click a name.")
		elseif view == "PARTY" or view == "RAID" then sub:SetText("Your group. Right-click a name for the menu.")
		else sub:SetText("What is said here since you logged in.") end
		return
	end
	if not selected then
		head:SetText("ShaggyMessenger")
		sub:SetText("Whisper someone, or pick a conversation on the left.")
		return
	end
	if selected == SME.MENTIONS then
		head:SetText("Mentions")
		sub:SetText("Lines in chat with your name or one of your words. Click a name to whisper.")
		return
	end
	local talk = SME.Talk(selected)
	local level = SME.DB().levels and SME.Level and SME.Level(selected)
	head:SetText((level and ("|cff9c8a68[" .. level .. "]|r ") or "") .. "|c" .. SME.ClassColor(talk and talk.class or SME.ClassByName and SME.ClassByName(selected)) .. selected .. "|r")
	if SME.IsTyping(selected) then
		sub:SetText("|cff66ff66" .. selected .. " is typing...|r")
	else
		local has = SME.PeerText(selected)
		sub:SetText(has and ("|cff66ccffhas " .. has .. "|r") or "|cff808080no messenger addon seen|r")
	end
end

-- ------------------------------------------------------------------------------------------------
-- the list of people
-- ------------------------------------------------------------------------------------------------
local people = {}

-- the level before a name: [80]
local function Bracket(name)
	local level = name and SME.DB().levels and SME.Level and SME.Level(name)
	return level and ("|cff9c8a68[" .. level .. "]|r ") or ""
end

-- how much is unread, after the name: in full where there is room for it, else shorter
local ruler
local function Unread(r, label, n)
	if not n or n < 1 then return label end
	if not ruler then
		ruler = Skin(frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight"), 15)
		ruler:Hide()
	end
	local room = LIST_W - 32 - 9 - (r.tag:GetStringWidth() or 0)
	local text
	for _, words in ipairs({ n == 1 and "1 unread message" or n .. " unread messages", n .. " unread", n }) do
		text = label .. " |cffff5040(" .. words .. ")|r"
		ruler:SetText(text)
		if (ruler:GetStringWidth() or 0) <= room then break end
	end
	return text
end

local function List()
	if not frame or not frame:IsShown() then return end
	if view ~= "WHISPERS" then
		-- who is there (guild, party, raid, the channels)
		roster = SME.ChatRoster(view)
		local offset = FauxScrollFrame_GetOffset(scroll) or 0
		for i = 1, ROWS do
			local r, e = rows[i], roster[i + offset]
			r.name, r.member = e and e.name, e
			if e then
				r.text:SetText((e.gm and "|cff40c0ffGM|r " or "") .. Bracket(e.name) .. "|c" .. SME.ClassColor(e.class) .. e.name .. "|r")
				r.tag:SetText(SME.PeerTag(e.name))
				r.count:SetText("")
				r.sel:Hide()
				r:Show()
			else
				r:Hide()
			end
		end
		FauxScrollFrame_Update(scroll, #roster, ROWS, ROW_H)
		return
	end
	people = SME.People()
	-- someone just picked with nothing said yet is listed too
	if selected and selected ~= SME.MENTIONS and not SME.Talk(selected) then tinsert(people, 1, selected) end
	local offset = FauxScrollFrame_GetOffset(scroll) or 0
	for i = 1, ROWS do
		local r, name = rows[i], people[i + offset]
		r.name, r.member = name, nil
		if name then
			local talk = SME.Talk(name)
			local unread = SME.unread[name]
			local label = name == SME.MENTIONS and "|cffffd100Mentions|r" or ("|c" .. SME.ClassColor(talk and talk.class or SME.ClassByName and SME.ClassByName(name)) .. name .. "|r")
			if SME.IsTyping(name) then label = label .. " |cff66ff66...|r" end
			if name ~= SME.MENTIONS then label = Bracket(name) .. label end
			r.tag:SetText(SME.PeerTag(name))
			r.count:SetText("")
			r.text:SetText(Unread(r, label, unread))
			-- (asked for: whom you are looking at, and those you spoke with today, who may still be on)
			if name ~= SME.MENTIONS and SME.WantLevel and (name == selected or talk and talk.last and time() - talk.last < 43200) then SME.WantLevel(name) end
			if name == selected then r.sel:Show() else r.sel:Hide() end
			r:Show()
		else
			r:Hide()
		end
	end
	FauxScrollFrame_Update(scroll, #people, ROWS, ROW_H)
end

local function Button()
	if chatButton then
		local n = SME.UnreadTotal()
		chatButton.count:SetText(n > 0 and n or "")
		chatButton.unread = n > 0
		if n == 0 then chatButton.glow:Hide() end
		if SME.DB().chatButton then chatButton:Show() else chatButton:Hide() end
	end
	if not button then return end
	local n = SME.UnreadTotal()
	-- with the button on the chat window showing the count, the floating one is not needed
	if chatButton and chatButton:IsShown() and chatButton:IsVisible() then n = 0 end
	if n > 0 and SME.DB().button and not (frame and frame:IsShown()) then
		button.text:SetText("SME  " .. n)
		button:Show()
	else
		button:Hide()
	end
end

local function Select(name)
	-- picking a person means the whispers tab
	if view ~= "WHISPERS" then view = "WHISPERS" Tabs() end
	if frame and frame.listTitle then frame.listTitle:SetText("Conversations") end
	if selected and selected ~= name then SME.Typing(selected, false) end
	selected = name
	if name then SME.unread[name] = nil end
	ShowTalk()
	Header()
	List()
	Button()
	Tabs()
	if box then
		if view == "WHISPERS" and (name == SME.MENTIONS or not name) then box:Hide() else box:Show() end
	end
end

-- ------------------------------------------------------------------------------------------------
-- the tabs: Whispers, then guild, party or raid, and the channels you are in
-- ------------------------------------------------------------------------------------------------
local SetView

-- the right-click menu of a channel's tab
local tabMenuFrame
local function TabMenuFrame()
	tabMenuFrame = tabMenuFrame or CreateFrame("Frame", "ShaggyMessengerTabRightMenu", UIParent, "UIDropDownMenuTemplate")
	return tabMenuFrame
end

local function TabMenu(t)
	if not t then return nil end
	if t.kind == "CHANNEL" and t.key == "CH:shaggyaddons" then
		return {
			{ text = t.label, isTitle = true, notCheckable = true },
			{ text = "Put this tab away", notCheckable = true, func = function()
				SME.DB().gamesTab = false
				SME.GamesTab()
				SME.Print("the ShaggyAddons tab is put away. The messenger's settings bring it back.")
				CloseDropDownMenus()
			end },
		}
	elseif t.kind == "CHANNEL" then
		return {
			{ text = t.label, isTitle = true, notCheckable = true },
			{ text = "Leave channel", notCheckable = true, func = function() SME.LeaveChat(t) CloseDropDownMenus() end },
		}
	elseif t.kind == "LEFT" then
		return {
			{ text = t.label .. " (left)", isTitle = true, notCheckable = true },
			{ text = "Join again", notCheckable = true, func = function() SME.JoinChat(t) CloseDropDownMenus() end },
			{ text = "Forget what was said", notCheckable = true, func = function() SME.ForgetChat(t.key) CloseDropDownMenus() end },
		}
	end
	return nil
end

-- the folder tabs: the one in front is part of the page under it, the others stand behind the page's edge
local folders, edge = {}, {}
local ART = [[Interface\AddOns\ShaggyMessenger\media\FolderTab]]
local TAB_TOP, TAB_H, CAP, OVER, SIDE = -8, 26, 23, 12, 17      -- OVER: how far they overlap; SIDE: from a tab's end to its text

local function Shorten(fs, name, tail, room)
	fs:SetText(name .. tail)
	if (fs:GetStringWidth() or 0) <= room then return false end
	local n = #name
	while n > 1 do
		n = n - 1
		-- (never in the middle of a letter with an accent)
		while n > 1 and (name:byte(n + 1) or 0) >= 128 and (name:byte(n + 1) or 0) < 192 do n = n - 1 end
		fs:SetText(name:sub(1, n):gsub("%s+$", "") .. "..." .. tail)
		if (fs:GetStringWidth() or 0) <= room then break end
	end
	return true
end

local function FolderLook(b, over)
	local v = b.front and 0 or 0.5
	for i, t in ipairs(b.art) do
		local u0, u1 = i == 1 and 0 or i == 2 and 56 / 256 or 200 / 256, i == 1 and 56 / 256 or i == 2 and 200 / 256 or 1
		t:SetTexCoord(u0, u1, v + 0.004, v + 0.496)
		local c = (over and not b.front) and 1.0 or b.front and 1 or 0.82
		t:SetVertexColor(c, c, c)
	end
	if b.front then b.text:SetTextColor(1, 0.86, 0.35)
	elseif over then b.text:SetTextColor(1, 1, 1)
	elseif b.tab and b.tab.kind == "LEFT" then b.text:SetTextColor(0.45, 0.45, 0.45)
	else b.text:SetTextColor(0.72, 0.62, 0.46) end
end

local function Folder(i)
	local b = folders[i]
	if b then return b end
	b = CreateFrame("Button", nil, frame)
	b:SetHeight(TAB_H)
	b:SetHitRectInsets(6, 6, 0, 0)
	b.art = {}
	for k = 1, 3 do b.art[k] = b:CreateTexture(nil, "BACKGROUND") b.art[k]:SetTexture(ART) end
	b.art[1]:SetPoint("TOPLEFT") b.art[1]:SetPoint("BOTTOMLEFT") b.art[1]:SetWidth(CAP)
	b.art[3]:SetPoint("TOPRIGHT") b.art[3]:SetPoint("BOTTOMRIGHT") b.art[3]:SetWidth(CAP)
	b.art[2]:SetPoint("TOPLEFT", b.art[1], "TOPRIGHT") b.art[2]:SetPoint("BOTTOMRIGHT", b.art[3], "BOTTOMLEFT")
	b.text = Skin(b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall"), 15)
	b.text:SetPoint("CENTER", 0, -2)
	if ShaggySkin and ShaggySkin.Font then ShaggySkin.Font(b.text, 15, true) end
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(self, mouse)
		if mouse == "RightButton" then
			local list = TabMenu(self.tab)
			if list then EasyMenu(list, TabMenuFrame(), "cursor", 0, 0, "MENU") end
		else
			SetView(self.key)
		end
	end)
	b:SetScript("OnEnter", function(self)
		FolderLook(self, true)
		local t = self.tab
		if not t then return end
		local channel = t.kind == "CHANNEL" or t.kind == "LEFT"
		if not channel and not self.cut then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText((t.target and (t.target .. ". ") or "") .. t.label)
		if channel then
			GameTooltip:AddLine(t.kind == "LEFT" and "You left this channel. Right-click: join it again, or forget what was said."
				or t.key == "CH:shaggyaddons" and "The channel the Shaggy addons share: find someone for a game here. Right-click: put this tab away." or "Right-click: leave this channel.", 1, 1, 1, true)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self) FolderLook(self) GameTooltip:Hide() end)
	folders[i] = b
	return b
end

local function Folders()
	if not edge[1] then
		for k = 1, 2 do
			edge[k] = frame:CreateTexture(nil, "ARTWORK")
			edge[k]:SetTexture(0.62, 0.46, 0.26, 1)
			edge[k]:SetHeight(1)
		end
	end
	-- how wide each would like to be, and the widest any may be so that all fit
	local room = (frame:GetWidth() or 660) - 8 - 60 + OVER * (#tabs - 1)
	local like, sum = {}, 0
	for i, t in ipairs(tabs) do
		local b = Folder(i)
		local n = t.key == "WHISPERS" and SME.UnreadTotal() or (SME.chatUnread and SME.chatUnread[t.key]) or 0
		t.unread = n
		b.key, b.tab = t.key, t
		b.tail = n > 0 and (" |cffff5040" .. n .. "|r") or ""
		b.text:SetText(t.label .. b.tail)
		like[i] = math.ceil(b.text:GetStringWidth() or 40) + SIDE * 2
		sum = sum + like[i]
	end
	local most = 1000
	if sum > room then
		-- the wide ones give way first
		local sorted = {}
		for i, w in ipairs(like) do sorted[i] = w end
		table.sort(sorted)
		local left = room
		for i, w in ipairs(sorted) do
			local each = left / (#sorted - i + 1)
			if w > each then most = math.max(CAP * 2, math.floor(each)) break end
			left = left - w
		end
	end
	local x, level = 8, frame:GetFrameLevel() or 1
	for i, t in ipairs(tabs) do
		local b = folders[i]
		local w = math.min(like[i], most)
		b.front = t.key == view
		b:SetWidth(w)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, TAB_TOP)
		b:SetFrameLevel(level + (b.front and 18 or 2 + #tabs - i))
		b.cut = Shorten(b.text, t.label, b.tail, w - SIDE * 2 + 1)
		b:Show()
		FolderLook(b)
		if b.front then
			-- the page's edge, open under the tab in front
			local y = TAB_TOP - TAB_H + 1
			edge[1]:ClearAllPoints() edge[2]:ClearAllPoints()
			edge[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, y) edge[1]:SetPoint("TOPRIGHT", frame, "TOPLEFT", x + 1, y)
			edge[2]:SetPoint("TOPLEFT", frame, "TOPLEFT", x + w - 1, y) edge[2]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, y)
			edge[1]:Show() edge[2]:Show()
		end
		x = x + w - OVER
	end
	for i = #tabs + 1, #folders do folders[i]:Hide() end
end

Tabs = function()
	if not frame then return end
	-- (Channels.lua is a newer file: after an update it is only there once the game has been restarted)
	tabs = SME.ChatTabs and SME.ChatTabs() or {}
	tinsert(tabs, 1, { key = "WHISPERS", label = "Whispers" })
	-- the chat on show is gone (left the group or the channel): back to the whispers
	if not Tab() then view = "WHISPERS" end
	if SME.DB().folderTabs then
		for _, b in ipairs(tabButtons) do b:Hide() end
		if frame.more then frame.more:Hide() end
		Folders()
		return
	end
	for _, b in ipairs(folders) do b:Hide() end
	for _, e in ipairs(edge) do e:Hide() end
	-- as many tabs as fit in a row; the rest go under a "More" button at the end
	local x, room = 12, frame:GetWidth() - 150
	local over = {}
	for i, t in ipairs(tabs) do
		local b = tabButtons[i]
		if not b then
			b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
			b:SetHeight(20)
			b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			b:SetScript("OnClick", function(self, mouse)
				if mouse == "RightButton" then
					local list = TabMenu(self.tab)
					if list then EasyMenu(list, TabMenuFrame(), "cursor", 0, 0, "MENU") end
				else
					SetView(self.key)
				end
			end)
			b:SetScript("OnEnter", function(self)
				local t = self.tab
				if not t or (t.kind ~= "CHANNEL" and t.kind ~= "LEFT") then return end
				GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
				GameTooltip:SetText(t.label)
				GameTooltip:AddLine(t.kind == "LEFT" and "You left this channel. Right-click: join it again, or forget what was said." or t.key == "CH:shaggyaddons" and "The channel the Shaggy addons share: find someone for a game here. Right-click: put this tab away." or "Right-click: leave this channel.", 1, 1, 1, true)
				GameTooltip:Show()
			end)
			b:SetScript("OnLeave", function() GameTooltip:Hide() end)
			tabButtons[i] = b
			if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, frame) end
		end
		b.key, b.tab = t.key, t
		local n = t.key == "WHISPERS" and SME.UnreadTotal() or (SME.chatUnread and SME.chatUnread[t.key]) or 0
		t.unread = n
		b:SetText((t.kind == "LEFT" and ("|cff808080" .. t.label .. "|r") or t.label) .. (n > 0 and ("  |cffff5040" .. n .. "|r") or ""))
		local w = math.max(52, (b:GetFontString():GetStringWidth() or 40) + 22)
		if #over == 0 and x + w <= room then
			b:SetWidth(w)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -9)
			x = x + w + 3
			if t.key == view then b:LockHighlight() else b:UnlockHighlight() end
			b:Show()
		else
			over[#over + 1] = t
			b:Hide()
		end
	end
	for i = #tabs + 1, #tabButtons do tabButtons[i]:Hide() end
	if not frame.more then
		local m = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		m:SetHeight(20)
		m.menu = CreateFrame("Frame", "ShaggyMessengerTabMenu", UIParent, "UIDropDownMenuTemplate")
		m:SetScript("OnClick", function(self)
			local list = {}
			for _, t in ipairs(self.over or {}) do
				local sub = TabMenu(t)
				list[#list + 1] = { text = (t.kind == "LEFT" and (t.label .. " (left)") or t.label) .. ((t.unread or 0) > 0 and ("  (" .. t.unread .. ")") or ""),
					checked = t.key == view, func = function() SetView(t.key) CloseDropDownMenus() end,
					hasArrow = sub and true or nil, menuList = sub }
			end
			EasyMenu(list, self.menu, self, 0, 0, "MENU")
		end)
		frame.more = m
		if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, frame) end
	end
	local m = frame.more
	m.over = over
	if #over > 0 then
		-- it carries the name of the chat on show when that is one of the hidden ones
		local label, unread = "More (" .. #over .. ")", 0
		local here
		for _, t in ipairs(over) do
			if t.key == view then here = t end
			unread = unread + (t.unread or 0)
		end
		if here then label = here.label .. "  v" end
		m:SetText(label .. (unread > 0 and ("  |cffff5040" .. unread .. "|r") or ""))
		m:SetWidth(math.max(70, (m:GetFontString():GetStringWidth() or 50) + 22))
		m:ClearAllPoints()
		m:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -9)
		if here then m:LockHighlight() else m:UnlockHighlight() end
		m:Show()
	else
		m:Hide()
	end
end

SetView = function(key)
	if view == "WHISPERS" and selected then SME.Typing(selected, false) end
	view = key
	if scroll then FauxScrollFrame_SetOffset(scroll, 0) end
	Tabs()
	if view == "WHISPERS" then
		Select(selected)
	else
		frame.listTitle:SetText(SME.HasRoster and SME.HasRoster(view) and "Who is here" or "")
		ShowTalk(true)
		List()
		Header()
		-- nothing can be said in a channel you have left
		if (Tab() or {}).kind == "LEFT" then box:Hide() else box:Show() box:SetFocus() end
	end
end

function SME.TabsChanged()
	if not frame or not frame:IsShown() then return end
	local was = (Tab() or {}).kind
	Tabs()
	if view ~= "WHISPERS" then
		List() Header()
		-- left or joined again while its tab is open
		local now = (Tab() or {}).kind
		if now ~= was then if now == "LEFT" then box:Hide() else box:Show() end end
	else
		Select(selected)
	end
end

-- levels and classes that came in: the list, and what was said (not while you are reading further up)
-- names: whose. What was said is written anew only when one of them is in it
function SME.LevelsLearned(names)
	if not frame or not frame:IsShown() then return end
	List()
	Header()
	if log.AtBottom and not log:AtBottom() then return end
	local there = false
	if view == "WHISPERS" then
		there = selected == SME.MENTIONS or names[selected or ""] or names[SME.me or ""]
	else
		for _, l in ipairs(SME.ChatLines(view)) do
			local name = l[1]:match("|Hplayer:([^:|]+)")
			if name and names[name] then there = true break end
		end
	end
	if there then ShowTalk(true) end
end

function SME.ChatAdded(key)
	if not frame or not frame:IsShown() then return end
	-- (a tab says how many lines are unread only for the guild, the group and ShaggyGames: the others need no new look)
	if key == view then ShowTalk() elseif (SME.chatUnread[key] or 0) > 0 then Tabs() end
end

-- where the box sends: "WHISPER", name / "GUILD" / "CHANNEL", number (for addons that send from the box)
function SME.Target()
	if not frame or not frame:IsShown() then return nil end
	if view == "WHISPERS" then
		if selected and selected ~= SME.MENTIONS then return "WHISPER", selected end
		return nil
	end
	local t = Tab()
	if t and t.kind ~= "LEFT" then return t.kind, t.target end
end

function SME.RefreshWindow()
	Button()
	if not frame then return end
	LogFont()
	GemLook()
	Tabs()
	-- the one on show was forgotten
	if view == "WHISPERS" and selected and not SME.Talk(selected) and (shownCount or 0) > 0 then selected = nil end
	ShowTalk(true)
	Header()
	List()
	Button()
end

-- ------------------------------------------------------------------------------------------------
-- sending
-- ------------------------------------------------------------------------------------------------
local function Send(text)
	local kind, target = SME.Target()
	if not kind then return end
	text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then return end
	if text:sub(1, 1) == "/" then
		-- a chat command: handed to the game's own chat box
		local eb = ChatFrame1EditBox or ChatFrameEditBox
		if eb then
			eb:SetText(text)
			ChatEdit_SendText(eb)
			eb:SetText("")
		end
		return
	end
	-- a whisper holds 255 letters: longer text goes out in pieces, cut at a space
	while #text > 0 do
		local piece = text
		if #piece > 250 then
			local cut = piece:sub(1, 250):match("^.*()%s") or 250
			piece = text:sub(1, cut)
		end
		SendChatMessage(piece, kind, nil, target)
		text = text:sub(#piece + 1):gsub("^%s+", "")
	end
end

-- ------------------------------------------------------------------------------------------------
-- building it
-- ------------------------------------------------------------------------------------------------
StaticPopupDialogs["SHAGGYMESSENGER_FORGET"] = {
	text = "Forget the conversation with %s?",
	button1 = YES or "Yes", button2 = NO or "No",
	OnAccept = function(self, data) if data then SME.Forget(data) end end,
	timeout = 0, hideOnEscape = 1, whileDead = 1,
}

local PANEL = { bgFile = [[Interface\Buttons\WHITE8X8]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
	edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }

local function SmallButton(parent, text, w, tip, click)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetWidth(w) b:SetHeight(20)
	b:SetText(text)
	b:SetScript("OnClick", click)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(tip, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

-- the window at a size: the list gets as many rows as it has room for, the rest follows by itself
local left, MakeRow
local function Size(w, h)
	local maxW, maxH = UIParent:GetWidth() / (frame:GetScale() or 1), UIParent:GetHeight() / (frame:GetScale() or 1)
	w = floor(math.max(460, math.min(maxW, w or OWN_W)) + 0.5)
	h = floor(math.max(260, math.min(maxH, h or OWN_H)) + 0.5)
	frame:SetWidth(w) frame:SetHeight(h)
	left:SetHeight(h - 95)
	local n = math.max(1, floor((h - 105) / ROW_H))
	local new = false
	for i = #rows + 1, n do rows[i] = MakeRow(i) new = true end
	for i = n + 1, #rows do rows[i]:Hide() end
	ROWS = n
	if new and ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, frame) end
	return w, h
end

local function Create()
	local db = SME.DB()
	frame = CreateFrame("Frame", "ShaggyMessengerFrame", UIParent)
	frame:SetWidth(OWN_W) frame:SetHeight(OWN_H)
	local p = db.pos.window
	if p then frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2]) else frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 75, -60) end
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetBackdrop({ bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
		tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	frame:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if self:GetLeft() then db.pos.window = { floor(self:GetLeft() + 0.5), floor(self:GetTop() + 0.5) } end
	end)
	frame:Hide()
	tinsert(UISpecialFrames, "ShaggyMessengerFrame")

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	local gear = CreateFrame("Button", nil, frame)
	gear:SetWidth(20) gear:SetHeight(20)
	gear:SetPoint("RIGHT", close, "LEFT", -2, 0)
	gear:SetNormalTexture([[Interface\Icons\INV_Misc_Gear_01]])
	gear:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
	gear:SetScript("OnClick", function() if ShaggyMessenger_Options then ShaggyMessenger_Options() end end)
	gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("ShaggyMessenger settings")
		GameTooltip:Show()
	end)
	gear:SetScript("OnLeave", function() GameTooltip:Hide() end)

	-- the people
	left = CreateFrame("Frame", nil, frame)
	left:SetPoint("TOPLEFT", 10, -62)
	left:SetWidth(LIST_W) left:SetHeight(OWN_H - 95)
	left:SetBackdrop(PANEL)
	left:SetBackdropColor(0, 0, 0, 0.5)
	left:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
	local title = Skin(frame:CreateFontString(nil, "ARTWORK", "GameFontNormal"), 17)
	title:SetPoint("BOTTOMLEFT", left, "TOPLEFT", 4, 5)
	title:SetText("Conversations")
	frame.listTitle = title
	scroll = CreateFrame("ScrollFrame", "ShaggyMessengerScroll", left, "FauxScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, -5)
	scroll:SetPoint("BOTTOMRIGHT", -26, 5)
	scroll:SetScript("OnVerticalScroll", function(self, delta) FauxScrollFrame_OnVerticalScroll(self, delta, ROW_H, List) end)
	rows = {}
	MakeRow = function(i)
		local r = CreateFrame("Button", nil, left)
		r:SetHeight(ROW_H)
		r:SetPoint("TOPLEFT", 6, -5 - (i - 1) * ROW_H)
		r:SetPoint("RIGHT", left, "RIGHT", -26, 0)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r:SetHighlightTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]], "ADD")
		r.sel = r:CreateTexture(nil, "BACKGROUND")
		r.sel:SetAllPoints()
		r.sel:SetTexture(1, 0.82, 0.55, 0.16)
		r.sel:Hide()
		r.count = Skin(r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), 14)
		r.count:SetPoint("RIGHT", -2, 0)
		r.tag = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		r.tag:SetPoint("RIGHT", r.count, "LEFT", -3, 0)
		r.text = Skin(r:CreateFontString(nil, "ARTWORK", "GameFontHighlight"), 15)
		r.text:SetPoint("LEFT", 3, 0)
		r.text:SetPoint("RIGHT", r.tag, "LEFT", -3, 0)
		r.text:SetJustifyH("LEFT")
		r.text:SetHeight(ROW_H)
		if r.text.SetWordWrap then r.text:SetWordWrap(false) end
		r:SetScript("OnClick", function(self, mouse)
			if not self.name then return end
			if mouse == "LeftButton" and IsShiftKeyDown() and self.name ~= SME.MENTIONS then Who(self.name) return end
			if self.member then
				-- someone from the guild, group or channel list: the game's own menu for a name
				if mouse == "RightButton" and self.name ~= SME.me and FriendsFrame_ShowDropdown then
					GameTooltip:Hide()
					FriendsFrame_ShowDropdown(self.name, 1)
				end
			elseif mouse == "RightButton" then
				-- Shift + right-click forgets the conversation (it asks first)
				if IsShiftKeyDown() then
					GameTooltip:Hide()
					StaticPopup_Show("SHAGGYMESSENGER_FORGET", NameText(self.name), nil, self.name)
				elseif self.name ~= SME.MENTIONS and self.name ~= SME.me and FriendsFrame_ShowDropdown then
					GameTooltip:Hide()
					FriendsFrame_ShowDropdown(self.name, 1)
				end
			else
				Select(self.name)
				if box:IsShown() then box:SetFocus() end
			end
		end)
		r:SetScript("OnEnter", function(self)
			if not self.name then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
			GameTooltip:SetText(NameText(self.name))
			if self.member then
				if self.member.note and self.member.note ~= "" then GameTooltip:AddLine(self.member.note, 0.7, 0.7, 0.7) end
				local runs = SME.PeerText(self.name)
				if runs then GameTooltip:AddLine("Runs " .. runs, 0.4, 0.8, 1) end
				GameTooltip:AddLine("Right-click: whisper, invite, ignore. Shift-click: who is that.", 0.6, 0.6, 0.6)
				GameTooltip:Show()
				return
			end
			local talk = SME.Talk(self.name)
			if talk and talk.last then GameTooltip:AddLine("Last line: " .. date("%b %d, %H:%M", talk.last), 0.7, 0.7, 0.7) end
			local has = SME.PeerText(self.name)
			if has then GameTooltip:AddLine("Runs " .. has, 0.4, 0.8, 1) end
			GameTooltip:AddLine("Right-click: invite, ignore. Shift-click: who is that.", 0.6, 0.6, 0.6)
			GameTooltip:AddLine("Shift + right-click: forget this conversation (it asks first).", 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return r
	end

	-- the conversation
	head = Skin(frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge"), 19)
	head:SetPoint("TOPLEFT", left, "TOPRIGHT", 10, 26)
	sub = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	sub.skinSize = 13
	sub:SetPoint("LEFT", head, "RIGHT", 10, -1)
	sub:SetPoint("RIGHT", gear, "LEFT", -6, 0)
	sub:SetJustifyH("LEFT")
	if sub.SetWordWrap then sub:SetWordWrap(false) end

	local right = CreateFrame("Frame", nil, frame)
	right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
	right:SetPoint("RIGHT", frame, "RIGHT", -10, 0)
	right:SetPoint("BOTTOM", left, "BOTTOM", 0, 28)
	right:SetBackdrop(PANEL)
	right:SetBackdropColor(0, 0, 0, 0.5)
	right:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)

	log = CreateFrame("ScrollingMessageFrame", "ShaggyMessengerLog", right)
	log.shaggyNoDress = true   -- the skin leaves it alone: its font is a setting (LogFont below)
	log:SetPoint("TOPLEFT", 8, -8)
	log:SetPoint("BOTTOMRIGHT", -8, 8)
	log:SetFontObject(ChatFontNormal)
	LogFont()
	log:SetJustifyH("LEFT")
	log:SetFading(false)
	log:SetMaxLines(600)
	log:EnableMouseWheel(true)
	if log.SetHyperlinksEnabled then pcall(log.SetHyperlinksEnabled, log, true) end
	log:SetScript("OnMouseWheel", function(self, delta)
		if IsControlKeyDown() then
			if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
		else
			for _ = 1, IsShiftKeyDown() and 10 or 3 do if delta > 0 then self:ScrollUp() else self:ScrollDown() end end
		end
	end)
	log:SetScript("OnHyperlinkClick", function(self, link, text, mouse)
		-- Shift-click a name: who is that (as the game's chat does)
		local name = link:match("^player:([^:]+)")
		if name and mouse == "LeftButton" and IsShiftKeyDown() then Who(name) return end
		SetItemRef(link, text, mouse)
	end)
	log:SetScript("OnHyperlinkEnter", function(self, link)
		local kind = link:match("^(%a+):")
		if kind == "item" or kind == "spell" or kind == "enchant" or kind == "quest" or kind == "achievement" or kind == "talent" or kind == "glyph" then
			GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
			GameTooltip:SetHyperlink(link)
			GameTooltip:Show()
		end
	end)
	log:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)

	-- the box to type in
	box = CreateFrame("EditBox", "ShaggyMessengerBox", frame, "InputBoxTemplate")
	box:SetPoint("TOPLEFT", right, "BOTTOMLEFT", 8, -4)
	box:SetPoint("TOPRIGHT", right, "BOTTOMRIGHT", -2, -4)
	box:SetHeight(22)
	box:SetAutoFocus(false)
	box:SetMaxLetters(1000)
	box:SetFontObject(ChatFontNormal)
	box.skinSize = 13
	if box.SetHistoryLines then box:SetHistoryLines(30) end
	if box.SetAltArrowKeyMode then box:SetAltArrowKeyMode(false) end
	box:SetScript("OnEnterPressed", function(self)
		local text = self:GetText()
		if text ~= "" and self.AddHistoryLine then self:AddHistoryLine(text) end
		self:SetText("")
		Send(text)
	end)
	box:SetScript("OnEscapePressed", function(self)
		if selected then SME.Typing(selected, false) end
		self:ClearFocus()
	end)
	box:SetScript("OnTextChanged", function(self, user)
		if not user or not selected or view ~= "WHISPERS" then return end
		local text = self:GetText()
		SME.Typing(selected, text ~= "" and text:sub(1, 1) ~= "/")
	end)
	-- (the letter of the key that opened the window is not typed: see SME.Reply)
	box:SetScript("OnChar", function(self)
		local was = self.before
		if not was then return end
		self.before = nil
		self:SetText(was)
		if was == "" and selected then SME.Typing(selected, false) end
	end)
	box:SetScript("OnTabPressed", function()
		if view ~= "WHISPERS" then
			-- in a chat tab: on to the next tab
			local at = 1
			for i, t in ipairs(tabs) do if t.key == view then at = i end end
			SetView(tabs[at % #tabs + 1].key)
			return
		end
		-- next person: one with unread lines first
		if #people == 0 then return end
		local at = 0
		for i, n in ipairs(people) do if n == selected then at = i end end
		for step = 1, #people do
			local n = people[(at + step - 1) % #people + 1]
			if SME.unread[n] and SME.unread[n] > 0 then Select(n) return end
		end
		Select(people[at % #people + 1])
	end)

	-- The chat gem, a small one at the bottom of the window, right of the buttons under the list: a stone in a
	-- medallion, to click. It lights up or goes dark and says so in the window, as chat gems do.
	-- media\GemRing.tga holds it twice, drawn bigger than it is shown: lit (left half of the file) and dark (right).
	gem = CreateFrame("Button", "ShaggyMessengerGem", frame)
	gem.shaggyNoDress = true
	gem:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
	gem:SetWidth(12) gem:SetHeight(12)
	gem:SetPoint("CENTER", frame, "BOTTOMLEFT", LIST_W + 16, 46)      -- (between the list and the box to type in)
	do local db = SME.DB() db.gemX, db.gemY, db.gemSize = nil, nil, nil end      -- (left over from placing it by hand)
	gem.mount = gem:CreateTexture(nil, "ARTWORK")
	gem.mount:SetAllPoints()
	gem.mount:SetTexture([[Interface\AddOns\ShaggyMessenger\media\GemRing]])
	gem:SetScript("OnClick", function()
		local db = SME.DB()
		db.gem = not db.gem
		GemLook()
		local text = db.gem and "Gem Activated" or "Gem Deactivated"
		-- once in a long while: 1 in 200 the secret one, 1 in 50 a perfect one
		if db.gem then
			local roll = math.random(200)
			if roll == 1 then text = "Secret Gem Activated - MOO"
			elseif roll <= 5 then text = "Perfect Gem Activated" end
		end
		if log then log:AddMessage(text, 0.78, 0.47, 1) end
		if PlaySound then PlaySound(db.gem and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff") end
	end)
	GemLook()

	-- buttons along the bottom left, under the list
	local invite = SmallButton(frame, "Invite", 58, "Invite this person to your group.", function()
		if view == "WHISPERS" and selected and selected ~= SME.MENTIONS then InviteUnit(selected) end
	end)
	invite:SetPoint("TOPLEFT", left, "BOTTOMLEFT", 0, -5)
	local copy = SmallButton(frame, "Copy", 52, "This conversation in a box, to select and copy.", function()
		if view ~= "WHISPERS" then
			local out = {}
			for _, l in ipairs(SME.ChatLines(view)) do out[#out + 1] = date("%H:%M", l[5]) .. "  " .. SME.Plain(l[1]) end
			if #out > 0 then SME.Copy(table.concat(out, "\n"), (Tab() or {}).label or "Chat") end
			return
		end
		local talk = selected and SME.Talk(selected)
		if not talk or #talk.lines == 0 then return end
		local out = {}
		for _, line in ipairs(talk.lines) do
			local t, dir, text = SME.Split(line)
			local who = dir == "i" and selected or dir == "o" and (SME.me or "You") or NameText(selected)
			out[#out + 1] = date("%Y-%m-%d %H:%M", t) .. "  " .. ((selected == SME.MENTIONS or dir == "n") and "" or (who .. ": ")) .. SME.Plain(text)
		end
		SME.Copy(table.concat(out, "\n"), NameText(selected))
	end)
	copy:SetPoint("LEFT", invite, "RIGHT", 3, 0)

	-- the corner to pull: any size, the top left corner stays where it is. Right-click: the size it came with
	local grip = CreateFrame("Button", nil, frame)
	frame.grip = grip
	grip:SetWidth(16) grip:SetHeight(16)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 20)
	grip:SetNormalTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]])
	grip:SetHighlightTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]])
	grip:SetPushedTexture([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]])
	local function Cursor()
		local scale = frame:GetEffectiveScale() or 1
		local cx, cy = GetCursorPosition()
		return cx / scale, cy / scale
	end
	local function Hold()
		local x, top = frame:GetLeft(), frame:GetTop()
		if not (x and top) then return false end
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, top)
		return true
	end
	local function Again()
		if view == "WHISPERS" and scroll then FauxScrollFrame_SetOffset(scroll, math.max(0, math.min(FauxScrollFrame_GetOffset(scroll) or 0, #people - ROWS))) end
		Tabs()
		List()
	end
	local function Let(self)
		if not self.from then return end
		self.from = nil
		self:SetScript("OnUpdate", nil)
		-- (what was said is laid out anew for the new width)
		ShowTalk(true)
	end
	grip:SetScript("OnMouseDown", function(self, mouse)
		if mouse ~= "LeftButton" or not Hold() then return end
		local cx, cy = Cursor()
		self.from = { frame:GetWidth() - cx, frame:GetHeight() + cy }
		self:SetScript("OnUpdate", function(me)
			local x, y = Cursor()
			local w, h = me.from[1] + x, me.from[2] - y
			if w == me.w and h == me.h then return end
			me.w, me.h = w, h
			db.size = { Size(w, h) }
			Again()
		end)
	end)
	grip:SetScript("OnMouseUp", function(self, mouse)
		if mouse == "RightButton" and Hold() then
			db.size = nil
			Size()
			Again()
			ShowTalk(true)
		end
		Let(self)
	end)
	grip:SetScript("OnHide", Let)
	grip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Drag to make the window any size")
		GameTooltip:AddLine("Right-click: the size it came with.", 1, 1, 1)
		GameTooltip:Show()
	end)
	grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Size(type(db.size) == "table" and db.size[1], type(db.size) == "table" and db.size[2])

	frame:SetScript("OnShow", function()
		Tabs()
		if view ~= "WHISPERS" then SetView(view) return end
		if not selected then
			-- the first one with something unread, else the newest
			local list = SME.People()
			for _, n in ipairs(list) do if SME.unread[n] and SME.unread[n] > 0 then selected = n break end end
			selected = selected or list[1]
		end
		Select(selected)
	end)
	frame:SetScript("OnHide", function()
		if selected then SME.Typing(selected, false) end
		Button()
	end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, frame) end
end

-- ------------------------------------------------------------------------------------------------
-- the unread button
-- ------------------------------------------------------------------------------------------------
local function CreateButton()
	local db = SME.DB()
	button = CreateFrame("Button", "ShaggyMessengerButton", UIParent, "UIPanelButtonTemplate")
	button:SetWidth(86) button:SetHeight(24)
	local p = db.pos.button
	if p then button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2]) else button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 260) end
	button:SetFrameStrata("HIGH")
	button:SetClampedToScreen(true)
	button:SetMovable(true)
	button:RegisterForDrag("LeftButton")
	button:RegisterForClicks("LeftButtonUp")
	button:SetScript("OnDragStart", button.StartMoving)
	button:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if self:GetLeft() then db.pos.button = { floor(self:GetLeft() + 0.5), floor(self:GetTop() + 0.5) } end
	end)
	button.text = button:GetFontString()
	button:SetText("SME")
	button:SetScript("OnClick", function()
		if not frame then Create() end
		selected = nil
		for _, n in ipairs(SME.People()) do if SME.unread[n] and SME.unread[n] > 0 then selected = n break end end
		frame:Show()
		Select(selected or SME.People()[1])
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Unread")
		for n, c in pairs(SME.unread) do
			if c > 0 then GameTooltip:AddDoubleLine(NameText(n), c, 1, 1, 1, 1, 0.4, 0.3) end
		end
		GameTooltip:AddLine("Click to read. Drag to move.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- it breathes while something is unread
	button.t = 0
	button:SetScript("OnUpdate", function(self, e)
		self.t = self.t + e
		self:SetAlpha(0.65 + 0.35 * math.abs(math.sin(self.t * 2.5)))
	end)
	button:Hide()
	if ShaggySkin and ShaggySkin.Apply then pcall(ShaggySkin.Apply, nil, "button", button, true) end
end

-- ------------------------------------------------------------------------------------------------
-- the button on the chat window: above the chat menu button (the speech bubble)
-- ------------------------------------------------------------------------------------------------
local function CreateChatButton()
	local menu = ChatFrameMenuButton
	if not menu then return end
	local b = CreateFrame("Button", "ShaggyMessengerChatButton", menu:GetParent() or UIParent)
	b:SetWidth(menu:GetWidth() or 32) b:SetHeight(menu:GetHeight() or 32)
	b:SetPoint("BOTTOM", menu, "TOP", 0, 0)
	b:SetFrameStrata(menu:GetFrameStrata())
	b:SetFrameLevel(menu:GetFrameLevel())
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- the same round button as the chat menu's, in the colour of whispers
	b:SetNormalTexture([[Interface\ChatFrame\UI-ChatIcon-Chat-Up]])
	b:SetPushedTexture([[Interface\ChatFrame\UI-ChatIcon-Chat-Down]])
	b:SetHighlightTexture([[Interface\Buttons\UI-Common-MouseHilight]], "ADD")
	local c = ChatTypeInfo and ChatTypeInfo.WHISPER or { r = 1, g = 0.5, b = 1 }
	for _, t in ipairs({ b:GetNormalTexture(), b:GetPushedTexture() }) do t:SetVertexColor(c.r, c.g, c.b) end
	b.glow = b:CreateTexture(nil, "OVERLAY")
	b.glow:SetTexture([[Interface\Buttons\UI-Common-MouseHilight]])
	b.glow:SetBlendMode("ADD")
	b.glow:SetAllPoints()
	b.glow:Hide()
	b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.count:SetPoint("BOTTOMRIGHT", -3, 4)
	b.count:SetTextColor(1, 0.3, 0.25)
	b:SetScript("OnClick", function(self, mouse)
		if mouse == "RightButton" then
			if ShaggyMessenger_Options then ShaggyMessenger_Options() end
		elseif self.unread and not (frame and frame:IsShown()) then
			-- straight to what is unread
			if not frame then Create() end
			selected = nil
			for _, n in ipairs(SME.People()) do if SME.unread[n] and SME.unread[n] > 0 then selected = n break end end
			frame:Show()
			Select(selected or SME.People()[1])
		else
			ShaggyMessenger_Toggle()
		end
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("ShaggyMessenger")
		local any
		for n, c in pairs(SME.unread) do
			if c > 0 then any = true GameTooltip:AddDoubleLine(NameText(n), c .. " unread", 1, 1, 1, 1, 0.4, 0.3) end
		end
		GameTooltip:AddLine(any and "Click: read them." or "Click: open or close the messenger (/sme).", 1, 1, 1)
		GameTooltip:AddLine("Right-click: settings.", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- it glows on and off while something is unread
	b.t = 0
	b:SetScript("OnUpdate", function(self, e)
		if not self.unread then return end
		self.t = self.t + e
		self.glow:Show()
		self.glow:SetAlpha(math.abs(math.sin(self.t * 3)))
	end)
	chatButton = b
end

-- ------------------------------------------------------------------------------------------------
-- what the rest calls
-- ------------------------------------------------------------------------------------------------
-- whose conversation is open (for addons that send from the messenger's box, such as ShaggyTranslate)
function SME.Selected()
	if frame and frame:IsShown() and view == "WHISPERS" and selected and selected ~= SME.MENTIONS then return selected end
	return nil
end

-- open the messenger on a person (with the cursor in the box when focus is set)
function SME.Open(name, focus)
	if not frame then Create() end
	if name then selected = name end
	frame:Show()
	Select(selected)
	if focus and box:IsShown() then box:SetFocus() end
end

-- Opened with a key (R): the cursor goes into the box while the key is still being handled, so the game types its
-- letter there too. That letter is taken out again; what was in the box stays. Only for the next two frames: what you
-- type yourself is left alone.
local keyGone = CreateFrame("Frame")
keyGone:Hide()
keyGone:SetScript("OnUpdate", function(self)
	self.frames = self.frames + 1
	if self.frames > 2 then self:Hide() if box then box.before = nil end end
end)
function SME.Reply(name)
	SME.Open(name, true)
	if not box:IsShown() then return end
	box.before = box:GetText() or ""
	keyGone.frames = 0
	keyGone:Show()
end

function ShaggyMessenger_Toggle()
	if not frame then Create() end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end

-- a line was added somewhere
function SME.LineAdded(name, dir)
	local open = frame and frame:IsShown()
	if open and name == selected and view == "WHISPERS" then
		ShowTalk()
		List()
	else
		-- your own lines and notes under a line (a translation) are not news
		if dir ~= "o" and dir ~= "n" then SME.unread[name] = (SME.unread[name] or 0) + 1 end
		if open then List() Tabs() end
	end
	Button()
end

-- a whisper came in: the window opens on it, unless it is busy with someone else or you are fighting
function SME.Incoming(name)
	local db = SME.DB()
	if frame and frame:IsShown() then return end
	if db.popup and (db.popupCombat or not InCombatLockdown()) then
		if not frame then Create() end
		selected = name
		frame:Show()
		Select(name)
	end
end

-- someone's addon or typing changed
function SME.NetChanged(name)
	if not frame or not frame:IsShown() then return end
	if name == selected and view == "WHISPERS" then Header() end
	List()
end

tinsert(SME.onLogin, function()
	CreateButton()
	CreateChatButton()
	Button()
	-- R (reply) and "whisper" on a name open the messenger
	local origReply, origTell = ChatFrame_ReplyTell, ChatFrame_SendTell
	function ChatFrame_ReplyTell(chatFrame, ...)
		if SME.messengerOn and SME.DB().takeReply and SME.lastFrom then
			SME.Reply(SME.lastFrom)
		else
			return origReply(chatFrame, ...)
		end
	end
	function ChatFrame_SendTell(name, chatFrame, ...)
		local n = SME.Name(name)
		if SME.messengerOn and SME.DB().takeReply and n then
			SME.Open(n, true)
		else
			return origTell(name, chatFrame, ...)
		end
	end
	-- Shift-click links go into the messenger's box while you are typing there
	local origInsert = ChatEdit_InsertLink
	function ChatEdit_InsertLink(text, ...)
		if box and text and box:IsVisible() and box:HasFocus() then
			box:Insert(text)
			return true
		end
		return origInsert(text, ...)
	end
	-- typing a whisper in the game's own chat box counts as typing too
	if ChatEdit_OnTextChanged then
		hooksecurefunc("ChatEdit_OnTextChanged", function(self, user)
			if not user or not self.GetAttribute then return end
			if self:GetAttribute("chatType") ~= "WHISPER" then return end
			local target = SME.Name(self:GetAttribute("tellTarget"))
			if not target then return end
			local text = self:GetText() or ""
			SME.Typing(target, text ~= "" and text:sub(1, 1) ~= "/")
		end)
	end
end)

-- Esc in the box leaves the box first; the window closes on the next Esc (the game closes it: UISpecialFrames)
