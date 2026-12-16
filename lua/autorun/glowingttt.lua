GlowingTTT = {}

-- RMH: fixes
--  * Town of Terror traitor-team roles: only ROLE_TRAITOR glowed. Traitor team now goes through RMHTTT.IsTraitorTeam
--    (falls back to GetTraitor/ROLE_TRAITOR). On the client this only uses roles the client already knows, so it
--    cannot reveal anything the scoreboard does not.
--  * halo.Add was called every frame even with an empty list (solo traitor / solo detective): the halo library still
--    renders its full-screen blur passes for an empty entry. Skipped now (big win on low-end GPUs).
--  * the lists were never cleared, so during the first second of a new round (before the 1s Update) last round's
--    traitors glowed. Cleared on TTTPrepareRound.
local function IsTraitorTeam(ply)
	if not IsValid(ply) then return false end
	if RMHTTT and isfunction(RMHTTT.IsTraitorTeam) then return RMHTTT.IsTraitorTeam(ply) end
	if ply.GetTraitor then return ply:GetTraitor() end
	return ply:GetRole() == ROLE_TRAITOR
end
GlowingTTT.IsTraitorTeam = IsTraitorTeam

--CONFIGURATION
if CLIENT then
	GlowingTTT.DrawForTraitors = true --Draw the effect for traitors.
	GlowingTTT.DrawForDetectives = true --Draw the effect for detectives.
	GlowingTTT.TraitorGlowColor = Color(255, 0, 0) --Color for the traitor glow effect.
	GlowingTTT.DetectiveGlowColor = Color(0, 0, 255) --Color for the detective glow effect.
	GlowingTTT.TraitorGlowPerFrame = 2 --Higher values make the effect more visible for traitors but FPS might go down. Not recommended to edit this one.
	GlowingTTT.DetectiveGlowPerFrame = 2 --Higher values make the effect more visible for detectives but FPS might go down. Not recommended to edit this one.
end
--END OF CONFIGURATION

if SERVER then
	util.AddNetworkString("GlowingTTTAddOrRemovePlayer")
	
	function GlowingTTT.SpawnOrDeath(ply, spawn)
		--Convenience function for Powerrounds and Defibrillators
		if spawn and GetRoundState() != ROUND_ACTIVE and GetRoundState() != ROUND_POST then return end
		
		--Ignore if the player spawned in SpecDM
		if ply.IsGhost and ply:IsGhost() then return end
		
		local ply_role = ply:GetRole()
		local traitorTeam = IsTraitorTeam(ply)
		if not traitorTeam and ply_role != ROLE_DETECTIVE then return end
		
		net.Start("GlowingTTTAddOrRemovePlayer")
		net.WriteEntity(ply)
		
		if spawn then
			net.WriteBool(true)
		else
			net.WriteBool(false)
		end
		
		local teammates = {}
		
		if traitorTeam then
			for k, v in player.Iterator() do
				if v == ply then continue end
				if not IsTraitorTeam(v) then continue end
				table.insert(teammates, v)
			end
		else
			for k, v in player.Iterator() do
				if v == ply then continue end
				if v:GetRole() != ROLE_DETECTIVE then continue end
				table.insert(teammates, v)
			end
		end
		
		net.Send(teammates)
	end
else
	GlowingTTT.TraitorList = {}
	GlowingTTT.DetectiveList = {}

	CreateClientConVar("ttt_traitor_glow", "1", true, false)
	CreateClientConVar("ttt_detective_glow", "1", true, false)

	function GlowingTTT.Update()
		if not IsValid(LocalPlayer()) then return end
		if not LocalPlayer().GetRole then return end
		
		GlowingTTT.TraitorList = {}
		GlowingTTT.DetectiveList = {}
		
		if IsTraitorTeam(LocalPlayer()) then
			for k, v in player.Iterator() do
				if v != LocalPlayer() and v:IsTerror() and IsTraitorTeam(v) then
					table.insert(GlowingTTT.TraitorList, v)
				end
			end
		elseif LocalPlayer():GetRole() == ROLE_DETECTIVE then
			for k, v in player.Iterator() do
				if v:IsActiveDetective() and v != LocalPlayer() then
					table.insert(GlowingTTT.DetectiveList, v)
				end
			end
		end
	end

	local traitorGlowCvar, detectiveGlowCvar

	function GlowingTTT.Add()
		local lp = LocalPlayer()
		if not IsValid(lp) or not lp.GetRole then return end
		traitorGlowCvar = traitorGlowCvar or GetConVar("ttt_traitor_glow")
		detectiveGlowCvar = detectiveGlowCvar or GetConVar("ttt_detective_glow")

		if IsTraitorTeam(lp) and GlowingTTT.DrawForTraitors and traitorGlowCvar:GetInt() == 1 then
			if #GlowingTTT.TraitorList == 0 then return end -- RMH
			halo.Add(GlowingTTT.TraitorList, GlowingTTT.TraitorGlowColor, 0, 0, GlowingTTT.TraitorGlowPerFrame, true)
		elseif lp:GetRole() == ROLE_DETECTIVE and GlowingTTT.DrawForDetectives and detectiveGlowCvar:GetInt() == 1 then
			if #GlowingTTT.DetectiveList == 0 then return end -- RMH
			halo.Add(GlowingTTT.DetectiveList, GlowingTTT.DetectiveGlowColor, 0, 0, GlowingTTT.DetectiveGlowPerFrame, true)
		end
	end
	
	net.Receive("GlowingTTTAddOrRemovePlayer", function()
		local mate = net.ReadEntity()
		if not IsValid(mate) then return end
		
		local spawn = net.ReadBool()
		local role = LocalPlayer():GetRole()
		local traitorTeam = IsTraitorTeam(LocalPlayer())
		
		if traitorTeam and spawn then
			if not table.HasValue(GlowingTTT.TraitorList, mate) then table.insert(GlowingTTT.TraitorList, mate) end
		elseif traitorTeam and not spawn then
			table.RemoveByValue(GlowingTTT.TraitorList, mate)
		elseif role == ROLE_DETECTIVE and spawn then
			if not table.HasValue(GlowingTTT.DetectiveList, mate) then table.insert(GlowingTTT.DetectiveList, mate) end
		else
			table.RemoveByValue(GlowingTTT.DetectiveList, mate)
		end
	end)
end

function GlowingTTT.Checker()
	if GAMEMODE_NAME != "terrortown" then return end
	
	if SERVER then
		hook.Add("PlayerSpawn", "GlowingTTTSpawn", function(ply) GlowingTTT.SpawnOrDeath(ply, true) end)
		hook.Add("PlayerDeath", "GlowingTTTDeath", function(ply) GlowingTTT.SpawnOrDeath(ply, false) end)
	else
		hook.Add("TTTBeginRound", "GlowingTTTUpdate", function()
			timer.Simple(1, function() GlowingTTT.Update() end)
		end)
		
		hook.Add("PreDrawHalos", "GlowingTTTAdd", GlowingTTT.Add)

		hook.Add("TTTPrepareRound", "RMH_GlowingTTTClear", function()
			GlowingTTT.TraitorList = {}
			GlowingTTT.DetectiveList = {}
		end)
	end
end
hook.Add("PostGamemodeLoaded", "GlowingTTTChecker", GlowingTTT.Checker)