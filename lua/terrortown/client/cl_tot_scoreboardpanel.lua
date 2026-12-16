-- Town of Terror - Scoreboard Panel Skin Hook (CLIENT)

if not CLIENT then return end

hook.Add("Initialize", "TOTOverrideScoreboardPanel", function()
	timer.Simple(0, function()
		TOT_RegisterScoreboardPanelSkin("default", "TTTScoreboard")

		function GAMEMODE:ScoreboardCreate()
			if sboard_panel then
				sboard_panel:Remove()
				sboard_panel = nil
			end

			sboard_panel = vgui.Create(TOT_ActiveScoreboardPanelSkin())
		end

		-- ScoreboardHide only hides the panel, never destroys it, so it'd otherwise never pick up a skin change until next map load. tot_scoreboard_panel is server-only (not replicated), so there's no client-side convar to hook a change callback onto - poll the global instead
		local last_skin = TOT_ActiveScoreboardPanelSkin()
		timer.Create("TOTPollScoreboardPanelSkin", 1, 0, function()
			local current = TOT_ActiveScoreboardPanelSkin()
			if current ~= last_skin then
				last_skin = current
				if sboard_panel then
					sboard_panel:Remove()
					sboard_panel = nil
				end
			end
		end)
	end)
end)
