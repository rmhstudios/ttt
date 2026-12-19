-- Infected Role

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Infected"
ROLE.id = 7 -- Role ID (must be > 2, since 0=Innocent, 1=Traitor, 2=Detective)
ROLE.color = Color(120, 150, 55) -- RMH: was (29, 33, 13), unreadable on dark UI panels
ROLE.scoreboard_color = Color(85, 107, 47)
ROLE.icon = "inf"
ROLE.is_own_team = true
ROLE.win_id = 7
ROLE.win_message = "THE INFECTED CONSUMED EVERYONE!"
ROLE.win_text = "The Infected consumed everyone!"
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.scoring = {
	kill_points = 5,
	teamkill_points = -16,
	award_prefix = "aw_nkinf"
}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Infected role"},
	min_players = {default = 8, description = "Minimum players needed for an Infected to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Infected"},
	max = {default = 1, description = "Maximum number of Infected"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 2, description = "Selection chance when israndom=1 (higher = lower chance)"},
	Speed = {default = 1.5, description = "Speed multiplier for Infected players"},
	OpInfected = {default = 0, description = "Enable overpowered infected mode (999 damage claws for Prime)"},
	fall_damage_multiplier = {default = 0.1, description = "Multiplier for fall damage taken by Infected"},
	damage_resistance = {default = 0.10, description = "Damage resistance (0.10 = 10% less damage)"}
}

-- CLIENT-SIDE LOGIC
if CLIENT then
	_G.TOT_INFECTED_TEAM = _G.TOT_INFECTED_TEAM or {}
	_G.TOT_JESTER_TEAM = _G.TOT_JESTER_TEAM or {}

	net.Receive("TTTInfectedTeam", function()
		_G.TOT_INFECTED_TEAM = {}
		local count = net.ReadUInt(8)
		for i = 1, count do
			local ply = net.ReadEntity()
			if IsValid(ply) then
				_G.TOT_INFECTED_TEAM[ply] = true
			end
		end
	end)

	net.Receive("TTTJesterTeam", function()
		_G.TOT_JESTER_TEAM = {}
		local count = net.ReadUInt(8)
		for i = 1, count do
			local ply = net.ReadEntity()
			if IsValid(ply) then
				_G.TOT_JESTER_TEAM[ply] = true
			end
		end
	end)

	local VISION_RANGE = 1500

	ROLE.PreDrawHalos = function()
		local client = LocalPlayer()

		if not IsValid(client) then return end
		if client:GetRole() ~= ROLE_INFECTED then return end
		if not client:Alive() then return end
		if GetRoundState() ~= ROUND_ACTIVE then return end

		local targets = {}
		local jesters = {}
		local clientPos = client:GetPos()

		for _, v in pairs(player.GetAll()) do
			if v:Alive() and v ~= client and not _G.TOT_INFECTED_TEAM[v] then
				if clientPos:Distance(v:GetPos()) <= VISION_RANGE then
					if _G.TOT_JESTER_TEAM[v] then
						table.insert(jesters, v)
					else
						table.insert(targets, v)
					end
				end
			end
		end

		if #targets > 0 then
			halo.Add(targets, Color(255, 0, 0), 0, 0, 2, true, true)
		end
		if #jesters > 0 then
			halo.Add(jesters, Color(255, 0, 255), 0, 0, 2, true, true)
		end
	end

	ROLE.HUDPaint = function()
		local client = LocalPlayer()
		if not IsValid(client) or not client:Alive() or client:GetRole() ~= ROLE_INFECTED then return end

		local msg_time = client:GetNWFloat("inf_hivemind_msg", 0)
		if msg_time <= 0 or CurTime() >= msg_time then return end

		TOT_DrawRoleFX("infected_hivemind", nil)
	end
end

-- SERVER-SIDE LOGIC
if SERVER then
	util.AddNetworkString("TTTInfectedmenuServer")
	util.AddNetworkString("TTTInfectedmenu")
	util.AddNetworkString("infectedabilitieclient")
	util.AddNetworkString("TTTInfectedTeam")
	util.AddNetworkString("TTTJesterTeam")
	util.AddNetworkString("TTTJesterKillMessage")

	-- players eligible for infection (killed by something other than a gun/explosive/fire)
	local eligible_steamids = {}
	local converted_steamids = {}

	local function FindRespawnLocation(body)
		local offsets = {}
		for i = 0, 360, 15 do
			table.insert(offsets, Vector(math.sin(i), math.cos(i), 0))
		end

		local midsize = Vector(44, 44, 85)
		local tstart = body:GetPos() + Vector(0, 0, midsize.z / 2)

		for _, o in ipairs(offsets) do
			local v = tstart + o * midsize * 1.5
			local tr = util.TraceHull({
				start = v,
				endpos = v,
				mins = midsize / -2,
				maxs = midsize / 2
			})

			if not tr.Hit then
				return v - Vector(0, 0, midsize.z / 2)
			end
		end

		return false
	end

	local function LoadInfectedAbilities()
		local abilities = {}
		local ability_files, _ = file.Find("weapons/infected_abilities/*.lua", "LUA")

		for _, filename in ipairs(ability_files) do
			if filename ~= "shared.lua" then
				ABILITY = nil
				local success = pcall(include, "weapons/infected_abilities/" .. filename)

				if success and ABILITY then
					abilities[string.StripExtension(filename)] = {
						Title = ABILITY.Title or filename,
						Name = ABILITY.Name or filename,
						material = ABILITY.material or "VGUI/infected/icon_leap.png",
						desc = ABILITY.desc or "No description available.",
						type = ABILITY.type or 1
					}
				end
			end
		end

		ABILITY = nil
		return abilities
	end

	local function SendInfectedTeamList()
		local infected_players, serialkiller_players, traitor_players, jester_players = {}, {}, {}, {}

		for _, ply in ipairs(player.GetAll()) do
			if ply:GetRole() == ROLE.id then
				table.insert(infected_players, ply)
			elseif ply:GetRole() == ROLE_SERIALKILLER then
				table.insert(serialkiller_players, ply)
			elseif ply:IsTraitor() then
				table.insert(traitor_players, ply)
			elseif ply:GetRole() == ROLE_JESTER then
				table.insert(jester_players, ply)
			end
		end

		for _, infected in ipairs(infected_players) do
			net.Start("TTTInfectedTeam")
			net.WriteUInt(#infected_players, 8)
			for _, ply in ipairs(infected_players) do net.WriteEntity(ply) end
			net.Send(infected)
		end

		-- jester list also goes to infected/SK/traitors so their wallhacks skip jesters
		local jester_recipients = {}
		for _, ply in ipairs(infected_players) do table.insert(jester_recipients, ply) end
		for _, ply in ipairs(serialkiller_players) do table.insert(jester_recipients, ply) end
		for _, ply in ipairs(traitor_players) do table.insert(jester_recipients, ply) end

		for _, recipient in ipairs(jester_recipients) do
			net.Start("TTTJesterTeam")
			net.WriteUInt(#jester_players, 8)
			for _, ply in ipairs(jester_players) do net.WriteEntity(ply) end
			net.Send(recipient)
		end
	end

	-- RMH: any client could request this without limit, and every request re-ran file.Find + include() on every
	-- ability file (recompiling Lua from disk): built once now, and one request per player per second
	local abilities_cache, ability_names
	local function Abilities()
		if not abilities_cache then
			abilities_cache = LoadInfectedAbilities()
			ability_names = {}
			for _, v in pairs(abilities_cache) do ability_names[v.Name] = true end -- clients send ABILITY.Name
		end
		return abilities_cache
	end

	net.Receive("TTTInfectedmenuServer", function(len, ply)
		if (ply.rmh_cd_infmenu or 0) > CurTime() then return end
		ply.rmh_cd_infmenu = CurTime() + 1
		net.Start("TTTInfectedmenu")
		net.WriteTable(Abilities())
		net.Send(ply)
	end)

	-- RMH: the client's choice is networked to everyone; only real ability names, only on change, 4 per second
	net.Receive("infectedabilitieclient", function(len, ply)
		if (ply.rmh_cd_infpick or 0) > CurTime() then return end
		ply.rmh_cd_infpick = CurTime() + 0.25
		local pick = net.ReadString()
		Abilities()
		if not ability_names[pick] then return end
		if ply:GetNWString("infectedabilitie", "") == pick then return end
		ply:SetNWString("infectedabilitie", pick)
	end)

	ROLE.PlayerLoadout = function(ply)
		if GetRoundState() ~= ROUND_ACTIVE then return end
		if ply:GetRole() ~= ROLE.id then return end

		if ply:GetInfectedPrime() then
			-- keep whatever they had selected, don't force-switch to primeclaw
			local current_wep = ply:GetActiveWeapon()
			ply:Give("weapon_inf_primeclaw")
			if IsValid(current_wep) then
				ply:SelectWeapon(current_wep:GetClass())
			end
		else
			ply:Give("weapon_inf_claw")
			ply:SelectWeapon("weapon_inf_claw")
		end
	end

	ROLE.PlayerCanPickupWeapon = function(ply, wep)
		if ply:GetRole() ~= ROLE.id or ply:GetInfectedPrime() then return end

		local wepclass = wep:GetClass()
		if wepclass ~= "weapon_inf_claw" and wepclass ~= "weapon_zm_carry"
			and wepclass ~= "weapon_zm_improvised" and wepclass ~= "weapon_ttt_unarmed" then
			return false
		end
	end

	ROLE.EntityTakeDamage = function(target, dmginfo)
		local attacker = dmginfo:GetAttacker()

		-- infected deal less bullet damage with guns to push them toward melee
		if IsValid(attacker) and attacker:IsPlayer() and attacker:GetRole() == ROLE.id and dmginfo:IsBulletDamage() then
			local weapon = attacker:GetActiveWeapon()
			if IsValid(weapon) and weapon:GetClass() ~= "weapon_inf_claw" and weapon:GetClass() ~= "weapon_inf_primeclaw" then
				dmginfo:ScaleDamage(0.5)
			end
		end

		if not IsValid(target) or not target:IsPlayer() or target:GetRole() ~= ROLE.id then return end

		if dmginfo:IsDamageType(DMG_FALL) then
			dmginfo:ScaleDamage(GetConVar("ttt_infected_fall_damage_multiplier"):GetFloat())
			return
		end

		if dmginfo:IsBulletDamage() and dmginfo:GetBaseDamage() > 0 then
			-- rough headshot correction: TTT already applied its 2x multiplier by now
			dmginfo:ScaleDamage(0.5)
		end

		dmginfo:ScaleDamage(1 - GetConVar("ttt_infected_damage_resistance"):GetFloat())
	end

	ROLE.ScalePlayerDamage = function(target, hitgroup, dmginfo)
		local attacker = dmginfo:GetAttacker()

		if IsValid(attacker) and attacker:IsPlayer() and attacker:GetRole() == ROLE.id
			and hitgroup == HITGROUP_HEAD and dmginfo:IsBulletDamage() then
			local weapon = attacker:GetActiveWeapon()
			if IsValid(weapon) and weapon:GetClass() ~= "weapon_inf_claw" and weapon:GetClass() ~= "weapon_inf_primeclaw" then
				dmginfo:ScaleDamage(0.6)
			end
		end

		if IsValid(target) and target:IsPlayer() and target:GetRole() == ROLE.id and hitgroup == HITGROUP_HEAD then
			dmginfo:ScaleDamage(0.5)
		end
	end

	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		SendInfectedTeamList()
	end

	ROLE.PlayerSpawn = function(ply)
		SendInfectedTeamList()
	end

	ROLE.TTTBeginRound = function()
		eligible_steamids = {}
		converted_steamids = {}

		for _, ply in ipairs(player.GetAll()) do
			if ply:GetRole() ~= ROLE.id then
				ply:SetInfectedPrime(false)
			end
			ply:SetInfectedConverting(false)
			ply:SetNWFloat("inf_hivemind_msg", 0)
			ply:SetNWBool("infectedclaws", false)
			ply:SetMaterial("")
		end

		timer.Simple(1, SendInfectedTeamList)
	end

	ROLE.TTTPrepareRound = function()
		for _, ply in ipairs(player.GetAll()) do
			ply:SetNWBool("infectedclaws", false)
			ply:SetMaterial("")
			ply:SetInfectedPrime(false)
			ply:SetNWFloat("inf_hivemind_msg", 0)

			if ply:HasWeapon("weapon_inf_claw") then ply:StripWeapon("weapon_inf_claw") end
			if ply:HasWeapon("weapon_inf_primeclaw") then ply:StripWeapon("weapon_inf_primeclaw") end
		end
	end

	-- round-start/force only, never conversion - the only place Prime gets granted
	ROLE.TTTPlayerRoleAssigned = function(ply)
		if ply:GetRole() ~= ROLE.id then return end

		ply:SetInfectedPrime(true)
		local current_wep = ply:GetActiveWeapon()
		ply:Give("weapon_inf_primeclaw")
		if IsValid(current_wep) then
			ply:SelectWeapon(current_wep:GetClass())
		end
		ply:SetNWFloat("inf_hivemind_msg", CurTime() + 10)
	end

	ROLE.DoPlayerDeath = function(victim, attacker, dmginfo)
		if not IsValid(victim) or not victim:IsPlayer() then return end
		if victim:GetRole() == ROLE.id then return end

		if not dmginfo:IsBulletDamage() and not dmginfo:IsExplosionDamage() and not dmginfo:IsDamageType(DMG_BURN) then
			table.insert(eligible_steamids, victim:SteamID())
		end
	end

	ROLE.PlayerDeath = function(victim, inflictor, attacker)
		if not IsValid(victim) or not victim:IsPlayer() then return end
		if not IsValid(attacker) or not attacker:IsPlayer() then return end
		if GetRoundState() ~= ROUND_ACTIVE then return end
		if attacker:GetRole() ~= ROLE.id then return end
		if not table.HasValue(eligible_steamids, victim:SteamID()) then return end
		if table.HasValue(converted_steamids, victim:SteamID()) then return end
		if victim:GetRole() == ROLE_PHOENIX and not victim:GetPhoenixDeath() then return end -- Phoenix's own revive takes priority on their first life

		table.insert(converted_steamids, victim:SteamID())

		local rag_ent = victim.server_ragdoll or victim:GetRagdollEntity()

		-- vanilla's PlayerDeath minus SetTeam(TEAM_SPEC), so conversion doesn't flicker the win check
		-- RMH: shared helper; it flags the victim so the wrapped GM:PlayerDeath skips vanilla instead of this
		-- hook returning true (which silenced every other PlayerDeath hook for this death)
		RMHTTT.Roles.FakeDeath(victim, OBS_MODE_CHASE)

		victim:SetInfectedConverting(true)
		victim:Spectate(OBS_MODE_CHASE)
		victim:SpectateEntity(rag_ent)

		local round_id = RMHTTT.Roles.RoundID()
		timer.Simple(1, function()
			if not IsValid(victim) then return end
			-- RMH: a restart inside this second must not convert someone in the next round
			if GetRoundState() ~= ROUND_ACTIVE or RMHTTT.Roles.RoundID() ~= round_id then victim:SetInfectedConverting(false) return end
			if victim:Alive() then victim:SetInfectedConverting(false) return end

			victim:SpawnForRound(true)
			victim:UnSpectate()

			if IsValid(rag_ent) then
				local spawn_pos = FindRespawnLocation(rag_ent)
				if spawn_pos then
					victim:SetPos(spawn_pos)
					victim:SetEyeAngles(Angle(0, rag_ent:GetAngles().y, 0))
				else
					-- ring-trace failed, fall back to a real spawnpoint instead of the corpse spot
					victim:Spawn()
				end
				rag_ent:Remove()
			end

			local old_role = victim:GetRole()
			victim:SetRole(ROLE.id)
			victim:SetInfectedPrime(false)
			victim:SetInfectedConverting(false)
			victim:SetNWFloat("inf_hivemind_msg", CurTime() + 10)

			victim:StripWeapons()
			victim:Give("weapon_inf_claw")
			victim:SelectWeapon("weapon_inf_claw")

			hook.Call("TTTPlayerRoleChanged", nil, victim, old_role, ROLE.id)

			victim:SetHealth(100)
			SendFullStateUpdate()

			timer.Simple(0.5, SendInfectedTeamList)
		end)
	end

	-- keeps the black claws material in sync with whether claws are the active weapon
	timer.Create("TOTInfectedClawsMaterialCheck", 0.5, 0, function()
		for _, ply in ipairs(player.GetAll()) do
			if IsValid(ply) and ply:Alive() and ply:GetRole() == ROLE.id then
				local wep = ply:GetActiveWeapon()
				local has_claws = IsValid(wep) and (wep:GetClass() == "weapon_inf_claw" or wep:GetClass() == "weapon_inf_primeclaw")

				if has_claws and not ply:GetNWBool("infectedclaws", false) then
					ply:SetNWBool("infectedclaws", true)
					ply:SetMaterial("phoenix_storms/black_brushes")
				elseif not has_claws and ply:GetNWBool("infectedclaws", false) then
					ply:SetNWBool("infectedclaws", false)
					ply:SetMaterial("")
				end
			end
		end
	end)
end

-- Speed boost while claws are the active weapon
-- RMH: return nil when it doesn't apply (returning 1 blocked every other TTTPlayerSpeedModifier hook)
ROLE.TTTPlayerSpeedModifier = function(ply, slowed, mv)
	if not IsValid(ply) or ply:GetRole() ~= ROLE.id then return end

	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and (wep:GetClass() == "weapon_inf_claw" or wep:GetClass() == "weapon_inf_primeclaw") then
		local cv = GetConVar("ttt_infected_Speed")
		return cv and cv:GetFloat() or ROLE.convars.Speed.default
	end
end

RegisterTOTRole(ROLE)
