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
		if IsValid(ply) and ply:Alive() and oldRole ~= newRole then --player changed role and is alive
			local roleColor = Randomat:GetRoleColor(newRole) or COLOR_WHITE -- RMH: unknown role colour
			ply:SetNWVector("RdmtAgendaSmokeColor", Vector(roleColor.r, roleColor.g, roleColor.b))
			ply:SetNWBool("RdmtAgendaSmokeEnabled", true)
			timer.Simple(9, function()
				if not IsValid(ply) then return end -- RMH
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
        v:SetNWVector("RdmtAgendaSmokeColor", vector_origin) -- RMH: SetNWVector(nil) errors
    end

    net.Start("RdmtAgendaRevealEnd")
    net.Broadcast()
end

Randomat:register(EVENT)