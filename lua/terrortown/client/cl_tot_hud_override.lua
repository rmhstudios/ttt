-- Town of Terror - HUD Override (CLIENT)

if not CLIENT then return end

hook.Add("Initialize", "TOTHUDOverride", function()
	timer.Simple(1.5, function()
		if not (GAMEMODE and GAMEMODE.HUDPaint) then return end

		function GAMEMODE:HUDPaint()
			local client = LocalPlayer()

			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTTargetID") then
				hook.Call("HUDDrawTargetID", GAMEMODE)
			end
			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTMStack") then
				MSTACK:Draw(client)
			end

			if (not client:Alive()) or client:Team() == TEAM_SPEC then
				if hook.Call("HUDShouldDraw", GAMEMODE, "TTTSpecHUD") then
					TOT_ActiveSpecHUDSkin()(client)
				end
				return
			end

			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTRadar") then RADAR:Draw(client) end
			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTTButton") then TBHUD:Draw(client) end
			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTWSwitch") then WSWITCH:Draw(client) end
			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTVoice") then VOICE.Draw(client) end
			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTDisguise") then DISGUISE.Draw(client) end
			if hook.Call("HUDShouldDraw", GAMEMODE, "TTTPickupHistory") then hook.Call("HUDDrawPickupHistory", GAMEMODE) end
		end
	end)
end)
