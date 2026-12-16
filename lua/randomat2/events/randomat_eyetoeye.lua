local EVENT = {}

EVENT.Title = "Eye to Eye"
EVENT.Description = "Scouts and headshots only!"
EVENT.id = "eyetoeye"
EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE
EVENT.Categories = {"gamemode", "item", "largeimpact"}

local bullseyeevent = "bullseye"


function EVENT:Begin()

	Randomat:SilentTriggerEvent(bullseyeevent) --headshots only
    local alive_players = self:GetAlivePlayers(true)

    --replace all their weapons with the rifle

    for _, p in ipairs(alive_players) do
        p:StripWeapons()
        local weap = p:Give("weapon_zm_rifle")
        if weap then
            weap.AllowDrop = false
        end
    end
   
    self:AddHook("PlayerCanPickupWeapon", function(ply, wep)
        return false
    end)

    self:AddHook("TTTCanOrderEquipment", function(ply, id, is_item)
        if not IsValid(ply) then return end
        if not is_item then
            ply:ChatPrint("You can only buy passive items during '" .. Randomat:GetEventTitle(EVENT) .. "'!\nYour purchase has been refunded.")
            return false
        end
    end)

    self:AddHook("Think", function()
        for _, v in ipairs(self:GetAlivePlayers()) do
            local active_weapon = v:GetActiveWeapon()
            if IsValid(active_weapon) then
                active_weapon:SetClip1(active_weapon.Primary.ClipSize)
            end
        end
    end)
end

function EVENT:End()
    for _, ply in ipairs(player.GetAll()) do
        ply:Give("weapon_ttt_unarmed")
        ply:Give("weapon_zm_carry")
        ply:Give("weapon_zm_improvised")
        local weap = ply:GetActiveWeapon()
        if weap then
            weap.AllowDrop = true
        end
    end
end

function EVENT:Condition()
    return Randomat:CanEventRun(bullseyeevent) --can only run if bullseye can
end


Randomat:register(EVENT)