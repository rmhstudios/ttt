-- Serial Killer Role

if engine.ActiveGamemode() ~= "terrortown" then return end

local REF_W, REF_H = 2560, 1440

local ROLE = {}

ROLE.name = "Serial Killer"
ROLE.id = 6 -- Role ID (must be > 2, since 0=Innocent, 1=Traitor, 2=Detective)
ROLE.color = Color(128, 0, 128)
ROLE.icon = "sk"
ROLE.is_own_team = true -- independent team, wins alone when last team standing
ROLE.win_id = 10
ROLE.scoring = {
	kill_points = 1,
	teamkill_points = -16,
	award_prefix = "aw_nksk"
}
ROLE.has_shop = true
ROLE.shop_armor = true
ROLE.shop_radar = true

ROLE.equipment = {
	"weapon_ttt_binoculars",
	"weapon_ttt_defuser",
	"weapon_ttt_health_station",
	"weapon_ttt_cse"
}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Serial Killer role"},
	min_players = {default = 8, description = "Minimum players needed for a Serial Killer to spawn"},
	pct = {default = 0.13, description = "Percentage of players that should be Serial Killer"},
	max = {default = 1, description = "Maximum number of Serial Killers"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 4, description = "Selection chance when israndom=1 (higher = lower chance)"},
	smoke_timer = {default = 60, description = "Seconds the Serial Killer can stay hidden before smoke gives away their position"},
	credits_starting = {default = 6, description = "Starting credits for Serial Killer"},
	Speed = {default = 1.4, description = "Speed multiplier for Serial Killer while their knife is out"}
}

-- CLIENT-SIDE LOGIC
if CLIENT then
	-- bounded 0/1 slot in the name forces a real new font object per resolution, see feedback_gmod_font_creation
	local font_name = nil
	local fonts_built_for_h = nil
	local font_slot = 0

	local function BuildFonts()
		local sy = ScrH() / REF_H
		font_slot = 1 - font_slot
		font_name = "SK_TOT_Timer_" .. font_slot
		surface.CreateFont(font_name, {font = "Trebuchet MS", size = math.Round(40 * sy), weight = 800, antialias = true})
		fonts_built_for_h = ScrH()
	end

	-- jester list is sent by Infected.lua, which registers "TTTJesterTeam"
	_G.TOT_JESTER_TEAM = _G.TOT_JESTER_TEAM or {}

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

	local VISION_RANGE = 1500 -- max distance the Serial Killer can see halos through walls at

	ROLE.PreDrawHalos = function()
		local client = LocalPlayer()

		if not IsValid(client) then return end
		if client:GetRole() ~= ROLE.id then return end
		if GetRoundState() ~= ROUND_ACTIVE then return end

		local targets = {}
		local jesters = {}
		local clientPos = client:GetPos()

		for _, v in pairs(player.GetAll()) do
			if v:GetRole() ~= ROLE.id and v:Alive() then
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
			halo.Add(targets, Color(0, 255, 0), 0, 0, 2, true, true)
		end
		if #jesters > 0 then
			halo.Add(jesters, Color(255, 0, 255), 0, 0, 2, true, true)
		end
	end

	local smoke_material = Material("smokey.png")

	net.Receive("SKSmokeEffect", function()
		local ent = net.ReadEntity()
		if not IsValid(ent) then return end

		local pos = ent:GetPos() + Vector(0, 0, 50)
		local velFax = 50
		local gravMax = 5
		local gravity = Vector(math.random(-gravMax, gravMax), math.random(-gravMax, gravMax), math.random(-gravMax, 0))

		local emitter = ParticleEmitter(pos, true)
		if not emitter then return end

		for i = 1, 150 do
			local particle = emitter:Add(smoke_material, pos)
			if particle then
				particle:SetStartSize(math.random(6, 10))
				particle:SetEndSize(0)
				particle:SetAngles(Angle(math.random(0, 360), math.random(0, 360), math.random(0, 360)))
				particle:SetAngleVelocity(Angle(math.random(5, 50), math.random(5, 50), math.random(5, 50)))
				particle:SetVelocity(Vector(math.random(-velFax, velFax), math.random(-velFax, velFax), math.random(-velFax, velFax)))
				particle:SetColor(0, 0, 0)
				particle:SetDieTime(0.5)
				particle:SetGravity(gravity)
				particle:SetAirResistance(125)
			end
		end

		emitter:Finish()
	end)

	-- smoke countdown (top-left) while hidden, and a pulsing warning once the timer runs out
	ROLE.HUDPaint = function()
		local client = LocalPlayer()
		if not IsValid(client) or not client:Alive() or client:GetRole() ~= ROLE.id then return end

		local smoke_time = client:GetNWFloat("sk_smoke_timer", 0)
		if smoke_time <= 0 then return end

		local h = ScrH()
		if fonts_built_for_h ~= h then BuildFonts() end

		local time_left = math.max(0, smoke_time - CurTime())
		TOT_DrawRoleFX("sk_evil_timer", {time_left = time_left, font = font_name})

		if time_left <= 0 then
			local warning_duration = 5
			local time_since_expired = CurTime() - smoke_time

			if time_since_expired < warning_duration then
				TOT_DrawRoleFX("sk_evil_warning", {font = font_name})
			end
		end
	end
end

-- SERVER-SIDE LOGIC
if SERVER then
	util.AddNetworkString("SKSmokeEffect")

	local plymeta = FindMetaTable("Player")

	function plymeta:SetSKSmokeTimer(time) self:SetNWFloat("sk_smoke_timer", time) end
	function plymeta:GetSKSmokeTimer() return self:GetNWFloat("sk_smoke_timer", 0) end
	function plymeta:ResetSKSmokeTimer()
		self:SetSKSmokeTimer(CurTime() + GetConVar("ttt_serialkiller_smoke_timer"):GetInt())
	end

	ROLE.TTTPrepareRound = function()
		for _, ply in ipairs(player.GetAll()) do
			if IsValid(ply) then ply:SetSKSmokeTimer(0) end
		end
	end

	-- swap the default crowbar for the SK's knife and start the hidden-timer once the round goes live
	ROLE.TTTBeginRound = function()
		for _, ply in ipairs(player.GetAll()) do
			if IsValid(ply) and ply:GetRole() == ROLE.id then
				ply:StripWeapon("weapon_zm_improvised")
				ply:Give("weapon_sk_knife")
				ply:ResetSKSmokeTimer()
			end
		end
	end

	-- RMH: made Serial Killer mid-round (ttt_force_serialkiller, Jester winstate 3/4): same kit as round start
	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		if new_role ~= ROLE.id or GetRoundState() ~= ROUND_ACTIVE or not (IsValid(ply) and ply:Alive()) then return end
		if not ply:HasWeapon("weapon_sk_knife") then
			ply:StripWeapon("weapon_zm_improvised")
			ply:Give("weapon_sk_knife")
		end
		if ply:GetSKSmokeTimer() <= 0 then ply:ResetSKSmokeTimer() end
	end

	-- a kill resets the hidden-timer so the smoke doesn't give them away right after a fight
	ROLE.PlayerDeath = function(victim, inflictor, attacker)
		if IsValid(attacker) and attacker:IsPlayer() and attacker:GetRole() == ROLE.id then
			if IsValid(victim) and victim:IsPlayer() and victim ~= attacker then
				attacker:ResetSKSmokeTimer()
			end
		end
	end

	-- guns dealt BY the Serial Killer do half damage (push them toward the knife)
	ROLE.EntityTakeDamage = function(target, dmginfo)
		local attacker = dmginfo:GetAttacker()

		if IsValid(attacker) and attacker:IsPlayer() and attacker:GetRole() == ROLE.id and dmginfo:IsBulletDamage() then
			local weapon = attacker:GetActiveWeapon()
			if IsValid(weapon) and weapon:GetClass() ~= "weapon_sk_knife" then
				dmginfo:ScaleDamage(0.5)
			end
		end
	end

	-- Serial Killer takes half bullet damage, and deals reduced headshot damage with guns (not their knife/crowbar)
	ROLE.ScalePlayerDamage = function(target, hitgroup, dmginfo)
		if IsValid(target) and target:IsPlayer() and target:GetRole() == ROLE.id and dmginfo:IsBulletDamage() then
			dmginfo:ScaleDamage(0.5)
		end

		local attacker = dmginfo:GetAttacker()
		if IsValid(attacker) and attacker:IsPlayer() and attacker:GetRole() == ROLE.id
			and hitgroup == HITGROUP_HEAD and dmginfo:IsBulletDamage() then
			local weapon = attacker:GetActiveWeapon()
			if IsValid(weapon) and weapon:GetClass() ~= "weapon_sk_crowbar" then
				dmginfo:ScaleDamage(0.6)
			end
		end
	end

	-- smoke particles pulse from the Serial Killer every 0.1s once their hidden-timer has run out
	local next_smoke_time = {}
	hook.Add("PlayerDisconnected", "TOT_SK_SmokeCleanup", function(ply) next_smoke_time[ply] = nil end) -- RMH

	ROLE.Think = function()
		for _, ply in ipairs(player.GetAll()) do
			if IsValid(ply) and ply:Alive() and ply:GetRole() == ROLE.id then
				local smoke_time = ply:GetSKSmokeTimer()

				if smoke_time > 0 and CurTime() >= smoke_time then
					if not next_smoke_time[ply] or CurTime() >= next_smoke_time[ply] then
						net.Start("SKSmokeEffect")
							net.WriteEntity(ply)
						net.Broadcast()

						next_smoke_time[ply] = CurTime() + 0.1
					end
				else
					next_smoke_time[ply] = nil
				end
			else
				next_smoke_time[ply] = nil
			end
		end
	end
end

-- Speed boost while the knife is the active weapon
-- RMH: return nil (not 1) when it doesn't apply - hook.Call stops at the first non-nil value, so returning 1
-- for every other player disabled every other addon's TTTPlayerSpeedModifier hook (sprint, items, ...)
ROLE.TTTPlayerSpeedModifier = function(ply, slowed, mv)
	if not IsValid(ply) or ply:GetRole() ~= ROLE.id then return end

	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and wep:GetClass() == "weapon_sk_knife" then
		local cv = GetConVar("ttt_serialkiller_Speed")
		return cv and cv:GetFloat() or ROLE.convars.Speed.default
	end
end

RegisterTOTRole(ROLE)
