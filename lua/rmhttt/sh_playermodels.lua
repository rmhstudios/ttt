-- RMH TTT - player model picker: shared part (settings, the list of models players can pick, who must wear what).
-- Players pick a model on the F1 menu's "Player model" page (or type !model). The server remembers the choice
-- by SteamID64 (sv.db, table rmh_playermodels), so it follows the player across restarts, maps and PCs.
-- Detectives always wear the detective uniform: when someone becomes a detective (at round start or mid-round)
-- they get it, and when they stop being one their own model comes back. See sv_playermodels.lua.
--
--   rmh_pm               1    players can pick their model (0 = everyone gets TTT's default)
--   rmh_pm_stock         0    0 = every player model on the server (Garry's Mod's own and every addon's);
--                             1 = only the stock Garry's Mod models (citizens, rebels, medics, HL2 and CS:S characters)
--   The server builds the list and sends it to every player, so everyone sees the same models: the server's.
--   rmh_pm_block         ""   comma-separated model names or paths nobody may pick (e.g. "alyx,models/player/kleiner.mdl")
--   rmh_pm_detective     models/player/elispolice/police.mdl   what detectives wear (empty = their own model)

local R = RMHTTT
R.PlayerModels = R.PlayerModels or {}
local PM = R.PlayerModels

PM.cv_enabled = R.CVar("rmh_pm", 1, "Players can pick their player model (F1 > Player model)", 0, 1)
PM.cv_midround = R.CVar("rmh_pm_midround", 0, "Player model picked while alive in a round: 0 = put on at the next spawn, 1 = right away", 0, 1)
PM.cv_stock = R.CVar("rmh_pm_stock", 0, "Player model picker: 0 = every player model on the server, 1 = stock Garry's Mod models only", 0, 1)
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

-- never pickable: look like a body or the dead (charple is the Jihad bomber's corpse; zombies pass for the
-- Infected), or like the detective's uniform.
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

-- every player model registered on this machine: player_manager's, plus the sandbox model list (some addons only
-- add to that one). Read in place, not copied (list.Get copies the whole list).
local function Options()
	return list.GetForEdit and list.GetForEdit("PlayerOptionsModel") or list.Get("PlayerOptionsModel")
end
local function Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

-- changes when a setting the list depends on changes, or an addon registers a model late
function PM.ListKey()
	return PM.cv_stock:GetString() .. "|" .. PM.cv_block:GetString() .. "|" .. PM.cv_detective:GetString() .. "|"
		.. Count(player_manager.AllValidModels()) .. "|" .. Count(Options())
end

-- the models players may pick: sorted list of {name = "male07" (lower case), label = "male07" (as registered),
-- model = "models/player/group01/male_07.mdl"}.
-- Built by the server (and sent to players, see PM.ServerList); cached until PM.ListKey() changes.
local cache, cache_key
local function Build()
	local key = PM.ListKey()
	if cache and cache_key == key then return cache end
	local stock = PM.cv_stock:GetBool()
	local block = Blocked()
	local det = PM.DetectiveModel()
	local seen, list = {}, {}
	local function Add(name, path)
		if not isstring(name) or not isstring(path) then return end
		local lname, model = string.lower(name), Norm(path)
		if (not stock or STOCK[lname]) and not NEVER[lname] and not block[lname] and not block[model] and model ~= det
			and not seen[model] and string.EndsWith(model, ".mdl") then
			seen[model] = true
			list[#list + 1] = {name = lname, label = name, model = model}
		end
	end
	for name, path in pairs(player_manager.AllValidModels()) do Add(name, path) end
	for name, path in pairs(Options()) do Add(name, path) end
	table.sort(list, function(a, b) return a.name < b.name end)
	cache, cache_key = list, key
	PM.allowed = seen
	return list
end

function PM.List()
	-- players use the server's list once it has arrived (models only the server registers are on it too)
	if CLIENT and PM.ServerList then return PM.ServerList end
	return Build()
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
