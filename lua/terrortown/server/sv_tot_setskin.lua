-- Town of Terror - Bulk Skin Switch (SERVER)

if not SERVER then return end

-- the server's baseline skin outside any map config group, independent of whatever tot_setskin last applied
-- RMH: defaults to the RMH skin (TOT_DEFAULT_SKIN). sv_tot_random_weapons re-applies this on every non-grouped map load,
-- so leaving it on "default" undid the skin migration in sh_tot_skins.lua.
local default_skin_cv = CreateConVar("tot_default_skin", TOT_DEFAULT_SKIN or "rmh", {FCVAR_ARCHIVE}, "The server's baseline skin outside any map config group")
if not file.Exists("rmhttt/default_skin_migrated.txt", "DATA") then
	if default_skin_cv:GetString() == "default" then default_skin_cv:SetString(TOT_DEFAULT_SKIN or "rmh") end
	if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
	file.Write("rmhttt/default_skin_migrated.txt", "tot_default_skin was migrated to the RMH skin once. Delete this file to run it again.\n")
end

-- TOT_SKIN_CONVARS push to a networked global on change, so this is a genuine single server command with no per-client push needed
function TOT_ApplySkin(skin_name)
	for _, cvar_name in ipairs(TOT_SKIN_CONVARS) do
		RunConsoleCommand(cvar_name, skin_name)
	end
end

concommand.Add("tot_setskin", function(ply, cmd, args)
	if IsValid(ply) and not ply:IsAdmin() then return end
	if not args[1] then return end

	TOT_ApplySkin(args[1])
end)

-- applies tot_default_skin immediately instead of silently waiting for the next non-grouped map load
cvars.AddChangeCallback("tot_default_skin", function(name, old, new)
	TOT_ApplySkin(new)
end, "TOT_ApplyDefaultSkinOnChange")
