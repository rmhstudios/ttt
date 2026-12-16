-- RMH TTT - Medic (innocent team). Among Us scientist / Town of Salem doctor style support role.
-- Starts with a Medigun (weapon_rmh_i_medigun): hold MOUSE1 on a player to heal them from a limited pool that
-- recharges over time, hold MOUSE2 on a corpse to revive that player (limited revives per round).

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2
local WEAPON = "weapon_rmh_i_medigun"

local ROLE = {}

ROLE.name = "Medic"
ROLE.id = 12
ROLE.color = Color(255, 140, 160)
ROLE.icon = "rmh_i_medic"
ROLE.is_innocent_team = true
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Medic role"},
	min_players = {default = 6, description = "Minimum players needed for a Medic to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Medic"},
	max = {default = 1, description = "Maximum number of Medics"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	heal_rate = {default = 12, description = "Health per second the Medigun heals"},
	pool = {default = 150, description = "Size of the Medigun healing pool"},
	recharge = {default = 3, description = "Healing pool regained per second (starts 2 seconds after the last heal)"},
	range = {default = 300, description = "Medigun range in units"},
	revives = {default = 1, description = "Revives the Medic can perform per round"},
	revive_time = {default = 4, description = "Seconds the Medic must hold MOUSE2 on a body to revive it"},
	revive_health = {default = 50, description = "Health a revived player comes back with"},
	revive_traitors = {default = 1, description = "0=traitor-team and killer roles cannot be revived, 1=anyone can be revived"},
}

B2.MirrorConVars(ROLE)

local NL = "medic"

-- shared API for the medigun
B2.Medic = B2.Medic or {}
local M = B2.Medic
M.Weapon = WEAPON
M.NameLower = NL

if SERVER then
	local revives_used = {}

	function M.RevivesLeft(ply)
		if not IsValid(ply) or ply:GetRole() ~= ROLE.id then return 0 end
		return math.max(0, B2.Int(NL, "revives", 1) - (revives_used[ply] or 0))
	end

	function M.UseRevive(ply)
		revives_used[ply] = (revives_used[ply] or 0) + 1
	end

	local function Reset()
		revives_used = {}
	end

	local function Equip(ply)
		if not B2.IsAliveTerror(ply) or ply:GetRole() ~= ROLE.id then return end
		if not ply:HasWeapon(WEAPON) then ply:Give(WEAPON) end
	end

	ROLE.PlayerLoadout = function(ply)
		if not B2.RoundActive() then return end
		Equip(ply)
	end

	ROLE.TTTPlayerRoleAssigned = function(ply, role)
		if role == ROLE.id and B2.RoundActive() then Equip(ply) end
	end

	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		if not IsValid(ply) then return end
		if new_role == ROLE.id then
			if B2.RoundActive() then Equip(ply) end
		elseif old_role == ROLE.id then
			ply:StripWeapon(WEAPON)
		end
	end

	ROLE.TTTPrepareRound = Reset
	ROLE.TTTEndRound = Reset

	ROLE.PlayerDisconnected = function(ply)
		revives_used[ply] = nil
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_medic = [[You are the MEDIC! You are on the innocent team.

Your Medigun heals: hold LEFT MOUSE on a player to heal them.
The healing pool refills slowly while you are not healing.

Hold RIGHT MOUSE on a body to revive that player
(one revive per round). Choose wisely - the dead keep their role!]],
	})

	local status = {{label = "Heal pool"}, {label = "Revives left"}, {label = "MOUSE1 heal, MOUSE2 on body: revive"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		local wep = LocalPlayer():GetWeapon(WEAPON)
		if not IsValid(wep) or not wep.CurrentPool then return end
		local max = math.max(1, B2.Num(NL, "pool", 150))
		local pool = wep:CurrentPool()
		status[1].value = string.format("%d / %d", math.floor(pool), max)
		status[1].frac = pool / max
		status[1].col = ROLE.color
		local rev = wep:GetRevives()
		status[2].value = tostring(rev)
		status[2].col = rev > 0 and RMHTTT.Theme.Good or RMHTTT.Theme.Bad
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
