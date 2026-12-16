-- Town of Terror - Weapon Switcher Skin Hook (CLIENT)

if not CLIENT then return end

-- RMH: vanilla sorts the switcher only by Slot with an unstable table.sort. With "Slot Removal for Bought
-- Weapons" every bought weapon shares Slot 6, so their order could change between two key presses and
-- number-key cycling (buy_menu_restriction_remover's SelectSlot, which steps to the next cache entry) jumped
-- around or skipped weapons. Sort by Slot, then by entity index (= pickup/purchase order), which is stable.
local function SlotSort(a, b)
	local sa, sb = tonumber(a.Slot) or 99, tonumber(b.Slot) or 99
	if sa ~= sb then return sa < sb end
	return a:EntIndex() < b:EntIndex()
end

hook.Add("Initialize", "TOTOverrideWepSwitch", function()
	timer.Simple(0, function()
		if not WSWITCH then return end

		TOT_RegisterWepSwitchSkin("default", WSWITCH.Draw)

		function WSWITCH:Draw(client)
			TOT_ActiveWepSwitchSkin()(self, client)
		end

		function WSWITCH:UpdateWeaponCache()
			local cache = {}
			local ply = LocalPlayer()
			if IsValid(ply) then
				for _, w in pairs(ply:GetWeapons()) do
					if IsValid(w) then cache[#cache + 1] = w end
				end
			end
			table.sort(cache, SlotSort)
			self.WeaponCache = cache
		end
	end)
end)
