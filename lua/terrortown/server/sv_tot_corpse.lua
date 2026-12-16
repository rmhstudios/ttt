-- Town of Terror - Corpse Identification (SERVER)

if not SERVER then return end

-- vanilla's TTT_RagdollSearch networks role as 2 bits (role 5 arrives as 1 = "Traitor"), so the real role is
-- sent right before it in TOT_CorpseRole; cl_tot_corpse.lua applies it in TTTBodySearchPopulate.
-- RMH: this used to be a public SetNWInt("role") on every custom-role corpse, which let any client read
-- the role of a body nobody had searched yet.
util.AddNetworkString("TOT_CorpseRole")

hook.Add("Initialize", "TOTCorpseSearchRole", function()
	timer.Simple(0, function()
		if not (CORPSE and CORPSE.ShowSearch) or CORPSE.TOT_ShowSearchWrapped then return end
		local OriginalShowSearch = CORPSE.ShowSearch
		CORPSE.TOT_ShowSearchWrapped = true

		function CORPSE.ShowSearch(ply, rag, covert, long_range)
			if IsValid(ply) and IsValid(rag) and rag.TOTCustomRole and not rag:IsOnFire() then
				net.Start("TOT_CorpseRole")
				net.WriteUInt(rag:EntIndex(), 16)
				net.WriteUInt(rag.TOTCustomRole, 8)
				-- same audience as the search result vanilla is about to send
				if ply:IsActiveDetective() then net.Broadcast() else net.Send(ply) end
			end
			return OriginalShowSearch(ply, rag, covert, long_range)
		end
	end)
end)

hook.Add("TTTCanIdentifyCorpse", "TOTIdentifyCustomRole", function(finder, rag, is_traitor)
	if not IsValid(finder) or not IsValid(rag) or not finder:IsTerror() then return end
	-- RMH: return nil (not true) for vanilla roles so other addons' TTTCanIdentifyCorpse hooks still get a say
	if not (rag.TOTCustomRole and TOT_ROLES[rag.TOTCustomRole]) then return end

	local role_data = TOT_ROLES[rag.TOTCustomRole]

	if GetConVar("ttt_announce_body_found"):GetBool() and not CORPSE.GetFound(rag, false) then
		LANG.Msg("body_found", {
			finder = finder:Nick(),
			victim = CORPSE.GetPlayerNick(rag, ""),
			-- RMH: full name key - 3-letter keys collided between roles (Impostor/Imposter, ...)
			role = LANG.Param("body_found_" .. role_data.name_lower)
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
			LANG.Msg("body_confirm", {finder = finder:Nick(), victim = vic:Nick()}) -- RMH: vanilla announces these too
			vic:SetNWBool("body_found", true)
			-- RMH: GetTraitor() is true for traitor-team roles, which SendConfirmedTraitors (ROLE_TRAITOR only) skips
			if vic:IsRole(ROLE_TRAITOR) then
				SendConfirmedTraitors()
			else
				local vic_role_data = GetTOTRole(vic:GetRole())
				if vic_role_data then SendConfirmedRole(vic_role_data.id) end
			end
		end
	end

	return false -- we handled it, skip vanilla identification
end)
