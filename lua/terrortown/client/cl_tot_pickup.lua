-- Town of Terror - Weapon Pickup Colors (CLIENT): vanilla's pickup HUD crashes indexing nil for any non-vanilla role, give custom roles their own color

if not CLIENT then return end

hook.Add("Initialize", "TOTPickupColors", function()
	timer.Simple(0.5, function()
		local OriginalHUDWeaponPickedUp = GAMEMODE.HUDWeaponPickedUp

		function GAMEMODE:HUDWeaponPickedUp(wep)
			local role_data = GetTOTRole(LocalPlayer():GetRole())
			if not (role_data and role_data.color) then
				return OriginalHUDWeaponPickedUp(self, wep)
			end

			if not (IsValid(wep) and IsValid(LocalPlayer()) and LocalPlayer():Alive()) then return end

			local name = LANG.TryTranslation(wep.GetPrintName and wep:GetPrintName() or wep:GetClass() or "Unknown Weapon Name")

			local pickup = {
				time = CurTime(),
				name = string.upper(name),
				holdtime = 5,
				font = "DefaultBold",
				fadein = 0.04,
				fadeout = 0.3,
				color = role_data.color,
				upper = true
			}

			surface.SetFont(pickup.font)
			pickup.width, pickup.height = surface.GetTextSize(pickup.name)

			if self.PickupHistoryLast >= pickup.time then
				pickup.time = self.PickupHistoryLast + 0.05
			end

			table.insert(self.PickupHistory, pickup)
			self.PickupHistoryLast = pickup.time
		end
	end)
end)
