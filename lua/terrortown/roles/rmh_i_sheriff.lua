-- RMH TTT - Sheriff (innocent team), Town of Salem style.
-- Carries a revolver with a single bullet (weapon_rmh_i_revolver). Killing a traitor-team player or an
-- independent killer (Serial Killer, Infected, Arsonist ...) is rewarded; killing an innocent-team player
-- punishes the Sheriff (dies or loses the gun, configurable).

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2
local WEAPON = "weapon_rmh_i_revolver"

local ROLE = {}

ROLE.name = "Sheriff"
ROLE.id = 13
ROLE.color = Color(210, 165, 40)
ROLE.icon = "rmh_i_sheriff"
ROLE.is_innocent_team = true
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Sheriff role"},
	min_players = {default = 6, description = "Minimum players needed for a Sheriff to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Sheriff"},
	max = {default = 1, description = "Maximum number of Sheriffs"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	shots = {default = 1, description = "Bullets in the Sheriff's revolver"},
	damage = {default = 1000, description = "Damage of a revolver bullet (high so a hit always kills)"},
	reward = {default = 1, description = "Killing a traitor or killer with the revolver: 0=nothing, 1=get the bullet back, 2=bullet back and full heal"},
	misfire = {default = 1, description = "Shooting an innocent-team player dead: 1=the Sheriff dies too, 2=the Sheriff loses the revolver"},
	neutral_misfire = {default = 0, description = "Killing a harmless neutral (Jester, Swapper, Amnesiac, Executioner ...): 0=no penalty, 1=counts as a misfire"},
}

B2.MirrorConVars(ROLE)

local NL = "sheriff"

B2.Sheriff = B2.Sheriff or {}
B2.Sheriff.Weapon = WEAPON

if SERVER then
	local function Equip(ply)
		if not B2.IsAliveTerror(ply) or ply:GetRole() ~= ROLE.id then return end
		if ply.rmh_sheriff_gun_lost then return end
		if not ply:HasWeapon(WEAPON) then ply:Give(WEAPON) end
	end

	local function Reset()
		for _, p in player.Iterator() do p.rmh_sheriff_gun_lost = nil end
	end

	ROLE.PlayerLoadout = function(ply)
		if not B2.RoundActive() then return end
		Equip(ply)
	end

	ROLE.TTTPlayerRoleAssigned = function(ply, role)
		if role == ROLE.id and B2.RoundActive() then
			ply.rmh_sheriff_gun_lost = nil
			Equip(ply)
		end
	end

	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		if not IsValid(ply) then return end
		if new_role == ROLE.id then
			ply.rmh_sheriff_gun_lost = nil
			if B2.RoundActive() then Equip(ply) end
		elseif old_role == ROLE.id then
			ply:StripWeapon(WEAPON)
		end
	end

	ROLE.TTTPrepareRound = Reset
	ROLE.TTTEndRound = Reset

	-- RMH: classify with the victim's role at the moment of death (DoPlayerDeath runs before ragdoll/role changes)
	ROLE.DoPlayerDeath = function(victim, attacker, dmginfo)
		if not (IsValid(attacker) and attacker:IsPlayer() and IsValid(victim) and victim:IsPlayer()) then return end
		if attacker == victim or attacker:GetRole() ~= ROLE.id or not B2.RoundActive() then return end
		local wep = util.WeaponFromDamage(dmginfo)
		if not (IsValid(wep) and wep:GetClass() == WEAPON) then return end

		local vrole = victim:GetRole()
		local evil = B2.IsTraitorTeamRole(vrole) or B2.IsKillerRole(vrole) or B2.IsTraitorTeam(victim)
		local innocent = B2.IsInnocentTeamRole(vrole) and not evil
		if not evil and not innocent and B2.Int(NL, "neutral_misfire", 0) == 1 then innocent = true end

		if evil then
			local reward = B2.Int(NL, "reward", 1)
			if reward >= 1 then
				-- the bullet is taken right after FireBullets returns, so +1 here leaves the gun with one more shot
				wep:SetClip1(wep:Clip1() + 1)
				wep.rmh_refunded = true
			end
			if reward >= 2 then attacker:SetHealth(math.max(attacker:Health(), attacker:GetMaxHealth())) end
			B2.Notify(attacker, ROLE.color, "Justice served! " .. victim:Nick() .. " was a " .. B2.RoleName(vrole) .. "." .. (reward >= 1 and " You got your bullet back." or ""), true, 4)
		elseif innocent then
			local mode = B2.Int(NL, "misfire", 1)
			B2.Notify(attacker, B2.RoleColor(ROLE_TRAITOR), "You shot an innocent (" .. B2.RoleName(vrole) .. ")!", true, 4)
			local sheriff = attacker
			timer.Simple(0, function()
				if not IsValid(sheriff) then return end
				sheriff:StripWeapon(WEAPON)
				sheriff.rmh_sheriff_gun_lost = true
				if mode == 1 and sheriff:Alive() and B2.RoundActive() then
					sheriff:Kill()
				end
			end)
		end
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_sheriff = [[You are the SHERIFF! You are on the innocent team.

Your revolver holds a single bullet that kills anyone it hits.
Shoot a traitor or an independent killer and you get the bullet back.

Shoot an innocent and you pay for it with your life!]],
	})

	local status = {{label = "Bullets"}, {label = "Evil kill: bullet back"}, {label = "Innocent kill: you die"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		local wep = LocalPlayer():GetWeapon(WEAPON)
		local shots = IsValid(wep) and math.max(0, wep:Clip1()) or 0
		status[1].value = shots > 0 and tostring(shots) or "empty"
		status[1].col = shots > 0 and ROLE.color or RMHTTT.Theme.Bad
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
