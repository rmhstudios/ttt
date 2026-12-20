-- RMH TTT - player model picker: shared part (settings, the list of models players can pick, who must wear what).
-- Players pick a model on the F1 menu's "Player model" page (or type !model). The server remembers the choice
-- by SteamID64 (sv.db, table rmh_playermodels), so it follows the player across restarts, maps and PCs.
-- Detectives always wear the detective uniform: when someone becomes a detective (at round start or mid-round)
-- they get it, and when they stop being one their own model comes back. See sv_playermodels.lua.
--
--   rmh_pm               1    players can pick their model (0 = everyone gets TTT's default)
--   rmh_pm_all           0    0 = the stock Garry's Mod models (citizens, rebels, medics, HL2 and CS:S characters);
--                             1 = every player model the server has registered (models from other addons too)
--   rmh_pm_block         ""   comma-separated model names or paths nobody may pick (e.g. "alyx,models/player/kleiner.mdl")
--   rmh_pm_detective     models/player/elispolice/police.mdl   what detectives wear (empty = their own model)

local R = RMHTTT
R.PlayerModels = R.PlayerModels or {}
local PM = R.PlayerModels

PM.cv_enabled = R.CVar("rmh_pm", 1, "Players can pick their player model (F1 > Player model)", 0, 1)
PM.cv_midround = R.CVar("rmh_pm_midround", 0, "Player model picked while alive in a round: 0 = put on at the next spawn, 1 = right away", 0, 1)
PM.cv_all = R.CVar("rmh_pm_all", 0, "Player model picker: 0 = stock Garry's Mod models only, 1 = every registered player model", 0, 1)
PM.cv_block = CreateConVar("rmh_pm_block", "", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
	"Player model picker: comma-separated model names or paths nobody may pick")
PM.cv_detective = CreateConVar("rmh_pm_detective", "models/player/elispolice/police.mdl", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
	"Model every detective wears (empty = their own)")

-- stock models (they ship with Garry's Mod, so every client has them), by player_manager name
local STOCK = {}
for i = 1, 18 do STOCK[string.format("male%02d", i)] = true end
for i = 1, 12 do STOCK[string.format("female%02d", i)] = true end
for i = 1, 15 do STOCK[string.format("medic%02d", i)] = true end
for i = 1, 4 do STOCK[string.format("refugee%02d", i)] = true STOCK[string.format("hostage%02d", i)] = true end
for _, n in ipairs({"alyx", "barney", "breen", "eli", "gman", "kleiner", "monk", "mossman", "mossmanarctic", "odessa",
	"magnusson", "chell", "combine", "combineprison", "combineelite", "css_arctic", "css_gasmask", "css_guerilla",
	"css_leet", "css_phoenix", "css_riot", "css_swat", "css_urban", "dod_german", "dod_american"}) do
	STOCK[n] = true
end

-- never pickable: look like a body or the dead (charple is the Jihad bomber's corpse), or like the detective's
-- uniform. rmh_pm_all doesn't lift these.
local NEVER = {charple = true, corpse = true, skeleton = true, zombie = true, zombiefast = true, zombine = true,
	police = true, policefem = true, cop = true}

local function Norm(path) return string.lower(string.gsub(tostring(path or ""), "\\", "/")) end
PM.Norm = Norm

function PM.DetectiveModel()
	local m = Norm(PM.cv_detective:GetString())
	return m ~= "" and m or nil
end

local function Blocked()
	local out = {}
	for part in string.gmatch(PM.cv_block:GetString(), "[^,]+") do
		part = Norm(string.Trim(part))
		if part ~= "" then out[part] = true end
	end
	return out
end

-- the models players may pick: sorted list of {name = "male07", model = "models/player/group01/male_07.mdl"}.
-- Cached; rebuilt when a setting it depends on changes.
local cache, cache_key
function PM.List()
	local key = PM.cv_all:GetString() .. "|" .. PM.cv_block:GetString() .. "|" .. PM.cv_detective:GetString()
	if cache and cache_key == key then return cache end
	local all = PM.cv_all:GetBool()
	local block = Blocked()
	local det = PM.DetectiveModel()
	local seen, list = {}, {}
	for name, path in pairs(player_manager.AllValidModels()) do
		local lname, model = string.lower(name), Norm(path)
		if (all or STOCK[lname]) and not NEVER[lname] and not block[lname] and not block[model] and model ~= det
			and not seen[model] and string.EndsWith(model, ".mdl") then
			seen[model] = true
			list[#list + 1] = {name = lname, model = model}
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	cache, cache_key = list, key
	PM.allowed = seen
	return list
end

function PM.Allowed(model)
	if not PM.cv_enabled:GetBool() then return false end
	PM.List()
	return PM.allowed[Norm(model)] == true
end

-- must this player wear the detective uniform right now?
function PM.IsDetective(ply)
	return IsValid(ply) and ROLE_DETECTIVE ~= nil and ply:GetRole() == ROLE_DETECTIVE and PM.DetectiveModel() ~= nil
end

-- "male07" -> "Male 07", "css_phoenix" -> "Phoenix"
function PM.Pretty(name)
	local s = string.gsub(string.gsub(name, "^css_", ""), "^dod_", "")
	s = string.gsub(s, "(%a)(%d)", "%1 %2")
	return (string.gsub(s, "^%l", string.upper))
end
