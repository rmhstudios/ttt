local EVENT = {}

EVENT.Title = "Ruined in Editing"
EVENT.Description = "Players black out and change to random locations at random intervals"
EVENT.id = "ruinedinediting"
EVENT.Categories = {"fun", "moderateimpact"}

function EVENT:Begin()
	eventowner = self.owner

	timer.Simple(6, function()
		Randomat:TriggerEvent("scenemissing",eventowner)
	end)

    timer.Create("RandomatRuinedineditingTimer", math.random(30, 90), 0, function()
		Randomat:TriggerEvent("scenemissing",eventowner)
    end)
end

function EVENT:End()
    timer.Remove("RandomatRuinedineditingTimer")
end


Randomat:register(EVENT)