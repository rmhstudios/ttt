local EVENT = {}
EVENT.Title = "The Life-Changing Magic of Tidying"
EVENT.Description = "Removes all moveable props"
EVENT.id = "tidying"
EVENT.SingleUse = true

EVENT.Categories = {"smallimpact"}

function EVENT:Begin()

	local ent = ents.GetAll()
	for k,v in pairs(ent) do
		 if (v:GetClass() == "prop_physics" or v:GetClass() == "prop_physics_multiplayer" or v:GetClass() == "prop_dynamic_override" or v:GetClass() == "prop_static" or v:GetClass() == "prop_dynamic" or v:GetClass() == "func_physbox" or v:GetClass() == "func_physbox_multiplayer") then
			 v:Remove()
		 end
	end
	
end

function EVENT:Condition()
	local propcount = ((#ents.FindByClass("prop_physics")) + (#ents.FindByClass("prop_static")) + (#ents.FindByClass("func_physbox")))
	if (propcount > 10)  then
		return true
	else
		return false
	end
end

Randomat:register(EVENT)