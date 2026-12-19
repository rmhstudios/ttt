
AddCSLuaFile()
SWEP.CSMuzzleX = true

if CLIENT then
   SWEP.PrintName = "Seekgull in a Can"
   SWEP.Slot = 3
   SWEP.Icon = "vgui/ttt/icon_nades"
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
SWEP.BodyMaterial	 	= 'seekgull/seekgull_body'
SWEP.PinMaterial	 	= 'seekgull/seekgull_handle'
SWEP.RimMaterial		= 'seekgull/seekgull_rim'
SWEP.SealMaterial		= 'seekgull/seekgull_seal'
SWEP.WorldMaterial 		= 'seekgull/models/items/w_grenadesheet'
SWEP.TopMaterial 		= 'seekgull/seekgull_top'
-- /new

SWEP.Kind = WEAPON_NADE
SWEP.AutoSpawnable = true
SWEP.AllowDrop = true
SWEP.NoSights = true
SWEP.detonate_timer     = 1.25



function SWEP:GetGrenadeName()
   return "ttt_seekgull_proj"
end


if CLIENT then
   SWEP.EquipMenuData = {
      type = "Grenade",
      desc = "A highly explosive grenade.\n\nCareful! It can explode in your hand if you \ncook it too long!"
   }
   
    function SWEP:Initialize()
      self:AddHUDHelp("Throw the can to spawn a Seekgull.  It will fly to the furthest player and leave a trail leading to them.", "Try throwing the can up into the air to make the trail easy to see!", false)

      return self.BaseClass.Initialize(self)
   end
end

function SWEP:PreDrawViewModel(vm, ply, wep)
	vm:SetSubMaterial(0, self.TopMaterial)
	vm:SetSubMaterial(1, self.PinMaterial)
	vm:SetSubMaterial(2, self.RimMaterial)
    vm:SetSubMaterial(3, self.BodyMaterial)
	vm:SetSubMaterial(4, self.SealMaterial)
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
