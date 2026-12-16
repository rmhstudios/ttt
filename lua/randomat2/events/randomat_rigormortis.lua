local EVENT = {}
EVENT.Title = "Rigor Mortis"
EVENT.Description = "Bodies are static"
EVENT.id = "rigormortis"

EVENT.Categories = {"deathtrigger", "biased_innocent", "biased", "rolechange", "smallimpact"}

-- Takes any dead player and returns their ragdoll, else returns false
local function findcorpse(v)
    for _, ent in pairs(ents.FindByClass("prop_ragdoll")) do
        if ent.uqid == v:UniqueID() and IsValid(ent) then return ent or false end
    end
end

function EVENT:Begin()
    local new_traitors = {}

    for _, ply in ipairs(self:GetAlivePlayers()) do
        if Randomat:IsBodyDependentRole(ply) then
            self:StripRoleWeapons(ply)
            local isTraitor = Randomat:SetToBasicRole(ply, "Traitor")

            if isTraitor then
                table.insert(new_traitors, ply)
            end
        end
    end

    -- Send message to the traitor team if new traitors joined
    self:NotifyTeamChange(new_traitors, ROLE_TEAM_TRAITOR)
    SendFullStateUpdate()

    -- After a player dies
    self:AddHook("PostPlayerDeath", function(ply)
        timer.Simple(0.5, function()
            -- Find their ragdoll and freeze it
            -- RMH: the corpse can be missing (gibbed, removed, player left)
            if not IsValid(ply) then return end
            local corpse = IsValid(ply.server_ragdoll) and ply.server_ragdoll or findcorpse(ply)
            if not IsValid(corpse) then return end
			local corpseobj = corpse:GetPhysicsObject()
			if not IsValid(corpseobj) then return end
			local bones = {}
			for _, bone in ipairs(corpse:GetChildBones( 0 )) do
				table.insert(bones, bone)
			end
			corpseobj:EnableMotion(false)
			corpse:SetGravity(0)
			corpseobj:SetVelocity(Vector(0, 0, 0)) 
            corpseobj:SetInertia(Vector(0, 0, 0)) 
			for i=0, corpse:GetPhysicsObjectCount() - 1 do -- "ragdoll" being a ragdoll entity
				local phys = corpse:GetPhysicsObjectNum(i)
				if not IsValid(phys) then continue end
				phys:SetVelocity(Vector(0, 0, 0)) 
				phys:SetInertia(Vector(0, 0, 0)) 
				phys:EnableMotion(false)
			end
        end)
    end)
end

function EVENT:Condition()
    return not Randomat:IsEventActive("nobody")
end

Randomat:register(EVENT)