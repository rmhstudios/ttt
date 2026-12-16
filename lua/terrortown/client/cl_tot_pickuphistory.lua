-- Town of Terror - Pickup History Skin Hook (CLIENT)

if not CLIENT then return end

hook.Add("Initialize", "TOTOverridePickupHistory", function()
	timer.Simple(0, function()
		if not (GAMEMODE and GAMEMODE.HUDDrawPickupHistory) then return end

		TOT_RegisterPickupHistorySkin("default", GAMEMODE.HUDDrawPickupHistory)

		function GAMEMODE:HUDDrawPickupHistory()
			TOT_ActivePickupHistorySkin()(self)
		end
	end)
end)
