AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "ttt_basegrenade_proj"
ENT.Model = Model("models/weapons/w_grenade.mdl")

ENT.WorldMaterial = "zapgrenade/models/items/w_grenadesheet_proj"
ENT.GrenadeLight = Material("sprites/light_glow02_add")
ENT.GrenadeColor = Color(173, 255, 236)

AccessorFunc(ENT, "radius", "Radius", FORCE_NUMBER)

local cvShockDamage
local cvDestroyTraps
local cvDestroyC4
local cvDestroyExplosiveProps
local cvDestroyNPCs
local cvDestroySupercop

local zapConVarFlags = {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}

cvShockDamage = CreateConVar(
	"ttt_zapgren_shock_damage",
	"1",
	zapConVarFlags,
	"Whether the Zap Grenade deals its 5 points of shock damage to players."
)

cvDestroyTraps = CreateConVar(
	"ttt_zapgren_destroy_traps",
	"1",
	zapConVarFlags,
	"Whether the Zap Grenade destroys TTT/trap entities in its trap list."
)

cvDestroyC4 = CreateConVar(
	"ttt_zapgren_destroy_c4",
	"0",
	zapConVarFlags,
	"Whether the Zap Grenade destroys deployed TTT C4."
)

cvDestroyExplosiveProps = CreateConVar(
	"ttt_zapgren_destroy_explosive_props",
	"1",
	zapConVarFlags,
	"Whether the Zap Grenade destroys supported explosive props."
)

cvDestroyNPCs = CreateConVar(
	"ttt_zapgren_destroy_npcs",
	"1",
	zapConVarFlags,
	"Whether the Zap Grenade dissolves NPCs."
)

cvDestroySupercop = CreateConVar(
	"ttt_zapgren_destroy_supercop",
	"0",
	zapConVarFlags,
	"Whether the Zap Grenade can dissolve an NPC marked as TTT_SUPERCOP."
)

function ENT:Initialize()
	self:SetModel("models/weapons/w_grenade.mdl")
	self:SetSubMaterial(0, self.WorldMaterial)
	self:EmitSound("weapons/slam/throw.wav", SNDLVL_100dB)

	if SERVER then
		util.SpriteTrail(self, 0, Color(173, 255, 236), false, 25, 1, 4, 1/(15+1)*0.5, "trails/laser.vmt")
	end

	if not self:GetRadius() then self:SetRadius(150) end

	return self.BaseClass.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	render.SetMaterial(self.GrenadeLight)
	render.DrawSprite(self:GetUp() * 4.5 + self:GetPos(), 12.5, 12.5, self.GrenadeColor)
end

hook.Add("PreRender", "ZapGrenProj_DynamicLight", function()
	-- RMH (performance): tracked list instead of a full entity scan every frame
	for _, v in ipairs(RMH_EntsByClass and RMH_EntsByClass("ttt_zapgren_proj") or ents.FindByClass("ttt_zapgren_proj")) do
		local dlight = DynamicLight(v:EntIndex())
		if dlight then
			dlight.pos = v:GetPos()
			dlight.r = 173
			dlight.g = 255
			dlight.b = 236
			dlight.brightness = 5
			dlight.Decay = 384
			dlight.Size = 128
			dlight.DieTime = CurTime() + 0.1
			dlight.Style = 6
		end
	end
end)

local function DoTeslaHitBoxes(ent, origin)
	if not IsValid(ent) then return end

	local data = EffectData()
	data:SetEntity(ent)
	data:SetMagnitude(3)
	data:SetScale(2)
	data:SetOrigin(origin or ent:GetPos())
	util.Effect("TeslaHitBoxes", data)
end

local function IsSupercopNPC(ent)
	return IsValid(ent)
		and ent:IsNPC()
		and ent:GetClass() == "npc_metropolice"
		and ent:GetNW2Bool("TTT_SUPERCOP")
end

local function DissolveNPC(ent)
	DoTeslaHitBoxes(ent, ent:GetPos())

	for i = 1, 4 do
		timer.Simple(0.15 * i, function()
			if IsValid(ent) then
				DoTeslaHitBoxes(ent, ent:GetPos())
			end
		end)
	end

	local name = "dis_" .. ent:EntIndex()
	ent:SetKeyValue("targetname", name)
	local dissolver = ents.Create("env_entity_dissolver")
	if not IsValid(dissolver) then return end
	dissolver:SetKeyValue("dissolvetype", "1")
	dissolver:SetKeyValue("target", name)
	dissolver:Spawn()
	dissolver:Fire("Dissolve", "", 0)
	dissolver:Fire("kill", "", 0)
end

local function ShockPlayer(victim, attacker, origin)
	local shockSounds = {
		"vo/ravenholm/monk_pain04.wav",
		"vo/ravenholm/monk_pain06.wav",
		"vo/ravenholm/monk_pain09.wav",
		"vo/ravenholm/monk_pain12.wav"
	}

	DoTeslaHitBoxes(victim, origin)
	victim:EmitSound("npc/scanner/scanner_electric2.wav")
	victim:EmitSound(shockSounds[math.random(#shockSounds)])

	local function applyShockDamage()
		if not cvShockDamage:GetBool() then return end

		if IsValid(victim) and victim:Alive() then
			local d = DamageInfo()
			d:SetDamage(1)
			d:SetAttacker(attacker)
			d:SetDamageType(DMG_SHOCK)
			victim:TakeDamageInfo(d)
		end
	end

	applyShockDamage()
	for i = 1, 4 do
		timer.Simple(0.15 * i, function()
			if IsValid(victim) then
				DoTeslaHitBoxes(victim, victim:GetPos())
				applyShockDamage()
			end
		end)
	end

	local activeWeapon = victim:GetActiveWeapon()
	if IsValid(activeWeapon) and activeWeapon.AllowDrop then
		if WEPS and WEPS.DropNotifiedWeapon then
			WEPS.DropNotifiedWeapon(victim, activeWeapon)
		else
			if activeWeapon.PreDrop then
				activeWeapon:PreDrop(false)
			end

			victim:SetFOV(0, 0.2)
			victim:DropWeapon(activeWeapon)
		end
	end
end

local trapClasses = {
	ttt_shark_trap = true,
	ttt_springmine = true,
	ttt_bomb_station = true,
	ttt_chicken = true,
	ttt_chickent = true,
	sent_controllable_manhack = true,
	force_shield = true,
	ttt_minictest = true,
	minic_bot = true,
	bottest = true,
	zaratusas_mine_turtle = true,
	mc_tnt = true,
	minecraft_block = true,
	npc_sharkulon = true,
	ttt_shock_trap = true,
	glue_trap_paste = true,
	combine_mine = true,
	killer_snail = true,
	weepingangel = true,
	zay_artillery = true,
	ent_fortnitestructure = true,
	ttt_anthrax = true,
	drone_scout = true,
	drone_two_entity = true,
	ttt_slam_satchel = true,
	ttt_slam_tripmine = true,
	ttt_bear_trap = true,
	ttt_paper_plane_proj = true,
	ttt_manhack = true,
	ttt_zombie_vault = true,
	ent_kapkan_mine = true
}

local function ShouldDestroyTrapEntity(ent)
	local class = ent:GetClass()

	if class == "ttt_c4" then
		return cvDestroyC4:GetBool()
	end

	if not cvDestroyTraps:GetBool() then return false end

	return trapClasses[class] == true
end

local function SpawnDetonationTesla(pos)
	local tesla = ents.Create("point_tesla")
	if not IsValid(tesla) then return end

	tesla:SetPos(pos)
	tesla:SetKeyValue("m_SoundName", "")
	tesla:SetKeyValue("m_Color", "255 255 255")
	tesla:SetKeyValue("texture", "sprites/physcannon_bluecore1b.vmt")
	tesla:SetKeyValue("m_flRadius", "200")
	tesla:SetKeyValue("m_flPulse", "1")
	tesla:SetKeyValue("m_flBeamWidth", "5")
	tesla:Spawn()
	tesla:Activate()
	tesla:Fire("DoSpark", "", 0)

	timer.Simple(0.1, function()
		if IsValid(tesla) then
			tesla:Remove()
		end
	end)
end

function ENT:Explode(tr)
	if SERVER then
		self:SetNoDraw(true)
		self:SetSolid(SOLID_NONE)

		if tr.Fraction ~= 1.0 then
			self:SetPos(tr.HitPos + tr.HitNormal * 0.6)
		end

		local pos = self:GetPos()

		local effectdata = EffectData()
		effectdata:SetOrigin(pos)
		util.Effect("TeslaZap", effectdata)
		SpawnDetonationTesla(pos)

		local radius = self:GetRadius()

		util.ScreenShake(pos, 60, 90, 0.7, radius)

		for _, v in ipairs(ents.FindInSphere(pos, radius)) do
			if not IsValid(v) or v:GetClass() == "ttt_zapgren_proj" then continue end

			if v:IsPlayer() then
				-- RMH: skip dead players / spectators (they were "shocked" and damaged too)
				if not v:Alive() or (v.IsSpec and v:IsSpec()) then continue end
				local attacker = self:GetThrower()
				if not IsValid(attacker) then
					attacker = self:GetOwner()
				end
				if not IsValid(attacker) then
					attacker = game.GetWorld()
				end
				ShockPlayer(v, attacker, pos)

			elseif IsSupercopNPC(v) then
				if cvDestroyNPCs:GetBool() and cvDestroySupercop:GetBool() then
					DissolveNPC(v)
				end

			elseif v:IsNPC() and cvDestroyNPCs:GetBool() then
				DissolveNPC(v)

			elseif ShouldDestroyTrapEntity(v) then
				local ed = EffectData()
				ed:SetEntity(v)
				ed:SetMagnitude(3)
				ed:SetScale(2)
				ed:SetOrigin(v:GetPos())
				util.Effect("cball_bounce", ed)
				v:EmitSound("npc/scanner/scanner_electric2.wav")
				v:EmitSound("weapons/physcannon/energy_disintegrate5.wav")

				local name = "dis_" .. v:EntIndex()
				v:SetKeyValue("targetname", name)
				local dissolver = ents.Create("env_entity_dissolver")
				dissolver:SetKeyValue("dissolvetype", "1")
				dissolver:SetKeyValue("target", name)
				dissolver:Spawn()
				dissolver:Fire("Dissolve", "", 0)
				timer.Simple(1.5, function()
					if IsValid(dissolver) then dissolver:Remove() end
				end)

			elseif v:GetPhysicsObject():IsValid() then
				local mdl = v:GetModel()
				if cvDestroyExplosiveProps:GetBool() and (
				   mdl == "models/props_c17/oildrum001_explosive.mdl" or
				   mdl == "models/props_junk/gascan001a.mdl" or
				   mdl == "models/props_junk/propane_tank001a.mdl"
				) then

					local ed = EffectData()
					ed:SetEntity(v)
					ed:SetMagnitude(3)
					ed:SetScale(2)
					ed:SetOrigin(v:GetPos())
					util.Effect("cball_bounce", ed)
					v:EmitSound("npc/scanner/scanner_electric2.wav")
					v:EmitSound("weapons/physcannon/energy_disintegrate4.wav")

					local name = "dis_" .. v:EntIndex()
					v:SetKeyValue("targetname", name)
					local dissolver = ents.Create("env_entity_dissolver")
					dissolver:SetKeyValue("dissolvetype", "1")
					dissolver:SetKeyValue("target", name)
					dissolver:Spawn()
					dissolver:Fire("Dissolve", "", 0)
					dissolver:Fire("kill", "", 0)
				end

				if v:GetClass() == "prop_ragdoll" then
					local ed = EffectData()
					ed:SetEntity(v)
					ed:SetMagnitude(3)
					ed:SetScale(2)
					ed:SetOrigin(v:GetPos())
					util.Effect("TeslaZap", ed)
					DoTeslaHitBoxes(v, v:GetPos())

					for i = 1, 4 do
						timer.Simple(0.15 * i, function()
							if IsValid(v) then
								DoTeslaHitBoxes(v, v:GetPos())
							end
						end)
					end
				end
			end
		end

		self:EmitSound("ambient/levels/labs/electric_explosion3.wav", SNDLVL_180dB)
		self:Remove()
	end
end

function ENT:PhysicsCollide(colData, collider)
	local soundNumber = math.random(3)
	local volumeCalc = math.min(1, colData.Speed / 500)
	self:EmitSound(Sound("physics/metal/metal_canister_impact_soft" .. soundNumber .. ".wav"), 75, 100, volumeCalc)
	if colData.Speed > 100 then
		self:SetDetonateExact(0.1)
	end
end
