-- RMH TTT - Veteran (innocent team), Town of Salem style.
-- Has a limited number of alerts (weapon_rmh_i_alert primary fire, or bind a key to "rmh_veteran_alert").
-- While on alert the Veteran takes no damage at all, and whoever damages them gets the damage reflected back
-- (or dies, configurable). The alert is silent for everyone but the Veteran.

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2
local WEAPON = "weapon_rmh_i_alert"

local ROLE = {}

ROLE.name = "Veteran"
ROLE.id = 14
ROLE.color = Color(140, 100, 60)
ROLE.icon = "rmh_i_veteran"
ROLE.is_innocent_team = true
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Veteran role"},
	min_players = {default = 6, description = "Minimum players needed for a Veteran to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Veteran"},
	max = {default = 1, description = "Maximum number of Veterans"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	alerts = {default = 2, description = "Number of alerts per round"},
	alert_time = {default = 8, description = "Seconds an alert lasts"},
	reflect = {default = 1, description = "Damage dealt to an alert Veteran: 0=just blocked, 1=reflected back to the attacker, 2=the attacker dies"},
	reflect_mult = {default = 1, description = "Multiplier for reflected damage when reflect=1"},
}

B2.MirrorConVars(ROLE)

local NL = "veteran"

B2.Veteran = B2.Veteran or {}
local V = B2.Veteran
V.Weapon = WEAPON

if SERVER then
	local used = {}
	local alert_until = {}

	function V.AlertsLeft(ply)
		if not IsValid(ply) or ply:GetRole() ~= ROLE.id then return 0 end
		return math.max(0, B2.Int(NL, "alerts", 2) - (used[ply] or 0))
	end

	function V.OnAlert(ply)
		local t = alert_until[ply]
		return t ~= nil and CurTime() < t
	end

	local function Sync(ply)
		B2.SetPrivate(ply, "vet_left", V.AlertsLeft(ply))
		B2.SetPrivate(ply, "vet_until", alert_until[ply] or 0)
	end
	V.Sync = Sync

	function V.TryAlert(ply)
		if not (B2.IsAliveTerror(ply) and ply:GetRole() == ROLE.id and B2.RoundActive()) then return false end
		if V.OnAlert(ply) or V.AlertsLeft(ply) <= 0 then return false end
		used[ply] = (used[ply] or 0) + 1
		alert_until[ply] = CurTime() + math.max(1, B2.Num(NL, "alert_time", 8))
		Sync(ply)
		return true
	end

	concommand.Add("rmh_veteran_alert", function(ply)
		if IsValid(ply) then V.TryAlert(ply) end
	end, nil, "Veteran: go on alert (bind a key to this)")

	local function Reset()
		used = {}
		alert_until = {}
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
			alert_until[ply] = nil
			B2.SetPrivate(ply, "vet_until", 0)
		end
	end

	ROLE.TTTPrepareRound = Reset
	ROLE.TTTEndRound = Reset

	ROLE.PlayerDisconnected = function(ply)
		used[ply] = nil
		alert_until[ply] = nil
	end

	-- harmless attackers (they can't deal damage themselves) never trigger a reflection
	local function Harmless(ply)
		local r = ply:GetRole()
		return (ROLE_JESTER and r == ROLE_JESTER) or (ROLE_SWAPPER and r == ROLE_SWAPPER)
	end

	ROLE.EntityTakeDamage = function(target, dmg)
		if not (IsValid(target) and target:IsPlayer() and target:GetRole() == ROLE.id and target:Alive()) then return end
		if not V.OnAlert(target) then return end

		local att = dmg:GetAttacker()
		local amount = dmg:GetDamage()
		-- RMH: target.rmh_vet_reflecting is set while WE hurt someone, so two alert Veterans can't ping-pong
		if amount > 0 and IsValid(att) and att:IsPlayer() and att ~= target and att:Alive()
			and not target.rmh_vet_reflecting and not Harmless(att) then
			local mode = B2.Int(NL, "reflect", 1)
			if mode > 0 then
				local vet = target
				local mult = B2.Num(NL, "reflect_mult", 1)
				timer.Simple(0, function()
					if not (IsValid(att) and att:Alive() and IsValid(vet) and B2.RoundActive()) then return end
					local d = DamageInfo()
					d:SetAttacker(vet)
					local w = vet:GetWeapon(WEAPON)
					d:SetInflictor(IsValid(w) and w or vet)
					d:SetDamageType(DMG_GENERIC)
					d:SetDamage(mode == 2 and 10000 or amount * mult)
					d:SetDamagePosition(att:WorldSpaceCenter())
					att.rmh_vet_reflecting = true
					att:TakeDamageInfo(d)
					if IsValid(att) then att.rmh_vet_reflecting = nil end
				end)
			end
		end

		dmg:SetDamage(0)
		return true -- intentional: the alert Veteran is immune to everything
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_veteran = [[You are the VETERAN! You are on the innocent team.

You can go on ALERT a few times per round (left click with the
Alert tool, or bind a key: bind <key> rmh_veteran_alert).
While on alert you are immune to all damage and anyone who hurts you
gets the damage right back. Nobody else can tell you are on alert.]],
	})

	local last_until = 0

	local status = {{label = "Alert"}, {label = "Alerts left"}, {label = "MOUSE1 with Alert or key rmh_veteran_alert"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end

		local untilT = B2.GetPrivate("vet_until", 0)
		if untilT > last_until and untilT > CurTime() then
			surface.PlaySound("npc/attack_helicopter/aheli_charge_up.wav")
		end
		last_until = untilT

		local left = B2.GetPrivate("vet_left", B2.Int(NL, "alerts", 2))
		local remaining = untilT - CurTime()
		if remaining > 0 then
			status[1].value = string.format("ON  %.1fs", remaining)
			status[1].frac = remaining / math.max(1, B2.Num(NL, "alert_time", 8))
			status[1].col = RMHTTT.Theme.Warn
		else
			status[1].value = "off"
			status[1].frac = nil
			status[1].col = RMHTTT.Theme.Col("dim")
		end
		status[2].value = tostring(left)
		status[2].col = left > 0 and ROLE.color or RMHTTT.Theme.Bad
		B2.DrawStatus(ROLE, status)
	end

	-- subtle screen tint while on alert
	local tint = {
		["$pp_colour_addr"] = 0.04, ["$pp_colour_addg"] = 0.02, ["$pp_colour_addb"] = 0,
		["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1.05, ["$pp_colour_colour"] = 0.8,
		["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
	}

	ROLE.RenderScreenspaceEffects = function()
		local client = LocalPlayer()
		if not IsValid(client) or client:GetRole() ~= ROLE.id or not client:Alive() then return end
		if B2.GetPrivate("vet_until", 0) <= CurTime() then return end
		DrawColorModify(tint)
	end

	hook.Add("TTTPrepareRound", "RMH_B2_VeteranReset", function() last_until = 0 end)
end

RegisterTOTRole(ROLE)
