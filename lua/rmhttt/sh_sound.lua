-- RMH TTT - sound helper, shared part. All music and musical stings (weapon songs, Randomat jingles and
-- event music) go through RMHTTT.Sound so the volume rules live in one place (see cl_sound.lua):
--   * every sound is an engine sound, so the game's master volume ("volume") always applies;
--   * music played without a position gets the "#" (DRYMIX) sound character and sound level 0, which is
--     how the Source engine routes a sound through the player's Music volume (snd_musicvolume);
--   * music played at an entity (3D) can't use "#" (only non-positional DRYMIX sounds follow the music
--     slider), so its volume is multiplied by snd_musicvolume by hand and kept in step while it plays;
--   * on top of that, the player's rmh_snd_music_volume multiplier and the per-cue toggles apply.
--
-- Server:  RMHTTT.Sound.PlayMusic(path, opts, recipients)   -- recipients: player / table / filter / nil = all
--          RMHTTT.Sound.StopMusic(id, recipients)
-- Client:  RMHTTT.Sound.PlayMusic(path, opts) -> handle or nil, RMHTTT.Sound.StopMusic(id),
--          RMHTTT.Sound.StopAllMusic(), RMHTTT.Sound.MusicVolume(positional)
-- opts: id (string; a new sound with the same id replaces the old one, default = path), volume (0-1),
--       pitch (default 100), toggle (client convar name that must be on, e.g. "rmh_snd_weapon_music"),
--       ent + level (play at an entity with that sound level instead of non-positional),
--       round (default true: stopped on TTTPrepareRound).

RMHTTT = RMHTTT or {}
local R = RMHTTT
R.Sound = R.Sound or {}
local Snd = R.Sound

local NET = "RMHTTT_Sound"

if SERVER then
	util.AddNetworkString(NET)

	local function Send(recipients)
		if recipients then net.Send(recipients) else net.Broadcast() end
	end

	function Snd.PlayMusic(path, opts, recipients)
		opts = opts or {}
		net.Start(NET)
		net.WriteBool(true)
		net.WriteString(path)
		net.WriteString(opts.id or path)
		net.WriteString(opts.toggle or "")
		net.WriteFloat(opts.volume or 1)
		net.WriteUInt(math.Clamp(math.floor(opts.pitch or 100), 1, 255), 8)
		net.WriteEntity(IsValid(opts.ent) and opts.ent or NULL)
		net.WriteUInt(math.Clamp(math.floor(opts.level or 75), 0, 255), 8)
		net.WriteBool(opts.round ~= false)
		Send(recipients)
	end

	function Snd.StopMusic(id, recipients)
		net.Start(NET)
		net.WriteBool(false)
		net.WriteString(id or "")
		Send(recipients)
	end
else
	net.Receive(NET, function()
		if net.ReadBool() then
			local path, id, toggle = net.ReadString(), net.ReadString(), net.ReadString()
			local vol, pitch = net.ReadFloat(), net.ReadUInt(8)
			local ent, level, round = net.ReadEntity(), net.ReadUInt(8), net.ReadBool()
			if not Snd.PlayMusic then return end
			Snd.PlayMusic(path, {
				id = id, toggle = toggle ~= "" and toggle or nil, volume = vol, pitch = pitch,
				ent = IsValid(ent) and ent or nil, level = level, round = round,
			})
		else
			local id = net.ReadString()
			if Snd.StopMusic then Snd.StopMusic(id) end
		end
	end)
end
