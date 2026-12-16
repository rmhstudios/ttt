-- RMH TTT - central weapon balance.
-- RMHTTT.Balance holds per-class overrides that are deep-merged into the stored SWEP tables in BOTH realms
-- (so client prediction, HUD ammo and shop descriptions match the server). Toggle with rmh_balance (map change).
--
-- Server owners can add/replace overrides without editing Lua: put a JSON file at
-- garrysmod/data/rmhttt/balance.json, e.g.
--   { "ttt_weapon_rpg": { "credits": 2, "Primary": { "Damage": 250 } } }
-- It is sent to every client when they join, so both realms always apply identical values.
-- Run rmh_balance_dump in the server console to print the effective values of every shop weapon.

local R = RMHTTT

local cv_enabled = R.CVar("rmh_balance", 1, "Apply RMH TTT weapon balance changes (takes effect on map change)", 0, 1)

-- Built-in changes, modelled on how modern TTT2 servers price their shops: items that can wipe several
-- players or kill anyone in one action cost 2 credits, and one-off power items are limited to one per round.
R.Balance = {
	-- "It's High Noon": locks on and one-shots everyone in view
	weapon_ttt_peacekeeper = {credits = 2},
	-- single instant-kill shot + 10 s slow motion for everyone
	weapon_ttt_slowmogun = {credits = 2},
	-- 50-shot beam, huge damage
	ttt_kamehameha_swep = {credits = 2},
	-- summons an unstoppable instant-kill angel on the target
	ttt_weeping_angel = {credits = 2},
	-- flamethrower: 150 fuel at 10 ticks/s; one per round
	weapon_ttt_m2 = {credits = 2, LimitedStock = true},
	-- rocket damage grows with flight time (~175 dmg / 200 radius at normal range); one loaded + one spare
	ttt_weapon_rpg = {Primary = {ClipSize = 1, DefaultClip = 1, ClipMax = 2}},
	-- katana: slash = Damage x random(6-10); was 60-100 per 0.6 s swing at 1.75x move speed (speed is now rmh_katana_speed, 1.3)
	genji_melee = {LimitedStock = true, Primary = {Damage = 7}},
	stungun = {LimitedStock = true},
	-- banana: 15 sub-bombs x 90 blast damage (r230) and buyable without limit - a room wipe for 1 credit
	weapon_banana = {credits = 2, LimitedStock = true},
	-- exploding chickens that also leave free eggs; once per round
	weapon_ttt_chickennade = {LimitedStock = true},
	-- 200/200 blast or crush kill, then you respawn at the landing; once per round
	ttt_weapon_eagleflightgun = {LimitedStock = true},
	-- 3 canisters of 4-6 headcrabs each; once per round
	weapon_ttt_headlauncher = {LimitedStock = true},
	-- instant-kill kicks are also capped at rmh_spartankick_uses (3) inside the weapon
	weapon_ttt_spartankick = {LimitedStock = true},
	-- SLAM: two 1000-damage tripmines
	weapon_ttt_slam = {LimitedStock = true},
}
R.BalanceApplied = R.BalanceApplied or {}

-- fields that may be overridden; keeps a typo in balance.json from creating junk keys
local ALLOWED = {
	credits = true, LimitedStock = true, AllowDrop = true, CanBuy = true, Kind = true, Slot = true, AutoSpawnable = true,
	HeadshotMultiplier = true, DeploySpeed = true, IsSilent = true, NoSights = true, AmmoEnt = true,
	Primary = {Damage = true, Delay = true, Cone = true, Recoil = true, NumShots = true, ClipSize = true, ClipMax = true, DefaultClip = true, Automatic = true, Ammo = true},
	Secondary = {Damage = true, Delay = true, ClipSize = true, DefaultClip = true},
	EquipMenuData = {type = true, desc = true},
}

local function Merge(dst, src, allowed, path)
	for k, v in pairs(src) do
		local rule = allowed and allowed[k]
		if not rule then
			R.Log("balance: ignoring unknown field %s%s", path, tostring(k))
		elseif istable(rule) then
			if istable(v) then
				dst[k] = istable(dst[k]) and dst[k] or {}
				Merge(dst[k], v, rule, path .. k .. ".")
			end
		else
			dst[k] = v
		end
	end
end

local function ApplyOne(cls, override)
	local stored = weapons.GetStored(cls)
	if not stored then return false end
	Merge(stored, override, ALLOWED, cls .. ".")
	-- CLIENT copies the EquipMenuData description shown in the shop; keep it in sync when credits change
	R.BalanceApplied[cls] = true
	return true
end

R.BalanceExtra = R.BalanceExtra or {}

-- shop skins other than RMH's always show a price of 1, so say it in the description
local function AnnotateCost(cls)
	if not CLIENT then return end
	local stored = weapons.GetStored(cls)
	local cost = stored and tonumber(stored.credits)
	if not (cost and cost > 1 and istable(stored.EquipMenuData) and isstring(stored.EquipMenuData.desc)) then return end
	local note = "\n\n[RMH] Costs " .. cost .. " credits."
	if not string.find(stored.EquipMenuData.desc, note, 1, true) then
		stored.EquipMenuData.desc = stored.EquipMenuData.desc .. note
	end
end

function R.ApplyBalance()
	if not cv_enabled:GetBool() then return end
	local n = 0
	for cls, ov in pairs(R.Balance) do
		if ApplyOne(cls, ov) then n = n + 1 end
	end
	for cls, ov in pairs(R.BalanceExtra) do
		if ApplyOne(cls, ov) then n = n + 1 end
	end
	for cls in pairs(R.BalanceApplied) do AnnotateCost(cls) end
	if SERVER then R.Log("balance applied to %d weapons", n) end
end

-- runs after ToT/Stig/Weapon Stats Changer have finished their own Initialize tweaks
R.AfterInit("balance", R.ApplyBalance, 1)

if SERVER then
	util.AddNetworkString("RMHTTT_BalanceExtra")

	local function LoadExtra()
		local raw = file.Read("rmhttt/balance.json", "DATA")
		if not raw then return {} end
		local t = util.JSONToTable(raw)
		if not istable(t) then
			R.Log("data/rmhttt/balance.json is not valid JSON - ignored")
			return {}
		end
		return t
	end

	R.BalanceExtra = LoadExtra()
	local payload = util.Compress(util.TableToJSON(R.BalanceExtra) or "{}") or ""

	-- the client asks once its Lua is ready (net messages sent before net.Receive exists are dropped)
	net.Receive("RMHTTT_BalanceExtra", function(_, ply)
		if ply.RMH_GotBalance or table.IsEmpty(R.BalanceExtra) then return end
		ply.RMH_GotBalance = true
		net.Start("RMHTTT_BalanceExtra")
		net.WriteUInt(#payload, 32)
		net.WriteData(payload, #payload)
		net.Send(ply)
	end)

	concommand.Add("rmh_balance_dump", function(ply)
		if IsValid(ply) and not R.CanConfigure(ply) then return end
		for _, w in ipairs(weapons.GetList()) do
			if istable(w.CanBuy) and #w.CanBuy > 0 then
				local p = w.Primary or {}
				print(string.format("%-34s cost=%s dmg=%s delay=%s clip=%s/%s ammo=%s limited=%s%s", w.ClassName,
					tostring(w.credits or 1), tostring(p.Damage), tostring(p.Delay), tostring(p.ClipSize), tostring(p.DefaultClip),
					tostring(p.Ammo), tostring(w.LimitedStock), R.BalanceApplied[w.ClassName] and "  [RMH]" or ""))
			end
		end
	end)
else
	hook.Add("InitPostEntity", "RMHTTT_BalanceExtra", function()
		net.Start("RMHTTT_BalanceExtra")
		net.SendToServer()
	end)

	net.Receive("RMHTTT_BalanceExtra", function()
		local len = net.ReadUInt(32)
		local data = util.Decompress(net.ReadData(len) or "")
		local t = data and util.JSONToTable(data)
		if not istable(t) then return end
		R.BalanceExtra = t
		if cv_enabled:GetBool() then
			for cls, ov in pairs(t) do
				if ApplyOne(cls, ov) then AnnotateCost(cls) end
			end
		end
	end)
end
