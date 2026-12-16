-- RMH TTT - equipment purchasing (replaces Town of Terror's ttt_order_equipment).
--
-- ToT's version (sv_tot_equipment.lua) broke several vanilla guarantees; this restores them all while
-- keeping ToT's custom shop roles:
--  * bought weapons are NOT pulled out (ToT called SelectWeapon; weapons with AutoSwitchTo also switched)
--  * CanBuy whitelist + role-item whitelist (ToT let any Lua SWEP class be bought, e.g. gmod_tool)
--  * buyer must be alive and in an active round (ToT let dead custom-shop roles buy)
--  * CanCarryWeapon slot check, pending-order retry when stuck in geometry (vanilla GiveEquipmentWeapon)
--  * SWEP:WasBought(ply) is called (weapons use it to hand out extra ammo/setup)
--  * TTTOrderedEquipment fires (Blue Bull, Randomat events, Traitorfier and Stig's tweaks rely on it)
--  * "buy_received" message and the 0.5 s delayed TTT_BoughtItem, exactly like vanilla
--  * TTTCanOrderEquipment: ANY hook returning false now denies the purchase. With hook.Run a hook that returns
--    true (ToT's map/random-shop filter does) silently skipped every other addon's veto (Randomat events etc.).

local R = RMHTTT

local cv_autoswitch = R.CVar("rmh_buy_autoswitch", 0, "Server default: switch to a weapon right after buying it (players can override with rmh_cl_buy_autoswitch)", 0, 1)

-- util.BitsRequired comes from TTT's util.lua, which loads after this file: look it up when used
local function EquipBits()
	return util.BitsRequired(math.log(EQUIP_MAX) / math.log(2))
end

local function PendingTimer(ply) return "give_equipment" .. tostring(ply:SteamID64()) end
local function HasPendingOrder(ply) return timer.Exists(PendingTimer(ply)) end

-- credit cost: vanilla is always 1; honour a numeric SWEP.credits / item.credits when an addon defines one
local function CostOf(tbl)
	local c = tbl and tonumber(tbl.credits)
	if c and c >= 1 then return math.floor(c) end
	return 1
end
R.EquipmentCost = CostOf

function R.CanUseShop(ply)
	-- Alive() too: ToT keeps a dead Phoenix/Jester waiting to respawn on TEAM_TERROR, so IsActive() alone isn't enough
	if not (IsValid(ply) and ply:IsActive() and ply:Alive()) then return false end
	local role = ply:GetRole()
	-- custom roles decide for themselves: is_traitor_team roles make IsActiveTraitor() true even without a shop (Impostor)
	if role ~= ROLE_TRAITOR and role ~= ROLE_DETECTIVE and GetTOTRole then
		local data = GetTOTRole(role)
		if data then return data.has_shop and true or false end
	end
	return ply:IsActiveTraitor() or ply:IsActiveDetective()
end

-- every TTTCanOrderEquipment hook gets a say; one false denies
function R.CanOrderEquipment(ply, id, is_item)
	local hooks = hook.GetTable().TTTCanOrderEquipment
	if hooks then
		for name, fn in pairs(hooks) do
			local ok, res
			if isstring(name) then
				ok, res = pcall(fn, ply, id, is_item)
			elseif IsValid(name) then
				ok, res = pcall(fn, name, ply, id, is_item)
			else
				ok = true
			end
			if not ok then
				ErrorNoHalt(R.TAG .. "TTTCanOrderEquipment hook '" .. tostring(name) .. "' errored: " .. tostring(res) .. "\n")
			elseif res == false then
				return false
			end
		end
	end
	if GAMEMODE and GAMEMODE.TTTCanOrderEquipment and GAMEMODE:TTTCanOrderEquipment(ply, id, is_item) == false then
		return false
	end
	return true
end

local function WantsAutoSwitch(ply)
	local pref = ply:GetInfoNum("rmh_cl_buy_autoswitch", -1)
	if pref == 0 or pref == 1 then return pref == 1 end
	return cv_autoswitch:GetBool()
end

-- Give() without changing the held weapon (unless the player wants it)
function R.GiveWithoutSwitch(ply, cls)
	local active = ply:GetActiveWeapon()
	local stored = weapons.GetStored(cls)
	local old_auto
	if stored then
		old_auto = stored.AutoSwitchTo
		stored.AutoSwitchTo = false -- the new entity copies the stored table while Give() runs
	end
	local ok, w = pcall(ply.Give, ply, cls)
	if stored then stored.AutoSwitchTo = old_auto end
	if not ok then
		ErrorNoHalt(R.TAG .. "Give(" .. cls .. ") errored: " .. tostring(w) .. "\n")
		return nil
	end

	if IsValid(w) then
		if WantsAutoSwitch(ply) then
			ply:SelectWeapon(cls)
		elseif IsValid(active) and ply:GetActiveWeapon() ~= active then
			-- something (an Equip/Deploy hook, an addon) switched anyway: switch back
			ply:SelectWeapon(active:GetClass())
		end
	end
	return w
end

local function GiveEquipmentWeapon(sid64, cls)
	local ply = player.GetBySteamID64(sid64)
	local tmr = "give_equipment" .. sid64

	if not (IsValid(ply) and ply:IsActive()) then
		timer.Remove(tmr)
		return
	end

	local w = R.GiveWithoutSwitch(ply, cls)

	if not (IsValid(w) and ply:HasWeapon(cls)) then
		-- stuck in a spot where the weapon can't spawn: retry every second like vanilla
		if not timer.Exists(tmr) then
			timer.Create(tmr, 1, 0, function() GiveEquipmentWeapon(sid64, cls) end)
		end
	else
		timer.Remove(tmr)
		if w.WasBought then
			R.SafeCall("WasBought " .. cls, w.WasBought, w, ply)
		end
	end
end

local function IsPowerOfTwo(n)
	return n and n >= 1 and n == math.floor(n) and bit.band(n, n - 1) == 0
end

local function OrderEquipment(ply, cmd, args)
	if not IsValid(ply) or #args ~= 1 then return end
	if not R.CanUseShop(ply) then return end

	local id = args[1]
	local is_item = tonumber(id)
	local role = ply:GetRole()

	local swep_table, item
	if is_item then
		id = is_item
		if not IsPowerOfTwo(id) then return end
		item = GetEquipmentItem(role, id)
		if not item then
			R.Log("%s tried to buy item %s which their role can't buy", ply:Nick(), tostring(id))
			return
		end
	else
		swep_table = weapons.GetStored(id)
		if not swep_table then return end
		if not (istable(swep_table.CanBuy) and table.HasValue(swep_table.CanBuy, role)) then
			R.Log("%s tried to buy %s which their role can't buy", ply:Nick(), id)
			return
		end
	end

	local cost = CostOf(swep_table or item)
	if ply:GetCredits() < cost then
		LANG.Msg(ply, "rmh_buy_nocredits", {cost = cost})
		return
	end

	if not R.CanOrderEquipment(ply, id, is_item) then return end

	if swep_table and swep_table.LimitedStock and ply:HasBought(id) then
		LANG.Msg(ply, "buy_no_stock")
		return
	end

	local received = false

	if is_item then
		if EQUIP_NONE < id and not ply:HasEquipmentItem(id) then
			ply:GiveEquipmentItem(id)
			received = true
		end
	else
		if HasPendingOrder(ply) then
			LANG.Msg(ply, "buy_pending")
			return
		end

		if ply:CanCarryWeapon(swep_table) then
			GiveEquipmentWeapon(ply:SteamID64(), id)
			received = true
		else
			LANG.Msg(ply, "rmh_buy_noroom")
			return
		end
	end

	if not received then return end

	ply:SubtractCredits(cost)
	LANG.Msg(ply, "buy_received")
	ply:AddBought(id)

	timer.Simple(0.5, function()
		if not IsValid(ply) then return end
		-- compute everything before net.Start so an error can't leave a half-built message behind
		local bits = is_item and EquipBits()
		local exponent = is_item and math.Round(math.log(id) / math.log(2))
		net.Start("TTT_BoughtItem")
		net.WriteBool(is_item and true or false)
		if is_item then
			-- only one item is networked, so send the power-of-two exponent of the bitflag id (vanilla format)
			net.WriteUInt(exponent, bits)
		else
			net.WriteString(id)
		end
		net.Send(ply)
	end)

	hook.Call("TTTOrderedEquipment", GAMEMODE, ply, id, is_item)
end

R.OrderEquipment = OrderEquipment

-- installed after ToT's Initialize+timer(0) replacement, and re-asserted on InitPostEntity
R.AfterInit("equipment_order", function()
	concommand.Add("ttt_order_equipment", OrderEquipment)
end)
concommand.Add("ttt_order_equipment", OrderEquipment)
