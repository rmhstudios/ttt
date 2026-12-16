-- Town of Terror - Weapon Switcher Skin Hook (CLIENT)

if not CLIENT then return end

hook.Add("Initialize", "TOTOverrideWepSwitch", function()
	timer.Simple(0, function()
		if not WSWITCH then return end

		TOT_RegisterWepSwitchSkin("default", WSWITCH.Draw)

		function WSWITCH:Draw(client)
			TOT_ActiveWepSwitchSkin()(self, client)
		end
	end)
end)
