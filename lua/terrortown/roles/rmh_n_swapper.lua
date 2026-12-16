-- RMH TTT - Swapper (neutral), Custom Roles for TTT style.
-- Cannot deal any damage. Whoever kills the Swapper swaps roles with them: the Swapper comes back to life
-- at their body with the killer's role, weapons, equipment and credits, and the killer becomes the new
-- Swapper (and keeps living, or dies - configurable). Never blocks another team's win.

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2

local ROLE = {}

ROLE.name = "Swapper"
ROLE.id = 19
ROLE.color = Color(170, 110, 240)
ROLE.icon = "rmh_n_swapper"
ROLE.is_own_team = true
ROLE.counts_for_win_condition = false
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Swapper role"},
	min_players = {default = 7, description = "Minimum players needed for a Swapper to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Swapper"},
	max = {default = 1, description = "Maximum number of Swappers"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 4, description = "Selection chance when israndom=1 (higher = lower chance)"},
	killer_mode = {default = 0, description = "What happens to the killer: 0=becomes the Swapper and lives on, 1=becomes the Swapper and dies"},
	respawn_delay = {default = 3, description = "Seconds until the Swapper comes back with the killer's role"},
	respawn_health = {default = 100, description = "Health the Swapper comes back with"},
	killer_health = {default = 100, description = "Health the killer is set to after becoming the Swapper (killer_mode=0)"},
	announce = {default = 0, description = "0=only the two players involved are told, 1=everyone is told a swap happened (without roles)"},
}

B2.MirrorConVars(ROLE)

local NL = "swapper"

if SERVER then
	local pending = {} -- [swapper] = {role, weapons, credits, equipment}

	local function TimerName(ply) return "RMH_B2_SwapperRespawn_" .. ply:SteamID64() end

	local function IsSwapper(ply)
		return IsValid(ply) and ply:IsPlayer() and ply:GetRole() == ROLE.id
	end

	-- the Swapper can't hurt anyone: guns, melee, thrown props, explosives all do 0
	ROLE.EntityTakeDamage = function(target, dmg)
		if not (IsValid(target) and (target:IsPlayer() or target:IsNPC())) then return end
		local att = dmg:GetAttacker()
		if IsSwapper(att) and att ~= target then
			dmg:SetDamage(0)
			return true -- intentional
		end
		local infl = dmg:GetInflictor()
		if IsValid(infl) and not infl:IsPlayer() then
			local owner = infl:GetOwner()
			if not IsValid(owner) and infl.GetThrower then owner = infl:GetThrower() end
			if IsSwapper(owner) and owner ~= target then
				dmg:SetDamage(0)
				return true -- intentional
			end
		end
	end

	local function Restore(ply)
		if not IsValid(ply) then return end
		timer.Remove(TimerName(ply))
		pending[ply] = nil
		B2.ClearFakeDeath(ply)
	end

	local function Respawn(ply)
		local data = pending[ply]
		pending[ply] = nil
		if not IsValid(ply) or not data then return end
		if not B2.RoundActive() or ply:Alive() then
			B2.ClearFakeDeath(ply)
			if not ply:Alive() and ply:Team() == TEAM_TERROR then
				-- round over while faking death: make sure they end up a normal spectator
				ply.rmh_fake_death = nil -- RMH framework flag, would make its PlayerDeath wrapper skip vanilla
				GAMEMODE:PlayerDeath(ply, NULL, NULL)
			end
			return
		end

		local ok = B2.Revive(ply, B2.FindCorpse(ply), {
			role = data.role,
			health = B2.Int(NL, "respawn_health", 100),
			credits = data.credits,
		})
		if not ok then return end

		for _, cls in ipairs(data.weapons) do
			if not ply:HasWeapon(cls) then ply:Give(cls) end
		end
		for _, bit_id in ipairs(data.equipment) do
			if not ply:HasEquipmentItem(bit_id) then ply:GiveEquipmentItem(bit_id) end
		end
		if data.credits and data.credits > 0 then ply:SetCredits(data.credits) end
		B2.Notify(ply, B2.RoleColor(data.role), "You swapped places! You are now a " .. B2.RoleName(data.role) .. ".", true, 6)
	end

	-- the killer's role and kit are captured synchronously, then the killer becomes the Swapper
	ROLE.PlayerDeath = function(victim, inflictor, attacker)
		if not IsSwapper(victim) or not B2.RoundActive() then return end
		if not (IsValid(attacker) and attacker:IsPlayer()) or attacker == victim or not attacker:Alive() then return end
		if attacker:GetRole() == ROLE.id then return end

		local data = {role = attacker:GetRole(), weapons = {}, credits = attacker:GetCredits(), equipment = {}}
		for _, w in ipairs(attacker:GetWeapons()) do
			if IsValid(w) then data.weapons[#data.weapons + 1] = w:GetClass() end
		end
		local eq = attacker:GetEquipmentItems()
		-- every set bit, not just up to EQUIP_MAX: equipment addons allocate their own higher bits
		local bit_id = 1
		while bit_id <= eq and bit_id < 1073741824 do
			if bit.band(eq, bit_id) ~= 0 then data.equipment[#data.equipment + 1] = bit_id end
			bit_id = bit_id * 2
		end

		-- the victim keeps TEAM_TERROR while waiting, so the win check sees them as their NEW (killer's) role
		local must_block = B2.FakeDeath(victim)
		victim:SetRole(data.role)
		pending[victim] = data

		-- killer -> Swapper with a plain kit
		local old_role = attacker:GetRole()
		attacker:SetRole(ROLE.id)
		attacker:StripWeapons()
		attacker:ResetEquipment()
		attacker:SetCredits(0)
		hook.Call("TTTPlayerRoleChanged", nil, attacker, old_role, ROLE.id)
		hook.Call("TTTPlayerRoleChanged", nil, victim, ROLE.id, data.role)
		attacker:Give("weapon_zm_improvised")
		attacker:Give("weapon_zm_carry")
		attacker:Give("weapon_ttt_unarmed")
		SendFullStateUpdate()

		B2.Notify(attacker, ROLE.color, "You killed the Swapper - you are now the SWAPPER and can't deal damage!", true, 6)
		if B2.Int(NL, "announce", 0) == 1 then
			B2.Notify(nil, ROLE.color, "The Swapper has swapped roles with their killer!")
		end

		if B2.Int(NL, "killer_mode", 0) == 1 then
			timer.Simple(0, function()
				if IsValid(attacker) and attacker:Alive() then attacker:Kill() end
			end)
		else
			attacker:SetHealth(math.min(attacker:GetMaxHealth(), B2.Int(NL, "killer_health", 100)))
		end

		timer.Create(TimerName(victim), math.max(0.5, B2.Num(NL, "respawn_delay", 3)), 1, function()
			Respawn(victim)
		end)

		-- without the RMH framework's PlayerDeath wrapper we have to skip vanilla PlayerDeath (TEAM_SPEC) ourselves
		if must_block then return true end
	end

	-- while waiting: no spectator cycling, camera stays on the body
	ROLE.KeyPress = function(ply, key)
		if not (IsValid(ply) and pending[ply] and not ply:Alive()) then return end
		local rag = B2.FindCorpse(ply)
		if IsValid(rag) then
			ply:Spectate(OBS_MODE_CHASE)
			ply:SpectateEntity(rag)
		end
	end

	local function ResetAll()
		for ply in pairs(pending) do Restore(ply) end
		pending = {}
	end

	ROLE.TTTPrepareRound = ResetAll
	ROLE.TTTEndRound = function()
		-- turn anyone still fake-dead into a proper spectator
		for ply in pairs(pending) do
			if IsValid(ply) then
				timer.Remove(TimerName(ply))
				B2.ClearFakeDeath(ply)
				if not ply:Alive() and ply:Team() == TEAM_TERROR then
					ply.rmh_fake_death = nil
					GAMEMODE:PlayerDeath(ply, NULL, NULL)
				end
			end
		end
		pending = {}
	end

	ROLE.PlayerDisconnected = function(ply)
		if pending[ply] then
			timer.Remove(TimerName(ply))
			pending[ply] = nil
		end
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_swapper = [[You are the SWAPPER! You are neutral.

You can't deal any damage. Get yourself killed:
whoever kills you takes over as the Swapper,
and you come back with THEIR role, weapons and credits.]],
	})

	local status = {{label = "Your damage", value = "none"}, {label = "Your killer swaps roles with you"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		status[1].col = RMHTTT.Theme.Bad
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
