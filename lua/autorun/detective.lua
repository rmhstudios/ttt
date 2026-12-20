--[[
-- Creator: Peter
-- Created for: Next Generation Gaming TTT
-- Website: http://ng-gaming.net/
-- Credits to: Creator of the model, myself, Facepunch forums
-- Original: http://www.garrysmod.org/downloads/?a=view&id=94580
-- Purpose: Change default Detective model in TTT to a cop.
]]--

local function AddPlayerModel( name, model )

    list.Set( "PlayerOptionsModel", name, model )
    player_manager.AddValidModel( name, model )
    
end

AddPlayerModel( "Cop", "models/player/elispolice/police.mdl" )
-- RMH: register first-person hands for the cop model. Without this player_manager falls back to the
-- gloved citizen arms; the cop has bare (white) hands, so use the citizen arms without the glove bodygroup.
player_manager.AddValidHands( "Cop", "models/weapons/c_arms_citizen.mdl", 0, "0000000" )

if (SERVER) then
	resource.AddFile( "models/player/elispolice/police.mdl" )
	resource.AddFile( "models/elispolice/police.mdl" )
	resource.AddFile( "materials/vgui/entities/npc_epoliceally.vmt" )
	resource.AddFile( "materials/vgui/entities/npc_epoliceenemy.vmt" )
	resource.AddFile( "materials/vgui/entities/npc_epoliceenemy.vtf" )
	resource.AddFile( "materials/models/player/elis/po/cleaner_face_e.vmt" )
	resource.AddFile( "materials/models/player/elis/po/cleaner_face_e.vtf" )
	resource.AddFile( "materials/models/player/elis/po/cleaner_face_e_n.vtf" )
	resource.AddFile( "materials/models/player/elis/po/estuche.vmt" )
	resource.AddFile( "materials/models/player/elis/po/estuche.vtf" )
	resource.AddFile( "materials/models/player/elis/po/hand_white_a.vmt" )
	resource.AddFile( "materials/models/player/elis/po/hand_white_a.vtf" )
	resource.AddFile( "materials/models/player/elis/po/hand_white_a_n.vtf" )
	resource.AddFile( "materials/models/player/elis/po/nypd_body_a_coat.vmt" )
	resource.AddFile( "materials/models/player/elis/po/nypd_body_a_coat.vtf" )
	resource.AddFile( "materials/models/player/elis/po/nypd_body_a_coat_n.vtf" )
	resource.AddFile( "materials/models/player/elis/po/nypd_legs_a.vmt" )
	resource.AddFile( "materials/models/player/elis/po/nypd_legs_a.vtf" )
	resource.AddFile( "materials/models/player/elis/po/nypd_legs_a_n.vtf" )
end

-- RMH: server only (the shared autorun also ran SetModel client-side on every player, fighting the networked model)
hook.Add("TTTBeginRound", "BeginRoundDetectiveSkin", function()
    if not SERVER then return end
    -- RMH: the player model picker (lua/rmhttt/sv_playermodels.lua) dresses detectives, with rmh_pm_detective
    if RMHTTT and RMHTTT.PlayerModels and RMHTTT.PlayerModels.Apply then return end
    for k,v in player.Iterator() do
        if v:IsActiveDetective() then
            v:SetModel("models/player/elispolice/police.mdl")
            v:SetupHands() -- RMH: rebuild the viewmodel hands for the new playermodel (they kept the spawn model's arms)
        end
    end
end)