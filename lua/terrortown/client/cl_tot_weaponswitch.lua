-- Town of Terror - Weapon Switch Colors (CLIENT): same problem as pickup colors, WSWITCH's color table crashes for any non-vanilla role

if not CLIENT then return end

hook.Add("Initialize", "TOTWeaponSwitchColors", function()
	timer.Simple(0.5, function()
		if not (WSWITCH and WSWITCH.DrawBarBg) then return end

		local OriginalDrawBarBg = WSWITCH.DrawBarBg

		function WSWITCH:DrawBarBg(x, y, w, h, col)
			local ply = LocalPlayer()
			if IsValid(ply) then
				local role_data = GetTOTRole(ply:GetRole())
				if role_data and role_data.color and not col.tip[ply:GetRole()] then
					col.tip[ply:GetRole()] = ColorAlpha(role_data.color, col.shadow)
				end
			end

			return OriginalDrawBarBg(self, x, y, w, h, col)
		end
	end)
end)
