-- RMH TTT - Janitor (traitor team). Inspired by Among Us / Town of Salem.
-- Hold USE on a body to clean it up: the body and the DNA on it disappear. Limited charges per round.

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Janitor"
ROLE.id = 11
ROLE.color = Color(70, 130, 180)
ROLE.icon = "rmh_t_janitor"
ROLE.icon_mat = "vgui/ttt/rmh/rmh_t_janitor.png"
ROLE.is_traitor_team = true
ROLE.has_shop = true -- mirrors the Traitor shop
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Janitor role (traitor team)"},
	min_players = {default = 6, description = "Minimum players needed for a Janitor to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Janitor (taken from the traitors)"},
	max = {default = 1, description = "Maximum number of Janitors"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	clean_time = {default = 2, description = "Seconds of holding USE on a body to clean it"},
	charges = {default = 3, description = "Bodies a Janitor can clean per round"},
	clean_found = {default = 1, description = "1 = identified bodies can be cleaned too"},
}

-- networked: RMH_JanCharges (int)

if SERVER then
	local Roles = RMHTTT.Roles

	ROLE.loadout = function(ply)
		ply:SetNWInt("RMH_JanCharges", Roles.CVInt(ROLE.id, "charges", 3))
	end

	Roles.RegisterHoldAction("rmh_janitor_clean", {
		key = IN_USE,
		target = "corpse",
		range = 90,
		priority = 10,
		duration = function() return Roles.CVFloat(ROLE.id, "clean_time", 2) end,
		label = "Cleaning",
		color = ROLE.color,
		can_start = function(ply, rag)
			if ply:GetRole() ~= ROLE.id then return false end
			if ply:GetNWInt("RMH_JanCharges", 0) <= 0 then return false, "You are out of cleaning supplies." end
			if rag:IsOnFire() then return false, "The body is burning." end
			if not Roles.CVBool(ROLE.id, "clean_found", true) and CORPSE.GetFound(rag, false) then
				return false, "That body has already been identified."
			end
			return true
		end,
		on_start = function(ply) ply:EmitSound("ambient/water/water_spray1.wav", 50, 110, 0.5) end,
		on_cancel = function(ply) if IsValid(ply) then ply:StopSound("ambient/water/water_spray1.wav") end end,
		on_complete = function(ply, rag)
			ply:StopSound("ambient/water/water_spray1.wav")
			local left = ply:GetNWInt("RMH_JanCharges", 0)
			if left <= 0 then return end
			ply:SetNWInt("RMH_JanCharges", left - 1)
			Roles.TakeCorpseCredits(ply, rag)
			local nick = CORPSE.GetPlayerNick(rag, "someone")
			local pos = rag:GetPos()
			Roles.RemoveCorpse(rag, "janitor", ply)
			sound.Play("ambient/water/drip" .. math.random(1, 4) .. ".wav", pos, 55, 100)
			Roles.Notify(ply, "Cleaned up " .. nick .. ". " .. (left - 1) .. " cleaning(s) left.", ROLE.color)
		end,
	})

	ROLE.TTTPrepareRound = function()
		for _, ply in player.Iterator() do ply:SetNWInt("RMH_JanCharges", 0) end
	end
end

if CLIENT then
	local lines = {{label = "Cleanings left", value = ""}}
	local hint = {text = "Hold E to clean up this body", color = ROLE.color}

	ROLE.HUDPaint = function()
		local client = LocalPlayer()
		if not (IsValid(client) and client:Alive() and client:GetRole() == ROLE.id) then return end
		if GetRoundState() ~= ROUND_ACTIVE or not RMHTTT.Theme then return end
		local Roles, T = RMHTTT.Roles, RMHTTT.Theme

		local left = client:GetNWInt("RMH_JanCharges", 0)
		local max = math.max(1, GetConVar("ttt_janitor_charges") and GetConVar("ttt_janitor_charges"):GetInt() or 3)
		local ln = lines[1]
		ln.value = left .. " / " .. max
		ln.frac = math.Clamp(left / max, 0, 1)
		ln.col = left > 0 and T.Col("text") or T.Bad
		Roles.DrawStatus("janitor", "JANITOR", ROLE.color, lines)

		if left > 0 and not Roles.Hold then
			local tr = client:GetEyeTrace()
			local ent = tr.Entity
			if IsValid(ent) and ent:GetClass() == "prop_ragdoll" and tr.HitPos:Distance(client:GetShootPos()) < 90
				and CORPSE.GetPlayerNick(ent, false) then
				TOT_DrawRoleFX("rmh_hint", hint)
			end
		end
	end
end

RegisterTOTRole(ROLE)
