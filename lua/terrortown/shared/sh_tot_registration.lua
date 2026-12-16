-- Town of Terror - Role Registration (SHARED)

TOT_ROLES = TOT_ROLES or {}

-- wires every function on a role table to the hook of the same name - role files call this as their LAST line, after defining all functions
-- RMH: only PascalCase keys are hooks; lower-case keys (loadout = function(ply) ...) are role data, not hooks
local function WireRoleHooks(role_data)
	for key, val in pairs(role_data) do
		if isfunction(val) and isstring(key) and string.match(key, "^%u") then
			hook.Add(key, "TOT_" .. role_data.name_lower .. "_" .. key, val)
		end
	end
end

-- Copies a role's equipment list into TTT's EquipmentItems table once it exists
local function RegisterRoleEquipment(role_data)
	if not ((role_data.equipment and #role_data.equipment > 0) or role_data.has_shop or role_data.shop_armor or role_data.shop_radar) then
		return
	end

	hook.Add("Initialize", "TOTEquip_" .. role_data.name, function()
		timer.Simple(1, function()
			EquipmentItems = EquipmentItems or {}
			EquipmentItems[role_data.id] = EquipmentItems[role_data.id] or {}

			DefaultEquipment = DefaultEquipment or {}
			DefaultEquipment[role_data.id] = DefaultEquipment[role_data.id] or {}

			-- RMH: GetEquipmentForRole indexes EquipmentItems[role] for every CanBuy entry, keep it a table
			for _, item in ipairs(role_data.equipment or {}) do
				if type(item) == "number" then
					local equip_item = GetEquipmentItem(ROLE_DETECTIVE, item) or GetEquipmentItem(ROLE_TRAITOR, item)
					if equip_item then
						table.insert(EquipmentItems[role_data.id], equip_item)
					end
				elseif type(item) == "string" then
					-- only set CanBuy - vanilla's GetEquipmentForRole already scans it and builds the entry, inserting here too would show it twice
					local wep = weapons.GetStored(item)
					if wep and role_data.has_shop then
						wep.CanBuy = wep.CanBuy or {}
						if not table.HasValue(wep.CanBuy, role_data.id) then
							table.insert(wep.CanBuy, role_data.id)
						end
					end
				end
			end

			if role_data.shop_armor then
				local armor_item = GetEquipmentItem(ROLE_DETECTIVE, EQUIP_ARMOR)
				if armor_item then
					table.insert(EquipmentItems[role_data.id], armor_item)
				end
			end

			if role_data.shop_radar then
				local radar_item = GetEquipmentItem(ROLE_DETECTIVE, EQUIP_RADAR)
				if radar_item then
					table.insert(EquipmentItems[role_data.id], radar_item)
				end
			end
		end)
	end)
end

function RegisterTOTRole(role_data)
	if not role_data.name then
		ErrorNoHalt("[Town of Terror] Role registration failed: no name provided\n")
		return
	end

	if not role_data.id or role_data.id <= 2 then
		ErrorNoHalt("[Town of Terror] Role registration failed for " .. role_data.name .. ": id must be > 2\n")
		return
	end

	-- RMH: role ids travel as 8 bits (TOT_Role / TOT_RoleList / role chat / radar)
	if role_data.id > 255 then
		ErrorNoHalt("[Town of Terror] Role registration failed for " .. role_data.name .. ": id must be <= 255\n")
		return
	end

	-- RMH: two roles sharing an id silently replaced each other (and doubled every hook); refuse the second one
	local existing = TOT_ROLES[role_data.id]
	if existing and existing.name ~= role_data.name then
		ErrorNoHalt("[Town of Terror] Role registration failed for " .. role_data.name .. ": id " .. role_data.id
			.. " is already used by " .. tostring(existing.name) .. "\n")
		return
	end

	role_data.color = role_data.color or Color(255, 255, 255)
	role_data.equipment = role_data.equipment or {}
	role_data.convars = role_data.convars or {}
	role_data.name_lower = string.lower(string.gsub(role_data.name, " ", ""))

	-- RMH: traitor-team roles with a shop get the Traitor shop unless they opt out (see lua/rmhttt/sh_roles_shop.lua)
	if role_data.is_traitor_team and role_data.has_shop and role_data.shop_from_traitor == nil then
		role_data.shop_from_traitor = true
	end

	-- use name_lower (spaces stripped) so "Serial Killer" becomes ROLE_SERIALKILLER, not "ROLE_SERIAL KILLER"
	_G["ROLE_" .. string.upper(role_data.name_lower)] = role_data.id

	TOT_ROLES[role_data.id] = role_data
	TOT_ROLES[role_data.name_lower] = role_data

	RegisterRoleEquipment(role_data)
	WireRoleHooks(role_data)

	return role_data
end

function GetTOTRole(identifier)
	if type(identifier) == "number" then
		return TOT_ROLES[identifier]
	elseif type(identifier) == "string" then
		return TOT_ROLES[string.lower(identifier)]
	end
	return nil
end

function LoadTOTRoles()
	local role_files, _ = file.Find("terrortown/roles/*.lua", "LUA")
	if not role_files then return end

	table.sort(role_files)

	for _, filename in ipairs(role_files) do
		if SERVER then
			AddCSLuaFile("terrortown/roles/" .. filename)
		end
		include("terrortown/roles/" .. filename)
	end
end
