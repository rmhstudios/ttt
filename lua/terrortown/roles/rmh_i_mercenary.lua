-- RMH TTT - Mercenary (innocent team), Custom Roles for TTT style.
-- An innocent with a shop that sells everything the traitor AND detective shops sell (configurable).
-- The server (Initialize + 2s, after the shop editor and Town of Terror's RegisterRoleEquipment) adds the role
-- id to the CanBuy list of every traitor/detective weapon and copies the traitor/detective equipment items into
-- EquipmentItems[ROLE_MERCENARY]; clients receive the exact same lists when they finish loading.
-- A custom shop saved with the shop editor for "mercenary" replaces the mirrored weapons.

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2

local ROLE = {}

ROLE.name = "Mercenary"
ROLE.id = 15
ROLE.color = Color(100, 120, 140)
ROLE.icon = "rmh_i_mercenary"
ROLE.is_innocent_team = true
ROLE.has_shop = true
ROLE.shop_armor = false -- armor/radar come from the copied detective/traitor item lists
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Mercenary role"},
	min_players = {default = 5, description = "Minimum players needed for a Mercenary to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Mercenary"},
	max = {default = 1, description = "Maximum number of Mercenaries"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	credits_starting = {default = 1, description = "Starting credits for Mercenary"},
	credits_kill = {default = 1, description = "Credits the Mercenary earns for killing a traitor-team player or an independent killer"},
	shop_mode = {default = 0, description = "Shop contents (map change): 0=traitor and detective items, 1=traitor items only, 2=detective items only"},
}

B2.MirrorConVars(ROLE)

local NL = "mercenary"

-- the disguiser only works for real traitors (vanilla ttt_set_disguise checks IsActiveTraitor)
local function SkipItem(id)
	return EQUIP_DISGUISE ~= nil and id == EQUIP_DISGUISE
end

-- weapons that only work for the traitor team (the Traitorfier refunds and strips itself from anyone else)
local SKIP_WEAPONS = {ttt_weapon_traitorfier = true}

local function EnsureTables(id)
	EquipmentItems = EquipmentItems or {}
	EquipmentItems[id] = EquipmentItems[id] or {}
	DefaultEquipment = DefaultEquipment or {}
	DefaultEquipment[id] = DefaultEquipment[id] or {}
end

-- copy the given item ids from the traitor/detective item lists (copies: "loadout" items must not be free)
local function AddItems(ids)
	local id = ROLE.id
	EnsureTables(id)
	local have = {}
	for _, item in ipairs(EquipmentItems[id]) do
		if item.id then have[item.id] = true end
	end
	for _, want in ipairs(ids) do
		if not have[want] then
			local src = GetEquipmentItem(ROLE_TRAITOR, want) or GetEquipmentItem(ROLE_DETECTIVE, want)
			if src then
				local copy = table.Copy(src)
				copy.loadout = nil
				table.insert(EquipmentItems[id], copy)
				have[want] = true
			end
		end
	end
end

local function AddWeapons(classes)
	local id = ROLE.id
	for _, cls in ipairs(classes) do
		local stored = weapons.GetStored(cls)
		if stored then
			stored.CanBuy = stored.CanBuy or {}
			if not table.HasValue(stored.CanBuy, id) then table.insert(stored.CanBuy, id) end
		end
	end
end

if SERVER then
	util.AddNetworkString("RMH_B2_MercShop")

	-- the server decides the shop (it sees shop-editor changes); clients get the exact list
	local shop = {weapons = {}, items = {}}

	local function BuildShop()
		local id = ROLE.id
		local mode = B2.Int(NL, "shop_mode", 0)
		local sources = {}
		if mode ~= 2 then sources[#sources + 1] = ROLE_TRAITOR end
		if mode ~= 1 then sources[#sources + 1] = ROLE_DETECTIVE end

		local items, seen = {}, {}
		for _, src in ipairs(sources) do
			for _, item in ipairs(EquipmentItems and EquipmentItems[src] or {}) do
				if item.id and not seen[item.id] and not SkipItem(item.id) then
					seen[item.id] = true
					items[#items + 1] = item.id
				end
			end
		end

		-- an admin-made shop (shop editor, data/tot_shops/mercenary_shop.json) wins: weapons come from it alone
		local custom = file.Exists("tot_shops/" .. NL .. "_shop.json", "DATA")
		local classes = {}
		for _, w in ipairs(custom and {} or weapons.GetList()) do
			local stored = w.ClassName and not SKIP_WEAPONS[w.ClassName] and weapons.GetStored(w.ClassName)
			local cb = stored and stored.CanBuy
			if istable(cb) then
				for _, src in ipairs(sources) do
					if table.HasValue(cb, src) then
						classes[#classes + 1] = w.ClassName
						break
					end
				end
			end
		end

		AddItems(items)
		AddWeapons(classes)
		shop.items, shop.weapons = items, classes
		RMHTTT.Log("Mercenary shop: %d weapons, %d items", #classes, #items)
	end

	local function SendShop(ply)
		net.Start("RMH_B2_MercShop")
		net.WriteUInt(#shop.items, 16)
		for _, i in ipairs(shop.items) do net.WriteDouble(i) end
		net.WriteUInt(#shop.weapons, 16)
		for _, c in ipairs(shop.weapons) do net.WriteString(c) end
		if ply then net.Send(ply) else net.Broadcast() end
	end

	-- after the shop editor (+0.5s) and Town of Terror's RegisterRoleEquipment (+1s)
	hook.Add("Initialize", "RMH_B2_MercenaryShop", function()
		timer.Simple(2, function()
			RMHTTT.SafeCall("Mercenary shop", BuildShop)
			SendShop() -- lua refresh: clients already connected
		end)
	end)

	-- clients ask once their weapons are registered (InitPostEntity), so nothing is lost while loading
	net.Receive("RMH_B2_MercShop", function(_, ply)
		if ply.rmh_merc_shop_sent then return end
		ply.rmh_merc_shop_sent = true
		SendShop(ply)
	end)
else
	net.Receive("RMH_B2_MercShop", function()
		local items, classes = {}, {}
		for i = 1, net.ReadUInt(16) do items[i] = net.ReadDouble() end
		for i = 1, net.ReadUInt(16) do classes[i] = net.ReadString() end
		RMHTTT.SafeCall("Mercenary shop", function()
			AddItems(items)
			AddWeapons(classes)
		end)
	end)

	hook.Add("InitPostEntity", "RMH_B2_MercenaryShop", function()
		net.Start("RMH_B2_MercShop")
		net.SendToServer()
	end)
end

if SERVER then
	-- forced mid-round (ttt_force_mercenary): ToT only hands out credits at round start
	ROLE.TTTPlayerRoleAssigned = function(ply, role)
		if role ~= ROLE.id or not B2.RoundActive() or not IsValid(ply) then return end
		local c = B2.Int(NL, "credits_starting", 1)
		if ply:GetCredits() < c then ply:SetCredits(c) end
	end

	ROLE.DoPlayerDeath = function(victim, attacker, dmginfo)
		if not (IsValid(attacker) and attacker:IsPlayer() and IsValid(victim) and victim:IsPlayer()) then return end
		if attacker == victim or attacker:GetRole() ~= ROLE.id or not B2.RoundActive() then return end
		local vrole = victim:GetRole()
		if B2.IsTraitorTeamRole(vrole) or B2.IsKillerRole(vrole) or B2.IsTraitorTeam(victim) then
			local c = B2.Int(NL, "credits_kill", 1)
			if c > 0 then
				attacker:AddCredits(c)
				LANG.Msg(attacker, "credit_kill", {num = c, role = B2.RoleName(vrole)})
			end
		end
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_mercenary = [[You are the MERCENARY! You are on the innocent team.

You have a shop with both traitor AND detective equipment.
Press {menukey} to buy. You earn credits for killing traitors
and independent killers.

Nobody knows you have a shop - use it well.]],
	})

	local status = {{label = "Credits"}, {label = "Shop key"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		local c = LocalPlayer():GetCredits()
		status[1].value = tostring(c)
		status[1].col = c > 0 and ROLE.color or RMHTTT.Theme.Col("dim")
		status[2].value = string.upper(input.LookupBinding("+menu_context") or "C")
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
