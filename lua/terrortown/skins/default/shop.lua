-- Town of Terror - Default Shop Skin (CLIENT) - mirrors vanilla's TraitorMenuPopup, reuses vanilla's RADAR/DISGUISE/TRADIO/transfer menus

if not CLIENT then return end

local function GetTranslation(...) return LANG.GetTranslation(...) end
local function GetPTranslation(...) return LANG.GetParamTranslation(...) end
local function SafeTranslate(...) return LANG.TryTranslation(...) end
local lower = string.lower

local equipment_sorting = CreateClientConVar("ttt_equipment_sorting", "default", true)
local equipment_ascending = CreateClientConVar("ttt_equipment_ascending", "1", true)
local equipment_hide_unbuyable = CreateClientConVar("ttt_equipment_hide_unbuyable", "0", true)

local function ItemIsWeapon(item) return not tonumber(item.id) end
local function CanCarryWeapon(item) return LocalPlayer():CanCarryType(item.kind) end

local function CanOrder(item, owned_ids)
	local ply = LocalPlayer()
	if ply:GetCredits() <= 0 then return false end
	if table.HasValue(owned_ids, item.id) then return false end

	if ItemIsWeapon(item) then
		if not CanCarryWeapon(item) then return false end
	elseif ply:HasEquipmentItem(tonumber(item.id)) then
		return false
	end

	if item.limited and ply:HasBought(tostring(item.id)) then return false end

	return true
end

local function GetOwnedEquipment()
	local owned_ids = {}
	for _, wep in ipairs(LocalPlayer():GetWeapons()) do
		if IsValid(wep) and wep:IsEquipment() then
			table.insert(owned_ids, wep:GetClass())
		end
	end
	return #owned_ids > 0 and owned_ids or nil
end

local color_bad = Color(220, 60, 60, 255)
local color_good = Color(0, 200, 0, 255)

local function PreqLabels(parent, x, y)
	local tbl = {}

	tbl.credits = vgui.Create("DLabel", parent)
	tbl.credits:SetTooltip(GetTranslation("equip_help_cost"))
	tbl.credits:SetPos(x, y)
	tbl.credits.Check = function(s, sel)
		local credits = LocalPlayer():GetCredits()
		return credits > 0, GetPTranslation("equip_cost", {num = credits})
	end

	tbl.owned = vgui.Create("DLabel", parent)
	tbl.owned:SetTooltip(GetTranslation("equip_help_carry"))
	tbl.owned:CopyPos(tbl.credits)
	tbl.owned:MoveBelow(tbl.credits, y)
	tbl.owned.Check = function(s, sel)
		if ItemIsWeapon(sel) and not CanCarryWeapon(sel) then
			return false, GetPTranslation("equip_carry_slot", {slot = sel.slot})
		elseif not ItemIsWeapon(sel) and LocalPlayer():HasEquipmentItem(sel.id) then
			return false, GetTranslation("equip_carry_own")
		else
			return true, GetTranslation("equip_carry")
		end
	end

	tbl.bought = vgui.Create("DLabel", parent)
	tbl.bought:SetTooltip(GetTranslation("equip_help_stock"))
	tbl.bought:CopyPos(tbl.owned)
	tbl.bought:MoveBelow(tbl.owned, y)
	tbl.bought.Check = function(s, sel)
		if sel.limited and LocalPlayer():HasBought(tostring(sel.id)) then
			return false, GetTranslation("equip_stock_deny")
		else
			return true, GetTranslation("equip_stock_ok")
		end
	end

	for _, pnl in pairs(tbl) do
		pnl:SetFont("TabLarge")
	end

	return function(selected)
		local allow = true
		for _, pnl in pairs(tbl) do
			local result, text = pnl:Check(selected)
			pnl:SetTextColor(result and color_good or color_bad)
			pnl:SetText(text)
			pnl:SizeToContents()
			allow = allow and result
		end
		return allow
	end
end

local sort_funcs = {
	default = {
		name = "equip_sort_default",
		func = function(a, b)
			local aItem, bItem = not ItemIsWeapon(a), not ItemIsWeapon(b)
			if aItem or bItem then
				if aItem and bItem then return a.id < b.id end
				return aItem
			end
			return lower(SafeTranslate(a.name)) < lower(SafeTranslate(b.name))
		end
	},
	name = {
		name = "equip_spec_name",
		func = function(a, b) return lower(SafeTranslate(a.name)) < lower(SafeTranslate(b.name)) end
	},
	slot = {
		name = "equip_sort_slot",
		func = function(a, b)
			local aSlot, bSlot = a.slot or 0, b.slot or 0
			if aSlot == 0 and bSlot == 0 then return a.id < b.id end
			if aSlot == bSlot then return lower(SafeTranslate(a.name)) < lower(SafeTranslate(b.name)) end
			return aSlot < bSlot
		end
	}
}

local function SortEquipmentPanels(pnls)
	local sort_func = sort_funcs[equipment_sorting:GetString() or "default"].func
	local ascending = equipment_ascending:GetBool()
	local hide_unbuyable = equipment_hide_unbuyable:GetBool()
	local owned_ids = hide_unbuyable and GetOwnedEquipment()

	table.sort(pnls, function(a, b)
		local aItem, bItem = a.item, b.item

		if hide_unbuyable then
			local aBuyable, bBuyable = CanOrder(aItem, owned_ids), CanOrder(bItem, owned_ids)
			if aBuyable ~= bBuyable then return aBuyable end
		end

		local ret = sort_func(aItem, bItem)
		if not ascending and aItem.id ~= bItem.id then ret = not ret end
		return ret
	end)
end

local ListPanel = nil
local function ReSortEquipment()
	if not IsValid(ListPanel) then return end
	SortEquipmentPanels(ListPanel:GetItems())
	ListPanel:InvalidateLayout()
end
hook.Add("TTTLanguageChanged", "TOT_ReSortEquipment", ReSortEquipment)
cvars.AddChangeCallback("ttt_equipment_sorting", ReSortEquipment, "TOT_ReSortEquipment_1")
cvars.AddChangeCallback("ttt_equipment_ascending", ReSortEquipment, "TOT_ReSortEquipment_2")

local color_darkened = Color(255, 255, 255, 80)

local function GetShopTitle(role)
	local role_data = GetTOTRole(role)
	local role_name = role_data and role_data.name
		or (role == ROLE_TRAITOR and "Traitor")
		or (role == ROLE_DETECTIVE and "Detective")
		or GetTranslation("equip_title")

	return role_name .. " - TOT Shop"
end

local function GetSlotColor(role)
	local role_data = GetTOTRole(role)
	if role_data then return role_data.color end
	if role == ROLE_TRAITOR then return Color(180, 50, 40, 255) end
	if role == ROLE_DETECTIVE then return Color(50, 60, 180, 255) end
	return COLOR_GREY
end

local fieldstbl = {"name", "type", "desc"}

TOT_RegisterShopSkin("default", function(ply)
	local credits = ply:GetCredits()
	local can_order = credits > 0

	local dframe = vgui.Create("DFrame")
	local w, h = 570, 412
	dframe:SetSize(w, h)
	dframe:Center()
	dframe:SetTitle(GetShopTitle(ply:GetRole()))
	dframe:SetVisible(true)
	dframe:ShowCloseButton(true)
	dframe:SetMouseInputEnabled(true)
	dframe:SetDeleteOnClose(true)

	local m = 5

	local dsheet = vgui.Create("DPropertySheet", dframe)

	local oldfunc = dsheet.SetActiveTab
	dsheet.SetActiveTab = function(self, new)
		if self.m_pActiveTab ~= new and self.OnTabChanged then
			self:OnTabChanged(self.m_pActiveTab, new)
		end
		oldfunc(self, new)
	end

	dsheet:SetPos(0, 0)
	dsheet:StretchToParent(m, m + 25, m, m)
	local padding = dsheet:GetPadding()

	local dequip = vgui.Create("DPanel", dsheet)
	dequip:SetPaintBackground(false)
	dequip:StretchToParent(padding, padding, padding, padding)

	local sw, sh = 195, 16

	local dsort = vgui.Create("DPanel", dequip)
	dsort:SetPos(m, 0)
	dsort:SetSize(sw, sh)
	dsort:SetPaintBackground(false)

	local dsortlbl = vgui.Create("DLabel", dsort)
	dsortlbl:SetFont("DermaDefaultBold")
	dsortlbl:SetText(GetTranslation("sb_sortby"))
	dsortlbl:SizeToContentsX()
	dsortlbl:SetTall(sh)
	dsortlbl:SetColor(COLOR_WHITE)

	local dsorttype = vgui.Create("DComboBox", dsort)
	dsorttype:MoveRightOf(dsortlbl, m)
	dsorttype:SetSize(dsort:GetWide() - dsortlbl:GetWide() - sh - m, sh)

	for key, data in pairs(sort_funcs) do
		dsorttype:AddChoice(GetTranslation(data.name), key, lower(equipment_sorting:GetString()) == key)
	end

	dsorttype.OnSelect = function(s, idx, val, data) equipment_sorting:SetString(data) end

	local dsortasc = vgui.Create("DButton", dsort)
	dsortasc:SetSize(sh, sh)
	dsortasc:MoveRightOf(dsorttype)
	dsortasc:SetText("")
	dsortasc.Paint = function(s, pw, ph)
		derma.SkinHook("Paint", equipment_ascending:GetBool() and "ButtonUp" or "ButtonDown", s, pw, ph)
	end
	dsortasc.DoClick = function(s) equipment_ascending:SetBool(not equipment_ascending:GetBool()) end

	local owned_ids = GetOwnedEquipment()
	local dlistw = 216

	local dlist = vgui.Create("EquipSelect", dequip)
	dlist:MoveBelow(dsort)
	dlist:SetSize(dlistw, h - sh - 75)
	dlist:EnableVerticalScrollbar()
	dlist:EnableHorizontal(true)
	dlist:SetPadding(4)

	ListPanel = dlist

	local items = GetEquipmentForRole(ply:GetRole()) or {} -- RMH: nil for roles without a shop list

	local shop_role_name = TOT_ShopRoleNameLower and TOT_ShopRoleNameLower(ply:GetRole())

	if TOT_IsShopWeaponAllowed or TOT_IsRandomShopAllowedForRole then
		local filtered = {}
		for _, item in pairs(items) do
			local allowed = not ItemIsWeapon(item)
				or ((not TOT_IsShopWeaponAllowed or TOT_IsShopWeaponAllowed(item.id))
					and (not TOT_IsRandomShopAllowedForRole or TOT_IsRandomShopAllowedForRole(shop_role_name, item.id)))

			if allowed then table.insert(filtered, item) end
		end
		items = filtered
	end

	for _, item in pairs(items) do
		local ic = nil

		if item.material then
			if item.custom then
				ic = vgui.Create("LayeredIcon", dlist)

				local marker = vgui.Create("DImage")
				marker:SetImage("vgui/ttt/custom_marker")
				marker.PerformLayout = function(s)
					s:AlignBottom(2)
					s:AlignRight(2)
					s:SetSize(16, 16)
				end
				marker:SetTooltip(GetTranslation("equip_custom"))

				ic:AddLayer(marker)
				ic:EnableMousePassthrough(marker)
			elseif not ItemIsWeapon(item) then
				ic = vgui.Create("SimpleIcon", dlist)
			else
				ic = vgui.Create("LayeredIcon", dlist)
			end

			if ItemIsWeapon(item) then
				local slot = vgui.Create("SimpleIconLabelled")
				slot:SetIcon("vgui/ttt/slotcap")
				slot:SetIconColor(GetSlotColor(ply:GetRole()) or COLOR_GREY)
				slot:SetIconSize(16)
				slot:SetIconText(item.slot)
				slot:SetIconProperties(COLOR_WHITE, "DefaultBold", {opacity = 220, offset = 1}, {10, 8})

				ic:AddLayer(slot)
				ic:EnableMousePassthrough(slot)
			end

			ic:SetIconSize(64)
			ic:SetIcon(item.material)
		elseif item.model then
			ic = vgui.Create("SpawnIcon", dlist)
			ic:SetModel(item.model)
		else
			-- RMH: still list the item (generic icon) instead of erroring on ic.item below
			ic = vgui.Create("SimpleIcon", dlist)
			ic:SetIconSize(64)
			ic:SetIcon("vgui/ttt/icon_id")
		end

		ic.item = item
		ic:SetTooltip(SafeTranslate(item.name) .. " (" .. SafeTranslate(item.type) .. ")")

		if not CanOrder(item, owned_ids) then
			ic:SetIconColor(color_darkened)
		end

		dlist:AddPanel(ic)
	end

	SortEquipmentPanels(dlist:GetItems())

	local bw, bh = 100, 25
	local dih = h - bh - m * 5
	local diw = w - dlistw - m * 6 - 2

	local dinfobg = vgui.Create("DPanel", dequip)
	dinfobg:SetPaintBackground(false)
	dinfobg:SetSize(diw, dih)
	dinfobg:SetPos(dlistw + m, 0)

	local dinfo = vgui.Create("ColoredBox", dinfobg)
	dinfo:SetColor(Color(90, 90, 95))
	dinfo:SetPos(0, 0)
	dinfo:StretchToParent(0, 0, 0, dih - 135)

	local dfields = {}
	for _, k in ipairs(fieldstbl) do
		dfields[k] = vgui.Create("DLabel", dinfo)
		dfields[k]:SetTooltip(GetTranslation("equip_spec_" .. k))
		dfields[k]:SetPos(m * 3, m * 2)
	end

	dfields.name:SetFont("TabLarge")
	dfields.type:SetFont("DermaDefault")
	dfields.type:MoveBelow(dfields.name)
	dfields.desc:SetFont("DermaDefaultBold")
	dfields.desc:SetContentAlignment(7)
	dfields.desc:MoveBelow(dfields.type, 1)

	local dhelp = vgui.Create("ColoredBox", dinfobg)
	dhelp:SetColor(Color(90, 90, 95))
	dhelp:SetSize(diw, dih - 205)
	dhelp:MoveBelow(dinfo, m)

	local update_preqs = PreqLabels(dhelp, m * 3, m * 2)
	dhelp:SizeToContents()

	local dconfirm = vgui.Create("DButton", dinfobg)
	dconfirm:SetPos(0, dih - bh * 2)
	dconfirm:SetSize(bw, bh)
	dconfirm:SetEnabled(false)
	dconfirm:SetText(GetTranslation("equip_confirm"))

	dsheet:AddSheet(GetTranslation("equip_tabtitle"), dequip, "icon16/bomb.png", false, false, GetTranslation("equip_tooltip_main"))

	if ply:HasEquipmentItem(EQUIP_RADAR) then
		local dradar = RADAR.CreateMenu(dsheet, dframe)
		dsheet:AddSheet(GetTranslation("radar_name"), dradar, "icon16/magnifier.png", false, false, GetTranslation("equip_tooltip_radar"))
	end

	if ply:HasEquipmentItem(EQUIP_DISGUISE) then
		local ddisguise = DISGUISE.CreateMenu(dsheet)
		dsheet:AddSheet(GetTranslation("disg_name"), ddisguise, "icon16/user.png", false, false, GetTranslation("equip_tooltip_disguise"))
	end

	if IsValid(ply.radio) or ply:HasWeapon("weapon_ttt_radio") then
		local dradio = TRADIO.CreateMenu(dsheet)
		dsheet:AddSheet(GetTranslation("radio_name"), dradio, "icon16/transmit.png", false, false, GetTranslation("equip_tooltip_radio"))
	end

	if credits > 0 then
		local dtransfer = CreateTransferMenu(dsheet)
		dsheet:AddSheet(GetTranslation("xfer_name"), dtransfer, "icon16/group_gear.png", false, false, GetTranslation("equip_tooltip_xfer"))
	end

	hook.Run("TTTEquipmentTabs", dsheet)

	dlist.OnActivePanelChanged = function(self, _, new)
		for k, v in pairs(new.item) do
			if dfields[k] then
				dfields[k]:SetText(SafeTranslate(v))
				dfields[k]:SizeToContents()
			end
		end

		dfields.desc:SetTall(70)

		can_order = update_preqs(new.item)
		dconfirm:SetEnabled(can_order)
	end

	if dlist:GetItems()[1] then dlist:SelectPanel(dlist:GetItems()[1]) end -- RMH: empty shop

	dconfirm.DoClick = function()
		local pnl = dlist.SelectedPanel
		if not pnl or not pnl.item then return end
		RunConsoleCommand("ttt_order_equipment", pnl.item.id)
		dframe:Close()
	end

	dsheet.OnTabChanged = function(s, old, new)
		if not IsValid(new) then return end
		if new:GetPanel() == dequip then
			can_order = update_preqs(dlist.SelectedPanel.item)
			dconfirm:SetEnabled(can_order)
		end
	end

	local dcancel = vgui.Create("DButton", dframe)
	dcancel:SetPos(w - 13 - bw, h - bh - 16)
	dcancel:SetSize(bw, bh)
	dcancel:SetEnabled(true)
	dcancel:SetText(GetTranslation("close"))
	dcancel.DoClick = function() dframe:Close() end

	dframe:MakePopup()
	dframe:SetKeyboardInputEnabled(false)

	return dframe
end)
