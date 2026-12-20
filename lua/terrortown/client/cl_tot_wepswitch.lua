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
			self.rmh_count = #cache
		end

		-- RMH: a "peek" is the switcher shown without taking over the mouse (vanilla's open switcher turns the
		-- next left click into "select this weapon", which would eat a shot). Scrolling or a number key opens it
		-- for real again.
		local Enable, PreventAttack = WSWITCH.Enable, WSWITCH.PreventAttack
		function WSWITCH:Enable(...)
			self.rmh_peek = nil
			return Enable(self, ...)
		end
		function WSWITCH:PreventAttack(...)
			if self.rmh_peek then return false end
			return PreventAttack(self, ...)
		end
		function WSWITCH:Peek(seconds)
			if self.Show and not self.rmh_peek then -- already open for real: just show the new list
				self:UpdateWeaponCache()
				return
			end
			self:Enable()
			self:UpdateWeaponCache()
			-- keep the selection on the weapon in hand
			local active = IsValid(LocalPlayer()) and LocalPlayer():GetActiveWeapon()
			for i, w in ipairs(self.WeaponCache) do
				if w == active then self.Selected = i break end
			end
			self.rmh_peek = true
			-- vanilla hides the switcher a few seconds after Refresh; push that out
			self.Refresh = CurTime() + (seconds or 2)
		end
	end)
end)

-- RMH: the switcher's list (bottom right) only refreshed when it was opened with the scroll wheel, so a weapon
-- bought or picked up while it was showing didn't appear in it. While it shows, it now follows the weapons you
-- carry; and a weapon you buy pops it open for a few seconds (without taking over the mouse) so you see it.
local want_peek = 0 -- RealTime() until which a newly arrived weapon should open the switcher
hook.Add("TTTBoughtItem", "RMH_WepSwitchPeek", function(is_item)
	if not is_item then want_peek = RealTime() + 3 end
end)

local next_check = 0
hook.Add("Think", "RMH_WepSwitchFollow", function()
	if not WSWITCH or RealTime() < next_check then return end
	next_check = RealTime() + 0.2
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local n = #ply:GetWeapons()
	if n == (WSWITCH.rmh_seen or n) then WSWITCH.rmh_seen = n return end
	local grew = n > WSWITCH.rmh_seen
	WSWITCH.rmh_seen = n
	local stay = GetConVar("ttt_weaponswitcher_stay")
	-- (with "stay open" on, a peek would never close by itself: just keep an open list current)
	if grew and RealTime() < want_peek and ply:Alive() and WSWITCH.Peek and not (stay and stay:GetBool()) then
		want_peek = 0
		WSWITCH:Peek(2)
	elseif WSWITCH.Show then
		WSWITCH:UpdateWeaponCache()
	end
end)
