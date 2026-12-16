local EVENT = {}
EVENT.Title = "Incendiary Round"
EVENT.Description = "Bullets ignite whatever they hit"
EVENT.id = "incendiaryround"

EVENT.Categories = {"largeimpact"}

CreateConVar("randomat_incendiaryround_playerburntime", 2, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "How long in seconds players burn for when ignited", 0.25, 20)
CreateConVar("randomat_incendiaryround_nonplayerburntime", 10, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "How long in seconds things that aren't players burn for when ignited", 0.25, 20)

function EVENT:Begin()
	local playertmr = GetConVar("randomat_incendiaryround_playerburntime"):GetFloat()
	local nonplyrtmr = GetConVar("randomat_incendiaryround_nonplayerburntime"):GetFloat()

	self:AddHook("EntityTakeDamage", function(target, dmginfo)
	
		if not dmginfo:IsDamageType(DMG_BULLET) then return end --must be bullet damage
		
		local dmginflictor = dmginfo:GetInflictor()
		if WEPS.GetClass(dmginflictor) == "weapon_zm_improvised" then return end
		if WEPS.GetClass(dmginflictor) == "weapon_kil_crowbar" then return end
		if WEPS.GetClass(dmginflictor) == "weapon_kil_knife" then return end
		
		--once we get to here, the attack should ignite (assuming the attacker isn't a jester)
		if WEPS.GetClass(dmginflictor) ~= "weapon_zm_improvised" then
			local attacker = dmginfo:GetAttacker()
			if not IsPlayer(target) then
				target:Ignite(nonplyrtmr)
			elseif IsPlayer(attacker) and not Randomat:IsJesterTeam(attacker) then --jesters can't ignite players
				target:Ignite(playertmr)
			end
		end
	end)
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"playerburntime", "nonplayerburntime"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end

    
    return sliders
end

Randomat:register(EVENT)