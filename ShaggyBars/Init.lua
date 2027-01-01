-- ShaggyBars: everything is built once its saved settings are loaded
local SB = ShaggyBars
if not SB then return end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, name)
	if event == "ADDON_LOADED" and name == "ShaggyBars" then
		self:UnregisterEvent("ADDON_LOADED")
		if SB.off or Bartender4 then SB.off = true return end
		-- the "Blizzard Default" setup: nothing of ShaggyBars is built, so the game's own bars, frames, nameplates and
		-- cast bar are all there untouched. (/sbars asks whether to switch ShaggyBars back on)
		if SB.Char().gameUI then SB.off, SB.gameUI = true, true return end
		SB.DB()
		SB.UseFont()
		-- each part on its own: one that fails says so and the rest still load
		for _, step in ipairs({ "Import", "BuildCooldowns", "HideBlizzard", "BuildActionBars", "BuildMiscBars", "BuildModules", "BuildCastBars", "BuildHeal", "BuildPlates", "BuildUnits", "BuildMeter", "BuildOverlay" }) do
			if SB[step] then
				local ok, err = pcall(SB[step])
				if not ok then SB.Print(step .. ": " .. tostring(err)) end
			end
		end
		SB.built = true
	elseif event == "PLAYER_LOGIN" and SB.built then
		if SB.ImportBindings then SB.ImportBindings() end
		SB.Overrides()
		SB.RefreshAll()
	end
end)
