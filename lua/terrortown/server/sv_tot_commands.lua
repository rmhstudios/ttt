-- Town of Terror - Commands (SERVER)

if not SERVER then return end

hook.Add("PlayerSay", "TOTRolesCommand", function(ply, text)
	if string.lower(text) ~= "!roles" then return end
	if not (ply:IsAdmin() or ply:IsSuperAdmin() or cvars.Bool("sv_cheats", 0)) then
		ply:ChatPrint("[Town of Terror] You must be an admin to use this command")
		return ""
	end

	ply:ChatPrint("===== Current Roles =====")
	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) and p:Team() == TEAM_TERROR then
			local role_data = GetTOTRole(p:GetRole())
			local role_name = role_data and role_data.name or p:GetRoleString()
			ply:ChatPrint(p:Nick() .. " - " .. role_name)
		end
	end
	ply:ChatPrint("========================")
	return ""
end)
