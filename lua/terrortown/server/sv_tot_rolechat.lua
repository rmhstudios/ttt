-- Town of Terror - Role Chat (SERVER): replaces GM:PlayerSay since vanilla's RoleChatMsg is a local function with no global to override, sends 8-bit role uniformly

if not SERVER then return end

hook.Add("Initialize", "TOTOverridePlayerSayRoleChat", function()
	timer.Simple(0, function()
		local OriginalPlayerSay = GAMEMODE.PlayerSay

		function GAMEMODE:PlayerSay(ply, text, team_only)
			if GetRoundState() == ROUND_ACTIVE and team_only and ply:Team() ~= TEAM_SPEC and ply:IsSpecial() then
				net.Start("TTT_RoleChat")
				net.WriteUInt(ply:GetRole(), 8)
				net.WritePlayer(ply)
				net.WriteString(text)
				-- RMH: traitor-team roles share traitor chat (GetTraitorFilter uses the extended GetTraitor)
				if ply:GetTraitor() then
					net.Send(GetTraitorFilter())
				else
					net.Send(GetRoleFilter(ply:GetRole()))
				end
				return ""
			end

			return OriginalPlayerSay(self, ply, text, team_only)
		end
	end)
end)
