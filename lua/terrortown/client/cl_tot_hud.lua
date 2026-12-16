-- Town of Terror - HUD Drawing (CLIENT)

if not CLIENT then return end

function TOT_RegisterRoleHUD(role_data)
	if not role_data.color then return end

	hook.Add("HUDPaint", "TOTHUD_" .. role_data.name, function()
		local client = LocalPlayer()
		if not IsValid(client) or client:GetRole() ~= role_data.id then return end
		if not client:Alive() or not client:IsTerror() then return end

		TOT_ActiveHUDSkin()(client, role_data)
	end)
end

-- vanilla roles aren't TOT_ROLES entries so they don't get this automatically
hook.Add("Initialize", "TOTRegisterVanillaHUD", function()
	timer.Simple(0, function()
		TOT_RegisterRoleHUD({id = ROLE_INNOCENT, name = "Innocent", color = Color(25, 200, 25, 255)})
		TOT_RegisterRoleHUD({id = ROLE_TRAITOR, name = "Traitor", color = Color(180, 50, 40, 255)})
		TOT_RegisterRoleHUD({id = ROLE_DETECTIVE, name = "Detective", color = Color(50, 60, 180, 255)})
	end)
end)
