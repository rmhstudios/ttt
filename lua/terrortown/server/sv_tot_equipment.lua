-- Town of Terror - Equipment (SERVER): lets custom roles with a shop use the equipment-buying command

if not SERVER then return end

hook.Add("PlayerCanPickupWeapon", "TOTPreventGrenadePickupPrepRound", function(ply, wep)
	if not (IsValid(ply) and IsValid(wep)) then return end
	if GetRoundState() == ROUND_PREP and wep.IsGrenade then
		return false
	end
end)

hook.Add("Initialize", "TOTEquipmentBuying", function()
	timer.Simple(0, function()
		concommand.Remove("ttt_order_equipment")

		concommand.Add("ttt_order_equipment", function(ply, cmd, args)
			if not IsValid(ply) or #args ~= 1 then return end

			local role = ply:GetRole()
			local role_data = GetTOTRole(role)
			local can_buy = ply:IsActiveTraitor() or ply:IsActiveDetective() or (role_data and role_data.has_shop)

			if not can_buy or ply:GetCredits() < 1 then return end

			local id = args[1]
			local is_item = tonumber(id)

			if not hook.Run("TTTCanOrderEquipment", ply, id, is_item) then return end

			local swep_table = (not is_item) and weapons.GetStored(id) or nil

			if swep_table and swep_table.LimitedStock and ply:HasBought(id) then
				LANG.Msg(ply, "buy_no_stock")
				return
			end

			if is_item then
				local item = GetEquipmentItem(role, is_item)
				if not item then return end

				if not ply:HasEquipmentItem(is_item) then
					ply:GiveEquipmentItem(is_item)
				end
				ply:AddBought(is_item)

				net.Start("TTT_BoughtItem")
				net.WriteBool(true)
				net.WriteUInt(math.log(is_item, 2), util.BitsRequired(math.log(EQUIP_MAX) / math.log(2)))
				net.Send(ply)
			else
				if not swep_table then return end

				local received = ply:Give(id)
				if not IsValid(received) then return end

				ply:AddBought(id)
				ply:SelectWeapon(id)

				net.Start("TTT_BoughtItem")
				net.WriteBool(false)
				net.WriteString(id)
				net.Send(ply)
			end

			ply:SubtractCredits(1)
		end)
	end)
end)
