local EVENT = {}

util.AddNetworkString("RdmtAgendaRevealPartyBegin")
util.AddNetworkString("RdmtAgendaRevealPartyEnd")

CreateConVar("randomat_agendarevealparty_timer", 30, FCVAR_ARCHIVE, "The time before players release smoke", 1, 120)

EVENT.Title = "Agenda Reveal Party"
EVENT.Description = "All players will release role-coloured smoke in 30 seconds"
EVENT.ExtDescription = "All players release role-coloured smoke after a time period"
EVENT.id = "agendarevealparty"
EVENT.Type = EVENT_TYPE_SMOKING
EVENT.MinPlayers = 4
EVENT.MinRoundCompletePercent = 5
EVENT.Categories = {"biased_innocent","biased","largeimpact"}


function EVENT:BeforeEventTrigger(ply, options, ...)
	local smoketime = GetConVar("randomat_agendarevealparty_timer"):GetInt()
    -- Update this in case the role names have been changed
    self.Description = "All players will release role-coloured smoke in " .. smoketime .. " seconds"
end

function EVENT:Begin()

    net.Start("RdmtAgendaRevealPartyBegin")
    net.Broadcast()
	
	local smoketime = GetConVar("randomat_agendarevealparty_timer"):GetInt()
	local x = 0
	
	timer.Create("RandomatRoleSmoke", 1, smoketime, function()
        x = x+1
        if smoketime >= 20 and x == smoketime - 10 then
            self:SmallNotify("Roles will be revealed in 10 seconds!")
        elseif x == smoketime then
            for _, ply in ipairs(self:GetAlivePlayers(true)) do
				local roleColor = Randomat:GetRoleColor(ply) or COLOR_WHITE -- RMH: unknown role colour
				ply:SetNWVector("RdmtAgendaPartySmokeColor", Vector(roleColor.r, roleColor.g, roleColor.b))
				ply:SetNWBool("RdmtAgendaPartySmokeEnabled", true)
				timer.Simple(5, function()
					if not IsValid(ply) then return end -- RMH
					ply:SetNWBool("RdmtAgendaPartySmokeEnabled", false)
				end)
			end
        end
    end)

end

function EVENT:End()
    for _, v in ipairs(self:GetPlayers()) do
        v:SetNWBool("RdmtAgendaPartySmokeEnabled", false)
        v:SetNWVector("RdmtAgendaPartySmokeColor", vector_origin) -- RMH: SetNWVector(nil) errors
    end
    timer.Remove("RandomatRoleSmoke") -- RMH: the countdown kept running into the next round

    net.Start("RdmtAgendaRevealPartyEnd")
    net.Broadcast()
end

function EVENT:Condition()
    return not Randomat:IsEventActive("agendareveal")
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"timer"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end
    return sliders
end

Randomat:register(EVENT)