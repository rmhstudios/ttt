local EVENT = {}

EVENT.Title = "Holograms"
EVENT.Description = "Players become flickering holograms that are only visible up close"
EVENT.id = "holograms"
EVENT.Type = EVENT_TYPE_SMOKING
EVENT.Categories = {"moderateimpact"}

function EVENT:Begin()

local translucent = Color( 255, 255, 255, 130 )
local opaque = Color( 255, 255, 255, 255 )

    for _, p in ipairs(self:GetAlivePlayers()) do
         p:SetBloodColor(3)
		 p:SetRenderFX(16)
		 p:SetColor(translucent)
		 p:SetRenderMode(3)
    end

    self:AddHook("PlayerSpawn", function(ply)
        ply:SetBloodColor(3)
		ply:SetRenderFX(16)
		ply:SetColor(translucent)
		ply:SetRenderMode(3)
    end)

    self:AddHook("PlayerDeath", function(victim, entity, killer)
        if not IsValid(victim) then return end
        victim:SetBloodColor(0)
		victim:SetRenderFX(0)
		victim:SetColor(opaque)
		victim:SetRenderMode(0)
    end)

    -- Ensure things that make players visible don't permanently break this randomat
    timer.Create("RdmtHologramsTimer", 0.5, 0, function()
        for _, p in ipairs(self:GetAlivePlayers()) do
            if p:GetMaterial() ~= "sprites/heatwave" then
                p:SetBloodColor(3)
				p:SetRenderFX(16)
				p:SetColor(translucent)
				p:SetRenderMode(3)
            end
        end
    end)
end

function EVENT:End()

    for _, p in ipairs(player.GetAll()) do
        p:SetBloodColor(0)
		p:SetRenderFX(0)
		p:SetColor(opaque)
		p:SetRenderMode(0)
		
    end

    timer.Remove("RdmtHologramsTimer")
end

Randomat:register(EVENT)