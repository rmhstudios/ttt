AddCSLuaFile()

resource.AddFile( "sound/boogie_bomb/boogie.mp3" )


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
   self.Entity:EmitSound("boogie_bomb/boogie.mp3",75,100,self.WarningVolume,CHAN_AUTO,SND_CHANGE_VOL)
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
    end  
end

net.Receive( "BoogieBombedPlayers", function( len )
    local affected_players = net.ReadTable()
    for _,ent in ipairs(affected_players) do
        if ent:Alive() then
            ent:AnimRestartGesture(GESTURE_SLOT_CUSTOM, ACT_GMOD_TAUNT_DANCE, false)
            ent:AnimSetGestureWeight(GESTURE_SLOT_CUSTOM, 1)
            ent:EmitSound("boogie_bomb/boogie.mp3")
                            
                            
            local timer_name = "disco"..ent:GetName()
            local discoball = ents.CreateClientProp()
	        discoball:SetModel( "models/XQM/Rails/gumball_1.mdl" )
	        discoball:SetParent( ent )
            discoball.timer = timer.Create(timer_name ,0.2, 2000,function() 
                local disco_pos = ent:GetPos()
                disco_pos:Add(Vector(0, 0, 80))
                discoball:SetPos( disco_pos)
                color,_ = table.Random(BBDiscoColors)
                discoball:SetColor(color)
            end)
	        discoball:Spawn()
            discoball:SetModelScale(0.3,0 )
                        
            local function FinishDancePlayer()
                ent:AnimResetGestureSlot( GESTURE_SLOT_CUSTOM )
                timer.Remove(timer_name)
                ent:StopSound("boogie_bomb/boogie.mp3")
                discoball:Remove()
            end                
			               
            if ent == LocalPlayer() then
                hook.Add( "StartCommand", "BoogieBombPreventAction", function(ply,ucmd) 
                        --Only allow dancing players to do somethings.
                    ucmd:SetButtons(bit.band(ucmd:GetButtons(),bit.bor(IN_FORWARD,IN_BACK,IN_LEFT,IN_RIGHT,IN_MOVELEFT,IN_MOVERIGHT)))
                end)
                               
	                hook.Add("HUDPaint", "BoogieBombColorScreen",  function () 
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

