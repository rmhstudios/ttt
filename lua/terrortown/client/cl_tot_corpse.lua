-- Town of Terror - Corpse Search (CLIENT): vanilla's TTT_RagdollSearch carries the role in 2 bits, so the server
-- sends the real role first in TOT_CorpseRole (see sv_tot_corpse.lua) and this swaps it in

if not CLIENT then return end

-- RMH: eidx -> role, filled right before the matching TTT_RagdollSearch arrives (net messages keep their order).
-- Replaces the old public NWInt("role") which let anyone read an unsearched body's role.
local pending_roles = {}

net.Receive("TOT_CorpseRole", function()
	local eidx = net.ReadUInt(16)
	pending_roles[eidx] = net.ReadUInt(8)
end)

-- cleared each round (client TTTPrepareRound) so a reused entity index can't inherit an old role
hook.Add("TTTPrepareRound", "TOTCorpseRoleReset", function() pending_roles = {} end)

function TOT_RoleIconMat(role_data)
	if role_data.icon_mat then return role_data.icon_mat end
	-- RMH: RMH roles name their icon after the file in materials/vgui/ttt/rmh/ (ROLE.icon = "rmh_i_medic")
	if role_data.icon and string.sub(role_data.icon, 1, 4) == "rmh_" then
		return "vgui/ttt/rmh/" .. role_data.icon .. ".png"
	end
	return "vgui/ttt/icon_" .. (role_data.icon or string.sub(role_data.name_lower, 1, 3))
end

hook.Add("TTTBodySearchPopulate", "TOTBodySearch", function(search, raw)
	if not search or not raw then return end

	local real_role = pending_roles[raw.eidx] or raw.role
	pending_roles[raw.eidx] = nil -- the server re-sends it with every search of a custom-role body
	-- the search result is also stored on the ragdoll for targetid; remember the real role there too
	raw.role = real_role

	local role_data = GetTOTRole(real_role)
	if not role_data then return end

	local article = string.match(role_data.name_lower, "^[aeiou]") and "an " or "a "
	search.role = {
		img = TOT_RoleIconMat(role_data),
		text = LANG.GetRawTranslation("search_role_" .. role_data.name_lower) or ("This person was " .. article .. role_data.name .. "!"),
		p = 2
	}
end)
