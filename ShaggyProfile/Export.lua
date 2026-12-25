--[[
	ShaggyProfile: a profile as text, to take to another computer. Export writes it out (made smaller, then in letters
	and digits that can be copied); Import reads such a text back into the list of profiles. The text is only ever read as
	data: nothing in it can run.
]]
local M = ShaggyProfile
if not M or M.Export then return end

-- ------------------------------------------------------------------------------------------------
-- a table as text: T F, n<number>; s<length>:<text>, { key value ... }
-- ------------------------------------------------------------------------------------------------
local function Write(v, out)
	local t = type(v)
	if t == "table" then
		out[#out + 1] = "{"
		for k, x in pairs(v) do
			local kt, xt = type(k), type(x)
			if (kt == "string" or kt == "number") and (xt == "table" or xt == "string" or xt == "number" or xt == "boolean") then
				Write(k, out)
				Write(x, out)
			end
		end
		out[#out + 1] = "}"
	elseif t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
	elseif t == "number" then
		-- (what has no end, or is no number at all, is written as 0)
		if v ~= v or v == math.huge or v == -math.huge then v = 0 end
		out[#out + 1] = "n" .. (v == math.floor(v) and math.abs(v) < 1e15 and ("%d"):format(v) or ("%.10g"):format(v)) .. ";"
	else out[#out + 1] = v and "T" or "F" end
end

local function Read(s, at, deep)
	if deep > 60 then error("too deep") end
	local c = s:sub(at, at)
	if c == "T" then return true, at + 1
	elseif c == "F" then return false, at + 1
	elseif c == "n" then
		local e = s:find(";", at, true) or error("number")
		return tonumber(s:sub(at + 1, e - 1)) or error("number"), e + 1
	elseif c == "s" then
		local e = s:find(":", at, true) or error("text")
		local n = tonumber(s:sub(at + 1, e - 1)) or error("text")
		if n < 0 or e + n > #s then error("text") end
		return s:sub(e + 1, e + n), e + n + 1
	elseif c == "{" then
		local t = {}
		at = at + 1
		while s:sub(at, at) ~= "}" do
			local k, v
			k, at = Read(s, at, deep + 1)
			v, at = Read(s, at, deep + 1)
			if type(k) ~= "string" and type(k) ~= "number" then error("key") end
			t[k] = v
		end
		return t, at + 1
	end
	error("unknown")
end

-- ------------------------------------------------------------------------------------------------
-- smaller: LZW, each code as two of 64 letters (12 bits; the list of pieces starts over when it is full)
-- ------------------------------------------------------------------------------------------------
local ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local FULL = 4096
local letter, value = {}, {}
for i = 0, 63 do letter[i] = ABC:sub(i + 1, i + 1) value[ABC:byte(i + 1)] = i end

local function Pack(s)
	local dict, size, out, n = {}, 256, {}, 0
	for i = 0, 255 do dict[string.char(i)] = i end
	local floor = math.floor
	local w = ""
	local function Put(code)
		n = n + 1
		out[n] = letter[floor(code / 64)] .. letter[code % 64]
	end
	for i = 1, #s do
		local c = s:sub(i, i)
		local wc = w .. c
		if dict[wc] then w = wc else
			Put(dict[w])
			if size < FULL then dict[wc] = size size = size + 1 else
				dict, size = {}, 256
				for k = 0, 255 do dict[string.char(k)] = k end
			end
			w = c
		end
	end
	if w ~= "" then Put(dict[w]) end
	return table.concat(out)
end
local function Unpack(s)
	local dict, size, out, n = {}, 256, {}, 0
	for i = 0, 255 do dict[i] = string.char(i) end
	local w
	for i = 1, #s - 1, 2 do
		local a, b = value[s:byte(i)], value[s:byte(i + 1)]
		if not a or not b then error("letter") end
		local code = a * 64 + b
		if not w then
			w = dict[code] or error("code")
			n = n + 1
			out[n] = w
		else
			local piece = dict[code] or (code == size and size < FULL and w .. w:sub(1, 1)) or nil
			if size < FULL then
				if not piece then error("code") end
				dict[size] = w .. piece:sub(1, 1)
				size = size + 1
			else
				-- (the writer started its list over here)
				dict, size = {}, 256
				for k = 0, 255 do dict[k] = string.char(k) end
				piece = dict[code] or error("code")
			end
			n = n + 1
			out[n] = piece
			w = piece
		end
	end
	return table.concat(out)
end

-- a number made from the text: a text cut short, or with a letter lost, does not have it
local function Sum(s)
	local a, b = 1, 0
	for i = 1, #s do
		a = (a + s:byte(i)) % 65521
		b = (b + a) % 65521
	end
	return ("%05d%05d"):format(b, a)
end

local HEAD = "ShaggyProfile1!"

-- ------------------------------------------------------------------------------------------------
-- out, and in
-- ------------------------------------------------------------------------------------------------
function M.Export(name)
	local entry = M.Entry(name)
	if not entry then return nil, "there is no profile called \"" .. tostring(name) .. "\"." end
	local all = { name = name, saved = entry.saved, raw = entry.raw, game = entry.game, buttons = entry.buttons, ace = M.AddonProfiles(name) }
	local out = {}
	Write(all, out)
	local packed = Pack(table.concat(out))
	return HEAD .. packed .. "!" .. Sum(packed)
end

-- the profile in a text, or nil and what is wrong with it
function M.Decode(text)
	text = (text or ""):gsub("%s+", "")
	if text == "" then return nil, "paste the text of a profile first." end
	local packed, sum = text:match("^" .. HEAD .. "([%w%(%)]+)!(%d+)$")
	if not packed then
		return nil, text:find(HEAD, 1, true) == 1 and "the text is not complete. Copy all of it and try again." or "that is not a ShaggyProfile text."
	end
	if Sum(packed) ~= sum then return nil, "the text is damaged or not complete. Copy all of it and try again." end
	local ok, all = pcall(function() return (Read(Unpack(packed), 1, 0)) end)
	if not ok or type(all) ~= "table" or type(all.raw) ~= "table" or type(all.name) ~= "string" then return nil, "the text could not be read." end
	return all
end

function M.Import(text)
	local all, err = M.Decode(text)
	if not all then return nil, err end
	local name = M.CleanName(all.name) or "Imported"
	-- (never over one that is there)
	local free, n = name, 2
	while M.Entry(free) do free = name:sub(1, 28) .. " " .. n n = n + 1 end
	local function T(v) return type(v) == "table" and v or nil end
	-- only tables a profile may hold: nothing else in the game can be written over by a text
	local raw = {}
	for _, known in ipairs(M.RawNames()) do raw[known] = T(all.raw[known]) end
	M.AddEntry(free, { saved = type(all.saved) == "string" and all.saved:sub(1, 20) or "", raw = raw, game = T(all.game), buttons = T(all.buttons), ace = T(all.ace) })
	return free
end

-- ------------------------------------------------------------------------------------------------
-- the window with the text
-- ------------------------------------------------------------------------------------------------
local box
local function Build()
	local f = CreateFrame("Frame", "ShaggyProfileTextFrame", UIParent)
	f:SetWidth(440) f:SetHeight(170)
	f:SetPoint("CENTER", 0, 80)
	f:SetFrameStrata("DIALOG")
	f:SetBackdrop({
		bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\DialogFrame\UI-DialogBox-Border]],
		tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 },
	})
	f:EnableMouse(true) f:SetMovable(true) f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	tinsert(UISpecialFrames, "ShaggyProfileTextFrame")
	f.title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	f.title:SetPoint("TOP", 0, -18)
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -6, -6)
	f.help = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	f.help:SetPoint("TOPLEFT", 22, -44)
	f.help:SetWidth(396) f.help:SetJustifyH("LEFT")
	-- one line, however long the text is: the game draws only what fits in it
	local e = CreateFrame("EditBox", "ShaggyProfileText", f, "InputBoxTemplate")
	e:SetWidth(384) e:SetHeight(20)
	e:SetPoint("TOPLEFT", 28, -98)
	e:SetAutoFocus(false)
	e:SetMaxLetters(0)
	if e.SetMaxBytes then e:SetMaxBytes(0) end
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() f:Hide() end)
	e:SetScript("OnEditFocusGained", function(self) if f.text then self:HighlightText() end end)
	-- what is typed over a text to copy is put back
	e:SetScript("OnTextChanged", function(self, user)
		if f.text and self:GetText() ~= f.text and not f.busy then
			f.busy = true
			self:SetText(f.text)
			self:HighlightText()
			f.busy = nil
		end
	end)
	f.edit = e
	local go = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	go:SetWidth(120) go:SetHeight(22)
	go:SetPoint("BOTTOM", 0, 20)
	go:SetText("Import")
	go:SetScript("OnClick", function()
		local name, err = M.Import(e:GetText())
		if not name then f.help:SetText("|cffff5a4d" .. err .. "|r") return end
		M.Say("imported as \"" .. name .. "\". Pick it and press Load to use it.")
		f:Hide()
		M.Pick(name)
	end)
	f.go = go
	f:SetScript("OnHide", function() f.text = nil e:SetText("") end)
	if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(f) end
	return f
end

function M.ShowExport(name)
	local text, err = M.Export(name)
	if not text then M.Say(err) return end
	box = box or Build()
	box.title:SetText("Export \"" .. name .. "\"")
	box.help:SetText("Press Ctrl+C to copy all of it (" .. math.ceil(#text / 1024) .. " KB), then paste it into a text file or a message to yourself. It holds your macros and settings: not something to post in public.")
	box.go:Hide()
	box.text = nil
	box:Show()
	box.text = text
	box.edit:SetText(text)
	box.edit:SetFocus()
	box.edit:HighlightText()
end

function M.ShowImport()
	box = box or Build()
	box.text = nil
	box.title:SetText("Import")
	box.help:SetText("Click in the box, press Ctrl+V, then Import. A long text can take the game a moment. It is added to the list; nothing changes until you Load it. Only use texts from someone you trust: a profile brings macros and key bindings.")
	box.go:Show()
	box:Show()
	box.edit:SetText("")
	box.edit:SetFocus()
end
