-- RMH TTT - role cards: shared part. Every role has a card on the F1 menu's "Roles" page (cl_rolecards.lua):
-- what the role does, its keys and how it wins. Nothing is stored about who has read which card.

local R = RMHTTT
R.RoleCards = R.RoleCards or {}
local RC = R.RoleCards

-- older versions remembered on the server which cards had popped up for whom (sv.db, rmh_rolecards): clear it
if SERVER and sql.TableExists("rmh_rolecards") then sql.Query("DROP TABLE rmh_rolecards") end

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

