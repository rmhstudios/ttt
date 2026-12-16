AddCSLuaFile()

-- Create the convar for bullet damage multiplier
local scaleCvar = CreateConVar("playerbulletdamagescale", 1, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Global player-inflicted bullet damage multiplier")

hook.Add("EntityTakeDamage", "PlayerBulletDamageScale", function(ent, dmginfo)
    if dmginfo:IsBulletDamage() then
        local attacker = dmginfo:GetAttacker()
        if IsValid(attacker) and attacker:IsPlayer() then
            -- RMH: cached convar object (was a GetConVar lookup per damage event); no-op at the default 1
            local multiplier = scaleCvar:GetFloat()
            if multiplier == 1 then return end
            dmginfo:ScaleDamage(multiplier)
        end
    end
end)