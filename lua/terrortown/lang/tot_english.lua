-- Town of Terror - English Language Strings: adds to TTT's existing table, doesn't replace it

local L = LANG.GetUnsafeLanguageTable() or LANG.CreateLanguage("English")

-- innocent/detective/traitor popups match the base gamemode's own text exactly - written out here too so every role's text lives in one place
L.info_popup_innocent = [[You are an innocent Terrorist! But there are traitors around...
Who can you trust, and who is out to fill you with bullets?

Watch your back and work with your comrades to get out of this alive!]]

L.info_popup_traitor_alone = [[You are a TRAITOR! You have no fellow traitors this round.

Kill all others to win!

Press {menukey} to receive your special equipment!]]

L.info_popup_traitor = [[You are a TRAITOR! Work with fellow traitors to kill all others.
But take care, or your treason may be discovered...

These are your comrades:
{traitorlist}

Press {menukey} to receive your special equipment!]]

L.hilite_win_bees = "BEES WIN!"
L.win_bees = "The bees have won!"

L.knife_name = "Knife"
L.knife_desc = "A quiet, deadly blade."
L.sk_crowbar_name = "Throwable Crowbar"
L.sk_crowbar_desc = "A crowbar you can throw at your victims."

L.hilite_win_serialkiller = "THE SK HAS KILLED EVERYONE!"
L.win_serialkiller = "The Serial Killer has won!"

-- reworded since vanilla's "traitor killed N people" awards assume every victim was a plain innocent
L.aw_nkt1_text = "managed to get a single kill. Sweet!"
L.aw_nkt3_text = "ended three lives of terrorism today."
L.aw_nkt4_text = "eats terrorists for dinner. A dinner of {num} courses."

L.aw_all_generic_title = "Deadliest Among Equals"
L.aw_all_generic_text = "was responsible for every kill made this round."

L.info_popup_serialkiller = [[It's you vs everyone else! You need to use your knife to kill them all to win.

Guns with the Serial Killer don't do a lot of damage - rely on items in your shop and your knife.]]

L.aw_nksk1_title = "First Cut"
L.aw_nksk1_text = "made their first kill alone."
L.aw_nksk2_title = "Double Homicide"
L.aw_nksk2_text = "claimed {num} victims."
L.aw_nksk3_title = "Triple Threat"
L.aw_nksk3_text = "claimed {num} victims."
L.aw_nksk4_title = "Serial Killer"
L.aw_nksk4_text = "racked up {num} kills, living up to the name."
L.aw_nksk5_title = "Mass Murderer"
L.aw_nksk5_text = "left {num} bodies in their wake."

L.aw_sk_slayer_title = "Killer of Killers"
L.aw_sk_slayer_text = "put an end to the Serial Killer."
L.aw_sk_survived_title = "Slipped Away"
L.aw_sk_survived_text = "survived the round as the Serial Killer."

L.aw_snatcher_exposed_title = "Exposed the Snatcher"
L.aw_snatcher_exposed_text = "landed the final blow against the Infected."
L.aw_infected_hunter_title = "Infected Hunter"
L.aw_infected_hunter_text = "hunted down {num} Infected."
L.aw_infected_survived_title = "Undetected"
L.aw_infected_survived_text = "survived the round, still Infected."

L.aw_phoenix_killer_title = "Ashes to Ashes"
L.aw_phoenix_killer_text = "made sure the Phoenix stayed down for good."
L.aw_phoenix_untouchable_title = "Untouchable"
L.aw_phoenix_untouchable_text = "survived the whole round without ever dying, still holding both lives."
L.aw_phoenix_cheated_death_title = "Cheated Death"
L.aw_phoenix_cheated_death_text = "died, rose again, and survived to the end."

L.aw_survivalist_survived_title = "Prepared for Anything"
L.aw_survivalist_survived_text = "survived the round as the Survivalist."

L.info_popup_phoenix = [[You are a Phoenix! You have the power to come back to life once after you die.

You are on the Innocent team. Help find and eliminate the Traitors - and if you're killed, you'll rise again to keep fighting.]]

L.info_popup_jester = [[You are a Jester! You hate your life and want to die, but you do no damage so you must be killed by someone else.]]

-- Jester wins by dying, so the generic "survived" auto-text would be backwards - override it
L.hilite_win_jester = "THE JESTER WAS KILLED!"
L.win_jester = "The Jester has won!"

L.aw_jester_fooled_title = "Played Yourself"
L.aw_jester_fooled_text = "fell for the Jester's trick and killed them, ending the round."

L.infected = "Infected"

L.win_infected = "The Infected consumed everyone!"
L.hilite_win_infected = "THE INFECTED CONSUMED EVERYONE!"

L.info_popup_infected = [[You are {role}! Press {menukey} to select abilities.

Deal melee damage to convert non-infected players into Infected.
Eliminate everyone who isn't Infected to win.]]

L.search_role_inf = "They were Infected!"
L.body_found_inf = "They were Infected!"
-- RMH: corpse search/confirm now use the full role name (3-letter keys collided, e.g. Impostor vs Infected)
L.search_role_infected = "They were Infected!"
L.body_found_infected = "They were Infected!"

L.infected_spread = "Infect others by dealing damage to them."
L.infected_converted = "You have been infected!"

L.target_infected = "Infected"
L.desc_infected = "Spread the infection"
L.score_inf = "INF"

L.aw_fst_team_title = "Infighting"
L.aw_fst_team_text = "turned on one of their own first."
L.aw_fst_inf_title = "First Blood"
L.aw_fst_inf_text = "Infected drew first blood"
L.aw_fst_generic_title = "First Blood"
L.aw_fst_generic_text = "drew first blood"
L.aw_all_inf_title = "Total Infection"
L.aw_all_inf_text = "infected and killed everyone."

L.aw_nkinf1_title = "Patient Zero"
L.aw_nkinf1_text = "spread the infection to their first victim."
L.aw_nkinf2_title = "Outbreak"
L.aw_nkinf2_text = "infected and killed {num} people."
L.aw_nkinf3_title = "Epidemic"
L.aw_nkinf3_text = "spread the infection to {num} victims."
L.aw_nkinf4_title = "Plague"
L.aw_nkinf4_text = "caused a plague, killing {num} people."
L.aw_nkinf5_title = "Pandemic"
L.aw_nkinf5_text = "created a pandemic with {num} deaths."

L.survivalist = "Survivalist"

L.info_popup_survivalist = [[You are a {role}! Press {menukey} to buy equipment.

You are on the Innocent team.
Help find and eliminate the Traitors.]]

L.search_role_sur = "They were a Survivalist."
L.body_found_sur = "They were a Survivalist."
L.search_role_survivalist = "They were a Survivalist."
L.body_found_survivalist = "They were a Survivalist."

L.target_survivalist = "Survivalist"
L.desc_survivalist = "Innocent with survival skills"
L.score_sur = "SURV"

L.credit_tr = "You gained 1 equipment credit for killing a Traitor."

L.aw_fal5_title = "Epic Fail"
L.aw_fal5_text = "really sucked at this."

-- repurposed as enemy kills / team kills for any role, since vanilla's Innocent/Traitor kill columns don't hold up with a 3rd team
L.col_kills1 = "Enemy Kills"
L.col_kills2 = "Team Kills"

L.shop_edit_title = "Weapon Shop Editor"
L.shop_edit_select_role = "SELECT ROLE:"
L.shop_edit_choose_role = "Select a role to edit..."
L.shop_edit_select_wep = "Select a weapon"
L.shop_edit_add = "ADD TO SHOP"
L.shop_edit_remove = "REMOVE FROM SHOP"
L.shop_edit_status_help = "Select a role to see status"
L.shop_edit_status_custom = "STATUS: CUSTOM (In JSON)"
L.shop_edit_status_native = "STATUS: NATIVE (Hardcoded)"
L.shop_edit_status_none = "STATUS: NOT IN SHOP"
L.shop_edit_item_type = "Item"
L.shop_edit_type_secondary = "Secondary Weapon"
L.shop_edit_type_primary = "Primary Weapon"
L.shop_edit_type_grenade = "Grenade"
L.shop_edit_type_equip = "Equipment"
L.shop_edit_no_desc = "No description available."

-- RMH: traitor-team roles (Hypnotist, Impostor, Vampire, Janitor). They win with the Traitors, so no win strings.
L.info_popup_hypnotist = [[You are a HYPNOTIST! You are on the Traitor team.

Your Brain Brush can revive ONE dead player as a Traitor:
hold left click on their body.

Press {menukey} to receive your special equipment!]]
L.search_role_hypnotist = "They were a Hypnotist!"
L.body_found_hypnotist = "They were a Hypnotist!"

L.info_popup_impostor = [[You are an IMPOSTOR! You are on the Traitor team, but you have no shop.

Your Impostor Knife kills instantly and silently from behind or on wounded targets (then needs to recharge).
Your Sabotage Tablet places vents (left click) - traitors standing on a vent press E to travel to the next one,
crouch + E for the previous one - and sabotages the lights or comms once per round (right click, R to switch).]]
L.search_role_impostor = "They were an Impostor!"
L.body_found_impostor = "They were an Impostor!"

L.info_popup_vampire = [[You are a VAMPIRE! You are on the Traitor team.

Hold E on a body to drink it: you heal and the body (with its DNA) disappears.
Go too long without feeding and your bloodlust will slowly drain your health.

Press {menukey} to receive your special equipment!]]
L.search_role_vampire = "They were a Vampire!"
L.body_found_vampire = "They were a Vampire!"

L.info_popup_janitor = [[You are a JANITOR! You are on the Traitor team.

Hold E on a body to clean it up: the body and its DNA disappear without a trace.
You only have a few cleaning charges.

Press {menukey} to receive your special equipment!]]
L.search_role_janitor = "They were a Janitor!"
L.body_found_janitor = "They were a Janitor!"
