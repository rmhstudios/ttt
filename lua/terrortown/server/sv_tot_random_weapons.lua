-- Town of Terror - Random Weapon/Ammo Placement, driven by each map's saved group config

if not SERVER then return end

local SAVE_DIR = "totmapconfig"

-- RMH: the bundled M9K guns that spawn on the floor (not the traitor-shop ones). Asks sh_m9k.lua, so it is right
-- even when this runs before sh_m9k.lua has moved the shop guns out of the floor pool.
local function M9KFloorClasses()
	local isFloor = RMHTTT and RMHTTT.M9KIsFloorGun
	local out = {}
	for _, w in ipairs(weapons.GetList()) do
		local cls = WEPS.GetClass(w)
		if cls and string.StartWith(cls, "m9k_") then
			if isFloor then
				if isFloor(cls) then table.insert(out, cls) end
			elseif w.AutoSpawnable and not WEPS.IsEquipment(w) then
				table.insert(out, cls)
			end
		end
	end
	table.sort(out)
	return out
end

-- RMH: a group's Random Weapons pool is the list saved when the group was made, so groups saved before M9K was
-- bundled never spawn an M9K gun. Once per group, the M9K floor guns are added to its pool and the group is
-- marked m9k_pool, then written back, so the Map Config menu shows them and an admin can still remove some.
-- New groups made in the menu already start with every floor gun and get the mark there (cl_tot_mapconfig.lua).
-- Returns the JSON to write back, or nil if the group was already done.
local function AddM9KToGroup(group, name, m9k)
	if group.m9k_pool then return nil end
	group.m9k_pool = true

	-- an empty or missing list already means "every spawnable weapon" (tot_random_weapon.lua), M9K included
	local added = 0
	if istable(group.weapons) and #group.weapons > 0 then
		local have = {}
		for _, cls in ipairs(group.weapons) do have[cls] = true end
		for _, cls in ipairs(m9k) do
			if not have[cls] then
				table.insert(group.weapons, cls)
				added = added + 1
			end
		end
	end

	if added > 0 then
		print(string.format("[ToT] map config group '%s': added %d M9K guns to its Random Weapons pool", name, added))
	end
	return util.TableToJSON(group)
end

-- finds the saved group whose maps list contains the current map - only runs once per map
-- RMH (performance): this runs in the round-prep tick, where every saved group used to be JSON-decoded until one
-- claimed the map. Now a group is only decoded if its text names this map or it still needs the M9K pass (once
-- ever), the M9K list is only built if some group needs it, and the write-backs happen on the next tick.
local function FindClaimingGroup()
	local mapname = game.GetMap()
	local mapneedle = '"' .. mapname .. '"'
	local m9k
	local writes = {}
	local claiming

	for _, fname in ipairs(file.Find(SAVE_DIR .. "/*.json", "DATA") or {}) do
		local path = SAVE_DIR .. "/" .. fname
		local json = file.Read(path, "DATA")
		local migrated = json and string.find(json, '"m9k_pool"%s*:%s*true') ~= nil
		local mentionsMap = json and string.find(json, mapneedle, 1, true) ~= nil

		if json and (mentionsMap or not migrated) then
			local group = util.JSONToTable(json)

			if istable(group) then
				if not migrated then
					m9k = m9k or M9KFloorClasses()
					if #m9k > 0 then
						local out = AddM9KToGroup(group, string.StripExtension(fname), m9k)
						if out then writes[path] = out end
					end
				end

				if not claiming and mentionsMap and istable(group.maps) and table.HasValue(group.maps, mapname) then
					claiming = group
				end
			end
		end
	end

	if next(writes) then
		timer.Simple(0, function()
			for path, out in pairs(writes) do file.Write(path, out) end
		end)
	end

	return claiming
end

local ClaimingGroup, ClaimingGroupChecked

-- global so tot_random_weapon/tot_random_ammo can pick from this group's curated pool without re-scanning
function TOT_GetClaimingGroup()
	if not ClaimingGroupChecked then
		ClaimingGroup = FindClaimingGroup()
		ClaimingGroupChecked = true
	end
	return ClaimingGroup
end

-- keyed by real type, not prefix - some item_ spots are weapons and vice versa (weapon_slam)
local replace_category = {
	["item_ammo_pistol"] = "ammo",
	["item_box_buckshot"] = "ammo",
	["item_ammo_smg1"] = "ammo",
	["item_ammo_357"] = "ammo",
	["item_ammo_357_large"] = "ammo",
	["item_ammo_revolver"] = "ammo",
	["item_ammo_ar2"] = "ammo",
	["item_ammo_ar2_large"] = "ammo",
	["item_ammo_smg1_grenade"] = "weapon",
	["item_battery"] = "ammo",
	["item_healthkit"] = "weapon",
	["item_suitcharger"] = "weapon",
	["item_ammo_ar2_altfire"] = "weapon",
	["item_rpg_round"] = "ammo",
	["item_ammo_crossbow"] = "ammo",
	["item_healthvial"] = "weapon",
	["item_healthcharger"] = "ammo",
	["item_ammo_crate"] = "weapon",
	["item_item_crate"] = "ammo",

	["weapon_smg1"] = "weapon",
	["weapon_shotgun"] = "weapon",
	["weapon_ar2"] = "weapon",
	["weapon_357"] = "weapon",
	["weapon_crossbow"] = "weapon",
	["weapon_rpg"] = "weapon",
	["weapon_slam"] = "ammo",
	["weapon_frag"] = "weapon",
	["weapon_crowbar"] = "weapon"
}

-- SWEP.Totmapweapon opts a weapon in without needing real AutoSpawnable - a plain custom field, harmless in any other gamemode
local function IsAutoSpawnableWeapon(cls)
	for _, w in ipairs(ents.TTT.GetSpawnableSWEPs()) do
		if WEPS.GetClass(w) == cls then return true end
	end

	local wep = weapons.GetStored(cls)
	return wep ~= nil and wep.Totmapweapon == true
end

local function IsSpawnableAmmo(cls)
	return table.HasValue(ents.TTT.GetSpawnableAmmo(), cls)
end

local function GetCategoryUncached(cls)
	local category = replace_category[cls]
	if category then return category end
	if IsAutoSpawnableWeapon(cls) then return "weapon" end
	if IsSpawnableAmmo(cls) then return "ammo" end
	return false
end

-- RMH (performance): the sweep below ran GetCategory for every entity on the map, and each call walked the
-- whole spawnable-SWEP list. On a big map that was entities x SWEPs string compares in the round-reset tick.
-- The answer only depends on the class, and the SWEP list doesn't change after load, so it's cached per map.
local categoryCache = {}
local function GetCategory(cls)
	local category = categoryCache[cls]
	if category == nil then
		category = GetCategoryUncached(cls)
		categoryCache[cls] = category
	end
	return category or nil
end

-- our duplicates take over wherever vanilla's random-pick classname would spawn
local function RealSpawnClass(cls)
	if cls == "ttt_random_weapon" then return "tot_random_weapon" end
	if cls == "ttt_random_ammo" then return "tot_random_ammo" end
	return cls
end

local function ReplaceEnt(ent, newname)
	newname = RealSpawnClass(newname)

	local pos, ang = ent:GetPos(), ent:GetAngles()
	ent:Remove()

	local rent = ents.Create(newname)
	-- RMH: a group config can name a weapon class that is no longer installed - ents.Create returns NULL and
	-- the old code errored mid-sweep (aborting the rest of the round's replacements)
	if not IsValid(rent) then
		ErrorNoHalt("[ToT] map config group references unknown entity class '" .. tostring(newname) .. "'\n")
		return
	end
	rent:SetPos(pos)
	rent:SetAngles(ang)
	rent:Spawn()
	rent:Activate()
end

-- random_weapons/random_ammo win outright, otherwise fall back to the group's per-slot Map Weapons/Ammo choice
local function ApplyGroupPlacement(group)
	local todo = {}
	for _, ent in ipairs(ents.GetAll()) do
		if IsValid(ent) then
			local cls = ent:GetClass()
			local category = GetCategory(cls)

			if category and not (category == "weapon" and ent.AllowDelete == false) then
				local owner = ent.GetOwner and ent:GetOwner()
				local parent = ent:GetParent()

				if not (IsValid(owner) or IsValid(parent)) then
					if category == "weapon" then
						if group.random_weapons then
							table.insert(todo, {ent = ent, newname = "ttt_random_weapon"})
						else
							local chosen = group.map_weapon_slots and group.map_weapon_slots[cls]
							if chosen and chosen ~= cls then
								table.insert(todo, {ent = ent, newname = chosen})
							end
						end
					else
						if group.random_ammo then
							table.insert(todo, {ent = ent, newname = "ttt_random_ammo"})
						else
							local chosen = group.map_ammo_slots and group.map_ammo_slots[cls]
							if chosen and chosen ~= cls then
								table.insert(todo, {ent = ent, newname = chosen})
							end
						end
					end
				end
			end
		end
	end

	for _, item in ipairs(todo) do
		if IsValid(item.ent) then
			ReplaceEnt(item.ent, item.newname)
		end
	end
end

-- tot_setskin is a concommand not a convar, so we track what we last applied ourselves
local LastAppliedSkin

local function ApplySkinIfDifferent(skin_name)
	if LastAppliedSkin == skin_name then return end
	LastAppliedSkin = skin_name
	TOT_ApplySkin(skin_name)
end

local function ReplaceMapWeapons()
	local group = TOT_GetClaimingGroup()

	if not group then
		ApplySkinIfDifferent(GetConVar("tot_default_skin"):GetString())
		return
	end

	ApplyGroupPlacement(group)

	if group.hud_skin then
		ApplySkinIfDifferent(group.hud_skin)
	end
end

-- wrap a vanilla ents.TTT placement function: call the original first (unchanged), then sweep
local function WrapPlacement(fnname)
	local original = ents.TTT[fnname]
	ents.TTT[fnname] = function(...)
		original(...)
		ReplaceMapWeapons()
	end
end

-- only wraps PlaceExtraWeapons, not ReplaceEntities too - that would sweep twice per round and re-randomize an already-picked spot
hook.Add("Initialize", "TOT_WrapWeaponPlacement", function()
	WrapPlacement("ProcessImportScript")
	WrapPlacement("PlaceExtraWeapons")
end)
