--[[
	ShaggyHub: "Speed" (what the addons cost) is a page of ShaggyAnalytics now. /shub speed and /shub perf go there when it is
	installed, and say so when it is not. ShaggyHub works the same without it.
]]
local H = ShaggyHub
if not H then return end

function H.Speed(word, rest)
	local go = SlashCmdList["SHAGGYANALYTICS"]
	if go then go(rest ~= "" and "speed " .. rest or word) return end
	DEFAULT_CHAT_FRAME:AddMessage("|cffc79c6eShaggyHub|r: the speed test is in ShaggyAnalytics now, which is not loaded.")
end

-- the tests kept here before: ShaggyAnalytics has taken them by now, if it is there
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	local old = type(ShaggyHubDB) == "table" and ShaggyHubDB.perf
	if type(old) ~= "table" then return end
	if old.ours then SetCVar("scriptProfile", "0") end
	ShaggyHubDB.perf = nil
end)
