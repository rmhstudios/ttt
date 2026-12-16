local EVENT = {}
EVENT.Title = "Clear!"
EVENT.Description = "Everyone gets a single-use defibrillator!"
EVENT.id = "clear"

EVENT.Categories = {"item","biased","biased_innocent", "largeimpact"}


function EVENT:Begin()
	
	for i, ply in pairs(self:GetAlivePlayers()) do
        timer.Simple(0.1, function()
            -- RMH: the player can disconnect or die within the delay
            if not IsValid(ply) or not ply:Alive() or ply:IsSpec() then return end
            ply:Give("weapon_clearrandomat_defib")
           
        end)
    end		
end


Randomat:register(EVENT)