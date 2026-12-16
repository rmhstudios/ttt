if ( CLIENT ) then return end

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
	CreateConVar( cv[1], cv[2], cv[3] + FCVAR_NOTIFY, cv[4] )
end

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

local function ShouldRegenPlayer( ply )
	local include = ParseIDList( GetConVarString( "healthregen_include" ) )
	local exclude = ParseIDList( GetConVarString( "healthregen_exclude" ) )
	local id = tostring( ply:SteamID64() or 0 )
	if ( next( exclude ) and exclude[ id ] ) then return false end
	if ( next( include ) and not include[ id ] ) then return false end
	return true
end

local function ProcessRegen( ent, speed, delay, spawndelay, minval )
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

	local accum = ( ent.HealthRegenAccumHP or 0 ) + FrameTime()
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

local function Think()
	if ( GetConVarNumber( "healthregen_enabled" ) <= 0 ) then return end

	local speed = GetConVarNumber( "healthregen_speed" )
	local delay = GetConVarNumber( "healthregen_delay" )
	local spawndelay = GetConVarNumber( "healthregen_spawndelay" )
	local minval = GetConVarNumber( "healthregen_min" )

	for _, ply in pairs( player.GetAll() ) do
		if ( ShouldRegenPlayer( ply ) ) then
			ProcessRegen( ply, speed, delay, spawndelay, minval )
		end
	end

	if ( GetConVarNumber( "healthregen_npc_enabled" ) > 0 ) then
		local npcmult = GetConVarNumber( "healthregen_npc_speed" )
		for _, ent in pairs( ents.FindByClass( "*npc*" ) ) do
			if ( ent:Alive() ) then
				ProcessRegen( ent, speed * npcmult, delay, 0, minval )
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
	local sh = GetConVarNumber( "healthregen_spawn" )
	if ( sh > 0 ) then
		ply:SetHealth( math.min( sh, ply:GetMaxHealth() ) )
	end
end )

print( "[HealthRegen] v2.0.0 loaded." )
