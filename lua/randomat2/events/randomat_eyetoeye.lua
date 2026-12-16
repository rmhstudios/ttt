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
        if IsValid(weap) then
            weap.AllowDrop = false
            weap.RMHRdmtEyeToEye = true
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
        -- RMH: no per-tick table allocation
        for _, v in player.Iterator() do
            local active_weapon = v:Alive() and v:GetActiveWeapon()
            if IsValid(active_weapon) and active_weapon.Primary and (active_weapon.Primary.ClipSize or -1) > 0 then
                active_weapon:SetClip1(active_weapon.Primary.ClipSize)
            end
        end
    end)
end

-- RMH: End() also runs for every event at round prep. Only act if this event actually ran, only give the
-- default weapons to alive players, and only make the event's own rifle droppable again (it used to set
-- AllowDrop on whatever weapon was active, e.g. the crowbar).
function EVENT:End(is_active)
    if not is_active then return end
    for _, ply in player.Iterator() do
        if ply:Alive() and not ply:IsSpec() then
            ply:Give("weapon_ttt_unarmed")
            ply:Give("weapon_zm_carry")
            ply:Give("weapon_zm_improvised")
        end
        for _, weap in ipairs(ply:GetWeapons()) do
            if IsValid(weap) and weap.RMHRdmtEyeToEye then
                weap.AllowDrop = true
                weap.RMHRdmtEyeToEye = nil
            end
        end
    end
end

function EVENT:Condition()
    return Randomat:CanEventRun(bullseyeevent) --can only run if bullseye can
end


Randomat:register(EVENT)