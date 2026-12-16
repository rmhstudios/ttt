local EVENT = {}
EVENT.Title = "Give Piece a Chance"
EVENT.Description = "Primary weapons are disabled; use your sidearm instead"
EVENT.id = "givepieceachance"

EVENT.Categories = {"item","largeimpact"}

-- Declares this randomat a 'Weapon Override' randomat, meaning it cannot trigger if another Weapon Override randomat has triggered in the round
EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE

function EVENT:Begin()

    for _, ply in ipairs(self:GetAlivePlayers()) do
        self:HandleWeaponAddAndSelect(ply, function(active_class, active_kind)
            for _, wep in ipairs(ply:GetWeapons()) do
                if wep.Kind == WEAPON_HEAVY then
                    ply:StripWeapon(wep:GetClass())
                end
            end

            -- Reset FOV to unscope weapons if they were possibly scoped in
            if active_kind == WEAPON_HEAVY then
                ply:SetFOV(0, 0.2)
            end
        end)
    end

    -- Remove all primary weapons from map
    for _, ent in pairs(ents.GetAll()) do
        if (ent.Kind == WEAPON_HEAVY) and ent.AutoSpawnable then
            ent:Remove()
        end
    end
end


Randomat:register(EVENT)