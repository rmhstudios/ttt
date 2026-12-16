-- Town of Terror - Admin Config Menu (CLIENT), command: totconfig

if not CLIENT then return end

concommand.Add("totconfig", function()
	local ply = LocalPlayer()
	if IsValid(ply) and not (ply:IsAdmin() or ply:IsSuperAdmin()) then return end

	if IsValid(TOT_ConfigFrame) then
		TOT_ConfigFrame:Remove()
	end

	local W, H = ScrW(), ScrH()

	local DermaPanel = vgui.Create( "DFrame" )
	DermaPanel:SetSize( W/3, H/2 )
	DermaPanel:SetTitle( "Server Config" )
	DermaPanel:SetVisible( true )
	DermaPanel:SetDraggable( true )
	DermaPanel:ShowCloseButton( true )
	DermaPanel:Center()
	DermaPanel:MakePopup()

	local mainw, mainh = DermaPanel:GetSize()

	-- assigned once the Settings panel infra exists further down, since the tab buttons call these first
	local PopulateGeneralSettings, PopulateTraitorSettings, PopulateDetectiveSettings, PopulateRoleSettings

	-- Apply is the only thing that sends changes - controls just stage here, Apply diffs against KnownValues
	local KnownValues = {}
	local PendingChanges = {}

	local function StageChange( key, value, apply_fn )
		PendingChanges[key] = { value = value, apply = apply_fn }
	end

	-- reuses sh_tot_config.lua's TOTConfigTooltip, driven by .Think+:IsHovered() since OnCursorEntered/Exited don't fire reliably this deep in a DScrollPanel/DGrid
	local function AttachTooltip( panel, text )
		if not text or text == "" then return end

		panel:SetMouseInputEnabled( true )
		panel.hovering = false
		panel.tooltipPanel = nil

		panel.Think = function( self )
			local hovered = self:IsHovered()

			if hovered and not self.hovering then
				self.hovering = true
				if IsValid( self.tooltipPanel ) then self.tooltipPanel:Remove() end
				self.tooltipPanel = vgui.Create( "TOTConfigTooltip" )
				self.tooltipPanel:MakePopup()
				self.tooltipPanel:SetKeyboardInputEnabled( false )
				self.tooltipPanel:SetMouseInputEnabled( false )
				self.tooltipPanel:SetText( text )
				-- MakePopup alone doesn't reliably win against the settings rows below it, force it above everything
				self.tooltipPanel:SetZPos( 32767 )
			elseif not hovered and self.hovering then
				self.hovering = false
				if IsValid( self.tooltipPanel ) then
					self.tooltipPanel:Remove()
					self.tooltipPanel = nil
				end
			end

			if IsValid( self.tooltipPanel ) then
				local mx, my = gui.MousePos()
				TOT_PositionTooltip( self.tooltipPanel, mx, my )
			end
		end

		panel.OnRemove = function( self )
			if IsValid( self.tooltipPanel ) then self.tooltipPanel:Remove() end
		end
	end

	local TabsFrame = vgui.Create( "DFrame" )
	TabsFrame:SetParent( DermaPanel )
	TabsFrame:SetSize( mainw/6, mainh/1.1 )
	TabsFrame:SetPos( mainw/50, mainw/20 )
	TabsFrame:SetTitle( "Config Table" )
	TabsFrame:SetVisible( true )
	TabsFrame:SetDraggable( false )
	TabsFrame:ShowCloseButton( false )

	local tlw, tlh = TabsFrame:GetSize()
	local tab_size = tlw - 30

	local TabScroll = vgui.Create( "DScrollPanel", TabsFrame )
	TabScroll:SetPos( 5, 25 )
	TabScroll:SetSize( tlw - 10, tlh - 30 )

	local tab_y = 0

	surface.CreateFont( "TOT_ConfigTabG", {
		font = "Roboto",
		size = math.floor( tab_size * 0.6 ),
		weight = 800
	} )

	local SelectedTab

	local function CreateConfigTabButton( icon_path, label, on_click )
		local btn = vgui.Create( "DButton", TabScroll )
		btn:SetPos( 0, tab_y )
		btn:SetSize( tab_size, tab_size )
		btn:SetText( "" )
		btn.Paint = function( self, w, h )
			if icon_path then
				surface.SetMaterial( Material( icon_path ) )
				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.DrawTexturedRect( 0, 0, w, h )
			else
				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.DrawRect( 0, 0, w, h )
				draw.SimpleText( label, "TOT_ConfigTabG", w / 2, h / 2, Color( 0, 0, 0 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
			end

			local selected = SelectedTab == self
			surface.SetDrawColor( selected and Color( 255, 200, 0 ) or Color( 80, 80, 80 ) )
			surface.DrawOutlinedRect( 0, 0, w, h )
			if selected then
				surface.DrawOutlinedRect( 1, 1, w - 2, h - 2 )
			end
		end
		btn.DoClick = function()
			SelectedTab = btn
			if on_click then on_click() end
		end

		tab_y = tab_y + tab_size + 5
		return btn
	end

	local GTab = CreateConfigTabButton( nil, "G", function() PopulateGeneralSettings() end )
	CreateConfigTabButton( "vgui/ttt/icon_traitor", nil, function() PopulateTraitorSettings() end )
	CreateConfigTabButton( "vgui/ttt/icon_det", nil, function() PopulateDetectiveSettings() end )

	for role_id, role_data in pairs( TOT_ROLES ) do
		if type( role_id ) == "number" then
			CreateConfigTabButton( TOT_RoleIconMat and TOT_RoleIconMat( role_data ) or ("vgui/ttt/icon_" .. (role_data.icon or string.sub( role_data.name_lower, 1, 3 ))), nil, function()
				PopulateRoleSettings( role_data )
			end )
		end
	end

	local SettingsFrame = vgui.Create( "DFrame" )
	SettingsFrame:SetParent( DermaPanel )
	SettingsFrame:SetSize( mainw/1.28, mainh/1.14 )
	SettingsFrame:SetPos( mainw/5, mainw/20 )
	SettingsFrame:SetTitle( "Settings" )
	SettingsFrame:SetVisible( true )
	SettingsFrame:SetDraggable( false )
	SettingsFrame:ShowCloseButton( false )

	local settingsw, settingsh = SettingsFrame:GetSize()

	local SettingsScroll = vgui.Create( "DScrollPanel", SettingsFrame )
	SettingsScroll:SetPos( 0, 25 )
	SettingsScroll:SetSize( settingsw, settingsh - 30 )

	local SLOT_W = settingsw - 20
	local SLOT_H = 60

	local SettingsGrid = vgui.Create( "DGrid", SettingsScroll )
	SettingsGrid:SetCols( 1 )
	SettingsGrid:SetColWide( SLOT_W )
	SettingsGrid:SetRowHeight( SLOT_H )
	SettingsGrid:SetPos( 5, 5 )

	local SettingsSlots = {}

	-- removes old slots explicitly since Grid:Clear() only clears layout bookkeeping, not the child panels
	local function ClearSettingsSlots()
		for _, slot in ipairs( SettingsSlots ) do
			if IsValid( slot ) then slot:Remove() end
		end
		SettingsSlots = {}
		SettingsGrid:Clear()
	end

	local function CreateSettingsSlot( build_fn )
		local slot = vgui.Create( "DPanel" )
		slot:SetSize( SLOT_W, SLOT_H )
		slot.Paint = function( self, w, h )
			surface.SetDrawColor( 45, 45, 45, 255 )
			surface.DrawRect( 0, 0, w, h )
			surface.SetDrawColor( 80, 80, 80 )
			surface.DrawOutlinedRect( 0, 0, w, h )
		end
		build_fn( slot )
		table.insert( SettingsSlots, slot )
		SettingsGrid:AddItem( slot )
		return slot
	end

	-- anchored to the slot's bottom-right corner so a long setting name can never run into it
	local function AddCommandLabel( slot, cvar_name )
		local cmd_lbl = vgui.Create( "DLabel", slot )
		cmd_lbl:SetText( cvar_name )
		cmd_lbl:SetTextColor( Color( 150, 150, 150 ) )
		cmd_lbl:SizeToContents()
		cmd_lbl:SetPos( SLOT_W - cmd_lbl:GetWide() - 10, SLOT_H - cmd_lbl:GetTall() - 8 )
	end

	local function ApplyCvarUpdate( cvar_name, value )
		net.Start( "TOT_ConfigUpdate" )
		net.WriteString( cvar_name )
		net.WriteString( tostring( value ) )
		net.SendToServer()
	end

	-- generic per-convar slot, reuses the existing TOT_RequestConVar/GetConVarValue/ConfigUpdate plumbing - controls just stage into PendingChanges, Apply sends
	local function AddGlobalCvarSlot( cvar_name, label_text, kind, extra, description, default_value )
		CreateSettingsSlot( function( slot )
			local lbl = vgui.Create( "DLabel", slot )
			lbl:SetPos( 10, 5 )
			lbl:SetText( label_text )
			lbl:SizeToContents()
			AttachTooltip( lbl, description )

			TOT_RequestConVar( cvar_name )

			if kind == "checkbox" then
				local checkbox = vgui.Create( "DCheckBox", slot )
				checkbox:SetPos( 10, 30 )
				timer.Simple( 0.2, function()
					if not IsValid( checkbox ) then return end
					local val = TOT_GetConVarValue( cvar_name ) or default_value or 0
					KnownValues[cvar_name] = val == 1 and "1" or "0"
					checkbox:SetChecked( val == 1 )
				end )
				checkbox.OnChange = function( self, val )
					StageChange( cvar_name, val and "1" or "0", function( v ) ApplyCvarUpdate( cvar_name, v ) end )
				end
				AddCommandLabel( slot, cvar_name )
			elseif kind == "number" then
				local entry = vgui.Create( "DTextEntry", slot )
				entry:SetPos( 10, 25 )
				entry:SetSize( SLOT_W/6, 25 )
				entry:SetNumeric( true )
				timer.Simple( 0.2, function()
					if not IsValid( entry ) then return end
					local val = TOT_GetConVarValue( cvar_name ) or default_value or 0
					KnownValues[cvar_name] = tostring( val )
					entry:SetText( tostring( val ) )
				end )
				-- OnLoseFocus too, since OnEnter alone misses "type a value then click Apply without pressing Enter"
				local function CommitNumberEntry( self )
					local val = tostring( tonumber( self:GetValue() ) or 0 )
					StageChange( cvar_name, val, function( v ) ApplyCvarUpdate( cvar_name, v ) end )
				end
				entry.OnEnter = CommitNumberEntry
				entry.OnLoseFocus = CommitNumberEntry
				AddCommandLabel( slot, cvar_name )
			elseif kind == "dropdown" then
				local combo = vgui.Create( "DComboBox", slot )
				combo:SetPos( 10, 25 )
				combo:SetSize( SLOT_W/3, 25 )
				for _, choice in ipairs( extra.choices ) do
					combo:AddChoice( choice.name, choice.value )
				end
				timer.Simple( 0.2, function()
					if not IsValid( combo ) then return end
					local current = TOT_GetConVarValue( cvar_name ) or default_value or 0
					KnownValues[cvar_name] = tostring( current )
					for _, choice in ipairs( extra.choices ) do
						if choice.value == current then combo:SetText( choice.name ) end
					end
				end )
				combo.OnSelect = function( self, index, value, data )
					local val = tostring( data )
					StageChange( cvar_name, val, function( v ) ApplyCvarUpdate( cvar_name, v ) end )
				end
				AddCommandLabel( slot, cvar_name )
			end
		end )
	end

	PopulateGeneralSettings = function()
		ClearSettingsSlots()

		CreateSettingsSlot( function( slot )
			local btn = vgui.Create( "DButton", slot )
			btn:SetText( "Map Config Menu" )
			btn:SetPos( 10, 15 )
			btn:SetSize( SLOT_W/3, 30 )
			btn.DoClick = function()
				RunConsoleCommand( "totmapconfig" )
			end
			AttachTooltip( btn, "Opens the per-map/group weapon, ammo, shop and HUD skin config menu." )
			AddCommandLabel( slot, "totmapconfig" )
		end )

		CreateSettingsSlot( function( slot )
			local lbl = vgui.Create( "DLabel", slot )
			lbl:SetPos( 10, 5 )
			lbl:SetText( "Map Prefixes" )
			lbl:SizeToContents()
			AttachTooltip( lbl, "Which map name prefixes (ttt_, cs_, etc) the Map Config Menu scans for when listing maps." )

			local chip_area = vgui.Create( "DPanel", slot )
			chip_area:SetPos( 10, 27 )
			chip_area:SetSize( SLOT_W * 0.55, 24 )
			chip_area.Paint = function() end

			local entry = vgui.Create( "DTextEntry", slot )
			entry:SetSize( 90, 24 )
			entry:SetPlaceholderText( "e.g. de_" )

			local add_btn = vgui.Create( "DButton", slot )
			add_btn:SetText( "Add" )
			add_btn:SetSize( 40, 24 )

			local right_x = SLOT_W * 0.55 + 20
			entry:SetPos( right_x, 27 )
			add_btn:SetPos( right_x + 95, 27 )

			-- guards against a removed panel - TOT_OnMapPrefixesUpdated has no unsubscribe, this goes inert once chip_area is gone instead of erroring
			local function RefreshChips()
				if not IsValid( chip_area ) then return end
				chip_area:Clear()
				local x = 0
				for _, prefix in ipairs( TOT_MapPrefixes ) do
					local chip = vgui.Create( "DButton", chip_area )
					chip:SetText( prefix .. "  x" )
					chip:SizeToContents()
					chip:SetWide( chip:GetWide() + 12 )
					chip:SetTall( 24 )
					chip:SetPos( x, 0 )
					chip.DoClick = function()
						local updated = {}
						for _, p in ipairs( TOT_MapPrefixes ) do
							if p ~= prefix then table.insert( updated, p ) end
						end
						TOT_SaveMapPrefixes( updated )
					end
					x = x + chip:GetWide() + 5
				end
			end

			add_btn.DoClick = function()
				local new_prefix = string.Trim( entry:GetValue() )
				if new_prefix == "" or table.HasValue( TOT_MapPrefixes, new_prefix ) then return end

				local updated = table.Copy( TOT_MapPrefixes )
				table.insert( updated, new_prefix )
				TOT_SaveMapPrefixes( updated )
				entry:SetValue( "" )
			end

			TOT_OnMapPrefixesUpdated( RefreshChips )
			TOT_RequestMapPrefixes()
			RefreshChips()

			AddCommandLabel( slot, "totmapconfig_prefixes_save" )
		end )

		CreateSettingsSlot( function( slot )
			local btn = vgui.Create( "DButton", slot )
			btn:SetText( "Weapon Shop Editor" )
			btn:SetPos( 10, 15 )
			btn:SetSize( SLOT_W/3, 30 )
			btn.DoClick = function()
				RunConsoleCommand( "weaponshop" )
			end
			AttachTooltip( btn, "Opens the editor for which weapons are buyable at all, server-wide." )
			AddCommandLabel( slot, "weaponshop" )
		end )

		CreateSettingsSlot( function( slot )
			local lbl = vgui.Create( "DLabel", slot )
			lbl:SetPos( 10, 5 )
			lbl:SetText( "Default Hud" )
			lbl:SizeToContents()
			AttachTooltip( lbl, "The HUD skin used on any map that isn't claimed by a Map Config Menu group." )

			local dropdown = vgui.Create( "DComboBox", slot )
			dropdown:SetPos( 10, 25 )
			dropdown:SetSize( SLOT_W/3, 25 )

			local skin_names = {}
			for name in pairs( TOT_HUD_SKINS or {} ) do
				if name ~= "default" then table.insert( skin_names, name ) end
			end
			table.sort( skin_names )
			table.insert( skin_names, 1, "default" )

			for _, name in ipairs( skin_names ) do
				dropdown:AddChoice( name, name )
			end

			-- tot_default_skin is server-only (no FCVAR_REPLICATED), so GetConVar() here always returns nil, same as every other server-only convar this file reads
			TOT_RequestConVar( "tot_default_skin" )
			timer.Simple( 0.2, function()
				if not IsValid( dropdown ) then return end
				local current = TOT_GetConVarValue( "tot_default_skin" ) or "default"
				KnownValues["tot_default_skin"] = current
				dropdown:SetText( current )
			end )

			-- RunConsoleCommand can't set a server-only convar remotely, so this routes through TOT_ConfigUpdate like every other setting here
			dropdown.OnSelect = function( self, index, value )
				StageChange( "tot_default_skin", value, function( v ) ApplyCvarUpdate( "tot_default_skin", v ) end )
			end

			AddCommandLabel( slot, "tot_default_skin" )
		end )

		AddGlobalCvarSlot( "ttt_startpopup_duration", "Round Start Popup Duration", "number", nil,
			"How long the round-start role info popup stays on screen, in seconds.", 17 )
		AddGlobalCvarSlot( "ttt_randomnewroles", "Random New Roles", "dropdown", { choices = {
			{ name = "OFF", value = 0 },
			{ name = "ALL RANDOM", value = 1 },
			{ name = "ONLY ONE ROLE", value = 2 }
		} }, "0=Standard, 1=All Random, 2=Only one role", 1 )

		AddGlobalCvarSlot( "weaponsrandom", "Random Shop", "checkbox", nil,
			"Master switch for the random shop reroll system - each role's own random-shop toggle (on its own tab) still needs to be on too.", 0 )
		AddGlobalCvarSlot( "weaponsrandomrounds", "Random Shop Reroll Rounds", "number", nil,
			"How many rounds between random shop rerolls.", 3 )
	end

	-- vanilla's traitor convars are server-side, FCVAR_NOTIFY only (not replicated), so same TOT_ConfigUpdate roundtrip as the General tab
	PopulateTraitorSettings = function()
		ClearSettingsSlots()

		AddGlobalCvarSlot( "ttt_traitor_pct", "Traitor Percentage", "number", nil,
			"Percentage of total players that will be assigned the traitor role.", 0.25 )
		AddGlobalCvarSlot( "ttt_traitor_max", "Traitor Max Count", "number", nil,
			"Caps the maximum number of traitors allowed on the server.", 32 )
		AddGlobalCvarSlot( "ttt_credits_starting", "Starting Credits", "number", nil,
			"Initial number of credits traitors spawn with for buying equipment.", 2 )
		AddGlobalCvarSlot( "ttt_credits_award_pct", "Bonus Credit Trigger %", "number", nil,
			"At what percentage of dead innocents traitors receive bonus credits.", 0.35 )
		AddGlobalCvarSlot( "ttt_credits_award_size", "Bonus Credit Amount", "number", nil,
			"How many bonus credits are awarded to traitors when the trigger fires.", 1 )
		AddGlobalCvarSlot( "ttt_credits_award_repeat", "Repeat Bonus Credits", "checkbox", nil,
			"Whether the bonus credit trigger can fire more than once per round as innocents keep dying.", 1 )
		AddGlobalCvarSlot( "ttt_credits_detectivekill", "Credits On Detective Kill", "checkbox", nil,
			"Awards credits to traitors when they eliminate a detective.", 1 )

		AddGlobalCvarSlot( "randomtraitorweaponson", "Randomize Traitor Shop", "checkbox", nil,
			"Restricts the traitor shop to a random subset of its weapons each reroll - needs the General tab's Random Shop master switch on too.", 0 )
		AddGlobalCvarSlot( "traitorweaponlimit", "Traitor Random Shop Weapon Count", "number", nil,
			"How many weapons the traitor shop's random reroll keeps.", 5 )
	end

	-- vanilla's detective convars, same server-side/not-replicated situation as Traitor
	PopulateDetectiveSettings = function()
		ClearSettingsSlots()

		-- vanilla has no real "disable Detective" convar - this slot is a synthetic on/off proxy for setting min_players above the player count
		CreateSettingsSlot( function( slot )
			local lbl = vgui.Create( "DLabel", slot )
			lbl:SetPos( 10, 5 )
			lbl:SetText( "Role Enabled" )
			lbl:SizeToContents()
			AttachTooltip( lbl, "Unchecking sets Min Players For Detective to 99 so it can never be reached - vanilla has no direct enable/disable convar for Detective." )

			TOT_RequestConVar( "ttt_detective_min_players" )

			local checkbox = vgui.Create( "DCheckBox", slot )
			checkbox:SetPos( 10, 30 )
			timer.Simple( 0.2, function()
				if not IsValid( checkbox ) then return end
				local val = TOT_GetConVarValue( "ttt_detective_min_players" ) or 8
				KnownValues["ttt_detective_min_players"] = tostring( val )
				checkbox:SetChecked( val < 99 )
			end )
			checkbox.OnChange = function( self, val )
				StageChange( "ttt_detective_min_players", val and "8" or "99", function( v )
					ApplyCvarUpdate( "ttt_detective_min_players", v )
				end )
			end

			AddCommandLabel( slot, "ttt_role_enable" )
		end )

		AddGlobalCvarSlot( "ttt_detective_pct", "Detective Percentage", "number", nil,
			"Percentage of total players that will be a detective.", 0.13 )
		AddGlobalCvarSlot( "ttt_detective_max", "Detective Max Count", "number", nil,
			"Maximum number of detectives that can be selected per round.", 32 )
		AddGlobalCvarSlot( "ttt_detective_min_players", "Min Players For Detective", "number", nil,
			"Minimum number of players before detectives enter play at all.", 8 )
		AddGlobalCvarSlot( "ttt_detective_karma_min", "Min Karma For Detective", "number", nil,
			"Reduces detective selection chances if a player's karma falls below this threshold.", 600 )
		AddGlobalCvarSlot( "ttt_det_credits_starting", "Starting Credits", "number", nil,
			"Number of credits detective players start with.", 1 )
		AddGlobalCvarSlot( "ttt_det_credits_traitorkill", "Credits On Traitor Kill", "number", nil,
			"Credits detectives earn when they personally eliminate a traitor.", 0 )
		AddGlobalCvarSlot( "ttt_det_credits_traitordead", "Credits On Any Traitor Death", "number", nil,
			"Credits detectives receive whenever a traitor dies, no matter what killed them.", 1 )
		AddGlobalCvarSlot( "ttt_voice_drain_admin", "Detective/Admin Voice Drain Rate", "number", nil,
			"Battery drain rate for the voicechat radio used by detectives and admins.", 0 )
		AddGlobalCvarSlot( "ttt_detective_hats", "Detective Hats Enabled", "checkbox", nil,
			"Enables detectives getting a special hat.", 1 )

		AddGlobalCvarSlot( "randomdetectiveweaponson", "Randomize Detective Shop", "checkbox", nil,
			"Restricts the detective shop to a random subset of its weapons each reroll - needs the General tab's Random Shop master switch on too.", 0 )
		AddGlobalCvarSlot( "detectiveweaponlimit", "Detective Random Shop Weapon Count", "number", nil,
			"How many weapons the detective shop's random reroll keeps.", 5 )
	end

	-- parses a convar's description string for "N=meaning" segments (e.g. Jester's winstate) to pick the widget kind
	local function ParseEnumChoices( description )
		if not description then return nil end

		local choices = {}
		for num, text in string.gmatch( description, "(%-?%d+)%s*=%s*([^,]+)" ) do
			table.insert( choices, { name = string.Trim( text ), value = tonumber( num ) } )
		end

		if #choices >= 2 then return choices end
		return nil
	end

	-- picks a widget kind: exact key names first, then the description's enumerated values (0/1 = checkbox, 3+ = dropdown)
	local function GetRoleCvarKind( key, description )
		if key == "israndom" then
			return "dropdown", { choices = {
				{ name = "ALWAYS SPAWN", value = 0 },
				{ name = "RANDOM CHANCE", value = 1 },
				{ name = "NEVER SPAWN", value = 2 }
			} }
		end
		if key == "enabled" or key:find( "Op" ) then return "checkbox" end

		local choices = ParseEnumChoices( description )
		if choices then
			if #choices == 2 and choices[1].value == 0 and choices[2].value == 1 then
				return "checkbox"
			end
			return "dropdown", { choices = choices }
		end

		return "number"
	end

	-- works for any custom role's convars table - same sort order (enabled, then min_players/pct/max/credits_starting, then A-Z) the role tabs already use
	PopulateRoleSettings = function( role_data )
		ClearSettingsSlots()

		local sorted_keys = {}
		for k in pairs( role_data.convars or {} ) do table.insert( sorted_keys, k ) end
		table.sort( sorted_keys, function( a, b )
			if a == "enabled" then return true end
			if b == "enabled" then return false end
			local order = { min_players = 1, pct = 2, max = 3, credits_starting = 4 }
			if order[a] and order[b] then return order[a] < order[b] end
			if order[a] then return true end
			if order[b] then return false end
			return a < b
		end )

		for _, key in ipairs( sorted_keys ) do
			local cvar_data = role_data.convars[key]
			local cvar_name = "ttt_" .. role_data.name_lower .. "_" .. key
			local label_text = string.upper( string.gsub( key, "_", " " ) )
			local kind, extra = GetRoleCvarKind( key, cvar_data.description )

			AddGlobalCvarSlot( cvar_name, label_text, kind, extra, cvar_data.description, cvar_data.default )
		end

		-- random shop reroll is a separate system, keyed by "random<name>weaponson"/"<name>weaponlimit" not "ttt_<name>_x"
		if role_data.has_shop then
			AddGlobalCvarSlot( "random" .. role_data.name_lower .. "weaponson", "Randomize Shop", "checkbox", nil,
				"Restricts this role's shop to a random subset of its weapons each reroll - needs the General tab's Random Shop master switch on too.", 0 )
			AddGlobalCvarSlot( role_data.name_lower .. "weaponlimit", "Random Shop Weapon Count", "number", nil,
				"How many weapons this role's random reroll keeps.", 5 )
		end
	end

	SelectedTab = GTab
	PopulateGeneralSettings()

	local ApplyButton = vgui.Create( "DButton", DermaPanel )
	ApplyButton:SetText( "Apply" )
	ApplyButton:SetPos( mainw/1.3, mainh/1.06 )
	ApplyButton:SetSize( mainw/6.8, mainh/20 )
	ApplyButton.DoClick = function()
		for key, change in pairs( PendingChanges ) do
			if tostring( change.value ) ~= tostring( KnownValues[key] ) then
				change.apply( change.value )
				KnownValues[key] = change.value
			end
		end
		PendingChanges = {}
	end

	TOT_ConfigFrame = DermaPanel
end)
