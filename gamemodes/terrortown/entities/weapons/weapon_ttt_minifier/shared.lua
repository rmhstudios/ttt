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

-- RMH balance: shrinking halved your health, which cancelled out the smaller hitbox and made the item a
-- straight downgrade. The fraction of health kept is now a convar (default 75%).
local RMH_CVar = (RMHTTT and RMHTTT.CVar) or function(n, d, h, mn, mx) return CreateConVar(n, tostring(d), {FCVAR_ARCHIVE, FCVAR_REPLICATED}, h, mn, mx) end
local cv_hp = RMH_CVar("rmh_minifier_health", 0.75, "Fraction of health (and max health) kept while minified (original 0.5)", 0.1, 1)

-- RMH: the camera shrinks with you. The model was scaled to half size but the eyes stayed at full height, so a
-- minified player still saw the world from a normal player's head. Standing and crouched eye heights are halved
-- (on both realms: the view offset is predicted) and put back when you grow again, drop it or the round resets.
local function ShrinkView(ply, scale)
    if not ply.RMH_MiniView then
        ply.RMH_MiniView = {ply:GetViewOffset(), ply:GetViewOffsetDucked()}
    end
    ply:SetViewOffset(ply.RMH_MiniView[1] * scale)
    ply:SetViewOffsetDucked(ply.RMH_MiniView[2] * scale)
end

local function RestoreView(ply)
    local v = ply.RMH_MiniView
    if not v then return end
    ply:SetViewOffset(v[1])
    ply:SetViewOffsetDucked(v[2])
    ply.RMH_MiniView = nil
end

function SWEP:Minify()
    if not IsValid(self.Owner) then return end -- RMH
    ShrinkView(self.Owner, 0.5) -- RMH
    self.Owner.RMH_Minified = true -- RMH: lets the round reset restore max health
    self.RMH_HPFrac = cv_hp:GetFloat() -- RMH: remembered so UnMinify undoes exactly this
    self.Owner:SetModelScale( 0.5, 1 )
    if SERVER then self.Owner:SetMaxHealth( math.floor(100 * self.RMH_HPFrac) ) end --beevis said so (RMH: was 50)
    self.Owner:SetHealth( math.max(1, math.floor(self.Owner:Health( ) * self.RMH_HPFrac)) ) -- RMH: was * 0.5
    self.Owner:SetGravity( 1.5 )
    self.minified = true
end

function SWEP:UnMinify()
    if not IsValid(self.Owner) then self.minified = false return end -- RMH
    self.Owner.RMH_Minified = nil
    RestoreView(self.Owner) -- RMH
    self.Owner:SetModelScale( 1, 1 )
    if SERVER then self.Owner:SetMaxHealth( 100 ) end --beevis said so
    self.Owner:SetHealth( math.ceil(self.Owner:Health( ) / (self.RMH_HPFrac or 0.5)) ) -- RMH: was * 2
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
	RestoreView(v) -- RMH: only players this changed
	-- RMH: max health was never restored (TTT does not reset it on spawn)
	if SERVER and v.RMH_Minified then
		v:SetMaxHealth( 100 )
		v.RMH_Minified = nil
	end
    end
end
)
-- RMH: a minified player who dies and is brought back (defib, respawn events) gets their normal eye height back
if SERVER then
    hook.Add("PlayerSpawn", "RMH_MinifierView", function(ply)
        if ply.RMH_MiniView then RestoreView(ply) end
    end)
end
