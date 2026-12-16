-- Town of Terror - Shop Weapons Restriction (CLIENT)

if not CLIENT then return end

local ActiveShopWeapons = nil -- nil = no restriction

net.Receive("tot_shop_weapons", function()
	local has_restriction = net.ReadBool()
	if not has_restriction then
		ActiveShopWeapons = nil
		return
	end

	local count = net.ReadUInt(16)
	local list = {}
	for i = 1, count do
		list[i] = net.ReadString()
	end
	ActiveShopWeapons = list
end)

function TOT_IsShopWeaponAllowed(cls)
	if not ActiveShopWeapons then return true end
	return table.HasValue(ActiveShopWeapons, cls)
end
