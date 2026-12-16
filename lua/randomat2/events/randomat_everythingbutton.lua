local EVENT = {}
EVENT.Title = "Press the Everything Button!"
EVENT.Description = "Triggers all traitor traps"
EVENT.id = "everythingbutton"
EVENT.SingleUse = false

EVENT.Categories = {"biased_traitor", "biased", "smallimpact"}

function EVENT:Begin()
    for _, ent in pairs(ents.FindByClass("ttt_traitor_button")) do
		if ent.TraitorUse then
			ent:TriggerOutput("OnPressed")
		end
    end
end

function EVENT:Condition()
    local traitortrapsdisabled = Randomat:IsEventActive("traitortraps")
	local trapcount = #ents.FindByClass("ttt_traitor_button")
	if (trapcount > 0) and not traitortrapsdisabled then
		return true
	else
		return false
	end
end

Randomat:register(EVENT)