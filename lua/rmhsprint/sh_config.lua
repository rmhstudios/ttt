-- RMH Sprint : configuration (shared)
--
-- Server settings are replicated convars so the client can predict sprint
-- movement with exactly the same numbers the server uses.

RMHSprint = RMHSprint or {}
local SP = RMHSprint

SP.Version = "1.0.0"

-- The usercmd button used to carry "I want to sprint" from client to server.
-- IN_BULLRUSH is not used by Garry's Mod, TTT, Town of Terror or any addon in
-- the pack, and unlike IN_SPEED (Shift) it does not trigger traitor voice chat.
SP.SPRINT_BUTTON = IN_BULLRUSH or 4194304

SP.MAX_STAMINA = 100

-- Teams used for per-team tuning.
SP.Teams = {
	{ key = "innocent",  label = "Innocents" },
	{ key = "detective", label = "Detectives" },
	{ key = "traitor",   label = "Traitors" },
	{ key = "neutral",   label = "Independent roles (Jester, Serial Killer, ...)" },
}

---------------------------------------------------------------------------
-- Server settings (replicated)
---------------------------------------------------------------------------
-- type: "bool" | "float" | "int"
SP.ServerSettings = {
	-- General
	{ id = "enabled",          default = 1,    type = "bool",  cat = "General",  label = "Enable sprinting",
	  help = "Master switch for RMH Sprint." },
	{ id = "speed",            default = 0.5,  type = "float", cat = "General",  label = "Sprint speed bonus", min = 0, max = 2, dec = 2,
	  help = "Extra speed while sprinting. 0.5 = 50% faster than walking." },
	{ id = "drain",            default = 20,   type = "float", cat = "General",  label = "Stamina drain per second", min = 1, max = 100, dec = 1,
	  help = "Stamina used per second of sprinting (100 = full bar)." },
	{ id = "regen",            default = 12,   type = "float", cat = "General",  label = "Stamina regen per second", min = 0, max = 100, dec = 1,
	  help = "Stamina recovered per second while not sprinting." },
	{ id = "regen_delay",      default = 1,    type = "float", cat = "General",  label = "Regen delay (seconds)", min = 0, max = 10, dec = 1,
	  help = "Time after you stop sprinting before stamina starts recovering." },
	{ id = "regen_idle_mult",  default = 1.5,  type = "float", cat = "General",  label = "Regen multiplier while standing still", min = 1, max = 5, dec = 1,
	  help = "Stamina recovers this many times faster while you are not moving." },
	{ id = "min_restart",      default = 20,   type = "float", cat = "General",  label = "Stamina needed after exhaustion", min = 0, max = 100, dec = 0,
	  help = "When you run out, you must recover this much before you can sprint again." },
	{ id = "jump_cost",        default = 5,    type = "float", cat = "General",  label = "Stamina cost per sprint-jump", min = 0, max = 50, dec = 0,
	  help = "Stamina taken when jumping while sprinting (stops bunny-hop abuse)." },
	{ id = "reset_on_spawn",   default = 1,    type = "bool",  cat = "General",  label = "Refill stamina on spawn / new round",
	  help = "Everyone starts each life with a full bar." },
	{ id = "kill_refill",      default = 0,    type = "float", cat = "General",  label = "Stamina refilled on kill", min = 0, max = 100, dec = 0,
	  help = "Stamina given to a player when they kill someone. 0 = off." },

	-- Movement rules
	{ id = "allow_omni",       default = 0,    type = "bool",  cat = "Rules",    label = "Allow sprinting in any direction",
	  help = "Off = you must be holding forward to sprint." },
	{ id = "allow_crouch",     default = 0,    type = "bool",  cat = "Rules",    label = "Allow sprinting while crouched" },
	{ id = "allow_water",      default = 0,    type = "bool",  cat = "Rules",    label = "Allow sprinting while swimming" },
	{ id = "allow_ironsights", default = 0,    type = "bool",  cat = "Rules",    label = "Allow sprinting while aiming down sights" },
	{ id = "allow_air",        default = 1,    type = "bool",  cat = "Rules",    label = "Keep sprint speed while airborne",
	  help = "If off, sprinting stops as soon as you leave the ground." },
	{ id = "attack_cancels",   default = 0,    type = "bool",  cat = "Rules",    label = "Shooting cancels sprint" },

	-- Per-team tuning
	{ id = "mult_innocent",    default = 1,    type = "float", cat = "Teams",    label = "Innocent speed bonus multiplier",   min = 0, max = 3, dec = 2 },
	{ id = "mult_detective",   default = 1,    type = "float", cat = "Teams",    label = "Detective speed bonus multiplier",  min = 0, max = 3, dec = 2 },
	{ id = "mult_traitor",     default = 1,    type = "float", cat = "Teams",    label = "Traitor speed bonus multiplier",    min = 0, max = 3, dec = 2 },
	{ id = "mult_neutral",     default = 1,    type = "float", cat = "Teams",    label = "Independent speed bonus multiplier", min = 0, max = 3, dec = 2 },
	{ id = "drain_innocent",   default = 1,    type = "float", cat = "Teams",    label = "Innocent stamina drain multiplier",   min = 0, max = 3, dec = 2 },
	{ id = "drain_detective",  default = 1,    type = "float", cat = "Teams",    label = "Detective stamina drain multiplier",  min = 0, max = 3, dec = 2 },
	{ id = "drain_traitor",    default = 1,    type = "float", cat = "Teams",    label = "Traitor stamina drain multiplier",    min = 0, max = 3, dec = 2 },
	{ id = "drain_neutral",    default = 1,    type = "float", cat = "Teams",    label = "Independent stamina drain multiplier", min = 0, max = 3, dec = 2 },

	-- Compatibility
	{ id = "fix_speed_stacking", default = 1,  type = "bool",  cat = "Compatibility", label = "Fix speed modifier stacking",
	  help = "Makes every addon's TTTPlayerSpeedModifier hook stack instead of the first one silently winning. "
	      .. "Town of Terror's role hooks return 1 for everyone, which breaks other speed boosts (and broke the old TTT Sprint)." },
	{ id = "bridge_cr_hooks",  default = 1,    type = "bool",  cat = "Compatibility", label = "Provide Custom Roles sprint/speed hooks",
	  help = "Runs TTTSpeedMultiplier / TTTSprintKey / TTTSprintStaminaPost / TTTSprintStaminaRecovery / TTTSprintStateChange "
	      .. "so Randomat 2.0 for Custom Roles events that change speed work. Automatically off if Custom Roles itself is installed." },
	{ id = "bridge_legacy_hook", default = 1,  type = "bool",  cat = "Compatibility", label = "Run legacy TTTPlayerSpeed hooks",
	  help = "Old addons (original Randomat events) still use the TTTPlayerSpeed hook that TTT no longer calls." },
	{ id = "disable_legacy_sprint", default = 1, type = "bool", cat = "Compatibility", label = "Disable the old 'TTT Sprint' addon if installed",
	  help = "Removes the old TTT Sprint (workshop 933056549) hooks and its speed exploit so the two never double up." },
	{ id = "defer_builtin",    default = 1,    type = "bool",  cat = "Compatibility", label = "Defer to TTT2 / Custom Roles built-in sprint",
	  help = "If the server runs TTT2 or Custom Roles for TTT (which have their own sprint), RMH Sprint stays out of the way." },
	{ id = "admins_can_edit",  default = 0,    type = "bool",  cat = "Compatibility", label = "Admins (not only superadmins) can edit these settings",
	  help = "If an admin mod supports CAMI (ULX, SAM, ...) the 'RMHSprint.Configure' privilege is also honoured." },
}

SP.ServerSettingIndex = {}
SP.CV = SP.CV or {}

local SERVER_FLAGS = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED)

for _, s in ipairs(SP.ServerSettings) do
	s.name = "rmh_sprint_" .. s.id
	SP.ServerSettingIndex[s.name] = s

	local min, max = s.min, s.max
	if s.type == "bool" then min, max = 0, 1 end

	SP.CV[s.id] = CreateConVar(s.name, tostring(s.default), SERVER_FLAGS, s.help or s.label, min, max)
end

function SP.GetFloat(id)
	local cv = SP.CV[id]
	return cv and cv:GetFloat() or 0
end

function SP.GetBool(id)
	local cv = SP.CV[id]
	return cv and cv:GetBool() or false
end

---------------------------------------------------------------------------
-- Client settings (per player, saved locally)
---------------------------------------------------------------------------
if CLIENT then
	SP.KeyModes = {
		{ id = 1, label = "Hold Shift (+speed)" },
		{ id = 2, label = "Custom key" },
		{ id = 3, label = "Double-tap forward" },
		{ id = 4, label = "Use key (E) + forward" },
	}

	SP.HudStyles = {
		{ id = 1, label = "Classic bar (TTT style)" },
		{ id = 2, label = "Slim bar" },
		{ id = 3, label = "Ring" },
	}

	SP.HudAnchors = {
		{ id = 5, label = "Built into the RMH HUD (bottom left)" },
		{ id = 1, label = "Above the TTT health panel" },
		{ id = 2, label = "Bottom centre" },
		{ id = 3, label = "Bottom right" },
		{ id = 4, label = "Below the crosshair" },
		{ id = 0, label = "Custom (drag to place)" },
	}

	SP.ClientSettings = {
		{ id = "key_mode",         default = 1 },
		{ id = "key",              default = KEY_LALT or 81 },
		{ id = "traitor_key",      default = 0 },
		{ id = "toggle",           default = 0 },
		{ id = "doubletap_window", default = 0.3 },

		{ id = "hud",              default = 1 },
		{ id = "hud_style",        default = 1 },
		{ id = "hud_anchor",       default = 5 }, -- 5: a row inside the RMH HUD (falls back to 1 without it)
		{ id = "hud_x",            default = 0.5 },
		{ id = "hud_y",            default = 0.85 },
		{ id = "hud_scale",        default = 1 },
		{ id = "hud_rmhtheme",     default = 1 }, -- RMH TTT theme for the widget (also created in cl_hud.lua)
		{ id = "hud_autohide",     default = 1 },
		{ id = "hud_text",         default = 1 },
		{ id = "hud_label",        default = 1 },
		{ id = "hud_alpha",        default = 230 },
		{ id = "hud_r",            default = 70 },
		{ id = "hud_g",            default = 150 },
		{ id = "hud_b",            default = 255 },

		{ id = "fx_vignette",      default = 1 },
		{ id = "fx_breath",        default = 1 },
		{ id = "fx_volume",        default = 0.6 },
	}

	SP.CL = SP.CL or {}
	for _, s in ipairs(SP.ClientSettings) do
		s.name = "rmh_sprint_cl_" .. s.id
		SP.CL[s.id] = CreateClientConVar(s.name, tostring(s.default), true, false)
	end

	function SP.ClFloat(id)
		local cv = SP.CL[id]
		return cv and cv:GetFloat() or 0
	end

	function SP.ClInt(id)
		local cv = SP.CL[id]
		return cv and cv:GetInt() or 0
	end

	function SP.ClBool(id)
		local cv = SP.CL[id]
		return cv and cv:GetBool() or false
	end

	function SP.ResetClientSettings(filter)
		for _, s in ipairs(SP.ClientSettings) do
			if not filter or filter(s) then
				RunConsoleCommand(s.name, tostring(s.default))
			end
		end
	end
end
