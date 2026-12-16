-- Town of Terror - Default Scoreboard Skin (CLIENT)

if not CLIENT then return end

TOT_RegisterScoreboardSkin("default", function(ply, role_data)
	return ColorAlpha(role_data.color, 100)
end)
