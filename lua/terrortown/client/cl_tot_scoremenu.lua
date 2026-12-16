-- Town of Terror - Score Menu Skin Hook (CLIENT)

if not CLIENT then return end

hook.Add("Initialize", "TOTOverrideScoreMenu", function()
	timer.Simple(0, function()
		if not CLSCORE then return end

		TOT_RegisterScoreMenuSkin("default", CLSCORE.ShowPanel)

		function CLSCORE:ShowPanel()
			TOT_ActiveScoreMenuSkin()(self)
		end
	end)
end)
