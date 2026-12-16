-- Town of Terror - Corpse Search (CLIENT): reads role from the ragdoll's NWInt, not the raw 2-bit search data (see sv_tot_corpse.lua)

if not CLIENT then return end

hook.Add("TTTBodySearchPopulate", "TOTBodySearch", function(search, raw)
	if not search or not raw then return end

	local corpse = Entity(raw.eidx)
	local real_role = raw.role
	if IsValid(corpse) then
		local nw_role = corpse:GetNWInt("role", -1)
		if nw_role ~= -1 then real_role = nw_role end
	end

	local role_data = GetTOTRole(real_role)
	if not role_data then return end

	search.role = {
		img = "vgui/ttt/icon_" .. (role_data.icon or string.sub(role_data.name_lower, 1, 3)),
		text = "This person was a " .. role_data.name .. "!",
		p = 2
	}
end)
