if SERVER then
    AddCSLuaFile() 
end
 
if CLIENT then
    SWEP.PrintName = "Door Locker"
    SWEP.Slot = 7
    SWEP.DrawAmmo = true
    SWEP.DrawCrosshair = true
       
    SWEP.Icon = "vgui/ttt/locker2.png"
 
   SWEP.EquipMenuData = {
      type = "item_weapon",
      desc = [[Allows you to lock a door for
        a short period of time! People can also
        shoot your doors down!! ]]
   };
end
 
SWEP.Author                              = "Exho"
SWEP.HoldType                    = "pistol" -- RMH: was "normal" (pistol model hanging at the hip in third person)
SWEP.Base                                = "weapon_tttbase"
SWEP.Kind                                = WEAPON_EQUIP
SWEP.CanBuy                      = { ROLE_TRAITOR }
SWEP.Spawnable                   = true
SWEP.AdminSpawnable              = true
SWEP.AutoSpawnable               = false
 
-- RMH: hands-rigged c_pistol (player's own hands) instead of v_pistol's baked HEV hands
SWEP.ViewModel           = "models/weapons/c_pistol.mdl"
SWEP.WorldModel          = "models/weapons/w_pistol.mdl"
SWEP.UseHands            = true
SWEP.ViewModelFlip               = false
SWEP.ViewModelFOV                = 54
 
SWEP.Primary.Ammo        = "none"
SWEP.Primary.Delay       = 2
SWEP.Secondary.Delay     = 2
SWEP.Primary.ClipSize    = 5
SWEP.Primary.ClipMax     = 5
SWEP.Primary.DefaultClip = 5
SWEP.Primary.Automatic   = false
 
SWEP.DoorHealth			= 300 -- How much health the doors have
SWEP.LockRange			= 80 -- How close you have to be to the door to lock it 
SWEP.LockTime 			= 30 -- How long it stays locked
SWEP.CooldownTime 		= 10 -- How long the door has to cool down before being locked again
SWEP.DoorLock 			= true -- Do the doors automatically unlock?
SWEP.DoorBreak 			= true -- Do the doors break?

-- RMH: CustomMsg was never defined anywhere (it came from another Exho addon), so locking a door raised a
-- Lua error right after "lock" fired -- before the auto-unlock timer was created, leaving the door locked
-- for the rest of the round. Local fallback that prints to the player's chat.
local function CustomMsg( ply, msg, col )
        if SERVER and IsValid( ply ) and ply:IsPlayer() then
                ply:PrintMessage( HUD_PRINTTALK, msg )
        end
end

-- RMH: the damage hook below is a plain function (no `self`); it read self.DoorBreak -> Lua error
local DOOR_BREAK = SWEP.DoorBreak

local DCheck -- RMH: was a global function (generic name); defined below
 
function SWEP:PrimaryAttack()
        if not self:CanPrimaryAttack() then return end
        self:SetNextPrimaryFire(CurTime()+self.Primary.Delay)
        self:SetNextSecondaryFire(CurTime()+self.Secondary.Delay)
       
        if not IsValid(self.Owner) then return end -- RMH
        local pos = self.Owner:GetShootPos()
        local ang = self.Owner:GetAimVector()
        local tracedata = {}
        tracedata.start = pos
        tracedata.endpos = pos+(ang*self.LockRange)
        tracedata.filter = self.Owner
        local trace = util.TraceLine(tracedata)
       
        local door = trace.Entity
        if not IsValid(door) then return end -- RMH: aiming at nothing/the world used to error
        if DCheck( door, self.Owner ) then
               
                if SERVER then -- I decided to do this instead of using SWEP delays.
                        if door:GetNWBool("DoorCooldown") then
                                local timel = timer.TimeLeft(door:EntIndex() .. "_CoolDown") or 0 -- RMH: nil if timer gone
                                local timel = math.Round( math.Clamp(timel, 0, self.CooldownTime))
                                CustomMsg(self.Owner, "This door is cooling down for " .. timel .. " more seconds!", Color(200,0,0))
                                return false
                        end
                end
               
                if not door:GetNWBool("TTTLocked") then
                        self:TakePrimaryAmmo(1)
                       
                        if SERVER then
                                door:SetNWEntity("DoorOwner", self.Owner) -- Sets the locker of that specific door
                                door:EmitSound( "doors/door_metal_medium_close1.wav" )
                                door:Fire("lock", "", 0)
                                door:SetNWBool("TTTLocked", true)
                               
                                local prehealth = self.DoorHealth -- Why not use health? Cause it breaks a lot...
                                door:SetNWInt(door:EntIndex() .. "_health", prehealth)
                               
                                DamageLog(self.Owner:Nick() .. " locked a door")
                                CustomMsg(self.Owner, "Door locked!", Color(0,255,0))
                               
                                if self.DoorLock then
                                        local tname = door:EntIndex() .. "DoorLockedTime"
                                        timer.Create(tname, self.LockTime, 1, function()
                                                -- RMH: door can be gone (map cleanup / broken); the owner was cleared
                                                -- before being messaged, and SetNWEntity(nil) is invalid (use NULL)
                                                if not IsValid(door) then return end
                                                door:Fire( "unlock", "", 0 )
                                                door:EmitSound( "doors/door1_move.wav" )
                                                door:SetNWBool("TTTLocked", false)
                                                CustomMsg(door:GetNWEntity("DoorOwner"), "One of your doors has unlocked due to time!", Color(255,255,0))
                                                door:SetNWEntity("DoorOwner", NULL)
                                        end)
                                end
                                door:SetNWFloat("LockedUntil", CurTime() + self.LockTime) -- Used for the DrawHUD timer
                        end
                elseif door:GetNWBool("TTTLocked") then
                        if SERVER then
                                CustomMsg(self.Owner, "This door is already locked!", Color(255,255,0))
                        end
                end
        end
end
 
function SWEP:SecondaryAttack()
        -- Allows the player to unlock their door
        if not self:CanSecondaryAttack() then return end
        self:SetNextSecondaryFire(CurTime()+self.Primary.Delay) -- RMH: was SetNextPrimaryFire, so unlocking had no cooldown
       
        if not IsValid(self.Owner) then return end -- RMH
        local pos = self.Owner:GetShootPos()
        local ang = self.Owner:GetAimVector()
        local tracedata = {}
        tracedata.start = pos
        tracedata.endpos = pos+(ang* (self.LockRange * 1.5))
        tracedata.filter = self.Owner
        local trace = util.TraceLine(tracedata)
       
        local door = trace.Entity
        if not IsValid(door) then return end -- RMH: aiming at nothing/the world used to error
       
        if (door:GetNWBool("TTTLocked") == true and DCheck( door, self.Owner ) ) then
                local locker = door:GetNWEntity("DoorOwner")
                local wannabe = self.Owner
               
                if SERVER then
                        if ( locker == wannabe and IsValid(locker) ) then
                                CustomMsg(locker, "Door Unlocked!", Color(0,255,0))
                                door:SetNWBool("TTTLocked", false)
                                door:EmitSound( "buttons/latchunlocked2.wav" )
                                door:Fire( "unlock", "", 0 )
                                timer.Destroy(door:EntIndex() .. "DoorLockedTime")
                                DamageLog(locker:Nick() .. " unlocked their door")
                               
                                door:SetNWBool("DoorCooldown", true)
                                timer.Create(door:EntIndex() .. "_CoolDown", self.CooldownTime, 1, function()
                                        if not IsValid(door) then return end -- RMH
                                        door:SetNWBool("DoorCooldown", false)
                                        -- You lock then unlock a door and it will have to cool down for a short time before being used again.
                                        -- This is to prevent exploting of health with it
                                end)
                        elseif (locker ~= wannabe and IsValid(locker) ) then
                                CustomMsg(wannabe, "This is not your door to unlock!", Color(200,0,0))
                                CustomMsg(locker, Format("%s has tried to unlock your door!", wannabe:Nick() ), Color(200,0,0))
                        end
                end
        end
end
 
-- RMH perf: constant HUD colours cached instead of allocated every frame (read-only in draw.*)
local COL_LOCK_BG = Color(10,10,10,200)
local COL_LOCK_RED = Color(255, 40, 40,255)
local COL_LOCK_TEXT = Color(255, 255, 255)
function SWEP:DrawHUD()
        if not IsValid(self.Owner) then return end -- RMH
        local tr = self.Owner:GetEyeTrace() -- Simplified trace because I dont care about distance
        local door = tr.Entity
        if IsValid(door) and door:GetNWBool("TTTLocked") then
                        local timeleft = math.Clamp(  door:GetNWFloat("LockedUntil", 0)-CurTime(), 0, self.LockTime  )
                        local timeleft = math.Round(timeleft,1)
                        local owner = door:GetNWEntity("DoorOwner")
                        local dhealth = door:GetNWInt(door:EntIndex() .. "_health")
                        local dhealth = math.Clamp(dhealth, 0, self.DoorHealth)
                        self.DrawCrosshair = false -- Hides the crosshair to make things look neater
               
                        local w = ScrW()
                        local h = ScrH()
                        local x_axis, y_axis, width, height = w/2-w/14, h/2.8, w/7, h/20
                        draw.RoundedBox(2, x_axis, y_axis, width , height, COL_LOCK_BG) -- Onscreen stuff
                        -- RMH: owner may have left (owner:Nick() on NULL errored every frame)
                        draw.SimpleText("Door locked by " ..(IsValid(owner) and owner:Nick() or "?"), "Trebuchet24", w/2, h/2.8 + height/2, COL_LOCK_RED, 1, 1)
                        draw.RoundedBox(2, x_axis, y_axis * 1.3, width, height * 2, COL_LOCK_BG)
                        draw.SimpleText("Health: "..dhealth, "Trebuchet24", w/2, h/2.8 + height*2.6, COL_LOCK_TEXT, 1, 1)
                        if self.DoorLock then
                                draw.SimpleText("Unlocks in: "..timeleft, "Trebuchet24", w/2, h/2.8 + height*3.5, COL_LOCK_TEXT, 1, 1)
                        end
        else
                self.DrawCrosshair = true -- Shows the crosshair again
        end
end
 
-- Runs the entity through a series of checks to make sure its the right type of door
DCheck = function( prop, ply )
        if not IsValid( prop ) then return false end -- RMH: removed console spam on every miss
        -- Do NOT check if the player is valid, it causes issues with the Entity Damage function
       
         -- These types will not work because they cannot recieve a health value no matter what I try
        local b_list = { "func_door", "func_door_rotating" }
        local object = prop:GetClass()
       
        for h, i in pairs(b_list) do
                if (object == "prop_door_rotating" and IsValid(prop) and object ~= i) then
                        return true
                elseif object == i then
                        -- RMH: the damage hook calls DCheck without a player, so every bullet hitting a
                        -- func_door raised a Lua error here (ply:ChatPrint on nil)
                        if SERVER and IsValid(ply) then
                                ply:ChatPrint("This door is incompatible with the Locker!")
                        end
                        return false
                end
        end
end
 
if SERVER then
        local function Sparkify( ent )
                -- Who doesnt like a little pyrotechnics eh?
                ent:EmitSound( "physics/wood/wood_crate_break3.wav" )
                local effectdata = EffectData()
                effectdata:SetOrigin( ent:GetPos() + ent:OBBCenter() )
                effectdata:SetMagnitude( 5 )
                effectdata:SetScale( 2 )
                effectdata:SetRadius( 5 )
                util.Effect( "Sparks", effectdata )
        end
        -- This could probably go in autorun too; it checks if the door needs to be destroyed.
        local function DoorTakeDamage( prop, dmginfo ) -- RMH: was a global function
                if ( DCheck( prop ) and prop:GetNWBool("TTTLocked") ) then
                        local dmgtaken = dmginfo:GetDamage()
                        local doorhealth = prop:GetNWInt(prop:EntIndex() .. "_health")
                       
                        if IsPlayer(dmginfo:GetAttacker()) then
                                DamageLog(dmginfo:GetAttacker():Nick() .. " damaged a locked door for " .. dmgtaken .. "dmg")
                        else return end
                       
                        prop:SetNWInt(prop:EntIndex() .. "_health", doorhealth - dmgtaken)
                       
                        if prop:GetNWInt(prop:EntIndex() .. "_health") <= 1 then
                                local d_own = prop:GetNWEntity("DoorOwner")
                                local d_name = IsValid(d_own) and d_own:Nick() or "<disconnected>" -- RMH: owner may have left
                                if not IsPlayer(dmginfo:GetAttacker()) then -- Damage log stuff
                                        CustomMsg(d_own, "One of your doors has been destroyed!", Color(255,0,0))
                                        DamageLog(d_name .. "'s door has been destroyed")
                                else
                                        DamageLog(dmginfo:GetAttacker():Nick() .. " destroyed the locked door of " .. d_name) -- Use format
                                        CustomMsg(d_own, "One of your doors has been destroyed!", Color(255,0,0))
                                end
                               
                                prop:Fire( "unlock", "", 0 )
                                timer.Destroy(prop:EntIndex() .. "DoorLockedTime")
                                timer.Destroy(prop:EntIndex() .. "ClientLockTime")
                                prop:SetNWBool("TTTLocked", false)
                               
                                if DOOR_BREAK == false then -- RMH: was self.DoorBreak (self is nil here)
                                        prop:Fire( "unlock", "", 0 )
                                        prop:Fire( "open", "", 0 )
                                        Sparkify(prop)
                                else
                                        -- Now we create a prop version of the door to be knocked down for looks
                                        local dprop = ents.Create( "prop_physics" )
                                        dprop:SetCollisionGroup(COLLISION_GROUP_WEAPON) -- This
                                        dprop:SetMoveType(MOVETYPE_VPHYSICS) -- This
                                        dprop:SetSolid(SOLID_BBOX) -- And this, prevent against the prop from clipping horribly into the wall
                                        dprop:SetPos( prop:GetPos() + Vector(0, 0, 2))
                                        dprop:SetAngles( prop:GetAngles() )
                                        dprop:SetModel( prop:GetModel() )
                                        dprop:SetSkin( prop:GetSkin() ) -- This makes sure the doors are identical
                                        -- Removes the actual door and spawns the prop, might have to switch them around
                                        prop:Remove()
                                        dprop:Spawn()
                                       
                                        Sparkify(dprop)
                                end
                        end
                end
        end
        hook.Add("EntityTakeDamage","BreachAndClear",DoorTakeDamage)
end
 
-- RMH: compared the entity itself to the string "prop_door_rotating" (never true) and passed nil to
-- SetNWEntity/SetNWFloat; also clear the cooldown timers/flags. Server-side only.
if SERVER then
hook.Add("TTTPrepareRound", "FixAllYallDoors",function()
        -- RMH (performance): the doors were just re-created by the map cleanup, so these are almost always already
        -- the defaults; only write what differs (each write is networked, in the heaviest tick of the round)
        for e,f in ipairs( ents.FindByClass( "prop_door_rotating" ) ) do
                if f:GetNWBool("TTTLocked", false) then f:SetNWBool("TTTLocked", false) end
                if f:GetNWBool("DoorCooldown", false) then f:SetNWBool("DoorCooldown", false) end
                if IsValid(f:GetNWEntity("DoorOwner")) then f:SetNWEntity("DoorOwner", NULL) end
                if f:GetNWFloat("LockedUntil", 0) ~= 0 then f:SetNWFloat("LockedUntil", 0) end
                timer.Remove(f:EntIndex() .. "DoorLockedTime")
                timer.Remove(f:EntIndex() .. "_CoolDown")
        end
end)
end