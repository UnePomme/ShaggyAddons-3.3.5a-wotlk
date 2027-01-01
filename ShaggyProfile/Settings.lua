--[[
	ShaggyProfile: what belongs in a profile. The Shaggy addons' own settings (their settings, not what they collect:
	gold history, prices, messages, other characters ... stay as they are), and the game's: its options, key bindings,
	macros and chat windows.
]]
local M = ShaggyProfile
if not M or M.Settings then return end
M.Settings = true

-- ------------------------------------------------------------------------------------------------
-- the Shaggy addons: saved table = what in it is data and not a setting (never copied, never replaced)
-- ------------------------------------------------------------------------------------------------
M.DATA = {
	ShaggyAccountingDB = { "accounting", "prices", "pricesFromAIO", "importedFromAIO" },
	ShaggyAlertDB = {},
	ShaggyAuctionsDB = { "prices", "pricesFromAIO", "importedFromAIO", "auctions.found", "auctions.dealLeads", "auctions.dealLeadsAt", "auctions.lastScan" },
	ShaggyBagsDB = { "realms", "guilds", "layouts" },
	ShaggyBarsDB = { "plateNames", "plateCount" },
	ShaggyBarsCharDB = { "savedButtons" },
	ShaggyAnalyticsDB = { "stats", "send", "statsChar", "server", "perf", "timers", "runs", "listening", "roam", "where", "left", "no", "raidOn", "keepLog" },
	ShaggyBuffsDB = {},
	ShaggyBuffsCharDB = {},
	ShaggyCalendarDB = { "realms", "notes" },
	ShaggyDisenchantDB = { "importedFromAIO" },
	ShaggyGamesDB = { "record", "computer" },
	ShaggyGiveawaysDB = { "history", "now", "last", "waiting", "skip", "mine", "list", "form.prize", "form.question", "form.answers" },
	ShaggyGuildDB = { "guilds" },
	ShaggyHubDB = { "errors", "cursor.done", "perf" },
	ShaggyJournalDB = { "alts", "altGone", "chars", "guilds" },
	ShaggyLootDB = { "blocked" },
	ShaggyMacroDB = {},
	ShaggyMailDB = { "book", "clean", "cleanAt" },
	ShaggyMapsDB = { "today", "week", "ways", "follow", "flights" },
	ShaggyMessengerDB = { "realms", "who" },
	ShaggyOutfitsDB = {},
	ShaggyOutfitsCharDB = { "over", "overRead" },
	ShaggyRaidsDB = { "raid", "size", "boss" },
	ShaggyRecipesDB = { "chars" },
	ShaggyStatsDB = {},
	ShaggyStatsCharDB = {},
	ShaggyTalentsDB = {},
	ShaggyTalentsCharDB = {},
	ShaggyTooltipsDB = { "kills", "xpRates", "prices", "looks", "pricesFromAIO", "importedFromAIO" },
	ShaggyTranslateDB = { "importedFromAIO" },
	Blizzard_CombatLog_Filters = {},
}
-- only for the character they were saved on (its spells, talents and gear sets)
M.SAME = { ShaggyBuffsCharDB = true, ShaggyOutfitsCharDB = true, ShaggyTalentsCharDB = true }
-- a part that is: on another character its own is kept
M.OWN = { ShaggyBarsCharDB = { "healBinds" } }

-- lists you have put together yourself. They are saved with a profile, but loading one never puts an older list in place
-- of the one you have now: it only fills a list that is empty (on a new computer, say). What stands together in one pair
-- of brackets belongs together, and goes by the first of them.
M.MINE = {
	ShaggyLootDB = { { "junk" }, { "keep" } },
	ShaggyMacroDB = { { "macros", "nextId", "rotations", "log", "example", "exampleFirst", "clearLine", "allErrors" } },
	ShaggyTalentsDB = { { "builds" } },
	ShaggyOutfitsCharDB = { { "looks" } },
	ShaggyAlertDB = { { "own" } },
	ShaggyAuctionsDB = { { "auctions.ignore" }, { "auctions.items" } },
	ShaggyDisenchantDB = { { "disenchant.skip" } },
	ShaggyGamesDB = { { "ignored" } },
	ShaggyJournalDB = { { "fav" }, { "marks" } },
	ShaggyMapsDB = { { "qHide" }, { "rares.own" }, { "rares.ignore" } },
	ShaggyRaidsDB = { { "notes" } },
	ShaggyRecipesDB = { { "fav" } },
}

local function At(t, path)
	for k in path:gmatch("[^%.]+") do
		if type(t) ~= "table" then return nil end
		t = t[k]
	end
	return t
end
local function PutAt(t, path, v)
	local last
	for k in path:gmatch("[^%.]+") do
		if last then
			if type(t[last]) ~= "table" then
				if v == nil then return end
				t[last] = {}
			end
			t = t[last]
		end
		last = k
	end
	t[last] = v
end

-- a copy of one table's settings. (The data is taken out before copying: some of it is large)
local function CopyBut(t, skip, under)
	local out = {}
	for k, v in pairs(t) do
		local path = under .. tostring(k)
		if not skip[path] then
			if type(v) == "table" then out[k] = CopyBut(v, skip, path .. ".")
			elseif type(v) ~= "function" and type(v) ~= "userdata" then out[k] = v end
		end
	end
	return out
end
function M.ReadTable(name)
	if type(_G[name]) ~= "table" then return nil end
	local skip = {}
	for _, path in ipairs(M.DATA[name]) do skip[path] = true end
	return CopyBut(_G[name], skip, "")
end

-- puts settings back into place, the data that is there now kept
function M.PutTable(name, settings, sameCharacter)
	local now = _G[name]
	local new = CopyBut(settings, {}, "")
	if type(now) == "table" then
		for _, path in ipairs(M.DATA[name]) do PutAt(new, path, At(now, path)) end
		for _, group in ipairs(M.MINE[name] or {}) do
			local list = At(now, group[1])
			if type(list) == "table" and next(list) ~= nil then
				for _, path in ipairs(group) do PutAt(new, path, At(now, path)) end
			end
		end
		if not sameCharacter then
			for _, path in ipairs(M.OWN[name] or {}) do PutAt(new, path, At(now, path)) end
		end
	elseif not sameCharacter then
		for _, path in ipairs(M.OWN[name] or {}) do PutAt(new, path, nil) end
	end
	_G[name] = new
end

-- ------------------------------------------------------------------------------------------------
-- the game's options. It has no list of them to ask for, so they are named here. Left out on purpose: the account and
-- realm names, the language, what depends on the computer (resolution, window, graphics card, sound devices), and
-- what is not an option (tracked quests, dungeon finder choices, tutorials seen)
-- ------------------------------------------------------------------------------------------------
local OPTIONS = [[
BaseMip ChatAmbienceVolume ChatMusicVolume ChatSoundVolume CombatDamage CombatHealing CombatLogPeriodicSpells
EnableMicrophone EnableVoiceChat Gamma InboundChatVolume OutboundChatVolume PetMeleeDamage PetSpellDamage PushToTalkButton
PushToTalkSound ShowAllSpellRanks ShowClassColorInNameplate Sound_AmbienceVolume Sound_EnableAllSound Sound_EnableAmbience
Sound_EnableDSPEffects Sound_EnableEmoteSounds Sound_EnableErrorSpeech Sound_EnableHardware Sound_EnableMusic
Sound_EnablePetSounds Sound_EnableReverb Sound_EnableSFX Sound_EnableSoftwareHRTF Sound_EnableSoundWhenGameIsInBG
Sound_ListenerAtCharacter Sound_MasterVolume Sound_MusicVolume Sound_NumChannels Sound_OutputQuality Sound_SFXVolume
Sound_ZoneMusicNoDelay TerrainMip UberTooltips UnitNameEnemyGuardianName UnitNameEnemyPetName UnitNameEnemyPlayerName
UnitNameEnemyTotemName UnitNameFriendlyGuardianName UnitNameFriendlyPetName UnitNameFriendlyPlayerName
UnitNameFriendlyTotemName UnitNameNPC UnitNameNonCombatCreatureName UnitNameOwn UnitNamePlayerGuild UnitNamePlayerPVPTitle
VoiceActivationSensitivity VoiceChatMode advancedWorldMap alwaysShowActionBars assistAttack autoClearAFK autoDismountFlying
autoDismount autoLootDefault autoLootKey autoQuestProgress autoQuestWatch autoRangedCombat autoSelfCast autoStand autoUnshift
autointeract blockTrades buffDurations cameraBobbing cameraDistanceMax cameraDistanceMaxFactor cameraDistanceMoveSpeed
cameraPitchMoveSpeed cameraPitchSmoothSpeed cameraPivot cameraSavedDistance cameraSavedPitch cameraSavedVehicleDistance
cameraSmoothStyle cameraSmoothTrackingStyle cameraTerrainTilt cameraView cameraWaterCollision cameraYawMoveSpeed
cameraYawSmoothSpeed chatBubbles chatBubblesParty chatMouseScroll chatStyle checkAddonVersion colorblindMode
combatTextFloatMode componentTextureLevel consolidateBuffs conversationMode deselectOnClick desktopGamma displayFreeBagSlots
displayWorldPVPObjectives enableCombatText enablePVPNotifyAFK enableWoWMouse environmentDetail equipmentManager
extShadowQuality farclip fctAuras fctCombatState fctComboPoints fctDamageReduction fctDodgeParryMiss fctEnergyGains
fctFriendlyHealers fctHonorGains fctLowManaHealth fctPeriodicEnergyGains fctReactives fctRepChanges fctSpellMechanics
fctSpellMechanicsOther ffxDeath ffxGlow fullSizeFocusFrame groundEffectDensity groundEffectDist guildMemberNotify
guildRecruitmentChannel hidePartyInRaid lockActionBars lootUnderMouse mapQuestDifficulty maxfps maxfpsbk minimapInsideZoom
minimapTrackedInfo minimapZoom miniWorldMap mouseInvertPitch mouseInvertYaw mouseSpeed movieSubtitle nameplateAllowOverlap
nameplateShowEnemies nameplateShowEnemyGuardians nameplateShowEnemyPets nameplateShowEnemyTotems
nameplateShowFriendlyGuardians nameplateShowFriendlyPets nameplateShowFriendlyTotems nameplateShowFriends objectFade
particleDensity partyBackgroundOpacity partyStatusText petStatusText playerStatLeftDropdown playerStatRightDropdown
playerStatusText previewTalents profanityFilter projectedTextures questFadingDisable questLogCollapseFilter questPOI
removeChatDelay rotateMinimap screenEdgeFlash screenshotFormat screenshotQuality scriptErrors secureAbilityToggle shadowLevel
showArenaEnemyCastbar showArenaEnemyFrames showArenaEnemyPets showBattlefieldMinimap showCastableBuffs showCastableDebuffs
showClock showDispelDebuffs showGameTips showItemLevel showKeyring showLootSpam showNewbieTips showPartyBackground
showPartyPets showRaidRange showTargetCastbar showTargetOfTarget showTimestamps showToastBroadcast showToastConversation
showToastFriendRequest showToastOffline showToastOnline showToastWindow showTokenFrame showTokenFrameHonor showTutorials
showVKeyCastbar spamFilter specular statusTextPercentage stopAutoAttackOnTargetChange targetNearestDistance
targetNearestDistanceRadius targetOfTargetMode targetStatusText textureFilteringMode threatPlaySounds threatShowNumeric
threatWarning timeMgrAlarmEnabled timeMgrAlarmMessage timeMgrAlarmTime timeMgrUseLocalTime timeMgrUseMilitaryTime
toastDuration trackerFilter trackerSorting uiScale useUiScale violenceLevel watchFrameWidth weatherDensity
wholeChatWindowClickable worldMapOpacity xpBarText
]]

local function ReadOptions()
	local out = {}
	for name in OPTIONS:gmatch("%S+") do
		-- (one this version of the game does not have throws an error: passed over)
		local ok, v = pcall(GetCVar, name)
		if ok and v ~= nil then out[name] = tostring(v) end
	end
	return out
end
local function PutOptions(want)
	local n = 0
	for name in OPTIONS:gmatch("%S+") do
		local v = want[name]
		if type(v) == "string" then
			local ok, now = pcall(GetCVar, name)
			if ok and now ~= nil and tostring(now) ~= v and pcall(SetCVar, name, v) then n = n + 1 end
		end
	end
	return n
end

-- ------------------------------------------------------------------------------------------------
-- key bindings: every key, with every mix of Alt, Ctrl and Shift, asked for what it does
-- ------------------------------------------------------------------------------------------------
local KEYS = {}
for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789`-=[]\\;',./"):gmatch(".") do KEYS[#KEYS + 1] = c end
for i = 1, 24 do KEYS[#KEYS + 1] = "F" .. i end
for i = 0, 9 do KEYS[#KEYS + 1] = "NUMPAD" .. i end
for i = 1, 31 do KEYS[#KEYS + 1] = "BUTTON" .. i end
for k in ("SPACE TAB ENTER ESCAPE BACKSPACE INSERT DELETE HOME END PAGEUP PAGEDOWN UP DOWN LEFT RIGHT PRINTSCREEN SCROLLLOCK PAUSE NUMLOCK CAPSLOCK NUMPADPLUS NUMPADMINUS NUMPADMULTIPLY NUMPADDIVIDE NUMPADDECIMAL MOUSEWHEELUP MOUSEWHEELDOWN"):gmatch("%S+") do KEYS[#KEYS + 1] = k end
local WITH = { "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-", "ALT-SHIFT-", "ALT-CTRL-", "ALT-CTRL-SHIFT-" }

local function ReadKeys()
	local out = { set = GetCurrentBindingSet(), keys = {} }
	for _, with in ipairs(WITH) do
		for _, k in ipairs(KEYS) do
			local action = GetBindingAction(with .. k)
			if action and action ~= "" then out.keys[with .. k] = action end
		end
	end
	return out
end
local function PutKeys(want)
	if type(want.keys) ~= "table" or not next(want.keys) then return 0 end
	local n = 0
	for _, with in ipairs(WITH) do
		for _, k in ipairs(KEYS) do
			local key = with .. k
			local now, new = GetBindingAction(key) or "", want.keys[key] or ""
			if now ~= new then
				if new == "" then SetBinding(key) else SetBinding(key, new) end
				n = n + 1
			end
		end
	end
	local set = GetCurrentBindingSet()
	if n > 0 then SaveBindings(set == 2 and 2 or want.set == 2 and 2 or 1) end
	return n
end

-- ------------------------------------------------------------------------------------------------
-- macros: the shared ones and the character's own. A macro that is not in the profile is left alone
-- ------------------------------------------------------------------------------------------------
local function ReadMacros()
	local account, own = GetNumMacros()
	local out = { all = {}, own = {}, who = UnitGUID("player") }
	local function Read(list, from, to)
		for i = from, to do
			local name, icon, body = GetMacroInfo(i)
			if name then list[#list + 1] = { name, icon or "", body or "" } end
		end
	end
	Read(out.all, 1, account or 0)
	Read(out.own, 37, 36 + (own or 0))
	return out
end
local function PutMacros(want)
	local icons
	local function Icon(d)
		-- (a macro that shows its spell's icon has the question mark)
		if d[3]:find("^#show") or d[3]:find("\n#show") then return 1 end
		if not icons then
			icons = {}
			for i = GetNumMacroIcons() or 0, 1, -1 do
				local t = GetMacroIconInfo(i)
				if t then icons[t:lower()] = i end
			end
		end
		return icons[d[2]:lower()] or 1
	end
	local n, full = 0, 0
	local function Put(list, base, most)
		local seen = {}
		for _, d in ipairs(list) do
			if type(d) == "table" and type(d[1]) == "string" and type(d[2]) == "string" and type(d[3]) == "string" then
				-- the first of that name, the second for the second, and so on (looked up anew each time: the game sorts them)
				seen[d[1]] = (seen[d[1]] or 0) + 1
				local count = select(base == 0 and 1 or 2, GetNumMacros()) or 0
				local nth, at = 0, nil
				for i = base + 1, base + count do
					if GetMacroInfo(i) == d[1] then nth = nth + 1 if nth == seen[d[1]] then at = i break end end
				end
				if at then
					local _, icon, body = GetMacroInfo(at)
					if body ~= d[3] or not d[3]:find("#show", 1, true) and (icon or ""):lower() ~= d[2]:lower() then EditMacro(at, d[1], Icon(d), d[3]) n = n + 1 end
				elseif count < most then
					CreateMacro(d[1], Icon(d), d[3], base > 0)
					n = n + 1
				else full = full + 1 end
			end
		end
	end
	Put(want.all or {}, 0, 36)
	if want.who == UnitGUID("player") then Put(want.own or {}, 36, 18) end
	return n, full
end

-- ------------------------------------------------------------------------------------------------
-- chat windows, what each shows, and the chat colors
-- ------------------------------------------------------------------------------------------------
local function ReadChat()
	local out = { windows = {}, colors = {} }
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local w = { info = { GetChatWindowInfo(i) }, groups = { GetChatWindowMessages(i) }, channels = {} }
		-- (a list with holes in it would not survive: what is missing is written as false)
		for k = 1, 10 do if w.info[k] == nil then w.info[k] = false end end
		local ch = { GetChatWindowChannels(i) }
		for k = 1, #ch, 2 do w.channels[#w.channels + 1] = ch[k] end
		if GetChatWindowSavedPosition then
			local point, x, y = GetChatWindowSavedPosition(i)
			if point then w.pos = { point, x, y } end
			local wide, high = GetChatWindowSavedDimensions(i)
			if wide then w.size = { wide, high } end
		end
		out.windows[i] = w
	end
	for kind, c in pairs(ChatTypeInfo or {}) do
		if type(c) == "table" and c.r then out.colors[kind] = { c.r, c.g, c.b, c.colorNameByClass and true or false } end
	end
	return out
end
local function PutChat(want)
	for i, w in pairs(want.windows or {}) do
		if type(i) == "number" and type(w) == "table" and type(w.info) == "table" then
			local name, size, r, g, b, a, shown, locked, docked, still = unpack(w.info, 1, 10)
			if name then SetChatWindowName(i, name) end
			if size and size > 0 then SetChatWindowSize(i, size) end
			if r then SetChatWindowColor(i, r, g, b) end
			if a then SetChatWindowAlpha(i, a) end
			SetChatWindowShown(i, shown or nil)
			SetChatWindowLocked(i, locked or nil)
			SetChatWindowDocked(i, docked or nil)
			if SetChatWindowUninteractable then SetChatWindowUninteractable(i, still or nil) end
			local keep = {}
			for _, group in ipairs(w.groups or {}) do keep[group] = true AddChatWindowMessages(i, group) end
			for _, group in ipairs({ GetChatWindowMessages(i) }) do if not keep[group] then RemoveChatWindowMessages(i, group) end end
			for _, channel in ipairs(w.channels or {}) do AddChatWindowChannel(i, channel) end
			if w.pos and SetChatWindowSavedPosition then SetChatWindowSavedPosition(i, w.pos[1], w.pos[2], w.pos[3]) end
			if w.size and SetChatWindowSavedDimensions then SetChatWindowSavedDimensions(i, w.size[1], w.size[2]) end
		end
	end
	for kind, c in pairs(want.colors or {}) do
		local now = ChatTypeInfo and ChatTypeInfo[kind]
		if type(now) == "table" and type(c) == "table" then
			if now.r ~= c[1] or now.g ~= c[2] or now.b ~= c[3] then ChangeChatColor(kind, c[1], c[2], c[3]) end
			if SetChatColorNameByClass and (now.colorNameByClass and true or false) ~= c[4] then SetChatColorNameByClass(kind, c[4]) end
		end
	end
end

-- ------------------------------------------------------------------------------------------------
-- all of it together. One part that fails does not take the others with it
-- ------------------------------------------------------------------------------------------------
local PARTS = {
	{ "options", ReadOptions, PutOptions },
	{ "keys", ReadKeys, PutKeys },
	{ "macros", ReadMacros, PutMacros },
	{ "chat", ReadChat, PutChat },
	{ "bars", function() local out = { GetActionBarToggles() } for i = 1, 5 do out[i] = out[i] and true or false end return out end,
		function(want) local function On(i) return want[i] and 1 or nil end SetActionBarToggles(On(1), On(2), On(3), On(4), On(5)) end },
}
function M.ReadGame()
	local out = {}
	for _, p in ipairs(PARTS) do
		local ok, v = pcall(p[2])
		if ok then out[p[1]] = v else geterrorhandler()(v) end
	end
	return out
end
function M.PutGame(game)
	local failed = {}
	for _, p in ipairs(PARTS) do
		if type(game[p[1]]) == "table" then
			local ok, err = pcall(p[3], game[p[1]])
			if not ok then failed[#failed + 1] = p[1] geterrorhandler()(err) end
		end
	end
	return failed
end
