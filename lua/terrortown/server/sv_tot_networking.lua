-- Town of Terror - Networking (SERVER): replaces vanilla's 2-bit role sync with 8-bit, done on Initialize since file-scope would get clobbered by the gamemode's own later load

if not SERVER then return end

util.AddNetworkString("TOT_Role")
util.AddNetworkString("TOT_RoleList")

hook.Add("Initialize", "TOTOverrideRoleNetworking", function()
	timer.Simple(0, function()
		local function GetTraitorFilter()
			local traitors = {}
			for _, v in player.Iterator() do
				if v:GetTraitor() then table.insert(traitors, v) end
			end
			return traitors
		end

		local function GetInnocentFilter()
			local innocents = {}
			for _, v in player.Iterator() do
				if not v:GetTraitor() then table.insert(innocents, v) end
			end
			return innocents
		end

		function SendPlayerRoles()
			for _, v in player.Iterator() do
				net.Start("TOT_Role")
				net.WriteUInt(v:GetRole(), 8)
				net.Send(v)
			end
		end

		function SendRoleListMessage(role, role_ids, ply_or_rf)
			net.Start("TOT_RoleList")
			net.WriteUInt(role, 8)
			net.WriteUInt(#role_ids, 8)
			for i = 1, #role_ids do
				net.WriteUInt(role_ids[i] - 1, 7)
			end

			if ply_or_rf then net.Send(ply_or_rf) else net.Broadcast() end
		end

		function SendRoleList(role, ply_or_rf, pred)
			local role_ids = {}
			for _, v in player.Iterator() do
				if v:IsRole(role) and (not pred or pred(v)) then
					table.insert(role_ids, v:EntIndex())
				end
			end
			SendRoleListMessage(role, role_ids, ply_or_rf)
		end

		function SendTraitorList(ply_or_rf, pred)
			SendRoleList(ROLE_TRAITOR, ply_or_rf, pred)
		end

		function SendDetectiveList(ply_or_rf)
			SendRoleList(ROLE_DETECTIVE, ply_or_rf)
		end

		-- custom secret-team roles (is_innocent_team falsy) need the same teammate-visibility treatment traitors get, or they'd never see each other's real role client-side
		local function GetRoleFilter(role_id)
			local matches = {}
			for _, v in player.Iterator() do
				if v:GetRole() == role_id then table.insert(matches, v) end
			end
			return matches
		end

		function SendCustomSecretTeamLists()
			for id, role_data in pairs(TOT_ROLES) do
				if type(id) == "number" and not role_data.is_innocent_team then
					SendRoleList(id, GetRoleFilter(id))
				end
			end
		end

		function SendInnocentList()
			local inno_ids, traitor_ids = {}, {}
			for _, v in player.Iterator() do
				if v:IsRole(ROLE_INNOCENT) then
					table.insert(inno_ids, v:EntIndex())
				elseif v:IsRole(ROLE_TRAITOR) then
					table.insert(traitor_ids, v:EntIndex())
				end
			end

			-- traitors get the real innocent list so they don't reset their mates
			SendRoleListMessage(ROLE_INNOCENT, inno_ids, GetTraitorFilter())

			-- everyone else gets innocents+traitors mixed together so it can't be used to deduce traitors
			table.Add(inno_ids, traitor_ids)
			table.Shuffle(inno_ids)
			SendRoleListMessage(ROLE_INNOCENT, inno_ids, GetInnocentFilter())
		end

		function SendConfirmedTraitors(ply_or_rf)
			SendTraitorList(ply_or_rf, function(p) return p:GetNWBool("body_found") end)
		end

		-- traitors get revealed to everyone once found via SendConfirmedTraitors - custom roles never had the same treatment, so their true role never actually reached anyone but teammates once a body was identified
		function SendConfirmedRole(role, ply_or_rf)
			SendRoleList(role, ply_or_rf, function(p) return p:GetNWBool("body_found") end)
		end

		function SendRoleReset(ply_or_rf)
			local ply_ids = {}
			for _, v in ipairs(player.GetAll()) do
				table.insert(ply_ids, v:EntIndex())
			end
			SendRoleListMessage(ROLE_INNOCENT, ply_ids, ply_or_rf)
		end

		function SendFullStateUpdate()
			SendPlayerRoles()
			SendInnocentList()
			SendTraitorList(GetTraitorFilter())
			SendDetectiveList()
			SendCustomSecretTeamLists()
		end
	end)
end)
