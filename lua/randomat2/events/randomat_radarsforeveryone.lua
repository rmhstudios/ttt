local EVENT = {}
EVENT.Title = "Radars for Everyone!"
EVENT.Description = "YOU get a radar! And YOU get a radar!"
EVENT.id = "radarsforeveryone"

EVENT.Categories = {"item", "moderateimpact"}

function EVENT:Begin()


	for k, ply in pairs(self:GetAlivePlayers()) do
                ply:GiveEquipmentItem(tonumber(EQUIP_RADAR))
                ply:ConCommand("ttt_radar_scan")
            end

end

Randomat:register(EVENT)