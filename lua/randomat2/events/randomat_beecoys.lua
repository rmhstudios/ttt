local EVENT = {}
EVENT.Title = "Beecoys"
EVENT.Description = "Dead players become ghost bees -- but there's also real bees!"
EVENT.id = "beecoys"

EVENT.Categories = {"deathtrigger", "entityspawn", "largeimpact"}

local bees = "bees"
local specbees = "specbees"

function EVENT:Begin()
	Randomat:SilentTriggerEvent(bees)
	Randomat:SilentTriggerEvent(specbees)
end

function EVENT:Condition()
local canbees = false
local canspecbees = false 

	if Randomat:CanEventRun(bees) then
		canbees = true
	end	
	if Randomat:CanEventRun(specbees) then
		canspecbees = true
	end	

	if canbees and canspecbees then
		return true
	else
		return false
	end
end


Randomat:register(EVENT)