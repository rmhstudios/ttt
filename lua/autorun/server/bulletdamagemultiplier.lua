AddCSLuaFile()

-- Create the convar for bullet damage multiplier
CreateConVar("playerbulletdamagescale", 1, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Global player-inflicted bullet damage multiplier")

hook.Add("EntityTakeDamage", "PlayerBulletDamageScale", function(ent, dmginfo)
    if dmginfo:IsBulletDamage() then
        local attacker = dmginfo:GetAttacker()
        if IsValid(attacker) and attacker:IsPlayer() then
            -- Get the multiplier value from the convar
            local multiplier = GetConVar("playerbulletdamagescale"):GetFloat()
            dmginfo:ScaleDamage(multiplier)
        end
    end
end)