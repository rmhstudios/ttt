-- Town of Terror - Corpse Identification (SERVER)

if not SERVER then return end

-- vanilla's TTT_RagdollSearch networks role as 2 bits, so SetNWInt("role",...) below carries the real role instead - cl_tot_corpse.lua reads that

hook.Add("TTTCanIdentifyCorpse", "TOTIdentifyCustomRole", function(finder, rag, is_traitor)
	if not IsValid(finder) or not IsValid(rag) or not finder:IsTerror() then return end
	if not (rag.TOTCustomRole and TOT_ROLES[rag.TOTCustomRole]) then return true end -- vanilla role, let TTT handle it

	local role_data = TOT_ROLES[rag.TOTCustomRole]
	local role_short = string.sub(role_data.name_lower, 1, 3)

	if GetConVar("ttt_announce_body_found"):GetBool() and not CORPSE.GetFound(rag, false) then
		LANG.Msg("body_found", {
			finder = finder:Nick(),
			victim = CORPSE.GetPlayerNick(rag, ""),
			role = LANG.Param("body_found_" .. role_short)
		})
	end

	if not CORPSE.GetFound(rag, false) then
		local deadply = player.GetBySteamID64(rag.sid64)
		if IsValid(deadply) then
			deadply:SetNWBool("body_found", true)
			SCORE:HandleBodyFound(finder, deadply)
			SendConfirmedRole(role_data.id)
		end
		hook.Call("TTTBodyFound", GAMEMODE, finder, deadply, rag)
		CORPSE.SetFound(rag, true)
	end

	for _, vicsid64 in ipairs(rag.kills or {}) do
		local vic = player.GetBySteamID64(vicsid64)
		if IsValid(vic) and not vic:GetNWBool("body_found", false) then
			vic:SetNWBool("body_found", true)
			if vic:GetTraitor() then
				SendConfirmedTraitors()
			else
				local vic_role_data = GetTOTRole(vic:GetRole())
				if vic_role_data then SendConfirmedRole(vic_role_data.id) end
			end
		end
	end

	return false -- we handled it, skip vanilla identification
end)
