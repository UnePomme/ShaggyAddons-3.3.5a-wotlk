-- ShaggyProfile (standalone): when the ShaggyAIO pack is loaded with its own ShaggyProfile module switched on, this copy
-- stays off (switch that module off in Shaggy_Hub to use this one)
if Shaggy_ModuleIsOn and Shaggy_ModuleIsOn("ShaggyProfile") then return end
--[[
	ShaggyProfile (new code by Shaggy).

	One name for the whole interface. A profile holds two things:
	  * for every addon that has its own profiles (Bartender4, Quartz, Prat and the like), a profile of the
	    same name. Saving a profile makes that profile in each of them, as a copy of what is in use, and
	    switches to it. From then on those addons keep their settings inside it by themselves.
	  * for the addons without profiles (the Shaggy addons, HealBot skins, MoveAnything ...), a copy of their
	    settings as they were when the profile was saved.
	  * the game's own: options, key bindings, macros, chat windows (Settings.lua)
	Export makes a text of a profile that Import reads on another computer (Export.lua).

	/sprofile opens the window. Also: /sprofile save <name>, load <name>, switch <name>, delete <name>, list.
	  save    makes or updates the profile from how things are now
	  load    switches every addon to it and puts the copied settings back, then reloads the interface
	  switch  only switches the addons that have profiles (no reload, nothing else is touched)

	A profile can also hold what is on your action bar buttons, one set for each class (tick "Save Action Bar Button
	Placement" before saving). "Restore Buttons" puts them back; loading a profile never touches them.
	Also: /sprofile buttons <name> restores them, /sprofile undo puts back what was there before.

	The copies are kept in ShaggyProfileDB.masters. Auction, inventory, message and other data are not part of it.
]]
if ShaggyProfile then return end
local M = {}
ShaggyProfile = M

local TAG = "|cff33ff99ShaggyProfile|r: "
local function Say(msg) DEFAULT_CHAT_FRAME:AddMessage(TAG .. msg) end

-- settings tables that are not in the pack's own layout list (Shaggy_ProfileData.lua) but belong in a profile
local RAW_EXTRA = {
	"HealBot_Config", "MoveAnything_CustomFrames", "MoveAnything_UseCharacterSettings", "ShaggyLootDB",
	"_NPCScanOverlayOptions", "Scrap_AutoSell", "ShaggyCoreModules", "ShaggyCoreModulesChar", "ShaggyHubCharDB",
}
-- never copied: this is where the profiles themselves are kept
local SKIP = { ShaggyProfileDB = true, ShaggyProfileCharDB = true }
-- only put back on the character they were copied from (class spells, what that character has found)
local SAME_CHARACTER = { HealBot_Config = true, _NPCScanOptionsCharacter = true }

local function Copy(t, seen)
	if type(t) ~= "table" then return t end
	seen = seen or {}
	if seen[t] then return seen[t] end
	local c = {}
	seen[t] = c
	for k, v in pairs(t) do c[Copy(k, seen)] = Copy(v, seen) end
	return c
end

local function Store()
	ShaggyProfileDB = ShaggyProfileDB or {}
	ShaggyProfileDB.masters = ShaggyProfileDB.masters or {}
	return ShaggyProfileDB.masters
end

local function CharDB()
	ShaggyProfileCharDB = ShaggyProfileCharDB or {}
	return ShaggyProfileCharDB
end

-- every addon database that has profiles (the top one of each addon; its parts follow it)
local function ProfileDBs()
	local out = {}
	local lib = LibStub and LibStub("AceDB-3.0", true)
	if lib and type(lib.db_registry) == "table" then
		for db in pairs(lib.db_registry) do
			if type(db) == "table" and not db.parent and type(db.sv) == "table" and db.SetProfile and db.keys then
				out[#out + 1] = db
			end
		end
	end
	return out
end

local function HasProfile(db, name)
	local list = db:GetProfiles({})
	for _, n in ipairs(list) do if n == name then return true end end
	return false
end

-- the settings tables that are copied whole
local function RawNames()
	local names, seen, owned = {}, {}, {}
	for _, db in ipairs(ProfileDBs()) do owned[db.sv] = true end
	local function add(n)
		if not seen[n] and not SKIP[n] then seen[n] = true names[#names + 1] = n end
	end
	local P = Shaggy_ProfileDefaults
	if P and type(P.sv) == "table" then
		for name, e in pairs(P.sv) do
			if type(e) == "table" then
				if e.kind == "raw" then
					add(name)
				elseif e.kind == "ace" and type(_G[name]) == "table" and not owned[_G[name]] then
					add(name) -- has profiles but is not running (or is an older kind): keep its settings whole
				end
			end
		end
	end
	for _, n in ipairs(RAW_EXTRA) do add(n) end
	for n in pairs(M.DATA) do add(n) end
	table.sort(names)
	return names
end

M.RawNames = RawNames

local function CleanName(name)
	name = strtrim(tostring(name or ""))
	if name == "" then return nil, "give it a name." end
	if #name > 32 then return nil, "that name is too long (32 characters at most)." end
	if name:find("|", 1, true) then return nil, "the name cannot contain |." end
	return name
end

M.CleanName = CleanName
M.Say = Say
function M.Entry(name) return name and Store()[name] end
function M.AddEntry(name, entry) Store()[name] = entry M.Refresh() end

-- the profile of that name inside each addon that has profiles: { [saved table] = { main = ..., parts = { [part] = ... } } }
function M.AddonProfiles(name)
	local out, names = {}, {}
	for _, db in ipairs(ProfileDBs()) do names[db.sv] = true end
	if next(names) then
		for global, t in pairs(_G) do
			if type(t) == "table" and type(global) == "string" and names[t] then
				local e = { main = type(t.profiles) == "table" and Copy(rawget(t.profiles, name)) or nil, parts = {} }
				for part, p in pairs(type(t.namespaces) == "table" and t.namespaces or {}) do
					if type(p) == "table" and type(p.profiles) == "table" and p.profiles[name] then e.parts[part] = Copy(p.profiles[name]) end
				end
				if e.main or next(e.parts) then out[global] = e end
			end
		end
	end
	return next(out) and out or nil
end
-- (from an imported profile: into the addons that are here)
local function PutAddonProfiles(name, all)
	for _, db in ipairs(ProfileDBs()) do
		for global, e in pairs(all) do
			if type(e) == "table" and _G[global] == db.sv then
				if type(e.main) == "table" and type(db.sv.profiles) == "table" then db.sv.profiles[name] = Copy(e.main) end
				for part, p in pairs(type(e.parts) == "table" and e.parts or {}) do
					local to = type(db.sv.namespaces) == "table" and db.sv.namespaces[part]
					if type(to) == "table" and type(p) == "table" then
						to.profiles = to.profiles or {}
						to.profiles[name] = Copy(p)
					end
				end
			end
		end
	end
end

local function Blocked()
	if InCombatLockdown() then Say("not in combat. Try again when the fight is over.") return true end
end

function M.List()
	local names = {}
	for n in pairs(Store()) do names[#names + 1] = n end
	table.sort(names, function(a, b) return a:lower() < b:lower() end)
	return names
end

function M.Current() return CharDB().master end

-- Put a copy of the profile in use under the new name, in the addon's saved data, for the addon and its parts.
-- The addon is switched afterwards, so it lands on a profile that already has all its settings. (Switching to an
-- empty profile first and filling it afterwards makes addons like Bartender4 rebuild themselves from nothing in
-- between, which threw errors.)
local function CloneProfile(db, from, name)
	local profiles = type(db.sv) == "table" and db.sv.profiles
	if type(profiles) == "table" then
		profiles[name] = Copy(rawget(profiles, from))
	end
	if type(db.children) == "table" then
		for _, child in pairs(db.children) do CloneProfile(child, from, name) end
	end
end

-- switch the addons that have profiles; create = make the profile as a copy of the one in use
local function SwitchProfiles(name, create)
	local switched, made, kept = 0, 0, 0
	for _, db in ipairs(ProfileDBs()) do
		local cur = db:GetCurrentProfile()
		if cur == name then
			switched = switched + 1
		elseif create then
			local ok = pcall(function()
				CloneProfile(db, cur, name)
				db:SetProfile(name)
			end)
			if ok then made = made + 1 else kept = kept + 1 end
		elseif HasProfile(db, name) then
			if pcall(db.SetProfile, db, name) then switched = switched + 1 else kept = kept + 1 end
		else
			kept = kept + 1
		end
	end
	return switched, made, kept
end

------------------------------------------------------------------------
-- what is on the action bar buttons
------------------------------------------------------------------------
local SLOTS = 120        -- (every bar, those of stances and forms too)

-- the spellbook, by spell number, by name and rank, and the highest rank of each name
local function Book()
	local b = { id = {}, rank = {}, top = {} }
	for tab = 1, GetNumSpellTabs() do
		local _, _, offset, n = GetSpellTabInfo(tab)
		for i = offset + 1, offset + n do
			local name, rank = GetSpellName(i, "spell")
			if name and not IsPassiveSpell(i, "spell") then
				local link = GetSpellLink(i, "spell")
				local id = link and tonumber(link:match("spell:(%d+)"))
				if id then b.id[id] = i end
				b.rank[name .. ";" .. (rank or "")] = i
				b.top[name] = i
			end
		end
	end
	return b
end

-- what is on one button: { kind, name to show, ... }, or nil for an empty one
local function ReadButton(slot, book)
	local kind, id, sub, spell = GetActionInfo(slot)
	if kind == "spell" then
		local i = spell and book.id[spell] or id and id > 0 and id or nil
		if not i then return nil end
		local name, rank = GetSpellName(i, sub or "spell")
		if not name then return nil end
		return { kind = "spell", name = name, rank = rank or "", top = book.top[name] == i or nil }
	elseif kind == "item" and id then
		return { kind = "item", name = GetItemInfo(id) or "item " .. id, id = id }
	elseif kind == "macro" and id then
		local name, _, body = GetMacroInfo(id)
		return name and { kind = "macro", name = name, body = body or "" } or nil
	elseif kind == "companion" and id then
		local _, name, spellId = GetCompanionInfo(sub, id)
		-- (its spell, where the game gives that, is surer than its place in the list)
		for i = 1, spell and spell ~= spellId and GetNumCompanions(sub) or 0 do
			local _, n, s = GetCompanionInfo(sub, i)
			if s == spell then name, spellId = n, s end
		end
		return spellId and { kind = "companion", name = name, sub = sub, id = spellId } or nil
	elseif kind == "equipmentset" and id then
		return { kind = "set", name = tostring(id) }
	end
end

local function ReadButtons()
	local out, book = {}, Book()
	for slot = 1, SLOTS do out[slot] = ReadButton(slot, book) end
	return out
end

local function MacroIndex(d)
	local account, own = GetNumMacros()
	local sameName
	for _, range in ipairs({ { 1, account or 0 }, { 37, 36 + (own or 0) } }) do
		for i = range[1], range[2] do
			local name, _, body = GetMacroInfo(i)
			if name == d.name then
				if (body or "") == d.body then return i end
				sameName = sameName or i
			end
		end
	end
	return sameName
end

-- where the thing is now: a key that is the same for the same thing, and how to take it on the cursor.
-- (a spell that was at its highest rank comes back at the highest rank known now)
local function Find(d, book)
	if d.kind == "spell" then
		local i = d.top and book.top[d.name] or book.rank[d.name .. ";" .. d.rank]
		if i then return "spell" .. i, function() PickupSpell(i, "spell") end end
	elseif d.kind == "item" then
		return "item" .. d.id, function() PickupItem(d.id) end
	elseif d.kind == "macro" then
		local i = MacroIndex(d)
		if i then return "macro" .. i, function() PickupMacro(i) end end
	elseif d.kind == "companion" then
		for i = 1, GetNumCompanions(d.sub) do
			local _, _, spellId = GetCompanionInfo(d.sub, i)
			if spellId == d.id then return d.sub .. i, function() PickupCompanion(d.sub, i) end end
		end
	elseif d.kind == "set" then
		for i = 1, GetNumEquipmentSets() do
			if GetEquipmentSetInfo(i) == d.name then return "set" .. d.name, function() PickupEquipmentSetByName(d.name) end end
		end
	end
end

-- puts a set of buttons back. Returns how many changed, and the names of what could not be put back (that button
-- stays as it is)
local function PutButtons(want)
	local changed, missing, told = 0, {}, {}
	local book = Book()
	ClearCursor()
	for slot = 1, SLOTS do
		local d, now = want[slot], ReadButton(slot, book)
		if not d then
			if GetActionInfo(slot) then
				PickupAction(slot)
				ClearCursor()
				changed = changed + 1
			end
		else
			local key, take = Find(d, book)
			if not key or not now or key ~= (Find(now, book)) then
				if take then take() end
				if take and GetCursorInfo() then
					PlaceAction(slot)
					changed = changed + 1
				elseif not told[d.kind .. d.name] then
					told[d.kind .. d.name] = true
					missing[#missing + 1] = d.name
				end
				ClearCursor()
			end
		end
	end
	return changed, missing
end

local function Class() return (select(2, UnitClass("player"))) end

-- the buttons a profile holds for this character's class
function M.ButtonsOf(name)
	local entry = name and Store()[name]
	local b = entry and type(entry.buttons) == "table" and entry.buttons[Class()]
	return type(b) == "table" and type(b.slots) == "table" and b or nil
end

local function SayMissing(missing)
	if #missing > 0 then
		Say(#missing .. " could not be put back (not known, or not on this character): |cffffffff" .. table.concat(missing, ", ") .. "|r")
	end
end

function M.RestoreButtons(name)
	local err
	name, err = CleanName(name)
	if not name then Say(err) return end
	if Blocked() then return end
	local b = M.ButtonsOf(name)
	if not b then Say("\"" .. name .. "\" holds no buttons for your class.") return end
	local before = ReadButtons()
	local changed, missing = PutButtons(b.slots)
	if changed > 0 then CharDB().before = { slots = before, saved = date("%Y-%m-%d %H:%M") } end
	Say(changed == 0 and #missing == 0 and "your buttons are already as in \"" .. name .. "\"."
		or changed .. " buttons changed to how they are in \"" .. name .. "\"." .. (changed > 0 and " Undo Restore puts them back." or ""))
	SayMissing(missing)
	M.Refresh()
	return true
end

function M.UndoButtons()
	if Blocked() then return end
	local before = CharDB().before
	if type(before) ~= "table" then Say("there is nothing to undo.") return end
	local changed, missing = PutButtons(before.slots)
	CharDB().before = nil
	Say(changed .. " buttons are back as they were before the restore.")
	SayMissing(missing)
	M.Refresh()
	return true
end

-- withButtons: true: what is on the action bar buttons as well; false: those of this class are taken out of the profile;
-- nil (/sprofile save): what it already holds stays in it
function M.Save(name, withButtons)
	local err
	name, err = CleanName(name)
	if not name then Say(err) return end
	if Blocked() then return end
	local switched, made, kept = SwitchProfiles(name, true)
	local raw, count = {}, 0
	local me = UnitGUID("player")
	for _, n in ipairs(RawNames()) do
		if M.DATA[n] then
			local v = M.ReadTable(n)
			if v then raw[n] = { v = v, who = me } count = count + 1 end
		else
			raw[n] = { v = Copy(_G[n]), who = SAME_CHARACTER[n] and me or nil }
			count = count + 1
		end
	end
	local old = Store()[name]
	local buttons = old and type(old.buttons) == "table" and old.buttons or nil
	if withButtons then
		buttons = buttons or {}
		buttons[Class()] = { slots = ReadButtons(), saved = date("%Y-%m-%d %H:%M") }
	end
	if withButtons == false and buttons then
		buttons[Class()] = nil
		if next(buttons) == nil then buttons = nil end
	end
	Store()[name] = { saved = date("%Y-%m-%d %H:%M"), raw = raw, buttons = buttons, game = M.ReadGame() }
	CharDB().master = name
	Say(string.format("saved \"%s\": %d addons with profiles now use it, the settings of %d others and the game's own are copied.", name, switched + made, count))
	if kept > 0 then Say(kept .. " addon(s) could not be switched and kept their own profile.") end
	if withButtons then
		local n = 0
		for _ in pairs(buttons[Class()].slots) do n = n + 1 end
		Say("your action bar buttons are saved with it (" .. n .. " in use).")
	end
	if M.Saved then M.Saved() end
	M.Refresh()
	return true
end

function M.Switch(name)
	local err
	name, err = CleanName(name)
	if not name then Say(err) return end
	if Blocked() then return end
	local switched, _, kept = SwitchProfiles(name, false)
	if switched == 0 then
		Say("no addon has a profile called \"" .. name .. "\". Save a profile under that name first.")
		return
	end
	CharDB().master = name
	Say(string.format("%d addons switched to \"%s\"%s.", switched, name, kept > 0 and (", " .. kept .. " have no profile of that name and stay as they are") or ""))
	M.Refresh()
	return true
end

function M.Load(name)
	local err
	name, err = CleanName(name)
	if not name then Say(err) return end
	if Blocked() then return end
	local entry = Store()[name]
	if not entry then Say("there is no profile called \"" .. name .. "\".") return end
	if type(entry.ace) == "table" then
		-- (once: from then on the addons keep it themselves)
		PutAddonProfiles(name, entry.ace)
		entry.ace = nil
	end
	SwitchProfiles(name, false)
	local me = UnitGUID("player")
	for n, e in pairs(entry.raw or {}) do
		if SKIP[n] or type(e) ~= "table" or e.v == nil then -- (nothing was there when it was saved: left as it is)
		elseif M.DATA[n] then
			if type(e.v) == "table" and (not M.SAME[n] or e.who == me) then M.PutTable(n, e.v, e.who == me) end
		elseif not e.who or e.who == me then
			_G[n] = Copy(e.v)
		end
	end
	if type(entry.game) == "table" then M.PutGame(entry.game) end
	CharDB().master = name
	ReloadUI()
end

function M.Delete(name)
	local err
	name, err = CleanName(name)
	if not name then Say(err) return end
	if Blocked() then return end
	if not Store()[name] then Say("there is no profile called \"" .. name .. "\".") return end
	Store()[name] = nil
	local removed, inUse = 0, 0
	for _, db in ipairs(ProfileDBs()) do
		if db:GetCurrentProfile() == name then
			inUse = inUse + 1
		elseif HasProfile(db, name) and pcall(db.DeleteProfile, db, name, true) then
			removed = removed + 1
		end
	end
	if CharDB().master == name then CharDB().master = nil end
	Say(string.format("deleted \"%s\" (%d addon profiles removed%s).", name, removed,
		inUse > 0 and (", " .. inUse .. " addons are still using theirs and keep it") or ""))
	M.Refresh()
	return true
end

------------------------------------------------------------------------
-- confirmations
------------------------------------------------------------------------
StaticPopupDialogs["SHAGGY_PROFILE_LOAD"] = {
	text = "Load the profile \"%s\"?\n\nThe settings of your addons and of the game (options, key bindings, macros, chat windows) go back to how they were when it was saved, and the interface reloads. Save how things are now under another name first if you want to come back to it.",
	button1 = YES, button2 = CANCEL,
	OnAccept = function(self, data) M.Load(data) end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs["SHAGGY_PROFILE_SAVE"] = {
	text = "\"%s\" already exists. Replace it with how everything is set up now?%s",
	button1 = YES, button2 = CANCEL,
	OnAccept = function(self, data) M.Save(data.name, data.buttons) end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs["SHAGGY_PROFILE_DELETE"] = {
	text = "Delete the profile \"%s\"?\n\nIts copied settings are removed, and so is the profile of that name in every addon that is not using it right now.",
	button1 = YES, button2 = CANCEL,
	OnAccept = function(self, data) M.Delete(data) end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

StaticPopupDialogs["SHAGGY_PROFILE_BUTTONS"] = {
	text = "Put your action bar buttons back to how they are in \"%s\"?\n\nButtons that are empty there become empty. Undo Restore brings back what you have now.",
	button1 = YES, button2 = CANCEL,
	OnAccept = function(self, data) M.RestoreButtons(data) end,
	timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function AskButtons(name)
	local clean, err = CleanName(name)
	if not clean then Say(err) return end
	if not M.ButtonsOf(clean) then Say("\"" .. clean .. "\" holds no buttons for your class.") return end
	StaticPopup_Show("SHAGGY_PROFILE_BUTTONS", clean, nil, clean)
end
local function AskSave(name, withButtons)
	local clean, err = CleanName(name)
	if not clean then Say(err) return end
	if Store()[clean] then
		local more = withButtons and "\n\nYour action bar buttons are saved with it." or withButtons == false and M.ButtonsOf(clean)
			and "\n\n|cffff8040The action bar buttons saved in it are removed, because the box is not ticked.|r" or ""
		StaticPopup_Show("SHAGGY_PROFILE_SAVE", clean, more, { name = clean, buttons = withButtons }) else M.Save(clean, withButtons) end
end
local function AskLoad(name)
	local clean, err = CleanName(name)
	if not clean then Say(err) return end
	if not Store()[clean] then Say("there is no profile called \"" .. clean .. "\".") return end
	StaticPopup_Show("SHAGGY_PROFILE_LOAD", clean, nil, clean)
end
local function AskDelete(name)
	local clean, err = CleanName(name)
	if not clean then Say(err) return end
	if not Store()[clean] then Say("there is no profile called \"" .. clean .. "\".") return end
	StaticPopup_Show("SHAGGY_PROFILE_DELETE", clean, nil, clean)
end

------------------------------------------------------------------------
-- window
------------------------------------------------------------------------
local ROWS = 9
local frame

local function Build()
	local f = CreateFrame("Frame", "ShaggyProfileFrame", UIParent)
	f:SetWidth(360) f:SetHeight(490)
	f:SetPoint("CENTER", 0, 40)
	f:SetFrameStrata("HIGH")
	f:SetBackdrop({
		bgFile = [[Interface\DialogFrame\UI-DialogBox-Background]], edgeFile = [[Interface\DialogFrame\UI-DialogBox-Border]],
		tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 },
	})
	f:EnableMouse(true) f:SetMovable(true) f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	tinsert(UISpecialFrames, "ShaggyProfileFrame")

	local title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -18)
	title:SetText("ShaggyProfile")

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -6, -6)

	local help = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	help:SetPoint("TOPLEFT", 22, -44)
	help:SetWidth(316) help:SetJustifyH("LEFT")
	help:SetText("One name for the whole interface: your addons, and the game's options, keys, macros and chat. Save copies it all. Load puts it back and reloads.")

	f.current = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	f.current:SetPoint("TOPLEFT", 22, -84)
	f.current:SetWidth(316) f.current:SetJustifyH("LEFT")

	f.rows = {}
	for i = 1, ROWS do
		local b = CreateFrame("Button", nil, f)
		b:SetWidth(316) b:SetHeight(20)
		b:SetPoint("TOPLEFT", 22, -84 - i * 21)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
		hl:SetBlendMode("ADD") hl:SetAllPoints(b)
		b.sel = b:CreateTexture(nil, "BACKGROUND")
		b.sel:SetTexture(1, 0.82, 0, 0.18) b.sel:SetAllPoints(b) b.sel:Hide()
		b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		b.text:SetPoint("LEFT", 4, 0) b.text:SetWidth(160) b.text:SetJustifyH("LEFT")
		b.info = b:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		b.info:SetPoint("RIGHT", -4, 0) b.info:SetJustifyH("RIGHT")
		b:SetScript("OnClick", function(self)
			if self.name then f.edit:SetText(self.name) f.edit:ClearFocus() M.Refresh() end
		end)
		f.rows[i] = b
	end

	local label = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	label:SetPoint("BOTTOMLEFT", 22, 132)
	label:SetText("Name:")

	local edit = CreateFrame("EditBox", "ShaggyProfileEdit", f, "InputBoxTemplate")
	edit:SetWidth(250) edit:SetHeight(20)
	edit:SetPoint("LEFT", label, "RIGHT", 12, 0)
	edit:SetAutoFocus(false) edit:SetMaxLetters(32)
	edit:SetScript("OnEscapePressed", edit.ClearFocus)
	edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	-- the box is as the profile was saved, once its name is there: so that saving over it does not take its buttons out by mistake
	local function Tick(again)
		local name = strtrim(edit:GetText() or "")
		if f.check and Store()[name] and (again or f.ticked ~= name) then f.check:SetChecked(M.ButtonsOf(name) and true or false) end
		f.ticked = name
	end
	edit:SetScript("OnTextChanged", function() Tick() M.Refresh() end)
	f.edit = edit

	-- what is on the action bars goes into the next save too: off until ticked, or until a profile that holds some is picked
	local check = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
	check:SetWidth(22) check:SetHeight(22)
	check:SetPoint("BOTTOMLEFT", 20, 156)
	local words = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	words:SetPoint("LEFT", check, "RIGHT", 2, 0)
	words:SetText("Save Action Bar Button Placement")
	check:SetHitRectInsets(0, -200, 0, 0)
	check:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Save Action Bar Button Placement", 1, 1, 1)
		GameTooltip:AddLine("Save also remembers which spell, item or macro is on each button, for your class and the talents in use now. Without the tick, saving over a profile takes the buttons of your class out of it (those of other classes stay).", nil, nil, nil, 1)
		GameTooltip:Show()
	end)
	check:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.check = check
	M.Saved = function() check:SetChecked(nil) Tick(true) end

	local function Button(text, x, fn, tip, y, w)
		local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		b:SetWidth(w or 100) b:SetHeight(22)
		b:SetPoint("BOTTOMLEFT", x, y or 100)
		b:SetText(text)
		b:SetScript("OnClick", function() fn(edit:GetText()) end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(text, 1, 1, 1)
			GameTooltip:AddLine(tip, nil, nil, nil, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return b
	end
	f.save = Button("Save", 22, function(name) AskSave(name, check:GetChecked() and true or false) end, "Makes or updates the profile with this name from how everything is set up right now.")
	f.load = Button("Load", 130, AskLoad, "Switches every addon to this profile, puts its copied settings back and reloads the interface. Your action bar buttons are left alone.")
	f.delete = Button("Delete", 238, AskDelete, "Removes this profile and the addon profiles of the same name that are not in use.")
	f.restore = Button("Restore Buttons", 22, AskButtons, "Puts your action bar buttons back to how they are in this profile. What cannot be put back is listed in the chat.", 72, 154)
	f.undo = Button("Undo Restore", 184, function() M.UndoButtons() end, "Puts the buttons back to how they were before the last restore on this character.", 72, 154)
	f.export = Button("Export", 22, function(name) M.ShowExport(strtrim(name)) end, "Makes a text of this profile to copy: paste it into Import on another computer and everything is set up as here.", 44, 154)
	f.import = Button("Import", 184, function() M.ShowImport() end, "Adds a profile from such a text to the list.", 44, 154)

	local foot = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	foot:SetPoint("BOTTOMLEFT", 22, 20)
	foot:SetWidth(316) foot:SetJustifyH("LEFT")
	foot:SetText("Settings changed after a Save are not in the copy until you Save again.")

	f:SetScript("OnShow", function() check:SetChecked(nil) M.Refresh() end)
	return f
end

function M.Refresh()
	if not (frame and frame:IsShown()) then return end
	local names = M.List()
	local store = Store()
	local cur = M.Current()
	local typed = strtrim(frame.edit:GetText() or "")
	frame.current:SetText(cur and ("In use on this character: |cffffffff" .. cur .. "|r") or "No profile in use on this character yet.")
	for i = 1, ROWS do
		local row = frame.rows[i]
		local name = names[i]
		if i == ROWS and #names > ROWS then
			row.name = nil
			row.text:SetText("|cff999999and " .. (#names - ROWS + 1) .. " more: /sprofile list|r")
			row.info:SetText("")
			row.sel:Hide()
			row:Show()
		elseif name then
			row.name = name
			row.text:SetText(name .. (name == cur and "  |cff33ff99(in use)|r" or ""))
			row.info:SetText((M.ButtonsOf(name) and "|cff33ff99buttons|r  " or "") .. (store[name].saved or ""))
			if name == typed then row.sel:Show() else row.sel:Hide() end
			row:Show()
		else
			row.name = nil
			row:Hide()
		end
	end
	local exists = store[typed] ~= nil
	if typed ~= "" then frame.save:Enable() else frame.save:Disable() end
	if exists then frame.load:Enable() frame.delete:Enable() else frame.load:Disable() frame.delete:Disable() end
	if exists then frame.export:Enable() else frame.export:Disable() end
	if M.ButtonsOf(typed) then frame.restore:Enable() else frame.restore:Disable() end
	if CharDB().before then frame.undo:Enable() else frame.undo:Disable() end
end

function M.Pick(name)
	if frame then frame.edit:SetText(name) end
	M.Refresh()
end

function ShaggyProfile_Toggle()
	if not frame then
		frame = Build()
		-- the Shaggy look (skin\ShaggySkin.lua, loaded first)
		if ShaggySkin and ShaggySkin.Dress then ShaggySkin.Dress(frame) end
	end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end

SLASH_SHAGGYPROFILE1 = "/sprofile"
SLASH_SHAGGYPROFILE2 = "/shaggyprofile"
SlashCmdList["SHAGGYPROFILE"] = function(msg)
	local cmd, rest = strtrim(msg or ""):match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	if cmd == "" then
		ShaggyProfile_Toggle()
	elseif cmd == "save" then
		AskSave(rest)
	elseif cmd == "load" then
		AskLoad(rest)
	elseif cmd == "switch" then
		M.Switch(rest)
	elseif cmd == "buttons" then
		AskButtons(rest)
	elseif cmd == "export" then
		local clean, err = CleanName(rest)
		if clean then M.ShowExport(clean) else Say(err) end
	elseif cmd == "import" then
		M.ShowImport()
	elseif cmd == "undo" then
		M.UndoButtons()
	elseif cmd == "delete" then
		AskDelete(rest)
	elseif cmd == "list" then
		local names = M.List()
		if #names == 0 then Say("none saved yet. /sprofile save <name> makes one.") return end
		local cur, store = M.Current(), Store()
		Say(#names .. " saved:")
		for _, n in ipairs(names) do
			DEFAULT_CHAT_FRAME:AddMessage("  " .. n .. (n == cur and "  |cff33ff99(in use)|r" or "") .. "  |cff999999" .. (store[n].saved or "") .. "|r")
		end
	else
		Say("/sprofile opens the window.  /sprofile save <name>, load <name>, switch <name>, delete <name>, buttons <name>, undo, export <name>, import, list")
	end
end
