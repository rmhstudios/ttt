-- Town of Terror - List Available Skins (CLIENT)

if not CLIENT then return end

local function ListRegistry(convar_name, registry)
	local names = {}
	for name in pairs(registry) do table.insert(names, name) end
	table.sort(names)
	print(convar_name .. ": " .. table.concat(names, ", "))
end

concommand.Add("tot_listskins", function()
	ListRegistry("tot_hud", TOT_HUD_SKINS)
	ListRegistry("tot_shop_skin", TOT_SHOP_SKINS)
	ListRegistry("tot_scoreboard_skin", TOT_SCOREBOARD_SKINS)
	ListRegistry("tot_scoreboard_panel", TOT_SCOREBOARDPANEL_SKINS)
	ListRegistry("tot_wepswitch", TOT_WEPSWITCH_SKINS)
	ListRegistry("tot_scoremenu", TOT_SCOREMENU_SKINS)
	ListRegistry("tot_pickuphistory", TOT_PICKUPHISTORY_SKINS)
	ListRegistry("tot_spechud", TOT_SPECHUD_SKINS)
	ListRegistry("tot_radar", TOT_RADAR_SKINS)
	ListRegistry("tot_targetid", TOT_TARGETID_SKINS)
	ListRegistry("tot_rolefx", TOT_ROLEFX_SKINS) -- RMH: was missing from the list
end)
