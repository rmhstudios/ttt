-- Town of Terror - Networking (SERVER): replaces vanilla's 2-bit role sync with 8-bit, done on Initialize since file-scope would get clobbered by the gamemode's own later load

if not SERVER then return end

util.AddNetworkString("TOT_Role")
util.AddNetworkString("TOT_RoleList")

-- RMH: what each client is told, per role kind:
--  * own role: always (sent LAST in a full update so no list can overwrite it)
--  * traitor team (ROLE_TRAITOR + is_traitor_team roles): every member learns every member's real role
--  * detectives: everyone
--  * other secret roles (Jester/SK/Infected, is_innocent_team falsy): only players with the same role
--  * innocent-team custom roles: nobody but themselves
--  * anyone whose body was identified: everyone (re-sent in full updates, which used to reset them to innocent)
-- Everyone else is reported as innocent, mixed so it can't be used to deduce anything.

local function IsTraitorTeamRole(role)
	if role == ROLE_TRAITOR then return true end
	local d = TOT_ROLES[role]
	return d ~= nil and d.is_traitor_team == true
end

local function IsSameRoleSecret(role_data)
	return not role_data.is_innocent_team and not role_data.is_traitor_team
end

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

		local function SendOwnRole(v)
			net.Start("TOT_Role")
			net.WriteUInt(v:GetRole() or ROLE_INNOCENT, 8)
			net.Send(v)
		end

		function SendPlayerRoles()
			for _, v in player.Iterator() do
				SendOwnRole(v)
			end
		end

		function SendRoleListMessage(role, role_ids, ply_or_rf)
			-- RMH: an empty recipient table makes net.Send a no-op anyway; skip the work
			if istable(ply_or_rf) and #ply_or_rf == 0 then return end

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

		-- RMH: traitor-team custom roles go to the whole traitor team (and the plain traitor list goes to them too)
		function SendTraitorTeamLists(ply_or_rf)
			local rf = ply_or_rf or GetTraitorFilter()
			SendTraitorList(rf)
			for id, role_data in pairs(TOT_ROLES) do
				if type(id) == "number" and role_data.is_traitor_team then
					SendRoleList(id, rf)
				end
			end
		end

		function SendCustomSecretTeamLists()
			for id, role_data in pairs(TOT_ROLES) do
				if type(id) == "number" and IsSameRoleSecret(role_data) then
					SendRoleList(id, GetRoleFilter(id))
				end
			end
		end

		function SendInnocentList()
			-- RMH: traitors get every non-traitor-team player as innocent (detectives are corrected by the
			-- detective list right after); everyone else gets every non-detective, which also clears any
			-- stale custom role and can't be used to deduce traitors
			local for_traitors, for_others = {}, {}
			for _, v in player.Iterator() do
				local idx = v:EntIndex()
				if not v:GetTraitor() then table.insert(for_traitors, idx) end
				if not v:IsRole(ROLE_DETECTIVE) then table.insert(for_others, idx) end
			end

			SendRoleListMessage(ROLE_INNOCENT, for_traitors, GetTraitorFilter())

			table.Shuffle(for_others)
			SendRoleListMessage(ROLE_INNOCENT, for_others, GetInnocentFilter())
		end

		function SendConfirmedTraitors(ply_or_rf)
			SendTraitorList(ply_or_rf, function(p) return p:GetNWBool("body_found") end)
		end

		-- traitors get revealed to everyone once found via SendConfirmedTraitors - custom roles never had the same treatment, so their true role never actually reached anyone but teammates once a body was identified
		function SendConfirmedRole(role, ply_or_rf)
			SendRoleList(role, ply_or_rf, function(p) return p:GetNWBool("body_found") end)
		end

		-- RMH: every identified body, any role
		function SendConfirmedRoles(ply_or_rf)
			SendConfirmedTraitors(ply_or_rf)
			for id in pairs(TOT_ROLES) do
				if type(id) == "number" then SendConfirmedRole(id, ply_or_rf) end
			end
		end

		function SendRoleReset(ply_or_rf)
			local ply_ids = {}
			for _, v in player.Iterator() do
				table.insert(ply_ids, v:EntIndex())
			end
			SendRoleListMessage(ROLE_INNOCENT, ply_ids, ply_or_rf)
		end

		function SendFullStateUpdate()
			SendInnocentList()
			SendTraitorTeamLists()
			SendDetectiveList()
			SendCustomSecretTeamLists()
			-- RMH: role changes mid-round (Infected, Jester, revives) trigger full updates; without this the
			-- innocent list above would reset already-identified bodies back to innocent on every client
			if GetRoundState() == ROUND_ACTIVE then SendConfirmedRoles() end
			-- RMH: own role last - the lists above may include the recipient (as innocent)
			SendPlayerRoles()

			hook.Run("RMH_RoleStateUpdated")
		end

		-- RMH: vanilla's late-join/reconnect request only knew traitors and detectives
		local function RequestRoleList(ply)
			if not IsValid(ply) or GetRoundState() == ROUND_WAIT then return end
			-- RMH: each request answers with several reliable messages; a bound key could flood the channel
			if (ply.rmh_cd_rolelist or 0) > CurTime() then return end
			ply.rmh_cd_rolelist = CurTime() + 2

			SendRoleReset(ply)
			SendDetectiveList(ply)

			local role = ply:GetRole()
			if IsTraitorTeamRole(role) then
				SendTraitorTeamLists(ply)
			else
				local d = TOT_ROLES[role]
				if d and IsSameRoleSecret(d) then SendRoleList(role, ply) end
			end

			SendConfirmedRoles(ply)
			SendOwnRole(ply)
		end
		concommand.Remove("_ttt_request_rolelist")
		concommand.Add("_ttt_request_rolelist", RequestRoleList)
	end)
end)

-- RMH: vanilla's GM:PlayerDisconnected only resends the plain traitor list; keep the custom team lists in sync too
hook.Add("PlayerDisconnected", "TOTResyncCustomLists", function(ply)
	if GetRoundState() ~= ROUND_ACTIVE then return end
	timer.Simple(0, function()
		if GetRoundState() == ROUND_ACTIVE and SendTraitorTeamLists then
			SendTraitorTeamLists()
			SendCustomSecretTeamLists()
		end
	end)
end)
