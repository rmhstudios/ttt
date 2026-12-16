-- Town of Terror - Network Receivers (CLIENT): receives the 8-bit role messages and blocks vanilla's 2-bit ones

if not CLIENT then return end

net.Receive("TOT_Role", function()
	local client = LocalPlayer()
	local role = net.ReadUInt(8)

	if not client.SetRole then return end -- can arrive before our code has loaded post-mapswitch
	client:SetRole(role)

	local role_data = GetTOTRole(role)
	if role_data then
		Msg("You are: " .. role_data.name .. "\n")
	else
		Msg("You are: ")
		if client:IsTraitor() then MsgN("TRAITOR")
		elseif client:IsDetective() then MsgN("DETECTIVE")
		else MsgN("INNOCENT") end
	end
end)

net.Receive("TOT_RoleList", function()
	local role = net.ReadUInt(8)
	local num_ids = net.ReadUInt(8)

	for i = 1, num_ids do
		local ply = Entity(net.ReadUInt(7) + 1)
		if IsValid(ply) and ply:IsPlayer() and ply.SetRole then
			ply:SetRole(role)
			-- RMH: same as vanilla's receiver - traitors (whole traitor team) default to team voice
			if ply:IsTraitor() then ply.traitor_gvoice = false end
		end
	end
end)

-- vanilla TTT's receivers are still registered; drain their messages so nothing errors
hook.Add("Initialize", "TOTBlockOriginalRoleReceiver", function()
	timer.Simple(0, function()
		net.Receive("TTT_Role", function() net.ReadUInt(2) end)
		net.Receive("TTT_RoleList", function()
			net.ReadUInt(2)
			local num_ids = net.ReadUInt(8)
			for i = 1, num_ids do net.ReadUInt(7) end
		end)
	end)
end)
