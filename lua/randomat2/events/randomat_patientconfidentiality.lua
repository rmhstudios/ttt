local EVENT = {}
EVENT.Title = "Patient Confidentiality"
EVENT.Description = "Everyone gets a single-use defibrillator... but bodies cannot be searched"
EVENT.id = "patientconfidentiality"

EVENT.Categories = {"item", "biased_traitor", "biased", "largeimpact"}

local notalesevent = "search"

function EVENT:Begin()
	
	self:AddHook("TTTCanSearchCorpse", function(ply, rag, covert, long_range, was_traitor)
        -- If this player can loot credits and there are credits on the corpse, let the player loot them
        if ply.CanLootCredits and ply:CanLootCredits() then
            local credits = CORPSE.GetCredits(rag, 0)
            if credits > 0 then return end
        end

        if not ply:IsSpec() and ply:Alive() then
            ply:ChatPrint("You gleam nothing from the body -- patient confidentiality!")
        end
        return false
    end)
	
	
	for i, ply in pairs(self:GetAlivePlayers()) do
        timer.Simple(0.1, function()
            -- RMH: the player can disconnect or die within the delay
            if not IsValid(ply) or not ply:Alive() or ply:IsSpec() then return end
            ply:Give("weapon_patientconf_defib")
           
        end)
    end		
end

function EVENT:Condition()
    return Randomat:CanEventRun(notalesevent) --can only run if Dead Men Tell No Tales Can
end


Randomat:register(EVENT)