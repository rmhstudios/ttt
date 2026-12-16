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
			rag.TOTCustomRole = role_data.id
			-- RMH: no public SetNWInt("role") any more - sv_tot_corpse.lua sends the role with the search result
		end
	end)

	-- ttt_force_<role> [name]: give yourself (or the first player whose name matches) this role
	concommand.Add("ttt_force_" .. role_data.name_lower, function(ply, cmd, args)
		if IsValid(ply) and not ply:IsAdmin() then return end

		local target = ply
		if args[1] then
			-- RMH: exact (case-insensitive) name first, so "Bot1" doesn't grab "Bot10"
			local needle = string.lower(table.concat(args, " "))
			target = nil
			for _, p in player.Iterator() do
				if string.lower(p:Nick()) == needle then target = p break end
			end
			if not target then
				for _, p in player.Iterator() do
					if string.find(string.lower(p:Nick()), needle, 1, true) then target = p break end
				end
			end
		end
		if not IsValid(target) then
			local msg = "[Town of Terror] ttt_force_" .. role_data.name_lower .. ": no matching player"
			if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else print(msg) end
			return
		end

		-- RMH: shared role-change path (own-role message, TTTPlayerRoleChanged, loadout, full sync)
		if RMHTTT and RMHTTT.Roles and RMHTTT.Roles.SetRole then
			local old_role = target:GetRole()
			RMHTTT.Roles.SetRole(target, role_data.id)
			-- TTTPlayerRoleAssigned handlers (Infected's Prime claws) check GetRole(), so fire it after SetRole
			if old_role ~= role_data.id then hook.Run("TTTPlayerRoleAssigned", target, role_data.id) end
		else
			local old_role = target:GetRole()
			target:SetRole(role_data.id)
			net.Start("TOT_Role")
			net.WriteUInt(role_data.id, 8)
			net.Send(target)
			hook.Run("TTTPlayerRoleAssigned", target, role_data.id)
			hook.Run("TTTPlayerRoleChanged", target, old_role, role_data.id)
			SendFullStateUpdate()
		end

		local msg = "[Town of Terror] " .. target:Nick() .. " is now " .. role_data.name
		if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else print(msg) end
	end)

	return role_data
end
