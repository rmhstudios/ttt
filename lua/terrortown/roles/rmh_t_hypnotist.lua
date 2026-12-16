-- RMH TTT - Hypnotist (traitor team). Inspired by Custom Roles for TTT's Hypnotist.
-- Starts with a one-use "Brain Brush": hold primary fire on a dead player's body to revive them as a Traitor.

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Hypnotist"
ROLE.id = 8
ROLE.color = Color(255, 80, 235)
ROLE.icon = "rmh_t_hypnotist"
ROLE.icon_mat = "vgui/ttt/rmh/rmh_t_hypnotist.png"
ROLE.is_traitor_team = true
ROLE.has_shop = true -- mirrors the Traitor shop (lua/rmhttt/sh_roles_shop.lua)
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}
ROLE.loadout = {"weapon_rmh_t_brainbrush"}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Hypnotist role (traitor team)"},
	min_players = {default = 6, description = "Minimum players needed for a Hypnotist to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Hypnotist (taken from the traitors)"},
	max = {default = 1, description = "Maximum number of Hypnotists"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	revive_time = {default = 3, description = "Seconds the Brain Brush must be held on a body"},
	revive_health = {default = 100, description = "Health of a hypnotized player"},
	revive_credits = {default = 0, description = "Equipment credits a hypnotized player starts with"},
	revive_found = {default = 1, description = "1 = bodies that were already identified can be revived too"},
}

local BRUSH = "weapon_rmh_t_brainbrush"

if SERVER then
	local Roles = RMHTTT.Roles

	local function CanRevive(ply, rag)
		if ply:GetRole() ~= ROLE.id then return false end
		local owner = Roles.CorpseOwner(rag)
		if not IsValid(owner) then return false, "That person is no longer here." end
		if owner:Alive() and owner:IsTerror() then return false, "That person is already alive." end
		if owner:IsSpec() and owner:GetForceSpec() then return false, "That person is spectating." end
		if rag:IsOnFire() then return false, "The body is burning." end
		if not Roles.CVBool(ROLE.id, "revive_found", true) and CORPSE.GetFound(rag, false) then
			return false, "That body has already been identified."
		end
		return true
	end

	Roles.RegisterHoldAction("rmh_hypnotist_revive", {
		key = IN_ATTACK,
		auto = false, -- started by the Brain Brush's PrimaryAttack
		weapon = BRUSH,
		target = "corpse",
		range = 90,
		duration = function() return Roles.CVFloat(ROLE.id, "revive_time", 3) end,
		label = "Hypnotizing",
		color = ROLE.color,
		can_start = CanRevive,
		on_start = function(ply) ply:EmitSound("ambient/levels/labs/teleport_mechanism_windup2.wav", 60, 130, 0.5) end,
		on_cancel = function(ply) if IsValid(ply) then ply:StopSound("ambient/levels/labs/teleport_mechanism_windup2.wav") end end,
		on_complete = function(ply, rag)
			ply:StopSound("ambient/levels/labs/teleport_mechanism_windup2.wav")
			local ok, why = CanRevive(ply, rag)
			if not ok then
				if why then Roles.Notify(ply, why, "bad") end
				return
			end
			local target = Roles.CorpseOwner(rag)
			local pos = rag:GetPos()
			local success = Roles.Revive(target, {
				role = ROLE_TRAITOR,
				corpse = rag,
				health = Roles.CVInt(ROLE.id, "revive_health", 100),
				credits = Roles.CVInt(ROLE.id, "revive_credits", 0),
				notify = "You have been hypnotized! You are now a Traitor - " .. ply:Nick() .. " brought you back.",
			})
			if not success then
				Roles.Notify(ply, "The hypnosis failed - no room to stand up here?", "bad")
				return
			end

			ply:StripWeapon(BRUSH)
			sound.Play("ambient/energy/zap9.wav", pos, 75, 90)
			Roles.Notify(ply, target:Nick() .. " now fights for the traitors.", "good")
			for _, p in player.Iterator() do
				if p ~= ply and p ~= target and p:GetTraitor() then
					Roles.Notify(p, ply:Nick() .. " hypnotized " .. target:Nick() .. " - they are a Traitor now.", ROLE.color)
				end
			end
		end,
	})
end

if CLIENT then
	local status_lines = {{label = "Brain Brush", value = ""}}

	ROLE.HUDPaint = function()
		local client = LocalPlayer()
		if not (IsValid(client) and client:Alive() and client:GetRole() == ROLE.id) then return end
		if GetRoundState() ~= ROUND_ACTIVE or not RMHTTT.Theme then return end

		local has = client:HasWeapon(BRUSH)
		status_lines[1].value = has and "READY" or "USED"
		status_lines[1].col = has and RMHTTT.Theme.Good or RMHTTT.Theme.Col("dim")
		RMHTTT.Roles.DrawStatus("hypnotist", "HYPNOTIST", ROLE.color, status_lines)
	end
end

RegisterTOTRole(ROLE)
