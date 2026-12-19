AddCSLuaFile()

local hook = hook
local IsValid = IsValid
local math = math
local net = net
local player = player
local surface = surface
local string = string
local timer = timer
local util = util


SWEP.PrintName			= "Deadtector"			
SWEP.Slot				= 3
SWEP.Base               = "weapon_tttbase"
SWEP.HoldType = "revolver"
SWEP.ViewModelFOV = 90
SWEP.ViewModelFlip = true
SWEP.UseHands = true
SWEP.ViewModel				= "models/weapons/c_motion_tracker.mdl"
SWEP.WorldModel				= "models/weapons/w_motion_tracker.mdl"
SWEP.ShowViewModel = true
SWEP.ShowWorldModel = true
SWEP.Spawnable	= true
SWEP.AutoSpawnable      = true
SWEP.AmmoEnt = nil -- RMH: was "none" (TTT would ents.Create("none"))
SWEP.Kind = WEAPON_NADE
SWEP.NoSights = true

SWEP.UseDel = CurTime()

function SWEP:IdleTiming()
end

SWEP.Primary.Delay				= 0
SWEP.Primary.Recoil				= 0
SWEP.Primary.Damage				= 0
SWEP.Primary.NumShots			= 0
SWEP.Primary.Cone				= 0	
SWEP.Primary.ClipSize			= -1
SWEP.Primary.DefaultClip		= -1
SWEP.Primary.Automatic   		= false
SWEP.Primary.Ammo         		= "none"
SWEP.Secondary.Delay			= 0
SWEP.Secondary.Recoil			= 0
SWEP.Secondary.Damage			= 0
SWEP.Secondary.NumShots			= 0
SWEP.Secondary.Cone		  		= 0
SWEP.Secondary.ClipSize			= -1
SWEP.Secondary.DefaultClip		= -1
SWEP.Secondary.Automatic   		= false
SWEP.Secondary.Ammo         	= "none"
SWEP.DeploySpeed = 0.6 -- new value: takes more time to deploy



SWEP.IronSightsPos = Vector(0, 0, 0)
SWEP.IronSightsAng = Vector(0, 0, 0)

local hum = Sound("weapons/motiontracker_noise_loop.wav")

local DEADTECTOR_IDLE = 0
local DEADTECTOR_BUSY = 1
local DEADTECTOR_ERROR = 2

if CLIENT then
    SWEP.EquipMenuData = {
        type = "item_weapon",
        desc = "Locates dead bodies."
    }
 
    function SWEP:Initialize()
      self:AddHUDHelp("The Deadtector beeps to indicate a nearby body.  The beeps are more frequent the nearer a body is.  The beeps are also faster when facing the direction of a body.", "Hold the fire button on a body to identify the role -- but note that this consumes the Deadtector.", false)

      return self.BaseClass.Initialize(self)
   end
end

----textures

SWEP.Material0	 	= 'models/deadtector/deadtector_decals'
SWEP.Material1	 	= 'models/deadtector/deadtector_body'
SWEP.Material2	 	= 'models/deadtector/deadtector_rubber_matte'
SWEP.Material3   	= 'models/deadtector/deadtector_unpaintedmetal'
SWEP.Material4		= 'models/deadtector/deadtector_diamondpattern'
SWEP.Material5 		= 'models/deadtector/deadtector_glowingstuff'
SWEP.Material6 		= 'models/deadtector/deadtector_switches'
SWEP.Material7 		= 'models/deadtector/deadtector_body'
SWEP.Material8 		= 'models/deadtector/deadtector_screen'
SWEP.Material9 		= 'models/deadtector/deadtector_body'
SWEP.Material10	 	= 'models/deadtector/deadtector_decals_world'
SWEP.WorldMaterial  = 'models/deadtector/deadtector_body'
SWEP.TestTexture7    = 'models/deadtector/testtex7'
SWEP.TestTexture8    = 'models/deadtector/testtex8'
SWEP.TestTexture9    = 'models/deadtector/testtex9'


function SWEP:PreDrawViewModel(vm, ply, wep)
	vm:SetSubMaterial(0, self.Material0)
	vm:SetSubMaterial(1, self.Material1)
	vm:SetSubMaterial(2, self.Material2)
    vm:SetSubMaterial(3, self.Material3)
	vm:SetSubMaterial(4, self.Material4)
	vm:SetSubMaterial(5, self.Material5)
	vm:SetSubMaterial(6, self.Material6)
	vm:SetSubMaterial(7, self.Material7)
	vm:SetSubMaterial(8, self.Material8)
	vm:SetSubMaterial(9, self.Material9)
end

function SWEP:ViewModelDrawn(vm)
    if vm:IsValid() then
        vm:SetSubMaterial()
    end
end

function SWEP:DrawWorldModel(flags)
	self:SetSubMaterial(0, self.Material10)
	self:SetSubMaterial(1, self.Material1)
	self:SetSubMaterial(2, self.Material2)
    self:SetSubMaterial(3, self.Material3)
	self:SetSubMaterial(4, self.Material4)
	self:SetSubMaterial(5, self.Material5)
	self:SetSubMaterial(6, self.Material6)
	self:SetSubMaterial(7, self.Material7)
	self:SetSubMaterial(8, self.Material8)
	self:SetSubMaterial(9, self.Material9)
    self:DrawModel(flags)
end

-- RMH (performance): ents.FindByClass walks every entity; it ran every frame on every client even when no
-- Deadtector existed. The list is refreshed once a second now (a new one lights up within a second).
local deadtectors, nextScan = {}, 0
hook.Add( "PreRender", "Deadtector_DynamicLight", function()
		local now = RealTime()
		if now >= nextScan then
			nextScan = now + 1
			deadtectors = ents.FindByClass( "weapon_ttt_deadtector" )
		end
		if #deadtectors == 0 then return end
		for k, v in ipairs( deadtectors ) do
				if not IsValid( v ) then continue end
				
				if((!IsValid(v.Owner) or v.Owner:GetActiveWeapon() == v) and IsValid(v)) then
					local dlight = DynamicLight( v:EntIndex() )
					if ( dlight ) then
						dlight.pos = v:GetPos()
						dlight.r = 255
						dlight.g = 255
						dlight.b = 255
						dlight.brightness = 1
						dlight.Decay = 32
						dlight.Size = 32
						dlight.DieTime = CurTime() + 0.1
						dlight.Style = 5
					end
				end
		end
	end )

--------------functionality

function SWEP:SetupDataTables()
    self:NetworkVar("Int", 0, "State")
    self:NetworkVar("Int", 1, "ChargeTime")
    self:NetworkVar("Float", 0, "Begin")
    self:NetworkVar("String", 0, "Message")

    if SERVER then
        self:SetChargeTime(6)
    end
end



---equip sound ------------------

function SWEP:Deploy()
	local turnOnSounds = {"weapons/motiontracker_turnon01.wav", "weapons/motiontracker_turnon02.wav", "weapons/motiontracker_turnon03.wav"}
	local randomTurnOnSound = turnOnSounds[math.random(1, #turnOnSounds)]
	self:EmitSound(randomTurnOnSound)
	timer.Simple( 0.75, function()	
	end)
	
	return true
end

	
---detecting mechanic ------------------	

SWEP.LastBeep = 0
function SWEP:Think()
    if CLIENT then		
		local maxRange = 1024
        -- RMH: owner guard; FindByClass instead of scanning ents.GetAll() every frame
        if not IsValid(self.Owner) then return end
        -- RMH perf: tracked ragdoll list instead of a full entity scan every frame while held
        local anoms = RMH_EntsByClass and RMH_EntsByClass("prop_ragdoll") or ents.FindByClass("prop_ragdoll")
        local dist = maxRange + 1
        local ent = nil
        for k, v in pairs(anoms) do
            local pos = v:GetPos()
            local dek = pos - self.Owner:GetShootPos()
            local aimvec = self.Owner:GetAimVector()
            local sos = dek:GetNormalized()
            local dot = sos:Dot(aimvec)
            local clampdot = (1 - math.Clamp(dot, 0, 0.5))
            if v:GetPos():Distance(self.Owner:GetPos()) * clampdot < dist then
                dist = v:GetPos():Distance(self.Owner:GetPos()) * clampdot
                ent = v
            end
        end
        if dist < maxRange then
            if self.LastBeep + dist / 1000 - CurTime() <= 0 then
                self.LastBeep = CurTime() + 0.3
                self.Owner:EmitSound(Sound("weapons/motiontracker_blep02.wav"), 100, 100)
            end
        end
    end
end

---scanning mechanic ------------------

if SERVER then

    local function validbody(body)
        return CORPSE.GetPlayerNick(body, false) ~= false
    end

    local function bodyply(body)
        local ply

        if body.sid64 then
            ply = player.GetBySteamID64(body.sid64)
        elseif body.sid == "BOT" then
            ply = player.GetByUniqueID(body.uqid)
        else
            ply = player.GetBySteamID(body.sid)
        end

        if not IsValid(ply) then return false end

        return ply
    end

    function SWEP:Reset()
        self:StopSound(hum) -- RMH: the scan hum is a looping wav; it was never stopped
        self:SetState(DEADTECTOR_IDLE)
        self:SetBegin(-1)
        self:SetMessage('')
        self.Target = nil
    end

    function SWEP:Error(msg)
        self:StopSound(hum) -- RMH
        self:SetState(DEADTECTOR_ERROR)
        self:SetBegin(CurTime())
        self:SetMessage(msg)

        self:GetOwner():EmitSound( 'hl1/fvox/buzz.wav' )
        self.Target = nil

        timer.Simple(3 * 0.75, function()
            if IsValid(self) then self:Reset() end
        end)
    end

    function SWEP:DoDeadtectorScanFailure()
        self:Error("DEADTECTOR:  Error: Scan subject must be deceased.")
    end

    function SWEP:DoDiscloseRole(body)
        local ply = bodyply(body)
        if not IsPlayer(ply) or (ply:Alive() and not ply:IsSpec()) then
            self:DoDeadtectorScanFailure()
            return
        end

        local owner = self:GetOwner()
		local playername = ply:Nick()
		local playerrole = ply:GetRoleString()
		--successful deadtector scan
		for i = 0, 40 do
			timer.Simple(0.1*i,function()
				if IsValid(owner) then			
					owner:PrintMessage(HUD_PRINTCENTER, string.sub( " " .. playername .. "'s role was: " .. playerrole ..".",1,i))
				end
			end)
		end
		owner:PrintMessage(HUD_PRINTTALK, "DEADTECTOR:  " .. playername .. "'s role was: " .. playerrole ..".")
        self:Remove()
        self:Reset()
    end

    function SWEP:ScanComplete()
		self:GetOwner():EmitSound('hl1/fvox/bell.wav')

        self:DoDiscloseRole(self.Target)
    end

    function SWEP:Begin(body, bone)
        local ply = bodyply(body)

        if not ply then self:Error("DEADTECTOR:  Error: Invalid scan subject.") return end

        self:SetState(DEADTECTOR_BUSY)
        self:SetBegin(CurTime())
		local playername = ply:Nick()
        self:SetMessage("DEADTECTOR:  Scanning " .. playername .. "'s role...")

       --self:GetOwner():EmitSound(hum, 75, math.random(98, 102), 1)
		self:EmitSound(hum, 75, math.random(98, 102), 1)
        self.Target = body
        self.Bone = bone
    end

    function SWEP:Think()
        if self:GetState() == DEADTECTOR_BUSY then
            -- RMH: dropped/ownerless while scanning, or target removed
            if not IsValid(self:GetOwner()) or not IsValid(self.Target) then self:Reset() return end
            if self:GetBegin() + self:GetChargeTime() <= CurTime() then
                self:ScanComplete()
            elseif not self:GetOwner():KeyDown(IN_ATTACK) or self:GetOwner():GetEyeTrace(MASK_SHOT_HULL).Entity ~= self.Target then
                self:Error("DEADTECTOR:  Error: Scan interrupted.")
            end
        end
    end

    function SWEP:PrimaryAttack()
        if self:GetState() ~= DEADTECTOR_IDLE then return end

        local owner = self:GetOwner()
        local tr = owner:GetEyeTrace(MASK_SHOT_HULL)
        local pos = owner:GetPos()

        if tr.HitPos:Distance(pos) > 64 then return end
        if GetRoundState() ~= ROUND_ACTIVE then return end

        local ent = tr.Entity
        if IsValid(ent) and ent:GetClass() == "prop_ragdoll" and validbody(ent) then
            self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
            self:Begin(ent, tr.PhysicsBone)
        end
    end

    function SWEP:Holster()
		local switchOffSounds = {"weapons/motiontracker_turnoff01.wav", "weapons/motiontracker_turnoff02.wav"}
		local randomSwitchOffSound = switchOffSounds[math.random(1, #switchOffSounds)]
		self:EmitSound(randomSwitchOffSound)
        self:Reset()
        return true
    end

    function SWEP:OnRemove()
        self:StopSound(hum) -- RMH: removed mid-scan (scan finished, round restart)
    end
end

if CLIENT then

    -- RMH: CRHUD only exists with Custom Roles; fall back to a simple bar under vanilla/ToT
    local function PaintBar(x, y, w, col, msg, progress)
        if CRHUD and CRHUD.PaintProgressBar then
            return CRHUD:PaintProgressBar(x, y, w, col, msg, progress)
        end
        local h = 20
        local bx = x - w / 2
        surface.SetDrawColor(0, 0, 0, 180)
        surface.DrawRect(bx, y - h / 2, w, h)
        surface.SetDrawColor(col.r, col.g, col.b, col.a)
        surface.DrawRect(bx + 2, y - h / 2 + 2, (w - 4) * math.Clamp(progress, 0, 1), h - 4)
        draw.SimpleText(msg or "", "TabLarge", x, y - h, COLOR_WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end

    -- RMH perf: cached bar colours (the error one is updated in place) instead of a new Color every frame
    local COLOR_PROGRESS = Color(0, 255, 0, 155)
    local COLOR_ERROR = Color(200, 0, 0, 155)

    function SWEP:DrawHUD()
        local state = self:GetState()
        self.BaseClass.DrawHUD(self)

        if state == DEADTECTOR_IDLE then return end

        local charge = self:GetChargeTime()
        local time = self:GetBegin() + charge

        local x = ScrW() / 2.0
        local y = ScrH() / 2.0

        y = y + (y / 3)

        local w = 255

        if state == DEADTECTOR_BUSY then
            if time < 0 then return end
            local progress = math.min(1, 1 - ((time - CurTime()) / charge))
            PaintBar(x, y, w, COLOR_PROGRESS, self:GetMessage(), progress)
        elseif state == DEADTECTOR_ERROR then
            COLOR_ERROR.r = 200 + math.sin(CurTime() * 32) * 50
            PaintBar(x, y, w, COLOR_ERROR, self:GetMessage(), 1)
        end
    end

    function SWEP:PrimaryAttack() return false end
end

function SWEP:DryFire() return false end