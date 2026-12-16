-- RMH TTT - Vampire (traitor team). Inspired by Custom Roles for TTT / Town of Salem.
-- Hold USE on a body for a few seconds to drink it: heals and erases the body (and its DNA).
-- Optional bloodlust: after going too long without feeding the Vampire slowly loses health.

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Vampire"
ROLE.id = 10
ROLE.color = Color(150, 20, 40)
ROLE.icon = "rmh_t_vampire"
ROLE.icon_mat = "vgui/ttt/rmh/rmh_t_vampire.png"
ROLE.is_traitor_team = true
ROLE.has_shop = true -- mirrors the Traitor shop
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Vampire role (traitor team)"},
	min_players = {default = 6, description = "Minimum players needed for a Vampire to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Vampire (taken from the traitors)"},
	max = {default = 1, description = "Maximum number of Vampires"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	drain_time = {default = 3, description = "Seconds of holding USE on a body to drink it"},
	drain_heal = {default = 50, description = "Health restored by drinking a body"},
	drain_maxhealth = {default = 150, description = "Drinking can heal up to this much health"},
	drain_found = {default = 1, description = "1 = identified bodies can be drunk too"},
	bloodlust = {default = 1, description = "1 = lose health after going too long without feeding"},
	bloodlust_time = {default = 120, description = "Seconds without feeding before bloodlust starts"},
	bloodlust_damage = {default = 2, description = "Health lost per bloodlust tick"},
	bloodlust_interval = {default = 3, description = "Seconds between bloodlust ticks"},
	bloodlust_minhealth = {default = 10, description = "Bloodlust never takes the Vampire below this (0 = it can kill)"},
}

-- networked: RMH_VampFed (float, CurTime of the last meal / role start)

if SERVER then
	local Roles = RMHTTT.Roles

	local function Fed(ply) ply:SetNWFloat("RMH_VampFed", CurTime()) end

	-- loadout runs once per round when the role is assigned (round start, force command, swaps)
	ROLE.loadout = function(ply) Fed(ply) end

	Roles.RegisterHoldAction("rmh_vampire_drain", {
		key = IN_USE,
		target = "corpse",
		range = 90,
		priority = 10,
		duration = function() return Roles.CVFloat(ROLE.id, "drain_time", 3) end,
		label = "Drinking",
		color = ROLE.color,
		can_start = function(ply, rag)
			if ply:GetRole() ~= ROLE.id then return false end
			if rag:IsOnFire() then return false, "The body is burning." end
			if not Roles.CVBool(ROLE.id, "drain_found", true) and CORPSE.GetFound(rag, false) then
				return false, "That body has already been identified."
			end
			return true
		end,
		on_start = function(ply) ply:EmitSound("npc/barnacle/barnacle_tongue_pull1.wav", 55, 100, 0.6) end,
		on_complete = function(ply, rag)
			local maxhp = Roles.CVInt(ROLE.id, "drain_maxhealth", 150)
			local heal = Roles.CVInt(ROLE.id, "drain_heal", 50)
			local before = ply:Health()
			ply:SetHealth(math.max(before, math.min(maxhp, before + heal)))
			Fed(ply)
			Roles.TakeCorpseCredits(ply, rag)
			local nick = CORPSE.GetPlayerNick(rag, "someone")
			local pos = rag:GetPos()
			Roles.RemoveCorpse(rag, "vampire", ply)
			sound.Play("npc/barnacle/barnacle_gulp2.wav", pos, 60, 100)
			Roles.Notify(ply, "You drank " .. nick .. " (+" .. (ply:Health() - before) .. " HP).", ROLE.color)
		end,
	})

	local next_tick = {}

	timer.Create("RMH_VampireBloodlust", 1, 0, function()
		if GetRoundState() ~= ROUND_ACTIVE or not Roles.CVBool(ROLE.id, "bloodlust", true) then return end
		local now = CurTime()
		local grace = Roles.CVFloat(ROLE.id, "bloodlust_time", 120)
		local interval = math.max(0.5, Roles.CVFloat(ROLE.id, "bloodlust_interval", 3))
		for _, ply in player.Iterator() do
			if ply:GetRole() == ROLE.id and ply:Alive() and ply:IsTerror() then
				local fed = ply:GetNWFloat("RMH_VampFed", 0)
				if fed <= 0 then
					Fed(ply)
				elseif now - fed > grace and now >= (next_tick[ply] or 0) then
					next_tick[ply] = now + interval
					local minhp = Roles.CVInt(ROLE.id, "bloodlust_minhealth", 10)
					local hp = ply:Health() - Roles.CVInt(ROLE.id, "bloodlust_damage", 2)
					if hp <= 0 and minhp <= 0 then
						local dmg = DamageInfo()
						dmg:SetDamage(ply:Health() + 10)
						dmg:SetDamageType(DMG_DIRECT)
						dmg:SetAttacker(game.GetWorld())
						dmg:SetInflictor(game.GetWorld())
						ply:TakeDamageInfo(dmg)
					elseif ply:Health() > minhp then
						ply:SetHealth(math.max(minhp, hp))
					end
				end
			end
		end
	end)

	ROLE.TTTPrepareRound = function()
		next_tick = {}
		for _, ply in player.Iterator() do ply:SetNWFloat("RMH_VampFed", 0) end
	end

	ROLE.PlayerDisconnected = function(ply) next_tick[ply] = nil end
end

if CLIENT then
	local lines = {{label = "Bloodlust", value = ""}, {label = "Bodies", value = "Hold E to drink"}}
	local hint = {text = "Hold E to drink this body", color = ROLE.color}

	ROLE.HUDPaint = function()
		local client = LocalPlayer()
		if not (IsValid(client) and client:Alive() and client:GetRole() == ROLE.id) then return end
		if GetRoundState() ~= ROUND_ACTIVE or not RMHTTT.Theme then return end
		local Roles, T = RMHTTT.Roles, RMHTTT.Theme

		local bl = lines[1]
		if GetConVar("ttt_vampire_bloodlust") and GetConVar("ttt_vampire_bloodlust"):GetBool() then
			local grace = GetConVar("ttt_vampire_bloodlust_time"):GetFloat()
			local fed = client:GetNWFloat("RMH_VampFed", CurTime())
			local left = grace - (CurTime() - fed)
			if left > 0 then
				bl.value = string.FormattedTime(left, "%02i:%02i")
				bl.frac = math.Clamp(left / math.max(1, grace), 0, 1)
				bl.col = left < 20 and T.Warn or T.Col("text")
			else
				bl.value = "THIRSTING"
				bl.frac = 0
				bl.col = T.Bad
			end
		else
			bl.value = "off"
			bl.frac = nil
			bl.col = T.Col("dim")
		end
		Roles.DrawStatus("vampire", "VAMPIRE", ROLE.color, lines)

		if not Roles.Hold then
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
