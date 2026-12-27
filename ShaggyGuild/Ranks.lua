--[[
	ShaggyGuild: changing the rank of one or of many, and removing. The server moves a member one rank at a time and says so to
	the whole guild, so a change of several ranks is several steps; they go out one after another, a few a second.
	Its rules: you can move only those below you, and nobody up to your own rank.
]]
local SG = ShaggyGuild
if not SG or SG.Plan then return end
local EVERY = 0.35
local job                                -- { steps, at, wait, want, done, what }

function SG.MyRank() return (select(3, GetGuildInfo("player"))) or 99 end
local function Lowest() return (GuildControlGetNumRanks() or 1) - 1 end
function SG.RankName(ri) return GuildControlGetRankName(ri + 1) or ("Rank " .. ri) end

-- the ranks you may give, the highest first
function SG.RanksToGive()
	local out = {}
	for ri = SG.MyRank() + 1, Lowest() do out[#out + 1] = ri end
	return out
end

-- where somebody would end up: the new rank, or nil and why not. how: "up", "down", or a rank's number
function SG.NewRank(name, how)
	local r, mine = SG.rows[name], SG.MyRank()
	if not r then return nil, "not in the guild" end
	if name == SG.Me() then return nil, "that is you" end
	if r.ri <= mine then return nil, "not below you" end
	local to = how == "up" and r.ri - 1 or how == "down" and r.ri + 1 or how
	if to == r.ri then return nil, "has that rank" end
	if to < r.ri then
		if not CanGuildPromote() then return nil, "you may not promote" end
		if to <= mine then return nil, "as high as you may make it" end
	else
		if not CanGuildDemote() then return nil, "you may not demote" end
		if to > Lowest() then return nil, "has the lowest rank" end
	end
	return to
end
function SG.MayRemove(name)
	local r = SG.rows[name]
	return r and name ~= SG.Me() and CanGuildRemove() and r.ri > SG.MyRank() and true or false
end

-- what would be done for these people: { { name, from, to }, ... }, { { name, why }, ... }
function SG.Plan(names, how)
	local go, stay = {}, {}
	for _, name in ipairs(names) do
		local to, why = SG.NewRank(name, how)
		if to then go[#go + 1] = { name, SG.rows[name].ri, to } else stay[#stay + 1] = { name, why } end
	end
	return go, stay
end

local function Names(list, most)
	local t = {}
	for k, x in ipairs(list) do
		if k > most then t[#t + 1] = ("and %d more"):format(#list - most) break end
		t[#t + 1] = x[1]
	end
	return table.concat(t, ", ")
end
local function LeftOut(stay)
	if #stay == 0 then return "" end
	local why, order = {}, {}
	for _, x in ipairs(stay) do
		if not why[x[2]] then why[x[2]] = {} order[#order + 1] = x[2] end
		tinsert(why[x[2]], x)
	end
	local t = {}
	for _, w in ipairs(order) do t[#t + 1] = Names(why[w], 4) .. " (" .. w .. ")" end
	return "\n\n|cff999999Left out: " .. table.concat(t, "; ") .. "|r"
end

StaticPopupDialogs["SHAGGYGUILD_RANK"] = { text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = 1, hideOnEscape = 1,
	OnAccept = function(self) SG.Run(self.data) end }
StaticPopupDialogs["SHAGGYGUILD_REMOVE"] = { text = "%s", button1 = "Remove", button2 = CANCEL, timeout = 0, whileDead = 1, hideOnEscape = 1, showAlert = 1,
	OnAccept = function(self) SG.Run(self.data) end }
-- (several at once: a word to type, as when a good item is destroyed)
local function Typed(self) return strtrim(self.editBox:GetText() or ""):upper() == "REMOVE" end
StaticPopupDialogs["SHAGGYGUILD_REMOVE_MANY"] = { text = "%s\n\nType REMOVE to do it.", button1 = "Remove", button2 = CANCEL, timeout = 0, whileDead = 1, hideOnEscape = 1,
	showAlert = 1, hasEditBox = 1, maxLetters = 10,
	OnShow = function(self) self.button1:Disable() self.editBox:SetText("") self.editBox:SetFocus() end,
	OnAccept = function(self) if Typed(self) then SG.Run(self.data) end end,
	EditBoxOnTextChanged = function(self)
		local p = self:GetParent()
		if Typed(p) then p.button1:Enable() else p.button1:Disable() end
	end,
	EditBoxOnEnterPressed = function(self)
		local p = self:GetParent()
		if Typed(p) then SG.Run(p.data) p:Hide() end
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end }

local function Busy()
	if job then SG.Print("still busy with the last change: wait for it, or press Stop.") return true end
end
-- asks, and then does it. One step for one person goes without asking
function SG.ChangeRanks(names, how)
	if Busy() then return end
	local go, stay = SG.Plan(names, how)
	if #go == 0 then
		SG.Print("nobody's rank can be changed that way" .. (stay[1] and (": " .. stay[1][1] .. " (" .. stay[1][2] .. ")") or "") .. ".")
		return
	end
	local steps, want = {}, {}
	for _, x in ipairs(go) do
		local op = x[3] < x[2] and "promote" or "demote"
		for _ = 1, math.abs(x[3] - x[2]) do steps[#steps + 1] = { op, x[1] } end
		want[x[1]] = x[3]
	end
	local plan = { steps = steps, want = want, people = #go }
	if #go == 1 and #steps == 1 and #names == 1 then SG.Run(plan) return end
	local words
	if #go == 1 then
		words = ("%s: from %s to %s?"):format(go[1][1], SG.RankName(go[1][2]), SG.RankName(go[1][3]))
	else
		words = (how == "up" and "Promote %d members by one rank?" or how == "down" and "Demote %d members by one rank?" or "Make %d members " .. (type(how) == "number" and SG.RankName(how):gsub("%%", "%%%%") or "") .. "?"):format(#go)
			.. "\n\n" .. Names(go, 20)
	end
	local d = StaticPopup_Show("SHAGGYGUILD_RANK", words .. LeftOut(stay))
	if d then d.data = plan end
end
function SG.Remove(names)
	if Busy() then return end
	local go, stay, steps = {}, {}, {}
	for _, name in ipairs(names) do
		if SG.MayRemove(name) then go[#go + 1] = { name } steps[#steps + 1] = { "remove", name }
		else stay[#stay + 1] = { name, name == SG.Me() and "that is you" or "you may not remove them" } end
	end
	if #go == 0 then SG.Print("you may not remove " .. (#names == 1 and names[1] or "any of them") .. ".") return end
	local many = #go > 1
	local d = StaticPopup_Show(many and "SHAGGYGUILD_REMOVE_MANY" or "SHAGGYGUILD_REMOVE",
		(many and ("Remove %d members from the guild?\n\n%s"):format(#go, Names(go, 20)) or ("Remove %s from the guild?"):format(go[1][1])) .. LeftOut(stay))
	if d then d.data = { steps = steps, gone = true, people = #go } end
end

-- ------------------------------------------------------------------------------------------------
-- doing it
-- ------------------------------------------------------------------------------------------------
local runner = CreateFrame("Frame")
runner:Hide()
function SG.Run(plan)
	if not plan or Busy() then return end
	job = { steps = plan.steps, want = plan.want, gone = plan.gone, people = plan.people, at = 0, wait = 0, heard = 0 }
	runner:Show()
	SG.Changed()
end
function SG.Working() return job and job.at, job and #job.steps end
-- the server's word that a step was taken
function SG.Did(_, _, by) if job and by == SG.Me() then job.heard = job.heard + 1 end end
local function Done(stopped)
	local j = job
	job = nil
	runner:Hide()
	local word = j.gone and "removed" or "changed"
	if stopped then SG.Print(("stopped after %d of %d steps."):format(j.heard, #j.steps))
	elseif j.heard >= #j.steps then SG.Print(j.people == 1 and "done." or ("done: %d members %s."):format(j.people, word))
	else SG.Print(("%d of %d steps were taken. The server refused the rest, or somebody else changed them first."):format(j.heard, #j.steps)) end
	SG.Ask(0.5)
	SG.Changed()
end
function SG.StopRun() if job then Done(true) end end
runner:SetScript("OnUpdate", function(self, e)
	if not job then self:Hide() return end
	job.wait = job.wait - e
	if job.wait > 0 then return end
	if not IsInGuild() then Done(true) return end
	job.at = job.at + 1
	local s = job.steps[job.at]
	if not s then
		-- (all sent: a moment for the last answers)
		if job.heard >= #job.steps or job.last then Done() return end
		job.last, job.wait, job.at = true, 2.5, job.at - 1
		return
	end
	if s[1] == "promote" then GuildPromote(s[2]) elseif s[1] == "demote" then GuildDemote(s[2]) else GuildUninvite(s[2]) end
	job.wait = EVERY
	SG.Changed()
end)
