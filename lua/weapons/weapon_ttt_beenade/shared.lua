if SERVER then
   AddCSLuaFile( "shared.lua" )
   -- RMH: resource.* is server-only (this call was outside the SERVER block and errored on clients).
   -- The icon actually shipped is icon_rg_beenade (icon_tl_Bee does not exist).
   resource.AddFile("materials/vgui/ttt/icon_rg_beenade.vmt")

CreateConVar("beecount", "6", FCVAR_NOTIFY + FCVAR_ARCHIVE)

CreateConVar("beerandom", "0", FCVAR_NOTIFY + FCVAR_ARCHIVE)
CreateConVar("beerandommin", "6", FCVAR_NOTIFY + FCVAR_ARCHIVE)
CreateConVar("beerandommax", "15", FCVAR_NOTIFY + FCVAR_ARCHIVE)

   -- RMH: removed the author's join-greeting hook (broadcast "[God] <name> Ha, gaaaay!" etc. to
   -- everyone when certain SteamIDs joined) together with the server-side global `chat = {}` it
   -- created (clobbering a library name other addons test for) and its generic "chat_AddText" net message.
end

SWEP.Base				= "weapon_tttbasegrenade"

SWEP.Kind = WEAPON_EQUIP2
SWEP.WeaponID = AMMO_MOLOTOV

SWEP.HoldType			= "grenade"

SWEP.CanBuy = { ROLE_TRAITOR }
SWEP.InLoadoutFor = nil
SWEP.LimitedStock = true
SWEP.AllowDrop = true
SWEP.IsSilent = false
SWEP.NoSights = true

-- RMH: hands-rigged c_ flashbang (player's own hands) instead of the CS:S v_ model with baked CS hands
SWEP.ViewModel			= "models/weapons/cstrike/c_eq_flashbang.mdl"
SWEP.UseHands			= true
SWEP.ViewModelFlip		= false
SWEP.WorldModel			= "models/lucian/props/stupid_bee.mdl"
SWEP.Weight				= 5
SWEP.AutoSpawnable      = false
-- really the only difference between grenade weapons: the model and the thrown
-- ent.

if CLIENT then
   -- Path to the icon material
   	SWEP.PrintName	 = "Beenade"
	SWEP.Slot		 = 7

	-- RMH: icon ships with the pack; upper-case file.Exists() check could fail on case-sensitive FS
	SWEP.Icon = "vgui/ttt/icon_rg_beenade"
   -- Text shown in the equip menu
	SWEP.EquipMenuData = {
   
   
		type = "Weapon",
		desc = "Bee Grenade.\n Releases several hostile Bees on detonation."
   };
    function SWEP:DrawWorldModel()
		--self:DrawModel()
		local ply = self.Owner
		local pos = self.Weapon:GetPos()
		local ang = self.Weapon:GetAngles()
		if ply:IsValid() then
			local bone = ply:LookupBone("ValveBiped.Bip01_R_Hand")
			if bone then
				pos,ang = ply:GetBonePosition(bone)
			end
		else
			self.Weapon:DrawModel() --Draw the actual model when not held.
			return
		end
		if not IsValid(self.ModelEntity) then -- RMH: was self.ModelEntity:IsValid() (errors when nil)
			self.ModelEntity = ClientsideModel(self.WorldModel)
			if not IsValid(self.ModelEntity) then return end
			self.ModelEntity:SetNoDraw(true)
		end
		
		self.ModelEntity:SetModelScale(1,0)
		self.ModelEntity:SetPos(pos)
		self.ModelEntity:SetAngles(ang+Angle(0,0,180))
		self.ModelEntity:DrawModel()
	end
	function SWEP:ViewModelDrawn()
		local ply = self.Owner
		if ply:IsValid() and ply == LocalPlayer() then
			local vmodel = ply:GetViewModel()
			if not IsValid(vmodel) then return end -- RMH
			local idParent = vmodel:LookupBone("v_weapon.Flashbang_Parent")
			local idBase = vmodel:LookupBone("v_weapon")
			if not vmodel:IsValid() or not idParent then return end --Ensure the model and bones are valid.
			local pos, ang = vmodel:GetBonePosition(idParent)	
			-- RMH: the c_ flashbang has no "v_weapon" root bone. That bone is the view orientation rolled 90
			-- degrees, and its Up axis is the (mirrored) sideways axis of the flipped CS model, so the c_
			-- model (not mirrored) uses the same frame with that offset negated.
			local ang1, side = nil, 1
			if idBase then
				local _
				_, ang1 = vmodel:GetBonePosition(idBase) --Rotations were screwy with the parent's angle; use the models baseinstead.
			else
				local va = vmodel:GetAngles()
				ang1 = Angle(va.p, va.y, va.r + 90)
				side = -1
			end

			if not IsValid(self.ModelEntity) then -- RMH
				self.ModelEntity = ClientsideModel(self.WorldModel)
				if not IsValid(self.ModelEntity) then return end
				self.ModelEntity:SetNoDraw(true)
			end
			
			self.ModelEntity:SetModelScale(0.5,0)
			self.ModelEntity:SetPos(pos-ang1:Forward()*1.25-side*ang1:Up()*1.25+2.3*ang1:Right())
			self.ModelEntity:SetAngles(ang1)
			self.ModelEntity:DrawModel()
		end
	end
end

function SWEP:GetGrenadeName()
   return "ttt_beenade_proj"
end

--Taken from base grenade
function SWEP:Initialize()
   if self.SetWeaponHoldType then
      self:SetWeaponHoldType(self.HoldNormal)
   end

   self:SetDeploySpeed(self.DeploySpeed)

   self:SetDetTime(0)
   self:SetThrowTime(0)
   self:SetPin(false)

   self.was_thrown = false
   if CLIENT then
	self.ModelEntity = ClientsideModel(self.WorldModel)
	self.ModelEntity:SetNoDraw(true)
   end
end

function SWEP:OnRemove()
   if CLIENT and IsValid(self.Owner) and self.Owner == LocalPlayer() and self.Owner:Alive() then
      RunConsoleCommand("use", "weapon_ttt_unarmed")
   end
   
   if CLIENT and IsValid(self.ModelEntity) then -- RMH: IsValid
   self.ModelEntity:Remove()
   end
end