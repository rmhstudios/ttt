ABILITY = {}

ABILITY.Title = "Acid Sac"
ABILITY.Name = "Acid Sac"
ABILITY.material = "VGUI/infected/icon_acidspit.png"
ABILITY.desc = "Spit releases an acid cloud on impact, damaging nearby humans."
ABILITY.type = 2

function ABILITY.SecondaryAttack(self)
	if not SERVER then return end

	local owner = self.Owner
	local aim = owner:GetAimVector()
	local side = aim:Cross(Vector(0, 0, 1))
	local up = side:Cross(aim)

	local ent = ents.Create("sent_spitball_acid")
	ent:SetPos(owner:GetShootPos() + aim * 24 + side * 8 + up * -15)
	ent:SetOwner(owner)
	ent:SetAngles(owner:EyeAngles())
	ent:Spawn()

	owner:EmitSound("alien/acid_hit.wav", 100, 100) -- RMH: level 200 = map-wide

	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then
		phys:ApplyForceCenter(aim * 2100 + owner:GetVelocity())
		phys:EnableGravity(true)
	end
end
