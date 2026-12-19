-- RMH TTT - silenced guns are actually quiet.
--
-- TTT's silenced pistol plays its shot at sound level 50, so only people close by hear it. The other silenced
-- traitor guns (the Silenced M4A1, the TTT Weapon Collection's M4A1-S and TMP-S, the M9K MP5SD / VAL / Honey
-- Badger / SVU, Classic Weapons Remade's Honey Badger...) play a suppressed sample, but at GMod's default level
-- of 75, which carries across most of a map. Every gun marked silent (SWEP.IsSilent: no death scream) now plays
-- its shot at the silenced pistol's level:
--   * TTT-based guns: Primary.SoundLevel is capped at 50 (weapon_tttbase passes it to EmitSound)
--   * guns on other bases (M9K's bobs_gun_base ignores SoundLevel): the shot's level is lowered as it is played
--
-- rmh_silenced_level sets the level (50 = TTT's silenced pistol; 75 = GMod's default, i.e. off).

RMHTTT = RMHTTT or {}
local R = RMHTTT

local cv_level = CreateConVar("rmh_silenced_level", "50", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
	"Sound level of silenced guns' shots (50 = TTT's silenced pistol, 75 = GMod default / off)", 20, 140)

local QUIET = {} -- class -> lower-case shot sound name
R.SilencedGuns = QUIET

local function IsSilencedGun(w)
	if not istable(w) or w.IsSilent ~= true or not istable(w.Primary) then return false end
	if w.Kind == WEAPON_MELEE then return false end
	local snd = w.Primary.Sound
	return isstring(snd) and snd ~= "" and (tonumber(w.Primary.Damage) or 0) > 0
end

local function Collect()
	local level = cv_level:GetInt()
	for _, w in ipairs(weapons.GetList()) do
		local cls = w.ClassName
		local stored = cls and weapons.GetStored(cls)
		if stored and IsSilencedGun(stored) then
			QUIET[cls] = string.lower(stored.Primary.Sound)
			-- remember the gun's own level so changing rmh_silenced_level can raise it again
			stored.RMH_OrigSoundLevel = stored.RMH_OrigSoundLevel or tonumber(stored.Primary.SoundLevel) or 75
			stored.Primary.SoundLevel = math.min(stored.RMH_OrigSoundLevel, level)
		end
	end
end

-- after the balance table (which makes the AWP silent) and the other addons' Initialize tweaks
R.AfterInit("silenced_guns", Collect, 1.5)

-- the shot sound of a silenced gun, whatever base played it
hook.Add("EntityEmitSound", "RMH_SilencedGuns", function(data)
	local ent = data.Entity
	if not IsValid(ent) or not ent:IsWeapon() then return end
	local snd = QUIET[ent:GetClass()]
	if not snd then return end
	local level = cv_level:GetInt()
	if data.SoundLevel <= level then return end
	local name = string.lower(data.OriginalSoundName or data.SoundName or "")
	if name ~= snd and string.lower(data.SoundName or "") ~= snd then return end
	data.SoundLevel = level
	return true
end)

cvars.AddChangeCallback("rmh_silenced_level", function() Collect() end, "RMH_SilencedGuns")
