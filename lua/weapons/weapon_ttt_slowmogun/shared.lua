if SERVER then
	AddCSLuaFile()
	--Choice for server owners: Workshop or FastDL
	--resource.AddWorkshop("761896763")
	--resource.AddFile("materials/vgui/entities/weapon_ttt_slowmogun.vmt")
	--resource.AddFile("materials/vgui/ttt/icon_slowmogun.vmt")
	--resource.AddFile("sound/weapons/kuma96/slowmogun/slowshot.mp3")
	--resource.AddFile("sound/weapons/kuma96/slowmogun/slowsong.mp3")
else
	SWEP.Author = "kuma7"
	SWEP.Contact = "https://steamcommunity.com/profiles/76561198078102212"
	SWEP.Instructions = "Shoot to slow down time for 10 seconds. You can't shoot a second time until the time scale is reset."
	SWEP.PrintName = "SlowMotion Gun"
	SWEP.Icon = "vgui/ttt/icon_slowmogun"
	SWEP.EquipMenuData = {
		type = "item_weapon",
		desc = "You have a single shot (instant kill) that\nslows down time for 10 seconds. Use it wisely\nand enjoy the music."
	}
end

--CONFIGURATION
local slowmogun_timescale = 0.3 --How fast the world moves. 1 is 100%, so 0.3 is 30%.
local slowmogun_duration = 3 --Total time in slow motion. It is not really 3 seconds. Total time is duration/timescale, so dividing 3/0.3 we have 10 seconds in slow motion.
local slowmogun_drop = false --To drop the weapon after a shot.
local slowmogun_mblur = false --Motion blur effect.
--END OF CONFIGURATION

local LoadedSounds = {}
local slowmogun_playingsong = false
local slowmogun_sound -- RMH: was an accidental global
local ironsight_time = 0.25

if (GAMEMODE_NAME == "terrortown") then
	SWEP.Base = "weapon_tttbase"
	SWEP.Primary.ClipSize = 1
	SWEP.Primary.DefaultClip = 1
	SWEP.Slot = 6
else
	SWEP.Primary.ClipSize = -1
	SWEP.Primary.DefaultClip = -1
	SWEP.Slot = 1
end

SWEP.HoldType = "pistol"
SWEP.Primary.Ammo = "none"
-- RMH: hands-rigged c_pist_deagle (player's own hands, right-handed) instead of the flipped CS:S v_ model;
-- ironsight offset and FOV from vanilla TTT's deagle, which uses the same model
SWEP.ViewModel = "models/weapons/cstrike/c_pist_deagle.mdl"
SWEP.WorldModel	= "models/weapons/w_pist_deagle.mdl"
SWEP.UseHands = true
SWEP.IronSightsPos = Vector(-6.361, -3.701, 2.15)
SWEP.IronSightsAng = Vector(0, 0, 0)
SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 54
SWEP.NextSecondaryAttack = 0
SWEP.Primary.Damage	= 1000
SWEP.Primary.Force = 1000
SWEP.Primary.Delay = 0.6
SWEP.Primary.Cone = 0.003
SWEP.Primary.Recoil = 7
SWEP.Primary.RecoilXRand = 1.5
SWEP.Primary.RecoilYRand = 0.1
SWEP.Primary.Automatic = false
SWEP.Spawnable = true
SWEP.IsSilent = true
SWEP.Kind = WEAPON_EQUIP1
SWEP.CanBuy = {ROLE_TRAITOR}
SWEP.LimitedStock = true

sound.Add({
	name = "slowshot",
	channel = CHAN_WEAPON,
	volume = 1.0,
	soundlevel = SNDLVL_NONE,
	pitchstart = 100,
	pitchend = 100,
	sound = "weapons/kuma96/slowmogun/slowshot.mp3"
})

local SONG = "weapons/kuma96/slowmogun/slowsong.mp3"

-- RMH: the song is music: the server asks every client to play it through the RMH sound helper (Music
-- volume, rmh_snd_weapon_music). It used to be started by the server for everyone AND by the shooter's
-- client, so the shooter heard it twice.
local function StopSong()
	if SERVER and RMHTTT and RMHTTT.Sound and RMHTTT.Sound.StopMusic then RMHTTT.Sound.StopMusic("slowmogun_song") end
end

hook.Add("TTTEndRound", "StopSlowmogunSong", function()
	-- RMH: don't let the post-round run in slow motion if the round ended during the effect
	if SERVER and game.GetTimeScale() ~= 1 then game.SetTimeScale(1) end
	StopSong() -- RMH
	slowmogun_playingsong = false -- RMH: was only reset when the old song object existed
	if slowmogun_sound == nil then return end
	if CLIENT then
		if slowmogun_mblur == true then
			RunConsoleCommand("pp_motionblur", "0")
		end
	end
	slowmogun_sound:Stop()
	slowmogun_playingsong = false
end)

local function ReadSound(FileName)
	local sound
	local filter
	if SERVER then
		filter = RecipientFilter()
		filter:AddAllPlayers()
	end
	if SERVER or !LoadedSounds[FileName] then
		sound = CreateSound(game.GetWorld(), FileName, filter)
		if sound then
			sound:SetSoundLevel(0)
			if CLIENT then
				LoadedSounds[FileName] = {sound, filter}
			end
		end
	else
		sound = LoadedSounds[FileName][1]
		filter = LoadedSounds[FileName][2]
	end
	if sound then
		if CLIENT then
			sound:Stop()
		end
		sound:Play()
	end
	return sound
end

function AdjustTimeScale(t, s)
	timer.Simple(t, function() game.SetTimeScale(s) end)
end

function SWEP:TurnOFFEffects(t)
	timer.Simple(t, function()
		if (CLIENT) then
			if slowmogun_mblur == true then
				RunConsoleCommand("pp_motionblur", "0")
			end
		end
		if slowmogun_sound then slowmogun_sound:Stop() end -- RMH: CreateSound can fail (nil)
		StopSong() -- RMH
		slowmogun_playingsong = false
	end)
end

function SWEP:PrimaryAttack()
	if (!self:CanPrimaryAttack()) then return end
	self:EmitSound("slowshot")
	slowmogun_playingsong = true
	if SERVER then -- RMH: see StopSong
		if RMHTTT and RMHTTT.Sound and RMHTTT.Sound.PlayMusic then
			RMHTTT.Sound.PlayMusic(SONG, {id = "slowmogun_song", toggle = "rmh_snd_weapon_music"})
		else
			slowmogun_sound = ReadSound(SONG)
			if slowmogun_sound then slowmogun_sound:Play() end
		end
	end
	if (SERVER) then
		game.SetTimeScale(slowmogun_timescale)
		AdjustTimeScale(slowmogun_duration, 1)
		if slowmogun_drop == true then
			timer.Simple(0.1, function()
				if IsValid(self) and IsValid(self.Owner) then
					if IsValid(self.Owner:GetActiveWeapon()) then
						self.Owner:DropWeapon(self.Owner:GetActiveWeapon())
					end
				end
			end)
		end
	end
	if (CLIENT) then
		if slowmogun_mblur == true then
			RunConsoleCommand("pp_motionblur", "1")
		end
	end
	self:TurnOFFEffects(slowmogun_duration)
	self.Weapon:SetNextSecondaryFire(CurTime() + self.Primary.Delay)
	self.Weapon:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	self:CSShootBullet(self.Primary.Damage, self.Primary.Recoil, self.Primary.NumShots, self:GetPrimaryCone())
	if (GAMEMODE_NAME == "terrortown") then
		self:TakePrimaryAmmo(1)
	end
	self.Owner:ViewPunch(Angle(math.Rand(-self.Primary.RecoilXRand, -self.Primary.RecoilXRand) * self.Primary.Recoil, math.Rand(self.Primary.RecoilYRand, -self.Primary.RecoilYRand) * self.Primary.Recoil, 0))
end

function SWEP:CanPrimaryAttack()
	if (self:Clip1() == 0) then
		self:EmitSound("Weapon_Pistol.Empty")
		self:SetNextPrimaryFire(CurTime() + 0.2)
		return false
	elseif slowmogun_playingsong == true then
		return false
	end
	return true
end

function SWEP:CSShootBullet(dmg, recoil, numbul, cone)
	numbul = numbul or 1
	cone = cone or 0.01
	local bullet = {}
	bullet.Num = numbul
	bullet.Src = self.Owner:GetShootPos()
	bullet.Dir = self.Owner:GetAimVector()
	bullet.Spread = Vector(cone, cone, 0)
	bullet.Tracer = self.TracerFreq
	bullet.Force = self.ForceApply
	bullet.Damage = dmg
	self.Owner:FireBullets(bullet)
	self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	self.Owner:MuzzleFlash()
	self.Owner:SetAnimation(PLAYER_ATTACK1)
end

function SWEP:GetPrimaryCone()
	local cone = self.Primary.Cone or 0.2
	return self.Weapon:GetNetworkedBool("Ironsights") and (cone * 0.85) or cone
end

if (GAMEMODE_NAME != "terrortown") then
	function SWEP:SecondaryAttack()
		if (!self.IronSightsPos) then return end
		if (self.NextSecondaryAttack > CurTime()) then return end
		local bIronsights = !self.Weapon:GetNetworkedBool("Ironsights") -- RMH: was a global
		self:SetIronsights(bIronsights)
		if SERVER then
			if (not self.DrawCrosshairOnSec) then
				if (bIronsights) then
					self.Owner:CrosshairDisable()
				else
					self.Owner:CrosshairEnable()
				end
			end
		end
		self.NextSecondaryAttack = CurTime() + 0.3
	end

	function SWEP:Holster()
		self:SetIronsights(false)
		if SERVER then self.Owner:CrosshairEnable() end
		return true
	end

	function SWEP:SetIronsights(b)
		if self.Weapon:GetNetworkedBool("Ironsights") == b then return end
		self.Weapon:SetNetworkedBool("Ironsights", b)
	end

	function SWEP:GetViewModelPosition(pos, ang)
		if !self.IronSightsPos then return pos, ang end
		local bIron = self.Weapon:GetNetworkedBool("Ironsights")
		if (bIron != self.bLastIron) then
			self.bLastIron = bIron 
			self.fIronTime = CurTime()
		end
		local fIronTime = self.fIronTime or 0
		if (!bIron && fIronTime < CurTime() - ironsight_time) then
			return pos, ang
		end
		local Mul = 1.0
		if (fIronTime > CurTime() - ironsight_time) then
			Mul = math.Clamp((CurTime() - fIronTime) / ironsight_time, 0, 1)
			if (!bIron) then Mul = 1 - Mul end
		end
		local Offset = self.IronSightsPos
		if (self.IronSightsAng) then
			ang = ang * 1
			ang:RotateAroundAxis(ang:Right(), self.IronSightsAng.x * Mul)
			ang:RotateAroundAxis(ang:Up(), self.IronSightsAng.y * Mul)
			ang:RotateAroundAxis(ang:Forward(), self.IronSightsAng.z * Mul)
		end
		local Right = ang:Right()
		local Up = ang:Up()
		local Forward = ang:Forward()
		pos = pos + Offset.x * Right * Mul
		pos = pos + Offset.y * Forward * Mul
		pos = pos + Offset.z * Up * Mul
		return pos, ang	
	end
end