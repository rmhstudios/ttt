-- Town of Terror - Prep Round Cleanup (SERVER): only the universal reset, role-specific cleanup goes in that role's own ROLE.TTTPrepareRound

if not SERVER then return end

hook.Add("TTTPrepareRound", "TOTGlobalPrepReset", function()
	for _, ply in ipairs(player.GetAll()) do
		if not IsValid(ply) then continue end

		ply:SetRole(ROLE_INNOCENT)
		ply:SetNWString("health", "") -- fixes "Badly Wounded" persisting between rounds

		if ply:Alive() and ply:HasWeapon("weapon_ttt_unarmed") then
			timer.Simple(0.1, function()
				if IsValid(ply) and ply:Alive() then
					ply:SelectWeapon("weapon_ttt_unarmed")
				end
			end)
		end
	end
end)
