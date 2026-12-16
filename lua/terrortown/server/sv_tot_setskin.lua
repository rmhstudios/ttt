-- Town of Terror - Bulk Skin Switch (SERVER)

if not SERVER then return end

-- the server's baseline skin outside any map config group, independent of whatever tot_setskin last applied
CreateConVar("tot_default_skin", "default", {FCVAR_ARCHIVE}, "The server's baseline skin outside any map config group")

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
