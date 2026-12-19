-- Shop Editor - Shared File
if engine.ActiveGamemode() ~= "terrortown" then return end

if SERVER then
	util.AddNetworkString("OpenShopEditor")
	util.AddNetworkString("updatedshoplist")
	util.AddNetworkString("updatedshoplist_bulk")
	util.AddNetworkString("ShopEditor_AddWeapon")
	util.AddNetworkString("ShopEditor_RemoveWeapon")
	util.AddNetworkString("ShopEditor_SendWeapons")
	util.AddNetworkString("removedshoplist")
end

-- deferred since this loads before the gamemode sets ROLE_TRAITOR/ROLE_DETECTIVE, so nothing bakes in a nil id
SHOP_EDITOR_ROLES = {}

hook.Add("Initialize", "TOT_ShopEditorRoles", function()
	timer.Simple(0, function()
		table.insert(SHOP_EDITOR_ROLES, {id = ROLE_TRAITOR, name = "Traitor", folder = "traitor"})
		table.insert(SHOP_EDITOR_ROLES, {id = ROLE_DETECTIVE, name = "Detective", folder = "detective"})

		for role_id, role_data in pairs(TOT_ROLES or {}) do -- RMH: nil-safe when ToT roles are not loaded
			if type(role_id) == "number" and role_data.has_shop then
				table.insert(SHOP_EDITOR_ROLES, {id = role_data.id, name = role_data.name, folder = role_data.name_lower})
			end
		end
	end)
end)

SHOP_EDITOR_BASES = {
	"weapon_tttbase",
	"weapon_tttbasegrenade",
	"weapon_tot_base",
	"weapon_tot_basegrenade"
}
