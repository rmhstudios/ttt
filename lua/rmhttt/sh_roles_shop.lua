-- RMH TTT - Traitor shop for traitor-team roles.
-- A Town of Terror role with is_traitor_team + has_shop (+ shop_from_traitor, the default for such roles) can buy
-- everything the Traitor can: every SWEP whose CanBuy contains ROLE_TRAITOR gets the role id added, and the
-- Traitor's equipment items (body armor, radar, disguiser, addon items) are copied into EquipmentItems[role].
-- If an admin saved a custom shop for that role with the shop editor (data/tot_shops/<role>_shop.json),
-- that list wins and nothing is mirrored for it.
-- The server decides the weapon list (it knows the shop editor's traitor additions) and sends it to clients.

RMHTTT = RMHTTT or {}
local R = RMHTTT

local function MirrorRoles()
	local out = {}
	for id, d in pairs(TOT_ROLES or {}) do
		if type(id) == "number" and d.is_traitor_team and d.has_shop and d.shop_from_traitor then
			out[#out + 1] = d
		end
	end
	return out
end

local function AddCanBuy(wep, role)
	wep.CanBuy = wep.CanBuy or {}
	if not table.HasValue(wep.CanBuy, role) then table.insert(wep.CanBuy, role) end
end

-- items are plain shared tables; same on both realms
local function MirrorItems(role)
	if not (EquipmentItems and EquipmentItems[ROLE_TRAITOR]) then return end
	EquipmentItems[role] = EquipmentItems[role] or {}
	local have = {}
	for _, it in ipairs(EquipmentItems[role]) do if it.id then have[it.id] = true end end
	for _, it in ipairs(EquipmentItems[ROLE_TRAITOR]) do
		if it.id and not have[it.id] then
			table.insert(EquipmentItems[role], it)
			have[it.id] = true
		end
	end
	-- so the shop doesn't flag the copied defaults as "custom"
	if DefaultEquipment and DefaultEquipment[ROLE_TRAITOR] then
		DefaultEquipment[role] = DefaultEquipment[role] or {}
		for _, v in ipairs(DefaultEquipment[ROLE_TRAITOR]) do
			if not table.HasValue(DefaultEquipment[role], v) then table.insert(DefaultEquipment[role], v) end
		end
	end
end

if SERVER then
	util.AddNetworkString("RMH_RoleShopMirror")

	R.RoleShopMirror = R.RoleShopMirror or {} -- role id -> {class, ...}

	local function HasCustomShop(d)
		return file.Exists("tot_shops/" .. d.name_lower .. "_shop.json", "DATA")
	end

	local function Send(ply)
		for role, list in pairs(R.RoleShopMirror) do
			net.Start("RMH_RoleShopMirror")
			net.WriteUInt(role, 8)
			net.WriteUInt(#list, 12)
			for _, cls in ipairs(list) do net.WriteString(cls) end
			if ply then net.Send(ply) else net.Broadcast() end
		end
	end

	function R.BuildRoleShopMirror()
		R.RoleShopMirror = {}
		for _, d in ipairs(MirrorRoles()) do
			MirrorItems(d.id)
			if not HasCustomShop(d) then
				local list = {}
				for _, w in ipairs(weapons.GetList()) do
					if istable(w.CanBuy) and table.HasValue(w.CanBuy, ROLE_TRAITOR) then
						local cls = w.ClassName
						local stored = cls and weapons.GetStored(cls)
						if stored then
							AddCanBuy(stored, d.id)
							list[#list + 1] = cls
						end
					end
				end
				R.RoleShopMirror[d.id] = list
			end
		end
		Send(nil)
	end

	-- after ToT's role equipment (Initialize +1 s) and the shop editor's saved shops (+0.5 s)
	hook.Add("Initialize", "RMH_RoleShopMirror", function()
		timer.Simple(2, function() R.SafeCall("BuildRoleShopMirror", R.BuildRoleShopMirror) end)
	end)

	-- sent once the client can receive net messages; a fixed 3 s after PlayerInitialSpawn was missed by slow loaders
	gameevent.Listen("player_activate")
	hook.Add("player_activate", "RMH_RoleShopMirror", function(data)
		local ply = Player(data.userid)
		timer.Simple(0, function() if IsValid(ply) then Send(ply) end end)
	end)

	concommand.Add("rmh_roles_rebuild_shops", function(ply)
		if IsValid(ply) and not R.CanConfigure(ply) then return end
		R.BuildRoleShopMirror()
		print("[RMH TTT] traitor-team role shops rebuilt")
	end)
else
	net.Receive("RMH_RoleShopMirror", function()
		local role = net.ReadUInt(8)
		local n = net.ReadUInt(12)
		MirrorItems(role)
		for _ = 1, n do
			local stored = weapons.GetStored(net.ReadString())
			if stored then AddCanBuy(stored, role) end
		end
	end)
end
