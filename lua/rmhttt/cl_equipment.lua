-- RMH TTT - client side of equipment purchasing: per-player auto-switch preference + messages

CreateClientConVar("rmh_cl_buy_autoswitch", "-1", true, true,
	"Switch to a weapon right after buying it: -1 = server default, 0 = never, 1 = always", -1, 1)

hook.Add("Initialize", "RMHTTT_EquipmentLang", function()
	if not LANG then return end
	LANG.AddToLanguage("english", "rmh_buy_noroom", "You can't carry that: drop the weapon in that slot first.")
	LANG.AddToLanguage("english", "rmh_buy_nocredits", "That costs {cost} credits.")
end)
