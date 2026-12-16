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
| AWP (`weapon_ttt_awp`) | 7 | 1, one per round | 125 dmg, 2 shots, 2 s, HS ×6 | One body shot (two through armor) | fine | Long-range pick that can kill twice | Loud, 2 shots, slow; same as TTT2 |
| Silenced M4A1 (`weapon_ttt_silm4a1`) | 7 | 1, one per round | 18 dmg / 0.114 s, 30+60 | 0.57 s body, 0.23 s HS (158 DPS) | fine | Winning a gunfight without making noise | The traitor's "real gun"; floor MAC-10 out-DPSes it but is loud and inaccurate |
| Peacekeeper (`weapon_ttt_peacekeeper`) | 7 | 2, one per round | +66 dmg/s on everyone in view (max 6), 7 s | 1.5 s of lock-on per target | fine | Wiping a room you can see into | Global "It's High Noon" warning and you're frozen; already 2 credits |
| Slow-Mo Gun (`weapon_ttt_slowmogun`) | 7 | **2 → 1**, one per round | 1 shot, 1000 dmg, then 10 s slow motion for everyone | One shot, kills through armor | weak at 2 | A guaranteed single kill plus 10 s of chaos to escape in | At 2 credits it was strictly worse than the 1-credit AWP (two shots). One kill is worth 1 credit |
| Kamehameha (`ttt_kamehameha_swep`) | 7 | 2, one per round | 3.4 s announced charge, then 50 × (30 dmg + 170/r200 blast) over 0.5 s | Anyone near the beam dies | fine | Room wipe | Long global warning and you're frozen |
| Weeping Angel (`ttt_weeping_angel`) | 7 | 2, one per round | 2 angels, 500-dmg stab when the target looks away | Slow, but certain | fine | Two delayed kills | Victims can stall by watching it |
| Blue Firework (`weapon_blue_firework`) | 7 | **1 → 2**, one per round | 2 hitscan shots; each launches the victim and explodes (magnitude 220) | Each hit is a certain kill, plus splash | **OP** | Two quick, flashy kills | Two guaranteed hitscan kills for 1 credit beat every other 1-credit item |
| M2 Flamethrower (`weapon_ttt_m2`) | **3 → 7** | 2, one per round | 150 fuel, ~150 dmg/s area + ignite, 520 range | Under 1 s up close | fine | Clearing a corridor or room at short range | Slot moved from heavy (rifle slot) to equipment: as a heavy weapon it couldn't be bought while you carried a rifle, shotgun or SMG |
| RPG (`ttt_weapon_rpg`) | 7 | 1, one per round | rockets **3 → 2** (1 loaded + `rmh_rpg_spare_rockets` 1); 175 dmg / r200 at point blank, +125 dmg / +225 radius per second of flight | Kill radius ~86 units at point blank, ~140 at 0.3 s flight | **OP** | Hitting a group at range | Three group kills for 1 credit. Two is still the best value per blast |
| Genji's Katana (`genji_melee`) | 7 | 1, one per round | 7 × (6–10) = 42–70 per 0.6 s slash, 1.3× speed (`rmh_katana_speed`) | 0.6 s (76 %) or 1.2 s | fine | Fast melee hunting | Earlier pass. The value now actually applies (see the fix above) |
| Taser (`stungun`) | 7 | 1, one per round | 3 charges, 400 range; paralysis **10 → 6 s** (`rmh_stungun_paralyze`), mute **12 → 8 s** (`rmh_stungun_mute`) | Not a kill itself | **OP** | Silencing and disabling witnesses | Three 10 s ragdolls were three free kills. 6 s still gives you a kill, not a free one. Modern TTT2 tasers stun for a few seconds |
| Banana Bomb (`weapon_banana`) | 8 | 2, one per round | 15 sub-bombs × 90 dmg, r230 | Room wipe | fine | Clearing a room after a fuse | Earlier pass |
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
| The T-Suitcase (`weapon_ttt_traitor_case`) | 7 | 1, one per round | A random traitor-shop weapon | fine (gamble) | Giving a detective a traitor toy | none |
| Randomat-4000 (`weapon_ttt_randomat`) | 8 | 1, one per round (`ttt_randomat_rebuyable`) | Triggers a random event | fine | Shaking up a round the innocents are losing | none |
| Homerun Bat, Flashbang, Fortnite Building, Blue Bull | | | see traitor table | fine | | none |
| Vanilla: UMP prototype (9 dmg / 0.1 s, push), health station, defuser, binoculars, visualizer, radar, body armor, teleporter | | 1 | vanilla | fine | (vanilla) | none |

## Floor weapons (anyone can pick these up)

| Weapon | Numbers | TTK body / HS | Verdict | Use |
|---|---|---|---|---|
| M16 (vanilla) | 23 / 0.19 s, HS ×2.7 | 0.76 s / 0.19 s | fine | All-round rifle |
| MAC-10 (vanilla) | 12 / 0.065 s, cone 0.03 | 0.52 s / 0.20 s | fine | Close-range spray |
| H.U.G.E-249 (vanilla) | 7 / 0.06 s, 150 rounds | 0.84 s / 0.36 s | fine | Suppression |
| Shotgun (vanilla) | 8 × 11 / 0.8 s | 0.8 s (point blank) | fine | Close range |
| Rifle (vanilla) | 50 / 1.5 s, HS ×4 | 1.5 s / 0 | fine | Long range |
| Pistol (vanilla) | 25 / 0.38 s | 1.14 s / 0.38 s | fine | Sidearm |
| Deagle (vanilla) | 37 / 0.6 s, HS ×4 | 1.2 s / 0 | fine | Precise sidearm |
| Glock (vanilla) | 12 / 0.1 s, HS ×1.75 | 0.8 s / 0.4 s | fine | Sidearm spray |
| Double Barrel (`weapon_cr_m9k_dbarrel`) | 8 × 11 per barrel, both barrels in 0.05 s (right click), 2 shells | 0.05 s up close, then a long reload | fine | One close-range ambush |
| Satchel Charge (`weapon_ttt_satchelcharge`) | 500 magnitude / r400 after a visible 20 s fuse; can be shot (20 HP) | Kill radius ~320, but 20 s warning | fine | Clearing a room people can't leave in time |
| Deadtector, Clutterbomb, Lift Grenade, Seekgull, Zap Grenade, vanilla incendiary / smoke / discombobulator | utility grenades | none | fine | Utility |

The floor MAC-10 out-DPSes the shop's Silenced M4A1, but it is loud and inaccurate past close range. That is vanilla TTT's own tradeoff, so it was left alone.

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

* **Turn the whole table off:** `rmh_balance 0` (takes effect on the next map change). The `rmh_*` convars below keep working; set them back to the "original" values to undo those changes.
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
| `rmh_rpg_spare_rockets` | 1 | 2 (3 rockets total) | RPG |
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
| `rmh_katana_speed` | 1.3 | 1.75 | Genji's Katana |

  Other addons' own convars still work too: `ttt_golden_deagle_bullets`, `ttt_slam_bought`, `beecount`, `ttt_minty_blink_*`, `ttt_satm_*`, `ttt_painkillers_*`. So do TTT Weapon Stats Changer's `<class>_damage`, `<class>_firedelay`, `<class>_spread`, `<class>_recoil`, `<class>_ammosize`, `<class>_startingammo` and `<class>_enabled`; a changed value (set in `server.cfg`) wins over the balance table. Stats Changer applies its values once per map, when the first round starts.
