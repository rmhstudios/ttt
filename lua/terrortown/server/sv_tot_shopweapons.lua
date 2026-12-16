-- Town of Terror - Shop Weapons Restriction (SERVER)

if not SERVER then return end

util.AddNetworkString("tot_shop_weapons")

-- nil means no group claims this map, so no restriction
function TOT_GetShopWeapons()
	local group = TOT_GetClaimingGroup and TOT_GetClaimingGroup()
	if group then return group.shop_weapons or {} end
	return nil
end

local function SendShopWeapons(ply)
	local list = TOT_GetShopWeapons()

	net.Start("tot_shop_weapons")
	net.WriteBool(list ~= nil)
	if list then
		net.WriteUInt(#list, 16)
		for _, cls in ipairs(list) do
			net.WriteString(cls)
		end
	end
	net.Send(ply)
end
hook.Add("PlayerInitialSpawn", "TOTSendShopWeapons", SendShopWeapons)
-- RMH: PlayerInitialSpawn runs while the client is still on "Starting Lua", so this message could be lost (late joiners
-- then saw a shop the server would refuse). Also (re)sent on player_activate, when the client can receive net messages.
gameevent.Listen("player_activate")
hook.Add("player_activate", "RMH_TOTSendShopWeapons", function(data)
	local ply = Player(data.userid)
	if IsValid(ply) then SendShopWeapons(ply) end
end)

-- both checks live in this one hook since hook.Call stops at the first non-nil return, a second hook.Add here would silently never run
hook.Add("TTTCanOrderEquipment", "TOTRestrictShopWeapons", function(ply, id, is_item)
	-- RMH: return nil (no opinion) instead of true. Returning true made plain hook.Run/hook.Call stop here, so every
	-- TTTCanOrderEquipment hook added after this one (Randomat events, role restrictions) was silently skipped.
	-- rmhttt/sv_equipment.lua already polls every hook, but nil is correct with either dispatcher. Denials unchanged.
	if is_item then return end

	local list = TOT_GetShopWeapons()
	if list and not table.HasValue(list, id) then return false end

	if TOT_IsRandomShopAllowed and not TOT_IsRandomShopAllowed(ply, id) then return false end
end)
