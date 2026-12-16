-- Town of Terror - Random Shop Rerolling (SERVER)

if not SERVER then return end

util.AddNetworkString("tot_randomshop")

local STATE_FILE = "tot_randomshop.json"

local function LoadState()
	local json = file.Exists(STATE_FILE, "DATA") and file.Read(STATE_FILE, "DATA")
	local state = json and util.JSONToTable(json)
	return state or { countdown = 0, rolls = {} }
end

local function SaveState(state)
	file.Write(STATE_FILE, util.TableToJSON(state))
end

local CurrentState = LoadState()

CreateConVar("weaponsrandom", "0", {FCVAR_ARCHIVE}, "Master switch for the random shop system")
CreateConVar("weaponsrandomrounds", "3", {FCVAR_ARCHIVE}, "How many rounds between random shop rerolls")

-- per-role convars are dynamic since shop-eligible roles are data-driven, not fixed
local function EnsureRoleConVars()
	for _, entry in ipairs(TOT_GetShopRoleEntries()) do
		local on_name = "random" .. entry.name_lower .. "weaponson"
		local limit_name = entry.name_lower .. "weaponlimit"

		if not GetConVar(on_name) then CreateConVar(on_name, "0", {FCVAR_ARCHIVE}, "Randomize " .. entry.name_lower .. "'s shop") end
		if not GetConVar(limit_name) then CreateConVar(limit_name, "5", {FCVAR_ARCHIVE}, "How many weapons " .. entry.name_lower .. "'s random shop keeps") end
	end
end

-- the group's shop_weapons pool if the map's claimed, else every weapon that role can buy at all
local function BuildMaxPool(role_id)
	local pool = {}
	for _, w in pairs(weapons.GetList()) do
		if w.CanBuy and table.HasValue(w.CanBuy, role_id) then
			table.insert(pool, WEPS.GetClass(w))
		end
	end

	local shop_list = TOT_GetShopWeapons and TOT_GetShopWeapons()
	if not shop_list then return pool end

	local filtered = {}
	for _, cls in ipairs(pool) do
		if table.HasValue(shop_list, cls) then table.insert(filtered, cls) end
	end
	return filtered
end

local function RollForRole(role_id, limit)
	local pool = BuildMaxPool(role_id)
	local chosen = {}
	for i = 1, math.min(limit, #pool) do
		local idx = math.random(#pool)
		table.insert(chosen, pool[idx])
		table.remove(pool, idx)
	end
	return chosen
end

local function NetworkRolls(ply)
	-- PlayerInitialSpawn can fire before the Initialize timer below creates these convars, so make sure they exist first
	EnsureRoleConVars()

	local entries = TOT_GetShopRoleEntries()

	net.Start("tot_randomshop")
	net.WriteBool(GetConVar("weaponsrandom"):GetBool())
	net.WriteUInt(#entries, 8)
	for _, entry in ipairs(entries) do
		net.WriteString(entry.name_lower)
		net.WriteBool(GetConVar("random" .. entry.name_lower .. "weaponson"):GetBool())

		local list = CurrentState.rolls[entry.name_lower] or {}
		net.WriteUInt(#list, 16)
		for _, cls in ipairs(list) do
			net.WriteString(cls)
		end
	end

	if IsValid(ply) then net.Send(ply) else net.Broadcast() end
end

local function Reroll()
	EnsureRoleConVars()

	CurrentState.rolls = {}
	for _, entry in ipairs(TOT_GetShopRoleEntries()) do
		if GetConVar("random" .. entry.name_lower .. "weaponson"):GetBool() then
			local limit = GetConVar(entry.name_lower .. "weaponlimit"):GetInt()
			CurrentState.rolls[entry.name_lower] = RollForRole(entry.role_id, limit)
		end
	end

	CurrentState.countdown = GetConVar("weaponsrandomrounds"):GetInt()
	SaveState(CurrentState)
	NetworkRolls()
end

hook.Add("Initialize", "TOTRandomShopInit", function()
	timer.Simple(2, function()
		EnsureRoleConVars()
		if (CurrentState.countdown or 0) <= 1 then
			Reroll()
		end
	end)
end)

hook.Add("TTTPrepareRound", "TOTRandomShopPrepare", function()
	if (CurrentState.countdown or 0) <= 1 then
		Reroll()
	end
end)

hook.Add("TTTEndRound", "TOTRandomShopEnd", function()
	if (CurrentState.countdown or 0) >= 2 then
		CurrentState.countdown = CurrentState.countdown - 1
		SaveState(CurrentState)
	end
end)

hook.Add("PlayerInitialSpawn", "TOTRandomShopSendState", NetworkRolls)
-- RMH: PlayerInitialSpawn runs while the client is still on "Starting Lua", so this message could be lost (late joiners
-- then saw a shop the server would refuse). Also (re)sent on player_activate, when the client can receive net messages.
gameevent.Listen("player_activate")
hook.Add("player_activate", "RMH_TOTRandomShopSendState", function(data)
	local ply = Player(data.userid)
	if IsValid(ply) then NetworkRolls(ply) end -- never call with nil: that would broadcast
end)

function TOT_IsRandomShopAllowed(ply, cls)
	if not GetConVar("weaponsrandom"):GetBool() then return true end

	local name_lower = TOT_ShopRoleNameLower(ply:GetRole())
	if not name_lower then return true end

	EnsureRoleConVars()

	if not GetConVar("random" .. name_lower .. "weaponson"):GetBool() then return true end

	local rolls = CurrentState.rolls[name_lower]
	if not rolls then return true end

	return table.HasValue(rolls, cls)
end
