AddCSLuaFile()

if SERVER then -- RMH: resource.* is server-only (this shared file errored on clients)
    resource.AddFile( "sound/boogie_bomb/boogie.mp3" )
end


BBDiscoColors = {Color(15, 192, 252,255),Color(123, 29, 175,255),Color(255, 47, 185,255),Color(212, 255, 71,255),Color(27, 54, 73,255)}
BBDanceTime = 5


ENT.Type = "anim"
ENT.Base = "ttt_basegrenade_proj"
ENT.Model = Model("models/weapons/w_eq_fraggrenade_thrown.mdl")

 
ENT.DanceDistance = 300
ENT.WarningVolume = 0.25

if SERVER then
    util.AddNetworkString( "BoogieBombedPlayers")
end

function ENT:Initialize()
   -- RMH: server only. Emitting it in both realms played it twice, and the client-side copy was never
   -- stopped by the server-side StopSound in Explode.
   if SERVER then
      self.Entity:EmitSound("boogie_bomb/boogie.mp3",75,100,self.WarningVolume,CHAN_AUTO,SND_CHANGE_VOL)
   end
   return self.BaseClass.Initialize(self)
end

function ENT:Explode(tr)
    if SERVER then
        self.Entity:StopSound("boogie_bomb/boogie.mp3")
        self.Entity:SetNoDraw(true)
        self.Entity:SetSolid(SOLID_NONE)

      -- pull out of the surface
        if tr.Fraction != 1.0 then
            self.Entity:SetPos(tr.HitPos + tr.HitNormal * 0.6)
        end
        local spos = self.Entity:GetPos()
        local affect_list = {}
        for i, ent in ipairs( ents.FindInSphere( spos, self.DanceDistance) ) do
            if ent:IsPlayer() then
                if ent.IsGhost and ent:IsGhost() then
                else
                    if ent:Alive() then
                        table.insert(affect_list,ent)
                    end
                end
            end
        end        
        net.Start("BoogieBombedPlayers")
        net.WriteTable(affect_list)
        net.Broadcast()
        self:SetDetonateExact(0)
        -- RMH: the spent (invisible, non-solid) projectile was never removed and lingered all round
        self:Remove()
    end  
end

net.Receive( "BoogieBombedPlayers", function( len )
    local affected_players = net.ReadTable()
    for _,ent in ipairs(affected_players) do
        if IsValid(ent) and ent:Alive() then -- RMH: IsValid
            ent:AnimRestartGesture(GESTURE_SLOT_CUSTOM, ACT_GMOD_TAUNT_DANCE, false)
            ent:AnimSetGestureWeight(GESTURE_SLOT_CUSTOM, 1)
            -- RMH: dance music; through the RMH sound helper (positional, Music volume, rmh_snd_weapon_music)
            if RMHTTT and RMHTTT.Sound and RMHTTT.Sound.PlayMusic then
                RMHTTT.Sound.PlayMusic("boogie_bomb/boogie.mp3", {id = "boogie_" .. ent:EntIndex(), ent = ent, level = 75, toggle = "rmh_snd_weapon_music"})
            else
                ent:EmitSound("boogie_bomb/boogie.mp3")
            end
                            
                            
            local timer_name = "disco"..ent:EntIndex() -- RMH: was ent:GetName() (= nick, not unique)
            local discoball = ents.CreateClientProp()
	        discoball:SetModel( "models/XQM/Rails/gumball_1.mdl" )
	        discoball:SetParent( ent )
            discoball.timer = timer.Create(timer_name ,0.2, 2000,function() 
                -- RMH: player can leave / ball can be removed while the timer runs
                if not IsValid(ent) or not IsValid(discoball) then timer.Remove(timer_name) return end
                local disco_pos = ent:GetPos()
                disco_pos:Add(Vector(0, 0, 80))
                discoball:SetPos( disco_pos)
                local color = table.Random(BBDiscoColors) -- RMH: was a global
                discoball:SetColor(color)
            end)
	        discoball:Spawn()
            discoball:SetModelScale(0.3,0 )
                        
            local function FinishDancePlayer()
                timer.Remove(timer_name)
                if IsValid(discoball) then discoball:Remove() end -- RMH: IsValid guards
                if not IsValid(ent) then return end
                ent:AnimResetGestureSlot( GESTURE_SLOT_CUSTOM )
                ent:StopSound("boogie_bomb/boogie.mp3")
            end                
			               
            if ent == LocalPlayer() then
                hook.Add( "StartCommand", "BoogieBombPreventAction", function(ply,ucmd) 
                        --Only allow dancing players to do somethings.
                    ucmd:SetButtons(bit.band(ucmd:GetButtons(),bit.bor(IN_FORWARD,IN_BACK,IN_LEFT,IN_RIGHT,IN_MOVELEFT,IN_MOVERIGHT)))
                end)
                               
	                hook.Add("HUDPaint", "BoogieBombColorScreen",  function () 
                        if not IsValid(discoball) then return end -- RMH
                        local color = discoball:GetColor()
                        surface.SetDrawColor(color.r,color.g,color.b,10)
			            surface.DrawRect(0,0,surface.ScreenWidth(),surface.ScreenHeight())
	                end)

                end
                timer.Simple( BBDanceTime, function() 
                    FinishDancePlayer()
                    hook.Remove("StartCommand","BoogieBombPreventAction")
                    hook.Remove("HUDPaint","BoogieBombColorScreen")
                end )
            end
        end
end)

