local EVENT = {}

CreateConVar("randomat_toomuchtongue_newbarnacletimer", 5, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Time between being given new barnacles", 1, 25)

EVENT.Title = "Too Much Tongue"
EVENT.Description = "Traitors get an unlimited supply of barnacles"
EVENT.id = "toomuchtongue"

EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE
EVENT.Categories = {"biased_traitor","biased","item","moderateimpact"}

local weaponid = "weapon_ttt_barnacle"

function EVENT:Begin()

    timer.Create("RandomatNewBarnacleTimer", GetConVar("randomat_toomuchtongue_newbarnacletimer"):GetInt(), 0, function()
        for _, ply in ipairs(self:GetAlivePlayers()) do
            
            if Randomat:IsTraitorTeam(ply) and not ply:HasWeapon(weaponid) then
                ply:Give(weaponid)
            end
        end
    end)
end

function EVENT:End()
    timer.Remove("RandomatNewBarnacleTimer")
end

function EVENT:Condition()
        if weapons.Get("weapon_ttt_barnacle") then
			return true
		else
			return false
		end
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"newbarnacletimer"}) do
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