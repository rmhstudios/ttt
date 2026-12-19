-- Shop Editor - Server Side
if engine.ActiveGamemode() ~= "terrortown" then return end
if not SERVER then return end

-- RMH: fixes in this file. The editor's model (see cl_shop_editor.lua) is: a role's JSON file lists CUSTOM ADDITIONS on
-- top of the weapon's NATIVE CanBuy; native entries cannot be removed from the UI.
--  * ShopEditor_ReloadSingleRole removed the role from EVERY weapon not listed in the JSON - natives included - so the
--    first "Add" wiped the role's whole native shop live (and it came back after the next map change). It now only
--    removes entries the editor itself added (tracked in AddedByEditor).
--  * role_folder/weapon_class from the net message were used unchecked in file paths (tot_shops/<folder>_shop.json)
--    and messages; both are validated now (known role folder, registered weapon).
local AddedByEditor = {} -- [weapon_class][role_id] = true for CanBuy entries this editor inserted

local function MarkAdded(weapon_class, role_id, added)
	AddedByEditor[weapon_class] = AddedByEditor[weapon_class] or {}
	AddedByEditor[weapon_class][role_id] = added or nil
end

concommand.Add("weaponshop", function(ply, cmd, args)
	if IsValid(ply) and not ply:IsAdmin() then
		ply:ChatPrint("You must be an admin to use the weapon shop editor!")
		return
	end
	if not IsValid(ply) then print("[Shop Editor] weaponshop opens a GUI - run it as a player") return end -- RMH: net.Send(nil) errored from the console

	net.Start("OpenShopEditor")
	net.WriteTable(ShopEditor_ScanWeapons())
	net.WriteTable(ShopEditor_LoadShops())
	net.Send(ply)
end)

function ShopEditor_ScanWeapons()
	local valid_weapons = {}

	for _, weapon in pairs(weapons.GetList()) do
		if weapon.CanBuy and istable(weapon.CanBuy) and #weapon.CanBuy > 0 then
			table.insert(valid_weapons, {
				class = weapon.ClassName,
				name = weapon.PrintName or weapon.ClassName,
				base = weapon.Base,
				canbuy = weapon.CanBuy
			})
		end
	end

	return valid_weapons
end

local function GetRoleIDFromFolder(folder)
	for _, role_data in ipairs(SHOP_EDITOR_ROLES) do
		if role_data.folder == folder then return role_data.id end
	end
	return nil
end

function ShopEditor_LoadShops()
	local shops = {}

	for _, role_data in ipairs(SHOP_EDITOR_ROLES) do
		local filepath = "tot_shops/" .. role_data.folder .. "_shop.json"
		if file.Exists(filepath, "DATA") then
			local decoded = util.JSONToTable(file.Read(filepath, "DATA"))
			if decoded and decoded.weapons then
				shops[role_data.folder] = decoded.weapons
			end
		end
	end

	return shops
end

-- reloads a role's shop from its JSON file and broadcasts the live diff to clients
function ShopEditor_ReloadSingleRole(role_folder, ply)
	local filepath = "tot_shops/" .. role_folder .. "_shop.json"
	local role_id = GetRoleIDFromFolder(role_folder)
	if not role_id then return end

	local shop_weapons = {}
	if file.Exists(filepath, "DATA") then
		local decoded = util.JSONToTable(file.Read(filepath, "DATA"))
		if decoded and istable(decoded.weapons) then shop_weapons = decoded.weapons end
	end

	-- RMH: only undo entries this editor added (natives stay)
	for weapon_class, roles in pairs(AddedByEditor) do
		if roles[role_id] and not table.HasValue(shop_weapons, weapon_class) then
			local wep = weapons.GetStored(weapon_class)
			if wep and istable(wep.CanBuy) then
				table.RemoveByValue(wep.CanBuy, role_id)
			end
			MarkAdded(weapon_class, role_id, false)

			net.Start("removedshoplist")
			net.WriteString(weapon_class)
			net.WriteString(tostring(role_id))
			net.WriteBool(true)
			net.Broadcast()
		end
	end

	local total_updated = 0
	for _, weapon_class in ipairs(shop_weapons) do
		local wep = isstring(weapon_class) and weapons.GetStored(weapon_class)
		if wep then
			wep.CanBuy = wep.CanBuy or {}
			if not table.HasValue(wep.CanBuy, role_id) then
				table.insert(wep.CanBuy, role_id)
				MarkAdded(weapon_class, role_id, true)
			end

			net.Start("updatedshoplist")
			net.WriteString(weapon_class)
			net.WriteString(tostring(role_id))
			net.WriteBool(true)
			net.Broadcast()
			total_updated = total_updated + 1
		end
	end

	local msg = "[Shop Loader] Reloaded " .. role_folder .. " shop! Updated " .. total_updated .. " weapons."
	print(msg)
	if IsValid(ply) then ply:ChatPrint(msg) end
end

-- RMH: validation for console/net callers
local function ValidateRequest(weapon_class, role_folder, ply)
	if not GetRoleIDFromFolder(role_folder) then
		if IsValid(ply) then ply:ChatPrint("[Shop Editor] Unknown role '" .. tostring(role_folder) .. "'") end
		return false
	end
	if not isstring(weapon_class) or not weapons.GetStored(weapon_class) then
		if IsValid(ply) then ply:ChatPrint("[Shop Editor] Unknown weapon '" .. tostring(weapon_class) .. "'") end
		return false
	end
	return true
end

function ShopEditor_AddWeaponToShop(weapon_class, role_folder, ply)
	if not ValidateRequest(weapon_class, role_folder, ply) then return end -- RMH

	if not file.Exists("tot_shops", "DATA") then
		file.CreateDir("tot_shops")
	end

	local filepath = "tot_shops/" .. role_folder .. "_shop.json"

	local existing = {}
	if file.Exists(filepath, "DATA") then
		local decoded = util.JSONToTable(file.Read(filepath, "DATA"))
		if decoded and decoded.weapons then
			for _, wep in ipairs(decoded.weapons) do existing[wep] = true end
		end
	end

	if existing[weapon_class] then
		if IsValid(ply) then
			ply:ChatPrint("Weapon '" .. weapon_class .. "' is already in " .. role_folder .. "'s shop!")
		end
		return
	end

	existing[weapon_class] = true
	local weapons_array = {}
	for wep in pairs(existing) do table.insert(weapons_array, wep) end

	file.Write(filepath, util.TableToJSON({role = role_folder, weapons = weapons_array}, true))

	if IsValid(ply) then
		ply:ChatPrint("Added '" .. weapon_class .. "' to " .. role_folder .. "'s shop!")
	end

	PrintMessage(HUD_PRINTTALK, "[Shop Editor] " .. (IsValid(ply) and ply:Nick() or "Console") .. " added " .. weapon_class .. " to " .. role_folder .. "'s shop")

	ShopEditor_ReloadSingleRole(role_folder, ply)
end

function ShopEditor_RemoveWeaponFromShop(weapon_class, role_folder, ply)
	-- RMH: role must be known; the weapon may have been uninstalled since it was added, so only require a string
	if not GetRoleIDFromFolder(role_folder) or not isstring(weapon_class) then return end
	local filepath = "tot_shops/" .. role_folder .. "_shop.json"

	if not file.Exists(filepath, "DATA") then
		if IsValid(ply) then
			ply:ChatPrint("No shop file exists for " .. role_folder .. "!")
		end
		return
	end

	local existing = {}
	local decoded = util.JSONToTable(file.Read(filepath, "DATA"))
	if decoded and decoded.weapons then
		for _, wep in ipairs(decoded.weapons) do existing[wep] = true end
	end

	if not existing[weapon_class] then
		if IsValid(ply) then
			ply:ChatPrint("Weapon '" .. weapon_class .. "' is not in " .. role_folder .. "'s shop!")
		end
		return
	end

	existing[weapon_class] = nil
	local weapons_array = {}
	for wep in pairs(existing) do table.insert(weapons_array, wep) end

	file.Write(filepath, util.TableToJSON({role = role_folder, weapons = weapons_array}, true))

	if IsValid(ply) then
		ply:ChatPrint("Removed '" .. weapon_class .. "' from " .. role_folder .. "'s shop!")
	end

	PrintMessage(HUD_PRINTTALK, "[Shop Editor] " .. (IsValid(ply) and ply:Nick() or "Console") .. " removed " .. weapon_class .. " from " .. role_folder .. "'s shop")

	ShopEditor_ReloadSingleRole(role_folder, ply)
end

net.Receive("ShopEditor_AddWeapon", function(len, ply)
	if not (IsValid(ply) and ply:IsAdmin()) then return end
	ShopEditor_AddWeaponToShop(net.ReadString(), net.ReadString(), ply)
end)

net.Receive("ShopEditor_RemoveWeapon", function(len, ply)
	if not (IsValid(ply) and ply:IsAdmin()) then return end
	ShopEditor_RemoveWeaponFromShop(net.ReadString(), net.ReadString(), ply)
end)

-- inject saved custom shops into weapon CanBuy tables on boot
hook.Add("Initialize", "TOT_LoadCustomShops", function()
	timer.Simple(0.5, function()
		for role_folder, weapon_list in pairs(ShopEditor_LoadShops()) do
			local role_id = GetRoleIDFromFolder(role_folder)
			if not role_id then continue end

			for _, weapon_class in ipairs(weapon_list) do
				local wep = isstring(weapon_class) and weapons.GetStored(weapon_class)
				if wep then
					wep.CanBuy = wep.CanBuy or {}
					if not table.HasValue(wep.CanBuy, role_id) then
						table.insert(wep.CanBuy, role_id)
						MarkAdded(weapon_class, role_id, true) -- RMH
						net.Start("updatedshoplist")
						net.WriteString(weapon_class)
						net.WriteString(tostring(role_id))
						net.WriteBool(false)
						net.Broadcast()
					end
				end
			end
		end
	end)
end)

-- RMH: synced on player_activate (client can receive net messages) instead of a fixed 2s after PlayerInitialSpawn,
-- which slow loaders missed
gameevent.Listen("player_activate")
hook.Add("player_activate", "TOT_SyncShopsOnSpawn", function(data)
	local ply = Player(data.userid)
	timer.Simple(0, function()
		if not IsValid(ply) then return end

		-- RMH (network): batched, up to 200 items a message, instead of one message per item
		local items = {}
		for role_folder, weapon_list in pairs(ShopEditor_LoadShops()) do
			local role_id = GetRoleIDFromFolder(role_folder)
			if not role_id then continue end

			for _, weapon_class in ipairs(weapon_list) do
				if isstring(weapon_class) then items[#items + 1] = {weapon_class, tostring(role_id)} end
			end
		end

		for first = 1, #items, 200 do
			local last = math.min(first + 199, #items)
			net.Start("updatedshoplist_bulk")
			net.WriteUInt(last - first + 1, 16)
			for i = first, last do
				net.WriteString(items[i][1])
				net.WriteString(items[i][2])
			end
			net.Send(ply)
		end
	end)
end)

concommand.Add("tot_reload_shops", function(ply, cmd, args)
	if IsValid(ply) and not ply:IsAdmin() then
		ply:ChatPrint("You must be an admin to reload shops!")
		return
	end

	local total_reloaded = 0
	for role_folder in pairs(ShopEditor_LoadShops()) do
		ShopEditor_ReloadSingleRole(role_folder, nil)
		total_reloaded = total_reloaded + 1
	end

	if IsValid(ply) then
		ply:ChatPrint("[Shop Loader] Reloaded " .. total_reloaded .. " role shop(s).")
	end
end)
