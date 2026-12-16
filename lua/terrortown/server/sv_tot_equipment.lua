-- Town of Terror - Equipment (SERVER): lets custom roles with a shop use the equipment-buying command

if not SERVER then return end

hook.Add("PlayerCanPickupWeapon", "TOTPreventGrenadePickupPrepRound", function(ply, wep)
	if not (IsValid(ply) and IsValid(wep)) then return end
	if GetRoundState() == ROUND_PREP and wep.IsGrenade then
		return false
	end
end)

-- RMH: ToT's replacement ttt_order_equipment used to live here. It auto-switched to every bought weapon,
-- skipped the CanBuy whitelist, the alive check, WasBought and the TTTOrderedEquipment hook.
-- The purchase command is now implemented in lua/rmhttt/sv_equipment.lua.
