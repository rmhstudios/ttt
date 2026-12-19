-- Town of Terror - Role Icons (CLIENT) - through-wall head icons for Jester/Infected/SK targets, plus spectator prop-possession outlines

if not CLIENT then return end

CreateClientConVar("ttt_jester_show_icon", "1", true, false, "Show the Jester's icon to Traitors, Infected, and the Serial Killer (1 = show, 0 = hide)")

local mat_jester = Material("vgui/ttt/sprite_jes")
local mat_infected = Material("vgui/ttt/sprite_inf")
local mat_kill = Material("vgui/ttt/sprite_kill")

local col_jester = Color(255, 255, 255, 130)
local col_infected = Color(255, 255, 255, 130)
local col_kill = Color(255, 255, 255, 130)

local propspec_outline = Material("models/props_combine/portalball001_sheet")

-- these get populated by Infected.lua's and SerialKiller.lua's own net.Receive handlers
_G.TOT_INFECTED_TEAM = _G.TOT_INFECTED_TEAM or {}
_G.TOT_JESTER_TEAM = _G.TOT_JESTER_TEAM or {}

local cv_jester_icon -- RMH: cached (was GetConVar every frame)
hook.Add("PostDrawTranslucentRenderables", "TOTRoleIcons", function(bDepth, bSkybox)
	if bDepth or bSkybox then return end -- RMH: icons were also drawn in the skybox and depth passes
	local client = LocalPlayer()
	if not IsValid(client) or not client:IsPlayer() then return end

	cv_jester_icon = cv_jester_icon or GetConVar("ttt_jester_show_icon")
	local show_jester_icon = cv_jester_icon ~= nil and cv_jester_icon:GetBool()
	local dir = client:GetForward() * -1

	-- Traitors see the Jester
	if client:IsTraitor() and show_jester_icon then
		render.SetMaterial(mat_jester)
		for ply, _ in pairs(_G.TOT_JESTER_TEAM) do
			if IsValid(ply) and ply:Alive() and ply ~= client then
				local pos = ply:GetPos()
				pos.z = pos.z + 74
				render.DrawQuadEasy(pos, dir, 8, 8, col_jester, 180)
			end
		end
	end

	-- Infected see fellow Infected, and the Jester
	if client:GetRole() == ROLE_INFECTED then
		render.SetMaterial(mat_infected)
		for ply, _ in pairs(_G.TOT_INFECTED_TEAM) do
			if IsValid(ply) and ply:Alive() and ply:Team() ~= TEAM_SPEC and ply ~= client then
				local pos = ply:GetPos()
				pos.z = pos.z + 74
				render.DrawQuadEasy(pos, dir, 8, 8, col_infected, 180)
			end
		end

		if show_jester_icon then
			render.SetMaterial(mat_jester)
			for ply, _ in pairs(_G.TOT_JESTER_TEAM) do
				if IsValid(ply) and ply:Alive() and ply ~= client then
					local pos = ply:GetPos()
					pos.z = pos.z + 74
					render.DrawQuadEasy(pos, dir, 8, 8, col_jester, 180)
				end
			end
		end
	end

	-- Serial Killer sees every remaining target (everyone but themselves and the Jester), and the Jester
	if client:GetRole() == ROLE_SERIALKILLER then
		render.SetMaterial(mat_kill)
		for _, ply in player.Iterator() do
			if IsValid(ply) and ply:Alive() and ply:GetRole() ~= ROLE_SERIALKILLER and not _G.TOT_JESTER_TEAM[ply] and ply:Team() ~= TEAM_SPEC and ply ~= client then
				local pos = ply:GetPos()
				pos.z = pos.z + 74
				render.DrawQuadEasy(pos, dir, 8, 8, col_kill, 180)
			end
		end

		if show_jester_icon then
			render.SetMaterial(mat_jester)
			for ply, _ in pairs(_G.TOT_JESTER_TEAM) do
				if IsValid(ply) and ply:Alive() and ply ~= client then
					local pos = ply:GetPos()
					pos.z = pos.z + 74
					render.DrawQuadEasy(pos, dir, 8, 8, col_jester, 180)
				end
			end
		end
	end

	-- spectators possessing a prop get it outlined
	if client:Team() == TEAM_SPEC then
		cam.Start3D(EyePos(), EyeAngles())

		for _, ply in player.Iterator() do
			local tgt = ply:GetObserverTarget()
			if IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == ply then
				render.MaterialOverride(propspec_outline)
				render.SuppressEngineLighting(true)
				render.SetColorModulation(1, 0.5, 0)

				tgt:SetModelScale(1.05, 0)
				tgt:DrawModel()

				render.SetColorModulation(1, 1, 1)
				render.SuppressEngineLighting(false)
				render.MaterialOverride(nil)
			end
		end

		cam.End3D()
	end
end)
