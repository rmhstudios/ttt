local EVENT = {}

EVENT.Title = "Bit Flip"
EVENT.Description = "A Traitor has become a Glitch or a Glitch has become a Traitor"
EVENT.ExtDescription = "A Traitor becomes a Glitch or a Glitch becomes a Traitor"
EVENT.id = "bitflip"
EVENT.Categories = {"rolechange", "moderateimpact"}

function EVENT:BeforeEventTrigger(ply, options, ...)
    -- Update this in case the role names have been changed
	self.Description = "A " .. Randomat:GetRoleExtendedString(ROLE_TRAITOR):lower() .. " just became a " .. Randomat:GetRoleExtendedString(ROLE_GLITCH):lower() .. "... or did a " .. Randomat:GetRoleExtendedString(ROLE_GLITCH):lower() .. " become a " .. Randomat:GetRoleExtendedString(ROLE_TRAITOR):lower() .. "?"
end

function EVENT:Begin()
    local glitch = nil
    local traitor = nil
    local players = self:GetAlivePlayers(true)
    -- Find a random "glitch" and "traitor" player

    for _, p in ipairs(players) do
        if p:GetRole() == ROLE_GLITCH then
            glitch = p
        elseif Randomat:IsTraitorTeam(p) then
            traitor = p
        end
    end

	
	local chance = 0.5
	if math.random() < chance then
		-- glitch becomes traitor
		Randomat:SetRole(glitch, ROLE_TRAITOR)
		timer.Simple(0.25, function()
			Randomat:PrintMessage(glitch, MSG_PRINTBOTH, "You have been changed to be " .. Randomat:GetRoleExtendedString(ROLE_TRAITOR):lower())
		end)
	else
		-- traitor becomes glitch
		Randomat:SetRole(traitor, ROLE_GLITCH)
		timer.Simple(0.25, function()
			Randomat:PrintMessage(traitor, MSG_PRINTBOTH, "You have been changed to be " .. Randomat:GetRoleExtendedString(ROLE_GLITCH):lower())
		end)
	end
	SendFullStateUpdate()
end

function EVENT:Condition()

	--Glitch role must be enabled
    local glitch_enabled = Randomat:CanRoleSpawn(ROLE_GLITCH)
    if not glitch_enabled then
        return false
    end

	--To trigger there must be:
	-- At least one glitch
	-- At least two traitors
	-- At least two innocents
	
    local glitch_count = 0
	local innocent_count = 0
    local traitor_count = 0
	
    for _, p in ipairs(self:GetAlivePlayers()) do
        local role = p:GetRole()
        if role == ROLE_GLITCH then
			glitch_count = glitch_count + 1
        end

        if Randomat:IsInnocentTeam(p,0) then
            innocent_count = innocent_count + 1
        elseif Randomat:IsTraitorTeam(p) then
            traitor_count = traitor_count + 1
        end
    end

    if glitch_count == 0 or innocent_count < 2 or traitor_count < 2 then
		return false
	else
		return true
	end
end

Randomat:register(EVENT)