-- Survivalist Role

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Survivalist"
ROLE.id = 3
ROLE.color = Color(255, 102, 51)
ROLE.icon = "sur"
ROLE.is_innocent_team = true
ROLE.has_shop = true
ROLE.shop_armor = true
ROLE.shop_radar = false

ROLE.equipment = {
	"weapon_ttt_binoculars",
	"weapon_ttt_defuser",
	"weapon_ttt_health_station",
	"weapon_ttt_stungun",
	"weapon_ttt_cse",
	"weapon_sur_flaregun",
	"weapon_sur_mac10",
	"weapon_sur_molotov",
	"weapon_sur_phammer",
	"weapon_sur_revolver",
	"weapon_sur_rifle",
	"weapon_sur_shotgun",
	"weapon_sur_sipistol",
	"weapon_sur_teleport"
}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Survivalist role"},
	min_players = {default = 2, description = "Minimum players needed for a Survivalist to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Survivalist"},
	max = {default = 1, description = "Maximum number of Survivalists"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 2, description = "Selection chance when israndom=1 (higher = lower chance)"},
	credits_starting = {default = 2, description = "Starting credits for Survivalist"}
}

if SERVER then
	ROLE.DoPlayerDeath = function(victim, attacker, dmginfo)
		if not IsValid(attacker) or not attacker:IsPlayer() then return end
		if not IsValid(victim) or not victim:IsPlayer() then return end

		-- RMH: whole traitor team (GetTraitor), not just ROLE_TRAITOR; AddCredits also sends the new total to
		-- the client (writing equipment_credits directly left the shop showing the old amount)
		if attacker:GetRole() == ROLE.id and attacker ~= victim and victim:GetTraitor() and GetRoundState() == ROUND_ACTIVE then
			attacker:AddCredits(1)
			LANG.Msg(attacker, "credit_tr", nil, MSG_MSTACK_PLAIN)
		end
	end
end

RegisterTOTRole(ROLE)
