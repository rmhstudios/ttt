local EVENT = {}
EVENT.Title = "How High?"
EVENT.Description = "When someone jumps, everyone else does too"
EVENT.id = "howhigh"
EVENT.Type = EVENT_TYPE_JUMPING
EVENT.Categories = {"largeimpact"}

function EVENT:Begin()

	-- RMH: every forced jump fired KeyPress again for every player, so one jump started an endless +jump storm
	-- across all clients. A short cooldown keeps "everyone jumps when someone jumps" without the feedback loop.
	local next_jump = 0
	self:AddHook("KeyPress", function(ply, key)
        if key == IN_JUMP and ply:Alive() and not ply:IsSpec() and (ply:WaterLevel() < 3) and CurTime() >= next_jump then
			next_jump = CurTime() + 0.5
			for _, p in ipairs(self:GetAlivePlayers()) do
				p:ConCommand("+jump")
				timer.Simple(0.1, function()
					if IsValid(p) then p:ConCommand("-jump") end
				end)
			end
        end
    end)
end

Randomat:register(EVENT)