AddCSLuaFile()
SWEP.CSMuzzleX = true

-- RMH: resource is server-only; unguarded it errored the client copy of this shared file
if SERVER then
resource.AddFile("materials/vgui/ttt/liftgrenade/icon_liftgren.vmt")
resource.AddFile("materials/vgui/ttt/liftgrenade/icon_liftgren.vtf")
end

if CLIENT then
   SWEP.PrintName = "Lift Grenade"
   SWEP.Slot = 3
   SWEP.Icon = "vgui/ttt/liftgrenade/icon_liftgren"
   SWEP.IconLetter = "O"
end

SWEP.Base = "weapon_tttbasegrenade"
SWEP.HoldType = "grenade"


SWEP.UseHands = true
SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 72 -- = 72
SWEP.ViewModel = Model( "models/weapons/c_grenade.mdl" )
SWEP.WorldModel = Model( "models/weapons/w_grenade.mdl" )

--new
SWEP.BodyMaterial	 	= 'liftgrenade/lift_grenade_body'
SWEP.PinMaterial	 	= 'liftgrenade/lift_grenade_handle'
SWEP.WorldMaterial 		= 'liftgrenade/lift_grenade_w'
-- /new

SWEP.Kind = WEAPON_NADE
SWEP.AutoSpawnable = true
SWEP.AllowDrop = true
SWEP.NoSights = true
SWEP.detonate_timer     = 2.5

function SWEP:GetGrenadeName()
   return "ttt_liftgren_proj"
end



if CLIENT then
   SWEP.EquipMenuData = {
      type = "Grenade",
      desc = "A grenade for making things lift."
   }
   
    function SWEP:Initialize()
      self:AddHUDHelp("The Lift Grenade does no damage and instead levitates anything in its radius into the sky for 4.5 seconds.", "Use it on enemies to immobilise them or on yourself to get to higher ground.", false)

      return self.BaseClass.Initialize(self)
   end
end

function SWEP:PreDrawViewModel(vm, ply, wep)
	vm:SetSubMaterial(1, self.PinMaterial)
    vm:SetSubMaterial(3, self.BodyMaterial)
end

function SWEP:ViewModelDrawn(vm)
    if vm:IsValid() then
        vm:SetSubMaterial()
    end
end

function SWEP:DrawWorldModel(flags)
    -- RMH (performance): the override only needs setting once, not on every draw of every floor grenade
    if self.RMH_WorldMatSet ~= self.WorldMaterial then
        self:SetSubMaterial(0, self.WorldMaterial)
        self.RMH_WorldMatSet = self.WorldMaterial
    end
    self:DrawModel(flags)
end

function SWEP:PullPin()
	self.BaseClass.PullPin(self)
	self:SendWeaponAnim(ACT_VM_PULLBACK_HIGH)
end