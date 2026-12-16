
local ConVars = {
	{ "healthregen_enabled", "1", FCVAR_ARCHIVE, "Master toggle for health regeneration" },
	{ "healthregen_adminonly", "1", FCVAR_ARCHIVE, "Restrict convar changes to admins only" },
	{ "healthregen_speed", "1", FCVAR_ARCHIVE, "Health points per second. Negative values drain health" },
	{ "healthregen_max", "0", FCVAR_ARCHIVE, "Max health cap. 0 uses the player MaxHealth" },
	{ "healthregen_min", "1", FCVAR_ARCHIVE, "Minimum health floor. Drain stops at this value" },
	{ "healthregen_delay", "5", FCVAR_ARCHIVE, "Seconds to wait after taking damage before regen resumes" },
	{ "healthregen_spawndelay", "0", FCVAR_ARCHIVE, "Seconds to wait after spawn before regen starts" },
	{ "healthregen_spawn", "100", FCVAR_ARCHIVE, "Health set on player spawn" },
	{ "healthregen_tiered", "0", FCVAR_ARCHIVE, "Enable tiered health regen. 1 = enabled" },
	{ "healthregen_tier1_threshold", "25", FCVAR_ARCHIVE, "Tier 1: if health is below this percent of max, cap is reduced" },
	{ "healthregen_tier1_cap", "50", FCVAR_ARCHIVE, "Tier 1 cap as percent of max health" },
	{ "healthregen_tier2_threshold", "50", FCVAR_ARCHIVE, "Tier 2: if health is below this percent of max, cap is reduced" },
	{ "healthregen_tier2_cap", "75", FCVAR_ARCHIVE, "Tier 2 cap as percent of max health" },
	{ "healthregen_npc_enabled", "0", FCVAR_ARCHIVE, "Enable NPC regeneration. 1 = enabled" },
	{ "healthregen_npc_speed", "1", FCVAR_ARCHIVE, "NPC regen speed multiplier" },
	{ "healthregen_include", "", FCVAR_ARCHIVE, "Comma-separated SteamID64 values to include. Empty = all players" },
	{ "healthregen_exclude", "", FCVAR_ARCHIVE, "Comma-separated SteamID64 values to exclude" },
}

for _, cv in ipairs( ConVars ) do
	-- RMH: replicated + created on the client too, so the settings menu (health_cl.lua) can read them
	CreateConVar( cv[1], cv[2], cv[3] + FCVAR_NOTIFY + FCVAR_REPLICATED, cv[4] )
end

if ( CLIENT ) then return end

local function ParseIDList( str )
	local list = {}
	if ( !str or str == "" ) then return list end
	for id in string.gmatch( str, "%S+" ) do
		list[ id ] = true
	end
	return list
end

local function GetBaseCap( ent )
	local maxconvar = GetConVarNumber( "healthregen_max" )
	if ( maxconvar > 0 ) then
		return maxconvar
	end
	return ent:GetMaxHealth()
end

local function GetEffectiveCap( ent )
	local cap = GetBaseCap( ent )
	if ( GetConVarNumber( "healthregen_tiered" ) > 0 ) then
		local maxhp = ent:GetMaxHealth()
		local t1thresh = GetConVarNumber( "healthregen_tier1_threshold" ) / 100
		local t1cap = GetConVarNumber( "healthregen_tier1_cap" ) / 100
		local t2thresh = GetConVarNumber( "healthregen_tier2_threshold" ) / 100
		local t2cap = GetConVarNumber( "healthregen_tier2_cap" ) / 100
		local hp = ent:Health()
		if ( hp <= maxhp * t1thresh ) then
			cap = math.min( cap, math.floor( maxhp * t1cap ) )
		elseif ( hp <= maxhp * t2thresh ) then
			cap = math.min( cap, math.floor( maxhp * t2cap ) )
		end
	end
	return cap
end

-- RMH: the include/exclude lists were re-parsed from the convar strings for every player on every server
-- frame. They are now parsed once and refreshed by change callbacks.
local includeList = ParseIDList( GetConVarString( "healthregen_include" ) )
local excludeList = ParseIDList( GetConVarString( "healthregen_exclude" ) )
cvars.AddChangeCallback( "healthregen_include", function( _, _, new ) includeList = ParseIDList( new ) end, "RMH_HealthRegen" )
cvars.AddChangeCallback( "healthregen_exclude", function( _, _, new ) excludeList = ParseIDList( new ) end, "RMH_HealthRegen" )

local IS_TTT = engine.ActiveGamemode() == "terrortown"

local function ShouldRegenPlayer( ply )
	-- RMH: TTT spectators are not terrorists; and roles/addons can veto regen with
	-- hook.Add("RMH_HealthRegenAllowed", id, function(ply) return false end)
	if IS_TTT and ply.IsTerror and not ply:IsTerror() then return false end
	if hook.Run( "RMH_HealthRegenAllowed", ply ) == false then return false end

	local include, exclude = includeList, excludeList
	local id = tostring( ply:SteamID64() or 0 )
	if ( next( exclude ) and exclude[ id ] ) then return false end
	if ( next( include ) and not include[ id ] ) then return false end
	return true
end

local function ProcessRegen( ent, speed, delay, spawndelay, minval, elapsed )
	if ( !ent:Alive() ) then return end

	local current = ent:Health()

	if ( current < ( ent.HealthRegenLastHP or 0 ) ) then
		ent.HealthRegenNextHP = CurTime() + delay
	end

	if ( ent.HealthRegenNextHP == nil ) then
		ent.HealthRegenNextHP = CurTime() + spawndelay
	end

	if ( CurTime() < ent.HealthRegenNextHP ) then
		ent.HealthRegenLastHP = ent:Health()
		return
	end

	local accum = ( ent.HealthRegenAccumHP or 0 ) + ( elapsed or FrameTime() )
	ent.HealthRegenAccumHP = accum

	local interval = 1 / math.abs( speed )
	if ( interval <= 0 ) then interval = 0.1 end

	if ( accum >= interval ) then
		local amount = math.floor( accum / interval )
		ent.HealthRegenAccumHP = accum - ( amount * interval )

		local cap = GetEffectiveCap( ent )

		if ( speed > 0 ) then
			if ( current < cap ) then
				ent:SetHealth( math.min( current + amount, cap ) )
			end
		else
			if ( current > minval ) then
				ent:SetHealth( math.max( current - amount, minval ) )
			end
		end
	end

	ent.HealthRegenLastHP = ent:Health()
end

-- RMH: was a full player.GetAll() + ents.FindByClass("*npc*") pass with ~8 convar lookups on every server
-- frame. Now throttled to 10 Hz with real elapsed time (same HP/sec), cached convar objects and player.Iterator.
local cv_enabled, cv_speed, cv_delay = GetConVar( "healthregen_enabled" ), GetConVar( "healthregen_speed" ), GetConVar( "healthregen_delay" )
local cv_spawndelay, cv_min = GetConVar( "healthregen_spawndelay" ), GetConVar( "healthregen_min" )
local cv_npc, cv_npcspeed = GetConVar( "healthregen_npc_enabled" ), GetConVar( "healthregen_npc_speed" )
local THINK_INTERVAL = 0.1
local nextThink, lastThink = 0, nil

local function Think()
	local now = CurTime()
	if now < nextThink then return end
	nextThink = now + THINK_INTERVAL
	local elapsed = lastThink and math.Clamp( now - lastThink, 0, 1 ) or THINK_INTERVAL
	lastThink = now

	if ( cv_enabled:GetFloat() <= 0 ) then return end

	local speed = cv_speed:GetFloat()
	if speed == 0 then return end
	local delay = cv_delay:GetFloat()
	local spawndelay = cv_spawndelay:GetFloat()
	local minval = cv_min:GetFloat()

	for _, ply in player.Iterator() do
		if ( ShouldRegenPlayer( ply ) ) then
			ProcessRegen( ply, speed, delay, spawndelay, minval, elapsed )
		end
	end

	if ( cv_npc:GetFloat() > 0 ) then
		local npcmult = cv_npcspeed:GetFloat()
		for _, ent in ipairs( ents.FindByClass( "*npc*" ) ) do
			if ( ent.Alive and ent:Alive() ) then
				ProcessRegen( ent, speed * npcmult, delay, 0, minval, elapsed )
			end
		end
	end
end

hook.Add( "Think", "HealthRegen.Think", Think )

hook.Add( "PlayerSpawn", "HealthRegen.PlayerSpawn", function( ply )
	ply.HealthRegenLastHP = ply:Health()
	ply.HealthRegenNextHP = CurTime() + GetConVarNumber( "healthregen_spawndelay" )
	ply.HealthRegenAccumHP = 0
end )

hook.Add( "PlayerSpawn", "HealthRegen.SpawnValues", function( ply )
	-- RMH: in TTT the gamemode and roles own spawn health. This hook runs in arbitrary order with them and
	-- clamped e.g. ToT Phoenix's respawn health (its fallback path calls ply:Spawn() after SetHealth) and
	-- any role with MaxHealth > 100 back to 100.
	if IS_TTT then return end

	local sh = GetConVarNumber( "healthregen_spawn" )
	if ( sh > 0 ) then
		ply:SetHealth( math.min( sh, ply:GetMaxHealth() ) )
	end
end )

print( "[HealthRegen] v2.0.0 loaded." )
