if ( SERVER ) then return end
print( "[HealthRegen] client file loaded" )

-- RMH: these are server convars; RunConsoleCommand on a client cannot change them on a dedicated server.
-- RMH TTT's admin channel (superadmin / CAMI "RMHTTT.Configure") sets them server-side.
local function SetServer( convar, value )
	if RMHTTT and RMHTTT.SetServerCVar then RMHTTT.SetServerCVar( convar, value ) else RunConsoleCommand( convar, value ) end
end

local function OpenMenu()
	local w = vgui.Create( "DFrame" )
	w:SetSize( 540, 620 )
	w:Center()
	w:SetTitle( "Health Regeneration Settings" )
	w:SetDeleteOnClose( true )
	w:SetDraggable( true )
	w:MakePopup()

	local scroll = vgui.Create( "DScrollPanel", w )
	scroll:SetPos( 10, 30 )
	scroll:SetSize( w:GetWide() - 20, w:GetTall() - 40 )

	local y = 5

	local function AddLabel( text )
		local lbl = vgui.Create( "DLabel", scroll )
		lbl:SetPos( 10, y )
		lbl:SetSize( 500, 20 )
		lbl:SetText( text )
		y = y + 22
	end

	local function AddSlider( convar, label, min, max )
		AddLabel( label .. " (" .. convar .. ")" )
		local slider = vgui.Create( "DNumSlider", scroll )
		slider:SetPos( 10, y )
		slider:SetSize( 500, 20 )
		slider:SetMin( min )
		slider:SetMax( max )
		slider:SetValue( GetConVarNumber( convar ) )
		-- RMH: was SetConVar (client-side RunConsoleCommand); send the value once the user stops dragging
		slider.OnValueChanged = function( _, val )
			timer.Create( "RMH_HealthRegen_" .. convar, 0.3, 1, function() SetServer( convar, tostring( math.Round( val, 2 ) ) ) end )
		end
		y = y + 24
	end

	local function AddToggle( convar, label )
		AddLabel( label .. " (" .. convar .. ")" )
		local btn = vgui.Create( "DButton", scroll )
		btn:SetPos( 10, y )
		btn:SetSize( 500, 24 )
		local cv = GetConVar( convar )
		if not cv then return end -- RMH
		btn:SetText( cv:GetInt() > 0 and "ENABLED" or "DISABLED" )
		btn.DoClick = function()
			local newval = cv:GetInt() > 0 and 0 or 1
			SetServer( convar, newval )
			btn:SetText( newval == 1 and "ENABLED" or "DISABLED" )
		end
		y = y + 28
	end

	local function AddText( convar, label, placeholder )
		AddLabel( label .. " (" .. convar .. ")" )
		local entry = vgui.Create( "DTextEntry", scroll )
		entry:SetPos( 10, y )
		entry:SetSize( 500, 24 )
		entry:SetValue( GetConVarString( convar ) )
		entry:SetPlaceholderText( placeholder )
		entry.OnEnter = function( self )
			SetServer( convar, self:GetValue() )
		end
		y = y + 28
	end

	AddLabel( "=== MASTER ===" )
	AddToggle( "healthregen_enabled", "Health Regen Enabled" )
	AddToggle( "healthregen_adminonly", "Admin Only" )

	y = y + 10
	AddLabel( "=== HEALTH ===" )
	AddSlider( "healthregen_speed", "Speed (HP/sec, negative = drain)", -100, 100 )
	AddSlider( "healthregen_max", "Max Health Cap (0 = player max)", 0, 10000 )
	AddSlider( "healthregen_min", "Min Health Floor", 0, 10000 )
	AddSlider( "healthregen_delay", "Delay After Damage (sec)", 0, 120 )
	AddSlider( "healthregen_spawndelay", "Delay After Spawn (sec)", 0, 120 )
	AddSlider( "healthregen_spawn", "Spawn Health", 0, 10000 )

	y = y + 10
	AddLabel( "=== TIERED ===" )
	AddToggle( "healthregen_tiered", "Tiered Regen" )
	AddSlider( "healthregen_tier1_threshold", "Tier 1 Threshold (% of max)", 0, 100 )
	AddSlider( "healthregen_tier1_cap", "Tier 1 Cap (% of max)", 0, 100 )
	AddSlider( "healthregen_tier2_threshold", "Tier 2 Threshold (% of max)", 0, 100 )
	AddSlider( "healthregen_tier2_cap", "Tier 2 Cap (% of max)", 0, 100 )

	y = y + 10
	AddLabel( "=== NPC ===" )
	AddToggle( "healthregen_npc_enabled", "NPC Regeneration" )
	AddSlider( "healthregen_npc_speed", "NPC Speed Multiplier", 0, 10 )

	y = y + 10
	AddLabel( "=== TARGETING ===" )
	AddText( "healthregen_include", "Include SteamID64 (comma sep, empty = all)", "76561198...,76561198..." )
	AddText( "healthregen_exclude", "Exclude SteamID64 (comma sep)", "76561198...,76561198..." )

	local closebtn = vgui.Create( "DButton", w )
	closebtn:SetPos( w:GetWide() - 100, w:GetTall() - 34 )
	closebtn:SetSize( 90, 28 )
	closebtn:SetText( "Close" )
	closebtn.DoClick = function() w:Remove() end
end

concommand.Add( "healthregen_menu", OpenMenu, nil, "Opens the Health Regeneration settings menu" )
