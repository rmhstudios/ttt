if CLIENT then
	SWEP.PrintName = "Painkillers"
	SWEP.Author = "Corvatile"
	SWEP.Instructions	= 'Left click to take painkillers.'
	SWEP.Slot = 7 -- add 1 to get the slot number key
	SWEP.Icon = "vgui/ttt/icon_painkillers"
	
	SWEP.ViewModelFOV  = 55
	SWEP.ViewModelFlip = false
	
	SWEP.EquipMenuData = {
	type = "Health Item",
	desc = "Grants a health boost which heals the user to full but decays over time."
	};
end

CreateConVar("ttt_painkillers_decayrate", 2, {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Rate in seconds that the painkillers deduct 1 point of temporary health from the player (default 2)", 0.5,10)
CreateConVar("ttt_painkillers_limitedstock", 1, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Whether or not the Painkillers have limited stock i.e. cannot be purchased more than once per player (default 1)")

SWEP.Base				= "weapon_tttbase"

SWEP.HoldType			= "slam"
SWEP.AutoSpawnable		= false
SWEP.AllowDrop = true
SWEP.IsSilent = false
SWEP.NoSights = true
SWEP.Kind = WEAPON_EQUIP2

SWEP.Primary.Recoil		= 3.75
SWEP.Primary.Automatic	= false

SWEP.Primary.ClipSize	 = -1
SWEP.Primary.ClipMax	  = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Ammo		  = "GaussEnergy"
SWEP.DrawAmmo			    = false
SWEP.DrawCrosshair		    = false
SWEP.UseHands               = false
SWEP.AutoSwitchTo		    = false

SWEP.HeadshotMultiplier = 1.00

SWEP.CanBuy = { ROLE_TRAITOR, ROLE_DOCTOR, ROLE_QUACK }
SWEP.LimitedStock = GetConVar("ttt_painkillers_limitedstock"):GetBool() ------test if this works

SWEP.Primary.Damage		= 5
SWEP.Primary.Cone		  = 0.005
SWEP.Primary.NumShots 	 = 0

SWEP.UseHands	= false
SWEP.WorldModel	= "models/props_lab/jar01b.mdl"
SWEP.ViewModel	= "models/props_lab/jar01b.mdl"

SWEP.Primary.Delay = 1.50
SWEP.Secondary.Delay = 1.50

local denySound = Sound("TTT_Painkillers.Deny")
local eatSound = Sound( "TTT_Painkillers.Eat" )

function SWEP:Deploy()
	self.Owner:DrawViewModel(true)
	self:SetHoldType( "slam" )
	self.Owner:ViewPunch( Angle( -1, 1, -1 ) )
end

function SWEP:OnRemove()
	-- RMH: only switch back if these were the active weapon; free the clientside world model
	if CLIENT and IsValid(self.Owner) and self.Owner == LocalPlayer() and self.Owner:Alive() and self.Owner:GetActiveWeapon() == self then
		RunConsoleCommand("lastinv")
	end
	if CLIENT and IsValid(self.WModel) then
		self.WModel:Remove()
		self.WModel = nil
	end
end

-- RMH: timers were named by UniqueID(), which is identical for every bot; use the entity index
local function RMH_PKTimer(ply)
	return "RMH_PainkillersDecay_" .. ply:EntIndex()
end

if CLIENT then
   function SWEP:Initialize()
      self:AddHUDHelp("MOUSE1 to take Painkillers and temporarily restore health to maximum.", "You cannot take Painkillers when your health is already full.", false)

      return self.BaseClass.Initialize(self)
   end
end

function SWEP:PrimaryAttack()
	self:SetNextSecondaryFire( CurTime() + self.Primary.Delay )
	self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
	
	local pillshavebeeneaten = 0

	if not IsValid(self.Owner) then return end
	
		local userMaxhealth = self.Owner:GetMaxHealth()
		local userHealthwhentakingpills = self.Owner:Health()
		local decayrate = GetConVar("ttt_painkillers_decayrate"):GetFloat() -------------------get convar for decay rate here
		
	 if IsValid(self.Owner) then
		if self.Owner:IsPlayer() then 
			if (userHealthwhentakingpills < userMaxhealth) and pillshavebeeneaten == 0 then -- cannot be used at max health
				self:EmitSound(eatSound)
				self.Owner:ViewPunch( Angle( -10, 0, 0 ) )
				self.Owner:SetAnimation( PLAYER_ATTACK1 )
				self:SetHoldType( "camera" )
				self.Owner:SetAnimation( PLAYER_ATTACK1 )
				local pillshavebeeneaten = 1
				if SERVER then
					local User = self.Owner -- RMH: captured; the weapon may be dropped/removed within 0.5s
					timer.Simple( 0.5, function()
						-- RMH: abort if the pills changed hands, were removed, or the user died meanwhile
						if not IsValid(self) or not IsValid(User) or self.Owner ~= User or not User:Alive() then return end
						self:Remove()
						local pillshavebeeneaten = 0
										
						local HealthBoost = (userMaxhealth - userHealthwhentakingpills) --amount of health to give is how many health short of max health the player is
						User:SetHealth(math.Clamp(User:Health() + HealthBoost, 1, userMaxhealth)) --sets health to what should be max
						DamageLog("PAINKILLERS:\t " .. User:Nick() .. " [" .. User:GetRoleString() .. "]" .. " downed a bottle of painkillers.")
						
						local tname = RMH_PKTimer(User)
						timer.Create(tname, decayrate, HealthBoost, function() --timer recurs on the decayrate for the number of times equivalent to the number of hp added
							-- RMH: stop on invalid/dead users (indexed a NULL player before)
							if not IsValid(User) or not User:Alive() or User:Health() <= 1 then
								timer.Remove(tname) --stops when player hits 1 hp; you cannot die from painkiller decay
								return
							end
							User:SetHealth(User:Health()-1)
						end)
					end)
					
				end
			else
				self:EmitSound(denySound) -- cannot use pills if health is full
			end
		end
	else
		self:EmitSound(denySound)
	end
end

hook.Add("TTTEndRound", "KillPainkillersTimer_End", function()
	for _, v in player.Iterator() do
		timer.Remove(RMH_PKTimer(v))
	end
end)

hook.Add("TTTPrepareRound", "KillPainkillersTimer_Prep", function()
	for _, v in player.Iterator() do
		timer.Remove(RMH_PKTimer(v))
	end
end)

	-- Fix world model
	SWEP.Pos = Vector(-1, 3, 2)
	SWEP.Ang = Angle(0, 180, 0)

	function SWEP:CreateWorldModel()
		if not self.WModel then
			self.WModel = ClientsideModel(self.WorldModel, RENDERGROUP_OPAQUE)
			self.WModel:SetNoDraw(true)
			self.WModel:SetBodygroup(1, 1)
		end
		return self.WModel
	end
	
	function SWEP:DrawWorldModel()
		if IsValid(self.Owner) then
			local bone = self.Owner:LookupBone("ValveBiped.Bip01_R_Hand")
			if bone then
				local wm = self:CreateWorldModel()
				local pos, ang = self.Owner:GetBonePosition(bone)
				ang:RotateAroundAxis(ang:Right(), self.Ang.p)
				ang:RotateAroundAxis(ang:Forward(), self.Ang.y)
				ang:RotateAroundAxis(ang:Up(), self.Ang.r)
				wm:SetRenderOrigin(pos + ang:Right() * self.Pos.x + ang:Forward() * self.Pos.y + ang:Up() * self.Pos.z)
				wm:SetRenderAngles(ang)
				wm:DrawModel()
				
			else
				self:DrawModel() -- RMH: owner's model has no ValveBiped hand bone -> was invisible
			end
		else
			self:DrawModel()
		end
		
	end
	
if CLIENT then
    SWEP.IronSightsPos  = Vector(40, -20, -10)
    SWEP.IronSightsAng  = Vector(0, 90, 0)
    
    function SWEP:GetViewModelPosition(EyePos, EyeAng)
        local Mul = 1
    
        local Offset = self.IronSightsPos
    
        if (self.IronSightsAng) then
            EyeAng = EyeAng * 1
            
            EyeAng:RotateAroundAxis(EyeAng:Right(), 	self.IronSightsAng.x * Mul)
            EyeAng:RotateAroundAxis(EyeAng:Up(), 		self.IronSightsAng.y * Mul)
            EyeAng:RotateAroundAxis(EyeAng:Forward(),   self.IronSightsAng.z * Mul)
        end
    
        local Right 	= EyeAng:Right()
        local Up 		= EyeAng:Up()
        local Forward 	= EyeAng:Forward()
    
        EyePos = EyePos + Offset.x * Right * Mul
        EyePos = EyePos + Offset.y * Forward * Mul
        EyePos = EyePos + Offset.z * Up * Mul
        
        return EyePos, EyeAng
    end
end