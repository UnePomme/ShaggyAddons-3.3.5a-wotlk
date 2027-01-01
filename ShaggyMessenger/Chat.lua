--[[
	ShaggyMessenger: the chat windows.
	  Timestamps      the time in front of every line
	  Short channels  [Guild] -> [G], [Party] -> [P], [2. Trade - City] -> [2] ...
	  Links           web addresses become links: click one to get it in a box to copy
	  Copy            a small button at the top of each chat window: its text in a box to copy
	  Class colours   names in chat in the colour of their class
	  Sticky          the chat box stays on the channel you last used (also whispers and numbered channels)
	  Arrow keys      left / right move in the chat box without holding Alt
	  Tab             on an empty chat box: next channel (Shift-Tab: previous). Ctrl-Tab with text typed
	  Wheel           scrolls the chat; Shift: a page, Ctrl: to the top or the bottom
	  Repeats         the same line from the same person in a public channel is hidden for a while
	  Kept            the last 150 lines of each chat window come back after a /reload
	Each has its own tick in the settings. Most apply at once; a few (said there) after a /reload.
]]
local SME = ShaggyMessenger
if not SME or SME.Linkify then return end

-- ------------------------------------------------------------------------------------------------
-- links to web addresses (used by the chat windows and by the messenger)
-- ------------------------------------------------------------------------------------------------
local URL_PATTERNS = {
	"(%a[%w+.-]+://[%w%-%._~:/%?#%[%]@!%$&'%*%+,;=%%]+)",                -- http://..., https://..., ts3server://...
	"(www%.[%w%-]+%.[%w%-%._~:/%?#%[%]@!%$&'%*%+,;=%%]+)",              -- www.site.com/...
	"([%w%-%.]+%.gg/[%w%-%._~/%?=&%%]+)",                               -- discord.gg/abc
	"([%w%-%._]+@[%w%-]+%.[%w%-%.]+)",                                  -- mail addresses
}

local function Link(url)
	return "|cff66bbff|Hsmeurl:" .. url .. "|h[" .. url .. "]|h|r"
end

-- one word: the first kind of address found in it becomes a link (what is around it in the word stays)
local function Word(word)
	-- a colour code stuck to the front of the word is not part of the address
	local from = 1
	local _, ce = word:find("^.*|c%x%x%x%x%x%x%x%x")
	if ce then from = ce + 1 end
	for _, p in ipairs(URL_PATTERNS) do
		local s, e = word:find(p, from)
		if s then
			local url = word:sub(s, e):gsub("[%.,;:!%?%)%]'\"]+$", "")
			if #url > 4 then return word:sub(1, s - 1) .. Link(url) .. word:sub(s + #url) end
		end
	end
end

function SME.Linkify(text)
	if not text or not text:find("[%./@]") then return text end
	-- what is inside existing links is left alone: the pieces between them are worked on
	local out, pos = {}, 1
	while true do
		local s, e = text:find("|H.-|h.-|h", pos)
		local piece = text:sub(pos, s and s - 1 or -1)
		if piece:find("[%./@]") then piece = piece:gsub("%S+", Word) end
		out[#out + 1] = piece
		if not s then break end
		out[#out + 1] = text:sub(s, e)
		pos = e + 1
	end
	return table.concat(out)
end

-- a click on one of those links
local origSetItemRef = SetItemRef
function SetItemRef(link, text, button, ...)
	if type(link) == "string" and link:sub(1, 7) == "smeurl:" then
		SME.Copy(link:sub(8), "Link")
		return
	end
	return origSetItemRef(link, text, button, ...)
end

-- ------------------------------------------------------------------------------------------------
-- the menu of a player's name (right-click, in the chat, this window or the friends list): "Guild Invite" as well, when
-- your rank may invite and the player is not in your guild already. The game's list of what the menu has is left as it
-- is (an addon's change to it would cost the menu its protected entries): the line is put in when the menu is made.
-- ------------------------------------------------------------------------------------------------
local function InMyGuild(name)
	for i = 1, GetNumGuildMembers(true) or 0 do
		if GetGuildRosterInfo(i) == name then return true end
	end
	return false
end
local function GuildLine(menu, which)
	if which ~= "FRIEND" or UIDROPDOWNMENU_MENU_LEVEL ~= 1 then return end
	local name = menu and menu.name
	-- (someone from another realm, in a battleground, cannot be invited)
	if not name or name == UnitName("player") or menu.server and menu.server ~= "" then return end
	if not IsInGuild() or not CanGuildInvite() or InMyGuild(name) then return end
	local list = DropDownList1
	local last = _G["DropDownList1Button" .. (list.numButtons or 0)]
	local cancel = last and last.value == "CANCEL"
	-- (in the place of Cancel, which comes after it again)
	if cancel then list.numButtons = list.numButtons - 1 end
	local info = UIDropDownMenu_CreateInfo()
	info.text, info.value, info.owner, info.notCheckable = "Guild Invite", "SHAGGY_GUILD_INVITE", which, 1
	info.func = function() GuildInvite(name) end
	UIDropDownMenu_AddButton(info, 1)
	if cancel then
		info = UIDropDownMenu_CreateInfo()
		info.text, info.value, info.owner, info.notCheckable = CANCEL, "CANCEL", which, 1
		info.func = function() CloseDropDownMenus() end
		UIDropDownMenu_AddButton(info, 1)
	end
end
if UnitPopup_ShowMenu then hooksecurefunc("UnitPopup_ShowMenu", GuildLine) end

-- ------------------------------------------------------------------------------------------------
-- what is done to every line a chat window shows
-- ------------------------------------------------------------------------------------------------
local SHORT = { GUILD = "G", OFFICER = "O", PARTY = "P", PARTY_LEADER = "PL", RAID = "R", RAID_LEADER = "RL", RAID_WARNING = "RW",
	BATTLEGROUND = "BG", BATTLEGROUND_LEADER = "BGL" }

local function Shorten(text)
	-- (only what somebody says there: "Joined Channel: [1. General]" and the like keep the name, or they say nothing)
	if not text:find("|Hplayer:", 1, true) then return text end
	return (text:gsub("|Hchannel:([^|]+)|h%[([^%]]+)%]|h", function(kind, label)
		local num = label:match("^(%d+)%.")
		local short = num or SHORT[kind:upper()]
		if not short then return nil end
		return "|Hchannel:" .. kind .. "|h[" .. short .. "]|h"
	end))
end

local buffers = {}   -- chat window -> { lines }, for Copy
local KEEP = 400

local function Hook(cf)
	if not cf or cf.smeHooked or cf == COMBATLOG then return end
	cf.smeHooked = true
	buffers[cf] = {}
	local add = cf.AddMessage
	cf.smeAdd = add
	cf.AddMessage = function(self, text, r, g, b, ...)
		if SME.chatOn and type(text) == "string" and text ~= "" then
			local db = SME.DB()
			-- The game marks its staff with a small picture before the name. A picture inside a line of chat puts the
			-- letters after it between two points of the screen, and they are drawn with specks: the mark is written
			-- as a word instead.
			if text:find("ChatIcon-Blizz", 1, true) then
				text = text:gsub("|T[^|]-ChatIcon%-Blizz[^|]-|t ?", "|cff00b4ff<GM>|r ")
			end
			if SME.WithLevels then text = SME.WithLevels(text, true) end
			if db.shortChannels then text = Shorten(text) end
			if db.urls then text = SME.Linkify(text) end
			if db.timestamps then text = "|cff8c8c8c" .. date(db.stampFormat or "%H:%M") .. "|r " .. text end
			local buf = buffers[self]
			buf[#buf + 1] = { text, r, g, b }
			if #buf > KEEP + 50 then for _ = 1, #buf - KEEP do tremove(buf, 1) end end
		end
		return add(self, text, r, g, b, ...)
	end
end

-- ------------------------------------------------------------------------------------------------
-- the copy button on each chat window
-- ------------------------------------------------------------------------------------------------
local function CopyButton(cf)
	if cf.smeCopy then return cf.smeCopy end
	local b = CreateFrame("Button", nil, cf)
	b:SetWidth(18) b:SetHeight(18)
	b:SetPoint("TOPRIGHT", cf, "TOPRIGHT", -2, -2)
	b:SetNormalTexture([[Interface\Buttons\UI-GuildButton-PublicNote-Up]])
	b:SetHighlightTexture([[Interface\Buttons\UI-GuildButton-PublicNote-Up]], "ADD")
	b:SetAlpha(0.35)
	b:SetScript("OnEnter", function(self)
		self:SetAlpha(1)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
		GameTooltip:SetText("Copy this chat window")
		GameTooltip:AddLine("Its last lines in a box, to select and copy.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self) self:SetAlpha(0.35) GameTooltip:Hide() end)
	b:SetScript("OnClick", function()
		local buf = buffers[cf] or {}
		if #buf == 0 then SME.Print("nothing in this chat window yet (since you logged in).") return end
		local out = {}
		for i = math.max(1, #buf - 199), #buf do out[#out + 1] = SME.Plain(buf[i][1]) end
		SME.Copy(table.concat(out, "\n"), "Chat: last " .. #out .. " lines")
	end)
	cf.smeCopy = b
	return b
end

-- ------------------------------------------------------------------------------------------------
-- Tab: next channel
-- ------------------------------------------------------------------------------------------------
local function Channels()
	local list = {}
	local function add(t, target) list[#list + 1] = { t = t, target = target } end
	local _, where = IsInInstance()
	local raid = GetNumRaidMembers() > 0
	add("SAY")
	if raid or GetNumPartyMembers() > 0 then add("PARTY") end
	if raid and where ~= "pvp" then add("RAID") end
	if where == "pvp" then add("BATTLEGROUND") end
	if IsInGuild() then
		add("GUILD")
		if CanEditOfficerNote and CanEditOfficerNote() then add("OFFICER") end
	end
	local ch = { GetChannelList() }
	for i = 1, #ch, 2 do
		-- (not a channel an addon keeps for itself)
		local name = tostring(ch[i + 1]):lower()
		if tonumber(ch[i]) and name ~= "shaggygames" and name ~= "shaggydata" and name ~= "shaggyaddons" then add("CHANNEL", tonumber(ch[i])) end
	end
	return list
end

local function Cycle(box, back)
	local list = Channels()
	local n = #list
	if n == 0 then return end
	local cur = box:GetAttribute("chatType")
	local idx
	for i, c in ipairs(list) do
		if c.t == cur and (c.t ~= "CHANNEL" or tonumber(box:GetAttribute("channelTarget")) == c.target) then idx = i break end
	end
	if idx then idx = back and ((idx - 2) % n + 1) or (idx % n + 1) else idx = back and n or 1 end
	local c = list[idx]
	box:SetAttribute("chatType", c.t)
	if c.t == "CHANNEL" then box:SetAttribute("channelTarget", c.target) end
	ChatEdit_UpdateHeader(box)
end

-- the game asks ChatEdit_CustomTabPressed first (it is there for addons); true means "done"
local origTab = ChatEdit_CustomTabPressed
function ChatEdit_CustomTabPressed(self, ...)
	if SME.chatOn and SME.DB().tabCycle then
		local box = (type(self) == "table" and self.GetText and self) or (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow())
		if box and box.GetAttribute then
			local text = box:GetText() or ""
			if (text == "" or IsControlKeyDown()) and text:sub(1, 1) ~= "/" then
				Cycle(box, IsShiftKeyDown())
				return true
			end
		end
	end
	if origTab then return origTab(self, ...) end
end

-- ------------------------------------------------------------------------------------------------
-- the same line again in a public channel
-- ------------------------------------------------------------------------------------------------
local said = {}       -- "author\ntext" -> when
local verdict = {}    -- line id -> hide (the game asks once per chat window)
local sweep = 0

local function Repeats(self, event, msg, author, ...)
	if not SME.chatOn or not SME.DB().duplicates or not author or author == SME.me then return false end
	local id = select(9, ...)
	if id and verdict[id] ~= nil then return verdict[id] end
	local now = GetTime()
	local key = author .. "\n" .. (msg or ""):lower():gsub("%s+", " ")
	local last = said[key]
	local hide = last and now - last < (SME.DB().duplicateTime or 45) or false
	said[key] = now
	if id then verdict[id] = hide end
	if now - sweep > 120 then
		sweep = now
		for k, t in pairs(said) do if now - t > 300 then said[k] = nil end end
		local n = 0
		for _ in pairs(verdict) do n = n + 1 end
		if n > 2000 then wipe(verdict) end
	end
	return hide
end

-- ------------------------------------------------------------------------------------------------
-- settings put to work (at login, and again when one is changed)
-- ------------------------------------------------------------------------------------------------
local STICKY = { "SAY", "PARTY", "RAID", "GUILD", "OFFICER", "WHISPER", "CHANNEL", "BATTLEGROUND", "RAID_WARNING" }
local COLORED = { "SAY", "YELL", "EMOTE", "GUILD", "OFFICER", "WHISPER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER",
	"RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "ACHIEVEMENT", "GUILD_ACHIEVEMENT" }
local stickyWas = {}

local function Wheel(self, delta)
	if not (SME.chatOn and SME.DB().wheel) then
		-- switched off since: the game's own scrolling
		if FloatingChatFrame_OnMouseScroll then FloatingChatFrame_OnMouseScroll(self, delta) end
		return
	end
	if IsControlKeyDown() then
		if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
	elseif IsShiftKeyDown() then
		if delta > 0 then self:PageUp() else self:PageDown() end
	else
		for _ = 1, 3 do if delta > 0 then self:ScrollUp() else self:ScrollDown() end end
	end
end

function SME.ApplyChat()
	local db = SME.DB()
	local on = SME.chatOn
	for i = 1, tonumber(NUM_CHAT_WINDOWS) or 10 do
		local cf = _G["ChatFrame" .. i]
		if cf then
			if on then Hook(cf) end
			if cf.smeHooked then
				local b = CopyButton(cf)
				if on and db.copyButton then b:Show() else b:Hide() end
			end
			if on and db.wheel and not cf.smeWheel then
				cf.smeWheel = true
				cf:EnableMouseWheel(true)
				cf:SetScript("OnMouseWheel", Wheel)
			end
			local box = _G["ChatFrame" .. i .. "EditBox"]
			if box and box.SetAltArrowKeyMode then box:SetAltArrowKeyMode(not (on and db.arrows)) end
		end
	end
	if ChatFrameEditBox and ChatFrameEditBox.SetAltArrowKeyMode then ChatFrameEditBox:SetAltArrowKeyMode(not (on and db.arrows)) end
	for _, t in ipairs(STICKY) do
		local info = ChatTypeInfo[t]
		if info then
			if stickyWas[t] == nil then stickyWas[t] = info.sticky or 0 end
			info.sticky = (on and db.sticky) and 1 or stickyWas[t]
		end
	end
	if on and db.classColors and SetChatColorNameByClass then
		for _, t in ipairs(COLORED) do pcall(SetChatColorNameByClass, t, true) end
		for i = 1, tonumber(MAX_WOW_CHAT_CHANNELS) or 10 do pcall(SetChatColorNameByClass, "CHANNEL" .. i, true) end
	end
end

-- ------------------------------------------------------------------------------------------------
-- chat kept through a /reload: the last lines of each chat window are saved when the interface goes down, and
-- put back when it comes up again within ten minutes (a reload, or a quick log out and in)
-- ------------------------------------------------------------------------------------------------
local SAVE_LINES, KEEP_FOR = 150, 600

local function SaveChat()
	local store = SME.Store()
	store.chatLog = nil
	if not (SME.chatOn and SME.DB().keepChat) then return end
	local saved = { at = time(), frames = {} }
	for i = 1, tonumber(NUM_CHAT_WINDOWS) or 10 do
		local cf = _G["ChatFrame" .. i]
		local buf = cf and buffers[cf]
		if buf and #buf > 0 then
			local out = {}
			for k = math.max(1, #buf - SAVE_LINES + 1), #buf do out[#out + 1] = buf[k] end
			saved.frames[i] = out
		end
	end
	store.chatLog = saved
end
SME.On("PLAYER_LOGOUT", SaveChat)

local function RestoreChat()
	local store = SME.Store()
	local saved = store.chatLog
	store.chatLog = nil
	if not (SME.chatOn and SME.DB().keepChat) or type(saved) ~= "table" or type(saved.frames) ~= "table" then return end
	if time() - (saved.at or 0) > KEEP_FOR then return end
	for i, lines in pairs(saved.frames) do
		local cf = _G["ChatFrame" .. i]
		if cf and cf.smeAdd and type(lines) == "table" then
			local buf = buffers[cf]
			for _, l in ipairs(lines) do
				if type(l) == "table" and type(l[1]) == "string" then
					-- as they were: the time and the links are already in the text
					cf.smeAdd(cf, l[1], l[2], l[3], l[4])
					buf[#buf + 1] = l
				end
			end
			cf.smeAdd(cf, "|cff8c7a5a--- " .. date("%H:%M") .. "  interface reloaded ---|r")
		end
	end
end

tinsert(SME.onLogin, function()
	SME.ApplyChat()
	pcall(RestoreChat)
	for _, e in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL" }) do
		ChatFrame_AddMessageEventFilter(e, Repeats)
	end
end)
