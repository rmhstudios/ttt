local lang = LANG.GetLanguageTableReference("en")

lang["clutterbomb_help_menu"] = [[
Settings for how should the Clutterbomb behave.

There are 4 things that can happen when a Clutterbomb detonates:

1 : It spawns random junk props which create an obstruction.
2 : It spawns explosive barrels and traffic cones.
3 : It spawns a singular silly prop with a whomp noise.
4 : Most rarely of all: it spawns one or more random items normally only purchaseable from a shop.

By default, possibilities 3 and 4 are disabled. Enable the Rare Events convar to switch on these silly random chance outcomes.

All of those things can be controlled by ConVars or through here.]]

lang["label_clutter_junk_max"] = "Number of junk props spawned"
lang["help_clutter_junk_max"] = "The Clutterbomb has a 5 in 6 chance to spawn junk props. This convar controls the number of junk props to spawn."

lang["label_clutter_explo_max"] = "Number of explosive barrel props spawned"
lang["help_clutter_explo_max"] = "The Clutterbomb has a 1 in 6 chance to spawn explosive barrels. This convar controls the number of props to spawn in this instance."

lang["label_clutter_rare_events"] = "Enable rare Clutterbomb events"
lang["help_clutter_rare_events"] = "Setting this convar to 1 will give the Clutterbomb a small chance to spawn a singular silly prop or random special shop items."

lang["label_clutter_rare_events_wepcount"] = "Number of special shop items to spawn if the above rare event triggers"
lang["help_clutter_rare_events_wepcount"] = "If rare events is enabled and the Clutterbomb spawns random special shop items, this is how many of them it will spawn."

