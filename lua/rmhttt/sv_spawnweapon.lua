-- RMH TTT - spawn with something in your hands. TTT's loadout gives everyone the crowbar, the magneto-stick and
-- "unarmed" (holstered), and players often spawned holding nothing at all. Right after the loadout, a player
-- whose hands are empty (no weapon, or unarmed) now draws the magneto-stick, or the first loadout weapon they
-- have. A weapon the player already pulled out is never touched.

local R = RMHTTT

local cv_on = R.CVar("rmh_spawn_draw_weapon", 1, "Players draw a weapon (the magneto-stick by default) when they spawn instead of holding nothing", 0, 1)
local cv_class = GetConVar("rmh_spawn_weapon") or CreateConVar("rmh_spawn_weapon", "weapon_zm_carry", {FCVAR_ARCHIVE},
	"Weapon class drawn on spawn (falls back to the crowbar, then any weapon the player has)")

local FALLBACKS = {"weapon_zm_carry", "weapon_zm_improvised"}

local function EmptyHanded(ply)
	local wep = ply:GetActiveWeapon()
	return not IsValid(wep) or wep:GetClass() == "weapon_ttt_unarmed"
end

local function Draw(ply)
	if not (IsValid(ply) and ply:Alive()) or (ply.IsSpec and ply:IsSpec()) then return end
	if not EmptyHanded(ply) then return end
	local want = cv_class:GetString()
	if want ~= "" and ply:HasWeapon(want) then return ply:SelectWeapon(want) end
	for _, cls in ipairs(FALLBACKS) do
		if ply:HasWeapon(cls) then return ply:SelectWeapon(cls) end
	end
	for _, wep in ipairs(ply:GetWeapons()) do
		if IsValid(wep) and wep:GetClass() ~= "weapon_ttt_unarmed" then return ply:SelectWeapon(wep:GetClass()) end
	end
end

hook.Add("PlayerSpawn", "RMH_SpawnDrawWeapon", function(ply)
	if not cv_on:GetBool() then return end
	-- the loadout is handed out during PlayerSpawn and some addons give weapons a moment later: check twice
	for _, delay in ipairs({0.25, 1}) do
		timer.Simple(delay, function()
			if cv_on:GetBool() then Draw(ply) end
		end)
	end
end)
