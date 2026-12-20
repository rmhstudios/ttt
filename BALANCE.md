# RMH TTT weapon balance

This file covers every weapon and item a player can buy, find, or get from a role or event: its numbers before and after the RMH balance pass, time-to-kill (TTK) where that applies, a verdict (**weak**, **fine** or **OP** = overpowered, judged before the change), its use (the situation where it is the best pick), and why it changed.
It is not part of the built addon (`addon.json` ignores `*.md`). README.md has the short version.

## How the numbers were judged

* **Reference values** come from the vanilla TTT weapons in Garry's Mod's own `gamemodes/terrortown` (M16, Deagle, knife, C4 and the rest), and from TTT2's versions of the same weapons ([TTT2 repo](https://github.com/TTT-2/TTT2): `weapon_tttbase.lua` keeps the 2.7× default headshot multiplier, and `weapon_ttt_stungun.lua` keeps vanilla's UMP numbers). The Custom Roles for TTT docs ([configuring role weapons](https://custom-roles-for-ttt.github.io/TTT-Custom-Roles/tutorials/configuring_role_weapons.html)) were used for how modern servers shape shops.
* **Price rule** (modern TTT2 / Custom Roles servers): an item costs about **1 credit per guaranteed kill**. Anything that can kill two or more players, or anyone in one action, costs **2 credits**. Vanilla traitors start with 2 credits, so a 2-credit item takes the whole starting budget.
* **Stock rule:** an item that can decide a round (multi-kills, multi-target stuns, one-shot power items) is **one per round** (`LimitedStock`). Utility and single-kill items can stay unlimited.
* **TTK** is for a 100 HP target without armor: `(shots - 1) × delay`. Body hits take ×1 and limb hits ×0.55. Headshots use the weapon's multiplier (default 2.7). Body armor takes 30 % off bullet damage. Fall damage in TTT is `(0.05 × (speed - 420))^1.75` above 450 u/s. Blast damage falls off linearly to 0 at the edge of its radius, so the kill radius is `radius × (1 - 100/damage)`.

## Fix that affected every balanced gun

`lua/autorun/ttt_weapon_stats_changer.lua` (TTT Weapon Stats Changer) creates `<class>_damage / _firedelay / _spread / _recoil / _ammosize / _startingammo` convars on `InitPostEntity`, before the RMH balance table is applied. On the first round it wrote all of them back. That silently undid every balanced `Primary` value: Genji's katana was back to 10 × (6–10) per slash, for example. It now applies only the convars a server owner actually changed. Owners can still use those convars as before.

## Traitor shop

| Item (class) | Slot | Price / stock before → after | Numbers before → after | TTK / lethality | Verdict | Use | Reason |
|---|---|---|---|---|---|---|---|
| AWP (`weapon_ttt_awp`) | 7 | 1, one per round | **125 dmg × 2 shots → 1000 dmg × 1 shot**, 2 s | **Any hit kills** (was: a chest hit on an unarmoured target; limbs did 69, armour 87). **Silenced**: the Workshop AWP on the server is the "(Unsilenced)" version, so the shot is set back to a suppressed sound heard only nearby, with no death scream | weak (unreliable) | One certain long-range kill | An AWP should one-shot. 125 failed on limb hits, through body armour and at low karma, and the shop text already promised "1-shot-kill, 1 ammo". One guaranteed kill = 1 credit |
| Silenced M4A1 (`weapon_ttt_silm4a1`) | 7 | 1, one per round | 18 dmg / 0.114 s, 30+60 | 0.57 s body, 0.23 s HS (158 DPS) | fine | Winning a gunfight without making noise | The traitor's "real gun"; floor MAC-10 out-DPSes it but is loud and inaccurate |
| Peacekeeper (`weapon_ttt_peacekeeper`) | 7 | 2, one per round | +66 dmg/s on everyone in view (max 6), 7 s | 1.5 s of lock-on per target | fine | Wiping a room you can see into | Global "It's High Noon" warning and you're frozen; already 2 credits |
| Slow-Mo Gun (`weapon_ttt_slowmogun`) | 7 | **2 → 1**, one per round | 1 shot, 1000 dmg, then 10 s slow motion for everyone | One shot, kills through armor | weak at 2 | A guaranteed single kill plus 10 s of chaos to escape in | At 2 credits it was strictly worse than the 1-credit AWP. One kill is worth 1 credit |
| Kamehameha (`ttt_kamehameha_swep`) | 7 | 2, one per round | 3.4 s announced charge, then 50 × (30 dmg + 170/r200 blast) over 0.5 s | Anyone near the beam dies | fine | Room wipe | Long global warning and you're frozen |
| Weeping Angel (`ttt_weeping_angel`) | 7 | 2, one per round | 2 angels, 500-dmg stab when the target looks away | Slow, but certain | fine | Two delayed kills | Victims can stall by watching it |
| Blue Firework (`weapon_blue_firework`) | 7 | **1 → 2**, one per round | 2 hitscan shots; each launches the victim and explodes (magnitude 220) | Each hit is a certain kill, plus splash | **OP** | Two quick, flashy kills | Two guaranteed hitscan kills for 1 credit beat every other 1-credit item |
| M2 Flamethrower (`weapon_ttt_m2`) | **3 → 7** | 2, one per round | 150 fuel, ~150 dmg/s area + ignite, 520 range | Under 1 s up close | fine | Clearing a corridor or room at short range | Slot moved from heavy (rifle slot) to equipment: as a heavy weapon it couldn't be bought while you carried a rifle, shotgun or SMG |
| RPG (`ttt_weapon_rpg`) | 7 | 1, one per round | rockets **3 → 1** (tube starts empty, 1 rocket in reserve: reload before the first shot; `rmh_rpg_spare_rockets`); 175 dmg / r200 at point blank, +125 dmg / +225 radius per second of flight | Kill radius ~86 units at point blank, ~140 at 0.3 s flight | **OP** | Hitting a group at range | Three group kills for 1 credit. Two is still the best value per blast |
| Genji's Katana (`genji_melee`) | 7 | 1, one per round | 7 × (6–10) = 42–70 per 0.6 s slash, 1.3× speed (`rmh_katana_speed`) | 0.6 s (76 %) or 1.2 s | fine | Fast melee hunting | Earlier pass. The value now actually applies (see the fix above) |
| Taser (`stungun`) | 7 | 1, one per round | 3 charges, 400 range; paralysis **10 → 6 s** (`rmh_stungun_paralyze`), mute **12 → 8 s** (`rmh_stungun_mute`) | Not a kill itself | **OP** | Silencing and disabling witnesses | Three 10 s ragdolls were three free kills. 6 s still gives you a kill, not a free one. Modern TTT2 tasers stun for a few seconds |
| Banana Bomb (`weapon_banana`) | 8 | 2, one per round | 15 sub-bombs × 90 dmg, r230 | Room wipe | fine | Clearing a room after a fuse | Earlier pass |
| Heimlich Maneuver (`weapon_ttt_heimlich`), new | 8 | 1, one per round | **One use** (1 round in the clip; the first version gave the weapon back after every maneuver). Grab a player within 90 units: you are both posed as ragdolls for **10 s** (`rmh_heimlich_time`, first version 20), then **the victim explodes** (a kill credited to you). The blast also does up to **50** damage to everyone else within **200** units, falling off with distance and blocked by walls (`rmh_heimlich_blast_damage`, `rmh_heimlich_blast_radius`); you, holding the victim, are spared. The first version halved their health instead. **No god mode** (the first version made both players spectators, untouchable for 20 s): shots, knives, blasts and fire on either ragdoll hurt that player, with TTT's headshot, limb, armour and karma scaling. If you die first, the victim lives | One certain kill after 10 s, unless someone kills you first | fine | A silent-ish kill on someone alone; anyone who sees it has 10 s to shoot you off them | New. One kill = 1 credit, and you are stuck and exposed for 10 s to get it. Can also come out of the detective's T-Suitcase |
| Jihad Bomb (`weapon_ttt_jihad_bomb`), new | 9 | 1, one per round | Left click arms it: **2 s** countdown with faster and faster beeps (`rmh_jihad_fuse`), then a blast of **250** at the centre falling off to 0 at **400** units, blocked by walls (`rmh_jihad_damage`, `rmh_jihad_radius`). The bomber always dies. Killing the bomber during the countdown stops it. Zaratusa's original added 125 damage through walls to everyone within 550 units on top of a 200-damage blast | Kills everyone within about 240 units in the open (100 HP), 125 at 200 units | fine | Trading your life for a crowded room | New. It costs your life, so 1 credit even though it can kill several players; the beeping gives people nearby 2 s to shoot you or run. In a slot of its own (key 9), so it never blocks another item or the DNA scanner |
| Spartan Kick (`weapon_ttt_spartankick`) | 8 | 1, one per round | 3 kicks (`rmh_spartankick_uses`), 2 s loud wind-up, 130 range, instant kill; breaks doors | Instant after the wind-up | fine | Melee kills, plus breaking doors open | Earlier pass. The wind-up and the shout balance three kicks |
| Chicken Egg (`weapon_ttt_chickennade`) | 7 | 1, one per round | 1 chicken, 60 HP, explodes 40/r140 + 90/r360 | Chip damage, splash | fine | Distraction and area damage | Earlier pass |
| Eagleflight Gun (`ttt_weapon_eagleflightgun`) | 7 | 1, one per round | Fly as a ragdoll, 200 dmg / r200 blast on landing, respawn there | Kill radius 100 | fine | Long-range strike that also gets you away | Earlier pass |
| Headcrab Launcher (`weapon_ttt_headlauncher`) | 7 | 1, one per round | 3 canisters × 4–6 headcrabs | Slow | fine | Area denial and chaos | Earlier pass |
| M4 SLAM (`weapon_ttt_slam`) | 7 | 1, one per round | 2 mines, 1000 dmg / r200, tripwire or remote | Kill radius 180 | fine | Trapping a doorway or path | Earlier pass |
| Super Discombobulator (`weapon_ttt_confgrenade_s`) | 8 | 1, **unlimited → one per round** | r400; push **3000 → 650** (`rmh_superdiscomb_force`; vanilla discombobulator is 256) | Before: everyone in r400 was launched ~7000 units up, certain death outdoors. Now ~350 units up, ~70 fall damage on flat ground, lethal off ledges | **OP** | Throwing a group off a ledge or out of cover before you shoot | It was a 1-credit multi-kill grenade with unlimited stock |
| Grav Nade (`weapon_ttt_gimnade`) | 7 | 1, **unlimited → one per round** | r200; victims become ragdolls and drop their gun for **10 → 6 s** (`rmh_gravnade_time`) | Setup for kills | **OP** | Disarming a group before a fight | 10 s of helplessness per grenade, with unlimited purchases |
| Boogie Bomb (`weapon_boogiebomb`) | **4 → 8** | 1, **unlimited → one per round** | r300, victims dance for 5 s (can move, can't shoot) | Setup for kills | fine (stackable) | Shutting down a group's guns for 5 s | Moved out of the grenade slot, where it couldn't be bought while you carried a floor grenade. One per round, like the other multi-target stuns |
| Melon Launcher (`melonlauncher`) | 8 | 1, one per round | 1 melon; blast **120/r150 → 150/r250** (`rmh_melon_damage`, `rmh_melon_radius`) | Kill radius **25 → 83 units** | **weak** | A cheap one-shot explosive for one target (or two standing close) | It hardly ever killed anyone |
| Harpoon (`ttt_m9k_harpoon`) | 8 | 1 | 1 thrown harpoon, damage = speed / 4 (~500) | One hit | fine | A silent, skill-based ranged kill | Like the knife throw: one kill per credit |
| Traitorfier (`ttt_weapon_traitorfier`) | 8 | 1, one per round | 70 % chance to turn a player into a traitor; needs 65 HP + 35 s or a traitor body + 5 s | Converts instead of killing | fine | Recruiting when your team is losing | The costs and the 30 % failure balance a +1 traitor |
| Brain Parasite (`weapon_ttt_brain`) | 7 | 1, one per round | 1 dart; the victim fires their gun for 10 s, then dies at 20 s | Delayed certain kill | fine | Making an innocent shoot their friends | One kill for 1 credit, and the victim can still talk |
| Boom Body (`weapon_boombody`) | 7 | 1 | Fake body; 300 dmg / r190 when someone presses E within 110 | Kill radius ~127 | fine | A trap for whoever searches the body | Needs a victim to walk up and press E |
| Beenade (`weapon_ttt_beenade`) | 8 | 1, one per round | 6 bees (`beecount`), 15 dmg per sting to innocents (5 to traitors), 20 HP each | Chip damage | fine | Area denial and distraction | |
| Death Faker (`weapon_ttt_bodyspawn`) | 7 | 1 | Fake body with a chosen name, role and weapon | none | fine | Framing someone, or faking a death | Utility |
| Cannibalism (`weapon_ttt_cannibal`) | 8 | 1, one per round | Eats one body: heal **30 → 50** over 3 s (`rmh_cannibal_heal`, can go above max HP); 3 s frozen | none | **weak** | Removing the evidence of a kill and healing up | +30 HP plus 3 s frozen in plain sight was not worth a credit |
| Door Locker (`weapon_ttt_locker`) | 7 | 1 | 5 locks × 30 s | none | fine | Trapping people in or out of rooms | Utility |
| Mimic Spawner (`weapon_ttt_minic`) | 8 | 1, one per round | Turns **1–60 → 12–30** props into mimics (`rmh_mimic_min`, `rmh_mimic_max`); 55–60 HP, 5 dmg hits (10 vs detectives), they multiply | Chip damage over time | weak / OP (lottery) | Map-wide chaos that splits the innocents up | The roll decided whether it was a wasted credit or a swarm |
| Painkillers (`weapon_ttt_painkillers`) | 8 | 1, one per round | Heals to full; the bonus decays 1 HP per 2 s | none | fine | Surviving the next fight | Same in TTT2 |
| Paper Plane (`weapon_ttt_paper_plane`) | 7 | 1, one per round | Homes on the nearest enemy, 200 dmg / r150 | Kill radius 75; can be shot down | fine | A remote kill on someone who is alone | |
| Prop Disguiser (`weapon_ttt_prop_disguiser`) | 8 | 1 | Disguise **10 → 20 s**, cooldown **30 → 20 s** (`ttt_prop_disguiser_time`, `ttt_prop_disguiser_cooldown`); half health while you're a prop | none | **weak** | Hiding, ambushes | 10 s was too short to hide or wait for anyone |
| Trigger Finger Chip (`traitor_chip`) | 7 | 1 | Fires the victim's gun remotely | Via the victim's gun | fine | Framing an innocent | Utility |
| Bomb Station (`weapon_ttt_bomb_station`) | 7 | 1, one per round | Fake health station, 1000 dmg / r400 when used | Kill radius 360 | fine | A room-wipe trap | Needs someone to use it, and can be shot. Same as TTT2 |
| Cloaking Device (`weapon_ttt_cloak`) | 8 | 1 | Nearly invisible while held (name, shadow and blood still show) | none | fine | Sneaking up and getting away | |
| Dead Ringer (`weapon_ttt_dead_ringer`) | 7 | 1, one per round | Fake death + short cloak (8 charge) | none | fine | Escaping a lost fight | |
| Minifier (`weapon_ttt_minifier`) | 8 | 1 | Half size; health kept **50 → 75 %** (`rmh_minifier_health`) | none | **weak** | Small hitbox, hiding in vents and small spaces | Half health cancelled out the smaller hitbox, so shrinking was a downgrade |
| Minty Blink (`weapon_ttt_minty_blink`) | 7 | 1, one per round | 4 charges, 2.5 s recharge, 2048 range (`ttt_minty_blink_*`) | none | fine | Fast repositioning and escapes | |
| SATM (`weapon_ttt_satm`) | 8 | 1, one per round | 3 uses: slow / speed time for 10 s, 1 teleport (`ttt_satm_*`) | none | fine | Escapes, or speeding up a fight | |
| Flashbang (`weapon_ttt_flashbang`), traitor + detective | 8 | 1 | Blinds up to 6 s depending on distance | none | fine | Entering a defended room | |
| Homerun Bat (`weapon_ttt_homebat`), traitor + detective | 8 | 1, one per round | 3 swings × 35 dmg + ~1000 u/s launch | Launch often kills via fall or a ledge | fine | Knocking people off maps or away from you | |
| Fortnite Building (`weapon_ttt_fortnite_building`), traitor + detective | own slot | 1, one per round | Build walls, ramps, floors | none | fine | Cover and blocking paths | Loadout for everyone when `ttt_fortnite_builder_loadout 1` |
| Blue Bull (item), traitor + detective | item | 1 | 1.2× move speed | none | fine | Speed | |
| Vanilla: knife, C4, silenced pistol, flare gun, Newton launcher, teleporter, radio, decoy, body armor, radar, disguiser | 7/8/item | 1 | vanilla | Knife instant from behind; silenced pistol 1.14 s / 0.38 s HS | fine | (vanilla) | Untouched reference items |

## Detective shop

| Item (class) | Slot | Price / stock | Numbers | Verdict | Use | Change |
|---|---|---|---|---|---|---|
| Golden Deagle (`weapon_ttt_powerdeagle`) | 7 | 1, one per round | 2 bullets (`ttt_golden_deagle_bullets`): kills the traitor team instantly, shooting an innocent kills you, 37 dmg to others | fine | Confirming a suspect by shooting them | none (TTT2 standard) |
| Riot Shield (`riotshield`) | 8 | 1 | Blocks frontal bullets until it breaks; charge knocks people down | fine | Pushing into a traitor's line of fire | none |
| Portal Gun (`ttt_weapon_portalgun`) | 8 | 1 | Two portals | fine | Mobility and escape | none |
| Grappling Hook (`weapon_ttt_grapplehook`), new, also in the traitor shop | 7 | 1, one per round | Hold left click: reel in at **800** u/s (`rmh_grapple_speed`) and hang at the anchor; hold right click: swing. Range **1500** (`rmh_grapple_range`), **0.5 s** between shots (`rmh_grapple_cooldown`). No fall damage while on the rope | fine | Mobility: reaching roofs and vents, escaping | New (based on Nesjob's Grapple Hook, which took the primary-weapon slot) |
| The T-Suitcase (`weapon_ttt_traitor_case`) | 7 | 1, one per round | A random traitor-shop weapon (the Heimlich Maneuver included) | fine (gamble) | Giving a detective a traitor toy | none |
| Randomat-4000 (`weapon_ttt_randomat`) | 8 | 1, one per round (`ttt_randomat_rebuyable`) | Triggers a random event | fine | Shaking up a round the innocents are losing | none |
| Homerun Bat, Flashbang, Fortnite Building, Blue Bull | | | see traitor table | fine | | none |
| Vanilla: UMP prototype (9 dmg / 0.1 s, push), health station, defuser, binoculars, visualizer, radar, body armor, teleporter | | 1 | vanilla | fine | (vanilla) | none |

## Floor weapons (anyone can pick these up)

| Weapon | Numbers | TTK body / HS | Verdict | Use |
|---|---|---|---|---|
| M16 (vanilla) | 23 / 0.19 s, HS ×2.7 | 0.76 s / 0.19 s | fine | All-round rifle |
| MAC-10 (vanilla) | 12 / 0.065 s, cone 0.03 | 0.52 s / 0.20 s | fine | Close-range spray |
| H.U.G.E-249 | **10** (was 7) / 0.06 s, 150 rounds, cone 0.09 | 0.54 s / 0.18 s | buffed: 7 damage made it the weakest floor gun | Close-range shredder, spray at range |
| Shotgun (vanilla) | 8 × 11 / 0.8 s | 0.8 s (point blank) | fine | Close range |
| Rifle (vanilla) | 50 / 1.5 s, HS ×4 | 1.5 s / 0 | fine | Long range |
| Pistol (vanilla) | 25 / 0.38 s | 1.14 s / 0.38 s | fine | Sidearm |
| Deagle (vanilla) | 37 / 0.6 s, HS ×4 | 1.2 s / 0 | fine | Precise sidearm |
| Glock (vanilla) | 12 / 0.1 s, HS ×1.75 | 0.8 s / 0.4 s | fine | Sidearm spray |
| Double Barrel (`weapon_cr_m9k_dbarrel`) | 8 × 11 per barrel, both barrels in 0.05 s (right click), 2 shells | 0.05 s up close, then a long reload | fine | One close-range ambush |
| Satchel Charge (`weapon_ttt_satchelcharge`) | 500 magnitude / r400 after a visible 20 s fuse; can be shot (20 HP) | Kill radius ~320, but 20 s warning | fine | Clearing a room people can't leave in time |
| Deadtector, Clutterbomb, Lift Grenade, Seekgull, Zap Grenade, vanilla incendiary / smoke / discombobulator | utility grenades | none | fine | Utility |

The floor MAC-10 out-DPSes the shop's Silenced M4A1, but it is loud and inaccurate past close range. That is vanilla TTT's own tradeoff, so it was left alone.

## Gun damage scale: `rmh_gun_damage_scale` (off by default)

Bullet damage to players can be multiplied by this setting. It is **1** (no change) by default. At **0.8** every gun takes about **25 % longer to kill** (1 / 1.25 = 0.8). Because shots come in whole numbers, a gun's real increase can be a bit more or less than that. Examples at 0.8:

* The M16 goes from 5 to 6 body shots (0.76 → 0.95 s).
* The pistol goes from 4 to 5 shots (1.14 → 1.52 s).
* A Deagle headshot (148 → 118) still kills in one shot.

**Not scaled:**

* The **AWP**, which kills with any hit.
* Guns built to kill in one shot: 100+ damage per bullet, such as the Slow-Mo Gun, the S&W 500 and the Sheriff's revolver.
* Everything that isn't a bullet: melee, explosions, fire, and role and shop effects.

The damage, TTK and headshot numbers in the tables on this page are **before** this multiplier. `rmh_gun_damage_scale 1` turns it off. Admins can also change it on the F1 → Admin page (Weapon tuning).

## Gun packs (floor guns)

The server collection adds about 130 guns from 12 gun packs. Their numbers were all over the place:

* **TTT M9K Assault Rifles** sets no fire delay, so every gun in it fired at TTT's default 0.15 s. Its M4A1 did 40 damage per bullet: 3 shots and 0.3 s to kill.
* **TTT M9K Weapons** and the other three M9K packs define the **same classes** (`m9k_m4a1`, `m9k_ak47`...) with **different numbers**. Which one you got depended on the order the addons were mounted. RMH TTT now bundles TTT M9K Weapons (plus the G36, S&W 500 and Minigun from the other three) and the four TTT M9K items come out of the collection, so there is one version of each gun. The guns that were traitor items in the TTT M9K packs stay in the traitor shop (`rmh_m9k_traitor_shop`).
* The worst outliers: the Uzi and MP7 (300 DPS, a kill in 0.3 s), the Glock (200 DPS) and a 50-damage R8 that killed in two shots.

**Method.** Vanilla TTT's guns are Counter-Strike: Source guns rescaled for TTT's slower fights: M16 ← M4A1, MAC-10, H.U.G.E-249 ← M249, shotgun ← M3, rifle ← Scout, Deagle, Five-seveN, Glock. Each pack gun is put in one of those classes, and its vanilla gun is the anchor:

* **Damage** follows the CS:S damage of the nearest CS:S gun, on the same scale as the anchor. Rifles use ×0.7 (M4A1 33 → M16 23, AK-47 36 → 25, Famas 30 → 21). Guns CS:S doesn't have are scaled by calibre (.357 < .44 = Deagle < .454 < .500).
* **Fire delay** then keeps the gun inside its class's band, so a gun that hits harder fires slower:

| Class | Anchor (vanilla) | Band (100 HP, no armour, body shots) |
|---|---|---|
| Pistol | Five-seveN 25 / 0.38 s | 4 shots, about 1.1–1.2 s, headshot ×2.7 |
| Machine pistol | Glock 12 / 0.10 s, HS ×1.75 | 120 DPS |
| Magnum | Deagle 37 / 0.6 s, HS ×4 | 3–4 shots, one-shot headshot |
| SMG | MAC-10 12 / 0.065 s | 135–185 DPS, about 0.55–0.65 s, HS ×2 |
| Assault rifle | M16 23 / 0.19 s | 120–150 DPS, 5 shots in about 0.6–0.75 s, 2 headshots |
| Battle rifle | M16, heavier round | 4 shots in about 0.6 s, more recoil |
| DMR (semi) | between the M16 and the rifle | 3 shots, headshot ×2.5–3 |
| Sniper, semi | rifle | 3 shots, one-shot headshot |
| Sniper, bolt | rifle 50 / 1.5 s, HS ×4 | 2 shots, one-shot headshot |
| Shotgun | shotgun 8 × 11 / 0.8 s | about 100–130 DPS point blank; auto shotguns trade pellet damage for speed |
| LMG | H.U.G.E 10 / 0.06 s | about 160 DPS, 150 rounds, wide cone |

**Shop guns** from the packs that out-damaged every floor gun (HK 416, AS VAL, Honey Badger, MP5SD, the Collection's AK-47 and Silent Fox, the detective P90) are brought down to the RMH Silenced M4A1's level, about 160–185 DPS. Shop items should still be about one kill per credit.

**Left alone:**

* **Classic Weapons Remade** (`weapon_ap_*`, `weapon_sp_*`, `weapon_pp_*`, `weapon_hp_*`, `weapon_rp_*`). It is a remake of Lykrast's TTT weapon pack, which was built and balanced for TTT, so like the vanilla guns it serves as a reference. Its own `ttt_*_dmg` convars still work.
* **H&K XM8** (27 / 0.23 s, 117 DPS) and the **A-3000** already fit their classes.
* The Minigun (traitor shop): 10 damage every 0.06 s, the same as the H.U.G.E-249.

The guns that used to be left alone here (the shop snipers, Ares Shrike and auto shotguns, the Winchester 1887 and 1873, the Contender, the Double Barrel, the KAC PDW, the MP9 and the Remington 7615P) now have numbers in their classes too, because RMH TTT bundles the TTT M9K Weapons versions of them.
* The vanilla guns.

The **TTK** columns assume every bullet hits the body; shotguns assume every pellet hits (point blank). "HS" is the headshot multiplier (TTT's default is ×2.7), followed by the number of headshots needed to kill. `rmh_balance_guns 0` turns this whole section off (map change). Single values can still be changed with `data/rmhttt/balance.json` or TTT Weapon Stats Changer's `<class>_damage` etc.

| Class | Weapon | Pack | Before (per pack) | After | HS | Reference |
|---|---|---|---|---|---|---|
| Pistol | `m9k_m92beretta` | M9K Small Arms, M9K Weapons | M9K Small Arms: 14 / 0.15 s (no delay set: TTT default) (93 DPS, 8 shots, 1.05 s)<br>M9K Weapons: 22 / 0.25 s (88 DPS, 5 shots, 1.00 s) | 25 / 0.36 s (69 DPS, 4 shots, 1.08 s) | ×2.7 (2 to kill) | CS:S Elites (9mm) |
| Pistol | `m9k_luger` | M9K Small Arms, M9K Weapons | M9K Small Arms: 23 / 0.15 s (no delay set: TTT default) (153 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 23 / 0.25 s (92 DPS, 5 shots, 1.00 s) | 25 / 0.36 s (69 DPS, 4 shots, 1.08 s) | ×2.7 (2 to kill) | CS:S Glock semi (9mm) |
| Pistol | `m9k_sig_p229r` | M9K Small Arms, M9K Weapons | M9K Small Arms: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 20 / 0.2 s (100 DPS, 5 shots, 0.80 s) | 26 / 0.38 s (68 DPS, 4 shots, 1.14 s) | ×2.7 (2 to kill) | CS:S P228 40 (.357 SIG) |
| Pistol | `weapon_ttt_pistol` | TTT Weapon Collection | 12 / 0.15 s (80 DPS, 9 shots, 1.20 s) | 27 / 0.4 s (68 DPS, 4 shots, 1.20 s) | ×2.7 (2 to kill) | CS:S USP 34 (.45) |
| Pistol | `m9k_usp` | M9K Small Arms, M9K Weapons | M9K Small Arms: 16 / 0.15 s (no delay set: TTT default) (107 DPS, 7 shots, 0.90 s)<br>M9K Weapons: 20 / 0.2 s (100 DPS, 5 shots, 0.80 s) | 27 / 0.4 s (68 DPS, 4 shots, 1.20 s) | ×2.7 (2 to kill) | CS:S USP 34 (.45) |
| Pistol | `m9k_colt1911` | M9K Small Arms, M9K Weapons | M9K Small Arms: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 20 / 0.25 s (80 DPS, 5 shots, 1.00 s) | 27 / 0.4 s (68 DPS, 4 shots, 1.20 s) | ×2.7 (2 to kill) | CS:S USP 34 (.45) |
| Pistol | `m9k_hk45` | M9K Small Arms, M9K Weapons | M9K Small Arms: 25 / 0.15 s (no delay set: TTT default) (167 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 25 / 0.18 s (139 DPS, 4 shots, 0.54 s) | 27 / 0.4 s (68 DPS, 4 shots, 1.20 s) | ×2.7 (2 to kill) | CS:S USP 34 (.45) |
| Pistol | `weapon_ttt_p228` | TTT Weapon Collection | 15 / 0.25 s (60 DPS, 7 shots, 1.50 s) | 26 / 0.38 s (68 DPS, 4 shots, 1.14 s) | ×2.7 (2 to kill) | CS:S P228 40 (.357 SIG) |
| Machine pistol | `m9k_glock` | M9K Small Arms, M9K Weapons | 20 / 0.1 s (200 DPS, 5 shots, 0.40 s) | 12 / 0.1 s (120 DPS, 9 shots, 0.80 s) | ×1.75 (5 to kill) | vanilla Glock (CS:S Glock 25) |
| Machine pistol | `m9k_tec9` | M9K Small Arms, M9K Weapons | M9K Small Arms: 17 / 0.15 s (no delay set: TTT default) (113 DPS, 6 shots, 0.75 s)<br>M9K Weapons: 17 / 0.13 s (131 DPS, 6 shots, 0.65 s) | 12 / 0.1 s (120 DPS, 9 shots, 0.80 s) | ×1.75 (5 to kill) | vanilla Glock |
| Magnum | `m9k_deagle` | M9K Small Arms, M9K Weapons | M9K Small Arms: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 30 / 0.6 s (50 DPS, 4 shots, 1.80 s) | 37 / 0.6 s (62 DPS, 3 shots, 1.20 s) | ×4 (1 to kill) | vanilla Deagle = CS:S Deagle 54 |
| Magnum | `m9k_coltpython` | M9K Small Arms, M9K Weapons | M9K Small Arms: 29 / 0.4 s (72 DPS, 4 shots, 1.20 s)<br>M9K Weapons: 29 / 0.37 s (78 DPS, 4 shots, 1.11 s) | 31 / 0.5 s (62 DPS, 4 shots, 1.50 s) | ×3.5 (1 to kill) | .357: 0.57 x CS:S Deagle |
| Magnum | `m9k_model627` | M9K Small Arms, M9K Weapons | M9K Small Arms: 20 / 0.6 s (33 DPS, 5 shots, 2.40 s)<br>M9K Weapons: 30 / 0.37 s (81 DPS, 4 shots, 1.11 s) | 31 / 0.5 s (62 DPS, 4 shots, 1.50 s) | ×3.5 (1 to kill) | .357: 0.57 x CS:S Deagle |
| Magnum | `m9k_model3russian` | M9K Small Arms, M9K Weapons | M9K Small Arms: 30 / 0.7 s (43 DPS, 4 shots, 2.10 s)<br>M9K Weapons: 31 / 0.4 s (78 DPS, 4 shots, 1.20 s) | 35 / 0.7 s (50 DPS, 3 shots, 1.40 s) | ×4 (1 to kill) | .44 Russian ~ Deagle |
| Magnum | `m9k_remington1858` | M9K Small Arms, M9K Weapons | 34 / 0.7 s (49 DPS, 3 shots, 1.40 s) | 35 / 0.7 s (50 DPS, 3 shots, 1.40 s) | ×4 (1 to kill) | .44 cap and ball ~ Deagle |
| Magnum | `m9k_m29satan` | M9K Small Arms, M9K Weapons | M9K Small Arms: 32 / 0.6 s (53 DPS, 4 shots, 1.80 s)<br>M9K Weapons: 30 / 0.37 s (81 DPS, 4 shots, 1.11 s) | 37 / 0.65 s (57 DPS, 3 shots, 1.30 s) | ×4 (1 to kill) | .44 Magnum = Deagle |
| Magnum | `m9k_ragingbull` | M9K Small Arms, M9K Weapons | M9K Small Arms: 31 / 0.6 s (52 DPS, 4 shots, 1.80 s)<br>M9K Weapons: 31 / 0.37 s (84 DPS, 4 shots, 1.11 s) | 45 / 0.85 s (53 DPS, 3 shots, 1.70 s) | ×3.5 (1 to kill) | .454 Casull, heavier than Deagle |
| Magnum | `m9k_scoped_taurus` | M9K Small Arms, M9K Weapons | M9K Small Arms: 31 / 0.7 s (44 DPS, 4 shots, 2.10 s)<br>M9K Weapons: 31 / 0.37 s (84 DPS, 4 shots, 1.11 s) | 45 / 0.85 s (53 DPS, 3 shots, 1.70 s) | ×3.5 (1 to kill) | .454 Casull, heavier than Deagle |
| Magnum | `m9k_model500` | M9K Small Arms | 40 / 0.6 s (67 DPS, 3 shots, 1.20 s) | 48 / 0.95 s (51 DPS, 3 shots, 1.90 s) | ×3.5 (1 to kill) | .500 S&W, heavier than Deagle |
| Magnum | `weapon_ttt_csgo_r8revolver` | R8 Revolver | 50 / 0.5 s (100 DPS, 2 shots, 0.50 s) | 40 / 0.5 s (80 DPS, 3 shots, 1.00 s) | ×3.5 (1 to kill) | CS:GO R8 (Deagle class; 0.2 s hammer before each shot) |
| SMG | `weapon_ttt_mp5` | TTT Weapon Collection | 18 / 0.08 s (225 DPS, 6 shots, 0.40 s) | 12 / 0.075 s (160 DPS, 9 shots, 0.60 s) | ×2 (5 to kill) | CS:S MP5 26 / 0.08 |
| SMG | `m9k_mp5` | M9K Small Arms, M9K Weapons | M9K Small Arms: 22 / 0.15 s (no delay set: TTT default) (147 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 12 / 0.075 s (160 DPS, 9 shots, 0.60 s) | ×2 (5 to kill) | CS:S MP5 26 / 0.08 |
| SMG | `weapon_ttt_smg` | TTT Weapon Collection | 15 / 0.07 s (214 DPS, 7 shots, 0.42 s) | 11 / 0.065 s (169 DPS, 10 shots, 0.58 s) | ×2 (5 to kill) | HL2 MP7 ~ CS:S TMP 26 / 0.07 |
| SMG | `m9k_mp7` | M9K Weapons | 24 / 0.08 s (300 DPS, 5 shots, 0.32 s) | 11 / 0.065 s (169 DPS, 10 shots, 0.58 s) | ×2 (5 to kill) | CS:S TMP 26 / 0.07 |
| SMG | `m9k_smgp90` | M9K Small Arms, M9K Weapons | M9K Small Arms: 18 / 0.15 s (no delay set: TTT default) (120 DPS, 6 shots, 0.75 s)<br>M9K Weapons: 18 / 0.08 s (225 DPS, 6 shots, 0.40 s) | 11 / 0.065 s (169 DPS, 10 shots, 0.58 s) | ×2 (5 to kill) | CS:S P90 26 / 0.07 |
| SMG | `m9k_uzi` | M9K Small Arms, M9K Weapons | M9K Small Arms: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 16 / 0.065 s (246 DPS, 7 shots, 0.39 s) | 12 / 0.07 s (171 DPS, 9 shots, 0.56 s) | ×2 (5 to kill) | CS:S MAC-10 29 / 0.075 |
| SMG | `ttt_miniuzi` | Mini Uzi | 14 / 0.1 s (140 DPS, 8 shots, 0.70 s) | 11 / 0.065 s (169 DPS, 10 shots, 0.58 s) | ×2 (5 to kill) | CS:S MAC-10 29 / 0.075 |
| SMG | `m9k_vector` | M9K Small Arms, M9K Weapons | M9K Small Arms: 18 / 0.15 s (no delay set: TTT default) (120 DPS, 6 shots, 0.75 s)<br>M9K Weapons: 18 / 0.1 s (180 DPS, 6 shots, 0.50 s) | 11 / 0.06 s (183 DPS, 10 shots, 0.54 s) | ×2 (5 to kill) | CS:S MAC-10 (.45, fastest) |
| SMG | `m9k_ump45` | M9K Small Arms, M9K Weapons | M9K Small Arms: 25 / 0.15 s (no delay set: TTT default) (167 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 24 / 0.14 s (171 DPS, 5 shots, 0.56 s) | 15 / 0.1 s (150 DPS, 7 shots, 0.60 s) | ×2 (4 to kill) | CS:S UMP45 30 / 0.105 |
| SMG | `m9k_usc` | M9K Small Arms, M9K Weapons | M9K Small Arms: 23 / 0.15 s (no delay set: TTT default) (153 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 15 / 0.11 s (136 DPS, 7 shots, 0.66 s) | ×2 (4 to kill) | CS:S UMP45 30 / 0.105 |
| SMG | `m9k_bizonp19` | M9K Small Arms, M9K Weapons | M9K Small Arms: 19 / 0.15 s (no delay set: TTT default) (127 DPS, 6 shots, 0.75 s)<br>M9K Weapons: 15 / 0.1 s (150 DPS, 7 shots, 0.60 s) | 11 / 0.07 s (157 DPS, 10 shots, 0.63 s) | ×2 (5 to kill) | CS:S MP5 26 / 0.08 |
| SMG | `m9k_sten` | M9K Small Arms, M9K Weapons | M9K Small Arms: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 22 / 0.13 s (169 DPS, 5 shots, 0.52 s) | 13 / 0.08 s (162 DPS, 8 shots, 0.56 s) | ×2 (4 to kill) | CS:S MAC-10 29 / 0.075 |
| SMG | `m9k_mp40` | M9K Weapons | 25 / 0.15 s (167 DPS, 4 shots, 0.45 s) | 14 / 0.09 s (156 DPS, 8 shots, 0.63 s) | ×2 (4 to kill) | CS:S UMP45 (slow 9mm) |
| SMG | `m9k_thompson` | M9K Small Arms, M9K Weapons | M9K Small Arms: 10 / 0.15 s (no delay set: TTT default) (67 DPS, 10 shots, 1.35 s)<br>M9K Weapons: 10 / 0.06 s (167 DPS, 10 shots, 0.54 s) | 15 / 0.085 s (176 DPS, 7 shots, 0.51 s) | ×2 (4 to kill) | CS:S UMP45 30 / 0.105 (.45) |
| SMG | `weapon_ttt_sraeg_tommy` | Tommy Gun | 18 / 0.085 s (212 DPS, 6 shots, 0.43 s) | 15 / 0.085 s (176 DPS, 7 shots, 0.51 s) | ×2 (4 to kill) | CS:S UMP45 30 / 0.105 (.45) |
| SMG | `m9k_magpulpdr` | M9K Small Arms, M9K Weapons | M9K Small Arms: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 24 / 0.13 s (185 DPS, 5 shots, 0.52 s) | 14 / 0.08 s (175 DPS, 8 shots, 0.56 s) | ×2 (4 to kill) | CS:S P90 (5.56 PDW) |
| Assault rifle | `m9k_m4a1` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 40 / 0.15 s (no delay set: TTT default) (267 DPS, 3 shots, 0.30 s)<br>M9K Weapons: 23 / 0.14 s (164 DPS, 5 shots, 0.56 s) | 23 / 0.17 s (135 DPS, 5 shots, 0.68 s) | ×2.7 (2 to kill) | CS:S M4A1 33 -> 23 |
| Assault rifle | `m9k_m16a4_acog` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 24 / 0.15 s (160 DPS, 5 shots, 0.60 s) | 23 / 0.19 s (121 DPS, 5 shots, 0.76 s) | ×2.7 (2 to kill) | CS:S M4A1 33 -> 23 (= vanilla M16) |
| Assault rifle | `weapon_ttt_famas` | TTT Weapon Collection | 17 / 0.08 s (212 DPS, 6 shots, 0.40 s) | 21 / 0.15 s (140 DPS, 5 shots, 0.60 s) | ×2.7 (2 to kill) | CS:S Famas 30 -> 21 |
| Assault rifle | `m9k_famas` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 29 / 0.15 s (no delay set: TTT default) (193 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 21 / 0.1 s (210 DPS, 5 shots, 0.40 s) | 21 / 0.15 s (140 DPS, 5 shots, 0.60 s) | ×2.7 (2 to kill) | CS:S Famas 30 -> 21 |
| Assault rifle | `weapon_ttt_galil` | TTT Weapon Collection | 18 / 0.095 s (189 DPS, 6 shots, 0.47 s) | 21 / 0.16 s (131 DPS, 5 shots, 0.64 s) | ×2.7 (2 to kill) | CS:S Galil 30 -> 21 |
| Assault rifle | `weapon_ttt_aug` | TTT Weapon Collection | 17 / 0.09 s (189 DPS, 6 shots, 0.45 s) | 22 / 0.16 s (138 DPS, 5 shots, 0.64 s) | ×2.7 (2 to kill) | CS:S AUG 32 -> 22 |
| Assault rifle | `m9k_auga3` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 22 / 0.13 s (169 DPS, 5 shots, 0.52 s) | 22 / 0.16 s (138 DPS, 5 shots, 0.64 s) | ×2.7 (2 to kill) | CS:S AUG 32 -> 22 |
| Assault rifle | `weapon_ttt_sg552` | TTT Weapon Collection | 18 / 0.11 s (164 DPS, 6 shots, 0.55 s) | 23 / 0.17 s (135 DPS, 5 shots, 0.68 s) | ×2.7 (2 to kill) | CS:S SG552 33 -> 23 |
| Assault rifle | `m9k_ak47` | M9K Assault Rifles, M9K Small Arms, M9K Weapons | M9K Assault Rifles, M9K Small Arms: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 24 / 0.15 s (160 DPS, 5 shots, 0.60 s) | 25 / 0.19 s (132 DPS, 4 shots, 0.57 s) | ×2.7 (2 to kill) | CS:S AK-47 36 -> 25 |
| Assault rifle | `m9k_amd65` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 23 / 0.14 s (164 DPS, 5 shots, 0.56 s) | 25 / 0.19 s (132 DPS, 4 shots, 0.57 s) | ×2.7 (2 to kill) | CS:S AK-47 36 -> 25 |
| Assault rifle | `m9k_ak74` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 24 / 0.15 s (160 DPS, 5 shots, 0.60 s) | 22 / 0.16 s (138 DPS, 5 shots, 0.64 s) | ×2.7 (2 to kill) | CS:S Galil (5.45) -> 22 |
| Assault rifle | `m9k_an94` | M9K Weapons | 26 / 0.14 s (186 DPS, 4 shots, 0.42 s) | 22 / 0.15 s (147 DPS, 5 shots, 0.60 s) | ×2.7 (2 to kill) | CS:S Galil (5.45) -> 22 |
| Assault rifle | `m9k_acr` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 22 / 0.16 s (138 DPS, 5 shots, 0.64 s) | ×2.7 (2 to kill) | CS:S M4A1 (5.56) -> 22 |
| Assault rifle | `m9k_f2000` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 23 / 0.15 s (no delay set: TTT default) (153 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 21 / 0.1 s (210 DPS, 5 shots, 0.40 s) | 22 / 0.15 s (147 DPS, 5 shots, 0.60 s) | ×2.7 (2 to kill) | CS:S Famas (5.56) -> 22 |
| Assault rifle | `m9k_tar21` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 22 / 0.16 s (138 DPS, 5 shots, 0.64 s) | ×2.7 (2 to kill) | CS:S Famas (5.56) -> 22 |
| Assault rifle | `m9k_l85` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 29 / 0.15 s (no delay set: TTT default) (193 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 22 / 0.13 s (169 DPS, 5 shots, 0.52 s) | 22 / 0.17 s (129 DPS, 5 shots, 0.68 s) | ×2.7 (2 to kill) | CS:S AUG (5.56) -> 22 |
| Assault rifle | `m9k_g36` | M9K Assault Rifles | 28 / 0.15 s (no delay set: TTT default) (187 DPS, 4 shots, 0.45 s) | 22 / 0.16 s (138 DPS, 5 shots, 0.64 s) | ×2.7 (2 to kill) | CS:S SG552 (5.56) -> 22 |
| Assault rifle | `m9k_g36c` | M9K Weapons | 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 21 / 0.15 s (140 DPS, 5 shots, 0.60 s) | ×2.7 (2 to kill) | CS:S SG552 (5.56) -> 21 |
| Assault rifle | `m9k_vikhr` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 29 / 0.15 s (no delay set: TTT default) (193 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 15 / 0.1 s (150 DPS, 7 shots, 0.60 s) | 19 / 0.13 s (146 DPS, 6 shots, 0.65 s) | ×2.7 (2 to kill) | CS:S AK (9x39, short range) |
| Battle rifle | `m9k_scar` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 30 / 0.16 s (188 DPS, 4 shots, 0.48 s) | 28 / 0.21 s (133 DPS, 4 shots, 0.63 s) | ×2.7 (2 to kill) | CS:S AK-47 36 + heavier round |
| Battle rifle | `m9k_g3a3` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 33 / 0.15 s (no delay set: TTT default) (220 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 24 / 0.14 s (171 DPS, 5 shots, 0.56 s) | 28 / 0.21 s (133 DPS, 4 shots, 0.63 s) | ×2.7 (2 to kill) | CS:S AK-47 36 + heavier round |
| Battle rifle | `m9k_fg42` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 26 / 0.16 s (162 DPS, 4 shots, 0.48 s) | 26 / 0.19 s (137 DPS, 4 shots, 0.57 s) | ×2.7 (2 to kill) | CS:S AK-47 36 + heavier round |
| Battle rifle | `m9k_m1918bar` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 25 / 0.15 s (no delay set: TTT default) (167 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 24 / 0.15 s (160 DPS, 5 shots, 0.60 s) | 27 / 0.2 s (135 DPS, 4 shots, 0.60 s) | ×2.7 (2 to kill) | .30-06 BAR, CS:S AK-47 + heavier round |
| Battle rifle | `weapon_ttt_sraeg_bar` | BAR 1918 | 19 / 0.12 s (158 DPS, 6 shots, 0.60 s) | 27 / 0.2 s (135 DPS, 4 shots, 0.60 s) | ×2.7 (2 to kill) | .30-06 BAR, CS:S AK-47 + heavier round |
| DMR | `m9k_m14sp` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 32 / 0.15 s (no delay set: TTT default) (213 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 30 / 0.19 s (158 DPS, 4 shots, 0.57 s) | 34 / 0.35 s (97 DPS, 3 shots, 0.70 s) | ×2.5 (2 to kill) | CS:S SG550 70 / 0.25, halved |
| DMR | `m9k_fal` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 30 / 0.5 s (60 DPS, 4 shots, 1.50 s) | 34 / 0.35 s (97 DPS, 3 shots, 0.70 s) | ×2.5 (2 to kill) | CS:S SG550 70 / 0.25, halved |
| DMR | `m9k_sl8` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 20 / 0.15 s (no delay set: TTT default) (133 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 22 / 0.13 s (169 DPS, 5 shots, 0.52 s) | 30 / 0.3 s (100 DPS, 4 shots, 0.90 s) | ×2.5 (2 to kill) | CS:S SG550 (5.56) |
| DMR | `m9k_svt40` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 35 / 0.15 s (no delay set: TTT default) (233 DPS, 3 shots, 0.30 s)<br>M9K Weapons: 35 / 0.7 s (50 DPS, 3 shots, 1.40 s) | 36 / 0.4 s (90 DPS, 3 shots, 0.80 s) | ×3 (1 to kill) | CS:S SG550 (7.62x54R) |
| DMR | `weapon_ttt_sg550` | TTT Weapon Collection | 42 / 0.6 s (70 DPS, 3 shots, 1.20 s) | 40 / 0.55 s (73 DPS, 3 shots, 1.10 s) | ×3 (1 to kill) | CS:S SG550 70 / 0.25 |
| DMR | `weapon_ttt_g3sg1` | TTT Weapon Collection | 36 / 0.3 s (120 DPS, 3 shots, 0.60 s) | 40 / 0.55 s (73 DPS, 3 shots, 1.10 s) | ×3 (1 to kill) | CS:S G3SG1 80 / 0.25 |
| Sniper (semi) | `m9k_dragunov` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 50 / 0.8 s (62 DPS, 2 shots, 0.80 s)<br>M9K Weapons: 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | 45 / 0.8 s (56 DPS, 3 shots, 1.60 s) | ×3 (1 to kill) | CS:S G3SG1 80 -> 45, slower |
| Sniper (semi) | `m9k_psg1` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 50 / 0.15 s (no delay set: TTT default) (333 DPS, 2 shots, 0.15 s)<br>M9K Weapons: 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | 45 / 0.8 s (56 DPS, 3 shots, 1.60 s) | ×3 (1 to kill) | CS:S G3SG1 80 -> 45, slower |
| Sniper (semi) | `m9k_svu` | M9K Weapons | 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | 45 / 0.8 s (56 DPS, 3 shots, 1.60 s) | ×3 (1 to kill) | CS:S G3SG1 80 -> 45, slower |
| Sniper (bolt) | `m9k_m24` | M9K Heavy Weapons, M9K Weapons | 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | ×4 (1 to kill) | vanilla Rifle = CS:S Scout 75 -> 50 |
| Sniper (bolt) | `m9k_m98b` | M9K Weapons | 50 / 1.4 s (36 DPS, 2 shots, 1.40 s) | 55 / 1.6 s (34 DPS, 2 shots, 1.60 s) | ×4 (1 to kill) | .338: CS:S Scout -> 55 |
| Sniper (bolt) | `m9k_contender` | M9K Weapons | 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | ×4 (1 to kill) | single shot in the pistol slot: vanilla Rifle 50 |
| Sniper (semi) | `m9k_remington7615p` | M9K Weapons | 8 x 11 / 1.4 s (63 DPS, 2 shots, 1.40 s) | 45 / 1.1 s (41 DPS, 3 shots, 2.20 s) | ×3 (1 to kill) | pump-action .308 rifle (was 8 buckshot pellets), .357 ammo |
| Shotgun (pump) | `m9k_m3` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 8 x 11 / 0.9 s (98 DPS, 2 shots, 0.90 s)<br>M9K Weapons: 8 x 11 / 0.7 s (126 DPS, 2 shots, 0.70 s) | 8 x 11 / 0.85 s (104 DPS, 2 shots, 0.85 s) | ×2.7 (1 to kill) | CS:S M3 = vanilla shotgun |
| Shotgun (pump) | `m9k_remington870` | M9K Heavy Weapons, M9K Weapons | 8 x 11 / 0.9 s (98 DPS, 2 shots, 0.90 s) | 8 x 11 / 0.85 s (104 DPS, 2 shots, 0.85 s) | ×2.7 (1 to kill) | CS:S M3 = vanilla shotgun |
| Shotgun (pump) | `m9k_mossberg590` | M9K Heavy Weapons, M9K Weapons | 8 x 11 / 1.3 s (68 DPS, 2 shots, 1.30 s) | 8 x 11 / 0.85 s (104 DPS, 2 shots, 0.85 s) | ×2.7 (1 to kill) | CS:S M3 = vanilla shotgun |
| Shotgun (pump) | `weapon_ttt_pump` | TTT Weapon Collection | 8 x 14 / 1.2 s (93 DPS, 1 shots, 0.00 s) | 8 x 11 / 0.85 s (104 DPS, 2 shots, 0.85 s) | ×2.7 (1 to kill) | CS:S M3 = vanilla shotgun |
| Shotgun (pump) | `m9k_ithacam37` | M9K Weapons | 8 x 11 / 1.1 s (80 DPS, 2 shots, 1.10 s) | 8 x 11 / 0.8 s (110 DPS, 2 shots, 0.80 s) | ×2.7 (1 to kill) | CS:S M3 (slam-fire: a bit faster) |
| Shotgun (pump) | `m9k_1897winchester` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 5 x 9 / 0.8 s (56 DPS, 3 shots, 1.60 s)<br>M9K Weapons: 9 x 9 / 0.8 s (101 DPS, 2 shots, 0.80 s) | 8 x 11 / 0.8 s (110 DPS, 2 shots, 0.80 s) | ×2.7 (1 to kill) | CS:S M3 (slam-fire: a bit faster) |
| Shotgun (pump) | `m9k_1887winchester` | M9K Weapons | 9 x 9 / 0.8 s (101 DPS, 2 shots, 0.80 s) | 8 x 11 / 0.8 s (110 DPS, 2 shots, 0.80 s) | ×2.7 (1 to kill) | CS:S M3 (lever: like the 1897) |
| Shotgun (pump) | `m9k_dbarrel` | M9K Weapons | 8 x 11 / 0.8 s (110 DPS, 2 shots, 0.80 s) | 8 x 11 / 0.35 s (251 DPS, 2 shots, 0.35 s) | ×2.7 (1 to kill) | CS:S M3 pellets, two barrels then a reload |
| Shotgun (auto) | `m9k_spas12` | M9K Heavy Weapons, M9K Weapons | 8 x 11 / 0.5 s (176 DPS, 2 shots, 0.50 s) | 8 x 8 / 0.5 s (128 DPS, 2 shots, 0.50 s) | ×2.7 (1 to kill) | CS:S XM1014 6 x 22 / 0.25 |
| Shotgun (auto) | `m9k_browningauto5` | M9K Heavy Weapons, M9K Weapons | 8 x 11 / 0.5 s (176 DPS, 2 shots, 0.50 s) | 8 x 8 / 0.5 s (128 DPS, 2 shots, 0.50 s) | ×2.7 (1 to kill) | CS:S XM1014 6 x 22 / 0.25 |
| Shotgun (auto) | `m9k_striker12` | M9K Heavy Weapons, M9K Weapons | M9K Heavy Weapons: 8 x 11 / 0.5 s (176 DPS, 2 shots, 0.50 s)<br>M9K Weapons: 8 x 12 / 0.5 s (192 DPS, 2 shots, 0.50 s) | 8 x 7 / 0.45 s (124 DPS, 2 shots, 0.45 s) | ×2.7 (1 to kill) | CS:S XM1014 6 x 22 / 0.25 |
| LMG | `m9k_m249lmg` | M9K Heavy Weapons, M9K Weapons | 10 / 0.06 s (167 DPS, 10 shots, 0.54 s) | 10 / 0.06 s (167 DPS, 10 shots, 0.54 s) | ×2.2 (5 to kill) | CS:S M249 = H.U.G.E |
| LMG | `m9k_m60` | M9K Weapons | 10 / 0.06 s (167 DPS, 10 shots, 0.54 s) | 11 / 0.07 s (157 DPS, 10 shots, 0.63 s) | ×2.2 (5 to kill) | CS:S M249 (7.62: slower, harder) |
| LMG | `m9k_pkm` | M9K Weapons | 13 / 0.1 s (130 DPS, 8 shots, 0.70 s) | 11 / 0.07 s (157 DPS, 10 shots, 0.63 s) | ×2.2 (5 to kill) | CS:S M249 (7.62: slower, harder) |
| Shop (traitor) | `m9k_m416` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 24 / 0.13 s (185 DPS, 5 shots, 0.52 s) | 20 / 0.12 s (167 DPS, 5 shots, 0.48 s) | ×2.7 (2 to kill) | CS:S M4A1, shop: +10% over floor |
| Shop (traitor) | `m9k_val` | M9K Assault Rifles, M9K Weapons | M9K Assault Rifles: 27 / 0.15 s (no delay set: TTT default) (180 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 20 / 0.12 s (167 DPS, 5 shots, 0.48 s) | ×2.7 (2 to kill) | CS:S M4A1, silenced 9x39 |
| Shop (traitor) | `m9k_honeybadger` | M9K Small Arms, M9K Weapons | M9K Small Arms: 24 / 0.15 s (no delay set: TTT default) (160 DPS, 5 shots, 0.60 s)<br>M9K Weapons: 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 20 / 0.12 s (167 DPS, 5 shots, 0.48 s) | ×2.7 (2 to kill) | CS:S M4A1, silenced .300 |
| Shop (traitor) | `m9k_mp5sd` | M9K Small Arms, M9K Weapons | M9K Small Arms: 30 / 0.15 s (no delay set: TTT default) (200 DPS, 4 shots, 0.45 s)<br>M9K Weapons: 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 15 / 0.085 s (176 DPS, 7 shots, 0.51 s) | ×2 (4 to kill) | CS:S MP5, silenced |
| Shop (traitor) | `m9k_kac_pdw` | M9K Weapons | 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 16 / 0.09 s (178 DPS, 7 shots, 0.54 s) | ×2 (4 to kill) | CS:S MP5 class, silenced, shop: +10% |
| Shop (traitor) | `m9k_mp9` | M9K Weapons | 23 / 0.13 s (177 DPS, 5 shots, 0.52 s) | 13 / 0.075 s (173 DPS, 8 shots, 0.53 s) | ×2 (4 to kill) | CS:S TMP, silenced |
| Shop (traitor) | `m9k_winchester73` | M9K Weapons | 55 / 0.8 s (69 DPS, 2 shots, 0.80 s) | 35 / 0.55 s (64 DPS, 3 shots, 1.10 s) | own (distance falloff) | .44-40 lever action, silenced; close-range headshot bonus like the shotgun |
| Shop (traitor) | `m9k_aw50` | M9K Weapons | 50 / 2 s (25 DPS, 2 shots, 2.00 s) | 70 / 2 s (35 DPS, 2 shots, 2.00 s) | ×4 (1 to kill) | .50 BMG: 2 shots like every bolt rifle, hits harder |
| Shop (traitor) | `m9k_barret_m82` | M9K Weapons | 50 / 1.8 s (28 DPS, 2 shots, 1.80 s) | 70 / 1.8 s (39 DPS, 2 shots, 1.80 s) | ×4 (1 to kill) | .50 BMG semi-auto |
| Shop (traitor) | `m9k_intervention` | M9K Weapons | 50 / 1.5 s (33 DPS, 2 shots, 1.50 s) | 60 / 1.5 s (40 DPS, 2 shots, 1.50 s) | ×4 (1 to kill) | .408 CheyTac |
| Shop (traitor) | `m9k_ares_shrike` | M9K Weapons | 15 / 0.12 s (125 DPS, 7 shots, 0.72 s) | 11 / 0.07 s (157 DPS, 10 shots, 0.63 s) | ×2.2 (5 to kill) | LMG class (like the M60) |
| Shop (traitor) | `m9k_jackhammer` | M9K Weapons | 8 x 11 / 0.65 s (135 DPS, 2 shots, 0.65 s) | 8 x 9 / 0.4 s (180 DPS, 2 shots, 0.40 s) | ×2.7 (1 to kill) | auto shotgun: CS:S XM1014 class |
| Shop (traitor) | `m9k_usas` | M9K Weapons | 8 x 11 / 0.7 s (126 DPS, 2 shots, 0.70 s) | 8 x 9 / 0.4 s (180 DPS, 2 shots, 0.40 s) | ×2.7 (1 to kill) | auto shotgun: CS:S XM1014 class |
| Shop (traitor) | `weapon_ttt_ak47` | TTT Weapon Collection | 24 / 0.1 s (240 DPS, 5 shots, 0.40 s) | 22 / 0.13 s (169 DPS, 5 shots, 0.52 s) | ×2.7 (2 to kill) | CS:S AK-47 36 -> 25 |
| Shop (traitor) | `weapon_ttt_tmp_s` | TTT Weapon Collection | 16 / 0.07 s (229 DPS, 7 shots, 0.42 s) | 13 / 0.075 s (173 DPS, 8 shots, 0.53 s) | ×2 (4 to kill) | CS:S TMP 26 / 0.07, silenced |
| Shop (detective) | `weapon_ttt_p90` | TTT Weapon Collection | 14 / 0.065 s (215 DPS, 8 shots, 0.46 s) | 12 / 0.065 s (185 DPS, 9 shots, 0.52 s) | ×2 (5 to kill) | CS:S P90 26 / 0.07 |

## Role weapons (left alone)

These define how a role plays. Balancing them is role balance, not shop balance, and each RMH role already has its own `rmh_<role>_*` settings in the `!rmh` menu.

| Role | Weapons | Numbers |
|---|---|---|
| Serial Killer | `weapon_sk_knife`, `weapon_sk_crowbar` | Knife 65 / 0.8 s (instant below 75 HP), crowbar 46 / 0.5 s, throwable |
| Survivalist (shop) | `weapon_sur_*` | Copies of the vanilla deagle, rifle, shotgun, MAC-10, silenced pistol, flare gun, molotov, poltergeist and teleporter, with vanilla numbers |
| Infected | `weapon_inf_claw`, `weapon_inf_primeclaw` | 65 / 1.4 s |
| Jester | `weapon_jes_magnetostick` | No damage |
| Sheriff | `weapon_rmh_i_revolver` | 1 lethal bullet (role setting), rules in the role file |
| Medic, Tracker, Veteran, Arsonist, Hypnotist, Impostor | `weapon_rmh_i_medigun`, `_tracker`, `_alert`, `weapon_rmh_n_fuelcan`, `weapon_rmh_t_brainbrush`, `_impknife`, `_imptablet` | Role settings |

Randomat event weapons (`weapon_ttt_randomat*` knives, club, magnum, murder hands, detonator, defibrillators, Preanimator claws) only exist while an event runs, and the event decides their power. They were left alone.

## How to tune

* **Turn the whole table off:** `rmh_balance 0` (takes effect on the next map change). `rmh_balance_guns 0` turns off only the gun pack section. The `rmh_*` convars below keep working; set them back to the "original" values to undo those changes.
* **Override any SWEP field** without editing Lua: create `garrysmod/data/rmhttt/balance.json`. It is merged over the built-in table and sent to clients:

  ```json
  {
    "weapon_blue_firework": { "credits": 1 },
    "weapon_ttt_awp": { "credits": 2 },
    "ttt_weapon_rpg": { "Primary": { "ClipMax": 3 } },
    "weapon_ttt_confgrenade_s": { "LimitedStock": false },
    "genji_melee": { "Primary": { "Damage": 8, "Delay": 0.7 } }
  }
  ```

  Allowed fields: `credits`, `LimitedStock`, `AllowDrop`, `CanBuy`, `Kind`, `Slot`, `AutoSpawnable`, `HeadshotMultiplier`, `DeploySpeed`, `IsSilent`, `NoSights`, `AmmoEnt`, `Primary.{Damage, Delay, Cone, Recoil, NumShots, ClipSize, ClipMax, DefaultClip, Automatic, Ammo}`, `Secondary.{Damage, Delay, ClipSize, DefaultClip}`, `EquipMenuData.{type, desc}`. `Kind`/`Slot` take numbers: 6 = slot 7 (WEAPON_EQUIP1), 7 = slot 8 (WEAPON_EQUIP2).
* **See what is in effect:** `rmh_balance_dump` in the server console.
* **Per-weapon convars** (server, archived; changeable from `!rmh` by admins):

| Convar | Default | Original | Weapon |
|---|---|---|---|
| `rmh_rpg_spare_rockets` | 1 (the only rocket, in reserve; the tube starts empty) | 3 rockets total, 1 loaded | RPG |
| `rmh_stungun_paralyze` | 6 | 10 | Taser |
| `rmh_stungun_mute` | 8 | 12 | Taser (never shorter than the paralysis) |
| `rmh_superdiscomb_force` | 650 | 3000 | Super Discombobulator |
| `rmh_gravnade_time` | 6 | 10 | Grav Nade |
| `rmh_melon_damage` / `rmh_melon_radius` | 150 / 250 | 120 / 150 | Melon Launcher |
| `rmh_cannibal_heal` | 50 | 30 | Cannibalism |
| `rmh_minifier_health` | 0.75 | 0.5 | Minifier |
| `rmh_mimic_min` / `rmh_mimic_max` | 12 / 30 | 1 / 60 | Mimic Spawner |
| `ttt_prop_disguiser_time` / `ttt_prop_disguiser_cooldown` | 20 / 20 | 10 / 30 | Prop Disguiser (the addon's own convars, new defaults) |
| `rmh_spartankick_uses` | 3 | unlimited | Spartan Kick |
| `rmh_heimlich_time` | 10 | 20 | Heimlich Maneuver length (s) before the victim explodes |
| `rmh_heimlich_blast_damage` / `rmh_heimlich_blast_radius` | 50 / 200 | new (no blast) | Heimlich explosion damage to others at its centre / radius |
| `rmh_jihad_fuse` | 2 | ~2 (fixed) | Jihad Bomb countdown (s) |
| `rmh_jihad_damage` / `rmh_jihad_radius` | 250 / 400 | 200 blast out to 632, plus 125 through walls out to 550 | Jihad Bomb blast at the centre / radius (walls block it) |
| `rmh_jihad_char` | 1 | always | The Jihad bomber's body is charred and burns (it is no longer removed) |
| `rmh_jihad_shout` | 1 | 1 | The original's arming sound during the countdown (0 = beeps only) |
| `rmh_jihad_sound` | (empty) | its own sound | Sound file played instead when the Jihad Bomb is armed |
| `rmh_grapple_range` / `rmh_grapple_speed` / `rmh_grapple_cooldown` | 1500 / 800 / 0.5 | new | Grappling Hook reach, reel speed and time between shots |
| `rmh_katana_speed` | 1.3 | 1.75 | Genji's Katana |
| `rmh_katana_dash_cooldown` | 6 | new | Genji's Katana right-click dash recharge (s) |
| `rmh_katana_dash_distance` | 380 | new | Dash distance (0 = no dash) |
| `rmh_katana_dash_damage` | 25 | new | Dash damage to each player passed through |

  Other addons' own convars still work too: `ttt_golden_deagle_bullets`, `ttt_slam_bought`, `beecount`, `ttt_minty_blink_*`, `ttt_satm_*`, `ttt_painkillers_*`. So do TTT Weapon Stats Changer's `<class>_damage`, `<class>_firedelay`, `<class>_spread`, `<class>_recoil`, `<class>_ammosize`, `<class>_startingammo` and `<class>_enabled`; a changed value (set in `server.cfg`) wins over the balance table. Stats Changer applies its values once per map, when the first round starts.
