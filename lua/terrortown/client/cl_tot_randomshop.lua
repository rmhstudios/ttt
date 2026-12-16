-- Town of Terror - Random Shop Rerolling (CLIENT)

if not CLIENT then return end

local RandomShopEnabled = false
local RoleRolls = {} -- [name_lower] = { enabled = bool, list = {classnames} }

net.Receive("tot_randomshop", function()
	RandomShopEnabled = net.ReadBool()

	RoleRolls = {}
	local count = net.ReadUInt(8)
	for i = 1, count do
		local name_lower = net.ReadString()
		local enabled = net.ReadBool()

		local list_count = net.ReadUInt(16)
		local list = {}
		for j = 1, list_count do
			list[j] = net.ReadString()
		end

		RoleRolls[name_lower] = { enabled = enabled, list = list }
	end
end)

function TOT_IsRandomShopAllowedForRole(name_lower, cls)
	if not RandomShopEnabled or not name_lower then return true end

	local entry = RoleRolls[name_lower]
	if not entry or not entry.enabled then return true end

	return table.HasValue(entry.list, cls)
end
