-- RMH TTT - role cards: shared part. The first time a player gets a role, a card explains it (what the role does,
-- its keys and how it wins). Each player sees each role's card once, ever: what they have seen is kept only on
-- their own PC (data/rmhttt/rolecards_seen.json), never on the server. Roles are the same on every server, so a
-- card seen anywhere counts everywhere; on a new PC the cards simply show once more. Every card can be read at
-- any time on the F1 menu's "Roles" page.
--
--   rmh_rolecards  1   show role cards (0 = off)

local R = RMHTTT
R.RoleCards = R.RoleCards or {}
local RC = R.RoleCards

-- older versions also kept the list on the server (sv.db, table rmh_rolecards): clear that out
if SERVER and sql.TableExists("rmh_rolecards") then sql.Query("DROP TABLE rmh_rolecards") end

RC.cv_enabled = R.CVar("rmh_rolecards", 1, "Show each player a card explaining a role the first time they get it", 0, 1)

local VANILLA = {[0] = "innocent", [1] = "traitor", [2] = "detective"}

-- stable key of a role ("traitor", "serialkiller", "medic" ...): role ids can change between versions, names don't
function RC.Key(role)
	if not isnumber(role) then return nil end
	if role == (ROLE_INNOCENT or 0) then return "innocent" end
	if role == (ROLE_TRAITOR or 1) then return "traitor" end
	if role == (ROLE_DETECTIVE or 2) then return "detective" end
	local data = TOT_ROLES and TOT_ROLES[role]
	if data and isstring(data.name_lower) then return data.name_lower end
	return VANILLA[role]
end

function RC.ValidKey(key)
	return isstring(key) and #key > 0 and #key <= 32 and string.match(key, "^[%w_]+$") ~= nil
end
