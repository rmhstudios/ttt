-- RMH TTT - client downloads.
--
-- Single-addon mode (recommended): RMH TTT is uploaded to the workshop as ONE item (unlisted) that holds
-- the merged addons' models/materials/sounds plus RMH TTT's own icons. Players then download only that item.
-- The id is taken from rmh_workshop_id, or found automatically when the server mounts a workshop addon
-- titled "RMH TTT" (host_workshop_collection / +host_workshop_item).
--
-- Fallback (no RMH TTT workshop id known, e.g. the extracted folder is installed by hand): players get the
-- assets from the ORIGINAL workshop items listed below (rmh_workshop_downloads) and RMH TTT's own files are
-- sent directly by the server / sv_downloadurl.
--
-- Players never run Lua from workshop items: clients only execute Lua the server sends.

local R = RMHTTT

local cv_dl = R.CVar("rmh_workshop_downloads", 1, "Make clients download the content of the merged addons from the workshop", 0, 1)
local cv_wsid = R.CVar("rmh_workshop_id", "", "Workshop id of the RMH TTT item; blank = detect it from the mounted addons")
-- kept for servers that still use the old separate "RMH TTT Content" item
local cv_content = R.CVar("rmh_content_workshop_id", "", "Legacy: workshop id of a separate RMH TTT Content addon")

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
	"1290527288", -- Fortnite - Player Structures (models used by the building tool)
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
	-- TTT M9K Weapons (bundled): its models, textures and sounds come from these
	"253647726", -- TTT M9K Assault Rifles
	"254364811", -- TTT M9K Heavy Weapons
	"257522321", -- TTT M9K Small Arms
	"128089118", -- M9K Assault Rifles
	"128091208", -- M9K Heavy Weapons
	"128093075", -- M9K Small Arms
	"3451239016", -- Support C_hands for M9K (the player-arms viewmodels)
}

-- RMH TTT's own assets (role icons, UI art, sounds); sent directly in fallback mode so the new roles never
-- show missing-texture icons.
R.OwnContentGlobs = {
	"materials/vgui/ttt/icon_rmh_*",
	"materials/vgui/ttt/rmh/*",
	"materials/rmhttt/*",
	"sound/rmhttt/*",
	"resource/fonts/rmhttt_*",
	-- simplified shop icons of RMH TTT's own items (the rest of that folder comes from its workshop item)
	"materials/vgui/ttt/shop-icon-replacements/simplified buy menu icons/weapon_ttt_heimlich.png",
	"materials/vgui/ttt/shop-icon-replacements/simplified buy menu icons/weapon_ttt_jihad_bomb.png",
	"materials/vgui/ttt/shop-icon-replacements/simplified buy menu icons/weapon_ttt_grapplehook.png",
	-- Jihad Bomb models (pr0d!gy) and explosion sound, from Zaratusa's addon; sent directly because that
	-- workshop item may not be downloadable
	"models/weapons/zaratusa/jihad_bomb/*",
	"materials/models/weapons/v_models/pr0d.c4/*",
	"sound/weapons/jihad_bomb/*",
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

-- workshop id of RMH TTT itself: the convar, else a mounted workshop addon titled "RMH TTT"
function R.WorkshopID()
	local id = string.Trim(cv_wsid:GetString())
	if id ~= "" and tonumber(id) then return id end
	for _, a in ipairs(engine.GetAddons() or {}) do
		if a.wsid and a.mounted ~= false and string.lower(string.Trim(a.title or "")) == "rmh ttt" then
			return tostring(a.wsid)
		end
	end
	return nil
end

-- InitPostEntity: server.cfg has been executed by then, so the convars set there are honoured
hook.Add("InitPostEntity", "RMHTTT_Downloads", function()
	local wsid = R.WorkshopID()
	if wsid then
		resource.AddWorkshop(wsid)
		R.Log("players download RMH TTT from workshop item %s (single addon)", wsid)
		return
	end

	if cv_dl:GetBool() then
		for _, id in ipairs(R.WorkshopContent) do resource.AddWorkshop(id) end
	end

	local legacy = string.Trim(cv_content:GetString())
	if legacy ~= "" and tonumber(legacy) then
		resource.AddWorkshop(legacy)
		return
	end
	local files = R.OwnContentFiles()
	for _, f in ipairs(files) do resource.AddSingleFile(f) end
	R.Log("RMH TTT workshop id unknown: using the %d original workshop items and sending %d own files directly (set rmh_workshop_id)",
		cv_dl:GetBool() and #R.WorkshopContent or 0, #files)
end)
