-- Town of Terror - Scoreboard Colors (CLIENT) - highlights a dead, body-found custom-role player's row in their role color

if not CLIENT then return end

function TOT_RegisterRoleScoreboard(role_data)
	if not role_data.color then return end

	-- role_data.scoreboard_color lets a role override just its scoreboard tint without changing halos/HUD elsewhere
	local sb_role_data = {}
	for k, v in pairs(role_data) do sb_role_data[k] = v end
	sb_role_data.color = role_data.scoreboard_color or role_data.color

	hook.Add("TTTScoreboardRowColorForPlayer", "TOTScoreboard_" .. role_data.name, function(ply)
		if not IsValid(ply) or ply:GetRole() ~= role_data.id then return end

		if not ply:Alive() and ply:GetNWBool("body_found", false) then
			return TOT_ActiveScoreboardSkin()(ply, sb_role_data)
		end

		-- innocent-team roles (survivalist etc) don't get teammate visibility, so no alive tint for them
		if ply:Alive() and not role_data.is_innocent_team then
			return ColorAlpha(sb_role_data.color, 30)
		end
	end)
end
