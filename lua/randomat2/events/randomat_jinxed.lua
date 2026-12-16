local EVENT = {}
EVENT.Title = "Jinxed"
EVENT.Description = "Halves everyone's health but doubles their maximum health"
EVENT.id = "jinxed"
EVENT.Categories = {"moderateimpact"}


function EVENT:Begin()
local alivePlys = self:GetAlivePlayers(true)
local jinxednewhealth = 50
local jinxednewmaxhealth = 200
local jinxedstartinghealth = 100
local jinxedstartingmaxhealth = 100


 for _, ply in ipairs(self:GetAlivePlayers()) do
	jinxedstartinghealth = ply:Health()
	jinxedstartingmaxhealth = ply:GetMaxHealth()
	
	jinxednewhealth = (jinxedstartinghealth/2)
	jinxednewmaxhealth = (jinxedstartingmaxhealth*2)
	
	ply:SetHealth(math.max(1, math.floor(jinxednewhealth))) -- RMH: no fractional / zero health
	ply:SetMaxHealth(jinxednewmaxhealth)
end




-- RMH: every alive player is jinxed, but only the first one was told (and that errored with no players)
timer.Create("RdmtJinxedNotify", 5, 1, function()
                for _, p in ipairs(alivePlys) do
                    if IsValid(p) then
                        p:PrintMessage(HUD_PRINTTALK, "You've been jinxed:  your health is halved but your max health is doubled.")
                        p:PrintMessage(HUD_PRINTCENTER, "You've been jinxed:  your health is halved but your max health is doubled.")
                    end
                end
            end)
end



function EVENT:End()
    timer.Remove("RdmtJinxedNotify")
end

Randomat:register(EVENT)

