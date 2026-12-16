-- Town of Terror - Shop-eligible Role List (SHARED)

local ShopRoleEntries

-- built lazily on first real use, by then every role file has finished registering
function TOT_GetShopRoleEntries()
	if ShopRoleEntries then return ShopRoleEntries end

	ShopRoleEntries = {
		{ role_id = ROLE_TRAITOR, name_lower = "traitor" },
		{ role_id = ROLE_DETECTIVE, name_lower = "detective" }
	}

	for role_id, role_data in pairs(TOT_ROLES) do
		if type(role_id) == "number" and role_data.has_shop then
			table.insert(ShopRoleEntries, { role_id = role_id, name_lower = role_data.name_lower })
		end
	end

	return ShopRoleEntries
end

function TOT_ShopRoleNameLower(role_id)
	for _, entry in ipairs(TOT_GetShopRoleEntries()) do
		if entry.role_id == role_id then return entry.name_lower end
	end
	return nil
end
