-- Jester Role

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Jester"
ROLE.id = 4 -- Role ID (must be > 2, since 0=Innocent, 1=Traitor, 2=Detective)
ROLE.color = Color(255, 0, 255)
ROLE.icon = "jes"
ROLE.is_own_team = true
ROLE.win_id = 12
ROLE.counts_for_win_condition = false -- surviving Jesters never block another team's win - they win/lose entirely through their own death, not through outlasting anyone
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Jester role"},
	min_players = {default = 6, description = "Minimum players needed for a Jester to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Jester"},
	max = {default = 1, description = "Maximum number of Jesters"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 4, description = "Selection chance when israndom=1 (higher = lower chance)"},

	winstate = {default = 1, description = "1=Jester wins (round ends), 2=killer dies (round continues), 3=killer becomes Jester, 4=Jester respawns as the killer's role, 5=Jester respawns as the opposite of the killer's role, 6=killer explodes after 10s and Jester respawns as Jester"},
	winrandom = {default = 1, description = "1=use winstate as-is, 2=pick a random state each round from data/rolecommands/jesterwinstates.txt"},

	comments = {default = 1, description = "Who gets told the Jester was killed: 1=traitors only, 2=everyone"},
	randomcomments = {default = 0, description = "Announce this round's win state at round start: 0=off, 1=Jester only, 2=everyone"},

	karma_penalty = {default = 150, description = "Karma subtracted from whoever kills the Jester"},

	traitor = {default = 0, description = "0=Traitors killing the Jester triggers the win state, 1=Traitors are immune (no win state at all)"},
	traitor_winstate1 = {default = 0, description = "0=Traitors killing the Jester never ends the round even if winstate=1 (other winstates still trigger normally), 1=Traitors also trigger round-end"},
	infected = {default = 0, description = "0=Infected killing the Jester triggers the win state, 1=Infected are immune (no win state)"}
}

local plymeta = FindMetaTable("Player")

function plymeta:SetJesterCorpse(ent) self:SetNWEntity("jester_corpse", ent or NULL) end
function plymeta:GetJesterCorpse() return self:GetNWEntity("jester_corpse", NULL) end
function plymeta:SetJesterRespawning(bool) self:SetNWBool("jester_respawning", bool) end
function plymeta:GetJesterRespawning() return self:GetNWBool("jester_respawning", false) end

if SERVER then
	util.AddNetworkString("TTTJesterKillMessage")
	util.AddNetworkString("TOT_JesterConfetti")

	-- finds an unobstructed spot in a ring around the corpse to respawn at (same as Phoenix)
	local function FindRespawnLocation(body)
		local offsets = {}
		for i = 0, 360, 15 do
			table.insert(offsets, Vector(math.sin(i), math.cos(i), 0))
		end

		local midsize = Vector(44, 44, 85)
		local tstart = body:GetPos() + Vector(0, 0, midsize.z / 2)

		for _, o in ipairs(offsets) do
			local v = tstart + o * midsize * 1.5
			local tr = util.TraceHull({start = v, endpos = v, mins = midsize / -2, maxs = midsize / 2})
			if not tr.Hit then
				return v - Vector(0, 0, midsize.z / 2)
			end
		end

		return false
	end

	-- starting kit + leftover metadata reset for whichever role the Jester (or their killer) ends up as
	local function GiveRoleWeapons(ply, role)
		ply:StripWeapons()

		if role == ROLE.id then
			ply:Give("weapon_jes_magnetostick")
			ply:Give("weapon_ttt_unarmed")
		elseif role == ROLE_SERIALKILLER then
			ply:Give("weapon_sk_knife")
			ply:Give("weapon_zm_carry")
			ply:Give("weapon_ttt_unarmed")
		elseif role == ROLE_INFECTED then
			ply:Give("weapon_inf_claw")
			ply:Give("weapon_ttt_unarmed")
			ply:SelectWeapon("weapon_inf_claw")
		else
			ply:Give("weapon_zm_carry")
			ply:Give("weapon_ttt_unarmed")
			ply:Give("weapon_zm_improvised")
		end
	end

	local function ResetRoleMetadata(ply, new_role)
		ply:SetPhoenixDeath(false)
		ply:SetPhoenixRespawning(false)
		ply:SetPhoenixCorpse(nil)
		ply:SetNWBool("PhoenixBlinded", false)
		ply:SetSKSmokeTimer(0)
		ply:SetInfectedPrime(false)
		ply:SetInfectedConverting(false)
		ply:SetNWFloat("inf_hivemind_msg", 0)
		ply:SetNWBool("infectedclaws", false)
		ply:SetMaterial("")
		ply:SetNWString("infectedabilitie", "")
		ply:SetJesterCorpse(nil)
		ply:SetJesterRespawning(false)

		if new_role == ROLE_SERIALKILLER then
			ply:SetSKSmokeTimer(CurTime() + GetConVar("ttt_serialkiller_smoke_timer"):GetInt())
		end
	end

	-- shared by winstate 4 and 5: kills the attacker for good, then respawns the Jester as new_role
	local function RespawnJesterAs(victim, attacker, new_role)
		-- team gets restored in ROLE.PostPlayerDeath, which fires after vanilla's own SetTeam(TEAM_SPEC)
		victim:SetJesterRespawning(true)

		if IsValid(attacker) and attacker:Alive() then
			attacker:Kill()
		end

		local round_id = RMHTTT.Roles.RoundID() -- RMH: never act on a later round
		timer.Simple(0.1, function()
			if not IsValid(victim) or RMHTTT.Roles.RoundID() ~= round_id then return end

			local corpse_ent = nil
			local victim_sid64 = victim:SteamID64()
			for _, ent in ipairs(ents.FindByClass("prop_ragdoll")) do
				if IsValid(ent) and ent.player_ragdoll and ent.sid64 == victim_sid64 then
					corpse_ent = ent
					victim:SetJesterCorpse(corpse_ent)
					break
				end
			end

			timer.Simple(0.5, function()
				if not IsValid(victim) then return end
				if GetRoundState() ~= ROUND_ACTIVE or RMHTTT.Roles.RoundID() ~= round_id then return end

				local corpse = victim:GetJesterCorpse()
				local corpse_pos = IsValid(corpse) and corpse:GetPos() or nil

				victim:SpawnForRound(false)
				local old_role = victim:GetRole()
				victim:SetRole(new_role)

				ResetRoleMetadata(victim, new_role)
				GiveRoleWeapons(victim, new_role)

				hook.Call("TTTPlayerRoleChanged", nil, victim, old_role, new_role)
				RMHTTT.Roles.GiveLoadout(victim, new_role, true) -- RMH: RMH roles' own kit (brain brush, knife...)

				if corpse_pos and IsValid(corpse) then
					local safe_pos = FindRespawnLocation(corpse)
					if safe_pos then
						victim:SetPos(safe_pos)
					else
						-- ring-trace failed, fall back to a real spawnpoint instead of the corpse spot
						victim:Spawn()
					end
					corpse:Remove()
					victim:SetJesterCorpse(nil)
				else
					victim:Spawn()
				end

				victim:SetJesterRespawning(false)
				SendFullStateUpdate()
			end)
		end)
	end

	local function EnsureMagnetoStick(ply)
		if not (IsValid(ply) and ply:Alive() and ply:GetRole() == ROLE.id) then return end
		if ply:HasWeapon("weapon_jes_magnetostick") then return end
		if ply:HasWeapon("weapon_zm_carry") then ply:StripWeapon("weapon_zm_carry") end
		ply:Give("weapon_jes_magnetostick")
	end

	local function AnnounceJesterKilled(attacker, comments)
		local msg = attacker:Nick() .. " killed the Jester!"

		-- the killer always learns what they did, regardless of who else is told
		attacker:ChatPrint(msg)

		local recipients = {}
		if comments == 1 then
			for _, ply in ipairs(player.GetAll()) do
				if IsValid(ply) and ply ~= attacker and ply:GetTraitor() then table.insert(recipients, ply) end
			end
		elseif comments == 2 then
			for _, ply in ipairs(player.GetAll()) do
				if IsValid(ply) and ply ~= attacker then table.insert(recipients, ply) end
			end
		end

		for _, ply in ipairs(recipients) do
			ply:ChatPrint(msg)
		end

		-- center-screen popup goes to the killer plus whoever else "comments" allows
		net.Start("TTTJesterKillMessage")
		net.WriteString(msg)
		net.Send(attacker)
		if #recipients > 0 then net.Send(recipients) end
	end

	ROLE.PlayerDeath = function(victim, inflictor, attacker)
		if not IsValid(victim) or victim:GetRole() ~= ROLE.id then return end

		-- the Jester-only stick shouldn't drop as a normal world pickup
		if victim:HasWeapon("weapon_jes_magnetostick") then
			victim:StripWeapon("weapon_jes_magnetostick")
		end

		if GetRoundState() ~= ROUND_ACTIVE then return end

		-- only another player's kill counts toward a win state - not world damage, fall damage, props, or suicide
		if not IsValid(attacker) or not attacker:IsPlayer() or attacker == victim then return end

		if GetConVar("ttt_jester_traitor"):GetInt() == 1 and attacker:GetTraitor() then return end
		if GetConVar("ttt_jester_infected"):GetInt() == 1 and attacker:GetRole() == ROLE_INFECTED then return end

		net.Start("TOT_JesterConfetti")
		net.WriteEntity(victim)
		net.Broadcast()

		local winstate = GetConVar("ttt_jester_winstate"):GetInt()
		local karma_penalty = GetConVar("ttt_jester_karma_penalty"):GetInt()

		if KARMA.IsEnabled() then
			attacker:SetLiveKarma(math.max(0, attacker:GetLiveKarma() - karma_penalty))
		end
		attacker:SetFrags(attacker:Frags() - 5)

		AnnounceJesterKilled(attacker, GetConVar("ttt_jester_comments"):GetInt())

		-- winstates 4/5/6 fake the Jester's death - replicate vanilla's death effects minus SetTeam(TEAM_SPEC)
		local fakes_death = winstate == 4 or winstate == 5 or winstate == 6

		-- RMH: shared helper flags the victim so the wrapped GM:PlayerDeath skips vanilla (no "return true")
		if fakes_death then
			RMHTTT.Roles.FakeDeath(victim, OBS_MODE_IN_EYE)
		end

		-- winstate 1 has its own traitor exception separate from the blanket immunity above
		local traitor_blocks_winstate1 = attacker:GetTraitor() and GetConVar("ttt_jester_traitor_winstate1"):GetInt() == 0

		if winstate == 1 then
			if not traitor_blocks_winstate1 and GetConVar("ttt_debug_preventwin"):GetInt() == 0 then
				-- delayed so the kill announcement is actually visible before the round report covers it
				local round_id = RMHTTT.Roles.RoundID()
				timer.Simple(2, function()
					if GetRoundState() == ROUND_ACTIVE and RMHTTT.Roles.RoundID() == round_id then EndRound(ROLE.win_id) end
				end)
			end
		elseif winstate == 2 then
			if IsValid(attacker) and attacker:Alive() then attacker:Kill() end
		elseif winstate == 3 then
			if IsValid(attacker) and attacker:Alive() then
				local old_role = attacker:GetRole()
				attacker:SetRole(ROLE.id)
				attacker:StripWeapons()
				attacker:Give("weapon_zm_carry")
				-- RMH: the new Jester never got told their own role (only the list), and got no magneto stick
				net.Start("TOT_Role")
				net.WriteUInt(ROLE.id, 8)
				net.Send(attacker)
				EnsureMagnetoStick(attacker)
				SendFullStateUpdate()
				hook.Call("TTTPlayerRoleChanged", nil, attacker, old_role, ROLE.id)
			end
		elseif winstate == 4 then
			RespawnJesterAs(victim, attacker, IsValid(attacker) and attacker:GetRole() or ROLE_INNOCENT)
		elseif winstate == 5 then
			local new_role = ROLE_INNOCENT
			if IsValid(attacker) then
				if attacker:GetTraitor() then new_role = ROLE_INNOCENT
				elseif attacker:IsInnocentTeam() then new_role = ROLE_TRAITOR -- RMH: Survivalist/Phoenix/... too
				elseif attacker:GetRole() == ROLE_SERIALKILLER then new_role = ROLE_INFECTED
				elseif attacker:GetRole() == ROLE_INFECTED then new_role = ROLE_SERIALKILLER end
			end
			RespawnJesterAs(victim, attacker, new_role)
		elseif winstate == 6 then
			if IsValid(attacker) and attacker:Alive() then
				attacker:ChatPrint("You killed the Jester! You will die in 10 seconds...")

				victim:SetJesterRespawning(true)
				local round_id = RMHTTT.Roles.RoundID() -- RMH: the 10 s fuse must not go off in the next round

				timer.Simple(0.1, function()
					if not IsValid(victim) then return end

					local victim_sid64 = victim:SteamID64()
					for _, ent in ipairs(ents.FindByClass("prop_ragdoll")) do
						if IsValid(ent) and ent.player_ragdoll and ent.sid64 == victim_sid64 then
							victim:SetJesterCorpse(ent)
							break
						end
					end
				end)

				timer.Simple(10, function()
					if RMHTTT.Roles.RoundID() ~= round_id or GetRoundState() ~= ROUND_ACTIVE then return end
					if not (IsValid(attacker) and attacker:Alive()) then return end

					local explode = ents.Create("env_explosion")
					if IsValid(explode) then
						explode:SetPos(attacker:GetPos())
						explode:SetOwner(attacker)
						explode:Spawn()
						explode:SetKeyValue("iMagnitude", "200")
						explode:Fire("Explode", 0, 0)
					end

					attacker:Kill()

					timer.Simple(0.5, function()
						if not IsValid(victim) then return end
						if GetRoundState() ~= ROUND_ACTIVE or RMHTTT.Roles.RoundID() ~= round_id then return end

						victim:SpawnForRound(false)
						local old_role = victim:GetRole()
						victim:SetRole(ROLE.id)
						victim:Give("weapon_jes_magnetostick")
						victim:Give("weapon_ttt_unarmed")
						hook.Call("TTTPlayerRoleChanged", nil, victim, old_role, ROLE.id)

						local corpse = victim:GetJesterCorpse()
						if IsValid(corpse) then
							local safe_pos = FindRespawnLocation(corpse)
							if safe_pos then
								victim:SetPos(safe_pos)
							else
								-- ring-trace failed, fall back to a real spawnpoint instead of the corpse spot
								victim:Spawn()
							end
							corpse:Remove()
							victim:SetJesterCorpse(nil)
						else
							victim:Spawn()
						end

						victim:SetJesterRespawning(false)
						SendFullStateUpdate()
					end)
				end)
			end
		end

	end


	ROLE.PlayerLoadout = function(ply)
		EnsureMagnetoStick(ply)
	end

	ROLE.TTTBeginRound = function()
		if GetConVar("ttt_jester_enabled"):GetInt() == 0 then return end

		timer.Simple(0.5, function()
			for _, ply in ipairs(player.GetAll()) do
				EnsureMagnetoStick(ply)
			end
		end)

		local winrandom = GetConVar("ttt_jester_winrandom"):GetInt()

		if winrandom == 2 then
			local filepath = "rolecommands/jesterwinstates.txt"
			local json_data = file.Read(filepath, "DATA")

			if not json_data then
				if not file.Exists("rolecommands", "DATA") then file.CreateDir("rolecommands") end
				json_data = util.TableToJSON({1, 2, 3, 4, 5, 6})
				file.Write(filepath, json_data)
			end

			local winstates = util.JSONToTable(json_data)
			if winstates and #winstates > 0 then
				GetConVar("ttt_jester_winstate"):SetInt(winstates[math.random(#winstates)])
			end
		end

		local randomcomments = GetConVar("ttt_jester_randomcomments"):GetInt()
		if randomcomments == 0 then return end

		timer.Simple(1, function()
			local winstate_messages = {
				[1] = "When the Jester dies the round is over.",
				[2] = "When the Jester dies, whoever killed them dies.",
				[3] = "When the Jester dies, whoever killed them becomes a Jester.",
				[4] = "When the Jester dies, whoever killed them dies and the Jester respawns with the role of the person who killed them.",
				[5] = "When the Jester dies, whoever killed them dies and the Jester respawns with the opposite role of the person who killed them.",
				[6] = "The Jester doesn't die - whoever kills them explodes 10 seconds later."
			}
			local msg = winstate_messages[GetConVar("ttt_jester_winstate"):GetInt()] or "Unknown Jester win state."

			local recipients = player.GetAll()
			if randomcomments == 1 then
				recipients = {}
				for _, ply in ipairs(player.GetAll()) do
					if ply:GetRole() == ROLE.id then table.insert(recipients, ply) end
				end
			end

			for _, ply in ipairs(recipients) do
				if IsValid(ply) then
					ply:ChatPrint(msg)
					net.Start("TTTJesterKillMessage")
					net.WriteString(msg)
					net.Send(ply)
				end
			end
		end)
	end

	-- Jester can't hurt anyone - their weapon, thrown props, all of it - and is immune to fire/fall/explosion
	ROLE.EntityTakeDamage = function(target, dmg)
		if IsValid(target) and target:IsPlayer() and target:GetRole() == ROLE.id then
			local dmgtype = dmg:GetDamageType()
			if bit.band(dmgtype, DMG_BURN) ~= 0 or bit.band(dmgtype, DMG_FALL) ~= 0 or bit.band(dmgtype, DMG_BLAST) ~= 0 then
				dmg:SetDamage(0)
				return true
			end
		end

		local attacker = dmg:GetAttacker()
		if IsValid(attacker) and attacker:IsPlayer() and attacker:GetRole() == ROLE.id then
			dmg:SetDamage(0)
			return true
		end

		local inflictor = dmg:GetInflictor()
		if IsValid(inflictor) and (inflictor:GetClass() == "prop_physics" or inflictor:GetClass() == "prop_physics_multiplayer") then
			local owner = inflictor:GetOwner()
			if IsValid(owner) and owner:IsPlayer() and owner:GetRole() == ROLE.id then
				dmg:SetDamage(0)
				return true
			end
		end
	end

	ROLE.PlayerCanPickupWeapon = function(ply, wep)
		if not IsValid(ply) or not IsValid(wep) then return end
		if ply:GetRole() ~= ROLE.id then return end

		if wep.IsGrenade or wep.Kind == WEAPON_NADE or string.find(wep:GetClass(), "grenade") then
			return false
		end
	end
end

if CLIENT then
	net.Receive("TTTJesterKillMessage", function()
		local msg = net.ReadString()
		local end_time = CurTime() + 4

		hook.Add("HUDPaint", "TOTJesterKillMessage", function()
			if CurTime() >= end_time then
				hook.Remove("HUDPaint", "TOTJesterKillMessage")
				return
			end

			TOT_DrawRoleFX("jester_kill_announce", {text = msg})
		end)
	end)

	-- old-town's confetti burst + sound on a Jester death, ported as-is
	local confetti_mat = Material("confetti.png")

	net.Receive("TOT_JesterConfetti", function()
		local victim = net.ReadEntity()
		if not IsValid(victim) then return end

		victim:EmitSound("birthdayparty.mp3")

		local pos = victim:GetPos() + Vector(0, 0, victim:OBBMaxs().z)
		local velMax, gravMax = 200, 50
		local gravity = Vector(math.random(-gravMax, gravMax), math.random(-gravMax, gravMax), math.random(-gravMax, 0))

		local emitter = ParticleEmitter(pos, true)
		for i = 1, 150 do
			local p = emitter:Add(confetti_mat, pos)
			p:SetStartSize(math.random(6, 10))
			p:SetEndSize(0)
			p:SetAngles(Angle(math.random(0, 360), math.random(0, 360), math.random(0, 360)))
			p:SetAngleVelocity(Angle(math.random(5, 50), math.random(5, 50), math.random(5, 50)))
			p:SetVelocity(Vector(math.random(-velMax, velMax), math.random(-velMax, velMax), math.random(-velMax, velMax)))
			p:SetColor(255, 255, 255)
			p:SetDieTime(math.random(4, 7))
			p:SetGravity(gravity)
			p:SetAirResistance(125)
		end
		emitter:Finish()
	end)
end

RegisterTOTRole(ROLE)
