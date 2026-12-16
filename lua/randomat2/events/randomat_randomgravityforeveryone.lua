local EVENT = {}

CreateConVar("randomat_randomgravityforeveryone_upper", 2.1, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The upper limit of potential random gravity", 1.5, 5)
CreateConVar("randomat_randomgravityforeveryone_lower", 0.1, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The lower limit of potential random gravity", 0.05, 0.5)

EVENT.Title = "Random Gravity for everyone!"
EVENT.ExtDescription = "Gives everyone individual random gravity levels"
EVENT.id = "randomgravityforeveryone"
EVENT.SingleUse = false
EVENT.Categories = {"fun","moderateimpact"}

function EVENT:Begin()
    local lower = GetConVar("randomat_randomgravityforeveryone_lower"):GetFloat()
    local upper = GetConVar("randomat_randomgravityforeveryone_upper"):GetFloat()
    -- For sanity
    if lower > upper then
        upper = lower + 1
    end

    for _, ply in ipairs(self:GetAlivePlayers(true)) do
        local newgravity = math.random(lower, upper)
		ply:SetGravity(newgravity)
    end
end

function EVENT:End()
    for _, ply in ipairs(player.GetAll()) do
        ply:SetGravity(1)
    end
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"upper", "lower"}) do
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