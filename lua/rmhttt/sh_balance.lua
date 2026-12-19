-- RMH TTT - central weapon balance.
-- RMHTTT.Balance holds per-class overrides that are deep-merged into the stored SWEP tables in BOTH realms
-- (so client prediction, HUD ammo and shop descriptions match the server). Toggle with rmh_balance (map change).
--
-- Server owners can add/replace overrides without editing Lua: put a JSON file at
-- garrysmod/data/rmhttt/balance.json, e.g.
--   { "ttt_weapon_rpg": { "credits": 2, "Primary": { "Damage": 250 } } }
-- It is sent to every client when they join, so both realms always apply identical values.
-- Run rmh_balance_dump in the server console to print the effective values of every shop weapon.

local R = RMHTTT

local cv_enabled = R.CVar("rmh_balance", 1, "Apply RMH TTT weapon balance changes (takes effect on map change)", 0, 1)
local cv_guns = R.CVar("rmh_balance_guns", 1, "Also balance the floor guns of the gun packs (M9K, TTT Weapon Collection...) (map change)", 0, 1)

-- Built-in changes, modelled on how modern TTT2 / Custom Roles servers price their shops (BALANCE.md in the
-- source repo has the full table with before/after numbers, TTK and the reason for each change):
--   * about one credit per guaranteed kill: items that can wipe several players or always kill cost 2 credits
--   * one-off power items and multi-target crowd control are limited to one purchase per round
--   * numbers that live inside weapon/entity code are rmh_* convars (see the weapon files), not fields here
R.Balance = {
	-- AWP: one bullet that kills wherever it hits (limb x0.55, body armour -30 % and a low-karma damage factor
	-- all left 125 short of 100), as Stig's shop text already promised ("1-shot-kill, only has 1 ammo").
	-- Was 125 dmg x 2 shots. One guaranteed kill = 1 credit. Also covers TTT Weapon Collection's AWP (same class).
	-- The Workshop AWP on the server is the "(Unsilenced)" version (loud AWP shot, IsSilent false); the traitor
	-- AWP is meant to be the silenced one: suppressed shot heard only nearby (like the silenced pistol, 50 dB)
	-- and no death scream
	weapon_ttt_awp = {IsSilent = true,
		Primary = {Damage = 1000, ClipSize = 1, DefaultClip = 1, Sound = "Weapon_M4A1.Silenced", SoundLevel = 50},
		EquipMenuData = {desc = "Silenced AWP sniper rifle.\n\nOne shot, and it kills wherever it hits\n(arms, legs and through body armour).\nQuiet shot, and victims die without a scream.\n\nOnly has 1 bullet."}},
	-- H.U.G.E-249: 7 -> 10 per bullet (117 -> 167 DPS, 15 -> 10 body shots). Still the 0.06 s fire rate and the
	-- wide 0.09 cone, so it shreds up close and sprays at range
	weapon_zm_sledge = {Primary = {Damage = 10}},
	-- "It's High Noon": locks on to everyone in view (+66 dmg/s each, up to 6 targets) after a global warning
	weapon_ttt_peacekeeper = {credits = 2},
	-- one 1000-dmg shot + 10 s slow motion. RMH: back to 1 credit - a single kill, like the 1-credit AWP/knife
	weapon_ttt_slowmogun = {credits = 1},
	-- 3.4 s announced charge, then a 0.5 s beam (50 x 30 dmg + 170/r200 blasts): a room wipe
	ttt_kamehameha_swep = {credits = 2},
	-- two angels that kill their target as soon as it looks away
	ttt_weeping_angel = {credits = 2},
	-- flamethrower: ~150 dmg/s area + ignite, 12 s of fuel; one per round. Kind/Slot 6 = WEAPON_EQUIP1 (slot 7):
	-- as a WEAPON_HEAVY it could not be bought while carrying any rifle/shotgun/SMG
	weapon_ttt_m2 = {credits = 2, LimitedStock = true, Kind = 6, Slot = 6},
	-- rocket 175 dmg / r200 at point blank, growing with flight time; ONE rocket: the tube starts empty and the
	-- rocket (rmh_rpg_spare_rockets, 1) is in reserve, so it has to be reloaded before the first shot
	ttt_weapon_rpg = {Primary = {ClipSize = 1, DefaultClip = 0, ClipMax = 1}},
	-- katana: slash = Damage x random(6-10); was 60-100 per 0.6 s swing at 1.75x move speed (speed is now rmh_katana_speed, 1.3)
	-- right-click dash: ~380 units in 0.24 s, cuts each player it passes through for 25, recharges in 6 s
	-- (rmh_katana_dash_distance / _damage / _cooldown)
	genji_melee = {LimitedStock = true, Primary = {Damage = 7},
		EquipMenuData = {desc = "Genji's katana. Fast slashes and you move faster while holding it.\n\nRight-click: dash forward, cutting everyone\nyou pass through. Recharges in a few seconds\n(bar under the crosshair)."}},
	-- taser: 3 charges; paralysis is now rmh_stungun_paralyze (6 s, was 10)
	stungun = {LimitedStock = true},
	-- banana: 15 sub-bombs x 90 blast damage (r230) - a room wipe
	weapon_banana = {credits = 2, LimitedStock = true},
	-- two hitscan shots, each launches the victim and blows them up (220 magnitude): two guaranteed kills
	weapon_blue_firework = {credits = 2},
	-- exploding chickens that also leave free eggs; once per round
	weapon_ttt_chickennade = {LimitedStock = true},
	-- 200/200 blast or crush kill, then you respawn at the landing; once per round
	ttt_weapon_eagleflightgun = {LimitedStock = true},
	-- 3 canisters of 4-6 headcrabs each; once per round
	weapon_ttt_headlauncher = {LimitedStock = true},
	-- instant-kill kicks are also capped at rmh_spartankick_uses (3) inside the weapon
	weapon_ttt_spartankick = {LimitedStock = true},
	-- SLAM: two 1000-damage tripmines
	weapon_ttt_slam = {LimitedStock = true},
	-- launches everyone in r400; push is now rmh_superdiscomb_force (650, was 3000 = lethal fall for the whole group)
	weapon_ttt_confgrenade_s = {LimitedStock = true},
	-- ragdolls everyone in r200 and drops their gun for rmh_gravnade_time (6 s, was 10)
	weapon_ttt_gimnade = {LimitedStock = true},
	-- everyone in r300 dances (can't shoot) for 5 s; once per round. Kind/Slot 7 = WEAPON_EQUIP2 (slot 8):
	-- as a WEAPON_NADE it could not be bought while carrying any floor grenade
	weapon_boogiebomb = {LimitedStock = true, Kind = 7, Slot = 7},
}

-- RMH: floor guns from the gun packs in the server collection (M9K Assault Rifles / Heavy Weapons / Small Arms /
-- Weapons, TTT Weapon Collection, Mini Uzi, R8, BAR, Tommy Gun) and the shop guns among them. Each pack had its
-- own idea of damage: the M9K Assault Rifles pack sets no fire delay at all, so its M4A1 fired 40-damage bullets
-- at TTT's default 0.15 s (3 shots to kill), and two M9K packs define the same classes with different numbers.
-- Every gun is now placed in a class anchored on the vanilla TTT gun of that class, which TTT itself derived from
-- Counter-Strike: Source (M16 <- CS:S M4A1, MAC-10, H.U.G.E <- M249, shotgun <- M3, rifle <- Scout, Deagle,
-- Five-seveN, Glock). Damage per shot follows the CS:S damage of the nearest CS:S gun (or the calibre for guns CS:S
-- doesn't have) on the same scale as the vanilla anchor; the fire delay then keeps the class's DPS band:
--   pistols 4 body shots (~1.1 s), magnums 3 (~1.2-1.9 s), SMGs ~150-185 DPS, assault rifles ~130-150 DPS
--   (5 shots, ~0.6-0.75 s), battle rifles 4 shots, DMRs / semi snipers 3 shots with a one-shot headshot,
--   bolt snipers 2 shots, shotguns 8 pellets ~100-130 DPS, LMGs ~160 DPS with a wide cone (the H.U.G.E, now 10 damage).
-- Classic Weapons Remade (Lykrast's TTT weapon pack, already balanced for TTT) and vanilla TTT guns are left as
-- they are: they are the reference. BALANCE.md has every gun with its old and new numbers.
-- Turn this part off with rmh_balance_guns 0 (map change).
R.BalanceGuns = {
	-- Pistol
	m9k_m92beretta = {Primary = {Damage = 25, Delay = 0.36, Cone = 0.022, Recoil = 1.3}},
	m9k_luger = {Primary = {Damage = 25, Delay = 0.36, Cone = 0.022, Recoil = 1.3}},
	m9k_sig_p229r = {Primary = {Damage = 26, Delay = 0.38, Cone = 0.02, Recoil = 1.4}},
	weapon_ttt_pistol = {Primary = {Damage = 27, Delay = 0.4, Cone = 0.02, Recoil = 1.5}},
	m9k_usp = {Primary = {Damage = 27, Delay = 0.4, Cone = 0.02, Recoil = 1.5}},
	m9k_colt1911 = {Primary = {Damage = 27, Delay = 0.4, Cone = 0.022, Recoil = 1.6}},
	m9k_hk45 = {Primary = {Damage = 27, Delay = 0.4, Cone = 0.02, Recoil = 1.5}},
	weapon_ttt_p228 = {Primary = {Damage = 26, Delay = 0.38, Cone = 0.02, Recoil = 1.4}},
	-- Machine pistol
	m9k_glock = {Primary = {Damage = 12, Delay = 0.1, Cone = 0.028, Recoil = 0.9}, HeadshotMultiplier = 1.75},
	m9k_tec9 = {Primary = {Damage = 12, Delay = 0.1, Cone = 0.034, Recoil = 1}, HeadshotMultiplier = 1.75},
	-- Magnum
	m9k_deagle = {Primary = {Damage = 37, Delay = 0.6, Cone = 0.02, Recoil = 6}, HeadshotMultiplier = 4},
	m9k_coltpython = {Primary = {Damage = 31, Delay = 0.5, Cone = 0.02, Recoil = 5}, HeadshotMultiplier = 3.5},
	m9k_model627 = {Primary = {Damage = 31, Delay = 0.5, Cone = 0.015, Recoil = 5, Automatic = false}, HeadshotMultiplier = 3.5},
	m9k_model3russian = {Primary = {Damage = 35, Delay = 0.7, Cone = 0.02, Recoil = 5.5}, HeadshotMultiplier = 4},
	m9k_remington1858 = {Primary = {Damage = 35, Delay = 0.7, Cone = 0.025, Recoil = 5.5}, HeadshotMultiplier = 4},
	m9k_m29satan = {Primary = {Damage = 37, Delay = 0.65, Cone = 0.015, Recoil = 6}, HeadshotMultiplier = 4},
	m9k_ragingbull = {Primary = {Damage = 45, Delay = 0.85, Cone = 0.02, Recoil = 7}, HeadshotMultiplier = 3.5},
	m9k_scoped_taurus = {Primary = {Damage = 45, Delay = 0.85, Cone = 0.015, Recoil = 7}, HeadshotMultiplier = 3.5},
	m9k_model500 = {Primary = {Damage = 48, Delay = 0.95, Cone = 0.02, Recoil = 8}, HeadshotMultiplier = 3.5},
	weapon_ttt_csgo_r8revolver = {Primary = {Damage = 40, Delay = 0.5}, HeadshotMultiplier = 3.5},
	-- SMG
	weapon_ttt_mp5 = {Primary = {Damage = 12, Delay = 0.075, Cone = 0.028, Recoil = 1.2}, HeadshotMultiplier = 2},
	m9k_mp5 = {Primary = {Damage = 12, Delay = 0.075, Cone = 0.026, Recoil = 1.2}, HeadshotMultiplier = 2},
	weapon_ttt_smg = {Primary = {Damage = 11, Delay = 0.065, Cone = 0.03, Recoil = 1.1}, HeadshotMultiplier = 2},
	m9k_mp7 = {Primary = {Damage = 11, Delay = 0.065, Cone = 0.025, Recoil = 1.1}, HeadshotMultiplier = 2},
	m9k_smgp90 = {Primary = {Damage = 11, Delay = 0.065, Cone = 0.03, Recoil = 1}, HeadshotMultiplier = 2},
	m9k_uzi = {Primary = {Damage = 12, Delay = 0.07, Cone = 0.03, Recoil = 1.15}, HeadshotMultiplier = 2},
	ttt_miniuzi = {Primary = {Damage = 11, Delay = 0.065, Cone = 0.045, Recoil = 1.15}, HeadshotMultiplier = 2},
	m9k_vector = {Primary = {Damage = 11, Delay = 0.06, Cone = 0.03, Recoil = 1}, HeadshotMultiplier = 2},
	m9k_ump45 = {Primary = {Damage = 15, Delay = 0.1, Cone = 0.024, Recoil = 1.4}, HeadshotMultiplier = 2},
	m9k_usc = {Primary = {Damage = 15, Delay = 0.11, Cone = 0.02, Recoil = 1.4}, HeadshotMultiplier = 2},
	m9k_bizonp19 = {Primary = {Damage = 11, Delay = 0.07, Cone = 0.03, Recoil = 1.1}, HeadshotMultiplier = 2},
	m9k_sten = {Primary = {Damage = 13, Delay = 0.08, Cone = 0.035, Recoil = 1.2}, HeadshotMultiplier = 2},
	m9k_mp40 = {Primary = {Damage = 14, Delay = 0.09, Cone = 0.025, Recoil = 1.2}, HeadshotMultiplier = 2},
	m9k_thompson = {Primary = {Damage = 15, Delay = 0.085, Cone = 0.03, Recoil = 1.4, ClipSize = 50, DefaultClip = 50}, HeadshotMultiplier = 2},
	weapon_ttt_sraeg_tommy = {Primary = {Damage = 15, Delay = 0.085, Cone = 0.04, Recoil = 1.4}, HeadshotMultiplier = 2},
	m9k_magpulpdr = {Primary = {Damage = 14, Delay = 0.08, Cone = 0.025, Recoil = 1.3}, HeadshotMultiplier = 2},
	-- Assault rifle
	m9k_m4a1 = {Primary = {Damage = 23, Delay = 0.17, Cone = 0.018, Recoil = 1.6}},
	m9k_m16a4_acog = {Primary = {Damage = 23, Delay = 0.19, Cone = 0.015, Recoil = 1.6}},
	weapon_ttt_famas = {Primary = {Damage = 21, Delay = 0.15, Cone = 0.022, Recoil = 1.5}},
	m9k_famas = {Primary = {Damage = 21, Delay = 0.15, Cone = 0.022, Recoil = 1.5}},
	weapon_ttt_galil = {Primary = {Damage = 21, Delay = 0.16, Cone = 0.025, Recoil = 1.6}},
	weapon_ttt_aug = {Primary = {Damage = 22, Delay = 0.16, Cone = 0.015, Recoil = 1.4}},
	m9k_auga3 = {Primary = {Damage = 22, Delay = 0.16, Cone = 0.015, Recoil = 1.4}},
	weapon_ttt_sg552 = {Primary = {Damage = 23, Delay = 0.17, Cone = 0.016, Recoil = 1.5}},
	m9k_ak47 = {Primary = {Damage = 25, Delay = 0.19, Cone = 0.024, Recoil = 2}},
	m9k_amd65 = {Primary = {Damage = 25, Delay = 0.19, Cone = 0.026, Recoil = 2}},
	m9k_ak74 = {Primary = {Damage = 22, Delay = 0.16, Cone = 0.02, Recoil = 1.6}},
	m9k_an94 = {Primary = {Damage = 22, Delay = 0.15, Cone = 0.018, Recoil = 1.5}},
	m9k_acr = {Primary = {Damage = 22, Delay = 0.16, Cone = 0.018, Recoil = 1.5}},
	m9k_f2000 = {Primary = {Damage = 22, Delay = 0.15, Cone = 0.02, Recoil = 1.5}},
	m9k_tar21 = {Primary = {Damage = 22, Delay = 0.16, Cone = 0.02, Recoil = 1.5}},
	m9k_l85 = {Primary = {Damage = 22, Delay = 0.17, Cone = 0.016, Recoil = 1.4}},
	m9k_g36 = {Primary = {Damage = 22, Delay = 0.16, Cone = 0.018, Recoil = 1.5}},
	m9k_g36c = {Primary = {Damage = 21, Delay = 0.15, Cone = 0.02, Recoil = 1.5}},
	m9k_vikhr = {Primary = {Damage = 19, Delay = 0.13, Cone = 0.025, Recoil = 1.6}},
	-- Battle rifle
	m9k_scar = {Primary = {Damage = 28, Delay = 0.21, Cone = 0.02, Recoil = 2.2}},
	m9k_g3a3 = {Primary = {Damage = 28, Delay = 0.21, Cone = 0.022, Recoil = 2.2}},
	m9k_fg42 = {Primary = {Damage = 26, Delay = 0.19, Cone = 0.02, Recoil = 2}},
	m9k_m1918bar = {Primary = {Damage = 27, Delay = 0.2, Cone = 0.025, Recoil = 2.2}},
	weapon_ttt_sraeg_bar = {Primary = {Damage = 27, Delay = 0.2, Cone = 0.03, Recoil = 2.2}},
	-- DMR
	m9k_m14sp = {Primary = {Damage = 34, Delay = 0.35, Cone = 0.01, Recoil = 2.5, Automatic = false}, HeadshotMultiplier = 2.5},
	m9k_fal = {Primary = {Damage = 34, Delay = 0.35, Cone = 0.012, Recoil = 2.5, Automatic = false}, HeadshotMultiplier = 2.5},
	m9k_sl8 = {Primary = {Damage = 30, Delay = 0.3, Cone = 0.012, Recoil = 2, Automatic = false}, HeadshotMultiplier = 2.5},
	m9k_svt40 = {Primary = {Damage = 36, Delay = 0.4, Cone = 0.008, Recoil = 3, Automatic = false}, HeadshotMultiplier = 3},
	weapon_ttt_sg550 = {Primary = {Damage = 40, Delay = 0.55, Cone = 0.005, Recoil = 4}, HeadshotMultiplier = 3},
	weapon_ttt_g3sg1 = {Primary = {Damage = 40, Delay = 0.55, Cone = 0.005, Recoil = 4}, HeadshotMultiplier = 3},
	-- Sniper (semi)
	m9k_dragunov = {Primary = {Damage = 45, Delay = 0.8, Cone = 0.005, Recoil = 5}, HeadshotMultiplier = 3},
	m9k_psg1 = {Primary = {Damage = 45, Delay = 0.8, Cone = 0.004, Recoil = 5}, HeadshotMultiplier = 3},
	m9k_svu = {Primary = {Damage = 45, Delay = 0.8, Cone = 0.006, Recoil = 5, Automatic = false}, HeadshotMultiplier = 3},
	-- Sniper (bolt)
	m9k_m24 = {Primary = {Damage = 50, Delay = 1.5, Cone = 0.005, Recoil = 7}, HeadshotMultiplier = 4},
	m9k_m98b = {Primary = {Damage = 55, Delay = 1.6, Cone = 0.005, Recoil = 7}, HeadshotMultiplier = 4},
	-- Thompson Contender G2: single shot, pistol slot, reload after every shot
	m9k_contender = {Primary = {Damage = 50, Delay = 1.5, Cone = 0.005, Recoil = 7}, HeadshotMultiplier = 4},
	-- Remington 7615P: TTT M9K Weapons gave this pump-action rifle 8 buckshot pellets; it fires rifle rounds (.357
	-- ammo boxes) like the other scoped rifles now
	m9k_remington7615p = {AmmoEnt = "item_ammo_357_ttt", HeadshotMultiplier = 3,
		Primary = {Damage = 45, Delay = 1.1, Cone = 0.006, Recoil = 5, NumShots = 1, Ammo = "357", ClipMax = 20}},
	-- Shotgun (pump)
	m9k_m3 = {Primary = {Damage = 11, Delay = 0.85, Cone = 0.08, Recoil = 7, NumShots = 8}},
	m9k_remington870 = {Primary = {Damage = 11, Delay = 0.85, Cone = 0.08, Recoil = 7, NumShots = 8}},
	m9k_mossberg590 = {Primary = {Damage = 11, Delay = 0.85, Cone = 0.08, Recoil = 7, NumShots = 8}},
	weapon_ttt_pump = {Primary = {Damage = 11, Delay = 0.85, Cone = 0.08, Recoil = 7, NumShots = 8}},
	m9k_ithacam37 = {Primary = {Damage = 11, Delay = 0.8, Cone = 0.085, Recoil = 7, NumShots = 8}},
	m9k_1897winchester = {Primary = {Damage = 11, Delay = 0.8, Cone = 0.085, Recoil = 7, NumShots = 8}},
	m9k_1887winchester = {Primary = {Damage = 11, Delay = 0.8, Cone = 0.085, Recoil = 7, NumShots = 8}},
	-- two barrels back to back, then a reload
	m9k_dbarrel = {Primary = {Damage = 11, Delay = 0.35, Cone = 0.09, Recoil = 7, NumShots = 8}},
	-- Shotgun (auto)
	m9k_spas12 = {Primary = {Damage = 8, Delay = 0.5, Cone = 0.07, Recoil = 5, NumShots = 8}},
	m9k_browningauto5 = {Primary = {Damage = 8, Delay = 0.5, Cone = 0.08, Recoil = 5, NumShots = 8}},
	m9k_striker12 = {Primary = {Damage = 7, Delay = 0.45, Cone = 0.075, Recoil = 5, NumShots = 8}},
	-- LMG
	m9k_m249lmg = {Primary = {Damage = 10, Delay = 0.06, Cone = 0.09, Recoil = 1.9}, HeadshotMultiplier = 2.2},
	m9k_m60 = {Primary = {Damage = 11, Delay = 0.07, Cone = 0.09, Recoil = 2.1}, HeadshotMultiplier = 2.2},
	m9k_pkm = {Primary = {Damage = 11, Delay = 0.07, Cone = 0.08, Recoil = 2.1}, HeadshotMultiplier = 2.2},
	-- Shop (traitor)
	m9k_m416 = {Primary = {Damage = 20, Delay = 0.12, Cone = 0.016, Recoil = 1.4}},
	m9k_val = {Primary = {Damage = 20, Delay = 0.12, Cone = 0.02, Recoil = 1.4}},
	m9k_honeybadger = {Primary = {Damage = 20, Delay = 0.12, Cone = 0.02, Recoil = 1.4}},
	m9k_mp5sd = {Primary = {Damage = 15, Delay = 0.085, Cone = 0.025, Recoil = 1.1}, HeadshotMultiplier = 2},
	m9k_kac_pdw = {Primary = {Damage = 16, Delay = 0.09, Cone = 0.022, Recoil = 1.2}, HeadshotMultiplier = 2},
	m9k_mp9 = {Primary = {Damage = 13, Delay = 0.075, Cone = 0.026, Recoil = 1}, HeadshotMultiplier = 2},
	-- lever action; keeps its own close-range headshot bonus (like the shotgun's)
	m9k_winchester73 = {Primary = {Damage = 35, Delay = 0.55, Cone = 0.01, Recoil = 4}},
	-- .50 / .408 snipers: 2 body shots or one headshot (the floor bolt rifles do 50-55 and need 2 as well)
	m9k_aw50 = {Primary = {Damage = 70, Delay = 2, Cone = 0.004, Recoil = 7}, HeadshotMultiplier = 4},
	m9k_barret_m82 = {Primary = {Damage = 70, Delay = 1.8, Cone = 0.004, Recoil = 7}, HeadshotMultiplier = 4},
	m9k_intervention = {Primary = {Damage = 60, Delay = 1.5, Cone = 0.004, Recoil = 7}, HeadshotMultiplier = 4},
	m9k_ares_shrike = {Primary = {Damage = 11, Delay = 0.07, Cone = 0.09, Recoil = 1.9}, HeadshotMultiplier = 2.2},
	m9k_jackhammer = {Primary = {Damage = 9, Delay = 0.4, Cone = 0.08, Recoil = 5, NumShots = 8}},
	m9k_usas = {Primary = {Damage = 9, Delay = 0.4, Cone = 0.08, Recoil = 5, NumShots = 8}},
	weapon_ttt_ak47 = {Primary = {Damage = 22, Delay = 0.13, Cone = 0.022, Recoil = 1.8}},
	weapon_ttt_tmp_s = {Primary = {Damage = 13, Delay = 0.075, Cone = 0.025, Recoil = 1}, HeadshotMultiplier = 2},
	-- Shop (detective)
	weapon_ttt_p90 = {Primary = {Damage = 12, Delay = 0.065, Cone = 0.028, Recoil = 1}, HeadshotMultiplier = 2},
}
R.BalanceApplied = R.BalanceApplied or {}

-- fields that may be overridden; keeps a typo in balance.json from creating junk keys
local ALLOWED = {
	credits = true, LimitedStock = true, AllowDrop = true, CanBuy = true, Kind = true, Slot = true, AutoSpawnable = true,
	HeadshotMultiplier = true, DeploySpeed = true, IsSilent = true, NoSights = true, AmmoEnt = true,
	Primary = {Damage = true, Delay = true, Cone = true, Recoil = true, NumShots = true, ClipSize = true, ClipMax = true, DefaultClip = true, Automatic = true, Ammo = true,
		Sound = true, SoundLevel = true},
	Secondary = {Damage = true, Delay = true, ClipSize = true, DefaultClip = true},
	EquipMenuData = {type = true, desc = true},
}

local function Merge(dst, src, allowed, path)
	for k, v in pairs(src) do
		local rule = allowed and allowed[k]
		if not rule then
			R.Log("balance: ignoring unknown field %s%s", path, tostring(k))
		elseif istable(rule) then
			if istable(v) then
				dst[k] = istable(dst[k]) and dst[k] or {}
				Merge(dst[k], v, rule, path .. k .. ".")
			end
		else
			dst[k] = v
		end
	end
end

-- pre-balance Primary values, so TTT Weapon Stats Changer (lua/autorun/ttt_weapon_stats_changer.lua), whose
-- <class>_damage etc. convars default to them, can tell "unchanged by the owner" from a real override
R.BalanceOriginal = R.BalanceOriginal or {}
R.BalanceOriginalSeen = R.BalanceOriginalSeen or {} -- survives a Lua refresh, so it never records balanced values
local seenOriginal = R.BalanceOriginalSeen

local function RecordOriginal(cls, stored, override)
	if not (istable(override.Primary) and istable(stored.Primary)) then return end
	R.BalanceOriginal[cls] = R.BalanceOriginal[cls] or {}
	seenOriginal[cls] = seenOriginal[cls] or {}
	for k in pairs(override.Primary) do
		if not seenOriginal[cls][k] then
			seenOriginal[cls][k] = true
			R.BalanceOriginal[cls][k] = stored.Primary[k]
		end
	end
end

local function ApplyOne(cls, override)
	local stored = weapons.GetStored(cls)
	if not stored then return false end
	RecordOriginal(cls, stored, override)
	Merge(stored, override, ALLOWED, cls .. ".")
	-- CLIENT copies the EquipMenuData description shown in the shop; keep it in sync when credits change
	R.BalanceApplied[cls] = true
	return true
end

R.BalanceExtra = R.BalanceExtra or {}

-- shop skins other than RMH's always show a price of 1, so say it in the description
local function AnnotateCost(cls)
	if not CLIENT then return end
	local stored = weapons.GetStored(cls)
	local cost = stored and tonumber(stored.credits)
	if not (cost and cost > 1 and istable(stored.EquipMenuData) and isstring(stored.EquipMenuData.desc)) then return end
	local note = "\n\n[RMH] Costs " .. cost .. " credits."
	if not string.find(stored.EquipMenuData.desc, note, 1, true) then
		stored.EquipMenuData.desc = stored.EquipMenuData.desc .. note
	end
end

function R.ApplyBalance()
	if not cv_enabled:GetBool() then return end
	local n = 0
	for cls, ov in pairs(R.Balance) do
		if ApplyOne(cls, ov) then n = n + 1 end
	end
	if cv_guns:GetBool() then
		for cls, ov in pairs(R.BalanceGuns) do
			if ApplyOne(cls, ov) then n = n + 1 end
		end
	end
	for cls, ov in pairs(R.BalanceExtra) do
		if ApplyOne(cls, ov) then n = n + 1 end
	end
	for cls in pairs(R.BalanceApplied) do AnnotateCost(cls) end
	if SERVER then R.Log("balance applied to %d weapons", n) end
end

-- runs after ToT/Stig/Weapon Stats Changer have finished their own Initialize tweaks
R.AfterInit("balance", R.ApplyBalance, 1)

-- RMH: slower fights. Bullet damage to players is scaled by rmh_gun_damage_scale (1 = off, the default; 0.8 =
-- guns take about 25 % longer to kill). The AWP and guns built to kill in one shot (100+ damage per bullet: Slow-Mo Gun,
-- S&W 500, the Sheriff's revolver...) are left alone, and so is everything that isn't a bullet (melee,
-- explosions, fire). Applied on the server before TTT's own karma and armour scaling.
local cv_gunscale = R.CVar("rmh_gun_damage_scale", 1, "Bullet damage multiplier for guns (1 = off; 0.8 = about 25% longer to kill)", 0.1, 1)
R.GunScaleExempt = R.GunScaleExempt or {weapon_ttt_awp = true}

if SERVER then
	local function SourceWeapon(dmg)
		local inf = dmg:GetInflictor()
		if IsValid(inf) and inf:IsWeapon() then return inf end
		local att = dmg:GetAttacker()
		if IsValid(att) and att:IsPlayer() then return att:GetActiveWeapon() end
	end

	hook.Add("EntityTakeDamage", "RMH_GunDamageScale", function(ent, dmg)
		if not IsValid(ent) or not ent:IsPlayer() then return end
		if not (dmg:IsBulletDamage() or dmg:IsDamageType(DMG_BUCKSHOT)) then return end
		local scale = cv_gunscale:GetFloat()
		if scale >= 0.999 then return end
		local wep = SourceWeapon(dmg)
		if IsValid(wep) then
			if R.GunScaleExempt[wep:GetClass()] then return end
			local p = wep.Primary
			if istable(p) and (tonumber(p.Damage) or 0) >= 100 then return end
		end
		dmg:ScaleDamage(scale)
	end)
end

if SERVER then
	util.AddNetworkString("RMHTTT_BalanceExtra")

	local function LoadExtra()
		local raw = file.Read("rmhttt/balance.json", "DATA")
		if not raw then return {} end
		local t = util.JSONToTable(raw)
		if not istable(t) then
			R.Log("data/rmhttt/balance.json is not valid JSON - ignored")
			return {}
		end
		return t
	end

	R.BalanceExtra = LoadExtra()
	local payload = util.Compress(util.TableToJSON(R.BalanceExtra) or "{}") or ""

	-- the client asks once its Lua is ready (net messages sent before net.Receive exists are dropped)
	net.Receive("RMHTTT_BalanceExtra", function(_, ply)
		if ply.RMH_GotBalance or table.IsEmpty(R.BalanceExtra) then return end
		ply.RMH_GotBalance = true
		net.Start("RMHTTT_BalanceExtra")
		net.WriteUInt(#payload, 32)
		net.WriteData(payload, #payload)
		net.Send(ply)
	end)

	concommand.Add("rmh_balance_dump", function(ply)
		if IsValid(ply) and not R.CanConfigure(ply) then return end
		for _, w in ipairs(weapons.GetList()) do
			if (istable(w.CanBuy) and #w.CanBuy > 0) or w.AutoSpawnable or R.BalanceApplied[w.ClassName] then
				local p = w.Primary or {}
				print(string.format("%-34s cost=%s dmg=%s delay=%s clip=%s/%s ammo=%s limited=%s%s", w.ClassName,
					tostring(w.credits or 1), tostring(p.Damage), tostring(p.Delay), tostring(p.ClipSize), tostring(p.DefaultClip),
					tostring(p.Ammo), tostring(w.LimitedStock), R.BalanceApplied[w.ClassName] and "  [RMH]" or ""))
			end
		end
	end)
else
	hook.Add("InitPostEntity", "RMHTTT_BalanceExtra", function()
		net.Start("RMHTTT_BalanceExtra")
		net.SendToServer()
	end)

	net.Receive("RMHTTT_BalanceExtra", function()
		local len = net.ReadUInt(32)
		local data = util.Decompress(net.ReadData(len) or "")
		local t = data and util.JSONToTable(data)
		if not istable(t) then return end
		R.BalanceExtra = t
		if cv_enabled:GetBool() then
			for cls, ov in pairs(t) do
				if ApplyOne(cls, ov) then AnnotateCost(cls) end
			end
		end
	end)
end
