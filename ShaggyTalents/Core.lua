--[[
	ShaggyTalents (new code by Shaggy): your three talent trees side by side in one window, and builds you can plan
	ahead, keep, share and spend.
	  Current talents   what you have now (and your second spec, if you have one), to look at
	  Builds            plans of your own: click a talent to add a point, right-click to take one back. A plan keeps
	                    to the game's rules (five points a row, the talents others need) and may run to level 80.
	  Apply             spends your free points the way the build says, in an order the game accepts. With fewer
	                    points than the build needs it spends what you have: a build is also a path to level by.
	  Share             a build as a link (the kind talent sites use) or as text, and a build made from a link.
	The N key and the talent button open this window; Shift with either, or /stalents game, opens the game's own
	(for glyphs). With two specs, "Main Spec" and "Off Spec" under the list switch between them (both can be renamed). /stalents
	Settings: ShaggyTalentsDB (the account: the builds of each class) and ShaggyTalentsCharDB (this character).
]]
ShaggyTalents = {}
local ST = ShaggyTalents
local floor, max, min = math.floor, math.max, math.min

ST.MAX_POINTS = 71          -- at level 80: a point a level from 10 on
ST.ROW_POINTS = 5           -- points in the rows above that open the next row

function ST.DB()
	if type(ShaggyTalentsDB) ~= "table" then ShaggyTalentsDB = {} end
	local db = ShaggyTalentsDB
	if db.replace == nil then db.replace = true end
	if type(db.builds) ~= "table" then db.builds = {} end
	return db
end

function ST.Char()
	if type(ShaggyTalentsCharDB) ~= "table" then ShaggyTalentsCharDB = {} end
	return ShaggyTalentsCharDB
end

function ST.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyTalents|r: " .. tostring(msg)) end

function ST.Class() return (select(2, UnitClass("player"))) or "?" end

-- ------------------------------------------------------------------------------------------------
-- the trees, as the game tells them: ST.Trees()[tab] = { name, icon, background (the game's art for it), talents = { [index] = t }, order = { index... } }
-- t = { name, icon, tier, col, max, needs = { index of a talent that must be full first, ... } }
-- order: by row, then by column (the order talent links are written in)
-- ------------------------------------------------------------------------------------------------
local trees
function ST.Trees()
	if trees then return trees end
	local tabs = GetNumTalentTabs and GetNumTalentTabs() or 0
	if tabs == 0 then return nil end
	local out = {}
	for tab = 1, tabs do
		local name, icon, _, background = GetTalentTabInfo(tab)
		local tree = { name = name, icon = icon, background = background, talents = {}, order = {} }
		local n = GetNumTalents(tab) or 0
		if n == 0 then return nil end
		local at = {}
		for i = 1, n do
			local tname, ticon, tier, col, _, maxRank = GetTalentInfo(tab, i)
			if not tname then return nil end
			tree.talents[i] = { name = tname, icon = ticon, tier = tier, col = col, max = maxRank, needs = {} }
			tree.order[#tree.order + 1] = i
			at[tier * 10 + col] = i
		end
		for i = 1, n do
			-- (tier, column, and two flags for each talent this one needs)
			local p = { GetTalentPrereqs(tab, i) }
			local step = (#p % 4 == 0) and 4 or 3
			for k = 1, #p, step do
				local need = p[k] and p[k + 1] and at[p[k] * 10 + p[k + 1]]
				if need then tinsert(tree.talents[i].needs, need) end
			end
		end
		table.sort(tree.order, function(a, b)
			local x, y = tree.talents[a], tree.talents[b]
			if x.tier ~= y.tier then return x.tier < y.tier end
			return x.col < y.col
		end)
		out[tab] = tree
	end
	trees = out
	return trees
end

-- ------------------------------------------------------------------------------------------------
-- a plan: plan[tab][index] = points. The rules of the game, for adding and taking back a point.
-- ------------------------------------------------------------------------------------------------
function ST.NewPlan()
	local p = {}
	for tab in ipairs(ST.Trees() or {}) do p[tab] = {} end
	return p
end

function ST.CopyPlan(plan)
	local p = ST.NewPlan()
	for tab, t in pairs(plan) do if p[tab] then for i, v in pairs(t) do if v > 0 then p[tab][i] = v end end end end
	return p
end

-- what you have now (group: 1 or 2, a spec; the active one if not given)
function ST.Actual(group)
	local p = ST.NewPlan()
	for tab, tree in ipairs(ST.Trees() or {}) do
		for i in pairs(tree.talents) do
			local _, _, _, _, rank = GetTalentInfo(tab, i, false, false, group)
			if rank and rank > 0 then p[tab][i] = rank end
		end
	end
	return p
end

function ST.TabTotal(plan, tab, belowTier)
	local n = 0
	local tree = ST.Trees()[tab]
	for i, v in pairs(plan[tab] or {}) do
		if not belowTier or tree.talents[i].tier < belowTier then n = n + v end
	end
	return n
end

function ST.Total(plan)
	local n = 0
	for tab in ipairs(ST.Trees() or {}) do n = n + ST.TabTotal(plan, tab) end
	return n
end

function ST.Summary(plan)
	local s = {}
	for tab in ipairs(ST.Trees() or {}) do s[#s + 1] = ST.TabTotal(plan, tab) end
	return table.concat(s, "/")
end

-- may a point go here? (cap: how many points the plan may hold; nil = a level 80's)
function ST.CanAdd(plan, tab, i, cap)
	local t = ST.Trees()[tab].talents[i]
	local have = plan[tab][i] or 0
	if have >= t.max then return false, "full" end
	if ST.Total(plan) >= (cap or ST.MAX_POINTS) then return false, "points" end
	if ST.TabTotal(plan, tab, t.tier) < (t.tier - 1) * ST.ROW_POINTS then return false, "row" end
	for _, need in ipairs(t.needs) do
		if (plan[tab][need] or 0) < ST.Trees()[tab].talents[need].max then return false, "needs", need end
	end
	return true
end

-- may a point be taken back? Not when a talent that needs this one has points, nor when a lower row would be
-- left without the points above it that it needs.
function ST.CanRemove(plan, tab, i)
	local tree = ST.Trees()[tab]
	local t = tree.talents[i]
	if (plan[tab][i] or 0) <= 0 then return false, "none" end
	for j, other in pairs(tree.talents) do
		if (plan[tab][j] or 0) > 0 then
			for _, need in ipairs(other.needs) do if need == i then return false, "needed", j end end
		end
	end
	for j, other in pairs(tree.talents) do
		if (plan[tab][j] or 0) > 0 and other.tier > t.tier then
			if ST.TabTotal(plan, tab, other.tier) - 1 < (other.tier - 1) * ST.ROW_POINTS then return false, "row", j end
		end
	end
	return true
end

-- is a whole plan one the game would allow? (a build read from a link is checked with this)
function ST.Valid(plan)
	if ST.Total(plan) > ST.MAX_POINTS then return false, "more points than a level 80 has" end
	for tab, tree in ipairs(ST.Trees()) do
		for i, v in pairs(plan[tab]) do
			local t = tree.talents[i]
			if not t or v > t.max then return false, "a talent with more points than it takes" end
			if v > 0 then
				if ST.TabTotal(plan, tab, t.tier) < (t.tier - 1) * ST.ROW_POINTS then return false, "a talent in a row that is not open" end
				for _, need in ipairs(t.needs) do
					if (plan[tab][need] or 0) < tree.talents[need].max then return false, "a talent without the one it needs" end
				end
			end
		end
	end
	return true
end

-- ------------------------------------------------------------------------------------------------
-- a plan as text: the points of each tree in a row of digits (by row, then column; the noughts at the end left
-- off), the three trees joined by dashes: "0503-05032-". Talent sites write their links this way.
-- ------------------------------------------------------------------------------------------------
local SLUG = { DEATHKNIGHT = "death-knight" }
function ST.Slug(class) return SLUG[class] or (class or ""):lower() end

function ST.Encode(plan)
	local parts = {}
	for tab, tree in ipairs(ST.Trees()) do
		local d = {}
		for _, i in ipairs(tree.order) do d[#d + 1] = tostring(plan[tab][i] or 0) end
		parts[tab] = (table.concat(d):gsub("0+$", ""))
	end
	return table.concat(parts, "-")
end

function ST.Link(plan)
	return "https://www.wowhead.com/wotlk/talent-calc/" .. ST.Slug(ST.Class()) .. "/" .. ST.Encode(plan)
end

-- text or a link -> a plan; nil and why when it is not one for this class
function ST.Decode(text)
	local T = ST.Trees()
	if not T then return nil, "the talents are not known yet" end
	text = (text or ""):gsub("%s+", "")
	if text == "" then return nil, "nothing to read" end
	-- a link names its class
	local slug = text:match("talent%-calc/([%a%-]+)/")
	if slug and slug:lower() ~= ST.Slug(ST.Class()) then return nil, "that build is for another class (" .. slug .. ")" end
	-- (what follows an underscore are glyphs: left out) the build is the last run of digits and dashes
	text = text:gsub("_.*$", "")
	local code
	for run in text:gmatch("[%d%-]+") do if run:find("%d") then code = run end end
	if not code then return nil, "no build found in that text" end
	local parts = {}
	if code:find("%-") then
		for part in (code .. "-"):gmatch("(%d*)%-") do parts[#parts + 1] = part end
	else
		-- one long row of digits: cut by the size of each tree
		local at = 1
		for tab, tree in ipairs(T) do
			parts[tab] = code:sub(at, at + #tree.order - 1)
			at = at + #tree.order
		end
		if at <= #code then return nil, "that build has more talents than this class" end
	end
	if #parts > #T then return nil, "that build has more trees than this class" end
	local plan = ST.NewPlan()
	for tab, tree in ipairs(T) do
		local digits = parts[tab] or ""
		if #digits > #tree.order then return nil, "that build has more talents than this class" end
		for k = 1, #digits do
			local v = tonumber(digits:sub(k, k))
			if v and v > 0 then plan[tab][tree.order[k]] = v end
		end
	end
	local ok, why = ST.Valid(plan)
	if not ok then return nil, "that is not a build this class can have: " .. why end
	return plan
end

-- ------------------------------------------------------------------------------------------------
-- the builds of this class: ST.Builds() = { { name = , code = }, ... }
-- ------------------------------------------------------------------------------------------------
function ST.Builds()
	local db = ST.DB()
	local class = ST.Class()
	if type(db.builds[class]) ~= "table" then db.builds[class] = {} end
	return db.builds[class]
end

function ST.Find(name)
	for i, b in ipairs(ST.Builds()) do if b.name == name then return b, i end end
end

ST.NAME_MAX = 18            -- letters in the name of a build or a spec (what fits its line of the list)

local function FreeName(name)
	name = (name or ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, ST.NAME_MAX):gsub("%s+$", "")
	if name == "" then name = "Build" end
	if not ST.Find(name) then return name end
	-- taken: the same name with a number, still within the limit
	local n = 2
	while true do
		local tail = " " .. n
		local try = name:sub(1, ST.NAME_MAX - #tail):gsub("%s+$", "") .. tail
		if not ST.Find(try) then return try end
		n = n + 1
	end
end

function ST.Save(name, plan)
	local b = { name = FreeName(name), code = ST.Encode(plan) }
	tinsert(ST.Builds(), b)
	return b
end

function ST.Rename(b, name)
	if not b or (name or ""):gsub("%s", "") == "" or name == b.name then return end
	b.name = nil
	b.name = FreeName(name)
end

function ST.Delete(b)
	local _, i = ST.Find(b and b.name)
	if i then tremove(ST.Builds(), i) end
end

function ST.PlanOf(b) return (b and ST.Decode(b.code)) or ST.NewPlan() end

-- ------------------------------------------------------------------------------------------------
-- spending: the points still to go to reach a plan, in an order the game takes (the tree with the most points
-- first, each tree from the top), no more of them than you have free
-- ------------------------------------------------------------------------------------------------
function ST.Free() return (GetUnspentTalentPoints and GetUnspentTalentPoints(false, false, GetActiveTalentGroup and GetActiveTalentGroup() or 1)) or 0 end

-- queue = { { tab, index }, ... }; also: how many the plan still needs in all, and a talent you have that the plan
-- does not (then nothing is spent: the plan cannot be reached without a reset at a trainer)
function ST.Queue(plan, free)
	local T = ST.Trees()
	local have = ST.Actual()
	local missing = 0
	for tab, tree in ipairs(T) do
		for i in pairs(tree.talents) do
			local a, p = have[tab][i] or 0, plan[tab][i] or 0
			if a > p then return {}, 0, tree.talents[i].name end
			missing = missing + (p - a)
		end
	end
	local tabs = {}
	for tab in ipairs(T) do tabs[#tabs + 1] = tab end
	table.sort(tabs, function(a, b)
		local x, y = ST.TabTotal(plan, a), ST.TabTotal(plan, b)
		if x ~= y then return x > y end
		return a < b
	end)
	local queue = {}
	local left = min(free or ST.Free(), missing)
	local moved = true
	while left > 0 and moved do
		moved = false
		for _, tab in ipairs(tabs) do
			for _, i in ipairs(T[tab].order) do
				while left > 0 and (have[tab][i] or 0) < (plan[tab][i] or 0) and ST.CanAdd(have, tab, i, 999) do
					have[tab][i] = (have[tab][i] or 0) + 1
					queue[#queue + 1] = { tab, i }
					left = left - 1
					moved = true
				end
			end
		end
	end
	return queue, missing
end

-- one point at a time: the next is asked for when the game has given the one before
local run = CreateFrame("Frame")
run:Hide()
local job

local function Rank(tab, i) return (select(5, GetTalentInfo(tab, i))) or 0 end

local function Finish(msg)
	job = nil
	run:Hide()
	if msg then ST.Print(msg) end
	if ST.Refresh then ST.Refresh() end
end

run:SetScript("OnUpdate", function(self, e)
	if not job then self:Hide() return end
	local step = job.queue[job.at]
	if not step then Finish(("%d talent %s spent."):format(job.at - 1, job.at == 2 and "point" or "points")) return end
	if job.waiting then
		if Rank(step[1], step[2]) > job.before then
			job.waiting, job.tries = nil, 0
			job.at = job.at + 1
			if ST.Refresh then ST.Refresh() end
			return
		end
		job.t = job.t + e
		if job.t < 2 then return end
		-- no answer: once more, then stop
		job.waiting = nil
		job.tries = (job.tries or 0) + 1
		if job.tries > 2 then
			Finish(("stopped after %d of %d points: the game did not take the next one (%s)."):format(job.at - 1, #job.queue,
				ST.Trees()[step[1]].talents[step[2]].name))
		end
		return
	end
	job.before = Rank(step[1], step[2])
	job.waiting, job.t = true, 0
	LearnTalent(step[1], step[2])
end)

function ST.Applying() return job and (job.at - 1), job and #job.queue end

function ST.Apply(plan, quiet)
	if job then return end
	local queue, missing, extra = ST.Queue(plan)
	if extra then
		if not quiet then ST.Print("you have a talent this build does not (" .. extra .. "): reset your talents at a trainer first.") end
		return
	end
	if #queue == 0 then
		if not quiet then ST.Print(missing == 0 and "you already have this build." or "no free talent points to spend.") end
		return
	end
	job = { queue = queue, at = 1, tries = 0 }
	run:Show()
	return #queue, missing
end

function ST.Stop() if job then Finish(("stopped after %d of %d points."):format(job.at - 1, #job.queue)) end end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED" }) do
	ev:RegisterEvent(e)
end
ev:SetScript("OnEvent", function(self, event, arg1)
	if event == "PLAYER_LOGIN" then
		-- the N key and the talent button: the game opens its window, then it is put away and this one opens.
		-- (Its own code is left as it is: glyphs are set in it.) Shift, or /stalents game, leaves the game's open.
		hooksecurefunc("ToggleTalentFrame", function()
			if ST.passing or not ST.DB().replace or IsShiftKeyDown() then return end
			if (UnitLevel("player") or 0) < 10 then return end
			local game = rawget(_G, "PlayerTalentFrame")
			if game and game:IsShown() then HideUIPanel(game) end
			ShaggyTalents_Toggle()
		end)
		return
	end
	if ST.Refresh then ST.Refresh() end
end)

-- the game's own talent window (glyphs live there)
function ST.GameWindow()
	ST.passing = true
	pcall(ToggleTalentFrame)
	ST.passing = nil
end

function ShaggyTalents_Toggle()
	if ST.ToggleWindow then ST.ToggleWindow() end
end

SLASH_SHAGGYTALENTS1, SLASH_SHAGGYTALENTS2 = "/stalents", "/shaggytalents"
SlashCmdList["SHAGGYTALENTS"] = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg == "game" then ST.GameWindow()
	elseif msg == "stop" then ST.Stop()
	else ShaggyTalents_Toggle() end
end
