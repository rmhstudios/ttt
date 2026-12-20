-- Town of Terror - Map Config Menu

if not CLIENT then return end

concommand.Add("totmapconfig", function()
	local ply = LocalPlayer()
	if IsValid(ply) and not ply:IsAdmin() then return end

	if IsValid(TOT_MapConfigFrame) then
		TOT_MapConfigFrame:Remove()
	end


	local W, H = ScrW(), ScrH()

	local MapButtons = {}
	local AssignedMap = {}
	local Groups = {}
	local SelectedGroup = nil
	local RemovedGroupNames = {}
	local RebuildMapList, RebuildAddedMapList, ApplyGroupState, RebuildWeaponTypeChoices
	local RebuildWeaponList, RebuildAddedWeaponList
	local WeaponPool = {}
	local WeaponPoolClasses = {}
	local RebuildAmmoList, RebuildAddedAmmoList
	local AmmoPool = {}
	local AmmoPoolClasses = {}
	local RebuildShopWeaponList, RebuildAddedShopWeaponList
	local ShopWeaponPool = {}
	local ShopWeaponPoolClasses = {}
	local RebuildMapWeaponSlots
	local RebuildMapAmmoSlots
	local GatedControls = {}
	local MapRequiredControls = {} -- needs a group selected AND that group to have at least one map
	local OpenPopups = {}

	-- the admin's client has no authority over what exists on this server - always from totmapconfig_content_data, never local scans
	local ServerMaps = {}
	local ServerWeaponClasses = {}
	local ServerAmmoClasses = {}
	local ServerShopClasses = {}

local DermaPanel = vgui.Create( "DFrame" )
DermaPanel:SetSize( W/3, H/2 )
DermaPanel:SetTitle( "Map Config Menu" )
DermaPanel:SetVisible( true )
DermaPanel:SetDraggable( true )
DermaPanel:ShowCloseButton( true )
DermaPanel:Center()
DermaPanel:MakePopup()
DermaPanel.OnRemove = function()
	for _, popup in ipairs( OpenPopups ) do
		if IsValid( popup ) then popup:Remove() end
	end
end

local mainw, mainh = DermaPanel:GetSize()
local MapListPanel = vgui.Create( "DFrame" )
MapListPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
MapListPanel:SetPos( mainw/60, mainh/20 )
MapListPanel:SetSize( mainw/3, mainh/2.25 )
MapListPanel:SetTitle( "Map List" )
MapListPanel:SetVisible( true )
MapListPanel:SetDraggable( false )
MapListPanel:ShowCloseButton( false )

local mlw, mlh = MapListPanel:GetSize()

local MapScroll = vgui.Create( "DScrollPanel", MapListPanel )
MapScroll:SetPos( 5, 25 )
MapScroll:SetSize( mlw - 10, mlh - 30 )

local MapGrid = vgui.Create( "DGrid", MapScroll )
MapGrid:SetCols( 2 )
MapGrid:SetColWide( (mlw - 30) / 2 )
MapGrid:SetRowHeight( 90 )
MapGrid:SetPos( 5, 5 )

-- the map list comes from the server's own scan - only the thumbnail lookup below stays local, since that's just cosmetic
local function RebuildMapButtons()
	MapButtons = {}

	for _, mapname in ipairs( ServerMaps ) do
		local entry = { name = mapname }

		local icon_paths = {
			"vgui/maps/menu_thumb_" .. mapname,
			"vgui/maps/menu_thumb_" .. mapname .. ".png",
			"vgui/maps/thumb/" .. mapname,
			"vgui/maps/thumb/" .. mapname .. ".png",
			"vgui/maps/" .. mapname,
			"vgui/maps/" .. mapname .. ".png",
			"../maps/" .. mapname .. ".png",
			"../maps/" .. mapname .. ".jpg"
		}

		for _, path in ipairs( icon_paths ) do
			local icon_mat = Material( path, "noclamp smooth" )
			if icon_mat and not icon_mat:IsError() then
				entry.icon = icon_mat
				break
			end
		end

		table.insert( MapButtons, entry )
	end
end

RebuildMapButtons()

local AddedMapListPanel = vgui.Create( "DFrame" )
AddedMapListPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
AddedMapListPanel:SetPos( mainw/2.85, mainh/20 )
AddedMapListPanel:SetSize( mainw/3, mainh/2.25 )
AddedMapListPanel:SetTitle( "Added Map List" )
AddedMapListPanel:SetVisible( true )
AddedMapListPanel:SetDraggable( false )
AddedMapListPanel:ShowCloseButton( false )

local amlw, amlh = AddedMapListPanel:GetSize()

local AddedMapScroll = vgui.Create( "DScrollPanel", AddedMapListPanel )
AddedMapScroll:SetPos( 5, 25 )
AddedMapScroll:SetSize( amlw - 10, amlh - 30 )

local AddedMapGrid = vgui.Create( "DGrid", AddedMapScroll )
AddedMapGrid:SetCols( 2 )
AddedMapGrid:SetColWide( (amlw - 30) / 2 )
AddedMapGrid:SetRowHeight( 90 )
AddedMapGrid:SetPos( 5, 5 )

-- shared by both lists - which grid it lands in depends only on AssignedMap, not on how it looks
local function CreateMapEntryButton( entry, on_click )
	local btn = vgui.Create( "DButton" )
	btn:SetText( "" )
	btn:SetSize( (mlw - 30) / 2, 90 )
	btn.Paint = function( self, w, h )
		if entry.icon then
			surface.SetMaterial( entry.icon )
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawTexturedRect( 0, 0, w, h )
		else
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawRect( 0, 0, w, h )
		end

		surface.SetDrawColor( 80, 80, 80 )
		surface.DrawOutlinedRect( 0, 0, w, h )

		draw.SimpleTextOutlined( entry.name, "DermaDefaultBold", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )

		if not SelectedGroup then
			surface.SetDrawColor( 0, 0, 0, 150 )
			surface.DrawRect( 0, 0, w, h )
		end
	end
	btn.DoClick = function()
		if not SelectedGroup then return end
		on_click()
	end
	return btn
end

local MapListButtonPanels = {}
local AddedListButtonPanels = {}

RebuildMapList = function()
	for _, btn in ipairs( MapListButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	MapListButtonPanels = {}
	MapGrid:Clear()

	for _, entry in ipairs( MapButtons ) do
		if not AssignedMap[entry.name] then
			local btn = CreateMapEntryButton( entry, function()
				AssignedMap[entry.name] = SelectedGroup
				table.insert( SelectedGroup.data.maps, entry.name )
				RebuildMapList()
				RebuildAddedMapList()
				ApplyGroupState()
			end )
			table.insert( MapListButtonPanels, btn )
			MapGrid:AddItem( btn )
		end
	end
end

RebuildAddedMapList = function()
	for _, btn in ipairs( AddedListButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	AddedListButtonPanels = {}
	AddedMapGrid:Clear()

	if not SelectedGroup then return end

	for _, entry in ipairs( MapButtons ) do
		if AssignedMap[entry.name] == SelectedGroup then
			local btn = CreateMapEntryButton( entry, function()
				AssignedMap[entry.name] = nil
				table.RemoveByValue( SelectedGroup.data.maps, entry.name )
				RebuildMapList()
				RebuildAddedMapList()
				ApplyGroupState()
			end )
			table.insert( AddedListButtonPanels, btn )
			AddedMapGrid:AddItem( btn )
		end
	end
end

RebuildMapList()
RebuildAddedMapList()


local TypeOfWeapons = vgui.Create( "DComboBox", DermaPanel )
TypeOfWeapons:SetPos( mainw/60, mainh/2 )
TypeOfWeapons:SetSize( mainw/6.8, mainh/26 )
TypeOfWeapons:SetValue( "Random Weapons" )
TypeOfWeapons:AddChoice( "Map Weapons" )
TypeOfWeapons:AddChoice( "Map Ammo" )
TypeOfWeapons:AddChoice( "Random Weapons" )
TypeOfWeapons:AddChoice( "Random Ammo" )
TypeOfWeapons:AddChoice( "Shop Weapons" )
TypeOfWeapons.OnSelect = function( self, index, value )

end
table.insert( MapRequiredControls, TypeOfWeapons )

-- picks which per-group list the active tab edits, since one button pair covers all three lists
local function CurrentListKind()
	local value = TypeOfWeapons:GetValue()
	if value == "Random Ammo" then return "ammo" end
	if value == "Shop Weapons" then return "shop_weapons" end
	if value == "Random Weapons" then return "weapons" end
	return nil
end

local AllWeaponsSelect = vgui.Create( "DButton", DermaPanel ) -- Create the button and parent it to the frame
AllWeaponsSelect:SetText( "Select All Weapons" )					-- Set the text on the button
AllWeaponsSelect:SetPos( mainw/6, mainh/2 )			-- Set the position on the frame
AllWeaponsSelect:SetSize( mainw/7.9, mainh/26 )					-- Set the size
AllWeaponsSelect.DoClick = function()				-- A custom function run when clicked ( note the . instead of : )
	if not SelectedGroup then return end
	local kind = CurrentListKind()
	if kind == "ammo" then
		SelectedGroup.data.ammo = table.Copy( AmmoPoolClasses )
		RebuildAmmoList()
		RebuildAddedAmmoList()
	elseif kind == "shop_weapons" then
		SelectedGroup.data.shop_weapons = table.Copy( ShopWeaponPoolClasses )
		RebuildShopWeaponList()
		RebuildAddedShopWeaponList()
	elseif kind == "weapons" then
		SelectedGroup.data.weapons = table.Copy( WeaponPoolClasses )
		RebuildWeaponList()
		RebuildAddedWeaponList()
	end
end
table.insert( MapRequiredControls, AllWeaponsSelect )

local AllWeaponsDeSelect = vgui.Create( "DButton", DermaPanel ) -- Create the button and parent it to the frame
AllWeaponsDeSelect:SetText( "Deselect All Weapons" )					-- Set the text on the button
AllWeaponsDeSelect:SetPos( mainw/3.38, mainh/2 )			-- Set the position on the frame
AllWeaponsDeSelect:SetSize( mainw/7.9, mainh/26 )					-- Set the size
AllWeaponsDeSelect.DoClick = function()				-- A custom function run when clicked ( note the . instead of : )
	if not SelectedGroup then return end
	local kind = CurrentListKind()
	if kind == "ammo" then
		SelectedGroup.data.ammo = {}
		RebuildAmmoList()
		RebuildAddedAmmoList()
	elseif kind == "shop_weapons" then
		SelectedGroup.data.shop_weapons = {}
		RebuildShopWeaponList()
		RebuildAddedShopWeaponList()
	elseif kind == "weapons" then
		SelectedGroup.data.weapons = {}
		RebuildWeaponList()
		RebuildAddedWeaponList()
	end
end
table.insert( MapRequiredControls, AllWeaponsDeSelect )

local SelectAllMaps = vgui.Create( "DButton", DermaPanel ) -- Create the button and parent it to the frame
SelectAllMaps:SetText( "Select All Maps" )					-- Set the text on the button
SelectAllMaps:SetPos( mainw/2.35, mainh/2 )			-- Set the position on the frame
SelectAllMaps:SetSize( mainw/7.9, mainh/26 )					-- Set the size
SelectAllMaps.DoClick = function()				-- A custom function run when clicked ( note the . instead of : )
	if not SelectedGroup then return end

	for _, entry in ipairs( MapButtons ) do
		if not AssignedMap[entry.name] then
			AssignedMap[entry.name] = SelectedGroup
			table.insert( SelectedGroup.data.maps, entry.name )
		end
	end

	RebuildMapList()
	RebuildAddedMapList()
	ApplyGroupState()
end
table.insert( GatedControls, SelectAllMaps )

local DeselectAllMaps = vgui.Create( "DButton", DermaPanel ) -- Create the button and parent it to the frame
DeselectAllMaps:SetText( "Deselect All Maps" )					-- Set the text on the button
DeselectAllMaps:SetPos( mainw/1.81, mainh/2 )			-- Set the position on the frame
DeselectAllMaps:SetSize( mainw/7.9, mainh/26 )					-- Set the size
DeselectAllMaps.DoClick = function()				-- A custom function run when clicked ( note the . instead of : )
	if not SelectedGroup then return end

	for _, entry in ipairs( MapButtons ) do
		if AssignedMap[entry.name] == SelectedGroup then
			AssignedMap[entry.name] = nil
		end
	end
	SelectedGroup.data.maps = {}

	RebuildMapList()
	RebuildAddedMapList()
	ApplyGroupState()
end
table.insert( GatedControls, DeselectAllMaps )

local WeaponListPanel = vgui.Create( "DFrame" )
WeaponListPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
WeaponListPanel:SetPos( mainw/60, mainh/1.85 )
WeaponListPanel:SetSize( mainw/3, mainh/2.25 )
WeaponListPanel:SetTitle( "Weapon List" )
WeaponListPanel:SetVisible( true )
WeaponListPanel:SetDraggable( false )
WeaponListPanel:ShowCloseButton( false )

local AddedWeaponListPanel = vgui.Create( "DFrame" )
AddedWeaponListPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
AddedWeaponListPanel:SetPos( mainw/2.85, mainh/1.85 )
AddedWeaponListPanel:SetSize( mainw/3, mainh/2.25 )
AddedWeaponListPanel:SetTitle( "Added Weapon List" )
AddedWeaponListPanel:SetVisible( true )
AddedWeaponListPanel:SetDraggable( false )
AddedWeaponListPanel:ShowCloseButton( false )

local wlw, wlh = WeaponListPanel:GetSize()

local WeaponScroll = vgui.Create( "DScrollPanel", WeaponListPanel )
WeaponScroll:SetPos( 5, 25 )
WeaponScroll:SetSize( wlw - 10, wlh - 30 )

local WeaponGrid = vgui.Create( "DGrid", WeaponScroll )
WeaponGrid:SetCols( 2 )
WeaponGrid:SetColWide( (wlw - 30) / 2 )
WeaponGrid:SetRowHeight( 90 )
WeaponGrid:SetPos( 5, 5 )

local awlw, awlh = AddedWeaponListPanel:GetSize()

local AddedWeaponScroll = vgui.Create( "DScrollPanel", AddedWeaponListPanel )
AddedWeaponScroll:SetPos( 5, 25 )
AddedWeaponScroll:SetSize( awlw - 10, awlh - 30 )

local AddedWeaponGrid = vgui.Create( "DGrid", AddedWeaponScroll )
AddedWeaponGrid:SetCols( 2 )
AddedWeaponGrid:SetColWide( (awlw - 30) / 2 )
AddedWeaponGrid:SetRowHeight( 90 )
AddedWeaponGrid:SetPos( 5, 5 )

-- membership comes from the server's scan - only the cosmetic name/icon lookup stays local
local function RebuildWeaponPool()
	WeaponPool = {}
	WeaponPoolClasses = {}

	for _, cls in ipairs( ServerWeaponClasses ) do
		local w = weapons.GetStored( cls )
		if w then
			local printname = w.PrintName
			local name = ( printname and printname ~= "" ) and LANG.TryTranslation( printname ) or cls

			local icon = nil
			if w.Icon then
				local icon_mat = Material( w.Icon )
				if icon_mat and not icon_mat:IsError() then icon = icon_mat end
			end

			table.insert( WeaponPool, { cls = cls, name = name, icon = icon } )
			table.insert( WeaponPoolClasses, cls )
		end
	end
end

RebuildWeaponPool()

local function CreateWeaponEntryButton( entry, on_click )
	local btn = vgui.Create( "DButton" )
	btn:SetText( "" )
	btn:SetSize( (wlw - 30) / 2, 90 )
	btn.Paint = function( self, w, h )
		if entry.icon then
			surface.SetMaterial( entry.icon )
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawTexturedRect( 0, 0, w, h )
		else
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawRect( 0, 0, w, h )
		end

		surface.SetDrawColor( 80, 80, 80 )
		surface.DrawOutlinedRect( 0, 0, w, h )

		draw.SimpleTextOutlined( entry.name, "DermaDefaultBold", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )

		if not SelectedGroup or #SelectedGroup.data.maps == 0 then
			surface.SetDrawColor( 0, 0, 0, 150 )
			surface.DrawRect( 0, 0, w, h )
		end
	end
	btn.DoClick = function()
		if not SelectedGroup or #SelectedGroup.data.maps == 0 then return end
		on_click()
	end
	return btn
end

local WeaponListButtonPanels = {}
local AddedWeaponButtonPanels = {}

RebuildWeaponList = function()
	for _, btn in ipairs( WeaponListButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	WeaponListButtonPanels = {}
	WeaponGrid:Clear()

	if not SelectedGroup then return end

	for _, entry in ipairs( WeaponPool ) do
		if not table.HasValue( SelectedGroup.data.weapons, entry.cls ) then
			local btn = CreateWeaponEntryButton( entry, function()
				table.insert( SelectedGroup.data.weapons, entry.cls )
				RebuildWeaponList()
				RebuildAddedWeaponList()
			end )
			table.insert( WeaponListButtonPanels, btn )
			WeaponGrid:AddItem( btn )
		end
	end
end

RebuildAddedWeaponList = function()
	for _, btn in ipairs( AddedWeaponButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	AddedWeaponButtonPanels = {}
	AddedWeaponGrid:Clear()

	if not SelectedGroup then return end

	for _, entry in ipairs( WeaponPool ) do
		if table.HasValue( SelectedGroup.data.weapons, entry.cls ) then
			local btn = CreateWeaponEntryButton( entry, function()
				table.RemoveByValue( SelectedGroup.data.weapons, entry.cls )
				RebuildWeaponList()
				RebuildAddedWeaponList()
			end )
			table.insert( AddedWeaponButtonPanels, btn )
			AddedWeaponGrid:AddItem( btn )
		end
	end
end

local AmmoListPanel = vgui.Create( "DFrame" )
AmmoListPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
AmmoListPanel:SetPos( mainw/60, mainh/1.85 )
AmmoListPanel:SetSize( mainw/3, mainh/2.25 )
AmmoListPanel:SetTitle( "Ammo List" )
AmmoListPanel:SetVisible( false )
AmmoListPanel:SetDraggable( false )
AmmoListPanel:ShowCloseButton( false )

local AddedAmmoListPanel = vgui.Create( "DFrame" )
AddedAmmoListPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
AddedAmmoListPanel:SetPos( mainw/2.85, mainh/1.85 )
AddedAmmoListPanel:SetSize( mainw/3, mainh/2.25 )
AddedAmmoListPanel:SetTitle( "Added Ammo List" )
AddedAmmoListPanel:SetVisible( false )
AddedAmmoListPanel:SetDraggable( false )
AddedAmmoListPanel:ShowCloseButton( false )

local alw, alh = AmmoListPanel:GetSize()

local AmmoScroll = vgui.Create( "DScrollPanel", AmmoListPanel )
AmmoScroll:SetPos( 5, 25 )
AmmoScroll:SetSize( alw - 10, alh - 30 )

local AmmoGrid = vgui.Create( "DGrid", AmmoScroll )
AmmoGrid:SetCols( 2 )
AmmoGrid:SetColWide( (alw - 30) / 2 )
AmmoGrid:SetRowHeight( 90 )
AmmoGrid:SetPos( 5, 5 )

local aalw, aalh = AddedAmmoListPanel:GetSize()

local AddedAmmoScroll = vgui.Create( "DScrollPanel", AddedAmmoListPanel )
AddedAmmoScroll:SetPos( 5, 25 )
AddedAmmoScroll:SetSize( aalw - 10, aalh - 30 )

local AddedAmmoGrid = vgui.Create( "DGrid", AddedAmmoScroll )
AddedAmmoGrid:SetCols( 2 )
AddedAmmoGrid:SetColWide( (aalw - 30) / 2 )
AddedAmmoGrid:SetRowHeight( 90 )
AddedAmmoGrid:SetPos( 5, 5 )

-- membership comes from the server's scan - only the cosmetic name/model lookup stays local
local function RebuildAmmoPool()
	AmmoPool = {}
	AmmoPoolClasses = {}

	for _, cls in ipairs( ServerAmmoClasses ) do
		local v = scripted_ents.GetList()[cls]
		local t = v and (v.t or v)
		if t then
			local ammotype = t.AmmoType
			local name = ( ammotype and ammotype ~= "" ) and ammotype or cls

			table.insert( AmmoPool, { cls = cls, name = name, model = t.Model } )
			table.insert( AmmoPoolClasses, cls )
		end
	end
end

RebuildAmmoPool()

local function CreateAmmoEntryButton( entry, on_click )
	local btn = vgui.Create( "DButton" )
	btn:SetText( "" )
	btn:SetSize( (alw - 30) / 2, 90 )

	local function DrawOverlay( w, h )
		draw.SimpleTextOutlined( entry.name, "DermaDefaultBold", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )

		if not SelectedGroup or #SelectedGroup.data.maps == 0 then
			surface.SetDrawColor( 0, 0, 0, 150 )
			surface.DrawRect( 0, 0, w, h )
		end
	end

	if entry.model then
		local mdl = vgui.Create( "DModelPanel", btn )
		mdl:SetSize( (alw - 30) / 2, 90 )
		mdl:SetModel( entry.model )
		mdl:SetMouseInputEnabled( false )
		mdl:SetFOV( 45 )
		mdl.LayoutEntity = function() end -- default DModelPanel auto-spins the model, freeze it instead

		local ent = mdl.Entity
		if IsValid( ent ) then
			ent:SetAngles( Angle( 0, 45, 0 ) )

			local mins, maxs = ent:GetRenderBounds()
			local center = ( mins + maxs ) / 2
			local size = maxs - mins

			mdl:SetLookAt( center + Vector( 0, 0, size.z * 0.2 ) )
			mdl:SetCamPos( center + Vector( size:Length() * 2, size:Length() * 2, size.z * 1.2 ) )
		end

		mdl.PaintOver = function( self, w, h ) DrawOverlay( w, h ) end
	end

	btn.Paint = function( self, w, h )
		if not entry.model then
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawRect( 0, 0, w, h )
		end

		surface.SetDrawColor( 80, 80, 80 )
		surface.DrawOutlinedRect( 0, 0, w, h )

		if not entry.model then DrawOverlay( w, h ) end
	end
	btn.DoClick = function()
		if not SelectedGroup or #SelectedGroup.data.maps == 0 then return end
		on_click()
	end
	return btn
end

local AmmoListButtonPanels = {}
local AddedAmmoButtonPanels = {}

RebuildAmmoList = function()
	for _, btn in ipairs( AmmoListButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	AmmoListButtonPanels = {}
	AmmoGrid:Clear()

	if not SelectedGroup then return end

	for _, entry in ipairs( AmmoPool ) do
		if not table.HasValue( SelectedGroup.data.ammo, entry.cls ) then
			local btn = CreateAmmoEntryButton( entry, function()
				table.insert( SelectedGroup.data.ammo, entry.cls )
				RebuildAmmoList()
				RebuildAddedAmmoList()
			end )
			table.insert( AmmoListButtonPanels, btn )
			AmmoGrid:AddItem( btn )
		end
	end
end

RebuildAddedAmmoList = function()
	for _, btn in ipairs( AddedAmmoButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	AddedAmmoButtonPanels = {}
	AddedAmmoGrid:Clear()

	if not SelectedGroup then return end

	for _, entry in ipairs( AmmoPool ) do
		if table.HasValue( SelectedGroup.data.ammo, entry.cls ) then
			local btn = CreateAmmoEntryButton( entry, function()
				table.RemoveByValue( SelectedGroup.data.ammo, entry.cls )
				RebuildAmmoList()
				RebuildAddedAmmoList()
			end )
			table.insert( AddedAmmoButtonPanels, btn )
			AddedAmmoGrid:AddItem( btn )
		end
	end
end

local ShopWeaponListPanel = vgui.Create( "DFrame" )
ShopWeaponListPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
ShopWeaponListPanel:SetPos( mainw/60, mainh/1.85 )
ShopWeaponListPanel:SetSize( mainw/1.5, mainh/2.25 )
ShopWeaponListPanel:SetTitle( "Shop Weapon List" )
ShopWeaponListPanel:SetVisible( false )
ShopWeaponListPanel:SetDraggable( false )
ShopWeaponListPanel:ShowCloseButton( false )

local mwlw, mwlh = ShopWeaponListPanel:GetSize()

local MapWeaponScroll = vgui.Create( "DScrollPanel", ShopWeaponListPanel )
MapWeaponScroll:SetPos( 5, 25 )
MapWeaponScroll:SetSize( mwlw - 10, mwlh - 30 )

local MapWeaponGrid = vgui.Create( "DGrid", MapWeaponScroll )
MapWeaponGrid:SetCols( 4 )
MapWeaponGrid:SetColWide( (mwlw - 50) / 4 )
MapWeaponGrid:SetRowHeight( 100 )
MapWeaponGrid:SetPos( 5, 5 )

local MapAmmoScroll = vgui.Create( "DScrollPanel", ShopWeaponListPanel )
MapAmmoScroll:SetPos( 5, 25 )
MapAmmoScroll:SetSize( mwlw - 10, mwlh - 30 )
MapAmmoScroll:SetVisible( false )

local MapAmmoGrid = vgui.Create( "DGrid", MapAmmoScroll )
MapAmmoGrid:SetCols( 4 )
MapAmmoGrid:SetColWide( (mwlw - 50) / 4 )
MapAmmoGrid:SetRowHeight( 100 )
MapAmmoGrid:SetPos( 5, 5 )

-- works for any weapon class, not just the AutoSpawnable pool, since a map's script can reference something outside it
local function GetWeaponDisplayInfo( cls )
	if cls == "ttt_random_weapon" then return { cls = cls, name = "Random Weapon", icon = nil } end

	local wep = weapons.GetStored( cls )
	if not wep then return { cls = cls, name = cls, icon = nil } end

	local printname = wep.PrintName
	local name = ( printname and printname ~= "" ) and LANG.TryTranslation( printname ) or cls

	local icon = nil
	if wep.Icon then
		local icon_mat = Material( wep.Icon )
		if icon_mat and not icon_mat:IsError() then icon = icon_mat end
	end

	return { cls = cls, name = name, icon = icon }
end

-- mirrors ents.TTT.CanImportEntities/ImportEntities just enough to read weapon_/item_ classnames from a map's script
local function GetMapScriptEntities( mapname )
	local fname = "maps/" .. mapname .. "_ttt.txt"
	if not file.Exists( fname, "GAME" ) then
		fname = "data_static/" .. mapname .. "_ttt.txt"
		if not file.Exists( fname, "GAME" ) then return nil end
	end

	local buf = file.Read( fname, "GAME" )
	if not buf then return nil end

	local weapons_found, ammo_found = {}, {}
	for _, line in ipairs( string.Explode( "\n", buf ) ) do
		if not string.match( line, "^#" ) and not string.match( line, "^setting" ) and line ~= "" then
			local cls = string.Explode( "\t", line )[1]
			if cls then
				if string.StartWith( cls, "weapon_" ) and cls ~= "ttt_random_weapon" and not table.HasValue( weapons_found, cls ) then
					table.insert( weapons_found, cls )
				elseif string.StartWith( cls, "item_" ) and cls ~= "ttt_random_ammo" and not table.HasValue( ammo_found, cls ) then
					table.insert( ammo_found, cls )
				end
			end
		end
	end

	return { weapons = weapons_found, ammo = ammo_found }
end

-- a scripted map only spawns what its script lists - the base pool is just for unscripted maps
local function ComputeMapWeaponSlotClasses()
	if not SelectedGroup then return {} end

	local seen = {}
	local result = {}

	local function AddAll( list )
		for _, cls in ipairs( list ) do
			if not seen[cls] then
				seen[cls] = true
				table.insert( result, cls )
			end
		end
	end

	for _, mapname in ipairs( SelectedGroup.data.maps ) do
		local script = GetMapScriptEntities( mapname )
		AddAll( script and script.weapons or WeaponPoolClasses )
	end

	return result
end

-- same rule as weapons, mirrored for ammo - scripted map contributes only its own list
local function ComputeMapAmmoSlotClasses()
	if not SelectedGroup then return {} end

	local seen = {}
	local result = {}

	local function AddAll( list )
		for _, cls in ipairs( list ) do
			if not seen[cls] then
				seen[cls] = true
				table.insert( result, cls )
			end
		end
	end

	for _, mapname in ipairs( SelectedGroup.data.maps ) do
		local script = GetMapScriptEntities( mapname )
		AddAll( script and script.ammo or AmmoPoolClasses )
	end

	return result
end

-- works for any ammo class, not just the AutoSpawnable pool - same reasoning as weapons
local function GetAmmoDisplayInfo( cls )
	if cls == "ttt_random_ammo" then return { cls = cls, name = "Random Ammo", model = nil } end

	for _, entry in ipairs( AmmoPool ) do
		if entry.cls == cls then return entry end
	end

	return { cls = cls, name = cls, model = nil }
end

-- shared model-preview setup for ammo icons - frozen angle, no rotation, framed from bounds
local function CreateAmmoModelPreview( parent, model, w, h )
	local mdl = vgui.Create( "DModelPanel", parent )
	mdl:SetSize( w, h )
	mdl:SetModel( model )
	mdl:SetMouseInputEnabled( false )
	mdl:SetFOV( 45 )
	mdl.LayoutEntity = function() end

	local ent = mdl.Entity
	if IsValid( ent ) then
		ent:SetAngles( Angle( 0, 45, 0 ) )

		local mins, maxs = ent:GetRenderBounds()
		local center = ( mins + maxs ) / 2
		local size = maxs - mins

		mdl:SetLookAt( center + Vector( 0, 0, size.z * 0.2 ) )
		mdl:SetCamPos( center + Vector( size:Length() * 2, size:Length() * 2, size.z * 1.2 ) )
	end

	return mdl
end

local function OpenWeaponPickerPopup( slot_cls, current_chosen_cls, on_pick )
	local popup = vgui.Create( "DFrame" )
	popup:SetSize( 500, 400 )
	popup:Center()
	popup:SetTitle( "Replace " .. slot_cls )
	popup:SetDraggable( true )
	popup:ShowCloseButton( true )
	popup:MakePopup()
	table.insert( OpenPopups, popup )

	local scroll = vgui.Create( "DScrollPanel", popup )
	scroll:SetPos( 5, 25 )
	scroll:SetSize( 490, 370 )

	local grid = vgui.Create( "DGrid", scroll )
	grid:SetCols( 4 )
	grid:SetColWide( 115 )
	grid:SetRowHeight( 90 )
	grid:SetPos( 5, 5 )

	local options = table.Copy( WeaponPoolClasses )
	table.insert( options, "ttt_random_weapon" )

	for _, cls in ipairs( options ) do
		local info = GetWeaponDisplayInfo( cls )
		local is_current = cls == current_chosen_cls

		local obtn = vgui.Create( "DButton", grid )
		obtn:SetText( "" )
		obtn:SetSize( 110, 90 )
		obtn.Paint = function( self, w, h )
			if info.icon then
				surface.SetMaterial( info.icon )
				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.DrawTexturedRect( 0, 0, w, h )
			else
				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.DrawRect( 0, 0, w, h )
			end

			surface.SetDrawColor( is_current and Color( 100, 220, 100 ) or Color( 80, 80, 80 ) )
			surface.DrawOutlinedRect( 0, 0, w, h )
			if is_current then surface.DrawOutlinedRect( 1, 1, w - 2, h - 2 ) end

			draw.SimpleTextOutlined( info.name, "DermaDefaultBold", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )
		end
		obtn.DoClick = function()
			on_pick( cls )
			popup:Close()
		end

		grid:AddItem( obtn )
	end
end

local function CreateMapWeaponSlotButton( slot_cls, on_pick )
	local slot_info = GetWeaponDisplayInfo( slot_cls )

	local btn = vgui.Create( "DButton" )
	btn:SetText( "" )
	btn:SetSize( (mwlw - 50) / 4, 100 )
	btn.Paint = function( self, w, h )
		local chosen_cls = SelectedGroup and SelectedGroup.data.map_weapon_slots[slot_cls] or slot_cls
		local chosen_info = GetWeaponDisplayInfo( chosen_cls )
		local icon_h = h - 20

		if chosen_info.icon then
			surface.SetMaterial( chosen_info.icon )
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawTexturedRect( 0, 0, w, icon_h )
		else
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawRect( 0, 0, w, icon_h )
		end

		surface.SetDrawColor( 80, 80, 80 )
		surface.DrawOutlinedRect( 0, 0, w, h )

		draw.SimpleTextOutlined( chosen_info.name, "DermaDefaultBold", w / 2, icon_h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )
		draw.SimpleText( slot_info.name, "DermaDefault", w / 2, h - 10, Color( 200, 200, 200 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
	btn.DoClick = function()
		local current_chosen = SelectedGroup and SelectedGroup.data.map_weapon_slots[slot_cls] or slot_cls
		OpenWeaponPickerPopup( slot_cls, current_chosen, on_pick )
	end

	return btn
end

local MapWeaponSlotButtonPanels = {}

RebuildMapWeaponSlots = function()
	for _, btn in ipairs( MapWeaponSlotButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	MapWeaponSlotButtonPanels = {}
	MapWeaponGrid:Clear()

	if not SelectedGroup then return end

	local current_classes = ComputeMapWeaponSlotClasses()
	local current_set = {}
	for _, cls in ipairs( current_classes ) do current_set[cls] = true end

	-- drop slots that no longer apply (their only source map was removed from the group)
	for cls in pairs( SelectedGroup.data.map_weapon_slots ) do
		if not current_set[cls] then
			SelectedGroup.data.map_weapon_slots[cls] = nil
		end
	end

	-- add newly-introduced slots, defaulting each to itself - never touch existing choices
	for _, cls in ipairs( current_classes ) do
		if not SelectedGroup.data.map_weapon_slots[cls] then
			SelectedGroup.data.map_weapon_slots[cls] = cls
		end
	end

	for _, slot_cls in ipairs( current_classes ) do
		local btn = CreateMapWeaponSlotButton( slot_cls, function( new_cls )
			SelectedGroup.data.map_weapon_slots[slot_cls] = new_cls
		end )
		table.insert( MapWeaponSlotButtonPanels, btn )
		MapWeaponGrid:AddItem( btn )
	end
end

local function OpenAmmoPickerPopup( slot_cls, current_chosen_cls, on_pick )
	local popup = vgui.Create( "DFrame" )
	popup:SetSize( 500, 400 )
	popup:Center()
	popup:SetTitle( "Replace " .. slot_cls )
	popup:SetDraggable( true )
	popup:ShowCloseButton( true )
	popup:MakePopup()
	table.insert( OpenPopups, popup )

	local scroll = vgui.Create( "DScrollPanel", popup )
	scroll:SetPos( 5, 25 )
	scroll:SetSize( 490, 370 )

	local grid = vgui.Create( "DGrid", scroll )
	grid:SetCols( 4 )
	grid:SetColWide( 115 )
	grid:SetRowHeight( 90 )
	grid:SetPos( 5, 5 )

	local options = table.Copy( AmmoPoolClasses )
	table.insert( options, "ttt_random_ammo" )

	for _, cls in ipairs( options ) do
		local info = GetAmmoDisplayInfo( cls )
		local is_current = cls == current_chosen_cls

		local obtn = vgui.Create( "DButton", grid )
		obtn:SetText( "" )
		obtn:SetSize( 110, 90 )

		if info.model then
			local mdl = CreateAmmoModelPreview( obtn, info.model, 110, 90 )
			mdl.PaintOver = function( self, w, h )
				surface.SetDrawColor( is_current and Color( 100, 220, 100 ) or Color( 80, 80, 80 ) )
				surface.DrawOutlinedRect( 0, 0, w, h )
				if is_current then surface.DrawOutlinedRect( 1, 1, w - 2, h - 2 ) end
				draw.SimpleTextOutlined( info.name, "DermaDefaultBold", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )
			end
		end

		obtn.Paint = function( self, w, h )
			if not info.model then
				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.DrawRect( 0, 0, w, h )

				surface.SetDrawColor( is_current and Color( 100, 220, 100 ) or Color( 80, 80, 80 ) )
				surface.DrawOutlinedRect( 0, 0, w, h )
				if is_current then surface.DrawOutlinedRect( 1, 1, w - 2, h - 2 ) end

				draw.SimpleTextOutlined( info.name, "DermaDefaultBold", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )
			end
		end
		obtn.DoClick = function()
			on_pick( cls )
			popup:Close()
		end

		grid:AddItem( obtn )
	end
end

local function CreateMapAmmoSlotButton( slot_cls, on_pick )
	local slot_info = GetAmmoDisplayInfo( slot_cls )
	local chosen_mdl = nil
	local last_chosen_cls = nil

	local btn = vgui.Create( "DButton" )
	btn:SetText( "" )
	btn:SetSize( (mwlw - 50) / 4, 100 )
	btn.Paint = function( self, w, h )
		local chosen_cls = SelectedGroup and SelectedGroup.data.map_ammo_slots[slot_cls] or slot_cls
		local icon_h = h - 20

		if chosen_cls ~= last_chosen_cls then
			if IsValid( chosen_mdl ) then chosen_mdl:Remove() end
			chosen_mdl = nil
			last_chosen_cls = chosen_cls

			local chosen_info = GetAmmoDisplayInfo( chosen_cls )
			if chosen_info.model then
				chosen_mdl = CreateAmmoModelPreview( self, chosen_info.model, w, icon_h )
				chosen_mdl.PaintOver = function( mself, mw, mh )
					draw.SimpleTextOutlined( chosen_info.name, "DermaDefaultBold", mw / 2, mh / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )
				end
			end
		end

		if not chosen_mdl then
			local chosen_info = GetAmmoDisplayInfo( chosen_cls )
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawRect( 0, 0, w, icon_h )
			draw.SimpleTextOutlined( chosen_info.name, "DermaDefaultBold", w / 2, icon_h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )
		end

		surface.SetDrawColor( 80, 80, 80 )
		surface.DrawOutlinedRect( 0, 0, w, h )

		draw.SimpleText( slot_info.name, "DermaDefault", w / 2, h - 10, Color( 200, 200, 200 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
	btn.DoClick = function()
		local current_chosen = SelectedGroup and SelectedGroup.data.map_ammo_slots[slot_cls] or slot_cls
		OpenAmmoPickerPopup( slot_cls, current_chosen, on_pick )
	end

	return btn
end

local MapAmmoSlotButtonPanels = {}

RebuildMapAmmoSlots = function()
	for _, btn in ipairs( MapAmmoSlotButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	MapAmmoSlotButtonPanels = {}
	MapAmmoGrid:Clear()

	if not SelectedGroup then return end

	local current_classes = ComputeMapAmmoSlotClasses()
	local current_set = {}
	for _, cls in ipairs( current_classes ) do current_set[cls] = true end

	for cls in pairs( SelectedGroup.data.map_ammo_slots ) do
		if not current_set[cls] then
			SelectedGroup.data.map_ammo_slots[cls] = nil
		end
	end

	for _, cls in ipairs( current_classes ) do
		if not SelectedGroup.data.map_ammo_slots[cls] then
			SelectedGroup.data.map_ammo_slots[cls] = cls
		end
	end

	for _, slot_cls in ipairs( current_classes ) do
		local btn = CreateMapAmmoSlotButton( slot_cls, function( new_cls )
			SelectedGroup.data.map_ammo_slots[slot_cls] = new_cls
		end )
		table.insert( MapAmmoSlotButtonPanels, btn )
		MapAmmoGrid:AddItem( btn )
	end
end

-- Shop Weapons: same List/Added List shape as Random Weapons, per-group like data.weapons/data.ammo
local ShopWeaponsListPanel = vgui.Create( "DFrame" )
ShopWeaponsListPanel:SetParent( DermaPanel )
ShopWeaponsListPanel:SetPos( mainw/60, mainh/1.85 )
ShopWeaponsListPanel:SetSize( mainw/3, mainh/2.25 )
ShopWeaponsListPanel:SetTitle( "Shop Weapon List" )
ShopWeaponsListPanel:SetVisible( false )
ShopWeaponsListPanel:SetDraggable( false )
ShopWeaponsListPanel:ShowCloseButton( false )

local AddedShopWeaponsListPanel = vgui.Create( "DFrame" )
AddedShopWeaponsListPanel:SetParent( DermaPanel )
AddedShopWeaponsListPanel:SetPos( mainw/2.85, mainh/1.85 )
AddedShopWeaponsListPanel:SetSize( mainw/3, mainh/2.25 )
AddedShopWeaponsListPanel:SetTitle( "Added Shop Weapon List" )
AddedShopWeaponsListPanel:SetVisible( false )
AddedShopWeaponsListPanel:SetDraggable( false )
AddedShopWeaponsListPanel:ShowCloseButton( false )

local swlw, swlh = ShopWeaponsListPanel:GetSize()

local ShopWeaponScroll = vgui.Create( "DScrollPanel", ShopWeaponsListPanel )
ShopWeaponScroll:SetPos( 5, 25 )
ShopWeaponScroll:SetSize( swlw - 10, swlh - 30 )

local ShopWeaponGrid = vgui.Create( "DGrid", ShopWeaponScroll )
ShopWeaponGrid:SetCols( 2 )
ShopWeaponGrid:SetColWide( (swlw - 30) / 2 )
ShopWeaponGrid:SetRowHeight( 90 )
ShopWeaponGrid:SetPos( 5, 5 )

local aswlw, aswlh = AddedShopWeaponsListPanel:GetSize()

local AddedShopWeaponScroll = vgui.Create( "DScrollPanel", AddedShopWeaponsListPanel )
AddedShopWeaponScroll:SetPos( 5, 25 )
AddedShopWeaponScroll:SetSize( aswlw - 10, aswlh - 30 )

local AddedShopWeaponGrid = vgui.Create( "DGrid", AddedShopWeaponScroll )
AddedShopWeaponGrid:SetCols( 2 )
AddedShopWeaponGrid:SetColWide( (aswlw - 30) / 2 )
AddedShopWeaponGrid:SetRowHeight( 90 )
AddedShopWeaponGrid:SetPos( 5, 5 )

-- membership comes from the server's scan - GetWeaponDisplayInfo still resolves cosmetic details locally
local function RebuildShopWeaponPool()
	ShopWeaponPool = {}
	ShopWeaponPoolClasses = {}

	for _, cls in ipairs( ServerShopClasses ) do
		table.insert( ShopWeaponPool, GetWeaponDisplayInfo( cls ) )
		table.insert( ShopWeaponPoolClasses, cls )
	end
end

RebuildShopWeaponPool()

local function CreateShopWeaponEntryButton( entry, on_click )
	local btn = vgui.Create( "DButton" )
	btn:SetText( "" )
	btn:SetSize( (swlw - 30) / 2, 90 )
	btn.Paint = function( self, w, h )
		if entry.icon then
			surface.SetMaterial( entry.icon )
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawTexturedRect( 0, 0, w, h )
		else
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.DrawRect( 0, 0, w, h )
		end

		surface.SetDrawColor( 80, 80, 80 )
		surface.DrawOutlinedRect( 0, 0, w, h )

		draw.SimpleTextOutlined( entry.name, "DermaDefaultBold", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color( 0, 0, 0 ) )

		if not SelectedGroup or #SelectedGroup.data.maps == 0 then
			surface.SetDrawColor( 0, 0, 0, 150 )
			surface.DrawRect( 0, 0, w, h )
		end
	end
	btn.DoClick = function()
		if not SelectedGroup or #SelectedGroup.data.maps == 0 then return end
		on_click()
	end
	return btn
end

local ShopWeaponListButtonPanels = {}
local AddedShopWeaponButtonPanels = {}

RebuildShopWeaponList = function()
	for _, btn in ipairs( ShopWeaponListButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	ShopWeaponListButtonPanels = {}
	ShopWeaponGrid:Clear()

	if not SelectedGroup then return end

	for _, entry in ipairs( ShopWeaponPool ) do
		if not table.HasValue( SelectedGroup.data.shop_weapons, entry.cls ) then
			local btn = CreateShopWeaponEntryButton( entry, function()
				table.insert( SelectedGroup.data.shop_weapons, entry.cls )
				RebuildShopWeaponList()
				RebuildAddedShopWeaponList()
			end )
			table.insert( ShopWeaponListButtonPanels, btn )
			ShopWeaponGrid:AddItem( btn )
		end
	end
end

RebuildAddedShopWeaponList = function()
	for _, btn in ipairs( AddedShopWeaponButtonPanels ) do
		if IsValid( btn ) then btn:Remove() end
	end
	AddedShopWeaponButtonPanels = {}
	AddedShopWeaponGrid:Clear()

	if not SelectedGroup then return end

	for _, entry in ipairs( ShopWeaponPool ) do
		if table.HasValue( SelectedGroup.data.shop_weapons, entry.cls ) then
			local btn = CreateShopWeaponEntryButton( entry, function()
				table.RemoveByValue( SelectedGroup.data.shop_weapons, entry.cls )
				RebuildShopWeaponList()
				RebuildAddedShopWeaponList()
			end )
			table.insert( AddedShopWeaponButtonPanels, btn )
			AddedShopWeaponGrid:AddItem( btn )
		end
	end
end

RebuildShopWeaponList()
RebuildAddedShopWeaponList()

TypeOfWeapons.OnSelect = function( self, index, value )
	local is_weapons = value == "Random Weapons"
	local is_ammo = value == "Random Ammo"
	local is_shop = value == "Shop Weapons"
	local is_map = value == "Map Weapons" or value == "Map Ammo"

	WeaponListPanel:SetVisible( is_weapons )
	AddedWeaponListPanel:SetVisible( is_weapons )
	AmmoListPanel:SetVisible( is_ammo )
	AddedAmmoListPanel:SetVisible( is_ammo )
	ShopWeaponsListPanel:SetVisible( is_shop )
	AddedShopWeaponsListPanel:SetVisible( is_shop )
	ShopWeaponListPanel:SetVisible( is_map )
	MapWeaponScroll:SetVisible( value == "Map Weapons" )
	MapAmmoScroll:SetVisible( value == "Map Ammo" )

	if value == "Map Weapons" then
		ShopWeaponListPanel:SetTitle( "Maps Weapon List" )
	elseif value == "Map Ammo" then
		ShopWeaponListPanel:SetTitle( "Maps Ammo List" )
	end
end

-- Map Weapons/Map Ammo don't make sense once that category is fully randomized
RebuildWeaponTypeChoices = function()
	local current = TypeOfWeapons:GetValue()
	local random_weapons = SelectedGroup and SelectedGroup.data.random_weapons
	local random_ammo = SelectedGroup and SelectedGroup.data.random_ammo

	TypeOfWeapons:Clear()
	if not random_weapons then TypeOfWeapons:AddChoice( "Map Weapons" ) end
	if not random_ammo then TypeOfWeapons:AddChoice( "Map Ammo" ) end
	TypeOfWeapons:AddChoice( "Random Weapons" )
	TypeOfWeapons:AddChoice( "Random Ammo" )
	TypeOfWeapons:AddChoice( "Shop Weapons" )

	if (current == "Map Weapons" and random_weapons) or (current == "Map Ammo" and random_ammo) then
		TypeOfWeapons:SetValue( "Random Weapons" )
		TypeOfWeapons.OnSelect( TypeOfWeapons, nil, "Random Weapons" )
	else
		TypeOfWeapons:SetValue( current )
	end
end

local GroupsPanel = vgui.Create( "DFrame" )
GroupsPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
GroupsPanel:SetPos( mainw/1.45, mainh/10 )
GroupsPanel:SetSize( mainw/3.3, mainh/3.5 )
GroupsPanel:SetTitle( "Groups" )
GroupsPanel:SetVisible( true )
GroupsPanel:SetDraggable( false )
GroupsPanel:ShowCloseButton( false )

local gpw, gph = GroupsPanel:GetSize()
local group_row_h = mainh/20

local GroupScroll = vgui.Create( "DScrollPanel", GroupsPanel )
GroupScroll:SetPos( 5, 25 )
GroupScroll:SetSize( gpw - 10, gph - 30 )

local function AddGroupButton( groupname, loaded_data )
	local entry = { name = groupname, data = loaded_data or { maps = {}, random_weapons = false, random_ammo = false, weapons = table.Copy( WeaponPoolClasses ), ammo = table.Copy( AmmoPoolClasses ), shop_weapons = table.Copy( ShopWeaponPoolClasses ), map_weapon_slots = {}, map_ammo_slots = {}, hud_skin = "default", m9k_pool = true } }
	-- RMH: m9k_pool = true: a new group already starts with every floor gun, M9K included, so the server's one-time
	-- "add the M9K guns" pass (sv_tot_random_weapons.lua) must not re-add M9K guns an admin removes from it
	entry.data.shop_weapons = entry.data.shop_weapons or table.Copy( ShopWeaponPoolClasses )

	for _, mapname in ipairs( entry.data.maps ) do
		AssignedMap[mapname] = entry
	end

	local btn = vgui.Create( "DButton", GroupScroll )
	btn:SetText( "" )
	btn:Dock( TOP )
	btn:SetTall( group_row_h )
	btn:DockMargin( 0, 0, 0, 5 )
	btn.Paint = function( self, w, h )
		local is_selected = SelectedGroup == entry
		draw.RoundedBox( 4, 0, 0, w, h, is_selected and Color( 60, 140, 60 ) or Color( 50, 50, 50 ) )
		surface.SetDrawColor( is_selected and Color( 100, 220, 100 ) or Color( 80, 80, 80 ) )
		surface.DrawOutlinedRect( 0, 0, w, h )
		draw.SimpleText( entry.name, "DermaDefault", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
	btn.DoClick = function()
		SelectedGroup = entry
		RebuildAddedMapList()
		ApplyGroupState()
	end

	entry.button = btn
	table.insert( Groups, entry )
end

net.Receive( "totmapconfig_data", function()
	local count = net.ReadUInt( 16 )
	for i = 1, count do
		local groupname = net.ReadString()
		local json = net.ReadString()
		local loaded_data = util.JSONToTable( json )
		if loaded_data then
			AddGroupButton( groupname, loaded_data )
		end
	end
	RebuildMapList()
end )

net.Start( "totmapconfig_request" )
net.SendToServer()

local function RequestServerContent()
	net.Start( "totmapconfig_content_request" )
	net.SendToServer()
end

net.Receive( "totmapconfig_content_data", function()
	ServerMaps = {}
	local map_count = net.ReadUInt( 16 )
	for i = 1, map_count do table.insert( ServerMaps, net.ReadString() ) end

	ServerWeaponClasses = {}
	local weapon_count = net.ReadUInt( 16 )
	for i = 1, weapon_count do table.insert( ServerWeaponClasses, net.ReadString() ) end

	ServerAmmoClasses = {}
	local ammo_count = net.ReadUInt( 16 )
	for i = 1, ammo_count do table.insert( ServerAmmoClasses, net.ReadString() ) end

	ServerShopClasses = {}
	local shop_count = net.ReadUInt( 16 )
	for i = 1, shop_count do table.insert( ServerShopClasses, net.ReadString() ) end

	RebuildMapButtons()
	RebuildWeaponPool()
	RebuildAmmoPool()
	RebuildShopWeaponPool()

	RebuildMapList()
	RebuildAddedMapList()
	RebuildWeaponList()
	RebuildAddedWeaponList()
	RebuildAmmoList()
	RebuildAddedAmmoList()
	RebuildShopWeaponList()
	RebuildAddedShopWeaponList()
end )

RequestServerContent()

-- goes inert once this menu instance closes, instead of touching grids on an already-removed frame - prefix changes need a fresh server re-scan, not a local re-render
TOT_OnMapPrefixesUpdated( function()
	if not IsValid( DermaPanel ) then return end
	RequestServerContent()
end )
TOT_RequestMapPrefixes()

local DermaButton = vgui.Create( "DButton", DermaPanel ) -- Create the button and parent it to the frame
DermaButton:SetText( "Add" )					-- Set the text on the button
DermaButton:SetPos( mainw/1.44, mainh/20 )				-- Set the position on the frame
DermaButton:SetSize( mainw/6.8, mainh/20 )					-- Set the size
DermaButton.DoClick = function()				-- A custom function run when clicked ( note the . instead of : )
	local NamePopup = vgui.Create( "DFrame" )
	NamePopup:SetSize( 300, 120 )
	NamePopup:Center()
	NamePopup:SetTitle( "New Group" )
	NamePopup:SetDraggable( true )
	NamePopup:ShowCloseButton( true )
	NamePopup:MakePopup()
	table.insert( OpenPopups, NamePopup )

	local NameEntry = vgui.Create( "DTextEntry", NamePopup )
	NameEntry:SetPos( 20, 35 )
	NameEntry:SetSize( 260, 25 )
	NameEntry:SetPlaceholderText( "Group name" )

	local ApplyButton = vgui.Create( "DButton", NamePopup )
	ApplyButton:SetText( "Apply" )
	ApplyButton:SetPos( 20, 75 )
	ApplyButton:SetSize( 120, 30 )
	ApplyButton.DoClick = function()
		local groupname = NameEntry:GetValue()
		if groupname ~= "" then
			AddGroupButton( groupname )
		end
		NamePopup:Close()
	end

	local CancelButton = vgui.Create( "DButton", NamePopup )
	CancelButton:SetText( "Cancel" )
	CancelButton:SetPos( 160, 75 )
	CancelButton:SetSize( 120, 30 )
	CancelButton.DoClick = function()
		NamePopup:Close()
	end
end

local DermaButton = vgui.Create( "DButton", DermaPanel ) -- Create the button and parent it to the frame
DermaButton:SetText( "Remove" )					-- Set the text on the button
DermaButton:SetPos( mainw/1.19, mainh/20 )				-- Set the position on the frame
DermaButton:SetSize( mainw/6.8, mainh/20 )					-- Set the size
DermaButton.DoClick = function()				-- A custom function run when clicked ( note the . instead of : )
	if not SelectedGroup then return end

	table.insert( RemovedGroupNames, SelectedGroup.name )
	table.RemoveByValue( Groups, SelectedGroup )
	if IsValid( SelectedGroup.button ) then SelectedGroup.button:Remove() end

	for mapname, group in pairs( AssignedMap ) do
		if group == SelectedGroup then AssignedMap[mapname] = nil end
	end

	SelectedGroup = nil

	RebuildMapList()
	ApplyGroupState()
end

local HudsPanel = vgui.Create( "DFrame" )
HudsPanel:SetParent( DermaPanel ) -- Set parent to our "DermaPanel"
HudsPanel:SetPos( mainw/1.45, mainh/2.5 )
HudsPanel:SetSize( mainw/3.3, mainh/3.5 )
HudsPanel:SetTitle( "Huds" )
HudsPanel:SetVisible( true )
HudsPanel:SetDraggable( false )
HudsPanel:ShowCloseButton( false )

local hudsw, hudsh = HudsPanel:GetSize()

local HudsScroll = vgui.Create( "DScrollPanel", HudsPanel )
HudsScroll:SetPos( 5, 25 )
HudsScroll:SetSize( hudsw - 10, hudsh - 30 )

local function CreateHudSkinButton( skin_name )
	local btn = vgui.Create( "DButton", HudsScroll )
	btn:SetText( "" )
	btn:Dock( TOP )
	btn:SetTall( 30 )
	btn:DockMargin( 0, 0, 0, 5 )
	btn.Paint = function( self, w, h )
		local is_selected = SelectedGroup and SelectedGroup.data.hud_skin == skin_name
		draw.RoundedBox( 4, 0, 0, w, h, is_selected and Color( 60, 140, 60 ) or Color( 50, 50, 50 ) )
		surface.SetDrawColor( is_selected and Color( 100, 220, 100 ) or Color( 80, 80, 80 ) )
		surface.DrawOutlinedRect( 0, 0, w, h )
		draw.SimpleText( skin_name, "DermaDefault", w / 2, h / 2, Color( 255, 255, 255 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
	btn.DoClick = function()
		if not SelectedGroup then return end
		SelectedGroup.data.hud_skin = skin_name
	end
end

local hud_skin_names = {}
for name in pairs( TOT_HUD_SKINS or {} ) do
	if name ~= "default" then table.insert( hud_skin_names, name ) end
end
table.sort( hud_skin_names )
table.insert( hud_skin_names, 1, "default" )

for _, name in ipairs( hud_skin_names ) do
	CreateHudSkinButton( name )
end

local RandomWeapons = DermaPanel:Add( "DCheckBox" ) -- Create the checkbox
RandomWeapons:SetPos( mainw/1.4, mainh/1.4 )				-- Set the position on the frame
RandomWeapons:SetValue( false ) -- Initial "ticked" value
RandomWeapons.OnChange = function( self, val )
	if not SelectedGroup then return end
	SelectedGroup.data.random_weapons = val
	RebuildWeaponTypeChoices()
end
table.insert( GatedControls, RandomWeapons )

local RandomWeaponLable = vgui.Create( "DLabel", DermaPanel )
RandomWeaponLable:SetPos( mainw/1.35, mainh/1.4 )
RandomWeaponLable:SetText( "Make All Weapon Spawns Random" )
RandomWeaponLable:SizeToContents()

local RandomAmmo = DermaPanel:Add( "DCheckBox" ) -- Create the checkbox
RandomAmmo:SetPos( mainw/1.4, mainh/1.2 )				-- Set the position on the frame
RandomAmmo:SetValue( false ) -- Initial "ticked" value
RandomAmmo.OnChange = function( self, val )
	if not SelectedGroup then return end
	SelectedGroup.data.random_ammo = val
	RebuildWeaponTypeChoices()
end
table.insert( GatedControls, RandomAmmo )

local RandomAmmoLable = vgui.Create( "DLabel", DermaPanel )
RandomAmmoLable:SetPos( mainw/1.35, mainh/1.2 )
RandomAmmoLable:SetText( "Make All Ammo Spawns Random" )
RandomAmmoLable:SizeToContents()

local DermaButton = vgui.Create( "DButton", DermaPanel ) -- Create the button and parent it to the frame
DermaButton:SetText( "Apply" )					-- Set the text on the button
DermaButton:SetPos( mainw/1.3, mainh/1.06 )				-- Set the position on the frame
DermaButton:SetSize( mainw/6.8, mainh/20 )					-- Set the size
DermaButton.DoClick = function()				-- A custom function run when clicked ( note the . instead of : )
	for _, groupname in ipairs( RemovedGroupNames ) do
		net.Start( "totmapconfig_delete" )
		net.WriteString( groupname )
		net.SendToServer()
	end
	RemovedGroupNames = {}

	for _, group in ipairs( Groups ) do
		net.Start( "totmapconfig_save" )
		net.WriteString( group.name )
		net.WriteString( util.TableToJSON( group.data ) )
		net.SendToServer()
	end
end

	ApplyGroupState = function()
		local enabled = SelectedGroup ~= nil
		local has_maps = SelectedGroup ~= nil and #SelectedGroup.data.maps > 0

		for _, ctrl in ipairs( GatedControls ) do
			if IsValid( ctrl ) then ctrl:SetEnabled( enabled ) end
		end
		for _, ctrl in ipairs( MapRequiredControls ) do
			if IsValid( ctrl ) then ctrl:SetEnabled( has_maps ) end
		end

		if SelectedGroup then
			RandomWeapons:SetValue( SelectedGroup.data.random_weapons )
			RandomAmmo:SetValue( SelectedGroup.data.random_ammo )
		end

		RebuildWeaponTypeChoices()
		RebuildWeaponList()
		RebuildAddedWeaponList()
		RebuildAmmoList()
		RebuildAddedAmmoList()
		RebuildShopWeaponList()
		RebuildAddedShopWeaponList()
		RebuildMapWeaponSlots()
		RebuildMapAmmoSlots()
	end
	ApplyGroupState()

	TOT_MapConfigFrame = DermaPanel
end)
