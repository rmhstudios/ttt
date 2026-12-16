-- Town of Terror - Radar Scan Networking (CLIENT) - reads the 8-bit role/float position format sv_tot_radar.lua sends, matches vanilla's ReceiveRadarScan otherwise

if not CLIENT then return end

hook.Add("Initialize", "TOTOverrideRadarReceive", function()
	timer.Simple(0, function()
		net.Receive("TTT_Radar", function()
			local num_targets = net.ReadUInt(8)

			RADAR.targets = {}
			for i = 1, num_targets do
				local r = net.ReadUInt(8)

				local pos = Vector()
				pos.x = net.ReadFloat()
				pos.y = net.ReadFloat()
				pos.z = net.ReadFloat()

				table.insert(RADAR.targets, {role = r, pos = pos})
			end

			RADAR.enable = true
			RADAR.endtime = CurTime() + RADAR.duration

			timer.Create("radartimeout", RADAR.duration + 1, 1, function() RADAR:Timeout() end)
		end)
	end)
end)
