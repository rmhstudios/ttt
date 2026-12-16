local EVENT = {}

EVENT.Title = "Ruined in Editing"
EVENT.Description = "Players black out and change to random locations at random intervals"
EVENT.id = "ruinedinediting"
EVENT.Categories = {"fun", "moderateimpact"}

function EVENT:Begin()
	local eventowner = self.owner -- RMH: was an accidental global

	timer.Simple(6, function()
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
		Randomat:TriggerEvent("scenemissing",eventowner)
	end)

    timer.Create("RandomatRuinedineditingTimer", math.random(30, 90), 0, function()
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
		Randomat:TriggerEvent("scenemissing",eventowner)
    end)
end

function EVENT:End()
    timer.Remove("RandomatRuinedineditingTimer")
end


Randomat:register(EVENT)