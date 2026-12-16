local EVENT = {}
EVENT.Title = "Funny Doors"
EVENT.Description = "Doors have minds of their own"
EVENT.id = "funnydoors"
EVENT.SingleUse = true

CreateConVar("randomat_funnydoors_mindelay", 1.5, FCVAR_ARCHIVE, "Minimum time for each phase", 1, 30)
CreateConVar("randomat_funnydoors_maxdelay", 7, FCVAR_ARCHIVE, "Maximum time for each phase", 1, 30)

EVENT.Categories = {"fun", "smallimpact"}

local MathAbs = math.abs
local MathRandom = math.random

local function GetDelay()
    local min = GetConVar("randomat_redlight_mindelay"):GetInt()
    local max = GetConVar("randomat_redlight_maxdelay"):GetInt()
    -- RMH: was "min < max", so the random delay was never used
    if min >= max then
        return max
    end

    return MathRandom(min, max)
end

function EVENT:Begin()
    local all_entities = ents.GetAll()
	
	local delay = GetDelay()
    local isgreen = true
    timer.Create("RdmtFunnydoorsTimer", delay, 0, function()
		local all_entities = ents.GetAll()
		for _, e in ipairs(all_entities) do
			local entity_class = e:GetClass()
			if (string.StartsWith(entity_class, "prop_door") or string.StartsWith(entity_class, "func_door")) then
				e:Fire("toggle")
			end
		end
		-- RMH: adjust once per tick, not once per entity
		delay = GetDelay()
		timer.Adjust("RdmtFunnydoorsTimer", delay)
    end)
	

end

function EVENT:Condition()
	local doorcount = ((#ents.FindByClass("prop_door_rotating")) + (#ents.FindByClass("func_door")) + (#ents.FindByClass("func_door_rotating")))
	if (doorcount > 4)  then
		return true
	else
		return false
	end
end


function EVENT:End()
    timer.Remove("RdmtFunnydoorsTimer")
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"mindelay", "maxdelay"}) do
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