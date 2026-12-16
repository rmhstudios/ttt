local EVENT = {}
EVENT.Title = "How High?"
EVENT.Description = "When someone jumps, everyone else does too"
EVENT.id = "howhigh"
EVENT.Type = EVENT_TYPE_JUMPING
EVENT.Categories = {"largeimpact"}

function EVENT:Begin()

	self:AddHook("KeyPress", function(ply, key)
        if key == IN_JUMP and ply:Alive() and not ply:IsSpec() and (ply:WaterLevel() < 3) then
			for _, ply in ipairs(self:GetAlivePlayers()) do
				ply:ConCommand("+jump")
				timer.Simple(0.1, function()
					ply:ConCommand("-jump")
				end)
			end
        end
    end)
end

Randomat:register(EVENT)