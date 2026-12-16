local EVENT = {}
EVENT.Title = "Kaput"
EVENT.Description = "Disables traitor testers"
EVENT.id = "kaput"
EVENT.SingleUse = true

EVENT.Categories = {"biased_traitor","biased", "smallimpact"}

function EVENT:Begin()

	local ent = ents.GetAll()
	for k,v in pairs(ent) do
		 if (v:GetClass() == "ttt_logic_role" or v:GetClass() == "ttt_traitor_check") then
			 v:Remove()
		 end
	end
	
end

function EVENT:Condition()
	local traitortesters = ((#ents.FindByClass("ttt_logic_role")) + (#ents.FindByClass("ttt_traitor_check")))
	if (traitortesters > 0)  then
		return true
	else
		return false
	end
end

Randomat:register(EVENT)