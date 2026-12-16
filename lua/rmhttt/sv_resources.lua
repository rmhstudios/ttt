-- RMH TTT - client downloads.
-- RMH TTT itself is a server-side addon. Players get the models/materials/sounds of the merged addons
-- from the ORIGINAL workshop items (so nothing is re-uploaded and players who already have them download
-- nothing). Only items that actually contain client assets are listed. Players never run the Lua inside
-- those items: clients only execute Lua the server sends, and the server runs RMH TTT's merged copy.
--
-- rmh_content_workshop_id: set this to the workshop id of the "RMH TTT Content" addon (role icons and other
-- assets made for RMH TTT) once it is uploaded.

local R = RMHTTT

local cv_dl = R.CVar("rmh_workshop_downloads", 1, "Make clients download the content of the merged addons from the workshop", 0, 1)
local cv_content = R.CVar("rmh_content_workshop_id", "", "Workshop id of the RMH TTT Content addon (role icons etc.)")

R.WorkshopContent = {
	"802015788", -- Blink for TTT/TTT2 (6 files)
	"2895389104", -- Dink's TTT - Boogie Bomb (3 files)
	"1092624255", -- Jenssons (Sandbox\TTT) Mimic Spawner (T Weapon) (3 files)
	"913310851", -- Jenssons TTT BeeNade (15 files)
	"2073051145", -- Sandbox/TTT Blood Pools (20 files)
	"481692085", -- Super Discombobulator (TTT) (2 files)
	"2792071250", -- TF2-style damage direction indicators (1 files)
	"278890424", -- TTT - Cloaking Device (2 files)
	"290945941", -- TTT - Door Locker (1 files)
	"911182038", -- TTT - Headcrab Launcher (1 files)
	"284419411", -- TTT - Minifier (2 files)
	"654570222", -- TTT Banana Bomb (31 files)
	"2036561862", -- TTT Base Grenade Update (2 files)
	"712675840", -- TTT Bomb Station (1 files)
	"922918818", -- TTT Brain Parasite Gun (1 files)
	"1084813815", -- TTT Cannibalism (fixed shop-icon) (2 files)
	"788891000", -- TTT Cassidy (McCree) Peacekeeper (Its High Noon) (36 files)
	"922334896", -- TTT Chicken (52 files)
	"810154456", -- TTT Dead Ringer (38 files)
	"236217898", -- TTT DeathFaker (1 files)
	"305338718", -- TTT Detective Model (31 files)
	"1326870555", -- TTT Eagleflight (2 files)
	"922459145", -- TTT Explosive Corpse (1 files)
	"899596699", -- TTT Flashbang (also for Detective) (1 files)
	"422193735", -- TTT Grav Nade (35 files)
	"648957314", -- TTT Homerun Bat (20 files)
	"1599710095", -- TTT Kamehameha Weapon (14 files)
	"2974754896", -- TTT Pre-Round Sabotage Info (4 files)
	"2055805086", -- TTT Randomat 2.0 for Custom Roles for TTT (150 files)
	"2913571096", -- TTT Simplified Shop Icons (84 files)
	"671603913", -- TTT Space and Time-Manipulator (16 files)
	"282584080", -- TTT SpartanKick (19 files)
	"1341745907", -- TTT Traitorfier (3 files)
	"851715300", -- TTT Trigger Finger Chip (28 files)
	"3101810034", -- TTT Tweaks and Fixes (4 files)
	"296069621", -- TTT WEAPON RPG-7 (38 files)
	"1346794275", -- TTT Weeping Angel SWEP (30 files)
	"1092556189", -- Town Of Terror - More roles for TTT (The Original Custom Rol (126 files)
	"1786804187", -- Viewmodel Stains (26 files)
	"409155327", -- [Gamemode: TTT] Detective Portal Gun (220 files)
	"456189236", -- [Gamemode: TTT] Traitor Harpoon (31 files)
	"653258161", -- [TTT/2] Blue Bull (4 files)
	"254177306", -- [TTT/2] M4 SLAM (Tripmine + Remote C4) (2 files)
	"2127939503", -- [TTT/2] Prop Disguiser Improved (1 files)
	"253736514", -- [TTT/2] Traitor AWP (Unsilenced) (2 files)
	"253737867", -- [TTT/2] Traitor Silenced M4A1 (CS:S) (2 files)
	"253737047", -- [TTT/2|Sandbox] Golden Deagle V1 (29 files)
	"1433010063", -- [TTT/SB] Fortnite Building Tool (52 files)
	"378992622", -- [TTT/Sandbox] Riotshield (28 files)
	"761896763", -- [TTT/Sandbox] SlowMotion Gun (6 files)
	"2150978792", -- [TTT/TTT2] Paper Plane (10 files)
	"1421303070", -- [TTT] Blue Firework (5 files)
	"3041239513", -- [TTT] Clutterbomb (26 files)
	"3002684067", -- [TTT] DNA Scanner Model Override (18 files)
	"3528212299", -- [TTT] Deadtector (56 files)
	"2609895340", -- [TTT] Death Panel - Custom Roles Compatible (1 files)
	"2978533262", -- [TTT] Extra Randomats for TTT Custom Roles (213 files)
	"738815378", -- [TTT] Genji's Katana (23 files)
	"2958417945", -- [TTT] Lift Grenade (7 files)
	"531557904", -- [TTT] M2 Flamethrower (20 files)
	"356664308", -- [TTT] Melon Launcher (2 files)
	"2990355083", -- [TTT] Painkillers (3 files)
	"2953764767", -- [TTT] Satchel Charge (33 files)
	"896084374", -- [TTT] The T-Suitcase (2 files)
	"3014979716", -- [TTT] Zap Grenade (20 files)
	"654767702", -- ttt_Taser (For Traitors) (7 files)
	"1517464837", -- ttt_cigarette (22 files)
}

-- InitPostEntity: server.cfg has been executed by then, so rmh_workshop_downloads 0 there is honoured
hook.Add("InitPostEntity", "RMHTTT_WorkshopDownloads", function()
	if not cv_dl:GetBool() then return end
	for _, id in ipairs(R.WorkshopContent) do
		resource.AddWorkshop(id)
	end
end)

-- RMH TTT's own assets (role icons, UI art, sounds). With rmh_content_workshop_id set they come from that
-- workshop item; without it they are sent straight from the server (or your sv_downloadurl FastDL), so the
-- new roles never show missing-texture icons. This runs regardless of rmh_workshop_downloads.
R.OwnContentGlobs = {
	"materials/vgui/ttt/icon_rmh_*",
	"materials/vgui/ttt/rmh/*",
	"materials/rmhttt/*",
	"sound/rmhttt/*",
	"resource/fonts/rmhttt_*",
}

function R.OwnContentFiles()
	local out = {}
	for _, glob in ipairs(R.OwnContentGlobs) do
		local dir = string.GetPathFromFilename(glob)
		local files = file.Find(glob, "GAME")
		for _, f in ipairs(files or {}) do out[#out + 1] = dir .. f end
	end
	return out
end

hook.Add("InitPostEntity", "RMHTTT_OwnContent", function()
	local own = string.Trim(cv_content:GetString())
	if own ~= "" and tonumber(own) then
		resource.AddWorkshop(own)
		return
	end
	local files = R.OwnContentFiles()
	for _, f in ipairs(files) do resource.AddSingleFile(f) end
	R.Log("sending %d RMH TTT content files directly (set rmh_content_workshop_id to use the workshop instead)", #files)
end)
