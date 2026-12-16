-- Town of Terror - Awards Override (CLIENT)

if not CLIENT then return end

local T = function(s) return LANG and LANG.GetTranslation(s) or s end
local PT = function(s, p) return LANG and LANG.GetParamTranslation(s, p) or s end

local function FindHighest(tbl)
	local m_num, m_id = 0, nil
	for id, num in pairs(tbl) do
		if num > m_num then m_id, m_num = id, num end
	end
	return m_id, m_num
end

-- RMH: per-player role names from the latest EVENT_SELECTED (sv_tot_scoring adds e.roles); innocent-side roles
-- such as Phoenix and Survivalist are scored as "innocent", so their awards cannot use the scoring team.
local function RoleNames(events)
	local list
	for i = 1, #events do
		local e = events[i]
		if e.id == EVENT_SELECTED and istable(e.roles) then list = e.roles end
	end
	local out = {}
	for _, v in ipairs(list or {}) do
		local d = GetTOTRole and GetTOTRole(tonumber(v.r) or -1)
		if d and v.s then out[tostring(v.s)] = d.name_lower end
	end
	return out
end

local function RoleNameOf(events, sid64)
	return RoleNames(events)[tostring(sid64)]
end

-- team_ids plus one group per custom role name that is not a scoring team of its own
local function WithRoleGroups(events, team_ids)
	local out = table.Copy(team_ids or {})
	for sid64, name in pairs(RoleNames(events)) do
		if not (team_ids and team_ids[name]) then
			out[name] = out[name] or {}
			table.insert(out[name], sid64)
		end
	end
	return out
end

local function TeamOf(scores, sid64)
	return scores[sid64] and scores[sid64].team or "innocent"
end

local function TotalKills(s)
	local total = 0
	for _, count in pairs(s.kills) do total = total + count end
	return total
end

local function is_dmg(dmg_t, bit) return util.BitSet(tonumber(dmg_t), bit) end

-- vanilla awards below are team-agnostic (weapon/damage-type only) - dropped when AWARDS got replaced, not because they broke

local function FirstSuicide_TOT(events, scores, players, team_ids)
	local fs, fnum = nil, 0
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.att.sid64 == e.vic.sid64 then
			fnum = fnum + 1
			if fs == nil then fs = e end
		end
	end
	if not fs then return nil end

	local award = {nick = fs.att.ni}
	if not award.nick then return nil end
	if fnum > 1 then
		award.title, award.text = T("aw_sui1_title"), T("aw_sui1_text")
	else
		award.title, award.text = T("aw_sui2_title"), T("aw_sui2_text")
	end
	award.priority = fnum
	return award
end

local function ExplosiveGrant_TOT(events, scores, players, team_ids)
	local bombers = {}
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and is_dmg(e.dmg.t, DMG_BLAST) then
			bombers[e.att.sid64] = (bombers[e.att.sid64] or 0) + 1
		end
	end

	for sid64, num in pairs(bombers) do
		if num > 2 then
			local nick = players[sid64]
			if not nick then return nil end
			return {nick = nick, title = T("aw_exp1_title"), text = PT("aw_exp1_text", {num = num}), priority = 10 + num}
		end
	end
end

local function ExplodedSelf_TOT(events, scores, players, team_ids)
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and is_dmg(e.dmg.t, DMG_BLAST) and e.att.sid64 == e.vic.sid64 then
			return {title = T("aw_exp2_title"), text = T("aw_exp2_text"), nick = e.vic.ni, priority = math.random(1, 4)}
		end
	end
end

local function FallDeath_TOT(events, scores, players, team_ids)
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and is_dmg(e.dmg.t, DMG_FALL) then
			if e.att.ni ~= "" then
				return {title = T("aw_fal1_title"), nick = e.att.ni, text = T("aw_fal1_text"), priority = math.random(7, 15)}
			else
				return {title = T("aw_fal2_title"), nick = e.vic.ni, text = T("aw_fal2_text"), priority = math.random(1, 5)}
			end
		end
	end
end

local function FallKill_TOT(events, scores, players, team_ids)
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and is_dmg(e.dmg.t, DMG_CRUSH) and is_dmg(e.dmg.t, DMG_PHYSGUN) then
			if e.att.ni ~= "" then
				return {title = T("aw_fal3_title"), nick = e.att.ni, text = T("aw_fal3_text"), priority = math.random(10, 15)}
			end
		end
	end
end

local function Headshots_TOT(events, scores, players, team_ids)
	local hs = {}
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.dmg.h and is_dmg(e.dmg.t, DMG_BULLET) then
			hs[e.att.sid64] = (hs[e.att.sid64] or 0) + 1
		end
	end
	if table.IsEmpty(hs) then return nil end

	local m_id, m_num = FindHighest(hs)
	if not m_id then return nil end
	local nick = players[m_id]
	if not nick then return nil end

	local award = {nick = nick, priority = m_num / 2}
	if m_num > 1 and m_num < 4 then
		award.title, award.text = T("aw_hed1_title"), PT("aw_hed1_text", {num = m_num})
	elseif m_num >= 4 and m_num < 6 then
		award.title, award.text = T("aw_hed2_title"), PT("aw_hed2_text", {num = m_num})
	elseif m_num >= 6 then
		award.title, award.text, award.priority = T("aw_hed3_title"), PT("aw_hed3_text", {num = m_num}), m_num + 5
	else
		return nil
	end
	return award
end

local function UsedAmmoMost(events, ammotype)
	local user = {}
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.dmg.g == ammotype then
			user[e.att.sid64] = (user[e.att.sid64] or 0) + 1
		end
	end
	if table.IsEmpty(user) then return nil end

	local m_id, m_num = FindHighest(user)
	if not m_id then return nil end
	return {sid64 = m_id, kills = m_num}
end

local function WeaponUserAward(events, players, ammotype, prefix, min_for_tier2, tier2_extra_priority)
	local most = UsedAmmoMost(events, ammotype)
	if not most then return nil end
	local nick = players[most.sid64]
	if not nick then return nil end

	local kills = most.kills
	local award = {nick = nick, priority = kills}
	if kills > 1 and kills < min_for_tier2 then
		award.title, award.text = T(prefix .. "1_title"), PT(prefix .. "1_text", {num = kills})
	elseif kills >= min_for_tier2 then
		award.title, award.text = T(prefix .. "2_title"), PT(prefix .. "2_text", {num = kills})
		if tier2_extra_priority then award.priority = award.priority + tier2_extra_priority end
	else
		return nil
	end
	return award
end

local function PistolUser_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_PISTOL, "aw_pst", 4, 5) end
local function ShotgunUser_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_SHOTGUN, "aw_sgn", 4) end
local function RifleUser_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_RIFLE, "aw_rfl", 4) end
local function DeagleUser_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_DEAGLE, "aw_dgl", 4, 4) end
local function MAC10User_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_MAC10, "aw_mac", 4) end
local function SilencedPistolUser_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_SIPISTOL, "aw_sip", 3) end
local function FlareUser_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_FLARE, "aw_flg", 3) end
local function M249User_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_M249, "aw_hug", 4) end
local function M16User_TOT(events, scores, players, team_ids) return WeaponUserAward(events, players, AMMO_M16, "aw_msx", 4) end

local function CrowbarUser_TOT(events, scores, players, team_ids)
	local most = UsedAmmoMost(events, AMMO_CROWBAR)
	if not most then return nil end
	local nick = players[most.sid64]
	if not nick then return nil end

	local kills = most.kills
	local award = {nick = nick, priority = kills + math.random(0, 4)}
	if kills > 1 and kills < 3 then
		award.title, award.text = T("aw_cbr1_title"), PT("aw_cbr1_text", {num = kills})
	elseif kills >= 3 then
		award.title, award.text, award.priority = T("aw_cbr2_title"), PT("aw_cbr2_text", {num = kills}), kills + math.random(5, 10)
	else
		return nil
	end
	return award
end

local function Burner_TOT(events, scores, players, team_ids)
	local brn = {}
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and is_dmg(e.dmg.t, DMG_BURN) then
			brn[e.att.sid64] = (brn[e.att.sid64] or 0) + 1
		end
	end
	if table.IsEmpty(brn) then return nil end

	local m_id, m_num = FindHighest(brn)
	if not m_id then return nil end
	local nick = players[m_id]
	if not nick then return nil end

	local award = {nick = nick, priority = m_num * 2}
	if m_num > 1 and m_num < 4 then
		award.title, award.text = T("aw_brn1_title"), T("aw_brn1_text")
	elseif m_num >= 4 and m_num < 7 then
		award.title, award.text = T("aw_brn2_title"), T("aw_brn2_text")
	elseif m_num >= 7 then
		award.title, award.text, award.priority = T("aw_brn3_title"), T("aw_brn3_text"), m_num + math.random(0, 4)
	else
		return nil
	end
	return award
end

local function Coroner_TOT(events, scores, players, team_ids)
	local finders = {}
	for _, e in pairs(events) do
		if e.id == EVENT_BODYFOUND then finders[e.sid64] = (finders[e.sid64] or 0) + 1 end
	end
	if table.IsEmpty(finders) then return nil end

	local m_id, m_num = FindHighest(finders)
	if not m_id then return nil end
	local nick = players[m_id]
	if not nick then return nil end

	local award = {nick = nick, priority = m_num}
	if m_num > 2 and m_num < 6 then
		award.title, award.text = T("aw_fnd1_title"), PT("aw_fnd1_text", {num = m_num})
	elseif m_num >= 6 and m_num < 10 then
		award.title, award.text = T("aw_fnd2_title"), PT("aw_fnd2_text", {num = m_num})
	elseif m_num >= 10 then
		award.title, award.text, award.priority = T("aw_fnd3_title"), PT("aw_fnd3_text", {num = m_num}), m_num + math.random(0, 4)
	else
		return nil
	end
	return award
end

local function CreditFound_TOT(events, scores, players, team_ids)
	local finders = {}
	for _, e in pairs(events) do
		if e.id == EVENT_CREDITFOUND then finders[e.sid64] = (finders[e.sid64] or 0) + e.cr end
	end
	if table.IsEmpty(finders) then return nil end

	local m_id, m_num = FindHighest(finders)
	if not m_id then return nil end
	local nick = players[m_id]
	if not nick then return nil end

	if m_num > 2 then
		return {nick = nick, title = T("aw_crd1_title"), text = PT("aw_crd1_text", {num = m_num}), priority = m_num + math.random(0, m_num)}
	end
end

local function FirstBlood_TOT(events, scores, players, team_ids)
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.att.sid64 ~= e.vic.sid64 and e.att.sid64 ~= -1 then
			if not e.att.ni or e.att.ni == "" then return nil end

			local att_team = TeamOf(scores, e.att.sid64)
			local vic_team = TeamOf(scores, e.vic.sid64)
			local award = {nick = e.att.ni}

			if att_team == vic_team then
				if att_team == "traitor" then
					award.title, award.text = T("aw_fst2_title"), T("aw_fst2_text")
				elseif att_team == "innocent" then
					award.title, award.text = T("aw_fst3_title"), T("aw_fst3_text")
				else
					award.title, award.text = T("aw_fst_team_title"), T("aw_fst_team_text")
				end
			elseif att_team == "traitor" and vic_team == "innocent" then
				award.title, award.text = T("aw_fst1_title"), T("aw_fst1_text")
			elseif att_team == "innocent" and vic_team == "traitor" then
				award.title, award.text = T("aw_fst4_title"), T("aw_fst4_text")
			elseif att_team == "infected" then
				award.title, award.text = T("aw_fst_inf_title"), T("aw_fst_inf_text")
			else
				award.title, award.text = T("aw_fst_generic_title"), T("aw_fst_generic_text")
			end

			award.priority = math.random(-3, math.Round(table.Count(players) / 4))
			return award
		end
	end
end

local function AllKills_TOT(events, scores, players, team_ids)
	local tr_killers = {}
	for id, s in pairs(scores) do
		if s.kills.traitor and s.kills.traitor > 0 then table.insert(tr_killers, id) end
	end
	if #tr_killers == 1 and TeamOf(scores, tr_killers[1]) ~= "traitor" then
		local killer_id = tr_killers[1]
		local killer = players[killer_id]
		if killer then
			local team = TeamOf(scores, killer_id)
			-- only plain innocent gets vanilla's "the innocent" wording - other non-traitor teams get the generic version
			local title, text = T("aw_all_generic_title"), T("aw_all_generic_text")
			if team == "innocent" then
				title, text = T("aw_all1_title"), T("aw_all1_text")
			end
			return {nick = killer, title = title, text = text, priority = math.random(0, table.Count(players))}
		end
	end

	local in_killers = {}
	for id, s in pairs(scores) do
		if s.kills.innocent and s.kills.innocent > 0 then table.insert(in_killers, id) end
	end
	if #in_killers == 1 then
		local team = TeamOf(scores, in_killers[1])
		if team ~= "innocent" then
			local killer = players[in_killers[1]]
			if killer then
				local title = team == "infected" and T("aw_all_inf_title") or T("aw_all2_title")
				local text = team == "infected" and T("aw_all_inf_text") or T("aw_all2_text")
				return {nick = killer, title = title, text = text, priority = math.random(0, table.Count(players))}
			end
		end
	end
end

local function NumKillsAward(scores, players, team, title_prefix)
	local counts = {}
	for id, s in pairs(scores) do
		if s.team == team then
			local kills = TotalKills(s)
			if kills > 0 then counts[id] = kills end
		end
	end

	local m_id, m_kills = FindHighest(counts)
	if not m_id then return nil end
	local killer = players[m_id]
	if not killer then return nil end

	local tier = m_kills >= 7 and 5 or (m_kills < 4 and m_kills or 4)
	return {
		nick = killer,
		title = T(title_prefix .. tier .. "_title"),
		text = PT(title_prefix .. tier .. "_text", {num = m_kills}),
		priority = m_kills + 2
	}
end

local function NumKills_Traitor_TOT(events, scores, players, team_ids)
	return NumKillsAward(scores, players, "traitor", "aw_nkt")
end

-- vanilla's aw_nki text says "traitors" specifically, so this only counts traitor kills, not TotalKills
local function NumKills_Inno_TOT(events, scores, players, team_ids)
	local inns = {}
	for id, s in pairs(scores) do
		if s.team == "innocent" and s.kills.traitor and s.kills.traitor > 0 then
			inns[id] = s.kills.traitor
		end
	end

	local m_id, m_kills = FindHighest(inns)
	if not m_id then return nil end
	local killer = players[m_id]
	if not killer then return nil end

	local award = {nick = killer, priority = m_kills + 3}
	if m_kills <= 3 then
		award.title, award.text = T("aw_nki" .. m_kills .. "_title"), PT("aw_nki" .. m_kills .. "_text", {num = m_kills})
	else
		award.title, award.text = T("aw_nki4_title"), PT("aw_nki4_text", {num = m_kills})
		award.priority = m_kills * 2
	end
	return award
end

local function TeamKiller_TOT(events, scores, players, team_ids)
	local team_sizes = {}
	for team, ids in pairs(team_ids) do
		team_sizes[team] = table.Count(ids)
	end

	local tker, pct = nil, 0
	for id, s in pairs(scores) do
		local kills = s.kills[s.team] or 0
		local team_size = (team_sizes[s.team] or 1) - 1

		if kills > 0 and team_size > 0 and (kills / team_size) > pct then
			pct, tker = kills / team_size, id
		end
	end

	if pct == 0 or not tker then return nil end
	local nick = players[tker]
	if not nick then return nil end

	local team = TeamOf(scores, tker)
	local kills = scores[tker].kills[team] or 0

	local award = {nick = nick, priority = kills}
	if kills == 1 then
		award.title, award.text, award.priority = T("aw_tkl1_title"), T("aw_tkl1_text"), 0
	elseif kills == 2 then
		award.title, award.text = T("aw_tkl2_title"), T("aw_tkl2_text")
	elseif kills == 3 then
		award.title, award.text = T("aw_tkl3_title"), T("aw_tkl3_text")
	elseif pct >= 1.0 then
		award.title, award.text, award.priority = T("aw_tkl4_title"), T("aw_tkl4_text"), kills + math.random(3, 6)
	elseif pct >= 0.75 and team == "innocent" then
		award.title, award.text, award.priority = T("aw_tkl5_title"), T("aw_tkl5_text"), kills + 10
	elseif pct > 0.5 then
		award.title, award.text, award.priority = T("aw_tkl6_title"), T("aw_tkl6_text"), kills + math.random(2, 7)
	elseif pct >= 0.25 then
		award.title, award.text = T("aw_tkl7_title"), T("aw_tkl7_text")
	else
		return nil
	end
	return award
end

local function KnifeUser_TOT(events, scores, players, team_ids)
	local knife_kills = {}
	for _, e in pairs(events) do
		-- infected's claw is also classified as AMMO_KNIFE internally, but they get their own award family - shouldn't also show up as a "knife man"
		if e.id == EVENT_KILL and e.dmg and e.dmg.g == AMMO_KNIFE and TeamOf(scores, e.att.sid64) ~= "infected" then
			knife_kills[e.att.sid64] = (knife_kills[e.att.sid64] or 0) + 1
		end
	end

	local most_sid64, most_kills = FindHighest(knife_kills)
	if not most_sid64 then return nil end
	local nick = players[most_sid64]
	if not nick then return nil end

	local team = TeamOf(scores, most_sid64)
	local award = {nick = nick, priority = most_kills}

	if most_kills == 1 then
		if team == "traitor" then
			award.title, award.text, award.priority = T("aw_knf1_title"), PT("aw_knf1_text", {num = 1}), 0
		else
			award.title, award.text, award.priority = T("aw_knf2_title"), PT("aw_knf2_text", {num = 1}), 5
		end
	elseif most_kills < 4 then
		award.title, award.text = T("aw_knf3_title"), PT("aw_knf3_text", {num = most_kills})
	else
		award.title, award.text = T("aw_knf4_title"), PT("aw_knf4_text", {num = most_kills})
	end
	return award
end

local function TimeOfDeath_TOT(events, scores, players, team_ids)
	local dtime, team_won
	for _, e in pairs(events) do
		if e.id == EVENT_FINISH then
			dtime = e.t
			if e.win == WIN_TRAITOR then team_won = "traitor"
			elseif e.win == WIN_INNOCENT then team_won = "innocent"
			else
				-- RMH: WIN_INFECTED never existed (always nil); map any custom win id to its role's team
				for id, rd in pairs(TOT_ROLES) do
					if type(id) == "number" and rd.win_id == e.win then team_won = rd.team_name or rd.name_lower break end
				end
			end
			break
		end
	end
	if not dtime then return nil end

	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.t > dtime - 30 then
			local vic_team = TeamOf(scores, e.vic.sid64)
			if team_won and vic_team ~= team_won then
				return {nick = e.vic.ni, title = T("aw_fal5_title"), text = T("aw_fal5_text"), priority = 2}
			end
		end
	end
end

-- calls out whoever killed the Jester on a Jester win - the generic kill awards read as congratulatory otherwise
local function JesterFooled_TOT(events, scores, players, team_ids)
	local jester_role = GetTOTRole("jester")
	if not jester_role then return nil end

	local wintype = WIN_NONE
	for i = #events, 1, -1 do
		if events[i].id == EVENT_FINISH then
			wintype = events[i].win
			break
		end
	end
	if wintype ~= jester_role.win_id then return nil end

	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.att.sid64 ~= -1 and TeamOf(scores, e.vic.sid64) == "jester" then
			return {nick = e.att.ni, title = T("aw_jester_fooled_title"), text = T("aw_jester_fooled_text"), priority = 1000}
		end
	end
end

local function SKSlayer_TOT(events, scores, players, team_ids)
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.att.sid64 ~= -1 and TeamOf(scores, e.vic.sid64) == "serialkiller" then
			return {nick = e.att.ni, title = T("aw_sk_slayer_title"), text = T("aw_sk_slayer_text"), priority = 20}
		end
	end
end

-- last Infected kill of the round - not necessarily the round-ending blow, just the final one landed
local function ExposedTheSnatcher_TOT(events, scores, players, team_ids)
	local last_kill = nil
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.att.sid64 ~= -1 and TeamOf(scores, e.vic.sid64) == "infected" then
			if not last_kill or e.t > last_kill.t then last_kill = e end
		end
	end
	if not last_kill then return nil end
	return {nick = last_kill.att.ni, title = T("aw_snatcher_exposed_title"), text = T("aw_snatcher_exposed_text"), priority = 15}
end

local function InfectedHunter_TOT(events, scores, players, team_ids)
	local hunters = {}
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and e.att.sid64 ~= -1 and TeamOf(scores, e.vic.sid64) == "infected" then
			hunters[e.att.sid64] = (hunters[e.att.sid64] or 0) + 1
		end
	end
	local m_id, m_num = FindHighest(hunters)
	if not m_id or m_num < 2 then return nil end
	local nick = players[m_id]
	if not nick then return nil end
	return {nick = nick, title = T("aw_infected_hunter_title"), text = PT("aw_infected_hunter_text", {num = m_num}), priority = m_num + 5}
end

-- a Phoenix's 2nd kill-victim appearance is their permanent death, since the 1st was the fake one
local function PhoenixKiller_TOT(events, scores, players, team_ids)
	local phoenix_kills = {}
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and RoleNameOf(events, e.vic.sid64) == "phoenix" then
			phoenix_kills[e.vic.sid64] = phoenix_kills[e.vic.sid64] or {}
			table.insert(phoenix_kills[e.vic.sid64], e)
		end
	end

	for _, kills in pairs(phoenix_kills) do
		if #kills >= 2 then
			table.SortByMember(kills, "t")
			local final_kill = kills[#kills]
			if final_kill.att.sid64 ~= -1 then
				return {nick = final_kill.att.ni, title = T("aw_phoenix_killer_title"), text = T("aw_phoenix_killer_text"), priority = 15}
			end
		end
	end
end

local function PhoenixUntouchable_TOT(events, scores, players, team_ids)
	for _, sid64 in ipairs(WithRoleGroups(events, team_ids).phoenix or {}) do
		local died = false
		for _, e in pairs(events) do
			if e.id == EVENT_KILL and e.vic.sid64 == sid64 then died = true break end
		end

		if not died then
			local ply = player.GetBySteamID64(sid64)
			if IsValid(ply) and ply:Alive() then
				return {nick = players[sid64], title = T("aw_phoenix_untouchable_title"), text = T("aw_phoenix_untouchable_text"), priority = 25}
			end
		end
	end
end

local function PhoenixCheatedDeath_TOT(events, scores, players, team_ids)
	local death_count = {}
	for _, e in pairs(events) do
		if e.id == EVENT_KILL and RoleNameOf(events, e.vic.sid64) == "phoenix" then
			death_count[e.vic.sid64] = (death_count[e.vic.sid64] or 0) + 1
		end
	end

	for sid64, count in pairs(death_count) do
		if count == 1 then
			local ply = player.GetBySteamID64(sid64)
			if IsValid(ply) and ply:Alive() then
				return {nick = players[sid64], title = T("aw_phoenix_cheated_death_title"), text = T("aw_phoenix_cheated_death_text"), priority = 15}
			end
		end
	end
end

local function RoleSurvivedAward(team_ids, role_name, title_key, text_key)
	for _, sid64 in ipairs(team_ids[role_name] or {}) do
		local ply = player.GetBySteamID64(sid64)
		if IsValid(ply) and ply:Alive() then
			return {nick = ply:Nick(), title = T(title_key), text = T(text_key), priority = 10}
		end
	end
end

local function SKSurvived_TOT(events, scores, players, team_ids)
	return RoleSurvivedAward(team_ids, "serialkiller", "aw_sk_survived_title", "aw_sk_survived_text")
end

local function InfectedSurvived_TOT(events, scores, players, team_ids)
	return RoleSurvivedAward(team_ids, "infected", "aw_infected_survived_title", "aw_infected_survived_text")
end

local function SurvivalistSurvived_TOT(events, scores, players, team_ids)
	return RoleSurvivedAward(WithRoleGroups(events, team_ids), "survivalist", "aw_survivalist_survived_title", "aw_survivalist_survived_text")
end

hook.Add("Initialize", "TOTOverrideAWARDS", function()
	timer.Simple(0, function()
		if not AWARDS then return end

		AWARDS = {
			JesterFooled_TOT,
			FirstBlood_TOT,
			AllKills_TOT,
			NumKills_Traitor_TOT,
			NumKills_Inno_TOT,
			TeamKiller_TOT,
			KnifeUser_TOT,
			TimeOfDeath_TOT,
			FirstSuicide_TOT,
			ExplosiveGrant_TOT,
			ExplodedSelf_TOT,
			FallDeath_TOT,
			FallKill_TOT,
			Headshots_TOT,
			PistolUser_TOT,
			ShotgunUser_TOT,
			RifleUser_TOT,
			DeagleUser_TOT,
			MAC10User_TOT,
			CrowbarUser_TOT,
			SilencedPistolUser_TOT,
			FlareUser_TOT,
			M249User_TOT,
			M16User_TOT,
			Burner_TOT,
			Coroner_TOT,
			CreditFound_TOT,
			SKSlayer_TOT,
			ExposedTheSnatcher_TOT,
			InfectedHunter_TOT,
			PhoenixKiller_TOT,
			PhoenixUntouchable_TOT,
			PhoenixCheatedDeath_TOT,
			SKSurvived_TOT,
			InfectedSurvived_TOT,
			SurvivalistSurvived_TOT
		}

		for role_id, role_data in pairs(TOT_ROLES) do
			if type(role_id) == "number" and role_data.scoring and role_data.scoring.award_prefix then
				local team = role_data.name_lower
				local prefix = role_data.scoring.award_prefix
				table.insert(AWARDS, function(events, scores, players, team_ids)
					return NumKillsAward(scores, players, team, prefix)
				end)
			end
		end
	end)
end)
