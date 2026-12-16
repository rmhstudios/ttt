local EVENT = {}


EVENT.Title = "Biological Clock"
EVENT.Description = "If you're below full health, you take bleed damage over time"
EVENT.id = "biologicalclock"
EVENT.Categories = {"moderateimpact"}

CreateConVar("randomat_biologicalclock_timer", 3, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "How often a player will lose health from bleeding", 1, 60)
CreateConVar("randomat_biologicalclock_health", 2, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "How much health per interval you lose", 1, 10)

local randomatbleeddmginfo = DamageInfo() -- Create a server-side damage information class for the bleed effect


-- RMH: this was a global function named TakeDamage
local function TakeDamage( victim )
  local bleeddamage = GetConVar("randomat_biologicalclock_health"):GetInt()
  randomatbleeddmginfo:SetDamage( bleeddamage )
  randomatbleeddmginfo:SetDamageType( DMG_SLASH ) -- leave blood trail but don't make death sound
  victim:TakeDamageInfo( randomatbleeddmginfo )
end


function EVENT:Begin()
	
	local bleedtime = GetConVar("randomat_biologicalclock_timer"):GetInt()
	
    for _, v in ipairs(self:GetAlivePlayers()) do
        v:SetNWBool("knowstheyrebleeding", false)
    end
	
	
    self:AddHook("Think", function()
        -- RMH: no per-tick table allocation
        for _, v in player.Iterator() do
            if not v:Alive() or v:IsSpec() then continue end
			
			if not v.biologicalclockbleedeffect then
                v.biologicalclockbleedeffect = CurTime() + bleedtime
            end
			
			local hp = v:Health()
			local maxhp = v:GetMaxHealth()
			
            if (v.biologicalclockbleedeffect <= CurTime()) and (hp < maxhp) then
				------inflict bleed
				TakeDamage( v )
                v.biologicalclockbleedeffect = CurTime() + bleedtime
				-----showmessage
				if not v:GetNWBool("knowstheyrebleeding") then --message explains to player they're bleeding
					v:PrintMessage(HUD_PRINTCENTER, "You're bleeding out!  Heal to full to stop it.")
					v:SetNWBool("knowstheyrebleeding", true)
					timer.Simple(20, function()
						if not IsValid(v) then return end -- RMH
						v:SetNWBool("knowstheyrebleeding", false) --remind player if 20 seconds pass and they're still bleeding
					end)
				end
				-------------------			
            end           
        end
    end)	
end


-- RMH: the bleed timestamps carried over into the next time this event ran
function EVENT:End()
    for _, v in player.Iterator() do
        v.biologicalclockbleedeffect = nil
    end
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"timer", "health"}) do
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
