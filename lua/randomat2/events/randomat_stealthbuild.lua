local EVENT = {}

util.AddNetworkString("RdmtStealthBuildBegin")
util.AddNetworkString("RdmtStealthBuildEnd")

EVENT.Title = "Stealth Build"
EVENT.Description = "You turn invisible if you holster your weapons"
EVENT.id = "stealthbuild"

EVENT.Categories = {"moderateimpact", "item"}

EVENT.Type = {EVENT_TYPE_WEAPON_OVERRIDE}

local function SetPlayerInvisible(ply)
    Randomat:SetPlayerInvisible(ply)
    ply:DrawWorldModel(false)
end

local function SetPlayerVisible(ply)
    Randomat:SetPlayerVisible(ply)
    ply:DrawWorldModel(true)
end





function EVENT:Begin()
    net.Start("RdmtStealthBuildBegin")
    net.Broadcast()

	

	for _, v in ipairs(self:GetAlivePlayers(true)) do
        if Randomat:IsGoodDetectiveLike(v) then
            timer.Create("RdmtDetectiveshatNotify", 3, 1, function()
                v:PrintMessage(HUD_PRINTTALK, "Word to the wise:  Your Detective's hat is still visible when you're cloaked.")
            end)
		end
	end

	
	for _, p in ipairs(self:GetAlivePlayers()) do ---system for remembering who is invisible and who isn't
        SetPlayerInvisible(p)
    end
	
   
    -- RMH (performance): the visibility setters (colour, material, render mode, NW bool, no-draw) and the centre
    -- message (a net message) used to run for every player on every tick. Now they run when the state changes,
    -- and are repeated twice a second so the message stays on screen and nothing can drift out of sync.
    self:AddHook("Think", function() ---system for checking how many weapons a player is carrying
        local now = CurTime()
        for i, ply in ipairs(self:GetAlivePlayers()) do
			ply.activeWeapon = ply:GetActiveWeapon().ClassName

			local invisible = ply.activeWeapon == "weapon_ttt_unarmed" -- if holstered
			if ply.RMH_StealthInvis ~= invisible or now >= (ply.RMH_StealthNext or 0) then
				ply.RMH_StealthInvis = invisible
				ply.RMH_StealthNext = now + 0.5
				if invisible then
					SetPlayerInvisible(ply)
					 ply:PrintMessage(HUD_PRINTCENTER, "You are currently INVISIBLE.")
				else	
					SetPlayerVisible(ply)--otherwise, go vis
					ply:PrintMessage(HUD_PRINTCENTER, "You are currently VISIBLE.")
				end
			end
		end
	end)


    self:AddHook("PlayerDeath", function(victim, entity, killer) --players turn visible on death
        if not IsValid(victim) then
			return
		end
        SetPlayerVisible(victim)
    end)
	
	
end



--Reset all players back to visible when the round ends/randomat is cleared
function EVENT:End()
	net.Start("RdmtStealthBuildEnd")
    net.Broadcast()

	for _, p in ipairs(player.GetAll()) do
        SetPlayerVisible(p)
    end
	
	timer.Remove("RdmtDetectiveshatNotify")
end



function EVENT:Condition()
    if Randomat:IsEventActive("trexvision") then --other randomat that has invisibility, don't enable both simultaneously
		return false
	end
	
    return true
end



function EVENT:GetConVars()
    local sliders = {}

    for _, v in pairs({"multiplier"}) do
        local name = "randomat_" .. self.id .. "_" .. v

        if ConVarExists(name) then
            local convar = GetConVar(name)

            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 2
            })
        end
    end

    return sliders
end

Randomat:register(EVENT)