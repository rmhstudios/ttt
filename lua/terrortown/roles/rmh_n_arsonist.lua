-- RMH TTT - Arsonist (own team), Town of Salem style.
-- Fuel Can (weapon_rmh_n_fuelcan): hold MOUSE1 on a player at close range to silently douse them (they
-- are not told), MOUSE2 ignites every doused player at once. Wins as the last team standing.

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2
local WEAPON = "weapon_rmh_n_fuelcan"

local ROLE = {}

ROLE.name = "Arsonist"
ROLE.id = 21
ROLE.color = Color(180, 70, 0)
ROLE.icon = "rmh_n_arsonist"
ROLE.is_own_team = true
ROLE.win_id = 21
ROLE.scoring = {
	kill_points = 3,
	teamkill_points = -16,
}
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Arsonist role"},
	min_players = {default = 8, description = "Minimum players needed for an Arsonist to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Arsonist"},
	max = {default = 1, description = "Maximum number of Arsonists"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 4, description = "Selection chance when israndom=1 (higher = lower chance)"},
	douse_time = {default = 2, description = "Seconds the Arsonist must hold MOUSE1 on a player to douse them"},
	douse_range = {default = 100, description = "Dousing range in units"},
	ignite_damage = {default = 15, description = "Damage dealt to every doused player the moment they are ignited"},
	burn_dps = {default = 10, description = "Burn damage per second while ignited"},
	fire_duration = {default = 8, description = "Seconds doused players burn after ignition (water puts it out)"},
	fire_immune = {default = 1, description = "1=the Arsonist takes no fire damage"},
}

B2.MirrorConVars(ROLE)

local NL = "arsonist"

B2.Arsonist = B2.Arsonist or {}
local A = B2.Arsonist
A.Weapon = WEAPON

if SERVER then
	local doused = {} -- [arsonist] = {[target] = true}
	local burning = {} -- [target] = {attacker, untilT}

	local function TimerName(ply) return "RMH_B2_ArsBurn_" .. ply:SteamID64() end

	local function Sync(ars)
		local list = {}
		for t in pairs(doused[ars] or {}) do
			if IsValid(t) and t:Alive() then list[#list + 1] = t end
		end
		B2.SetPrivate(ars, "ars_doused", list)
		return #list
	end

	function A.IsDoused(ars, target)
		return doused[ars] ~= nil and doused[ars][target] == true
	end

	function A.Douse(ars, target)
		if not (B2.IsAliveTerror(ars) and B2.IsAliveTerror(target)) or ars == target then return false end
		doused[ars] = doused[ars] or {}
		if doused[ars][target] then return false end
		doused[ars][target] = true
		local n = Sync(ars)
		B2.Notify(ars, ROLE.color, "Doused " .. target:Nick() .. " (" .. n .. " doused).")
		return true
	end

	local function StopBurn(ply)
		if not IsValid(ply) then return end
		timer.Remove(TimerName(ply))
		burning[ply] = nil
	end

	local function BurnTick(ply)
		local b = burning[ply]
		if not b or not B2.IsAliveTerror(ply) or not ply:IsOnFire() or CurTime() > b.untilT or not B2.RoundActive() then
			StopBurn(ply)
			return
		end
		local d = DamageInfo()
		d:SetDamage(B2.Num(NL, "burn_dps", 10) * 0.5)
		d:SetDamageType(DMG_BURN)
		local att = IsValid(b.attacker) and b.attacker or game.GetWorld()
		d:SetAttacker(att)
		local w = IsValid(b.attacker) and b.attacker:GetWeapon(WEAPON)
		d:SetInflictor(IsValid(w) and w or att)
		d:SetDamagePosition(ply:WorldSpaceCenter())
		ply:TakeDamageInfo(d)
	end

	function A.Ignite(ars)
		if not (B2.IsAliveTerror(ars) and ars:GetRole() == ROLE.id and B2.RoundActive()) then return 0 end
		local set = doused[ars]
		local dur = math.max(1, B2.Num(NL, "fire_duration", 8))
		local n = 0
		for t in pairs(set or {}) do
			if B2.IsAliveTerror(t) then
				n = n + 1
				burning[t] = {attacker = ars, untilT = CurTime() + dur}
				t:Ignite(dur, 0)
				t:EmitSound("ambient/fire/ignite.wav", 75, 100, 0.8)
				local d = DamageInfo()
				d:SetDamage(B2.Num(NL, "ignite_damage", 15))
				d:SetDamageType(DMG_BURN)
				d:SetAttacker(ars)
				local w = ars:GetWeapon(WEAPON)
				d:SetInflictor(IsValid(w) and w or ars)
				t:TakeDamageInfo(d)
				local target = t
				timer.Create(TimerName(t), 0.5, 0, function() BurnTick(target) end)
			end
		end
		doused[ars] = {}
		Sync(ars)
		if n == 0 then
			B2.Notify(ars, ROLE.color, "Nobody is doused yet.")
		else
			B2.Notify(ars, ROLE.color, "You set " .. n .. " player" .. (n == 1 and "" or "s") .. " on fire!", true, 3)
		end
		return n
	end

	ROLE.EntityTakeDamage = function(target, dmg)
		if not (IsValid(target) and target:IsPlayer()) then return end
		if not dmg:IsDamageType(DMG_BURN) then return end
		-- the Arsonist is fireproof
		if target:GetRole() == ROLE.id and B2.Bool(NL, "fire_immune", true) then
			dmg:SetDamage(0)
			return true -- intentional
		end
		-- engine flame damage on our burning victims is replaced by the attributed BurnTick damage
		if burning[target] then
			local infl = dmg:GetInflictor()
			if IsValid(infl) and infl:GetClass() == "entityflame" then
				dmg:SetDamage(0)
				return true -- intentional
			end
		end
	end

	local function Equip(ply)
		if not B2.IsAliveTerror(ply) or ply:GetRole() ~= ROLE.id then return end
		if not ply:HasWeapon(WEAPON) then ply:Give(WEAPON) end
		Sync(ply)
	end

	ROLE.PlayerLoadout = function(ply)
		if not B2.RoundActive() then return end
		Equip(ply)
	end

	ROLE.TTTPlayerRoleAssigned = function(ply, role)
		if role == ROLE.id and B2.RoundActive() then Equip(ply) end
	end

	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		if not IsValid(ply) then return end
		if new_role == ROLE.id then
			if B2.RoundActive() then Equip(ply) end
		elseif old_role == ROLE.id then
			ply:StripWeapon(WEAPON)
			doused[ply] = nil
			B2.SetPrivate(ply, "ars_doused", nil)
		end
	end

	local function Reset()
		for ply in pairs(burning) do
			if IsValid(ply) then timer.Remove(TimerName(ply)) end
		end
		burning = {}
		doused = {}
	end

	ROLE.TTTPrepareRound = Reset
	ROLE.TTTEndRound = Reset

	ROLE.PlayerDisconnected = function(ply)
		StopBurn(ply)
		doused[ply] = nil
		for _, set in pairs(doused) do set[ply] = nil end
	end

	-- a doused player who dies stays off the list
	ROLE.PostPlayerDeath = function(ply)
		StopBurn(ply)
		for ars, set in pairs(doused) do
			if set[ply] then
				set[ply] = nil
				if IsValid(ars) then Sync(ars) end
			end
		end
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_arsonist = [[You are the ARSONIST! You are on your own team.

Hold LEFT MOUSE with your Fuel Can on a player close by to douse them.
They won't notice a thing. RIGHT MOUSE ignites everyone you doused at once.
You are fireproof. Be the last one standing to win!]],
		hilite_win_arsonist = "THE ARSONIST WINS",
		win_arsonist = "The Arsonist burned everyone down!",
	})

	local doused_col = Color(255, 140, 20)

	ROLE.PreDrawHalos = function()
		local client = LocalPlayer()
		if not IsValid(client) or client:GetRole() ~= ROLE.id or not client:Alive() then return end
		local list = B2.GetPrivate("ars_doused")
		if list and #list > 0 then halo.Add(list, doused_col, 1, 1, 1, true, false) end
	end

	local status = {{label = "Doused"}, {label = "MOUSE1 douse, MOUSE2 ignite"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		local list = B2.GetPrivate("ars_doused")
		local n = list and #list or 0
		status[1].value = tostring(n)
		status[1].col = n > 0 and doused_col or RMHTTT.Theme.Col("dim")
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
