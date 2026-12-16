-- RMH TTT - Glitch (innocent team), Custom Roles for TTT style.
-- A plain innocent that traitors see as a fellow TRAITOR (scoreboard, overhead icon, round-start traitor
-- list), so traitors can never fully trust their team. The Glitch does not know who the traitors are and
-- never receives traitor team chat or voice (they are sent to real traitors only).
--
-- Implementation: after Town of Terror installs its role networking (Initialize + timer 0), the Glitch wraps
-- SendTraitorList / SendFullStateUpdate (append the Glitches to the TRAITOR role list sent to traitor clients)
-- and TellTraitorsAboutTraitors (name them in the "your fellow traitors are" message). Wrappers are idempotent
-- and re-applied on InitPostEntity through RMHTTT.AfterInit, so they stay on top of later overrides.

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2

local ROLE = {}

ROLE.name = "Glitch"
ROLE.id = 17
ROLE.color = Color(120, 200, 60)
ROLE.icon = "rmh_i_glitch"
ROLE.is_innocent_team = true
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Glitch role"},
	min_players = {default = 7, description = "Minimum players needed for a Glitch to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Glitch"},
	max = {default = 1, description = "Maximum number of Glitches"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	traitor_chat = {default = 0, description = "0=traitor team chat works normally (the Glitch just can't read it), 1=traitor team text chat is jammed while a Glitch is alive"},
}

B2.MirrorConVars(ROLE)

local NL = "glitch"

if SERVER then
	-- glitches traitors should see as traitors: every Glitch whose body hasn't been identified yet
	local function GlitchIndices()
		local ids
		for _, p in player.Iterator() do
			if p:GetRole() == ROLE.id and not p:GetNWBool("body_found", false) then
				ids = ids or {}
				ids[#ids + 1] = p:EntIndex()
			end
		end
		return ids
	end

	local function SendGlitchesTo(rf)
		if rf == nil then return end
		if istable(rf) and #rf == 0 then return end
		local ids = GlitchIndices()
		if not ids then return end
		-- same wire format as Town of Terror's SendRoleListMessage (8-bit role, 8-bit count, 7-bit indices)
		net.Start("TOT_RoleList")
		net.WriteUInt(ROLE_TRAITOR, 8)
		net.WriteUInt(#ids, 8)
		for i = 1, #ids do net.WriteUInt(ids[i] - 1, 7) end
		net.Send(rf)
	end

	local function TraitorTeam()
		local list = {}
		for _, p in player.Iterator() do
			if B2.IsTraitorTeam(p) then list[#list + 1] = p end
		end
		return list
	end

	local function AnyGlitch(alive_only)
		for _, p in player.Iterator() do
			if p:GetRole() == ROLE.id and (not alive_only or B2.IsAliveTerror(p)) then return true end
		end
		return false
	end

	local function Install()
		if not GetConVar("ttt_glitch_enabled") then return end

		if SendTraitorList and SendTraitorList ~= B2.GlitchSendTraitorList then
			local orig = SendTraitorList
			B2.GlitchSendTraitorList = function(ply_or_rf, pred)
				orig(ply_or_rf, pred)
				-- pred == nil: the full traitor list for traitor clients (not the "confirmed traitors" list)
				if pred == nil then SendGlitchesTo(ply_or_rf) end
			end
			SendTraitorList = B2.GlitchSendTraitorList
		end

		if SendFullStateUpdate and SendFullStateUpdate ~= B2.GlitchSendFullStateUpdate then
			local orig = SendFullStateUpdate
			B2.GlitchSendFullStateUpdate = function(...)
				orig(...)
				SendGlitchesTo(TraitorTeam())
			end
			SendFullStateUpdate = B2.GlitchSendFullStateUpdate
		end

		if TellTraitorsAboutTraitors and TellTraitorsAboutTraitors ~= B2.GlitchTellTraitors then
			local orig = TellTraitorsAboutTraitors
			B2.GlitchTellTraitors = function(...)
				if not AnyGlitch(false) then return orig(...) end
				local team = TraitorTeam()
				for _, p in player.Iterator() do
					if p:GetRole() == ROLE.id then team[#team + 1] = p end
				end
				for _, v in ipairs(team) do
					if B2.IsTraitorTeam(v) then
						local names = {}
						for _, o in ipairs(team) do
							if o ~= v then names[#names + 1] = o:Nick() end
						end
						if #names == 0 then
							LANG.Msg(v, "round_traitors_one")
						else
							table.sort(names) -- alphabetical, so the Glitch isn't always last
							LANG.Msg(v, "round_traitors_more", {names = table.concat(names, ", ")})
						end
					end
				end
			end
			TellTraitorsAboutTraitors = B2.GlitchTellTraitors
		end
	end

	RMHTTT.AfterInit("B2_GlitchTraitorList", Install, 0.5)

	-- traitor_chat=1: no team chat for traitors while a Glitch lives (they could test who reads it)
	ROLE.PlayerSay = function(ply, text, team_only)
		if not team_only or not B2.RoundActive() then return end
		if B2.Int(NL, "traitor_chat", 0) ~= 1 then return end
		if not (IsValid(ply) and ply:Alive() and B2.IsTraitorTeam(ply)) then return end
		if not AnyGlitch(true) then return end
		B2.Notify(ply, ROLE.color, "A Glitch is scrambling the traitor channel - team chat is down!")
		return "" -- intentional: swallow the team message
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_glitch = [[You are the GLITCH! You are on the innocent team.

To the traitors you look exactly like one of them:
they see you as a traitor on the scoreboard and in their list.
You do NOT know who they are, and you can't hear their team chat.

Play along, find the traitors and expose them!]],
	})

	local status = {{label = "Traitors see you as", value = "Traitor"}, {label = "Traitor chat", value = "can't read"}}

	ROLE.HUDPaint = function()
		if not B2.LocalIs(ROLE.id) then return end
		status[1].col = B2.RoleColor(ROLE_TRAITOR)
		B2.DrawStatus(ROLE, status)
	end
end

RegisterTOTRole(ROLE)
