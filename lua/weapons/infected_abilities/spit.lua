ABILITY = {}

ABILITY.Title = "Spit"
ABILITY.Name = "Spit"
ABILITY.material = "VGUI/infected/icon_spit.png"
ABILITY.desc = "Shoot a projectile that damages on impact."
ABILITY.type = 3

function ABILITY.SecondaryAttack(self)
	if not SERVER then return end

	local owner = self.Owner
	local ent = ents.Create("sent_spitball")
	ent:SetPos(owner:GetShootPos())
	ent:SetOwner(owner)
	ent:SetAngles(owner:EyeAngles())
	ent:Spawn()

	ent.FlyVelocity = owner:GetAimVector() * 1800 + owner:GetVelocity()

	owner:EmitSound("alien/acid_spit.wav", 75, 100)
end
