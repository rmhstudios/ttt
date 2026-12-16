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
	
	ply:SetHealth(jinxednewhealth)
	ply:SetMaxHealth(jinxednewmaxhealth)
end




timer.Create("RdmtJinxedNotify", 5, 1, function()
                alivePlys[1]:PrintMessage(HUD_PRINTTALK, "You've been jinxed:  your health is halved but your max health is doubled.")
                alivePlys[1]:PrintMessage(HUD_PRINTCENTER, "You've been jinxed:  your health is halved but your max health is doubled.")
            end)
end



function EVENT:End()
    timer.Remove("RdmtJinxedNotify")
end

Randomat:register(EVENT)

