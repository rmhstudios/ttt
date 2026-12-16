-- RMH: resource.* is server-only (this shared file errored on clients) and the weapon file was never
-- sent to clients (no AddCSLuaFile).
if SERVER then
	AddCSLuaFile()
	resource.AddFile("materials/vgui/ttt/icon_rg_mimic.vmt")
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
SWEP.WorldModel			= "models/props_lab/clipboard.mdl"

SWEP.Weight				= 5
SWEP.AutoSpawnable      = false
-- really the only difference between grenade weapons: the model and the thrown
-- ent.

local mymodel = ""

if CLIENT then
   -- Path to the icon material
   	SWEP.PrintName	 = "Mimic Spawner"
	SWEP.Slot		 = 7

	-- RMH: the icon ships with this pack (vgui/ttt/icon_rg_mimic.vmt); the old upper-case
	-- file.Exists() check could fail on case-sensitive filesystems and fall back to the nade icon.
	SWEP.Icon = "vgui/ttt/icon_rg_mimic"
   -- Text shown in the equip menu
	SWEP.EquipMenuData = {
   
   
		type = "Weapon",
		desc = "Spawn Minics to replace props."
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
		self.ModelEntity:SetAngles(ang+Angle(0,0,0))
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
			self.ModelEntity:SetPos(pos-ang1:Forward()*1.25-side*ang1:Up()*0.5+2.3*ang1:Right())
			self.ModelEntity:SetAngles(ang1+Angle(90,0,90))
			self.ModelEntity:DrawModel()
		end
	end
end

function SWEP:GetGrenadeName()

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
  
-- RMH: rewritten minimally. It ran in both realms (client tried to Remove() a server entity and
-- count client-side ents), only told vanilla ROLE_TRAITOR players, and the mimics' damage was
-- credited to the mimic itself instead of the traitor who spawned them.
-- NOTE: lua/autorun/stig_ttt_weapon_fixes.lua (TTT Tweaks and Fixes) replaces this function via
-- PreRegisterSWEP; that override should be dropped so this version is used.
-- RMH balance: the count was math.random(1, 60) - anything from a wasted credit to a map-wide swarm.
local RMH_CVar = (RMHTTT and RMHTTT.CVar) or function(n, d, h, mn, mx) return CreateConVar(n, tostring(d), {FCVAR_ARCHIVE, FCVAR_REPLICATED}, h, mn, mx) end
local cv_min = RMH_CVar("rmh_mimic_min", 12, "Fewest props the Mimic Spawner turns into mimics (original 1)", 1, 100)
local cv_max = RMH_CVar("rmh_mimic_max", 30, "Most props the Mimic Spawner turns into mimics (original 60)", 1, 100)

function SWEP:PrimaryAttack()
	if CLIENT then return end
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	local minmodel = cv_min:GetInt() -- RMH: was 1
	local maxmodel = math.max(cv_max:GetInt(), minmodel) -- RMH: was 60
	for i = 1, math.random( minmodel, maxmodel ) do
		local ent = ents.Create("ttt_minictest") -- This creates our npc entity
		if IsValid(ent) then
			ent:Spawn()
			if IsValid(ent) then
				if ent.SetAttacker then ent:SetAttacker(owner) end
				if ent.SetDamageOwner then ent:SetDamageOwner(owner) end -- TTT damage attribution
			end
		end
	end

	local count = #ents.FindByClass( "ttt_minictest" )
	for _, v in player.Iterator() do
		local traitorSide = (RMHTTT and RMHTTT.IsTraitorTeam and RMHTTT.IsTraitorTeam(v)) or v:GetRole() == ROLE_TRAITOR
		if traitorSide then
			v:PrintMessage( HUD_PRINTTALK, count .. " Mimics Spawned" )
		end
	end
	self:Remove()
end
