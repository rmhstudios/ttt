-- Town of Terror - HUD Drawing (CLIENT)

if not CLIENT then return end

-- RMH perf: one HUDPaint hook dispatching to the registered roles, instead of one hook per role (~20 hooks that
-- each fetched LocalPlayer()/GetRole() every frame only for all but one to bail). Keyed by name like the old hook
-- names; the hook is added on the first registration so it sits where the first per-role hook used to.
local role_huds, hud_hook_added = {}, false

function TOT_RegisterRoleHUD(role_data)
	if not role_data.color then return end

	role_huds[role_data.name] = role_data

	if hud_hook_added then return end
	hud_hook_added = true

	hook.Add("HUDPaint", "TOTHUD_Dispatch", function()
		local client = LocalPlayer()
		if not IsValid(client) then return end
		local role = client:GetRole()

		for _, rd in pairs(role_huds) do
			if role == rd.id and client:Alive() and client:IsTerror() then
				TOT_ActiveHUDSkin()(client, rd)
			end
		end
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
