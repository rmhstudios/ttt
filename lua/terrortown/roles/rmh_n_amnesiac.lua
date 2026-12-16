-- RMH TTT - Amnesiac (neutral, no win condition of their own), Town of Salem style.
-- The first body the Amnesiac searches makes them remember: they take over that dead player's role
-- (with its loadout and starting credits). Announced to the Amnesiac only, optionally to everyone.
-- Until then the Amnesiac belongs to no team and never blocks a win.

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2

local ROLE = {}

ROLE.name = "Amnesiac"
ROLE.id = 20
ROLE.color = Color(230, 160, 110)
ROLE.icon = "rmh_n_amnesiac"
-- neither innocent team nor own team: Town of Terror's win check ignores the Amnesiac completely
ROLE.is_innocent_team = false
ROLE.is_own_team = false
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Amnesiac role"},
	min_players = {default = 6, description = "Minimum players needed for an Amnesiac to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Amnesiac"},
	max = {default = 1, description = "Maximum number of Amnesiacs"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	announce = {default = 0, description = "0=only the Amnesiac is told, 1=everyone is told an Amnesiac remembered (role hidden), 2=everyone is told the remembered role"},
}

B2.MirrorConVars(ROLE)

local NL = "amnesiac"

if SERVER then
	local function Remember(ply, role, who)
		if not (B2.IsAliveTerror(ply) and ply:GetRole() == ROLE.id and B2.RoundActive()) then return end
		B2.ChangeRole(ply, role)
		local col = B2.RoleColor(role)
		B2.Notify(ply, col, "You remember now: like " .. who .. ", you are a " .. B2.RoleName(role) .. "!", true, 6)
		local mode = B2.Int(NL, "announce", 0)
		if mode == 1 then
			B2.Notify(nil, ROLE.color, "An Amnesiac has remembered who they were.")
		elseif mode == 2 then
			B2.Notify(nil, col, "An Amnesiac has remembered they were a " .. B2.RoleName(role) .. "!")
		end
	end

	-- server-side corpse search (E on a body, covert or long range): runs before the search is shown
	ROLE.TTTCanSearchCorpse = function(ply, rag, covert, long_range, was_traitor)
		if not (IsValid(ply) and ply:GetRole() == ROLE.id and B2.IsAliveTerror(ply) and B2.RoundActive()) then return end
		if not (IsValid(rag) and rag.player_ragdoll) then return end
		local role = rag.TOTCustomRole or rag.was_role
		if role == nil or role == ROLE.id or role < 0 then return end
		if ply.rmh_amnesiac_remembering then return end
		ply.rmh_amnesiac_remembering = true
		local who = CORPSE.GetPlayerNick(rag, "the dead")
		-- next tick: let the search UI go out first, role change resends the state
		timer.Simple(0, function()
			if not IsValid(ply) then return end
			ply.rmh_amnesiac_remembering = nil
			Remember(ply, role, who)
		end)
		-- nil: never block the search
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_amnesiac = [[You are the AMNESIAC! You are neutral and belong to no team.

You forgot who you are. Search a dead body (press E on it):
you will take over that player's role - traitor, innocent
or anything else - and play on for that team.]],
	})

	local status = {{label = "Role", value = "forgotten"}, {label = "Search a body to take its role"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		status[1].col = ROLE.color
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
