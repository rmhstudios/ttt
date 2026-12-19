
AddCSLuaFile()

SWEP.HoldType = "ar2"

if CLIENT then

   SWEP.PrintName = "M2 Flamethrower"
   SWEP.Slot = 2

   SWEP.Icon = "vgui/ttt/icon_mac"

   -- RMH: shop had no description
   SWEP.EquipMenuData = {
      type = "item_weapon",
      desc = "Short-range flamethrower.\nSets targets and props on fire."
   }
end

SWEP.Base = "weapon_tttbase"

SWEP.Kind = WEAPON_HEAVY
SWEP.WeaponID = AMMO_MAC10

SWEP.Primary.Damage      = 21
SWEP.Primary.Delay       = 0.1
SWEP.Primary.Cone        = 0.05
SWEP.Primary.ClipSize    = 150
SWEP.Primary.ClipMax     = 0
SWEP.Primary.DefaultClip = 150
SWEP.Primary.Automatic   = true
SWEP.Primary.Ammo        = "AR2AltFire"
SWEP.Primary.Recoil      = 1.15
SWEP.Primary.Sound       = Sound( "weapons/syndod/mp44_fire.wav" )
local ReloadSound				= Sound ("weapons/syndod/mp44_reload.wav");
SWEP.CanBuy = {ROLE_TRAITOR} -- only traitors can buy

SWEP.AutoSpawnable = false

SWEP.UseHands			= false
SWEP.ViewModelFlip		= false
SWEP.ViewModelFOV		= 50
SWEP.ViewModel  = "models/weapons/v_m2.mdl"
SWEP.WorldModel = "models/weapons/w_m2.mdl"



SWEP.DeploySpeed = 3

function SWEP:Initialize()
	-- RMH: call the TTT base (per-weapon fingerprints table, ironsights, hold type)
	return self.BaseClass.Initialize(self)
end

if SERVER then
	-- RMH: point_hurt / Ignite damage was credited to the world; credit the flamethrower's owner
	hook.Add("EntityTakeDamage", "RMH_M2Flamethrower_Attribution", function(ent, dmg)
		local infl = dmg:GetInflictor()
		if IsValid(infl) and infl.RMH_M2Owner then
			local att = dmg:GetAttacker()
			if (not IsValid(att) or att == infl or not att:IsPlayer()) and IsValid(infl.RMH_M2Owner) then
				dmg:SetAttacker(infl.RMH_M2Owner)
				if IsValid(infl.RMH_M2Weapon) then dmg:SetInflictor(infl.RMH_M2Weapon) end
			end
		end
	end)

	-- vanilla TTT credits burn damage on players through ent.ignite_info (same as the flare gun)
	local function RMH_SetIgniteInfo(ent, owner, wep, dur)
		if not IsValid(owner) then return end
		local info = {att = owner, infl = wep}
		ent.ignite_info = info
		timer.Simple(dur + 0.5, function()
			if IsValid(ent) and ent.ignite_info == info then ent.ignite_info = nil end
		end)
	end
	SWEP.RMH_SetIgniteInfo = RMH_SetIgniteInfo
end

function SWEP:Precache()

	util.PrecacheSound("ambient/machines/keyboard2_clicks.wav")

	util.PrecacheSound("ambient/machines/thumper_dust.wav")
	util.PrecacheSound("ambient/fire/mtov_flame2.wav")
	util.PrecacheSound("ambient/fire/ignite.wav")

	util.PrecacheSound("vehicles/tank_readyfire1.wav")

end


function SWEP:PrimaryAttack()
if not IsValid(self.Owner) then return end -- RMH
if ( self:Clip1() >= 1 ) then
		self:TakePrimaryAmmo(1)
		self.Owner:MuzzleFlash()
		self.Owner:SetAnimation(PLAYER_ATTACK1) -- RMH: third-person firing pose
		self.Weapon:SetNextPrimaryFire( CurTime() + 0.08 )
		if (SERVER) then
			local trace = self.Owner:GetEyeTrace()
			local Distance = self.Owner:GetPos():Distance(trace.HitPos)
			if Distance < 520 then
				local owner = self.Owner -- RMH: capture; self.Owner may be NULL when the delayed timer runs
				local Ignite = function()
					if !self:IsValid() then return end
					local flame = ents.Create("point_hurt")
					flame:SetPos(trace.HitPos)
					flame:SetOwner(owner)
					flame.RMH_M2Owner = owner
					flame.RMH_M2Weapon = self
					flame:SetKeyValue("DamageRadius",128)
					flame:SetKeyValue("Damage",4)
					flame:SetKeyValue("DamageDelay",0.32)
					flame:SetKeyValue("DamageType",8)
					flame:Spawn()
					flame:Fire("TurnOn","",0) 
					flame:Fire("kill","",0.72)
					if trace.HitWorld then
						local nearbystuff = ents.FindInSphere(trace.HitPos, 100)
						
						for _, stuff in pairs(nearbystuff) do
							if stuff != owner then
								if stuff:GetPhysicsObject():IsValid() && !stuff:IsNPC() && !stuff:IsPlayer() then
									if !stuff:IsOnFire() then stuff:Ignite(math.random(16,32), 100) end
								end
								if stuff:IsPlayer() then
									if stuff:GetPhysicsObject():IsValid() then
										stuff:Ignite(1, 100)
										self.RMH_SetIgniteInfo(stuff, owner, self, 1)
									end
								end
								
								if stuff:IsNPC() then
									if stuff:GetPhysicsObject():IsValid() then
										local npc = stuff:GetClass()
										if npc == "npc_antlionguard" || npc == "npc_hunter" || npc == "npc_kleiner" || npc == "npc_gman" || npc == "npc_eli" || npc == "npc_alyx" || npc == "npc_mossman" || npc == "npc_breen" || npc == "npc_monk" || npc == "npc_vortigaunt" || npc == "npc_citizen" || npc == "npc_rebel" || npc == "npc_barney" || npc == "npc_magnusson" then
											stuff:Fire("Ignite","",1)
										end
										stuff:Ignite(math.random(12,16), 100)
									end
								end
							end
						end
					end
					
					if trace.Entity:IsValid() then
						if trace.Entity:GetPhysicsObject():IsValid() && !trace.Entity:IsNPC() && !trace.Entity:IsPlayer() then
							if !trace.Entity:IsOnFire() then trace.Entity:Ignite(math.random(16,32), 100) end
						end
						
						if trace.Entity:IsPlayer() then
							if trace.Entity:GetPhysicsObject():IsValid() then trace.Entity:Ignite(math.random(1,2), 100) self.RMH_SetIgniteInfo(trace.Entity, owner, self, 2) end
						end
						
						if trace.Entity:IsNPC() then
							if trace.Entity:GetPhysicsObject():IsValid() then
								local npc = trace.Entity:GetClass()
								if npc == "npc_antlionguard" || npc == "npc_hunter" || npc == "npc_kleiner" || npc == "npc_gman" || npc == "npc_eli" || npc == "npc_alyx" || npc == "npc_mossman" || npc == "npc_breen" || npc == "npc_monk" || npc == "npc_vortigaunt" || npc == "npc_citizen" || npc == "npc_rebel" || npc == "npc_barney" || npc == "npc_magnusson" then
									trace.Entity:Fire("Ignite","",1)
								end
								trace.Entity:Ignite(math.random(12,16), 100)
							end
						end
					end
					
					if (SERVER) then
						local firefx = EffectData()
						firefx:SetOrigin(trace.HitPos)
						util.Effect("weapon_752_m2_explosion",firefx,true,true)
					end
				end
				timer.Simple(Distance/1520, Ignite)
			end
		end
	end
end

function SWEP:Deploy()
	-- RMH: v_m2 only has an idle sequence; ACT_VM_DRAW does not exist in it and played nothing
	self.Weapon:SendWeaponAnim(ACT_VM_IDLE)
	if (SERVER and IsValid(self.Owner)) then
		self.Owner:EmitSound( "ambient/machines/keyboard2_clicks.wav", 42, 100 )
	end
	return true
end

function SWEP:Think()
	if not IsValid(self.Owner) then return end -- RMH
	if ( self:Clip1() >= 1 ) then
		if self.Owner:KeyReleased(IN_ATTACK) then
			if (SERVER) then
				self.Owner:EmitSound( "ambient/fire/mtov_flame2.wav", 24, 100 )
			end
		end
		
		if (self.Owner:GetAmmoCount("AR2AltFire") == 0) then
			if self.Owner:KeyPressed(IN_ATTACK) then
				if (SERVER) then
					self.Owner:EmitSound( "ambient/machines/thumper_dust.wav", 46, 100 )
				end
			end
			
			if self.Owner:KeyDown(IN_ATTACK) then
				-- RMH: this ran every tick, sending a sound and an effect to everyone 66 times a second while the
				-- trigger was held; 10 sounds and 30 effects a second look and sound the same
				local now = CurTime()
				if (SERVER) and (self.rmh_m2_snd or 0) <= now then
					self.rmh_m2_snd = now + 0.1
					self.Owner:EmitSound( "ambient/fire/mtov_flame2.wav", math.random(27,35), math.random(32,152) )
				end
				if (SERVER) and (self.rmh_m2_fx or 0) <= now then
					self.rmh_m2_fx = now + 0.033
					local trace = self.Owner:GetEyeTrace()
					local flamefx = EffectData()
					flamefx:SetOrigin(trace.HitPos)
					flamefx:SetStart(self.Owner:GetShootPos())
					flamefx:SetAttachment(1)
					flamefx:SetEntity(self.Weapon)
					util.Effect("weapon_752_m2_flame",flamefx,true,true)
				end
			end
		end
	end
end
