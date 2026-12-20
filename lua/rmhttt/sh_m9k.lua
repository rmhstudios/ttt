-- RMH TTT - TTT M9K Weapons (Workshop 716631815), bundled in RMH TTT.
--
-- The guns themselves are in lua/weapons/m9k_*, unchanged apart from the fixes marked "RMH" there. This file:
--   * shows your own playermodel's arms on them: every M9K gun gets the c_ ("player hands") viewmodel from
--     "Support C_hands for M9K" (Workshop 3451239016) and SWEP.UseHands, so TTT draws the arms of the playermodel
--     you are wearing instead of the CS:S arms baked into the old v_ models. The iron-sight positions the arms
--     addon corrected for its models are applied to TTT's IronSightsPos/IronSightsAng.
--   * keeps the guns that were traitor shop items in the TTT M9K packs (Assault Rifles / Heavy Weapons / Small
--     Arms) in the traitor shop. TTT M9K Weapons itself puts every gun on the floor; rmh_m9k_traitor_shop 0 does
--     that (map change).
-- Damage, fire rate, spread and recoil are in sh_balance.lua (R.BalanceGuns).
local R = RMHTTT
local cv_shop = R.CVar("rmh_m9k_traitor_shop", 1,
	"M9K guns that were traitor shop items in the TTT M9K packs (AW-50, Barrett, Intervention, HK416...) stay in the traitor shop (0 = they spawn on the floor; map change)", 0, 1)

local ARMS = {
	m9k_1887winchester = "models/weapons/chands_1887winchester.mdl",
	m9k_1897winchester = "models/weapons/chands_1897trenchshot.mdl",
	m9k_acr = "models/weapons/chands_rif_msda.mdl",
	m9k_ak47 = "models/weapons/c_arms_ak47.mdl",
	m9k_ak74 = "models/weapons/chands_tct_ak47.mdl",
	m9k_amd65 = "models/weapons/chands_amd_65.mdl",
	m9k_an94 = "models/weapons/chands_rif_an94.mdl",
	m9k_ares_shrike = "models/weapons/chands_ares_shrike01.mdl",
	m9k_auga3 = "models/weapons/chands_auga3sa.mdl",
	m9k_aw50 = "models/weapons/chands_aw50_awp.mdl",
	m9k_barret_m82 = "models/weapons/chands_50calm82.mdl",
	m9k_bizonp19 = "models/weapons/chands_bizon19.mdl",
	m9k_browningauto5 = "models/weapons/chands_brown_auto5.mdl",
	m9k_colt1911 = "models/weapons/chands_dmgf_co1911.mdl",
	m9k_coltpython = "models/weapons/chands_pist_python.mdl",
	m9k_contender = "models/weapons/chands_contender2.mdl",
	m9k_dbarrel = "models/weapons/chands_doublebarrl.mdl",
	m9k_deagle = "models/weapons/chands_tcom_deagle.mdl",
	m9k_dragunov = "models/weapons/chands_dragunov02.mdl",
	m9k_f2000 = "models/weapons/chands_tct_f2000.mdl",
	m9k_fal = "models/weapons/chands_fnfalnato.mdl",
	m9k_famas = "models/weapons/chands_tct_famas.mdl",
	m9k_fg42 = "models/weapons/chands_rif_fg42.mdl",
	m9k_g36 = "models/weapons/chands_rif_g362.mdl",
	m9k_g36c = "models/weapons/chands_rif_g362.mdl",
	m9k_g3a3 = "models/weapons/chands_hk_g3.mdl",
	m9k_glock = "models/weapons/chands_dmg_glock18.mdl",
	m9k_hk45 = "models/weapons/chands_pist_hk45.mdl",
	m9k_honeybadger = "models/weapons/chands_rif_honeybadger.mdl",
	m9k_intervention = "models/weapons/chands_snip_int.mdl",
	m9k_ithacam37 = "models/weapons/chands_ithaca_m37shot.mdl",
	m9k_jackhammer = "models/weapons/chands_jackhammer2.mdl",
	m9k_kac_pdw = "models/weapons/chands_kac_pdw1.mdl",
	m9k_l85 = "models/weapons/chands_rif_l85.mdl",
	m9k_luger = "models/weapons/chands_p08_luger.mdl",
	m9k_m14sp = "models/weapons/chands_snip_m14sp.mdl",
	m9k_m16a4_acog = "models/weapons/chands_m16_acog.mdl",
	m9k_m1918bar = "models/weapons/chands_m1918bar.mdl",
	m9k_m24 = "models/weapons/chands_dmg_m24s.mdl",
	m9k_m249lmg = "models/weapons/chands_machinegun249.mdl",
	m9k_m29satan = "models/weapons/chands_pist_satan2.mdl",
	m9k_m3 = "models/weapons/chands_benelli_m3_s90.mdl",
	m9k_m416 = "models/weapons/chands_hk416rif.mdl",
	m9k_m4a1 = "models/weapons/chands__m4a1_iron.mdl",
	m9k_m60 = "models/weapons/chands_m60machinegun.mdl",
	m9k_m92beretta = "models/weapons/chands_pistberettam92.mdl",
	m9k_m98b = "models/weapons/chands_snip_m98bravo.mdl",
	m9k_magpulpdr = "models/weapons/chands_pdr_smg.mdl",
	m9k_minigun = "models/weapons/chands_minigunvulcan.mdl",
	m9k_model3russian = "models/weapons/chands_pist_model3.mdl",
	m9k_model500 = "models/weapons/chands_swmodel_500.mdl",
	m9k_model627 = "models/weapons/chands_swmodel_627.mdl",
	m9k_mossberg590 = "models/weapons/chands_shot_mberg_590.mdl",
	m9k_mp40 = "models/weapons/chands_smg_mp40.mdl",
	m9k_mp5 = "models/weapons/chands_navymp5.mdl",
	m9k_mp5sd = "models/weapons/chands_hkmp5sd.mdl",
	m9k_mp7 = "models/weapons/chands_mp7_silenced.mdl",
	m9k_mp9 = "models/weapons/chands_b_t_mp9.mdl",
	m9k_pkm = "models/weapons/chands_russ_pkm.mdl",
	m9k_psg1 = "models/weapons/chands_psg1_snipe.mdl",
	m9k_ragingbull = "models/weapons/chands_raging_bull.mdl",
	m9k_remington1858 = "models/weapons/chands_pist_re1858.mdl",
	m9k_remington7615p = "models/weapons/chands_remington_7615p.mdl",
	m9k_remington870 = "models/weapons/chands_rem870tactical.mdl",
	m9k_scar = "models/weapons/chands_scarh.mdl",
	m9k_scoped_taurus = "models/weapons/chands_raging_bull_scoped.mdl",
	m9k_sig_p229r = "models/weapons/chands_sick_p228.mdl",
	m9k_sl8 = "models/weapons/chands_hk_sl8.mdl",
	m9k_smgp90 = "models/weapons/chands_p90_smg.mdl",
	m9k_spas12 = "models/weapons/chands_spas12_shot.mdl",
	m9k_sten = "models/weapons/chands_smgsten.mdl",
	m9k_striker12 = "models/weapons/chands_striker_12g.mdl",
	m9k_svt40 = "models/weapons/chands_snip_svt40.mdl",
	m9k_svu = "models/weapons/chands_sniper_svu.mdl",
	m9k_tar21 = "models/weapons/chands_imi_tavor.mdl",
	m9k_tec9 = "models/weapons/chands_tec_9_smg.mdl",
	m9k_thompson = "models/weapons/chands_tommy_g.mdl",
	m9k_ump45 = "models/weapons/chands_hk_ump_45.mdl",
	m9k_usas = "models/weapons/chands_usas12_shot.mdl",
	m9k_usc = "models/weapons/chands_hkoch_usc.mdl",
	m9k_usp = "models/weapons/chands_pist_fokkususp.mdl",
	m9k_uzi = "models/weapons/chands_imi_uzi01.mdl",
	m9k_val = "models/weapons/chands_dmg_vally.mdl",
	m9k_vector = "models/weapons/chands_kriss_svs.mdl",
	m9k_vikhr = "models/weapons/chands_dmg_vikhr.mdl",
	m9k_winchester73 = "models/weapons/chands_winchester1873.mdl",
}
-- iron-sight positions that differ on the arms models (from the arms addon)
local SIGHTS = {
	m9k_tar21 = {Vector(-5.861, 0, 0.959), Vector(0.703, 0, 0)},
	m9k_m4a1 = {Vector(4.157, 0, 0.8), Vector(0, 0, 0)},
	m9k_coltpython = {Vector(-2.753, -1.676, 1.706), Vector(0.641, 0.025, 0.000)},
	m9k_model500 = {Vector(-1.843, -1.675, 0.404), Vector(0.192, 0.000, 0.000)},
	m9k_luger = {Vector(2.700, -2.122, 2.250), Vector(0.423, -0.013, 0.000)},
	m9k_sig_p229r = {Vector(-2.663, -0.686, 1.010), Vector(0.300, 0.000, 0.000)},
	m9k_m29satan = {Vector(-2.730, -1.247, 0.416), Vector(0.505, 2.407, 0.000)},
	m9k_vector = {Vector(3.973, -0.129, 1.657), Vector(-1.922, 0.481, 0.000)},
	m9k_smgp90 = {Vector(2.707, -2.460, 2.129), Vector(0.000, 0.000, 0.000)},
	m9k_uzi = {Vector(-2.981, -2.629, 1.623), Vector(0.109, -0.802, 1.725)},
	m9k_thompson = {Vector(3.379, 0.000, 1.820), Vector(-1.896, -4.039, 0.000)},
	m9k_bizonp19 = {Vector(3.339, 0.000, 0.739), Vector(0.854, -0.578, 0.000)},
	m9k_fal = {Vector(-3.76, 0, 0.649), Vector(0.3, 0, 0)},
	m9k_an94 = {Vector(3.47, 0, 1.520), Vector(0.029, 0.07, 0)},
	m9k_famas = {Vector(-6.196, 0, 0.79), Vector(0, 0, 0)},
	m9k_g36 = {Vector(2.855, -0.857, 1.040), Vector(0.230, 0.000, 0.000)},
	m9k_vikhr = {Vector(-2.22, 0, 0.239), Vector(1.406, 0, 0)},
	m9k_g3a3 = {Vector(-4.1, 0, 1.6), Vector(-0.301, -0.301, 0)},
	m9k_ak47 = {Vector(5.239, 0, 2.159), Vector(0.638, -0.021, 0.000)},
	m9k_m60 = {Vector(-7.611, -2.763, 2.951), Vector(0.000, 0.000, 0.000)},
	m9k_1887winchester = {Vector(5.810, 0.000, 2.480), Vector(0.000, 0.000, 2.295)},
	m9k_ithacam37 = {Vector(2.590, -1.429, 2.030), Vector(0.850, 0.000, 0.000)},
	m9k_mossberg590 = {Vector(-2.800, 1.000, 1.280), Vector(-0.040, -0.780, 3.000)},
	m9k_1897winchester = {Vector(2.859, 0.000, 1.640), Vector(0.650, 0.000, 0.000)},
	m9k_usas = {Vector(4.339, -2.159, 1.099), Vector(0.072, -0.235, 0.000)},
	m9k_spas12 = {Vector(2.667, 0.394, 1.709), Vector(0.000, 0.000, 0.000)},
	m9k_m249lmg = {Vector(-4.025, 0.000, 1.754), Vector(0.210, 0.016, 0.000)},
	m9k_striker12 = {Vector(3.455, -1.045, 1.795), Vector(2.502, 0.171, 0.000)},
	m9k_kac_pdw = {Vector(3.36, 0.000, 1.25), Vector(0.710, 0.135, 0.000)},
	m9k_m92beretta = {Vector(-3.6, 0, 1), Vector(0, 0, 0)},
	m9k_scar = {Vector(-3.328, 0, 0.155), Vector(0, 0, 0)},
	m9k_amd65 = {Vector(4.355, 0, 2.98), Vector(-4.222, 0, 0)},
}

-- The arms models of these two are right-handed (the old v_ models were mirrored)
local UNFLIP = {m9k_psg1 = true, m9k_remington7615p = true}

-- desc = shop text. silent = no death scream and a quiet shot (sh_silenced.lua), as in the TTT M9K packs
local SHOP = {
	m9k_m416 = {silent = true, sound = "hk416weapon.SilencedSingle", desc = "Silenced HK416 assault rifle.\n\nQuiet shots, and victims die without a scream."},
	m9k_val = {silent = true, desc = "AS VAL, an integrally silenced rifle.\n\nQuiet shots, and victims die without a scream."},
	m9k_honeybadger = {silent = true, desc = "AAC Honey Badger, a silenced rifle.\n\nQuiet shots, and victims die without a scream."},
	m9k_kac_pdw = {silent = true, desc = "Silenced KAC PDW.\n\nQuiet shots, and victims die without a scream."},
	m9k_mp5sd = {silent = true, desc = "MP5SD, a silenced SMG.\n\nQuiet shots, and victims die without a scream."},
	m9k_mp9 = {silent = true, desc = "Silenced MP9 SMG.\n\nQuiet shots, and victims die without a scream."},
	m9k_winchester73 = {silent = true, desc = "Winchester 1873 lever-action rifle.\n\nQuiet shots, and victims die without a scream."},
	m9k_aw50 = {desc = "AW-50 .50 calibre sniper rifle.\n\nTwo body shots or one headshot kill."},
	m9k_barret_m82 = {desc = "Barrett M82 .50 calibre sniper rifle.\n\nTwo body shots or one headshot kill."},
	m9k_intervention = {desc = "CheyTac Intervention sniper rifle.\n\nTwo body shots or one headshot kill."},
	m9k_ares_shrike = {desc = "Ares Shrike light machine gun.\n\n150-round belt."},
	-- the Minigun is a traitor item in its own file (TTT M9K Heavy Weapons), whatever rmh_m9k_traitor_shop says
	m9k_minigun = {desc = "M134 Minigun.\n\nShreds everything in front of you."},
	m9k_jackhammer = {desc = "Pancor Jackhammer automatic shotgun."},
	m9k_usas = {desc = "USAS-12 automatic shotgun."},
}

-- icons the gun packs point at but never shipped (or misspelled)
local ICONS = {
	m9k_model3russian = "vgui/ttt/model3russian.png",
	m9k_g36 = "vgui/ttt/g36c.png",
	m9k_minigun = "vgui/ttt/shop-icon-replacements/simplified buy menu icons/weapon_minigun.png",
	m9k_model500 = "vgui/ttt/ragingbull.png",
}

-- Whether an M9K gun spawns on the floor, whether or not Apply() has run yet: the ToT map config's one-time
-- "add the M9K guns to Random Weapons" pass (sv_tot_random_weapons.lua) can run before it.
function R.M9KIsFloorGun(cls)
	if cv_shop:GetBool() and SHOP[cls] then return false end
	local w = weapons.GetStored(cls)
	return w ~= nil and w.AutoSpawnable == true and not WEPS.IsEquipment(w)
end

local function Apply()
	local arms, shop = 0, 0
	for cls, mdl in pairs(ARMS) do
		local w = weapons.GetStored(cls)
		if w then
			w.ViewModel = mdl
			w.UseHands = true
			if UNFLIP[cls] then w.ViewModelFlip = false end
			local s = SIGHTS[cls]
			if s then w.IronSightsPos, w.IronSightsAng = s[1], s[2] end
			-- "materials/vgui/ttt/x.png" -> "vgui/ttt/x.png" (Material() looks inside materials/ already)
			if isstring(w.Icon) then w.Icon = string.gsub(w.Icon, "^materials/", "") end
			if ICONS[cls] then w.Icon = ICONS[cls] end
			if SERVER then util.PrecacheModel(mdl) end
			arms = arms + 1
		end
	end
	if cv_shop:GetBool() then
		for cls, d in pairs(SHOP) do
			local w = weapons.GetStored(cls)
			if w then
				w.CanBuy = {ROLE_TRAITOR}
				w.AutoSpawnable = false
				w.Kind = WEAPON_EQUIP1
				w.Slot = 6
				w.IsSilent = d.silent or false
				if d.sound and istable(w.Primary) then w.Primary.Sound = Sound(d.sound) end
				w.EquipMenuData = {type = "item_weapon", desc = d.desc}
				shop = shop + 1
			end
		end
	end
	R.Log("m9k: %d guns use the playermodel's arms, %d are traitor shop items", arms, shop)
end
R.AfterInit("m9k_guns", Apply, 0)
