-- RMH TTT - Randomat event: Sheriff Roulette. Every living player gets the Sheriff's revolver
-- (weapon_rmh_i_revolver): one bullet that kills whoever it hits.
--
--   * Innocent team: the Sheriff's rules. Kill a traitor or an independent killer and the bullet comes back;
--     kill an innocent and you die too (ttt_sheriff_reward, ttt_sheriff_misfire and ttt_sheriff_neutral_misfire apply, so the event
--     follows however the server set up the Sheriff).
--   * Traitor team, killers and neutrals: one free kill, no refills and no penalty.
--
-- Real Sheriffs keep their own revolver and rules. One revolver per player per event: a player who respawns
-- (Phoenix, revives) doesn't get a second one.

local EVENT = {}

local WEAPON = "weapon_rmh_i_revolver"

local titles = {
	"Sheriff Roulette",
	"Everybody's a Sheriff",
	"Six Shooters, One Bullet",
	"Justice for All?",
}

EVENT.Title = titles[1]
EVENT.Description = "Everyone gets a one-shot Sheriff's revolver"
EVENT.ExtDescription = "Every living player gets a revolver with one lethal bullet. Innocents: shoot a traitor "
	.. "or killer and you get the bullet back, shoot an innocent and you die. Traitors and killers: one free kill."
EVENT.id = "sheriffroulette"
EVENT.Categories = {"item", "largeimpact"}

local given = {}

function EVENT:BeforeEventTrigger()
	self.Title = titles[math.random(#titles)]
end

local function Give(ply)
	if not (IsValid(ply) and ply:Alive()) or (ply.IsSpec and ply:IsSpec()) then return end
	if given[ply] then return end
	given[ply] = true
	if ply:HasWeapon(WEAPON) then return end
	ply:Give(WEAPON)
end

function EVENT:Begin()
	given = {}
	local B2 = RMHTTT and RMHTTT.B2

	for _, ply in ipairs(self:GetAlivePlayers()) do
		Give(ply)
		if B2 and B2.Notify then
			local innocent = B2.IsInnocentTeamRole(ply:GetRole())
			B2.Notify(ply, Color(210, 165, 40), innocent
				and "Your revolver: shoot evil and the bullet comes back, shoot an innocent and you die."
				or "Your revolver: one free kill. No refills.", false, 6)
		end
	end

	self:AddHook("PlayerSpawn", function(ply)
		timer.Simple(0.5, function()
			if GetRoundState and GetRoundState() ~= ROUND_ACTIVE then return end
			Give(ply)
		end)
	end)

	-- the Sheriff role only judges its own kills; this judges everyone else's revolver kills the same way
	self:AddHook("DoPlayerDeath", function(victim, attacker, dmginfo)
		if not B2 then return end
		if not (IsValid(attacker) and attacker:IsPlayer() and IsValid(victim) and victim:IsPlayer()) then return end
		if attacker == victim or (ROLE_SHERIFF and attacker:GetRole() == ROLE_SHERIFF) then return end
		local wep = util.WeaponFromDamage(dmginfo)
		if not (IsValid(wep) and wep:GetClass() == WEAPON) then return end

		local arole = attacker:GetRole()
		if not B2.IsInnocentTeamRole(arole) or B2.IsTraitorTeam(attacker) then return end

		local vrole = victim:GetRole()
		local evil = B2.IsTraitorTeamRole(vrole) or B2.IsKillerRole(vrole) or B2.IsTraitorTeam(victim)
		local innocent = B2.IsInnocentTeamRole(vrole) and not evil
		if not evil and not innocent and B2.Int("sheriff", "neutral_misfire", 0) == 1 then innocent = true end

		if evil then
			if B2.Int("sheriff", "reward", 1) >= 1 then
				-- the bullet is taken right after FireBullets returns, so +1 here leaves one more shot
				wep:SetClip1(wep:Clip1() + 1)
				B2.Notify(attacker, Color(210, 165, 40), "Justice served! " .. victim:Nick() .. " was a "
					.. B2.RoleName(vrole) .. ". You got your bullet back.", true, 4)
			end
		elseif innocent then
			local mode = B2.Int("sheriff", "misfire", 1)
			B2.Notify(attacker, B2.RoleColor(ROLE_TRAITOR), "You shot an innocent (" .. B2.RoleName(vrole) .. ")!", true, 4)
			timer.Simple(0, function()
				if not IsValid(attacker) then return end
				attacker:StripWeapon(WEAPON)
				if mode == 1 and attacker:Alive() and B2.RoundActive() then attacker:Kill() end
			end)
		end
	end)
end

function EVENT:End()
	given = {}
end

function EVENT:Condition()
	return util.WeaponForClass(WEAPON) ~= nil and RMHTTT ~= nil and RMHTTT.B2 ~= nil,
		"The weapon '" .. WEAPON .. "' does not exist on this server"
end

Randomat:register(EVENT)
