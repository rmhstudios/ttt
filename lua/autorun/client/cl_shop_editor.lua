-- Shop Editor - Client Side
if engine.ActiveGamemode() ~= "terrortown" then return end
if not CLIENT then return end

local ShopEditorFrame = nil
local WeaponList = {}
local WeaponJSONShops = {}
local SelectedWeapon = nil
local SelectedRole = nil
local SelectedRoleFolder = nil

local function AddShopItem(weapon_class, role_id)
	local wep = weapons.GetStored(weapon_class)
	if not wep then return end

	wep.CanBuy = wep.CanBuy or {}
	if not table.HasValue(wep.CanBuy, role_id) then
		table.insert(wep.CanBuy, role_id)
	end

	local T = LANG and LANG.GetTranslation or function(s) return s end

	if not wep.EquipMenuData then
		local type_label = T("shop_edit_item_type") or "Item"
		if wep.Kind == WEAPON_PISTOL then type_label = T("shop_edit_type_secondary") or "Secondary Weapon"
		elseif wep.Kind == WEAPON_HEAVY then type_label = T("shop_edit_type_primary") or "Primary Weapon"
		elseif wep.Kind == WEAPON_NADE then type_label = T("shop_edit_type_grenade") or "Grenade"
		elseif wep.Kind == WEAPON_EQUIP1 or wep.Kind == WEAPON_EQUIP2 then type_label = T("shop_edit_type_equip") or "Equipment"
		end

		wep.EquipMenuData = {
			type = type_label,
			desc = wep.Purpose or wep.Description or T("shop_edit_no_desc") or "No description available."
		}
	end

	if not wep.Kind then wep.Kind = WEAPON_EQUIP1 end
	if not wep.Slot then wep.Slot = 7 end
	if not wep.PrintName then wep.PrintName = weapon_class end
end

net.Receive("updatedshoplist", function()
	local weapon_class = net.ReadString()
	local role_id = tonumber(net.ReadString())
	net.ReadBool() -- is_live, unused client-side
	AddShopItem(weapon_class, role_id)
end)

-- RMH (network): the whole saved shop list on join, a few messages instead of one per item
net.Receive("updatedshoplist_bulk", function()
	for _ = 1, net.ReadUInt(16) do
		local weapon_class = net.ReadString()
		local role_id = tonumber(net.ReadString())
		AddShopItem(weapon_class, role_id)
	end
end)

net.Receive("removedshoplist", function()
	local weapon_class = net.ReadString()
	local role_id = tonumber(net.ReadString())
	net.ReadBool()

	local wep = weapons.GetStored(weapon_class)
	if wep and wep.CanBuy then
		table.RemoveByValue(wep.CanBuy, role_id)
	end
end)

net.Receive("OpenShopEditor", function()
	WeaponList = net.ReadTable()
	WeaponJSONShops = net.ReadTable() or {}
	ShopEditor_OpenGUI()
end)

function ShopEditor_OpenGUI()
	local T = (LANG and LANG.GetTranslation) or function(s) return s end

	if IsValid(ShopEditorFrame) then ShopEditorFrame:Close() end

	ShopEditorFrame = vgui.Create("DFrame")
	ShopEditorFrame:SetSize(850, 600)
	ShopEditorFrame:Center()
	ShopEditorFrame:SetTitle(T("shop_edit_title") or "Weapon Shop Editor")
	ShopEditorFrame:SetDraggable(true)
	ShopEditorFrame:ShowCloseButton(true)
	ShopEditorFrame:MakePopup()
	ShopEditorFrame.Paint = function(s, w, h)
		draw.RoundedBox(0, 0, 0, w, h, Color(30, 30, 30, 255))
		surface.SetDrawColor(60, 60, 60, 255)
		surface.DrawOutlinedRect(0, 0, w, h)
		draw.RoundedBox(0, 0, 0, w, 24, Color(50, 50, 50, 255))
	end

	local TopBar = vgui.Create("DPanel", ShopEditorFrame)
	TopBar:Dock(TOP)
	TopBar:SetHeight(40)
	TopBar:DockMargin(5, 5, 5, 5)
	TopBar.Paint = function(s, w, h) draw.RoundedBox(4, 0, 0, w, h, Color(45, 45, 45, 255)) end

	local RoleLabel = vgui.Create("DLabel", TopBar)
	RoleLabel:SetText(T("shop_edit_select_role") or "SELECT ROLE:")
	RoleLabel:SetFont("DermaDefaultBold")
	RoleLabel:SetPos(15, 10)
	RoleLabel:SizeToContents()

	local RoleDropdown = vgui.Create("DComboBox", TopBar)
	RoleDropdown:SetPos(100, 8)
	RoleDropdown:SetSize(250, 24)
	RoleDropdown:SetValue(T("shop_edit_choose_role") or "Select a role to edit...")

	local InfoPanel = vgui.Create("DPanel", ShopEditorFrame)
	InfoPanel:Dock(RIGHT)
	InfoPanel:SetWidth(280)
	InfoPanel:DockMargin(5, 0, 5, 5)
	InfoPanel.Paint = function(s, w, h)
		draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 40, 255))
		surface.SetDrawColor(60, 60, 60, 255)
		surface.DrawOutlinedRect(0, 0, w, h)
	end

	local IconContainer = vgui.Create("DPanel", InfoPanel)
	IconContainer:SetSize(128, 128)
	IconContainer:SetPos(76, 30)
	IconContainer.Paint = function(s, w, h)
		draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 20, 255))
		surface.SetDrawColor(100, 100, 100, 255)
		surface.DrawOutlinedRect(0, 0, w, h)
	end

	local WepIcon = vgui.Create("DImage", IconContainer)
	WepIcon:SetSize(120, 120)
	WepIcon:SetPos(4, 4)
	WepIcon:SetImage("vgui/ttt/icon_nades")

	local NameLabel = vgui.Create("DLabel", InfoPanel)
	NameLabel:Dock(TOP)
	NameLabel:SetHeight(30)
	NameLabel:DockMargin(10, 170, 10, 0)
	NameLabel:SetText(T("shop_edit_select_wep") or "Select a weapon")
	NameLabel:SetFont("Trebuchet24")
	NameLabel:SetContentAlignment(5)

	local ClassLabel = vgui.Create("DLabel", InfoPanel)
	ClassLabel:Dock(TOP)
	ClassLabel:SetHeight(20)
	ClassLabel:DockMargin(10, 0, 10, 0)
	ClassLabel:SetFont("DermaDefault")
	ClassLabel:SetContentAlignment(5)
	ClassLabel:SetTextColor(Color(150, 150, 150))

	local StatusLabel = vgui.Create("DLabel", InfoPanel)
	StatusLabel:Dock(TOP)
	StatusLabel:SetHeight(20)
	StatusLabel:DockMargin(10, 20, 10, 0)
	StatusLabel:SetFont("DermaDefaultBold")
	StatusLabel:SetContentAlignment(5)

	local AddButton = vgui.Create("DButton", InfoPanel)
	AddButton:Dock(TOP)
	AddButton:SetHeight(35)
	AddButton:DockMargin(20, 30, 20, 0)
	AddButton:SetText(T("shop_edit_add") or "ADD TO SHOP")
	AddButton:SetFont("DermaDefaultBold")
	AddButton:SetTextColor(Color(255, 255, 255))
	AddButton:SetEnabled(false)

	local RemoveButton = vgui.Create("DButton", InfoPanel)
	RemoveButton:Dock(TOP)
	RemoveButton:SetHeight(35)
	RemoveButton:DockMargin(20, 10, 20, 0)
	RemoveButton:SetText(T("shop_edit_remove") or "REMOVE FROM SHOP")
	RemoveButton:SetFont("DermaDefaultBold")
	RemoveButton:SetTextColor(Color(255, 255, 255))
	RemoveButton:SetEnabled(false)

	local WeaponPanel = vgui.Create("DScrollPanel", ShopEditorFrame)
	WeaponPanel:Dock(FILL)
	WeaponPanel:DockMargin(5, 0, 0, 5)
	WeaponPanel.Paint = function(s, w, h) draw.RoundedBox(4, 0, 0, w, h, Color(25, 25, 25, 255)) end

	local WeaponGrid = vgui.Create("DGrid", WeaponPanel)
	WeaponGrid:SetCols(4)
	WeaponGrid:SetColWide(135)
	WeaponGrid:SetRowHeight(110)
	WeaponGrid:SetPos(10, 10)

	local function IsWeaponInRoleJSON(weapon_class, role_folder)
		return role_folder and WeaponJSONShops[role_folder] and table.HasValue(WeaponJSONShops[role_folder], weapon_class)
	end

	-- reads the weapon's live CanBuy table, not the stale scan snapshot from when the panel opened
	local function IsWeaponNative(weapon_class, role_id)
		if not role_id then return false end

		local wep = weapons.GetStored(weapon_class)
		if wep and wep.CanBuy and table.HasValue(wep.CanBuy, role_id) then
			return not IsWeaponInRoleJSON(weapon_class, SelectedRoleFolder)
		end

		return false
	end

	local function UpdateSidebar()
		if not SelectedWeapon then
			NameLabel:SetText("Select a weapon")
			ClassLabel:SetText("")
			StatusLabel:SetText("")
			WepIcon:SetImage("vgui/ttt/icon_nades")
			AddButton:SetEnabled(false)
			RemoveButton:SetEnabled(false)
			return
		end

		local wep_info = nil
		for _, w in ipairs(WeaponList) do if w.class == SelectedWeapon then wep_info = w break end end

		NameLabel:SetText(wep_info.name)
		ClassLabel:SetText(wep_info.class)

		local wep_table = weapons.GetStored(SelectedWeapon)
		WepIcon:SetImage(wep_table and wep_table.Icon or "vgui/ttt/icon_nades")

		if not SelectedRole then
			StatusLabel:SetText(T("shop_edit_status_help") or "Select a role to see status")
			StatusLabel:SetTextColor(Color(150, 150, 150))
			AddButton:SetEnabled(false)
			RemoveButton:SetEnabled(false)
			return
		end

		local is_custom = IsWeaponInRoleJSON(SelectedWeapon, SelectedRoleFolder)
		local is_native = IsWeaponNative(SelectedWeapon, SelectedRole)

		if is_custom then
			StatusLabel:SetText(T("shop_edit_status_custom") or "STATUS: CUSTOM (In JSON)")
			StatusLabel:SetTextColor(Color(50, 255, 50))
			AddButton:SetEnabled(false)
			RemoveButton:SetEnabled(true)
		elseif is_native then
			StatusLabel:SetText(T("shop_edit_status_native") or "STATUS: NATIVE (Hardcoded)")
			StatusLabel:SetTextColor(Color(255, 200, 0))
			AddButton:SetEnabled(false)
			RemoveButton:SetEnabled(false)
		else
			StatusLabel:SetText(T("shop_edit_status_none") or "STATUS: NOT IN SHOP")
			StatusLabel:SetTextColor(Color(200, 200, 200))
			AddButton:SetEnabled(true)
			RemoveButton:SetEnabled(false)
		end
	end

	local function RebuildGrid()
		WeaponGrid:Clear()
		SelectedWeapon = nil
		UpdateSidebar()

		for _, weapon in ipairs(WeaponList) do
			if IsWeaponNative(weapon.class, SelectedRole) then continue end

			local WeaponButton = vgui.Create("DButton")
			WeaponButton:SetText("")
			WeaponButton:SetSize(125, 100)

			local wep_table = weapons.GetStored(weapon.class)
			local icon_mat = Material((wep_table and wep_table.Icon) or "vgui/ttt/icon_nades")

			WeaponButton.Paint = function(self, w, h)
				local is_in_json = IsWeaponInRoleJSON(weapon.class, SelectedRoleFolder)
				local is_selected = SelectedWeapon == weapon.class

				draw.RoundedBox(4, 0, 0, w, h, is_selected and Color(70, 70, 70, 255) or Color(50, 50, 50, 255))

				if icon_mat then
					surface.SetMaterial(icon_mat)
					surface.SetDrawColor(255, 255, 255, is_selected and 255 or 200)
					surface.DrawTexturedRect(32, 10, 64, 64)
				end

				if is_selected then
					surface.SetDrawColor(255, 255, 255, 255)
					surface.DrawOutlinedRect(0, 0, w, h)
					surface.DrawOutlinedRect(1, 1, w - 2, h - 2)
				elseif is_in_json then
					surface.SetDrawColor(0, 255, 0, 150)
					surface.DrawOutlinedRect(0, 0, w, h)
				else
					surface.SetDrawColor(80, 80, 80, 255)
					surface.DrawOutlinedRect(0, 0, w, h)
				end

				local name = weapon.name
				if #name > 15 then name = string.sub(name, 1, 12) .. "..." end
				draw.SimpleText(name, "DermaDefaultBold", w / 2, h - 15, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			WeaponButton.DoClick = function()
				SelectedWeapon = weapon.class
				UpdateSidebar()
			end

			WeaponGrid:AddItem(WeaponButton)
		end
	end

	for _, role_data in ipairs(SHOP_EDITOR_ROLES) do
		RoleDropdown:AddChoice(role_data.name, {id = role_data.id, folder = role_data.folder})
	end

	RoleDropdown.OnSelect = function(self, index, value, data)
		SelectedRole = data.id
		SelectedRoleFolder = data.folder
		RebuildGrid()
	end

	AddButton.DoClick = function()
		if not (SelectedWeapon and SelectedRoleFolder) then return end

		net.Start("ShopEditor_AddWeapon")
		net.WriteString(SelectedWeapon)
		net.WriteString(SelectedRoleFolder)
		net.SendToServer()

		WeaponJSONShops[SelectedRoleFolder] = WeaponJSONShops[SelectedRoleFolder] or {}
		table.insert(WeaponJSONShops[SelectedRoleFolder], SelectedWeapon)

		chat.AddText(Color(0, 255, 0), "[Shop Editor] ", Color(255, 255, 255), "Added " .. SelectedWeapon .. " to " .. SelectedRoleFolder)
		UpdateSidebar()
	end

	RemoveButton.DoClick = function()
		if not (SelectedWeapon and SelectedRoleFolder) then return end

		net.Start("ShopEditor_RemoveWeapon")
		net.WriteString(SelectedWeapon)
		net.WriteString(SelectedRoleFolder)
		net.SendToServer()

		if WeaponJSONShops[SelectedRoleFolder] then
			table.RemoveByValue(WeaponJSONShops[SelectedRoleFolder], SelectedWeapon)
		end

		chat.AddText(Color(255, 100, 100), "[Shop Editor] ", Color(255, 255, 255), "Removed " .. SelectedWeapon .. " from " .. SelectedRoleFolder)
		UpdateSidebar()
	end

	AddButton.Paint = function(s, w, h)
		draw.RoundedBox(4, 0, 0, w, h, s:IsEnabled() and (s:IsHovered() and Color(70, 180, 70) or Color(50, 150, 50)) or Color(80, 80, 80))
	end
	RemoveButton.Paint = function(s, w, h)
		draw.RoundedBox(4, 0, 0, w, h, s:IsEnabled() and (s:IsHovered() and Color(220, 70, 70) or Color(180, 50, 50)) or Color(80, 80, 80))
	end

	RebuildGrid()
end
