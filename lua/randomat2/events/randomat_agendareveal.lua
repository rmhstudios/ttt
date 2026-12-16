local EVENT = {}

util.AddNetworkString("RdmtAgendaRevealBegin")
util.AddNetworkString("RdmtAgendaRevealEnd")

EVENT.Title = "Agenda Reveal"
EVENT.Description = "When a player's role changes, they release a plume of role-coloured smoke"
EVENT.id = "agendareveal"
EVENT.Type = EVENT_TYPE_SMOKING
EVENT.MinPlayers = 4
EVENT.Categories = {"biased_innocent","biased","moderateimpact"}


function EVENT:Begin()
    net.Start("RdmtAgendaRevealBegin")
    net.Broadcast()

    self:AddHook("TTTPlayerRoleChanged", function(ply, oldRole, newRole)
		if ply:Alive() and oldRole ~= newRole then --player changed role and is alive
			local roleColor = Randomat:GetRoleColor(newRole)
			ply:SetNWVector("RdmtAgendaSmokeColor", Vector(roleColor.r, roleColor.g, roleColor.b))
			ply:SetNWBool("RdmtAgendaSmokeEnabled", true)
			timer.Simple(9, function()
				ply:SetNWBool("RdmtAgendaSmokeEnabled", false)
			end)
		end
	end)
end

function EVENT:Condition()
    return not Randomat:IsEventActive("agendarevealparty")
end

function EVENT:End()
    for _, v in ipairs(self:GetPlayers()) do
        v:SetNWBool("RdmtAgendaSmokeEnabled", false)
        v:SetNWVector("RdmtAgendaSmokeColor", nil)
    end

    net.Start("RdmtAgendaRevealEnd")
    net.Broadcast()
end

Randomat:register(EVENT)