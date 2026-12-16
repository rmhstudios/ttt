-- Town of Terror - Role Registration (SERVER): turns ROLE.convars into real ConVars, tags corpses, adds force-role admin commands

if not SERVER then return end

CreateConVar("ttt_randomnewroles", "1", {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "0=Standard, 1=All Random, 2=Only one role")

local OriginalRegisterTOTRole = RegisterTOTRole

function RegisterTOTRole(role_data)
	role_data = OriginalRegisterTOTRole(role_data)
	if not role_data then return nil end

	-- FCVAR_REPLICATED so client-side code (e.g. TTTPlayerSpeedModifier) can actually read these
	for cvar_name, cvar_data in pairs(role_data.convars) do
		CreateConVar("ttt_" .. role_data.name_lower .. "_" .. cvar_name, tostring(cvar_data.default),
			{FCVAR_NOTIFY, FCVAR_ARCHIVE, FCVAR_REPLICATED}, cvar_data.description or "")
	end

	hook.Add("TTTOnCorpseCreated", "TOTCorpse_" .. role_data.name, function(rag, ply)
		if IsValid(rag) and IsValid(ply) and ply:GetRole() == role_data.id then
			rag.was_role = role_data.id
			rag:SetNWInt("role", role_data.id)
			rag.TOTCustomRole = role_data.id
		end
	end)

	concommand.Add("ttt_force_" .. role_data.name_lower, function(ply, cmd, args)
		if IsValid(ply) and not ply:IsAdmin() then return end

		local target = ply
		if args[1] then
			for _, p in ipairs(player.GetAll()) do
				if string.find(string.lower(p:Nick()), string.lower(args[1]), 1, true) then
					target = p
					break
				end
			end
		end
		if not IsValid(target) then return end

		local old_role = target:GetRole()
		target:SetRole(role_data.id)

		net.Start("TOT_Role")
		net.WriteUInt(role_data.id, 8)
		net.Send(target)

		hook.Call("TTTPlayerRoleAssigned", nil, target, role_data.id)
		hook.Call("TTTPlayerRoleChanged", nil, target, old_role, role_data.id)
		SendFullStateUpdate()
	end)

	return role_data
end
