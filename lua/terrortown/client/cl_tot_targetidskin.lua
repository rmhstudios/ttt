-- Town of Terror - Crosshair Target ID Skin Hub (CLIENT): wires TOT_ActiveTargetIDSkin() in - returning true here suppresses vanilla's HUDDrawTargetID since hook.Add runs first

if not CLIENT then return end

hook.Add("HUDDrawTargetID", "TOTActiveTargetIDSkin", function()
	local draw_fn = TOT_ActiveTargetIDSkin()
	if not draw_fn then return end

	local client = LocalPlayer()
	local trace = client:GetEyeTrace(MASK_SHOT)
	local ent = trace.Entity
	if not IsValid(ent) or ent.NoTarget then return end

	if IsValid(ent:GetNWEntity("ttt_driver", nil)) then
		ent = ent:GetNWEntity("ttt_driver", nil)
	end

	if not ent:IsPlayer() or ent == client then return end

	draw_fn({})
	return true
end)
