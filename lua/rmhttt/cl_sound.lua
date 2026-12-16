-- RMH TTT - sound helper, client part (API and volume rules: see sh_sound.lua) and the Sound page of the
-- !rmh menu.

if not CLIENT then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT
R.Sound = R.Sound or {}
local Snd = R.Sound

local cvMusic = CreateClientConVar("rmh_snd_music_volume", "1", true, false,
	"Multiplier for RMH TTT music and jingles, on top of the game's Music volume (snd_musicvolume)", 0, 1)
CreateClientConVar("rmh_snd_randomat_jingle", "1", true, false, "Play the jingle when a Randomat event starts", 0, 1)
CreateClientConVar("rmh_snd_event_music", "1", true, false, "Play Randomat event music (e.g. the laugh track outro)", 0, 1)
CreateClientConVar("rmh_snd_weapon_music", "1", true, false, "Play weapon songs (SlowMotion Gun, Boogie Bomb dance)", 0, 1)
CreateClientConVar("rmh_snd_roundalert", "1", true, false, "Beep when a round starts while the game is minimized", 0, 1)

local SOUNDCHARS = "^[%^%)#%*@<>!%?%$}]+"

-- the multiplier for music: the RMH slider always, plus the game's music slider for positional sounds
-- (non-positional ones get it from the engine through the "#" sound character)
function Snd.MusicVolume(positional)
	local v = math.Clamp(cvMusic:GetFloat(), 0, 1)
	if positional then
		local mv = GetConVar("snd_musicvolume")
		v = v * math.Clamp(mv and mv:GetFloat() or 1, 0, 1)
	end
	return v
end

local function Enabled(toggle)
	if not toggle then return true end
	local cv = GetConVar(toggle)
	return not cv or cv:GetBool()
end

local active = {} -- id -> {patch, base, positional, round}

function Snd.StopMusic(id)
	local a = active[id]
	if not a then return end
	active[id] = nil
	if a.patch then a.patch:Stop() end
end

function Snd.StopAllMusic(roundOnly)
	for id, a in pairs(active) do
		if not roundOnly or a.round then Snd.StopMusic(id) end
	end
end

function Snd.PlayMusic(path, opts)
	opts = opts or {}
	if not isstring(path) or path == "" then return nil end
	local id = opts.id or path
	Snd.StopMusic(id)
	if not Enabled(opts.toggle) then return nil end

	local clean = string.gsub(path, SOUNDCHARS, "")
	local positional = IsValid(opts.ent)
	local base = math.Clamp(opts.volume or 1, 0, 1)
	local vol = base * Snd.MusicVolume(positional)
	if vol <= 0 then return nil end

	-- non-positional music hangs off the world entity (sound level 0 plays it everywhere, like the wiki's
	-- CreateSound example); pcall because the world can be missing very early on
	local ent = positional and opts.ent or game.GetWorld()
	local ok, patch = pcall(CreateSound, ent, positional and clean or ("#" .. clean))
	if not ok or not patch then return nil end
	patch:SetSoundLevel(positional and (opts.level or 75) or 0)
	patch:PlayEx(vol, math.Clamp(opts.pitch or 100, 1, 255))

	active[id] = {patch = patch, base = base, positional = positional, round = opts.round ~= false, vol = vol}
	return patch
end

-- keep playing music in step with the sliders and forget finished sounds
local nextCheck = 0
hook.Add("Think", "RMHTTT_SoundMusic", function()
	if next(active) == nil then return end
	local now = RealTime()
	if now < nextCheck then return end
	nextCheck = now + 0.25
	for id, a in pairs(active) do
		if not a.patch:IsPlaying() then
			active[id] = nil
		else
			local vol = a.base * Snd.MusicVolume(a.positional)
			if math.abs(vol - a.vol) > 0.005 then
				a.vol = vol
				a.patch:ChangeVolume(vol, 0.1)
			end
		end
	end
end)

hook.Add("TTTPrepareRound", "RMHTTT_SoundMusic", function() Snd.StopAllMusic(true) end)

---------------------------------------------------------------------------
-- Sound page of the !rmh menu
---------------------------------------------------------------------------
local function S(px) return R.Theme.S(px) end

local function BuildSound(parent)
	local scroll = vgui.Create("RMHScroll", parent)
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))

	local function Add(pnl)
		pnl:SetParent(canvas)
		pnl:Dock(TOP)
		pnl:DockMargin(0, 0, 0, S(6))
		return pnl
	end
	local function Check(label, cvar, desc)
		local cb = vgui.Create("RMHCheckbox")
		cb:SetText(label)
		if desc then cb:SetDescription(desc) end
		cb:SetConVar(cvar)
		return Add(cb)
	end

	R.Controls.Header(canvas, "Music", "Weapon songs, Randomat jingles and event music"):SetParent(canvas)
	R.Controls.Help(canvas, "Every RMH TTT sound follows the game's Volume slider, and music follows its Music volume "
		.. "slider too (Options > Audio, or snd_musicvolume). The slider below lowers RMH TTT music further.")
	local sl = vgui.Create("RMHSlider")
	sl:SetText("Music volume")
	sl:SetMinMax(0, 1)
	sl:SetDecimals(2)
	sl:SetSuffix("x")
	sl:SetConVar("rmh_snd_music_volume")
	Add(sl)

	local test = vgui.Create("RMHButton")
	test:SetText("Play a test jingle")
	test:SetTall(S(30))
	test.DoClick = function() Snd.PlayMusic("weapons/c4_initiate.mp3", {id = "rmh_test", round = false}) end
	Add(test)

	R.Controls.Header(canvas, "Optional sounds", "Turn off the cues you don't want to hear"):SetParent(canvas)
	Check("Randomat event jingle", "rmh_snd_randomat_jingle", "The short tune when a Randomat event starts")
	Check("Randomat event music", "rmh_snd_event_music", "E.g. the laugh track outro at the end of the round")
	Check("Weapon songs", "rmh_snd_weapon_music", "SlowMotion Gun song, Boogie Bomb dance music")
	Check("Round start alert while minimized", "rmh_snd_roundalert", "Beeps and flashes the taskbar when a round starts while you are tabbed out")
	return scroll
end

local function Register()
	if not (R.Settings and R.Settings.Register) then return end
	if R.Settings.pages and R.Settings.pages.sound then return end
	R.Settings.Register("sound", {title = "Sound", icon = "icon16/sound.png", order = 30, build = BuildSound})
end
Register()
hook.Add("Initialize", "RMH_SoundPage", Register)
