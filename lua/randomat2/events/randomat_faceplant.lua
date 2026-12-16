local EVENT = {}

util.AddNetworkString("RdmtRagdollBegin")
util.AddNetworkString("RdmtRagdollEnd")

EVENT.Title = "Faceplant"
EVENT.Description = "When taking fall damage, you drop everything in your inventory and ragdoll"
EVENT.id = "faceplant"
EVENT.Type = EVENT_TYPE_JUMPING
EVENT.Categories = {"fun", "smallimpact"}



local function PlayerNotStuck(ply)
    local pos = ply:GetPos()
    local t = {
        start = pos,
        endpos = pos,
        mask = MASK_PLAYERSOLID,
        filter = ply
    }
    return util.TraceEntity(t, ply).StartSolid == false
end

local function FindPassableSpace(ply, direction, step)
    local i = 0
    while (i < 100) do
        local origin = ply:GetPos()

        origin = origin + step * direction

        ply:SetPos(origin)
        if PlayerNotStuck(ply) then
            return true, ply:GetPos()
        end
        i = i + 1
    end
    return false, nil
end

--
--    Purpose: Unstucks player
--    Note: Very expensive to call, you have been warned!
--
local function UnstuckPlayer(ply)
    if not PlayerNotStuck(ply) then
        local oldPos = ply:GetPos()
        local angle = ply:GetAngles()
        local forward = angle:Forward()
        local right = angle:Right()
        local up = angle:Up()

        local SearchScale = 1 -- Increase and it will unstuck you from even harder places but with lost accuracy. Please, don't try higher values than 12
        -- Forward
        local success, pos = FindPassableSpace(ply, forward, SearchScale)
        if not success then success, pos = FindPassableSpace(ply, right, SearchScale) end -- Right
        if not success then success, pos = FindPassableSpace(ply, right, -SearchScale) end -- Left
        if not success then success, pos = FindPassableSpace(ply, up, SearchScale) end -- Up
        if not success then success, pos = FindPassableSpace(ply, up, -SearchScale) end -- Down
        if not success then success, pos = FindPassableSpace(ply, forward, -SearchScale) end -- Back
        if not success then
            return false
        end

        -- Not stuck?
        if oldPos == pos then
            return true
        else
            ply:SetPos(pos)
            if ply:IsValid() and ply:GetPhysicsObject():IsValid() then
                if ply:IsPlayer() then
                    ply:SetVelocity(vector_origin)
                end
                ply:GetPhysicsObject():SetVelocity(vector_origin) -- prevents bugs :s
            end

            return true
        end
    end
end

local function unragdollPlayer(v)
    v.inRagdoll = false
    v:SetParent()

    local ragdoll = v.ragdoll
    v.ragdoll = nil -- Gotta do this before spawn or our hook catches it
    -- Set these so players don't get their role weapons given back if they've already used them
    v.Resurrecting = true
    v.DeathRoleWeapons = nil
    v:Spawn()

    if IsValid(ragdoll) then
        local pos = ragdoll:GetPos()
        pos.z = pos.z + 10
        v:SetPos(pos)
        v:SetVelocity(ragdoll:GetVelocity())
        local yaw = ragdoll:GetAngles().yaw
        v:SetAngles(Angle(0, yaw, 0))
        if ragdoll.DisallowDeleting then
            ragdoll:DisallowDeleting(false)
        end
        ragdoll:Remove()
    end


    v:SetCredits(v.spawnInfo.credits)
    v:SetModel(v.spawnInfo.model)
    v:SetupHands() -- RMH: match the first-person hands to the restored playermodel
    v:SetPlayerColor(v.spawnInfo.playerColor)

    for i, j in pairs(v.spawnInfo.equipment) do
        if j then
            v:GiveEquipmentItem(i)
        end
    end

    v:SetMaxHealth(v.spawnInfo.maxhealth)
    v:SetHealth(math.max(0, v.spawnInfo.health))
    if v:Health() <= 0 then
        v:Kill()
    else
        timer.Simple(0.1, function()
            if v:IsInWorld() then
                UnstuckPlayer(v) -- Thanks to SunRed on GitHub for the unstuck script
            end
        end)
    end
end

local function ragdollPlayer(v)
    v.inRagdoll = true
    v.lastRagdoll = CurTime()
    v.spawnInfo = {}
	

    local equipment = {}
    -- Keep track of what equipment the player had
    local i = 1
    while i <= EQUIP_MAX do
        equipment[i] = v:HasEquipmentItem(i)
        -- Double the index since this is a bit-mask
        i = i * 2
    end

    local info = {}
    info.health = v:Health()
    info.maxhealth = v:GetMaxHealth()
    info.model = v:GetModel()
    info.credits = v:GetCredits()
    info.equipment = equipment
    info.playerColor = v:GetPlayerColor()
    v.spawnInfo = info

    local ragdoll = ents.Create("prop_ragdoll")
    ragdoll.ragdolledPly = v
    ragdoll:SetNWBool("RdmtFaceplantRagdoll", true)
    local velocity = v:GetVelocity()
    ragdoll:SetPos(v:GetPos())
    ragdoll:SetModel(info.model)
    ragdoll:SetSkin(v:GetSkin())
    for _, value in pairs(v:GetBodyGroups()) do
        ragdoll:SetBodygroup(value.id, v:GetBodygroup(value.id))
    end
    ragdoll:SetAngles(v:GetAngles())
    ragdoll:SetColor(v:GetColor())
    CORPSE.SetPlayerNick(ragdoll, v)
    ragdoll:Spawn()
    ragdoll:Activate()

    v:SetParent(ragdoll)

    for j=0, ragdoll:GetPhysicsObjectCount() - 1 do
        local phys_obj = ragdoll:GetPhysicsObjectNum(j)
        phys_obj:SetVelocity(velocity)
    end

    v:Spectate(OBS_MODE_CHASE)
    v:SpectateEntity(ragdoll)
    v:StripWeapons()

    if ragdoll.DisallowDeleting then
        ragdoll:DisallowDeleting(true, function(old, new)
            if IsValid(v) then v.ragdoll = new end
        end)
    end

    v.ragdoll = ragdoll
    local ragdolltime = 1.5
    -- RMH: unique per-player hook id (Nick-based names collided with the Bad Trip event), and guard invalid player/physobj
    local hookid = "RMH_RdmtFaceplantUnragdoll_" .. v:EntIndex()
    v.RMHFaceplantHook = hookid
    hook.Add("Think", hookid, function()
        if not IsValid(v) then
            hook.Remove("Think", hookid)
            return
        end
        -- RMH: follow a replacement ragdoll (DisallowDeleting callback updates v.ragdoll)
        if IsValid(v.ragdoll) then ragdoll = v.ragdoll end
        if not IsValid(ragdoll) then
            hook.Remove("Think", hookid)
            if v.inRagdoll then unragdollPlayer(v) end
            return
        end
        local physObj = ragdoll:GetPhysicsObjectNum(1)
        -- Turn a ragdoll back into a player if they have essentially stopped moving and have been a ragdoll "long enough"
        if IsValid(physObj) and physObj:GetVelocity():Length() <= 10 and (CurTime() - v.lastRagdoll) > ragdolltime then
            hook.Remove("Think", hookid)
            unragdollPlayer(v)
        end
    end)
end

function EVENT:Begin()
    net.Start("RdmtRagdollBegin")
    net.Broadcast()
	
	
	--fall damage always does 1 point of damage
	self:AddHook("ScalePlayerDamage", function(ply, hitgroup, dmginfo)
		if not dmginfo:IsDamageType(DMG_FALL) then return end --must be fall damage
    	dmginfo:SetDamage(1)
	end)

	

    for _, v in ipairs(player.GetAll()) do
        v.inRagdoll = false
        v.lastRagdoll = nil
    end

	local faceplantSounds = {"randomat/faceplant01.wav","randomat/faceplant02.wav","randomat/faceplant03.wav","randomat/faceplant04.wav","randomat/faceplant05.wav","randomat/faceplant06.wav","randomat/faceplant07.wav","randomat/faceplant08.wav","randomat/faceplant09.wav"}
	
    local ragdolltime = 4

	self:AddHook("EntityTakeDamage", function(ent, dmginfo)
        if IsPlayer(ent) and dmginfo:IsFallDamage() then
		local ragdollsound = faceplantSounds[math.random(1, #faceplantSounds)]
            for k, v in pairs( ent:GetWeapons() ) do
				-- RMH: "not WEPS.GetClass(v) == ..." compared a boolean, so nothing was ever dropped
				if IsValid(v) and WEPS.GetClass(v) ~= "weapon_ttt_unarmed" and v.AllowDrop ~= false then
					if not ((WEAPON_ROLE and v.Kind == WEAPON_ROLE) or v.Kind == WEAPON_CARRY) then
						ent:DropWeapon( v )
						if ent:HasWeapon("weapon_ttt_unarmed") then
							ent:SelectWeapon("weapon_ttt_unarmed")
						end
					end	
				end
			end
			ent:EmitSound(ragdollsound, 100, 100)
			ragdollPlayer(ent)
        end
    end)
	
	
    self:AddHook("PostEntityTakeDamage", function(ent, dmg, taken)
        if not taken then return end
        if not IsValid(ent) or ent:GetClass() ~= "prop_ragdoll" then return end
        -- Skip crush damage. This is to prevent taking damage just by turning into a ragdoll
        if dmg:IsDamageType(DMG_CRUSH) then return end
        for _, v in ipairs(player.GetAll()) do
            for _, j in ipairs(ent:GetChildren()) do
                if j == v then
                    v.spawnInfo.health = v.spawnInfo.health - dmg:GetDamage()
                    -- Each ragdoll can only represent a single player so stop both loops early
                    return
                end
            end
        end
    end)
end

function EVENT:End()
    net.Start("RdmtRagdollEnd")
    net.Broadcast()

    for _, v in ipairs(player.GetAll()) do
        if v.inRagdoll then
            unragdollPlayer(v)
        end
        if v.RMHFaceplantHook then
            hook.Remove("Think", v.RMHFaceplantHook)
            v.RMHFaceplantHook = nil
        end
    end
end


function EVENT:Condition()
	local incompatiblerandomats = false
	if Randomat:IsEventActive("badtrip") or Randomat:IsEventActive("falldamage") or Randomat:IsEventActive("bouncy") or Randomat:IsEventActive("superboing") or Randomat:IsEventActive("unconventional") then
		incompatiblerandomats = true
	end
    return not incompatiblerandomats
end

Randomat:register(EVENT)