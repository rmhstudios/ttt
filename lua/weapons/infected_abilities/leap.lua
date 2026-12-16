ABILITY = {}

ABILITY.Title = "Leap"
ABILITY.Name = "Leap"
ABILITY.material = "VGUI/infected/icon_leap.png"
ABILITY.desc = "Leap forward with great speed and height."
ABILITY.type = 1

local JUMP_SOUNDS = {
	"npc/fast_zombie/leap1.wav",
	"npc/zombie/zo_attack2.wav",
	"npc/fast_zombie/fz_alert_close1.wav",
	"npc/zombie/zombie_alert1.wav"
}

function ABILITY.SecondaryAttack(self)
	if not SERVER then return end

	local owner = self.Owner
	if not IsValid(owner) then return end

	local vel = owner:GetAimVector() * 450
	vel.z = math.abs(vel.z) + 200
	owner:SetVelocity(vel)

	owner:EmitSound(JUMP_SOUNDS[math.random(#JUMP_SOUNDS)], 100, 100)
end
