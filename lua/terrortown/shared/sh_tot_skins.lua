-- Town of Terror - Skin Registry (SHARED) - skin packs register by name, a convar picks which name actually draws

TOT_SKIN_CONVARS = {
	"tot_hud", "tot_shop_skin", "tot_scoreboard_skin", "tot_scoreboard_panel",
	"tot_wepswitch", "tot_scoremenu", "tot_pickuphistory", "tot_spechud", "tot_radar", "tot_targetid", "tot_rolefx"
}

-- RMH: the RMH skin is the default; ActiveSkin() still falls back to "default" for any slot "rmh" lacks
TOT_DEFAULT_SKIN = "rmh"

-- server-only convars, so a listen-server host's own console can't shadow-set a client-local copy - ActiveSkin() only ever trusts the global these push to
if SERVER then
	CreateConVar("tot_hud", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the role HUD panel")
	CreateConVar("tot_shop_skin", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the equipment menu")
	CreateConVar("tot_scoreboard_skin", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder colors scoreboard rows")
	CreateConVar("tot_scoreboard_panel", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the live Tab-menu scoreboard panel")
	CreateConVar("tot_wepswitch", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the weapon switcher")
	CreateConVar("tot_scoremenu", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the round report screen")
	CreateConVar("tot_pickuphistory", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the pickup notification popups")
	CreateConVar("tot_spechud", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the spectator HUD")
	CreateConVar("tot_radar", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the traitor radar")
	CreateConVar("tot_targetid", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws the crosshair target info box")
	CreateConVar("tot_rolefx", TOT_DEFAULT_SKIN, {FCVAR_ARCHIVE}, "Which terrortown/skins/<name>/ folder draws role-specific HUD text (Hivemind, Evil Hidden, Phoenix respawn, etc)")

	-- RMH: one-time migration to the RMH skin. Convars still on "default" (the old default) are switched to
	-- "rmh" once; afterwards server owners can freely pick any skin again (including "default").
	local MIGRATION_FILE = "rmhttt/skins_migrated.txt"
	if not file.Exists(MIGRATION_FILE, "DATA") then
		for _, cvar_name in ipairs(TOT_SKIN_CONVARS) do
			local cv = GetConVar(cvar_name)
			if cv and cv:GetString() == "default" then
				if cv.SetString then cv:SetString(TOT_DEFAULT_SKIN) else RunConsoleCommand(cvar_name, TOT_DEFAULT_SKIN) end
			end
		end
		if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
		file.Write(MIGRATION_FILE, "Town of Terror skin convars were migrated from 'default' to '" .. TOT_DEFAULT_SKIN .. "' on " .. os.date("%Y-%m-%d %H:%M:%S") .. ".\nDelete this file to run the migration again.\n")
	end

	for _, cvar_name in ipairs(TOT_SKIN_CONVARS) do
		local cv = GetConVar(cvar_name)
		SetGlobalString(cvar_name, cv:GetString())

		cvars.AddChangeCallback(cvar_name, function(name, old, new)
			SetGlobalString(name, new)
		end, "TOTPushSkinGlobal_" .. cvar_name)
	end
end

if not CLIENT then return end

TOT_HUD_SKINS = TOT_HUD_SKINS or {}
TOT_SHOP_SKINS = TOT_SHOP_SKINS or {}
TOT_SCOREBOARD_SKINS = TOT_SCOREBOARD_SKINS or {}
TOT_SCOREBOARDPANEL_SKINS = TOT_SCOREBOARDPANEL_SKINS or {}
TOT_WEPSWITCH_SKINS = TOT_WEPSWITCH_SKINS or {}
TOT_SCOREMENU_SKINS = TOT_SCOREMENU_SKINS or {}
TOT_PICKUPHISTORY_SKINS = TOT_PICKUPHISTORY_SKINS or {}
TOT_SPECHUD_SKINS = TOT_SPECHUD_SKINS or {}
TOT_RADAR_SKINS = TOT_RADAR_SKINS or {}
TOT_TARGETID_SKINS = TOT_TARGETID_SKINS or {}
TOT_ROLEFX_SKINS = TOT_ROLEFX_SKINS or {}

function TOT_RegisterHUDSkin(name, draw_fn)
	TOT_HUD_SKINS[name] = draw_fn
end

function TOT_RegisterShopSkin(name, build_fn)
	TOT_SHOP_SKINS[name] = build_fn
end

function TOT_RegisterScoreboardSkin(name, color_fn)
	TOT_SCOREBOARD_SKINS[name] = color_fn
end

function TOT_RegisterScoreboardPanelSkin(name, class_name)
	TOT_SCOREBOARDPANEL_SKINS[name] = class_name
end

function TOT_RegisterWepSwitchSkin(name, draw_fn)
	TOT_WEPSWITCH_SKINS[name] = draw_fn
end

function TOT_RegisterScoreMenuSkin(name, build_fn)
	TOT_SCOREMENU_SKINS[name] = build_fn
end

function TOT_RegisterPickupHistorySkin(name, draw_fn)
	TOT_PICKUPHISTORY_SKINS[name] = draw_fn
end

function TOT_RegisterSpecHUDSkin(name, draw_fn)
	TOT_SPECHUD_SKINS[name] = draw_fn
end

function TOT_RegisterRadarSkin(name, draw_fn)
	TOT_RADAR_SKINS[name] = draw_fn
end

-- RMH: opts.full = true means the skin draws every target-id case itself (players, corpses, entity hints,
-- spectator labels) and fully replaces vanilla's HUDDrawTargetID; without it the skin is only asked to draw
-- living players (the original Town of Terror contract)
TOT_TARGETID_FULL = TOT_TARGETID_FULL or {}
function TOT_RegisterTargetIDSkin(name, draw_fn, opts)
	TOT_TARGETID_SKINS[name] = draw_fn
	TOT_TARGETID_FULL[name] = (istable(opts) and opts.full) and true or nil
end

-- draw_fn should return true if it drew that effect_id, else nil/false to fall through to the default skin
function TOT_RegisterRoleFXSkin(name, draw_fn)
	TOT_ROLEFX_SKINS[name] = draw_fn
end

local function ActiveSkin(registry, convar_name)
	return registry[GetGlobalString(convar_name, TOT_DEFAULT_SKIN)] or registry.default
end

function TOT_ActiveHUDSkin() return ActiveSkin(TOT_HUD_SKINS, "tot_hud") end
function TOT_ActiveShopSkin() return ActiveSkin(TOT_SHOP_SKINS, "tot_shop_skin") end
function TOT_ActiveScoreboardSkin() return ActiveSkin(TOT_SCOREBOARD_SKINS, "tot_scoreboard_skin") end
function TOT_ActiveScoreboardPanelSkin() return ActiveSkin(TOT_SCOREBOARDPANEL_SKINS, "tot_scoreboard_panel") end
function TOT_ActiveWepSwitchSkin() return ActiveSkin(TOT_WEPSWITCH_SKINS, "tot_wepswitch") end
function TOT_ActiveScoreMenuSkin() return ActiveSkin(TOT_SCOREMENU_SKINS, "tot_scoremenu") end
function TOT_ActivePickupHistorySkin() return ActiveSkin(TOT_PICKUPHISTORY_SKINS, "tot_pickuphistory") end
function TOT_ActiveSpecHUDSkin() return ActiveSkin(TOT_SPECHUD_SKINS, "tot_spechud") end
function TOT_ActiveRadarSkin() return ActiveSkin(TOT_RADAR_SKINS, "tot_radar") end
function TOT_ActiveTargetIDSkin() return ActiveSkin(TOT_TARGETID_SKINS, "tot_targetid") end
function TOT_ActiveTargetIDSkinIsFull()
	local name = GetGlobalString("tot_targetid", TOT_DEFAULT_SKIN)
	if TOT_TARGETID_SKINS[name] then return TOT_TARGETID_FULL[name] == true end
	return TOT_TARGETID_FULL.default == true
end

-- active skin gets first shot at drawing the effect; falls back to "default" if it doesn't handle that effect_id
function TOT_DrawRoleFX(effect_id, data)
	local active_fn = TOT_ROLEFX_SKINS[GetGlobalString("tot_rolefx", TOT_DEFAULT_SKIN)]
	-- RMH: a broken skin effect must not stop the default from drawing it
	if active_fn and active_fn ~= TOT_ROLEFX_SKINS.default then
		local ok, drew = pcall(active_fn, effect_id, data)
		if ok and drew then return end
		if not ok then ErrorNoHalt("[Town of Terror] rolefx skin error: " .. tostring(drew) .. "\n") end
	end

	local default_fn = TOT_ROLEFX_SKINS.default
	if default_fn then default_fn(effect_id, data) end
end
