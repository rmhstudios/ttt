-- Town of Terror - Radar Scan Networking (SERVER) - vanilla sends role as 2 bits and position as 15-bit ints (silently overflows past +-16384 units), this widens both to 8-bit role and full float position

if not SERVER then return end

local chargetime = 30

local function RadarScan(ply, cmd, args)
	if not IsValid(ply) or not ply:IsTerror() then return end

	if not ply:HasEquipmentItem(EQUIP_RADAR) then
		LANG.Msg(ply, "radar_not_owned")
		return
	end

	ply.radar_charge = ply.radar_charge or 0
	if ply.radar_charge > CurTime() then
		LANG.Msg(ply, "radar_charging")
		return
	end

	-- RMH: lets mechanics (Impostor comms sabotage) block a scan without eating the charge
	if hook.Run("RMH_RadarScanAllowed", ply) == false then return end

	ply.radar_charge = CurTime() + chargetime

	local targets = {}
	for k, p in player.Iterator() do
		if ply == p or not IsValid(p) or not p:IsTerror() then continue end
		if p:GetNWBool("disguised", false) and not ply:IsTraitor() then continue end

		local pos = p:LocalToWorld(p:OBBCenter())

		local role = p:GetRole()
		-- RMH: traitor-team scanners see their whole team (each in its own role colour), like the role lists
		if role ~= ROLE_INNOCENT and role ~= ply:GetRole() and not (ply:GetTraitor() and p:GetTraitor()) then
			role = ROLE_INNOCENT
		end

		table.insert(targets, {role = role, pos = pos})
	end

	hook.Run("TTTRadarScan", ply, targets)

	net.Start("TTT_Radar")
	net.WriteUInt(#targets, 8)
	for k, tgt in ipairs(targets) do
		net.WriteUInt(tgt.role, 8)
		net.WriteFloat(tgt.pos.x)
		net.WriteFloat(tgt.pos.y)
		net.WriteFloat(tgt.pos.z)
	end
	net.Send(ply)
end

hook.Add("Initialize", "TOTOverrideRadarScan", function()
	timer.Simple(0, function()
		concommand.Remove("ttt_radar_scan")
		concommand.Add("ttt_radar_scan", RadarScan)
	end)
end)
