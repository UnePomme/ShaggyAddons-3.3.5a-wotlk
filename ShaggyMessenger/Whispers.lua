-- ShaggyMessenger: the conversations. Every whisper in or out is put with the person it is with; the messenger
-- window (Window.lua) shows them. Kept between sessions when "Keep history" is on.
local SME = ShaggyMessenger
if not SME or SME.AddLine then return end

SME.MENTIONS = "@Mentions"
SME.unread = {}             -- name -> lines not seen yet (this session)
local sessionTalks = {}     -- used when history is off
local MAX_PEOPLE = 150

local function Talks()
	if SME.DB().history then return SME.Store().talks end
	return sessionTalks
end
SME.Talks = Talks

function SME.Talk(name, create)
	local talks = Talks()
	local t = talks[name]
	if not t and create then
		t = { lines = {}, last = time() }
		talks[name] = t
	end
	if t and type(t.lines) ~= "table" then t.lines = {} end
	return t
end

-- the oldest conversations go when there are too many
local function Prune()
	local talks = Talks()
	local names = {}
	for n in pairs(talks) do if n ~= SME.MENTIONS then names[#names + 1] = n end end
	if #names <= MAX_PEOPLE then return end
	table.sort(names, function(a, b) return (talks[a].last or 0) > (talks[b].last or 0) end)
	for i = MAX_PEOPLE + 1, #names do talks[names[i]] = nil end
end

-- dir: "i" from them, "o" from you, "s" a remark about them (away message, mention...), "n" a note shown as given
function SME.AddLine(name, dir, text, class)
	local t = SME.Talk(name, true)
	if class then t.class = class end
	t.last = time()
	local lines = t.lines
	lines[#lines + 1] = t.last .. ";" .. dir .. ";" .. text
	local keep = math.max(50, math.min(500, tonumber(SME.DB().chatLines) or 250))
	if #lines > keep + 20 then
		for _ = 1, #lines - keep do tremove(lines, 1) end
	end
	if SME.LineAdded then pcall(SME.LineAdded, name, dir) end
end

-- a note under a conversation, shown as it is given (ShaggyTranslate puts its translations here)
function SME.Note(name, text)
	name = SME.Name(name)
	if not name or type(text) ~= "string" or text == "" or not SME.messengerOn then return end
	SME.AddLine(name, "n", text)
end

-- a stored line taken apart: time, dir, text
function SME.Split(line)
	local t, dir, text = line:match("^(%d+);(%a);(.*)$")
	return tonumber(t) or 0, dir or "s", text or line
end

function SME.Forget(name)
	Talks()[name] = nil
	SME.unread[name] = nil
	if SME.RefreshWindow then SME.RefreshWindow() end
end

function SME.ForgetAll()
	local talks = Talks()
	for n in pairs(talks) do talks[n] = nil end
	for n in pairs(SME.unread) do SME.unread[n] = nil end
	if SME.RefreshWindow then SME.RefreshWindow() end
end

function SME.UnreadTotal()
	local n = 0
	for _, c in pairs(SME.unread) do n = n + c end
	return n
end

-- names, newest conversation first (Mentions on top when it has lines)
function SME.People()
	local talks = Talks()
	local names = {}
	for n in pairs(talks) do if n ~= SME.MENTIONS then names[#names + 1] = n end end
	table.sort(names, function(a, b)
		local la, lb = talks[a].last or 0, talks[b].last or 0
		if la ~= lb then return la > lb end
		return a < b
	end)
	if talks[SME.MENTIONS] and #(talks[SME.MENTIONS].lines or {}) > 0 then tinsert(names, 1, SME.MENTIONS) end
	return names
end

local function ClassOf(guid)
	if not guid or guid == "" or not GetPlayerInfoByGUID then return nil end
	local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
	return ok and class or nil
end
SME.ClassOf = ClassOf

-- ------------------------------------------------------------------------------------------------
-- the whispers themselves
-- ------------------------------------------------------------------------------------------------
local seen = {}   -- line ids already taken (an event can be passed on more than once by other addons)

local function Once(id)
	if not id or id == 0 then return true end
	if seen[id] then return false end
	seen[id] = true
	return true
end

SME.On("CHAT_MSG_WHISPER", function(msg, author, _, _, _, flag, _, _, _, _, id, guid)
	if not SME.messengerOn or not author or author == "" or not Once(id) then return end
	if flag == "GM" then SME.MarkGM(author) end
	SME.lastFrom = author
	if ChatEdit_SetLastTellTarget then pcall(ChatEdit_SetLastTellTarget, author) end
	SME.AddLine(author, "i", msg, ClassOf(guid))
	if SME.Incoming then pcall(SME.Incoming, author) end
	SME.Hello(author)
end)

SME.On("CHAT_MSG_WHISPER_INFORM", function(msg, target, _, _, _, _, _, _, _, _, id, guid)
	if not SME.messengerOn or not target or target == "" or not Once(id and -id) then return end
	SME.AddLine(target, "o", msg, ClassOf(guid))
	SME.Typing(target, false)
	-- they are online (the whisper went through): find out what they run
	SME.Hello(target)
end)

local function Note(kind)
	return function(msg, author, _, _, _, _, _, _, _, _, id)
		if not SME.messengerOn or not author or author == "" or not Once(id and (id + 0.5)) then return end
		SME.AddLine(author, "s", kind .. (msg and msg ~= "" and (": " .. msg) or ""))
	end
end
SME.On("CHAT_MSG_AFK", Note("is away"))
SME.On("CHAT_MSG_DND", Note("does not want to be disturbed"))
SME.On("CHAT_MSG_IGNORED", function(_, author)
	if SME.messengerOn and author and SME.Talk(author) then SME.AddLine(author, "s", "is ignoring you") end
end)

-- with the messenger on and "Hide whispers in the chat windows" ticked, the chat windows leave them out
local function Hide() return SME.messengerOn and SME.DB().hideInChat and true or false end
tinsert(SME.onLogin, function()
	Prune()
	for _, e in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_AFK", "CHAT_MSG_DND" }) do
		ChatFrame_AddMessageEventFilter(e, Hide)
	end
end)
