local EVENT = {}
EVENT.Title = "Dispatch"
EVENT.Description = "The Detective gets a radar that detects bodies"
EVENT.id = "dispatch"

EVENT.Categories = {"biased_innocent", "biased", "item", "moderateimpact"}

function EVENT:Begin()

	for k, ply in pairs(self:GetAlivePlayers()) do
				if Randomat:IsDetectiveLike(ply) then
				ply:GiveEquipmentItem(tonumber(EQUIP_MAD_RADAR))
				ply:GiveEquipmentItem(tonumber(EQUIP_MAD_DEATHRADAR))
					ply:ConCommand("ttt_deathradar_scan")
				end
    end
end

function EVENT:Condition()
	-- RMH: needs the Mad Radar addon's equipment items (EQUIP_MAD_RADAR / EQUIP_MAD_DEATHRADAR)
	if not EQUIP_MAD_RADAR or not EQUIP_MAD_DEATHRADAR then return false, "Mad radar equipment is not installed" end
	local numberofdetectives = 0
    for _, v in ipairs(self:GetAlivePlayers()) do
        if Randomat:IsDetectiveLike(v) then 
            numberofdetectives = (numberofdetectives + 1)
        end
    end
	
	if numberofdetectives == 1 then
		return true
	else
		return false
	end
end

Randomat:register(EVENT)