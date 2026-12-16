-- RMH TTT - Executioner (neutral, own win), Town of Salem style.
-- Gets a random innocent-team target at round start (shown only to the Executioner). If someone ELSE kills
-- the target, the Executioner wins (round ends with an Executioner win, or wins alongside the round winner -
-- configurable). If the target dies any other way (suicide, world, killed by the Executioner, disconnect),
-- the Executioner becomes a Jester (when the Jester role is enabled) or a plain Innocent.
-- Never blocks another team's win (counts_for_win_condition = false).

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2

local ROLE = {}

ROLE.name = "Executioner"
ROLE.id = 18
ROLE.color = Color(90, 90, 90)
ROLE.icon = "rmh_n_executioner"
ROLE.is_own_team = true
ROLE.win_id = 20
ROLE.counts_for_win_condition = false
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Executioner role"},
	min_players = {default = 6, description = "Minimum players needed for an Executioner to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Executioner"},
	max = {default = 1, description = "Maximum number of Executioners"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	winmode = {default = 1, description = "1=round ends with an Executioner win when the target is killed by someone else, 2=the Executioner wins alongside the round winner (round goes on)"},
	fallback = {default = 1, description = "Target died some other way: 1=Executioner becomes a Jester (Innocent if the Jester is disabled), 2=becomes an Innocent"},
	must_survive = {default = 1, description = "1=the Executioner has to be alive when the target dies to win, 0=a dead Executioner can win too"},
	target_detectives = {default = 0, description = "0=detectives are only picked as target when nobody else is left, 1=detectives can always be picked"},
}

B2.MirrorConVars(ROLE)

local NL = "executioner"

if SERVER then
	local targets = {} -- [exe] = target
	local winners = {} -- winmode 2: [exe] = target nick

	local function SetTarget(exe, target)
		targets[exe] = target
		B2.SetPrivate(exe, "exe_target", target)
	end

	local function Convert(exe, why)
		if not IsValid(exe) or exe:GetRole() ~= ROLE.id then return end
		SetTarget(exe, nil)
		local new_role = ROLE_INNOCENT
		local jester_cv = GetConVar("ttt_jester_enabled")
		if B2.Int(NL, "fallback", 1) == 1 and ROLE_JESTER and jester_cv and jester_cv:GetBool() then
			new_role = ROLE_JESTER
		end
		B2.ChangeRole(exe, new_role)
		B2.Notify(exe, B2.RoleColor(new_role), (why or "Your target is gone.") .. " You are now a " .. B2.RoleName(new_role) .. "!", true, 6)
	end

	local function AssignTarget(exe)
		if not (IsValid(exe) and exe:GetRole() == ROLE.id and B2.RoundActive()) then return end
		if IsValid(targets[exe]) then return end
		local pool = B2.AliveInnocentTeam(exe)
		if B2.Int(NL, "target_detectives", 0) == 0 then
			local nodet = {}
			for _, p in ipairs(pool) do
				if p:GetRole() ~= ROLE_DETECTIVE then nodet[#nodet + 1] = p end
			end
			if #nodet > 0 then pool = nodet end
		end
		if #pool == 0 then
			Convert(exe, "There is nobody for you to get executed.")
			return
		end
		local target = pool[math.random(#pool)]
		SetTarget(exe, target)
		B2.Notify(exe, ROLE.color, "Your target is " .. target:Nick() .. ". Get someone else to kill them!", true, 6)
	end

	local function Win(exe, target)
		SetTarget(exe, nil)
		if B2.Int(NL, "winmode", 1) == 1 then
			B2.Notify(nil, ROLE.color, "The Executioner " .. exe:Nick() .. " got their target " .. target:Nick() .. " killed!", true, 5)
			if GetConVar("ttt_debug_preventwin"):GetInt() == 0 then
				-- short delay so the announcement is visible before the round report
				timer.Simple(2, function()
					if B2.RoundActive() then EndRound(ROLE.win_id) end
				end)
			end
		else
			winners[exe] = target:Nick()
			B2.Notify(exe, ROLE.color, target:Nick() .. " is dead. You win with whoever wins this round!", true, 6)
		end
	end

	ROLE.TTTBeginRound = function()
		winners = {}
		timer.Simple(1, function()
			for _, p in player.Iterator() do
				if p:GetRole() == ROLE.id then AssignTarget(p) end
			end
		end)
	end

	ROLE.TTTPlayerRoleAssigned = function(ply, role)
		if role == ROLE.id and B2.RoundActive() then
			targets[ply] = nil
			AssignTarget(ply)
		end
	end

	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		if not IsValid(ply) then return end
		if new_role == ROLE.id then
			if B2.RoundActive() then AssignTarget(ply) end
		elseif old_role == ROLE.id then
			if targets[ply] ~= nil then SetTarget(ply, nil) end
		end
	end

	-- DoPlayerDeath, not PlayerDeath: fake-death roles (Phoenix, Jester ...) return true from PlayerDeath and
	-- would hide the death from us
	ROLE.DoPlayerDeath = function(victim, attacker, dmginfo)
		if not B2.RoundActive() or not IsValid(victim) then return end
		for exe, target in pairs(targets) do
			if target == victim and IsValid(exe) and exe:GetRole() == ROLE.id then
				local by_other = IsValid(attacker) and attacker:IsPlayer() and attacker ~= victim and attacker ~= exe
				local alive_ok = exe:Alive() or B2.Int(NL, "must_survive", 1) == 0
				if by_other and alive_ok then
					Win(exe, victim)
				elseif by_other then
					SetTarget(exe, nil) -- dead Executioner, nothing to gain any more
				else
					local why = attacker == exe and "You killed your own target." or "Your target died by their own hand."
					timer.Simple(0, function() Convert(exe, why) end)
				end
			elseif exe == victim and target ~= nil and B2.Int(NL, "must_survive", 1) == 1 then
				SetTarget(exe, nil)
			end
		end
	end

	local function Reset()
		targets = {}
	end

	ROLE.TTTPrepareRound = function()
		Reset()
		winners = {}
	end

	ROLE.TTTEndRound = function()
		for exe, nick in pairs(winners) do
			if IsValid(exe) then
				B2.Notify(nil, ROLE.color, exe:Nick() .. " (Executioner) also won: their target " .. nick .. " was killed!")
			end
		end
		winners = {}
		Reset()
	end

	ROLE.PlayerDisconnected = function(ply)
		targets[ply] = nil
		winners[ply] = nil
		for exe, target in pairs(targets) do
			if target == ply then
				timer.Simple(0, function() Convert(exe, "Your target left the game.") end)
			end
		end
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_executioner = [[You are the EXECUTIONER! You are neutral.

You have a target (see the panel on the right).
Make sure SOMEONE ELSE kills them - convince people they are a traitor!

If your target dies any other way, or you kill them yourself,
you turn into a Jester.]],
		hilite_win_executioner = "THE EXECUTIONER WINS",
		win_executioner = "The Executioner got their target killed!",
	})

	local halo_list = {}
	local halo_col = Color(200, 60, 60)

	local function Target()
		local t = B2.GetPrivate("exe_target")
		if IsValid(t) and t:IsPlayer() then return t end
		return nil
	end

	ROLE.PreDrawHalos = function()
		local client = LocalPlayer()
		if not IsValid(client) or client:GetRole() ~= ROLE.id or not client:Alive() then return end
		local t = Target()
		if not t or not t:Alive() or t:IsDormant() then return end
		halo_list[1] = t
		halo.Add(halo_list, halo_col, 1, 1, 1, true, false)
	end

	local status = {{label = "Target"}, {label = "Make someone else kill them"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		local t = Target()
		if t then
			status[1].value = t:Nick()
			status[1].col = t:Alive() and halo_col or RMHTTT.Theme.Col("dim")
		else
			status[1].value = "none"
			status[1].col = RMHTTT.Theme.Col("dim")
		end
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
