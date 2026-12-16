if SERVER then
   AddCSLuaFile( "shared.lua" )
   resource.AddFile("materials/vgui/ttt/lykrast/icon_minifier.vmt") -- RMH: lower-case path
end

if( CLIENT ) then
    SWEP.PrintName = "Minifier";
    SWEP.Slot = 7;
    SWEP.DrawAmmo = false;
    SWEP.DrawCrosshair = false;
    SWEP.Icon = "vgui/ttt/lykrast/icon_minifier"; -- RMH: lower-case path (case-sensitive filesystems)
 
   SWEP.EquipMenuData = {
      type = "item_weapon",
      desc = "Activate it to become smaller\nbut more vulnerable."
   };

end

SWEP.Author= "Lykrast"


SWEP.Base = "weapon_tttbase"
SWEP.Spawnable= false
SWEP.AdminSpawnable= true
SWEP.HoldType = "slam"
 
SWEP.Kind = WEAPON_EQUIP2
SWEP.CanBuy = {ROLE_TRAITOR}
 
SWEP.ViewModelFOV= 60
SWEP.ViewModelFlip= false
SWEP.ViewModel      = "models/weapons/c_slam.mdl"
SWEP.WorldModel      = "models/weapons/w_slam.mdl"
SWEP.UseHands	= true
 
 --- PRIMARY FIRE ---
SWEP.Primary.Delay= 1
SWEP.Primary.Recoil= 0
SWEP.Primary.Damage= 0
SWEP.Primary.NumShots= 1
SWEP.Primary.Cone= 0
SWEP.Primary.ClipSize= -1
SWEP.Primary.DefaultClip= -1
SWEP.Primary.Automatic   = false
SWEP.Primary.Ammo         = "none"
SWEP.NoSights = true

function SWEP:Minify()
    if not IsValid(self.Owner) then return end -- RMH
    self.Owner.RMH_Minified = true -- RMH: lets the round reset restore max health
    self.Owner:SetModelScale( 0.5, 1 )
    if SERVER then self.Owner:SetMaxHealth( 50 ) end --beevis said so
    self.Owner:SetHealth( self.Owner:Health( ) * 0.5 )
    self.Owner:SetGravity( 1.5 )
    self.minified = true
end

function SWEP:UnMinify()
    if not IsValid(self.Owner) then self.minified = false return end -- RMH
    self.Owner.RMH_Minified = nil
    self.Owner:SetModelScale( 1, 1 )
    if SERVER then self.Owner:SetMaxHealth( 100 ) end --beevis said so
    self.Owner:SetHealth( self.Owner:Health( ) * 2 )
    self.Owner:SetGravity( 1 )
    self.minified = false
end

function SWEP:PrimaryAttack()

self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

-- RMH: toggling in re-run (not first-time) prediction flipped the client's state back and forth
if not IsFirstTimePredicted() then return end

if ( self.minified ) then
    self:UnMinify()
else
    self:Minify()
end

end
 
function SWEP:PreDrop()

if ( self.minified ) then
    self:UnMinify()
end
 
end

-- RMH: removed without being dropped (stripped, round restart) -> the player stayed tiny with 50 max HP
function SWEP:OnRemove()
    if self.minified and IsValid(self:GetOwner()) then
        self:UnMinify()
    end
end

hook.Add("TTTPrepareRound", "UnMinifyAll",function()
    for k, v in pairs(player.GetAll()) do
        v:SetModelScale( 1, 1 )
        v:SetGravity( 1 )
	v.minified = false
	-- RMH: max health was never restored (TTT does not reset it on spawn)
	if SERVER and v.RMH_Minified then
		v:SetMaxHealth( 100 )
		v.RMH_Minified = nil
	end
    end
end
)