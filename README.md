# RMH TTT

[![Build and release](https://github.com/stickms/rmh-ttt/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/stickms/rmh-ttt/actions/workflows/build.yml)
[![Publish to Workshop](https://github.com/stickms/rmh-ttt/actions/workflows/workshop.yml/badge.svg?branch=main)](https://github.com/stickms/rmh-ttt/actions/workflows/workshop.yml)

One Workshop addon that replaces almost everything in the "TTT Mods" collection: Town of Terror roles, about 55 shop weapons and items, Randomat, MapVote, Death Panel, HUD and quality-of-life addons. Every bug we found is fixed, there are 14 new roles, the whole interface has a new look you can customise, and balance is closer to modern TTT servers.

Maps and gun packs are **not** included, so you can keep adding your own to each server. The one exception is **TTT M9K Weapons**, which is bundled with player-model arms (see below).

---

## Files

| File | What it is |
|---|---|
| `rmh_ttt.gma` | **The addon to upload to the Workshop** (as Unlisted, see below). It holds the Lua, models, materials and sounds of every merged addon plus RMH TTT's own work. |
| `rmh_ttt_gma.zip` | `rmh_ttt.gma` compressed for download. Unzip it to get the `.gma`. |
| `rmh_ttt_icon.jpg` | Workshop icon for RMH TTT (512 × 512). |
| `rmh_ttt_workshop_description.txt` | Workshop description with features and full credits, ready to paste. |
| `rmh_ttt.zip` | The same addon as a folder, for a server that installs it by hand instead of through the Workshop. |
| `rmh_sprint.gma` | RMH Sprint on its own. Not needed with RMH TTT, which already includes it. |

---

## Upload to the Workshop (one item)

RMH TTT is a single Workshop item. Players download only that item when they join, instead of dozens of separate ones.

**Easiest: from GitHub.**
1. Add the `STEAM_USERNAME` and `STEAM_PASSWORD` secrets (see "Secrets" below).
2. Run **Actions** → **Create Workshop item** → **Run workflow**. Leave visibility on **unlisted**.
3. It uploads the build as a new Unlisted item, with the icon and the description that credits every original addon. The run's summary shows the new **WORKSHOP_ID**.
4. Add that id as the `WORKSHOP_ID` repository variable (see "Variables" below). From then on, every push to `main` updates the item.

The workflow refuses to run while `WORKSHOP_ID` is set, so it can't create a duplicate by accident. To create another item anyway, tick "Create another item".

**By hand instead,** with `gmpublish` from your Garry's Mod `bin` folder:
1. Run:
   ```bash
   gmpublish create -addon rmh_ttt.gma -icon rmh_ttt_icon.jpg
   ```
   It prints the new item's id.
2. **Set the visibility to Unlisted**, not *Friends only*. On the item's page: Owner Controls → Set Visibility.
3. Paste `workshop/description.txt` as the description.

**Why Unlisted, not Friends only:**
- Dedicated servers download Workshop items anonymously, so they can't download a friends-only item.
- Players who aren't your Steam friends couldn't download it either, so they would see missing textures.
- Unlisted items don't show up in Workshop search; only people with the link, or your server, can get them.

**Other notes:**
- `gmpublish` also gives the item Garry's Mod's addon type and tags (ServerContent, fun, roleplay). steamcmd, which the workflows use, may not set them. That only affects browsing and search on the Workshop, not downloads. You can set tags on the item's page.
- The `.gma` is about 490 MB. If Steam refuses it as too large, tell me and I'll trim unused content.

---

## Automatic builds, releases and Workshop updates (GitHub Actions)

Two workflows run on every push to `main`. Pushes that only change `.md` files are skipped. Both can also be run by hand from the **Actions** tab (**Run workflow**). The commit message becomes the release notes. The Workshop change note is written by `tools/changenote.py`: "Version <date> (<commit>)" and the title of every pull request merged since the last successful publish, linked. Steam shows it on the item's **Change Notes** tab. A manual run's change note text goes above that list.

| Workflow | What it does | Setup |
|---|---|---|
| **Build and release** (`build.yml`) | Builds `rmh_ttt.zip` (the server folder) and `rmh_ttt.gma` and attaches both to a new release under **Releases**. Keeps the newest 15. | None. It always runs. |
| **Publish to Workshop** (`workshop.yml`) | Builds `rmh_ttt.gma` and updates the Workshop item. | The variable and secrets below. Without them it finishes with a "not configured" warning and uploads nothing. |
| **Create Workshop item** (`workshop-create.yml`) | Manual only. Uploads the build as a new item and shows its id. Run it once. | The Steam secrets below. |
| **Set up Steam authenticator** (`steam-authenticator.yml`) | Manual only. Adds a Steam Guard mobile authenticator to the account and exports it as an encrypted backup, so you can set `STEAM_SHARED_SECRET`. | `STEAM_USERNAME` and `STEAM_PASSWORD`. See below. |
| **Steam Guard code** (`steam-guard-code.yml`) | Manual only. Shows the account's current Steam Guard sign-in code, for signing in yourself. | `STEAM_SHARED_SECRET`, or the encrypted backup committed to the repository. See below. |

**Status:**
- The two badges at the top of this README show whether the latest run of each workflow passed or failed.
- Every commit gets a ✓ or ✗ per workflow on GitHub.
- Each run's summary page says what happened: "✅ Release created", "✅ Published to the Workshop", "⚠️ Not configured", or "❌ ... failed" with the step to look at.
- While the Workshop publish isn't set up, its badge stays green, because "not configured" isn't a failure. The run summary shows the warning.

The newest server zip is always at **Releases** → latest → `rmh_ttt.zip`.

Create the Workshop item first (see "Upload to the Workshop" above), then add:

### Variables

Repository **Settings** → **Secrets and variables** → **Actions** → **Variables** tab → **New repository variable**:

| Name | Value |
|---|---|
| `WORKSHOP_ID` | The Workshop item's id: the number after `?id=` in its URL. |
| `WORKSHOP_SYNC_DESCRIPTION` | Optional. `true` replaces the Workshop description with `workshop/description.txt` on every update. Leave it unset to edit the description on Steam. |

### Secrets

Same page, **Secrets** tab → **New repository secret**:

| Name | Value |
|---|---|
| `STEAM_USERNAME` | Steam login name of the account that owns the Workshop item (the login name, not the display name). |
| `STEAM_PASSWORD` | That account's password. |
| `STEAM_SHARED_SECRET` | Recommended if the account has Steam Guard: the mobile authenticator's `shared_secret`. GitHub then makes the Steam Guard code itself on every run, and it never expires. Get it with **Set up Steam authenticator** (below), or from Steam Desktop Authenticator's `.maFile`. Accepts the base64 `shared_secret`, its base32 form, or an `otpauth://` URI. |
| `STEAM_CONFIG_VDF` | Alternative to `STEAM_SHARED_SECRET`: a saved steamcmd login (see below). It expires now and then. With Steam Guard off, `STEAM_USERNAME` and `STEAM_PASSWORD` are all you need. |
| `STEAM_BACKUP_PASSWORD` | Optional. Password for the backup that **Set up Steam authenticator** makes. Without it, the backup's password is `STEAM_PASSWORD`. |

### Steam Guard: let GitHub set up the authenticator

For an account **without** a mobile authenticator (Steam Guard by email, or off). The workflow does what the Steam app does when you turn on Steam Guard Mobile Authenticator, so you never need the app or steamguard-cli.

1. Set `STEAM_USERNAME` and `STEAM_PASSWORD`.
2. **Actions** → **Set up Steam authenticator** → **Run workflow**.
3. The run opens an issue named "Steam authenticator setup: waiting for codes" and @-mentions you there each time Steam sends a code:
   - a **sign-in code** by email, if the account has email Steam Guard;
   - an **activation code** by email (or by text, if the account has a phone number).

   Reply to each with **only the code**. Only replies from the person who started the run are read, and each one is deleted as soon as it is read. Reply `cancel` to stop. The run waits up to 15 minutes per code.
4. When the run finishes, download **steam-authenticator-backup** from the run page's **Artifacts** (kept 7 days). It holds `steam-authenticator.7z`. Open that with [7-Zip](https://www.7-zip.org/) (Windows), Keka (macOS) or `7z x` (Linux). The password is `STEAM_BACKUP_PASSWORD`, or `STEAM_PASSWORD` if you didn't set one.
5. Inside is `<account>.maFile`, a Steam Desktop Authenticator file. Copy its `shared_secret` value (without the quotes) into the `STEAM_SHARED_SECRET` secret. If `STEAM_CONFIG_VDF` is set, you can delete it.
6. Keep the `.maFile` somewhere safe, offline. Its `revocation_code` removes the authenticator if you ever lose it. From now on the account needs a Steam Guard code from this authenticator to sign in anywhere. To sign in yourself, run **Steam Guard code** (below), or load the `.maFile` into [Steam Desktop Authenticator](https://github.com/Jessecar96/SteamDesktopAuthenticator) or [steamguard-cli](https://github.com/dyc3/steamguard-cli).

The backup is uploaded **before** the authenticator is activated, so the secrets can't be lost. If the run fails before activation, nothing on the account changed. Run it again; any backup from the failed run is useless.

This repository is public, so the issue is too. A code is visible there for a few seconds until the run deletes it, and it also goes out in GitHub's email notifications for the issue. Neither code is any use without the account's password. The run log shows every Steam and GitHub request with secrets redacted, for troubleshooting.

### Steam Guard: getting a sign-in code

To sign in to the account yourself (Steam client, website, steamcmd), get the code from GitHub:

1. **Actions** → **Steam Guard code** → **Run workflow**. Choose how many minutes to keep showing codes.
2. Open the run, then the **Show the codes** step. It prints the current code and a new one every 30 seconds, each with the times it's valid (UTC).

The secret comes from the `STEAM_SHARED_SECRET` secret. If that isn't set, it comes from the encrypted backup committed to the repository as `steam-authenticator.7z` (another path can be given when you run it), opened with `STEAM_BACKUP_PASSWORD`, or `STEAM_PASSWORD` if that isn't set.

- **Public repository:** the run log is public, so anyone watching it sees the codes. A code is no use without the account's password, and each one expires within about a minute.
- **Committed backup:** anyone can download it and try to guess its password offline. If you commit it, set a long random `STEAM_BACKUP_PASSWORD` *before* running **Set up Steam authenticator**, so the backup isn't protected only by your Steam password. Setting `STEAM_SHARED_SECRET` instead of committing the file avoids this.

### Steam Guard: making `STEAM_CONFIG_VDF`

The alternative to `STEAM_SHARED_SECRET`. GitHub can't type in a Steam Guard code, so log in with steamcmd once on your own PC and give GitHub the saved login:

1. Download steamcmd from Valve ([Windows](https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip), [Linux](https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz)) and unpack it into an empty folder.
2. In that folder, run the command below (on Linux, use `./steamcmd.sh` instead of `steamcmd`). Enter your password and the Steam Guard code from the Steam app or email.
   ```bash
   steamcmd +login YOUR_LOGIN_NAME +quit
   ```
3. Run the same command again. It should log in **without** asking for a code. If it asks again, repeat this step.
4. Convert `config/config.vdf` (inside the steamcmd folder) to base64:
   - Windows (PowerShell, in the steamcmd folder):
     ```powershell
     [Convert]::ToBase64String([IO.File]::ReadAllBytes("config\config.vdf")) | Set-Clipboard
     ```
   - Linux: `base64 -w0 config/config.vdf`
   - macOS: `base64 -i config/config.vdf`
5. Paste the result as the `STEAM_CONFIG_VDF` secret.

This file is a login token, so treat it like your password. Never commit it.

The saved login eventually expires. The run then fails with a Steam Guard or login error. Repeat steps 2–5 to refresh it.

### Notes

- **Account:** use the account that owns the item: create the item with `gmpublish` while logged in to Steam as that account. The account also needs to own Garry's Mod. A dedicated account with Steam Guard off works with just the username and password.
- **Who can publish:** anyone with write access to this repository can publish to the Workshop and change the workflow, so only give write access to people you trust with the item.
- **Visibility:** updates keep the item's visibility (Unlisted). They don't change it.
- **Actions minutes:** each run uploads about 490 MB and takes a few minutes. Private repositories get a monthly allowance of free Actions minutes.
- **Failed runs:** check the **Upload to the Workshop** step's log. steamcmd's own message (for example "Access Denied" or "Invalid Password") says what went wrong.

---

## Install on a server

1. **Stop the server.**
2. **Edit your Workshop collection.** Your server mounts every item in its `host_workshop_collection`, and RMH TTT already contains most of them. If both are loaded, the old copies run alongside RMH TTT and bring the old bugs back.
   - **Add** the RMH TTT item.
   - **Remove** every item under "Remove from your server collection" below. That includes Town of Terror, Randomat, the shop weapons, TTT Sprint and so on.
   - Keep the maps, gun packs and model packs.
   - The easiest way is to make a new collection with RMH TTT plus the "keep" items and point `host_workshop_collection` at it. The collection can be Unlisted too.
3. **Remove any hand-installed copy.** If you used the zip before, delete `garrysmod/addons/rmh_ttt/` so RMH TTT isn't loaded twice.
4. **Start the server.** On first start the console prints, among other lines:
   ```
   [RMH TTT] players download RMH TTT from workshop item <id> (single addon)
   [RMH TTT] balance applied to 14 weapons
   ```
   RMH TTT finds its own Workshop id by looking for a mounted addon titled "RMH TTT". If you rename the item, put `rmh_workshop_id <id>` in `server.cfg`.
5. **Players need to do nothing.** When they join, they download the one RMH TTT item. Only the Lua the server sends runs on their side.

### Without the Workshop (by hand)

Unzip `rmh_ttt.zip` into `garrysmod/addons/`, so that you end up with `garrysmod/addons/rmh_ttt/addon.json`. Dedicated servers ignore loose `.gma` files in `addons/`, so don't put the `.gma` there.

- With `rmh_workshop_id` set to your uploaded item, players still download only that item.
- With no id, RMH TTT falls back to the old behaviour: players download the merged addons' content from the 67 original Workshop items (`rmh_workshop_downloads 1`), and the server sends RMH TTT's own icons itself. The console then prints `RMH TTT workshop id unknown: ...`.

---

## Workshop collection changes

### Keep in your server collection (34 items)

Maps, gun packs and model packs. RMH TTT does not include these.

**Maps and map content (24)**

- `118937144` ?
- `2713425690` Improved Default Cubemap
- `1891627479` Lumiens TTT Map Icons
- `222395174` TTT Map Pack 1
- `222395980` TTT Map Pack 2
- `222395984` TTT Map Pack 3
- `1293781407` TTT_Waterworld_Remastered_2020
- `3059137680` [TTT] 76 Map Icons
- `2891516928` [TTT] Hellcrane
- `2264726050` ttt_AUskeld
- `281454209` ttt_Clue_se
- `3415635566` ttt_diescraper
- `145316417` ttt_fastfood_a6
- `844465044` ttt_fearmansion
- `147635981` ttt_forest
- `295897079` ttt_lego
- `159321088` ttt_minecraft_b5
- `186842624` ttt_minecraftcity_v4
- `1219185412` ttt_pelicantown
- `108034193` ttt_richland
- `534491717` ttt_rooftops_2016
- `253328815` ttt_skyscraper
- `2040439222` ttt_terrortown_smaller
- `2217754806` ttt_tokyodistrict

**Gun packs (8)**

- `609125395` TTT A-3000 Pistol
- `166184041` TTT Weapon - Heckler & Koch XM8
- `194965598` TTT Weapon Collection
- `243597513` [Gamemode: TTT] Mini Uzi
- `2954180826` [TTT] BAR 1918
- `3573096208` [TTT] Classic Weapons Remade
- `2903604575` [TTT] R8 Revolver
- `2954180391` [TTT] Tommy Gun

**Model packs (2)**

- `875909371` CSGO HQ c_arms V3
- `1290527288` Fortnite - Player Structures

### Remove from your server collection (97 items)

RMH TTT contains these. Players still download their models and sounds automatically, because RMH TTT tells the server to send the original Workshop items (`rmh_workshop_downloads 1`), so you don't need them in the collection.

- `409155327` [Gamemode: TTT] Detective Portal Gun
- `456189236` [Gamemode: TTT] Traitor Harpoon
- `653258161` [TTT/2] Blue Bull
- `254177306` [TTT/2] M4 SLAM (Tripmine + Remote C4)
- `2127939503` [TTT/2] Prop Disguiser Improved
- `253736514` [TTT/2] Traitor AWP (Unsilenced)
- `253737867` [TTT/2] Traitor Silenced M4A1 (CS:S)
- `253737047` [TTT/2|Sandbox] Golden Deagle V1
- `378992622` [TTT/Sandbox] Riotshield
- `761896763` [TTT/Sandbox] SlowMotion Gun
- `1433010063` [TTT/SB] Fortnite Building Tool
- `2150978792` [TTT/TTT2] Paper Plane
- `1421303070` [TTT] Blue Firework
- `3041239513` [TTT] Clutterbomb
- `3528212299` [TTT] Deadtector
- `2609895340` [TTT] Death Panel - Custom Roles Compatible
- `3002684067` [TTT] DNA Scanner Model Override
- `2978533262` [TTT] Extra Randomats for TTT Custom Roles
- `2592321966` [TTT] Floor Weapons Spawner
- `738815378` [TTT] Genji's Katana
- `2958417945` [TTT] Lift Grenade
- `531557904` [TTT] M2 Flamethrower
- `356664308` [TTT] Melon Launcher
- `2990355083` [TTT] Painkillers
- `2953764767` [TTT] Satchel Charge
- `3592849639` [TTT] Seekgull in a Can
- `2451418207` [TTT] Slot Removal for Bought Weapons
- `896084374` [TTT] The T-Suitcase
- `2752458427` [TTT] Weapon Quick-Swap
- `2990353959` [TTT] Weapon Spawn Ratio Mod
- `3007222612` [TTT] Weapon Stats Changer
- `3014979716` [TTT] Zap Grenade
- `802015788` Blink for TTT/TTT2
- `2977785840` Clientside Hitreg
- `2617255354` Crouch to Unstuck
- `290961117` Destructible Doors for Gmod!
- `2895389104` Dink's TTT - Boogie Bomb
- `1169579845` Fps Booster
- `112806637` Gmod Legs 3
- `2849980147` Grenade  Trajectories
- `2926866690` Grenade Indicators for TTT
- `300375321` Gun Stats for TTT and DarkRP
- `183701075` Health Regeneration
- `110871780` Hit Numbers
- `1092624255` Jenssons (Sandbox\TTT) Mimic Spawner (T Weapon)
- `913310851` Jenssons TTT BeeNade
- `1891778739` Lumiens TTT MapVote
- `2797209031` Misc TTT tweaks and fixes
- `3265316272` Player Bullet Damage Scale
- `1131903966` Round Alert
- `2073051145` Sandbox/TTT Blood Pools
- `2932228350` Spectate-only Mode Alert
- `2960355909` Spectator Flashlight
- `481692085` Super Discombobulator (TTT)
- `2792071250` TF2-style damage direction indicators
- `1092556189` Town Of Terror - More roles for TTT (The Original Custom Roles mod for TTT)
- `278890424` TTT - Cloaking Device
- `290945941` TTT - Door Locker
- `911182038` TTT - Headcrab Launcher
- `284419411` TTT - Minifier
- `654570222` TTT Banana Bomb
- `2036561862` TTT Base Grenade Update
- `712675840` TTT Bomb Station
- `922918818` TTT Brain Parasite Gun
- `1084813815` TTT Cannibalism (fixed shop-icon)
- `788891000` TTT Cassidy (McCree) Peacekeeper (Its High Noon)
- `922334896` TTT Chicken
- `810154456` TTT Dead Ringer
- `236217898` TTT DeathFaker
- `305338718` TTT Detective Model
- `2973711390` TTT DNA Scanner Tweaks
- `1326870555` TTT Eagleflight
- `922459145` TTT Explosive Corpse
- `899596699` TTT Flashbang (also for Detective)
- `690007939` TTT Glowing Traitors
- `422193735` TTT Grav Nade
- `648957314` TTT Homerun Bat
- `1599710095` TTT Kamehameha Weapon
- `2974754896` TTT Pre-Round Sabotage Info
- `2055805086` TTT Randomat 2.0 for Custom Roles for TTT
- `2913571096` TTT Simplified Shop Icons
- `671603913` TTT Space and Time-Manipulator
- `282584080` TTT SpartanKick
- `1341745907` TTT Traitorfier
- `851715300` TTT Trigger Finger Chip
- `3101810034` TTT Tweaks and Fixes
- `296069621` TTT WEAPON RPG-7
- `1346794275` TTT Weeping Angel SWEP
- `654149429` TTT: Lootable Props - Chance for items to drop when breaking crates
- `1629273484` ttt_broken_hand_fix
- `1517464837` ttt_cigarette
- `654767702` ttt_Taser (For Traitors)
- `1786804187` Viewmodel Stains

**TTT M9K guns (4).** RMH TTT now contains all of these guns. Keeping them would load a second copy of the same classes with different numbers.

- `716631815` TTT M9K Weapons
- `253647726` TTT M9K Assault Rifles
- `254364811` TTT M9K Heavy Weapons
- `257522321` TTT M9K Small Arms

### Replaced or duplicates, also remove (6 items)

- `173955637` TTT Cannibalism — TTT Cannibalism - duplicate of the fixed-icon version
- `310403737` TTT - Prop Disguiser — TTT Prop Disguiser - superseded by Prop Disguiser Improved
- `662342819` TTT Randomat — TTT Randomat (v1) - superseded by Randomat 2.0 for Custom Roles
- `933056549` TTT Sprint — TTT Sprint - replaced by RMH Sprint
- `973145750` Addon Share — Addon Share - RMH TTT manages client downloads itself
- `1406495040` TTT Randomat 2.0 — TTT Randomat 2.0 - superseded by Randomat 2.0 for Custom Roles

---

## For players

- **F1** opens the RMH menu: one window, in the same style as the shop and round report, with a side menu (press F1 again to close it; it reopens at the page you had open). It holds TTT's tutorial and client settings, every RMH page (Interface, Player model, Roles, Shop, Pings, Sound, Sprint, Credits, and Admin and Skins for admins) and the tabs other addons add (Randomat...) under "Addons". Settings that addons put in the sandbox spawn menu, which TTT doesn't have (Viewmodel Stains, Hit Numbers...), get their own page there too; ones meant for the server owner only show on a listen server. Garry's Mod's own Sandbox panels (cleanup, undo, physgun and sandbox settings) are left out: they need the sandbox spawn menu. Plain Derma tabs from other addons are restyled to match. Every RMH list scrolls smoothly: the mouse wheel glides the list at your frame rate instead of jumping 50 px a notch, and never changes the slider or setting under the cursor. Each addon's tab is added on its own, so one broken addon only loses its own tab and prints the error to the console; the window still opens.
- **`!rmh`** in chat (or `rmh_menu [page]` in console) opens the same window at the Interface page; **`!sprint`** opens it at the Sprint page.
- A few seconds after you join, the menu fonts and every shop icon are loaded in the background (about 2 ms per frame), so the shop and other menus open without a hitch the first time. `rmh_ui_prewarm 0` turns this off.
  - **Interface** page: theme preset (frosted glass, midnight, slate, crimson, forest, paper), accent colour (follows your role colour by default), scale, opacity, corner radius, blur and font.
  - **Frosted glass** is the default look. Panels are see-through, with the world blurred behind them, rounder corners and a thin light border. The HUD changes layout too: a health ring on the left, then role, round-timer and credits pills, an ammo card, the stamina bar, and chips for owned equipment (icon-only when the names don't fit). Stamina is part of the HUD by default (Sprint page: Position "Built into the RMH HUD"); players on the old default position are moved to it once. The built-in row follows the Sprint page options: style (Ring puts stamina inside the health ring), size, opacity, colour, number, label and "Fade out when full" (its space closes as it fades). It works with "Use the RMH interface theme" on or off. The shop, scoreboard, round report, F1 menu and target info use the same glass panels. Players who were on the old default (midnight) are moved to frosted glass once; they can pick midnight again on the Interface page. Glass needs "Blur behind panels" on to look like glass. The glass HUD blurs three or four small areas instead of one, so on very slow PCs, turning blur off is the quickest fix.
  - **Shop** page: card size, close after buying, double-click to buy, Simplified Shop Icons, sorting, and whether buying a weapon switches to it.
  - **Sprint** page: RMH Sprint key, HUD and theme options.
  - **Sound** page: music volume and the optional sound cues below.
  - **Credits** page: every original addon and its author, with links.
- **Shop** (context menu key, C by default):
  - The window is resizable and always lists every item.
  - Search, categories, favourites (right-click) and sorting.
  - Each item shows its price and whether you own it, can't afford it, have no free slot, or it's out of stock.
- **Bought weapons no longer pull themselves out.** If you want the old behaviour, set `rmh_cl_buy_autoswitch 1`. `-1` (the default) follows the server.
- **Veteran:** `bind <key> rmh_veteran_alert` triggers an alert without switching weapons.
- **Damage log** (Tab, **Damage log** button under the player list; and the **Damage log** tab of the round report). Every hit and kill of the round: time, attacker, victim, damage (hits less than 1.5 s apart are merged into one line, "47 x3"), weapon or cause. Kills are red; damage between two players of the same team is yellow and marked TEAM. Filters: All, Kills, Me, and click a name to see only that player. Fall damage after a crowbar or magneto-stick push, and damage from a thrown prop, count for the player who caused it.
  - Who can read it: dead players and spectators during the round, with roles hidden except their own and identified bodies' (`rmh_dmglog_dead`); everyone once the round ends, with all roles. During the preparation phase the last round's log stays readable. Living players can't open it during a round.
  - Admins (and the server console) can print the full log with roles at any time: `rmh_dmglog_print`.
- **Roles page.** The F1 menu's **Roles** page has a card for every role: whose side it is on, what it can do (with your own key bindings) and how it wins. During a round your current role is pinned on top with an outline in its colour, and a search box finds roles by name, team or anything on their card (`traitor shop`, `revive`). `ttt_role_popup` opens the page. Nothing pops up during the round: Town of Terror's per-round tutorial window stays off, and the short round-start text at the bottom of the screen is unchanged.
- **Player model.** Pick what you look like on the F1 menu's **Player model** page (or type **`!model`** in chat): a grid of every player model on the server (Garry's Mod's own and every installed player model addon's, sent by the server so everyone sees the same list), with a search box and a turning preview. A model you haven't downloaded is marked with "!": the server owner should add that addon to the server's Workshop collection or `resource.AddWorkshop` it. Your choice is saved on the server by SteamID64 (`sv.db`, table `rmh_playermodels`), so it comes back next time you join. "Default" keeps TTT's round model, the same for everyone. Detectives always wear the detective uniform: if you become a detective mid-round you change into it, and if you stop being one you change back. Picking a new model while alive in a round puts it on at your next spawn, so nobody can swap disguises mid-fight (server owners can make it instant with `rmh_pm_midround 1`). Models set by other addons (a disguiser, a Randomat event) are left alone.
- **Pings.** Press **middle mouse** (change it on the F1 menu's **Pings** page, or `bind <key> rmh_ping`) to mark what you look at: a spot, a player, a body (with the name once identified) or an item. Press twice quickly for a red **danger** ping. Traitors hold **Walk** (ALT) while pinging to ping only their team. Pings last 7 s, show the pinger's name and the distance, and stick to the screen edge with an arrow when off screen.
  - What a ping can't give away: the server works out what you pointed at from your own view; a pinged player is marked where they stood (the marker doesn't follow them through walls); disguised players show as "Someone"; cloaked or prop-disguised players are pinged as a spot. Dead players' and spectators' pings are only shown to other dead players and spectators.
- **Fortnite building tool:** while it's in your hands, Z, X, C and V pick wall, floor, stairs and roof, and those keys do nothing else (no shop, no voice) while you hold it. Right click changes the material, R rotates. F1 to F4 no longer switch to the tool, so F1 always opens the RMH menu.
- **Sound.** Every sound follows the game's Volume slider. Music and jingles (weapon songs, the Randomat jingle, Randomat event music) also follow the game's Music volume slider (`snd_musicvolume`). Client settings (Sound page):

| Convar | Default | What it does |
|---|---|---|
| `rmh_snd_music_volume` | 1 | Extra multiplier (0 to 1) for RMH TTT music and jingles, on top of the game's Music volume |
| `rmh_snd_randomat_jingle` | 1 | Jingle when a Randomat event starts |
| `rmh_snd_event_music` | 1 | Randomat event music (laugh track outro) |
| `rmh_snd_weapon_music` | 1 | Weapon songs (SlowMotion Gun, Boogie Bomb dance) |
| `rmh_snd_roundalert` | 1 | Beep and taskbar flash when a round starts while the game is minimized |

---

## Roles

Each role has the usual convars: `ttt_<role>_enabled`, `_min_players`, `_pct`, `_max`, `_israndom`, `_chance`, plus its own settings. Change them in the ToT config menu or in `server.cfg`.

### New traitor roles (they can use traitor chat, and traitors see them as teammates)
| Role | What it does |
|---|---|
| **Hypnotist** | Has a shop. Holding the Brain Brush on a body for 3 s revives that player as a Traitor. One use. |
| **Impostor** | No shop. Silent knife that kills instantly from behind or on low-HP targets. Tablet that places vents for traitor-only teleporting. Sabotage: lights out (fog for innocents) or comms jam (blocks innocent voice chat, radio and radar). |
| **Vampire** | Has a shop. Hold E on a body to drain it: +50 HP (max 150), takes the body's credits and removes the body. Bloodlust: starts losing HP after 2 minutes without feeding. |
| **Janitor** | Has a shop. Hold E on a body to remove it along with its DNA. 3 charges per round. |

### New innocent roles
| Role | What it does |
|---|---|
| **Medic** | Medigun: heals with MOUSE1 from a pool that recharges. Holding MOUSE2 on a body revives it (once per round). |
| **Sheriff** | One-shot revolver. Killing an evil player gives the bullet back. Shooting an innocent kills the Sheriff (configurable). |
| **Veteran** | 2 alerts of 8 s each. While on alert all damage is blocked and sent back to the attacker. |
| **Mercenary** | Can buy from both the traitor and detective shops (except the disguiser). |
| **Tracker** | Sees everyone's footprints for 25 s. One dart that shows a player through walls for 20 s. |
| **Glitch** | Looks like a traitor to the traitors. |

### New neutral roles
| Role | What it does |
|---|---|
| **Executioner** | Gets a random innocent as a target. Wins if someone else kills the target. If the target dies another way, the Executioner becomes a Jester or Innocent. |
| **Swapper** | Can't deal damage. Whoever kills it swaps roles with it: the Swapper comes back with the killer's role and gear. |
| **Amnesiac** | Takes the role of the first body it searches. |
| **Arsonist** | Douses players with a fuel can, then sets everyone doused on fire at once. Wins alone. |

The original Town of Terror roles (Survivalist, Jester, Phoenix, Serial Killer, Infected) are kept and fixed.

### How many special roles per round
Each role rolls its own chance, and on top of that there is a per-round cap for each side:

| Convar | Default | Meaning |
|---|---|---|
| `rmh_roles_traitor_special_pct` | 0.5 | Share of traitors that can get a special traitor role |
| `rmh_roles_innocent_special_pct` | 0.25 | Share of all players that can get a special innocent role |
| `rmh_roles_neutral_pct` / `rmh_roles_neutral_max` | 0.1 / 2 | Neutral and killer roles |

With 8 players that works out to about 3–4 special roles per round, and plain traitors and innocents still show up.

---

## Server settings (RMH convars)

| Convar | Default | |
|---|---|---|
| `rmh_buy_autoswitch` | 0 | 1 = bought weapons are pulled out (old behaviour) |
| `rmh_spawn_draw_weapon` | 1 | Players who spawn holding nothing draw a weapon (0 = off) |
| `rmh_spawn_weapon` | weapon_zm_carry | The weapon drawn on spawn (the magneto-stick); falls back to the crowbar, then any weapon |
| `rmh_fix_autoswitch` | 1 | Stops TTT weapons from pulling themselves out when picked up or given |
| `rmh_balance` | 1 | Applies the balance table below (0 = original values) |
| `rmh_spartankick_uses` | 3 | Kicks per Spartan Kick (0 = unlimited) |
| `rmh_heimlich_time` | 10 | Seconds a Heimlich Maneuver lasts before the victim explodes (was 20) |
| `rmh_heimlich_blast_damage` / `rmh_heimlich_blast_radius` | 50 / 200 | Damage the explosion does to others nearby (falls off to 0 at the radius, not through walls; the attacker is spared) |
| `rmh_katana_speed` | 1.3 | Move speed with Genji's katana (was 1.75) |
| `rmh_jihad_fuse` | 2 | Seconds between arming the Jihad Bomb and the blast |
| `rmh_jihad_damage` / `rmh_jihad_radius` | 250 / 400 | Jihad Bomb damage at the centre / radius (falls off to 0, walls block it) |
| `rmh_jihad_char` | 1 | The Jihad bomber's body is charred and burns for 7.5 s (it stays searchable) |
| `rmh_jihad_shout` | 1 | The original Jihad Bomb's arming sound plays during the countdown (0 = only the beeps) |
| `rmh_jihad_sound` | (empty) | A sound file to play instead of it when the Jihad Bomb is armed |
| `rmh_grapple_range` / `rmh_grapple_speed` / `rmh_grapple_cooldown` | 1500 / 800 / 0.5 | Grappling Hook reach, reel speed (units/s) and seconds between shots |
| `rmh_dmglog` | 1 | Record the damage log (0 = off) |
| `rmh_dmglog_dead` | 1 | Damage log during the round: 0 = only after it ends, 1 = dead players and spectators (roles hidden), 2 = dead players and spectators (roles shown) |
| `rmh_ping` / `rmh_ping_duration` | 1 / 7 | Pings on / seconds a ping stays on screen |
| `rmh_pm` | 1 | Players can pick their player model (F1 → Player model, `!model`) |
| `rmh_pm_midround` | 0 | A model picked while alive in a round: 0 = put on at the next spawn, 1 = right away |
| `rmh_pm_stock` | 0 | 0 = every player model on the server (Garry's Mod's and every installed addon's); 1 = only the stock Garry's Mod models |
| `rmh_pm_block` | "" | Comma-separated model names or paths players can't pick |
| `rmh_pm_detective` | models/player/elispolice/police.mdl | Model every detective wears (empty = detectives keep their own) |
| `rmh_katana_dash_cooldown` | 6 | Seconds for the katana's right-click dash to recharge (a bar under the crosshair shows it) |
| `rmh_katana_dash_distance` | 380 | How far the dash goes; 0 turns the dash off |
| `rmh_katana_dash_damage` | 25 | Damage the dash does to each player it passes through |
| `rmh_m9k_traitor_shop` | 1 | M9K guns that were traitor items in the TTT M9K packs stay in the traitor shop (0 = on the floor; map change) |
| `rmh_rpg_spare_rockets` | 1 | Rockets the RPG comes with. They start in reserve with the tube empty, so you reload before the first shot. The default of 1 means the RPG has exactly one rocket (it had 3). |
| `rmh_stungun_paralyze` / `rmh_stungun_mute` | 6 / 8 | Taser paralysis / mute seconds (was 10 / 12) |
| `rmh_superdiscomb_force` | 650 | Super Discombobulator push (was 3000) |
| `rmh_gravnade_time` | 6 | Seconds the Grav Nade keeps people floating (was 10) |
| `rmh_melon_damage` / `rmh_melon_radius` | 150 / 250 | Melon launcher blast (was 120 / 150) |
| `rmh_cannibal_heal` | 50 | HP from eating a body (was 30) |
| `rmh_minifier_health` | 0.75 | Share of health kept while minified (was 0.5) |
| `rmh_mimic_min` / `rmh_mimic_max` | 12 / 30 | Mimics per Mimic Spawner (was 1–60) |
| `rmh_workshop_id` | (empty) | Workshop id of the RMH TTT item. Empty = found automatically from the mounted addons |
| `rmh_workshop_downloads` | 1 | Only when no RMH TTT id is known: players download the original Workshop items' content |
| `tot_hud`, `tot_shop_skin`, ... `tot_default_skin` | rmh | Skin per UI part (`rmh` or `default`); also in `!rmh` → Skins (admins) |

**Admins** (superadmin, or the CAMI privilege `RMHTTT.Configure`) can change server convars from the `!rmh` menu and the Health Regen menu.

`rmh_pm_reset <name or SteamID64>` (admins, or the server console) clears a player's saved player model, for one that shouldn't be worn.

The **Admin** page of the F1 menu has round actions (restart round, start a map vote, reload the map) and the main server settings with their current values: round times, karma, starting credits, role distribution, each role's on/off, chance and player minimum, gameplay switches, Randomat and weapon tuning. It is only shown to admins, and the server re-checks permission for every change.

**Scoreboard buttons:** under the player list are Help & Settings and Shop (shown only when you can buy right now), plus Show map vote on the right while a map vote is running. Click to use them while holding Tab, the same way you click players.

**Traitor voice:** letting go of Shift always turns traitor team voice off. Before, if the round ended (or you died) while you held Shift, the mic stayed on until you pressed Shift again.

**Portal Gun:**
- **Placing portals:**
  - Every shot at a valid wall now makes a portal. Before, the portal only appeared if the invisible projectile was still flying when its timer ran out, and the projectile often vanished early.
  - Players, guns, bodies and props in the way no longer block the shot; walls and doors still do.
  - Metal surfaces take portals (`portal_allow_metal 0` brings back Portal's no-metal rule).
  - A failed shot (sky, glass, a door, too small a wall, right on top of your other portal) plays a dry-fire click.
- **Going through:**
  - Crouching through a portal no longer drops you into the floor; you come out at your real eye height.
  - You keep looking where you were looking; your view used to snap level.
  - You are pushed free if you would come out inside a wall.
  - Floor portals no longer make you pop in and out at the edge.
  - Other players are no longer shown cut in half after they step back out of a portal.
  - Dying or respawning while in a portal no longer stops you from using portals for the rest of the map.
- **Performance:** portals are tracked in a list instead of being searched for among every entity:
  - in every frame's drawing, and in each player's visibility check every tick;
  - for every bullet fired anywhere; bullets now skip the portal check unless they pass near a linked portal.

  A portal that is off-screen no longer costs a full extra render of the scene each frame.

**Silenced guns are quiet:** every gun marked silent (no death scream) plays its shot at sound level 50, like TTT's silenced pistol, so only people nearby hear it. That covers the Silenced M4A1, the M4A1-S and TMP-S, the M9K MP5SD, VAL, Honey Badger and SVU, the AWP, and any other. Before, they played their suppressed sound at GMod's default level of 75, which carries across most of a map. `rmh_silenced_level` changes the level (75 = off).

**Starting credits for every shop role:** traitors start with **3** credits by default (`ttt_credits_starting`; a server still on the old 13 is moved to 3 once). `ttt_traitor_credits_starting` and `ttt_detective_credits_starting` set TTT's own `ttt_credits_starting` and `ttt_det_credits_starting`. Every role that can buy has a `ttt_<role>_credits_starting` (`ttt_survivalist_credits_starting`, `ttt_serialkiller_credits_starting` or `ttt_serial_killer_credits_starting`, `ttt_mercenary_credits_starting`...). Traitor-team shop roles that used the traitor value (Hypnotist, Janitor, Vampire) now have their own setting; its default, -1, keeps using the traitor value. Setting them from the console needs superadmin.

**Karma is off** by default (`ttt_karma 0`). Turn it on with **Karma enabled** on the Admin page, or `ttt_karma 1`; it applies straight away. A server that had it on is switched off once, then your setting is kept (a `ttt_karma 1` in `server.cfg` still turns it on). While it's off, damage is never reduced, nobody gains or loses karma or is kicked for it, and it's hidden from the scoreboard and the tutorial.

**After the round ends** players can hurt and kill each other until the next round starts (`rmh_postround_dm`, on by default, also on the Admin page). Karma isn't affected.

**Gun damage scale:** `rmh_gun_damage_scale` multiplies bullet damage to players. It is 1 (off) by default; 0.8 makes guns take about 25 % longer to kill. The AWP, which now kills with any hit, and other one-shot guns are never scaled. The H.U.G.E-249 does 10 damage per bullet (was 7).

**Gun balance:** the floor guns from the gun packs (M9K, TTT Weapon Collection, Mini Uzi, R8, BAR, Tommy Gun) are balanced against vanilla TTT, whose guns are themselves Counter-Strike: Source guns scaled for TTT. Each gun uses the CS:S damage of its nearest CS:S counterpart, and a fire rate that keeps it in its class (pistols kill in 4 shots, assault rifles in 5 at 120–150 DPS, and so on). BALANCE.md lists every gun. Classic Weapons Remade (Lykrast's TTT pack) and the vanilla guns are unchanged. `rmh_balance_guns 0` turns this off.

**M9K guns (TTT M9K Weapons, bundled):** all 83 guns of TTT M9K Weapons plus the G36, S&W Model 500 and Minigun from the TTT M9K packs, with their models, textures and sounds. In first person they show the **arms of the playermodel you are wearing** (the player-hands models from "Support C_hands for M9K"), not the old CS:S arms, with the iron sights lined up for those models. Every gun is balanced into its class (BALANCE.md). The guns that were traitor shop items in the TTT M9K packs stay in the traitor shop: AW-50, Barrett M82, Intervention, Ares Shrike, Jackhammer, USAS-12, Minigun and the silenced HK416, AS VAL, Honey Badger, KAC PDW, MP5SD, MP9 and Winchester 1873. `rmh_m9k_traitor_shop 0` puts them on the floor instead, as TTT M9K Weapons does (except the Minigun). Remove the four TTT M9K items from your collection (list below).

**M9K guns in the Random Weapons pool:** the floor M9K guns are in the loot pool of random weapon spawns. On maps without a Map Config group they already were. A Map Config group (`totmapconfig`) keeps the weapon list it was saved with, so groups made before M9K was bundled never spawned one. The first time the server loads them, every saved group gets the floor M9K guns added to its Random Weapons list and is marked as done (`m9k_pool` in the group's file), so removing an M9K gun from a group in the menu afterwards sticks. New groups already start with them. Random weapon spawns on grouped maps now pick a kind first, with the same split as the other maps (44% heavy, 28% grenade, 28% pistol), then a gun of that kind. Before, the pick was even across the whole list, so about 70 extra M9K guns would have left grenades and pistols rare.

**Map packs in the map vote:** every map in a Workshop addon tagged "map" (the server's collection) can come up in the vote, whatever its prefix. "TTT Map Pack 1/2/3" hold `cs_`, `de_` and `xmas_` maps that the `ttt_` prefix filter used to hide. Set `"IncludeWorkshopMaps": false` in `data/mapvote/config.txt` to go back to prefixes only.

**Map vote thumbnails:** players only download a map's Workshop addon when that map is played, so they usually lack the other maps' thumbnails. If any addon on the server has the map's thumbnail image (`maps/thumb/<map>.png` and similar), the server sends that file to players who don't have it, and they keep it in `data/rmh_mapthumbs/` so it's only sent once. Otherwise the map vote shows the Workshop picture of the map's own addon; when a map is in a pack and in its own addon, the single-map addon's picture is used. Map packs (TTT Map Pack 1/2/3) hold no thumbnails and their Workshop picture shows the whole pack, so 21 of their 27 maps use the picture of that map's own Workshop item (`MapVote.ThumbWorkshopIDs` in `lua/mapvote/sv_mapvote.lua`); the other 6 show their initials. Maps installed by hand (not from the Workshop) can be given a Workshop id in `data/mapvote/config.txt`: `"MapWorkshopIDs": {"ttt_mymap": "123456789"}`. Only convars starting with `rmh_ ttt_ tot_ randomat_ ttt2_ healthregen_` can be changed this way.

**Performance:** the lag when a round resets (end of round → preparing) is smaller. Floor weapons and prep-phase respawn loadouts are handed out over a few ticks, Randomat only ends the events that ran, and several addons no longer do work every frame that changes nothing. On a test server (24 bots) the reset hitch fell from about 208 ms to 162 ms.

- **Players' FPS: multicore rendering.** Garry's Mod draws on one CPU core unless a few engine settings are on, and most players never find them. RMH TTT turns them on when you join (`gmod_mcore_test`, `mat_queue_mode`, threaded bones, particles and ropes). Each player's own values are saved first and restored when they untick F1 → Performance → Multicore rendering (`rmh_perf_multicore 0`).
- **Network:** the engine's minimum client bandwidth (`sv_minrate 3500`) is from the dial-up days. When a lot changes at once, which in TTT is the round reset and round start, players with a low `rate` lose updates and others stutter. RMH TTT raises it to 100000, but only if `server.cfg` left it at the default.
- **Per-frame work removed (client):**
  - The dynamic lights of the zap, clutter and lift grenades and the seekgull no longer scan every entity every frame.
  - The HUD blur no longer rebuilds its material three times per box per frame.
  - Blood pools stop reading their corpse's bones once the pool is placed.
  - Floor grenades set their material once instead of on every draw.
  - The SLAM beam, echolocation and traitor-chip drawing skip the skybox and depth passes.
  - Weapons built with the SWEP Construction Kit (katana, taser, riot shield, cigarettes, harpoon...) no longer leak their attachment models.
  - Role HUDs: one HUDPaint hook draws your role's panel, instead of about 20 hooks (one per role) that each checked your role every frame.
  - Leg rendering no longer opens a 3D camera every frame when no legs are drawn.
  - HUDs, scopes and world-model drawing (Fortnite building, the scoped-gun base of the Bob's weapon pack, taser, Deadtector, locker, prop disguiser, Peacekeeper, Dead Ringer, impostor knife and tablet, medigun, portal gun, satchel, cigarettes, paper plane, spitballs, Randomat Tunnel Vision and Our Little Secret) no longer create materials, textures, colours or vectors, or look up convars by name, on every frame.
  - The Peacekeeper no longer loops over every player every frame while it is not charging; the medigun beam hook stops early when nobody has a medigun; the Deadtector uses the tracked ragdoll list.
- **Faster entity field lookups (server and clients).** Every `ent.SomeField` in every addon used to ask the engine for the entity's Lua table. RMH TTT remembers that table per entity, which makes these lookups about 3x faster (measured: 62–91 ns down to 22–29 ns each). It behaves exactly like GMod's own lookup, including after `SetTable` and after an entity is removed (`rmh_perf_fastindex`).
- **Weapon models load while you join.** The first time anyone pulled out a gun nobody had used yet that map, every player who saw it hitched while the model and its textures were read from disk. TTT weapon models are now put in the engine's model table when the map loads, so players load them on the join screen. The precache never crowds out anything else. It counts what the map uses (static props, read from the map file, and every entity's model). It assumes the smaller 4096-entry limit of older builds (current ones allow 8192). It always leaves at least half the table plus a margin free. It adds at most `rmh_perf_precache_max` models: floor weapons first, then shop weapons, then the rest, then view models. On the test map it added 186 models in 0.26 s at map load. This uses more memory on players' machines, up to a few hundred MB of textures. A player on a 32-bit game who runs out of memory can be helped by lowering `rmh_perf_precache_max`.
- **Lighter round reset.** At every reset the engine deletes and re-creates every map entity. Map lights, fires and ambient sounds are now left in place when nothing on the map can switch them. A class is kept only when no output anywhere on the map targets any of its entities (by name, class or wildcard) and none is parented. Ambient sounds must play from their own position. Fires must burn forever and not delete themselves. Copies that Lua created, like an incendiary's fire, are still removed. On the test map this kept the 112 fires and their smoke: 224 fewer entities re-created and re-sent to players each round. The server's own reset time didn't measurably change, so the gain, if any, is on players' side. The map's lights were not kept, because the map switches one of them (`rmh_perf_reset_keep`).
- **Multi-threaded network sending, only while it's safe.** `sv_parallel_sendsnapshot` builds each player's network update on its own CPU thread. Its known crash causes (Facepunch issues #697, #5316, #6465, Valve Source-1-Games #11, GMod's June/July 2023 fixes) are:
  - players kicked from inside a sending thread when a large burst of reliable data overflows, usually while joining;
  - game events raised off the main thread;
  - a race after server hitches.

  RMH TTT turns it on 5 s into each round and off during all of those situations:
  - from a player's spawn until 20 s after they are fully in;
  - from the end of a round until the next one is under way (reset, respawns, map vote, map change);
  - for 10 s after any server hitch;
  - for the first 30 s of a map.

  A hitch is only noticed afterwards, and engine settings change from the next frame, so a hitch that comes out of nowhere can't be fully covered. Bots get no network updates, so the gain can only be judged with real players (`rmh_perf_parallel_send`; 0 puts back what `server.cfg` had).
- **Per-tick work removed (server):**
  - The sprint speed hook caches each role's team.
  - Some Randomat events (Can't Stop, Stealth Build, Real Gun Game, corpse highlight) no longer resend the same thing to every player every tick.
  - The Dead Ringer no longer re-networks every weapon's next-fire time every tick.
  - Fortnite building pieces no longer re-parent their glow every think.
  - Doors and stamina aren't written twice at the reset.
  - The portal gun's visibility hook asks the engine for portals by class instead of checking every entity, for every player, every tick.
- **Stability (crash and error fixes found by a 24-bot fuzz test that cycles every TTT weapon and fires Randomat events):**
  - Physics collision and touch callbacks no longer change collisions, deal damage or create entities inside the callback (the engine warns this "is likely to cause crashes"): harpoon, chicken and Minifier test chicken, spitball acid, artillery shell, Randomat murder knife and portals. That work now happens one tick later.
  - Grav Nade ragdolls, `weapon_tttbase` reloads without a valid owner, shark-trap timers after the round ends, teleport effects whose owner left, bees whose head bee is removed, and satchel charges at map change no longer error or leak entities.
  - The orbital cannon's trace no longer builds a filter of every entity on the map.
  - The riot shield no longer scales models to 0, which can break bone setup.
  - Fortnite building stops placing pieces when the server is close to the entity limit (7600 of 8192).
  - Portals only clone and weld entities that have physics and a model, one tick after touching.
- **Network handlers hardened.** Messages and console commands that any client can send are now checked and rate-limited: Infected abilities and menu, Type Racer phrase admin commands (admin only, length-capped), Fan Favorite, Pump You Up, Herd Immunity, Election, Bets, Rock Paper Scissors, the Murder taunt, sprint permission checks and the role-list request (once per 2 s). The map config reply stays under the 64 KB net message limit.
- **Less bandwidth:**
  - Map-vote thumbnails are paced to about half of each player's own `rate`, instead of a 24 KB piece every tick, and are capped at 1 MB.
  - The M2 flamethrower sends 10 sounds and 30 effects a second while firing, not 66 of each.
  - The RPG rocket's flight sound is started every 0.25 s instead of every tick.
  - Linked portals add the far side to a player's view only when that player can see the near side, instead of sending every portal's surroundings to everyone.
  - The saved shop list goes to a joining player in a few messages instead of one per item; the role shop mirror is sent when the client is ready.

| Convar | Default | What it does |
|---|---|---|
| `rmh_floor_weapons_per_tick` | 12 | Floor weapons spawned per tick after a reset (0 = all at once, the old way) |
| `rmh_perf_loadouts_per_tick` | 4 | Prep-phase loadouts given per tick (0 = all at once) |
| `rmh_randomat_end_all_events` | 0 | 1 = end every registered Randomat event at each prep (old way) |
| `rmh_perf_widgets` | 1 | Turns off GMod's sandbox widgets system, which TTT doesn't use; it turns back on by itself if a widget is ever created (0 = leave it on) |
| `rmh_perf_netrate` | 1 | Raise `sv_minrate` from the engine default 3500 to 100000 when `server.cfg` doesn't set it (0 = leave it) |
| `rmh_perf_multicore` (client) | 1 | Multicore rendering settings while playing (0 = restore the player's own values) |
| `rmh_perf_fastindex` | 1 | Faster `ent.field` lookups on server and clients (0 = GMod's own lookup) |
| `rmh_perf_precache` | 1 | Load TTT weapon models while players join instead of on first sight (0 = off) |
| `rmh_perf_precache_max` | 500 | Most weapon models the precache adds; it always leaves at least half of the engine's model table free |
| `rmh_perf_reset_keep` | 1 | Round reset keeps map lights, fires and ambient sounds that the map can never switch (0 = re-create everything) |
| `rmh_perf_parallel_send` | 1 | Multi-threaded network sending (`sv_parallel_sendsnapshot`) during rounds only, off whenever it's unsafe (0 = put back the `server.cfg` value) |

**Your own balance overrides:** create `garrysmod/data/rmhttt/balance.json`, for example:
```json
{ "weapon_ttt_awp": { "credits": 2, "LimitedStock": true }, "ttt_weapon_rpg": { "Primary": { "DefaultClip": 2 } } }
```
`rmh_balance_dump` prints the current values.

---

## Balance changes

Prices follow modern TTT2 servers: about one credit per guaranteed kill, and items that can decide a round
are one per round. **[BALANCE.md](BALANCE.md)** lists every weapon with its numbers, time-to-kill, verdict
(weak / fine / overpowered), its use, and how to tune it. Summary:

| Item | Change | Why |
|---|---|---|
| Peacekeeper, Kamehameha, Weeping Angel, Blue Firework | 2 credits | Each can kill two or more players |
| Slow-Mo Gun | back to 1 credit | One kill, like the 1-credit AWP or knife |
| M2 Flamethrower | 2 credits, one per round, now in slot 7 | About 150 damage per second plus fire. In the rifle slot it couldn't be bought while you carried a rifle |
| Banana Bomb | 2 credits, one per round | 15 sub-bombs × 90 blast damage |
| RPG | 2 rockets (was 3) | Each rocket can kill a group |
| Taser | one per round, 6 s paralysis (was 10) | Three 10 s stuns meant three free kills |
| Super Discombobulator | one per round, push 650 (was 3000) | Launched a whole group to a lethal fall |
| Grav Nade | one per round, 6 s (was 10) | Groups helpless for 10 s, buyable without limit |
| Boogie Bomb | one per round, now in slot 8 | In the grenade slot it couldn't be bought while you carried a floor grenade |
| Spartan Kick | 3 kicks, one per round | Unlimited instant kills |
| Heimlich Maneuver (new) | traitor shop, 1 credit, one per round, one use; 10 s (was 20), then the victim explodes (up to 50 damage to others within 200 units, not the attacker); both players can be hurt while it lasts; can also come out of the detective's T-Suitcase | The first version made both players untouchable for 20 s, only halved the victim's health and could be used again and again |
| Chicken, Eagleflight, Headcrab Launcher, M4 SLAM | one per round | Kill items with unlimited stock |
| Genji's Katana | 42–70 per slash (was 60–100), 1.3× speed (was 1.75×), one per round | |
| Melon Launcher | blast 150 dmg / 250 radius (was 120 / 150) | Weak: it only killed within about 25 units |
| Cannibalism | heals 50 (was 30) | Weak |
| Minifier | keeps 75 % health (was 50 %); the camera now shrinks with you (eye height halved, standing and crouched) | A downgrade: the smaller hitbox didn't make up for the lost health, and you still saw from full height |
| Prop Disguiser | 20 s disguise, 20 s cooldown (was 10 / 30) | Too short to hide |
| Mimic Spawner | 12–30 mimics (was 1–60) | A lottery between a wasted credit and a map-wide swarm |
| Jihad Bomb (new, traitor) | 1 credit, one per round, its own slot (key 9, blocks no other item); 2 s beeping countdown, 250 damage falling off to 0 at 400 units, walls block it | Based on Zaratusa's Jihad Bomb, whose extra 125 damage reached through walls to everyone within 550 units. Killing the bomber during the countdown stops it |
| Grappling Hook (new, traitor and detective) | 1 credit, one per round, slot 7 | Based on Nesjob's Grapple Hook, which sat in the primary-weapon slot. Predicted movement (no stutter), the rope snaps when blocked, no fall damage while on it |

Balanced damage, fire-rate, clip and spread values were undone when the first round started, because TTT Weapon Stats Changer wrote its own defaults back. It now applies only the `<class>_damage` and similar convars you actually change.

Features that were broken and now work as their authors intended:
- Blue Bull gives its 1.2× speed boost.
- The Riot Shield charge works (up to 4× speed, knocks people down); convar `riotshield_chargeSpeedMultMax`.
- Clutterbomb rare events work, when their convar is on.
- Every player gets the cosmetic cigarette in slot 9.

---

## Main fixes

**Shop and buying**
- Bought items no longer pull themselves out; this came from Town of Terror's buy command.
- The server now checks what each role can buy. Before, anyone could buy any weapon, even dead players.
- Add-ons can react to purchases again, which fixes the RPG's ammo, Blue Bull and some Randomat events.
- Each item charges its real credit price.
- The Traitorfier refunded every non-traitor purchase; fixed.
- The shop always shows every item, in a resizable window, and the Simplified Shop Icons are used.

**Roles (Town of Terror)**
- Traitor-team roles work everywhere: traitor chat, voice, C4, traitor buttons, radar, the scoreboard and win checks.
- Body searches no longer leak roles.
- Phoenix and Jester respawns are safe across rounds.
- The Serial Killer and Infected no longer block other speed changes.

**Security**
- An admin could run any console command through ToT's config menu (for example, change `rcon_password`), and any player could read the map configs. Both are closed.
- The ToT shop editor wiped a role's normal shop on the first "Add".

**Weapons and items:** about 55 addons audited. Fixes include:
- Weeping Angel and Portal entities that failed to load.
- Blue Bull failing to load, and the Riot Shield erroring.
- Taser leftovers carrying into the next round, and Dead Ringer bodies that never showed as found.
- DeathFaker bodies that leaked the buyer's identity.
- Explosive Corpse giving credit to the wrong player.
- Kamehameha could be fired forever.
- Global timer collisions in Spartan Kick, painkillers and others.
- The BeeNade addon contained a join message that broadcast a slur; it is removed.

**Systems**
- Doors broke in one shot from round 2 on.
- Floor weapon spawn points crept upward every round.
- The round-end slow-motion could get stuck.
- Hit numbers revealed Jesters.
- Health Regen overwrote Phoenix respawn health, and its menu could not save on a dedicated server.
- MapVote/RTV: vote spam, starting with 0 votes, and votes that couldn't be reopened.
- Fewer per-frame allocations and full entity scans, for better FPS and server tick.

- **Third-person animations.** Your own crowbar swing and shove (and other weapons that only animate on the server) now play on your model when you see yourself in third person; before, the engine sent the swing to everyone but you. Player models that lack the animations for a hold type (some Workshop models) fall back to the standard pose instead of T-posing or standing frozen.

**Sound**
- Music and jingles follow the Music volume (see For players); the SlowMotion Gun song no longer plays twice for the shooter.
- Sounds that never played (files missing from the pack) now use fitting HL2 sounds: Double Barrel shot, Genji's katana hit, Infected claw, acid sac, Portal Gun carry sounds, Invisibility Cloak, smoke grenade match.
- Sounds heard across the whole map that shouldn't be (Blue Firework, Peacekeeper's High Noon shot, Portal Gun, RPG, Fortnite building, Clutterbomb, Randomat explosions with a squeaky 400% pitch) now carry a normal distance.
- The Kamehameha shouts come from the shooter instead of every player's ears, and its beam no longer stacks 50 copies of the explosion sound.
- Laugh Track Randomat played every sound 3 times at once (clipping); the Deadtector's scan hum never stopped; two clipping sound files were turned down.

**Randomat:** see below.

---

## Randomat

Randomat 2.0 was written for Custom Roles. RMH TTT adds a compatibility layer, so it runs on Town of Terror without errors.

- **Role mapping:**
  - The Custom Roles role lists (traitor, innocent, jester and the rest) are worked out live from the ToT roles.
  - Roles that ToT doesn't have read as "missing", so events that need them simply don't run.
  - Similar roles stand in: Killer → Serial Killer, Phantom → Phoenix, Zombie → Infected.
- **Events that need roles you don't have are switched off automatically.** For example: Clown, Drunk, Old Man, Assassin, Loot Goblin, Informant.
- **Events adapted to RMH TTT:**
  - Glitch and Betrayed use the new Glitch role.
  - Upgrade uses the Mercenary.
  - Two Eggs Scrambled uses the Swapper.
  - Olympic Sprint and Run For Your Life use RMH Sprint.
  - Grave and Romero use the Infected.
- **New event, "Heimlich for Everyone"** (`heimlich`): every living player gets a one-use Heimlich Maneuver, whatever their role. Players respawned during the event get one too; players whose slot 8 is already taken are told they didn't get one.
- **New event, "Sheriff Roulette"** (`sheriffroulette`): every living player gets the Sheriff's one-bullet revolver. Innocent-team players play by the Sheriff's rules (kill a traitor or killer and the bullet comes back, kill an innocent and you die; `ttt_sheriff_reward` / `_misfire` / `_neutral_misfire` apply). Traitors, killers and neutrals get one free kill with no refills. Real Sheriffs keep their own revolver. One revolver per player per event.
- **New event, "Katana Only"** (`katanaonly`): every gun and grenade is taken away and everyone gets Genji's Katana. Role tools, the magneto-stick and hands stay, floor guns can't be picked up and only passive items can be bought. When it ends, the handed-out katanas are taken back (players who had bought one keep it) and everyone gets the crowbar back.
- **Security fixes:** several event menus could be abused by any player sending network messages:
  - "Choose" let anyone start any event.
  - "Democracy" let anyone kill anyone.
  These now only accept the right player at the right time.
- **Admin commands:** `ttt_randomat_trigger`, `disableall` and similar now need admin (or `RMHTTT.Configure`).
- **Reliability:**
  - Leaking timers and hooks are cleaned up (ragdoll, faceplant, cakes and about 40 more).
  - Delayed events no longer fire in the next round.
  - An event that errors ends cleanly instead of breaking the round.
- **Look:** Randomat messages and event windows use the RMH theme.

---

## Credits

RMH TTT is built from 102 Workshop addons by 57 authors (plus Nesjob's Grapple Hook, which inspired the Grappling Hook; none of its files are used). The original code, models, materials and sounds belong to them; RMH TTT adds the fixes, balance changes, 14 new roles and the new interface.
- In game: `!rmh` → **Credits** lists every addon and author, with buttons that open the Workshop page and the author's profile.
- On the Workshop: `rmh_ttt_workshop_description.txt` lists them all.
- Keep the item **Unlisted**. If an author asks you to take their work out, tell me and I'll remove it from the pack.

The M9K guns are Bob's M9K packs as ported to TTT by BocciardoLight (TTT M9K Weapons) and Snugzz (TTT M9K Assault Rifles / Heavy Weapons / Small Arms). Their player-model arms come from Риджи's "Support C_hands for M9K".

The 14 role icons and RMH Sprint are original work.

---

## Not tested in a real game client yet

Everything was tested on a dedicated server with bots:
- loading with no errors;
- buying every item for every shop role;
- every new role's ability;
- role selection over 300 rounds;
- every Randomat event triggered one after another (183 ran, 53 correctly switched off);
- several full rounds with random roles, combat and automatic Randomat;
- round restarts and skin migration.

The UI also passed offline mock tests. Things that need a real player to check:
- How the new HUD, shop, scoreboard, round report, map vote and death panel look and feel.
- That the role icons render.
- Footprint direction, Impostor fog on different maps, and knife and tablet prediction.
- The Heimlich Maneuver's pose, hip thrust and camera on different player models. Its server logic (grab, damage through the ragdolls, the explosion, early endings) was run against a mock of the game's API, not in the engine.
- The M9K guns' first-person arms and iron sights. On the server every one of the 86 guns loads its arms model, sounds and icon, fires and reloads without errors.
- **Not run in the engine at all yet:** the damage log, role cards, pings, the Sheriff Roulette and Katana Only events, the Jihad Bomb and the Grappling Hook. They passed a Lua 5.1 syntax check and luacheck, and the damage log's server side (recording, merging hits, push credit, hidden roles, who may read it) was run against a mock of the game's API, including sending the log only when it changed. Worth checking first on a test server: the grapple's feel (reel speed, swinging, the rope and hook drawing), the Jihad Bomb's view model and blast, the ping markers, the Roles page layout and search at different resolutions, and the damage log in the scoreboard.

If something looks wrong, the old interface is one command away: `tot_setskin default` (or `!rmh` → Skins).
