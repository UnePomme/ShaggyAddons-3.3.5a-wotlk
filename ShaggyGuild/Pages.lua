-- ShaggyGuild: the pages "History", "Recruiting" and "Message"
local SG = ShaggyGuild
if not SG or SG.MakeHistory then return end
local K = SG.Kit

-- ------------------------------------------------------------------------------------------------
-- history
-- ------------------------------------------------------------------------------------------------
-- one line of it in words (short: without the name)
function SG.Said(e, short)
	local what, who, by, more = e[2], e[3], e[4], e[5]
	local name = short and "" or SG.Named(who) .. " "
	local from = by and " by " .. (short and by or SG.Named(by)) or ""
	local words = what == "join" and "joined" or what == "left" and "left" or what == "kick" and "was removed" .. from
		or what == "promote" and "went up to |cff80ff80" .. (more or "?") .. "|r" .. from or what == "demote" and "went down to |cffff9060" .. (more or "?") .. "|r" .. from
		or what == "level" and "reached level |cffffd100" .. (more or "?") .. "|r" or what == "invite" and "was invited" .. from or what
	if short then words = words:gsub("^%l", string.upper) end
	return name .. words
end
local KINDS = { { "join", "Joined", 60 }, { "gone", "Left", 46 }, { "rank", "Ranks", 54 }, { "level", "Levels", 56 }, { "invite", "Invites", 60 } }
local OF = { join = "join", left = "gone", kick = "gone", promote = "rank", demote = "rank", level = "level", invite = "invite" }

function SG.MakeHistory(window)
	local page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()
	local list, words, shown = nil, "", {}
	local db = SG.DB()
	db.kinds = db.kinds or { join = true, gone = true, rank = true, level = true, invite = false }
	local find = K.Find(page, "ShaggyGuildHistoryFind", 170, function(t) words = t:lower() list.top = 0 SG.Redraw() end, "Part of a name or a rank.")
	find:SetPoint("TOPLEFT", 22, -43)
	local before
	for _, k in ipairs(KINDS) do
		local t = K.Tick(page, k[2], function() return db.kinds[k[1]] end, function(v) db.kinds[k[1]] = v list.top = 0 SG.Redraw() end)
		if before then t:SetPoint("LEFT", before, "RIGHT", before.gap, 0) else t:SetPoint("LEFT", find, "RIGHT", 12, 0) end
		t.gap = k[3]
		before = t
	end
	local copy = K.Button(page, "Copy", 70, function()
		local t = {}
		for k, e in ipairs(shown) do if k > 1000 then break end t[k] = date("%Y-%m-%d %H:%M", e[1]) .. "  " .. SG.Said(e) end
		K.Copy((table.concat(t, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
	end, "What is shown, as text (the newest 1000 lines).")
	copy:SetPoint("LEFT", before, "RIGHT", before.gap + 6, 0)
	list = K.List(page, {
		{ "When", 140, function(e) return "|cff999999" .. date("%b %d %Y, %H:%M", e[1]) .. "|r" end },
		{ "What", 740, function(e) return SG.Said(e) end },
	}, { x = 14, y = -70, rows = 18, click = function(e) if SG.rows[e[3]] then SG.Show(e[3]) else SG.Print(e[3] .. " is not in the guild now.") end end })
	local count = K.Text(page, 13)
	count:SetPoint("BOTTOMLEFT", 18, 16)
	local small
	function page.Fit(dw, dh, w)
		small = w < 900
		find:SetWidth(math.min(170, 170 + w - 690))
		list:Fit(18 + math.floor(dh / 18), 2, dw)
	end
	function page.Draw()
		wipe(shown)
		local g = SG.Guild()
		for k = g and #g.log or 0, 1, -1 do
			local e = g.log[k]
			if db.kinds[OF[e[2]] or ""] and (words == "" or (e[3] .. " " .. (e[4] or "") .. " " .. tostring(e[5] or "")):lower():find(words, 1, true)) then shown[#shown + 1] = e end
		end
		list:Set(shown)
		count:SetText((small and "%d shown of %d" or "%d shown of %d. It is written while you are in the game; the guild's own log fills in the last hundred things you missed."):format(#shown, g and #g.log or 0))
	end
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d) list:Wheel(d) end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, page) end
	SG.history, SG.historyList = page, list
	return page
end

-- ------------------------------------------------------------------------------------------------
-- recruiting
-- ------------------------------------------------------------------------------------------------
function SG.MakeRecruiting(window)
	local page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()
	local list, rows = nil, {}
	local label = K.Text(page, 13, "Invite")
	label:SetPoint("TOPLEFT", 16, -47)
	local box = CreateFrame("EditBox", "ShaggyGuildInvite", page, "InputBoxTemplate")
	box:SetWidth(150) box:SetHeight(20)
	box:SetAutoFocus(false)
	box:SetMaxLetters(12)
	box:SetFontObject("GameFontHighlightSmall")
	box:SetPoint("LEFT", label, "RIGHT", 12, 0)
	local function Invite()
		local name = SG.Proper(box:GetText())
		box:SetText("")
		box:ClearFocus()
		if name ~= "" then GuildInvite(name) end
	end
	box:SetScript("OnEnterPressed", Invite)
	box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	-- (as you type: whether this one was asked before)
	local known = K.Text(page, 13)
	local go = K.Button(page, "Invite", 70, Invite, "To the guild.")
	go:SetPoint("LEFT", box, "RIGHT", 6, 0)
	known:SetPoint("LEFT", go, "RIGHT", 10, 0)
	box:SetScript("OnTextChanged", function(self)
		local g, name = SG.Guild(), SG.Proper(self:GetText())
		local a = g and g.asked[name]
		known:SetText(name == "" and "" or SG.rows[name] and "|cffffd100Is in the guild already.|r" or a and ("|cffffd100Asked before, on %s: %s.|r"):format(date("%b %d", a.at), (SG.Became(name, a))) or "")
	end)
	local COLOUR = { ["in the guild"] = "|cff40ff40", joined = "|cff40ff40", left = "|cffffa040", removed = "|cffff6040", declined = "|cffff6040", waiting = "|cffffd100" }
	list = K.List(page, {
		{ "Name", 170, function(r) return SG.rows[r.name] and SG.Named(r.name) or r.name end, function(r) return r.name end },
		{ "Asked", 170, function(r) return "|cff999999" .. date("%b %d %Y, %H:%M", r.a.at) .. "|r" end, function(r) return -r.a.at end },
		{ "By", 150, function(r) return r.a.by or "" end, function(r) return r.a.by or "" end },
		{ "Times", 70, function(r) return tostring(math.max(1, r.a.n or 1)) end, function(r) return r.a.n or 1 end, true },
		{ "Answer", 320, function(r) return "    " .. (COLOUR[r.now] or "|cff999999") .. r.now:gsub("^%l", string.upper) .. (r.by and " by " .. r.by or "") .. "|r" end, function(r) return r.now end },
	}, { x = 14, y = -70, rows = 18, click = function(r) if SG.rows[r.name] then SG.Show(r.name) end end })
	list.by, list.up = 2, true
	local count = K.Text(page, 13)
	count:SetPoint("BOTTOMLEFT", 18, 16)
	function page.Fit(dw, dh, w)
		list.widths = nil
		if dw < 0 then
			list.widths = {}
			for k, c in ipairs({ 170, 170, 150, 70, 320 }) do list.widths[k] = math.floor(c * (880 + dw) / 880) end
		end
		list:Fit(18 + math.floor(dh / 18), 5, dw)
	end
	function page.Draw()
		wipe(rows)
		local g, n = SG.Guild(), {}
		for name, a in pairs(g and g.asked or {}) do
			local now, by = SG.Became(name, a)
			rows[#rows + 1] = { name = name, a = a, now = now, by = by }
			n[now] = (n[now] or 0) + 1
		end
		table.sort(rows, function(a, b) return a.name < b.name end)
		list:Set(rows)
		local may = g and CanGuildInvite()
		if may then go:Enable() else go:Disable() end
		count:SetText(("%d asked: %d in the guild, %d left, %d removed, %d declined%s"):format(#rows, n["in the guild"] or 0, n.left or 0, n.removed or 0, n.declined or 0, g and not may and "   |cff999999Your rank may not invite.|r" or ""))
	end
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d) list:Wheel(d) end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, page) end
	SG.recruit, SG.recruitList, SG.recruitBox = page, list, box
	return page
end

-- ------------------------------------------------------------------------------------------------
-- the message of the day, the guild's information, and the guild in numbers
-- ------------------------------------------------------------------------------------------------
local function Area(page, name, most, save)
	local back = K.Fill(page, "BACKGROUND", 0, 0, 0, 0.45)
	local s = CreateFrame("ScrollFrame", name, page, "UIPanelScrollFrameTemplate")
	back:SetPoint("TOPLEFT", s, "TOPLEFT", -6, 6) back:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 26, -6)
	local e = CreateFrame("EditBox", nil, s)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetMaxLetters(most)
	e:SetFontObject("GameFontHighlight")
	e:SetWidth(300) e:SetHeight(40)
	s:SetScrollChild(e)
	-- (a click below the last line is also a click into it)
	s:EnableMouse(true)
	s:SetScript("OnMouseDown", function() if e.may then e:SetFocus() end end)
	local a = { scroll = s, edit = e, was = "" }
	a.left = K.Text(page, 13)
	a.save = K.Button(page, "Save", 66, function()
		e:ClearFocus()
		a.was = e:GetText() or ""
		save(a.was)
		SG.Ask(1)
		a.Look()
	end)
	a.undo = K.Button(page, "Undo", 66, function() e:SetText(a.was) e:ClearFocus() end, "As it was.")
	function a.Look()
		local now = e:GetText() or ""
		local new = e.may and now ~= a.was
		if new then a.save:Enable() a.undo:Enable() else a.save:Disable() a.undo:Disable() end
		if e.may then a.save:Show() a.undo:Show() a.left:SetText(("|cff999999%d of %d letters|r"):format(#now, most)) else a.save:Hide() a.undo:Hide() a.left:SetText("|cff999999Your rank may not change it.|r") end
	end
	function a.Put(words, may)
		e.may = may and true or false
		e:EnableMouse(e.may)
		-- (what you are writing is not written over)
		if (e:GetText() or "") == a.was and not e:HasFocus() then a.was = words or "" e:SetText(a.was) end
		a.Look()
	end
	e:SetScript("OnTextChanged", function() a.Look() end)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	return a
end

function SG.MakeMessage(window)
	local page = CreateFrame("Frame", nil, window)
	page:SetAllPoints()
	local h1 = K.Text(page, 15, "Message of the day")
	h1:SetPoint("TOPLEFT", 16, -46)
	h1:SetTextColor(1, 0.82, 0)
	local motd = Area(page, "ShaggyGuildMotd", 128, function(words) GuildSetMOTD((words:gsub("\n", " "))) end)
	motd.scroll:SetPoint("TOPLEFT", 22, -74)
	motd.save:SetPoint("TOPLEFT", 14, -138)
	local h2 = K.Text(page, 15, "Guild information")
	h2:SetPoint("TOPLEFT", 16, -178)
	h2:SetTextColor(1, 0.82, 0)
	local info = Area(page, "ShaggyGuildInfo", 500, function(words) SetGuildInfoText(words) end)
	info.scroll:SetPoint("TOPLEFT", 22, -206)
	info.save:SetPoint("BOTTOMLEFT", 14, 14)
	for _, a in ipairs({ motd, info }) do
		a.undo:SetPoint("LEFT", a.save, "RIGHT", 4, 0)
		a.left:SetPoint("LEFT", a.undo, "RIGHT", 10, 0)
	end
	local back = K.Fill(page, "BACKGROUND", 0, 0, 0, 0.35)
	back:SetPoint("TOPLEFT", 624, -42) back:SetPoint("BOTTOMRIGHT", -12, 12)
	local pane = K.Pane(page, 632, -52, 284, 22)
	function page.Fit(dw, dh)
		local more = math.floor(dw * 0.7)
		motd.scroll:SetWidth(560 + more) motd.scroll:SetHeight(52)
		info.scroll:SetWidth(560 + more) info.scroll:SetHeight(197 + dh)
		motd.edit:SetWidth(556 + more) info.edit:SetWidth(556 + more)
		back:SetPoint("TOPLEFT", 624 + more, -42)
		pane:Fit(632 + more, window:GetWidth() - 632 - more - 24, 22 + math.floor(dh / 17))
	end
	function page.Draw()
		local g = SG.Guild()
		motd.Put(g and GetGuildRosterMOTD() or "", g and CanEditMOTD())
		info.Put(g and GetGuildInfoText() or "", g and CanEditGuildInfo())
		local out, ranks, classes, top, sum, players, week = {}, {}, {}, 0, 0, 0, 0
		for _, r in ipairs(SG.list) do
			ranks[r.ri] = (ranks[r.ri] or 0) + 1
			classes[r.class] = (classes[r.class] or 0) + 1
			sum = sum + r.level
			if r.level >= 80 then top = top + 1 end
			if not SG.Main(r.name) then players = players + 1 end
			if r.days < 7 then week = week + 1 end
		end
		local n = #SG.list
		if n > 0 then
			out[#out + 1] = { "The guild in numbers", head = true }
			out[#out + 1] = { "Members", tostring(n) }
			out[#out + 1] = { "Players (without linked alts)", tostring(players) }
			out[#out + 1] = { "Online in the last 7 days", tostring(week) }
			out[#out + 1] = { "At level 80", tostring(top) }
			out[#out + 1] = { "Average level", ("%.0f"):format(sum / n) }
			out[#out + 1] = { "" }
			out[#out + 1] = { "Ranks", head = true }
			for i = 0, (GuildControlGetNumRanks() or 1) - 1 do out[#out + 1] = { SG.RankName(i), tostring(ranks[i] or 0) } end
			out[#out + 1] = { "" }
			out[#out + 1] = { "Classes", head = true }
			local order = {}
			for c in pairs(classes) do order[#order + 1] = c end
			table.sort(order, function(a, b) if classes[a] ~= classes[b] then return classes[a] > classes[b] end return a < b end)
			for _, c in ipairs(order) do out[#out + 1] = { SG.Colour(c) .. ((rawget(_G, "LOCALIZED_CLASS_NAMES_MALE") or {})[c] or c) .. "|r", tostring(classes[c]) } end
		end
		pane:Fill(out)
	end
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, d) pane:Wheel(d) end)
	if ShaggySkin and ShaggySkin.Dress then pcall(ShaggySkin.Dress, page) end
	SG.message, SG.motd, SG.info, SG.messagePane = page, motd, info, pane
	return page
end
