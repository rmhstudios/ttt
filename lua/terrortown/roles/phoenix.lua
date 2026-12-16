-- Phoenix Role

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Phoenix"
ROLE.id = 5 -- Role ID (must be > 2, since 0=Innocent, 1=Traitor, 2=Detective)
ROLE.color = Color(135, 206, 250)
ROLE.icon = "pho"
ROLE.is_innocent_team = true
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Phoenix role"},
	min_players = {default = 5, description = "Minimum players needed for a Phoenix to spawn"},
	pct = {default = 0.13, description = "Percentage of players that should be Phoenix"},
	max = {default = 1, description = "Maximum number of Phoenixes"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 4, description = "Selection chance when israndom=1 (higher = lower chance)"},
	blind = {default = 0, description = "0=off, 1=white screen flash on respawn, 2=black screen while waiting to respawn"},
	respawn_time = {default = 15, description = "Time in seconds before Phoenix respawns after death"},
	respawn_health = {default = 100, description = "Amount of health Phoenix has upon respawning"}
}

-- player meta accessors - shared (not SERVER/CLIENT guarded) since both realms need the same fields
local plymeta = FindMetaTable("Player")

function plymeta:SetPhoenixDeath(value) self:SetNWBool("PhoenixDeath", value) end
function plymeta:GetPhoenixDeath() return self:GetNWBool("PhoenixDeath", false) end
function plymeta:SetPhoenixCorpse(ent) self.phoenix_corpse = ent end
function plymeta:GetPhoenixCorpse() return self.phoenix_corpse end
function plymeta:SetPhoenixRespawning(value) self:SetNWBool("PhoenixRespawning", value) end
function plymeta:GetPhoenixRespawning() return self:GetNWBool("PhoenixRespawning", false) end

if SERVER then
	util.AddNetworkString("PhoenixRespawnMessage")

	-- finds an unobstructed spot in a ring around the corpse to respawn at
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

	ROLE.TTTBeginRound = function()
		for _, ply in ipairs(player.GetAll()) do
			ply:SetPhoenixDeath(false)
			ply:SetPhoenixRespawning(false)
			ply:SetPhoenixCorpse(nil)
			ply:SetNWBool("PhoenixBlinded", false)
			-- RMH: only living terrorists left in a spectate camera; this used to UnSpectate real spectators too
			if ply:GetObserverMode() ~= OBS_MODE_NONE and ply:Alive() and ply:IsTerror() then
				ply:UnSpectate()
			end
		end
	end

	-- lets the first death play out normally, then respawns them next to their own corpse
	ROLE.DoPlayerDeath = function(victim, attacker, dmginfo)
		if not IsValid(victim) then return end
		if victim:GetRole() ~= ROLE.id then return end
		if victim:GetPhoenixDeath() then return end -- already used their one respawn
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: matches PlayerDeath above

		victim:SetPhoenixRespawning(true)

		local round_id = RMHTTT.Roles.RoundID()
		timer.Simple(0.1, function()
			if not IsValid(victim) then return end
			if RMHTTT.Roles.RoundID() ~= round_id then return end -- RMH

			local corpse_ent = nil
			local victim_sid64 = victim:SteamID64()
			for _, ent in ipairs(ents.FindByClass("prop_ragdoll")) do
				if IsValid(ent) and ent.player_ragdoll and ent.sid64 == victim_sid64 then
					corpse_ent = ent
					victim:SetPhoenixCorpse(corpse_ent)
					break
				end
			end

			-- lock their spectate camera to their own corpse while they wait
			if IsValid(corpse_ent) then
				victim:SpectateEntity(corpse_ent)
				victim:Spectate(OBS_MODE_CHASE)
			end

			local respawn_time = GetConVar("ttt_phoenix_respawn_time"):GetInt()

			net.Start("PhoenixRespawnMessage")
			net.WriteInt(respawn_time, 16)
			net.Send(victim)

			if GetConVar("ttt_phoenix_blind"):GetInt() == 2 then
				victim:SetNWBool("PhoenixBlinded", true)
			end

			timer.Create("PhoenixRespawn_" .. victim_sid64, respawn_time, 1, function()
				if not IsValid(victim) then return end

				-- got reassigned to a different role before the timer fired (new round) - cancel
				if victim:GetRole() ~= ROLE.id then
					victim:SetPhoenixCorpse(nil)
					victim:SetPhoenixDeath(false)
					victim:SetPhoenixRespawning(false)
					return
				end
				if GetRoundState() ~= ROUND_ACTIVE or RMHTTT.Roles.RoundID() ~= round_id then return end
				if victim:Alive() and victim:Team() == TEAM_TERROR then -- RMH: already brought back by something else
					victim:SetPhoenixRespawning(false)
					return
				end

				local corpse = victim:GetPhoenixCorpse()
				local corpse_pos = IsValid(corpse) and corpse:GetPos() or nil

				victim:SpawnForRound(false)
				victim:SetRole(ROLE.id)

				victim:Give("weapon_zm_carry") -- Magneto stick
				victim:Give("weapon_ttt_unarmed") -- Holster
				victim:Give("weapon_zm_improvised") -- Crowbar
				victim:SetHealth(GetConVar("ttt_phoenix_respawn_health"):GetInt())

				if corpse_pos and IsValid(corpse) then
					local safe_pos = FindRespawnLocation(corpse)
					if safe_pos then
						victim:SetPos(safe_pos)
					else
						-- ring-trace failed, fall back to a real spawnpoint instead of the corpse spot
						victim:Spawn()
						victim:SetRole(ROLE.id)
					end
					corpse:Remove()
					victim:SetPhoenixCorpse(nil)
				else
					victim:Spawn()
					victim:SetRole(ROLE.id)
				end

				victim:SetPhoenixDeath(true)
				victim:SetPhoenixRespawning(false)
				victim:SetNWBool("PhoenixBlinded", false)

				if GetConVar("ttt_phoenix_blind"):GetInt() == 1 then
					victim:ScreenFade(SCREENFADE.IN, Color(255, 255, 255, 255), 3, 0)
				end
			end)
		end)
	end

	-- vanilla's PlayerDeath minus SetTeam(TEAM_SPEC)
	-- RMH: RMHTTT.Roles.FakeDeath flags the victim and the wrapped GM:PlayerDeath skips vanilla; this hook
	-- used to return true, which also skipped every other addon's PlayerDeath hook for the Phoenix
	ROLE.PlayerDeath = function(victim, inflictor, attacker)
		if not IsValid(victim) then return end
		if victim:GetRole() ~= ROLE.id then return end
		if victim:GetPhoenixDeath() then return end -- already used their one respawn, let vanilla handle this death normally
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: no respawn outside a round, die normally

		RMHTTT.Roles.FakeDeath(victim, OBS_MODE_IN_EYE)
	end

	-- RMH: per-player respawn timers outlived the round (a Phoenix again next round could be respawned
	-- while alive by last round's timer) and the player who owned them
	local function CancelRespawn(ply)
		if not IsValid(ply) then return end
		timer.Remove("PhoenixRespawn_" .. ply:SteamID64())
		ply:SetPhoenixRespawning(false)
		ply:SetNWBool("PhoenixBlinded", false)
	end

	ROLE.TTTPrepareRound = function()
		for _, ply in player.Iterator() do
			CancelRespawn(ply)
			ply:SetPhoenixDeath(false)
			ply:SetPhoenixCorpse(nil)
		end
	end

	ROLE.TTTEndRound = function()
		for _, ply in player.Iterator() do CancelRespawn(ply) end
	end

	ROLE.PlayerDisconnected = function(ply)
		if IsValid(ply) then timer.Remove("PhoenixRespawn_" .. ply:SteamID64()) end
	end

	-- RMH: role taken away while waiting (Hypnotist revive, Jester swap, force command): stop waiting
	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		if old_role == ROLE.id and new_role ~= ROLE.id then CancelRespawn(ply) end
	end

	-- flashlight toggle is also the spectate-mode-cycle key, block it while waiting to respawn
	ROLE.PlayerSwitchFlashlight = function(ply, enabled)
		if IsValid(ply) and ply:GetRole() == ROLE.id and not ply:GetPhoenixDeath() and not ply:Alive() then
			return false
		end
	end

	-- blocks input while waiting to respawn and re-locks the camera to the corpse
	ROLE.KeyPress = function(ply, key)
		if not IsValid(ply) or ply:GetRole() ~= ROLE.id then return end
		if ply:GetPhoenixDeath() or ply:Alive() then return end

		local blocked_keys = {IN_ATTACK, IN_ATTACK2, IN_JUMP, IN_DUCK, IN_FORWARD, IN_BACK, IN_MOVELEFT, IN_MOVERIGHT, IN_SPEED}
		local is_blocked = false
		for _, bkey in ipairs(blocked_keys) do
			if bit.band(key, bkey) ~= 0 then
				is_blocked = true
				break
			end
		end

		if is_blocked then
			local corpse = ply:GetPhoenixCorpse()
			if IsValid(corpse) then
				ply:SpectateEntity(corpse)
				ply:Spectate(OBS_MODE_CHASE)
			end
			return true
		end
	end
end

if CLIENT then
	net.Receive("PhoenixRespawnMessage", function()
		local respawn_time = net.ReadInt(16)
		local end_time = CurTime() + respawn_time

		hook.Add("HUDPaint", "PhoenixRespawnText", function()
			if CurTime() >= end_time then
				hook.Remove("HUDPaint", "PhoenixRespawnText")
				return
			end

			TOT_DrawRoleFX("phoenix_respawn", {time_left = end_time - CurTime()})
		end)
	end)

	ROLE.HUDPaint = function()
		if LocalPlayer():GetNWBool("PhoenixBlinded") then
			surface.SetDrawColor(0, 0, 0, 255) -- RMH: no per-frame Color allocation
			surface.DrawRect(0, 0, ScrW(), ScrH())
		end
	end
end

RegisterTOTRole(ROLE)
