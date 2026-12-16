-- RMH TTT - Impostor (traitor team). Inspired by Among Us / TTT2's Impostor.
-- No shop. Gets a silent Impostor Knife (instant kill from behind / on wounded targets, with a cooldown) and a
-- Sabotage Tablet: place up to N vents (traitor-only teleporters, stand on one + USE to travel to the next,
-- crouch + USE for the previous one) and trigger a sabotage (lights out and/or comms jam) once per round.
-- Server authoritative: the weapons only call RMHTTT.Roles.Impostor.* on the server.

if engine.ActiveGamemode() ~= "terrortown" then return end

local ROLE = {}

ROLE.name = "Impostor"
ROLE.id = 9
ROLE.color = Color(235, 60, 45)
ROLE.icon = "rmh_t_impostor"
ROLE.icon_mat = "vgui/ttt/rmh/rmh_t_impostor.png"
ROLE.is_traitor_team = true
ROLE.has_shop = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Impostor role (traitor team)"},
	min_players = {default = 7, description = "Minimum players needed for an Impostor to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Impostor (taken from the traitors)"},
	max = {default = 1, description = "Maximum number of Impostors"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	knife_cooldown = {default = 30, description = "Seconds between instant knife kills"},
	knife_initial = {default = 10, description = "Instant-kill cooldown at the start of the round"},
	knife_backstab = {default = 1, description = "1 = a ready knife instantly kills from behind"},
	knife_lowhp = {default = 40, description = "A ready knife instantly kills targets at or below this health (0 = off)"},
	knife_always = {default = 0, description = "1 = a ready knife instantly kills from any angle (Among Us style)"},
	knife_damage = {default = 20, description = "Damage of a normal (non-instant) knife stab"},
	vents_max = {default = 3, description = "Vents each Impostor can have placed at once (oldest is replaced)"},
	vent_cooldown = {default = 5, description = "Seconds between vent trips per player"},
	vent_spacing = {default = 150, description = "Minimum distance between two vents"},
	sabotage_mode = {default = 3, description = "1=lights only, 2=comms only, 3=choose lights or comms (R), 4=both at once"},
	sabotage_uses = {default = 1, description = "Sabotages per Impostor per round"},
	sabotage_duration = {default = 20, description = "Seconds a sabotage lasts"},
	sabotage_cooldown = {default = 60, description = "Seconds between sabotages (counted from the end of the last one)"},
	sabotage_delay = {default = 30, description = "Seconds after the round starts before the first sabotage"},
	sabotage_lights_range = {default = 450, description = "View distance for non-traitors during a lights sabotage"},
}

-- Networked state (server -> clients):
--   GlobalFloat RMH_SabLights / RMH_SabComms   CurTime() at which the sabotage ends (0 = none)
--   NWFloat RMH_ImpKnifeCD (next instant kill), RMH_ImpSabNext (next sabotage); NWInt RMH_ImpSabUses,
--   RMH_ImpSabMode (1 lights, 2 comms, 3 both), RMH_ImpVents (own placed vents)

local MODE_LIGHTS, MODE_COMMS, MODE_BOTH = 1, 2, 3
local MODE_NAMES = {[1] = "Lights", [2] = "Comms", [3] = "Lights + Comms"}

local function LightsActive() return GetGlobalFloat("RMH_SabLights", 0) > CurTime() end
local function CommsActive() return GetGlobalFloat("RMH_SabComms", 0) > CurTime() end

if SERVER then
	local Roles = RMHTTT.Roles
	local Imp = {}
	Roles.Impostor = Imp

	local vents = {}      -- every placed vent this round, in placement order (the travel cycle)
	local next_vent = {}  -- [ply] = CurTime() of the next allowed trip
	local next_place = {} -- [ply] = anti-spam for placing
	local next_toast = {} -- [ply] = throttle for "comms jammed" toasts

	local function IsImp(ply) return IsValid(ply) and ply:GetRole() == ROLE.id end

	local function DefaultMode()
		local m = Roles.CVInt(ROLE.id, "sabotage_mode", 3)
		if m == 2 then return MODE_COMMS end
		if m == 4 then return MODE_BOTH end
		return MODE_LIGHTS
	end

	ROLE.loadout = function(ply)
		for _, cls in ipairs({"weapon_rmh_t_impknife", "weapon_rmh_t_imptablet"}) do
			if not ply:HasWeapon(cls) then
				if RMHTTT.GiveWithoutSwitch then RMHTTT.GiveWithoutSwitch(ply, cls) else ply:Give(cls) end
			end
		end
		local now = CurTime()
		ply:SetNWFloat("RMH_ImpKnifeCD", now + Roles.CVFloat(ROLE.id, "knife_initial", 10))
		ply:SetNWInt("RMH_ImpSabUses", Roles.CVInt(ROLE.id, "sabotage_uses", 1))
		ply:SetNWFloat("RMH_ImpSabNext", now + Roles.CVFloat(ROLE.id, "sabotage_delay", 30))
		ply:SetNWInt("RMH_ImpSabMode", DefaultMode())
		ply:SetNWInt("RMH_ImpVents", 0)
	end

	local function TraitorPlayers()
		local t = {}
		for _, p in player.Iterator() do
			if p:GetTraitor() then t[#t + 1] = p end
		end
		return t
	end

	---------------------------------------------------------------------------
	-- Vents
	---------------------------------------------------------------------------
	local function PruneVents()
		for i = #vents, 1, -1 do
			if not IsValid(vents[i]) then table.remove(vents, i) end
		end
		for i, v in ipairs(vents) do v:SetVentIndex(i) end
	end

	-- only traitor-team players ever receive the vent entities
	local function UpdateVentTransmit(only)
		for _, v in ipairs(vents) do
			if IsValid(v) then
				for _, p in player.Iterator() do
					if not only or p == only then v:SetPreventTransmit(p, not p:GetTraitor()) end
				end
			end
		end
	end
	Imp.UpdateVentTransmit = UpdateVentTransmit

	local function CountOwn(ply)
		local n, oldest = 0, nil
		for _, v in ipairs(vents) do
			if IsValid(v) and v:GetPlacer() == ply then
				n = n + 1
				oldest = oldest or v
			end
		end
		return n, oldest
	end

	function Imp.PlaceVent(ply)
		if not IsImp(ply) or not Roles.IsActive(ply) then return false end
		if (next_place[ply] or 0) > CurTime() then return false end
		next_place[ply] = CurTime() + 0.75

		local start = ply:GetShootPos()
		local tr = util.TraceLine({start = start, endpos = start + ply:GetAimVector() * 160, filter = ply, mask = MASK_PLAYERSOLID})
		if not tr.Hit or tr.HitSky or tr.HitNormal.z < 0.7 or (IsValid(tr.Entity) and not tr.Entity:IsWorld()) then
			Roles.Notify(ply, "Aim at solid, flat floor to place a vent.", "warn")
			return false
		end
		local pos = tr.HitPos
		local spot = Roles.FindFreeSpot(pos, ply)
		if not spot or spot:DistToSqr(pos) > 48 * 48 then
			Roles.Notify(ply, "Not enough room for a vent here.", "warn")
			return false
		end
		local spacing = Roles.CVFloat(ROLE.id, "vent_spacing", 150)
		PruneVents()
		for _, v in ipairs(vents) do
			if v:GetPos():DistToSqr(pos) < spacing * spacing then
				Roles.Notify(ply, "Too close to another vent.", "warn")
				return false
			end
		end

		local max = math.max(1, Roles.CVInt(ROLE.id, "vents_max", 3))
		local n, oldest = CountOwn(ply)
		if n >= max and IsValid(oldest) then
			oldest:Remove()
			PruneVents()
		end

		local ent = ents.Create("rmh_t_vent")
		if not IsValid(ent) then return false end
		local ang = tr.HitNormal:Angle()
		ang.p = ang.p + 90
		ang:RotateAroundAxis(tr.HitNormal, ply:EyeAngles().y)
		ent:SetPos(pos + tr.HitNormal * 0.6)
		ent:SetAngles(ang)
		ent:Spawn()
		ent:SetPlacer(ply)
		vents[#vents + 1] = ent
		PruneVents()
		UpdateVentTransmit()

		local own = CountOwn(ply)
		ply:SetNWInt("RMH_ImpVents", own)
		ply:EmitSound("physics/metal/metal_sheet_impact_soft2.wav", 50, 100, 0.5)
		if #vents < 2 then
			Roles.Notify(ply, "Vent placed. Place another one to travel between them.", ROLE.color)
		else
			Roles.Notify(ply, "Vent " .. ent:GetVentIndex() .. " placed (" .. own .. "/" .. max .. ").", ROLE.color)
		end
		return true
	end

	local function VentUnder(ply)
		local pp = ply:GetPos()
		for i, v in ipairs(vents) do
			if IsValid(v) then
				local d = pp - v:GetPos()
				if d.x * d.x + d.y * d.y < 42 * 42 and math.abs(d.z) < 40 then return i, v end
			end
		end
	end

	local function TryVent(ply)
		local idx, from = VentUnder(ply)
		if not idx then return end
		if #vents < 2 then
			Roles.Notify(ply, "This vent is not connected to another one yet.", "warn")
			return
		end
		local now = CurTime()
		if (next_vent[ply] or 0) > now then
			Roles.Notify(ply, string.format("Vents ready in %.0f s.", next_vent[ply] - now), "warn")
			return
		end

		local step = ply:KeyDown(IN_DUCK) and -1 or 1
		for k = 1, #vents - 1 do
			local j = ((idx - 1 + step * k) % #vents) + 1
			local dest = vents[j]
			local spot = IsValid(dest) and Roles.FindFreeSpot(dest:GetPos() + Vector(0, 0, 1), ply)
			if spot then
				next_vent[ply] = now + Roles.CVFloat(ROLE.id, "vent_cooldown", 5)
				Roles.CancelHold(ply, "vent")
				sound.Play("physics/metal/metal_box_impact_soft2.wav", from:GetPos(), 55, 90)
				ply:SetPos(spot)
				ply:SetLocalVelocity(vector_origin)
				ply:ScreenFade(SCREENFADE.IN, color_black, 0.5, 0.15)
				sound.Play("physics/metal/metal_box_impact_soft3.wav", spot, 55, 95)
				hook.Run("RMH_ImpostorVented", ply, from, dest)
				return
			end
		end
		Roles.Notify(ply, "Every other vent is blocked.", "warn")
	end

	hook.Add("KeyPress", "RMH_ImpostorVent", function(ply, key)
		if key ~= IN_USE or #vents == 0 or GetRoundState() ~= ROUND_ACTIVE then return end
		if not (ply:Alive() and ply:IsTerror() and ply:GetTraitor()) then return end
		TryVent(ply)
	end)

	hook.Add("RMH_RoleStateUpdated", "RMH_ImpostorVents", function() UpdateVentTransmit() end)
	hook.Add("TTTPlayerRoleChanged", "RMH_ImpostorVents", function(ply)
		timer.Simple(0, function() if IsValid(ply) then UpdateVentTransmit(ply) end end)
	end)
	hook.Add("PlayerInitialSpawn", "RMH_ImpostorVents", function(ply)
		timer.Simple(1, function() if IsValid(ply) then UpdateVentTransmit(ply) end end)
	end)

	---------------------------------------------------------------------------
	-- Sabotage
	---------------------------------------------------------------------------
	function Imp.CycleMode(ply)
		if not IsImp(ply) then return end
		if Roles.CVInt(ROLE.id, "sabotage_mode", 3) ~= 3 then return end
		local m = ply:GetNWInt("RMH_ImpSabMode", MODE_LIGHTS) == MODE_LIGHTS and MODE_COMMS or MODE_LIGHTS
		ply:SetNWInt("RMH_ImpSabMode", m)
		Roles.Notify(ply, "Sabotage: " .. MODE_NAMES[m], ROLE.color)
	end

	function Imp.TrySabotage(ply)
		if not IsImp(ply) or not Roles.IsActive(ply) then return false end
		local now = CurTime()
		if ply:GetNWInt("RMH_ImpSabUses", 0) <= 0 then
			Roles.Notify(ply, "No sabotages left this round.", "warn")
			return false
		end
		local nxt = ply:GetNWFloat("RMH_ImpSabNext", 0)
		if nxt > now then
			Roles.Notify(ply, string.format("Sabotage ready in %.0f s.", nxt - now), "warn")
			return false
		end
		if LightsActive() or CommsActive() then
			Roles.Notify(ply, "A sabotage is already running.", "warn")
			return false
		end

		local cfg = Roles.CVInt(ROLE.id, "sabotage_mode", 3)
		local mode = cfg == 1 and MODE_LIGHTS or cfg == 2 and MODE_COMMS or cfg == 4 and MODE_BOTH
			or (ply:GetNWInt("RMH_ImpSabMode", MODE_LIGHTS) == MODE_COMMS and MODE_COMMS or MODE_LIGHTS)
		local dur = math.max(1, Roles.CVFloat(ROLE.id, "sabotage_duration", 20))

		if mode == MODE_LIGHTS or mode == MODE_BOTH then SetGlobalFloat("RMH_SabLights", now + dur) end
		if mode == MODE_COMMS or mode == MODE_BOTH then SetGlobalFloat("RMH_SabComms", now + dur) end
		SetGlobalFloat("RMH_SabDuration", dur)

		ply:SetNWInt("RMH_ImpSabUses", ply:GetNWInt("RMH_ImpSabUses", 0) - 1)
		ply:SetNWFloat("RMH_ImpSabNext", now + dur + Roles.CVFloat(ROLE.id, "sabotage_cooldown", 60))

		Roles.Notify(TraitorPlayers(), ply:Nick() .. " sabotaged " .. MODE_NAMES[mode] .. " for " .. math.Round(dur) .. " s.", ROLE.color)
		hook.Run("RMH_ImpostorSabotage", ply, mode, dur)
		return true
	end

	local function Jammed(ply)
		return GetRoundState() == ROUND_ACTIVE and CommsActive() and not ply:GetTraitor()
	end

	local function JamToast(ply)
		if (next_toast[ply] or 0) > CurTime() then return end
		next_toast[ply] = CurTime() + 4
		Roles.Notify(ply, "Comms are jammed!", "bad")
	end

	-- living non-traitors cannot be heard by other living players while comms are jammed
	hook.Add("PlayerCanHearPlayersVoice", "RMH_ImpostorComms", function(listener, speaker)
		if not IsValid(speaker) or not IsValid(listener) or listener == speaker then return end
		if speaker:IsTerror() and speaker:Alive() and listener:IsTerror() and Jammed(speaker) then
			return false, false
		end
	end)

	hook.Add("TTTPlayerRadioCommand", "RMH_ImpostorComms", function(ply)
		if Jammed(ply) then
			JamToast(ply)
			return true
		end
	end)

	hook.Add("RMH_RadarScanAllowed", "RMH_ImpostorComms", function(ply)
		if Jammed(ply) then
			JamToast(ply)
			return false
		end
	end)

	---------------------------------------------------------------------------
	-- Cleanup
	---------------------------------------------------------------------------
	local function ResetAll()
		SetGlobalFloat("RMH_SabLights", 0)
		SetGlobalFloat("RMH_SabComms", 0)
		for _, v in ipairs(vents) do SafeRemoveEntity(v) end
		vents, next_vent, next_place, next_toast = {}, {}, {}, {}
	end

	hook.Add("TTTPrepareRound", "RMH_ImpostorReset", function()
		ResetAll()
		for _, p in player.Iterator() do
			p:SetNWInt("RMH_ImpVents", 0)
			p:SetNWInt("RMH_ImpSabUses", 0)
		end
	end)
	hook.Add("TTTEndRound", "RMH_ImpostorReset", function()
		SetGlobalFloat("RMH_SabLights", 0)
		SetGlobalFloat("RMH_SabComms", 0)
	end)

	hook.Add("PlayerDisconnected", "RMH_ImpostorCleanup", function(ply)
		next_vent[ply], next_place[ply], next_toast[ply] = nil, nil, nil
	end)

	-- role lost mid-round (swap, revive as another role): vents stay (the team keeps them), tools go away
	hook.Add("TTTPlayerRoleChanged", "RMH_ImpostorTools", function(ply, old, new)
		if old == ROLE.id and new ~= ROLE.id and IsValid(ply) then
			for _, cls in ipairs({"weapon_rmh_t_impknife", "weapon_rmh_t_imptablet"}) do
				if ply:HasWeapon(cls) then ply:StripWeapon(cls) end
			end
		end
	end)
end

if CLIENT then
	local Roles = RMHTTT.Roles

	---------------------------------------------------------------------------
	-- Sabotage effects (everyone)
	---------------------------------------------------------------------------
	local FADE = 1.25
	local light_f = 0 -- 0..1 strength of the lights-out effect for the local player, updated in Think

	local function Affected(lp)
		return IsValid(lp) and lp:Alive() and lp:IsTerror() and not lp:GetTraitor()
	end

	local last_lights, last_comms = false, false
	hook.Add("Think", "RMH_ImpostorSabotageFX", function()
		local now = CurTime()
		local le = GetGlobalFloat("RMH_SabLights", 0)
		local lights, comms = le > now, CommsActive()
		local lp = LocalPlayer()

		if lights and Affected(lp) then
			local dur = GetGlobalFloat("RMH_SabDuration", 20)
			light_f = math.Clamp(math.min((le - now) / FADE, (now - (le - dur)) / FADE), 0, 1)
		else
			light_f = 0
		end

		if lights ~= last_lights then
			surface.PlaySound(lights and "ambient/levels/labs/electric_explosion1.wav" or "buttons/button19.wav")
			last_lights = lights
		end
		if comms ~= last_comms then
			surface.PlaySound(comms and "buttons/combine_button_locked.wav" or "buttons/button19.wav")
			last_comms = comms
		end
	end)

	local cmod = {
		["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
		["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1,
		["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
	}

	hook.Add("RenderScreenspaceEffects", "RMH_ImpostorLights", function()
		if light_f <= 0 then return end
		cmod["$pp_colour_brightness"] = -0.12 * light_f
		cmod["$pp_colour_contrast"] = 1 - 0.35 * light_f
		cmod["$pp_colour_colour"] = 1 - 0.7 * light_f
		DrawColorModify(cmod)
	end)

	local function ApplyFog(scale)
		local range = Roles.CVFloat(ROLE.id, "sabotage_lights_range", 450)
		render.FogMode(MATERIAL_FOG_LINEAR)
		render.FogStart(Lerp(light_f, 3000, range * 0.15) * scale)
		render.FogEnd(Lerp(light_f, 12000, range) * scale)
		render.FogMaxDensity(0.985 * light_f)
		render.FogColor(0, 0, 0)
		return true
	end

	hook.Add("SetupWorldFog", "RMH_ImpostorLights", function()
		if light_f > 0 then return ApplyFog(1) end
	end)
	hook.Add("SetupSkyboxFog", "RMH_ImpostorLights", function(scale)
		if light_f > 0 then return ApplyFog(scale) end
	end)

	local banner = {title = "", sub = "", color = nil}
	hook.Add("HUDPaint", "RMH_ImpostorSabotageHUD", function()
		if GetRoundState() ~= ROUND_ACTIVE then return end
		local now = CurTime()
		local le, ce = GetGlobalFloat("RMH_SabLights", 0), GetGlobalFloat("RMH_SabComms", 0)
		local lights, comms = le > now, ce > now
		if not (lights or comms) or not TOT_DrawRoleFX then return end
		local T = RMHTTT.Theme
		banner.title = lights and comms and "LIGHTS + COMMS SABOTAGED" or lights and "LIGHTS SABOTAGED" or "COMMS JAMMED"
		banner.sub = string.format("Restoring in %d s", math.ceil(math.max(le, ce) - now))
		banner.color = T and T.Bad or ROLE.color
		TOT_DrawRoleFX("rmh_sabotage_banner", banner)
	end)

	---------------------------------------------------------------------------
	-- Impostor status panel
	---------------------------------------------------------------------------
	local lines = {
		{label = "Knife", value = ""},
		{label = "Sabotage", value = ""},
		{label = "Vents", value = ""},
	}

	ROLE.HUDPaint = function()
		local client = LocalPlayer()
		if not (IsValid(client) and client:Alive() and client:GetRole() == ROLE.id) then return end
		if GetRoundState() ~= ROUND_ACTIVE or not RMHTTT.Theme then return end
		local T = RMHTTT.Theme
		local now = CurTime()

		local kl = lines[1]
		local kcd = client:GetNWFloat("RMH_ImpKnifeCD", 0) - now
		if kcd > 0 then
			kl.value = string.format("%d s", math.ceil(kcd))
			kl.frac = 1 - math.Clamp(kcd / math.max(1, Roles.CVFloat(ROLE.id, "knife_cooldown", 30)), 0, 1)
			kl.col = T.Col("dim")
		else
			kl.value = "READY"
			kl.frac = 1
			kl.col = T.Good
		end

		local sl = lines[2]
		local uses = client:GetNWInt("RMH_ImpSabUses", 0)
		local scd = client:GetNWFloat("RMH_ImpSabNext", 0) - now
		local mode = MODE_NAMES[client:GetNWInt("RMH_ImpSabMode", MODE_LIGHTS)] or "?"
		sl.frac = nil
		if uses <= 0 then
			sl.value = "used"
			sl.col = T.Col("dim")
		elseif scd > 0 then
			sl.value = string.format("%s in %d s", mode, math.ceil(scd))
			sl.col = T.Col("dim")
		else
			sl.value = mode .. " READY"
			sl.col = T.Good
		end

		local vl = lines[3]
		vl.value = client:GetNWInt("RMH_ImpVents", 0) .. "/" .. Roles.CVInt(ROLE.id, "vents_max", 3)
		vl.col = T.Col("text")

		Roles.DrawStatus("impostor", "IMPOSTOR", ROLE.color, lines)
	end
end

RegisterTOTRole(ROLE)
