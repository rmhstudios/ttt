-- RMH TTT - Tracker (innocent team), Town of Salem Tracker/Lookout style.
-- Sees the recent footprints of every other player (coloured per player, fading out). The server samples
-- positions and sends them ONLY to living Trackers (throttled). With the Tracking Dart
-- (weapon_rmh_i_tracker) the Tracker marks one player per round and sees them through walls for a while.

if engine.ActiveGamemode() ~= "terrortown" then return end

local B2 = RMHTTT.B2
local WEAPON = "weapon_rmh_i_tracker"

local ROLE = {}

ROLE.name = "Tracker"
ROLE.id = 16
ROLE.color = Color(0, 170, 170)
ROLE.icon = "rmh_i_tracker"
ROLE.is_innocent_team = true
ROLE.has_shop = false
ROLE.shop_armor = false
ROLE.shop_radar = false
ROLE.equipment = {}

ROLE.convars = {
	enabled = {default = 1, description = "Enable the Tracker role"},
	min_players = {default = 6, description = "Minimum players needed for a Tracker to spawn"},
	pct = {default = 0.10, description = "Percentage of players that should be Tracker"},
	max = {default = 1, description = "Maximum number of Trackers"},
	israndom = {default = 1, description = "0=Always spawn, 1=Random chance, 2=Never spawn"},
	chance = {default = 3, description = "Selection chance when israndom=1 (higher = lower chance)"},
	footprint_time = {default = 25, description = "Seconds a footprint stays visible to the Tracker"},
	footprint_range = {default = 1500, description = "Max distance at which the Tracker sees footprints"},
	marks = {default = 1, description = "Players the Tracker can mark per round with the Tracking Dart"},
	mark_time = {default = 20, description = "Seconds a marked player is visible through walls"},
}

B2.MirrorConVars(ROLE)

local NL = "tracker"
local STRIDE = 40 -- units between two footprints
local SAMPLE = 0.25 -- seconds between position samples
local FLUSH = 1 -- seconds between network flushes

B2.Tracker = B2.Tracker or {}
local TR = B2.Tracker
TR.Weapon = WEAPON

if SERVER then
	util.AddNetworkString("RMH_B2_TrkPrints")

	local last = {} -- [ply] = {pos, side}
	local buffer, buffer_n = {}, 0
	local next_sample, next_flush = 0, 0
	local marks = {} -- [tracker] = {target, until}
	local marks_used = {}

	local function Trackers()
		local list
		for _, p in player.Iterator() do
			if p:GetRole() == ROLE.id and B2.IsAliveTerror(p) then
				list = list or {}
				list[#list + 1] = p
			end
		end
		return list
	end

	local function Sample()
		for _, p in player.Iterator() do
			if B2.IsAliveTerror(p) and p:IsOnGround() and p:GetMoveType() == MOVETYPE_WALK then
				local pos = p:GetPos()
				local l = last[p]
				if not l then
					last[p] = {pos = pos, side = false}
				elseif pos:DistToSqr(l.pos) >= STRIDE * STRIDE then
					local dir = pos - l.pos
					l.side = not l.side
					if buffer_n < 240 then
						buffer_n = buffer_n + 1
						buffer[buffer_n] = {p:EntIndex(), pos, math.deg(math.atan2(dir.y, dir.x)), l.side}
					end
					l.pos = pos
				end
			end
		end
	end

	local function Flush(trackers)
		if buffer_n == 0 then return end
		net.Start("RMH_B2_TrkPrints")
		net.WriteUInt(buffer_n, 8)
		for i = 1, buffer_n do
			local e = buffer[i]
			net.WriteUInt(e[1], 8)
			net.WriteInt(math.Clamp(math.Round(e[2].x), -32768, 32767), 17)
			net.WriteInt(math.Clamp(math.Round(e[2].y), -32768, 32767), 17)
			net.WriteInt(math.Clamp(math.Round(e[2].z), -32768, 32767), 17)
			net.WriteUInt(math.Round((e[3] % 360) / 360 * 255), 8)
			net.WriteBool(e[4])
		end
		net.Send(trackers)
		buffer, buffer_n = {}, 0
	end

	ROLE.Think = function()
		local now = CurTime()
		if now < next_sample then return end
		next_sample = now + SAMPLE
		if not B2.RoundActive() then return end
		local trackers = Trackers()
		if not trackers then
			buffer, buffer_n = {}, 0
			return
		end
		Sample()
		if now >= next_flush then
			next_flush = now + FLUSH
			Flush(trackers)
		end
	end

	function TR.MarksLeft(ply)
		if not IsValid(ply) or ply:GetRole() ~= ROLE.id then return 0 end
		return math.max(0, B2.Int(NL, "marks", 1) - (marks_used[ply] or 0))
	end

	function TR.Mark(tracker, target)
		if not (B2.IsAliveTerror(tracker) and B2.IsAliveTerror(target)) or tracker == target then return false end
		if TR.MarksLeft(tracker) <= 0 then return false end
		marks_used[tracker] = (marks_used[tracker] or 0) + 1
		local untilT = CurTime() + B2.Num(NL, "mark_time", 20)
		marks[tracker] = {target = target, untilT = untilT}
		B2.SetPrivate(tracker, "trk_target", target)
		B2.SetPrivate(tracker, "trk_until", untilT)
		B2.SetPrivate(tracker, "trk_left", TR.MarksLeft(tracker))
		B2.Notify(tracker, ROLE.color, "You are tracking " .. target:Nick() .. ".", true, 3)
		return true
	end

	-- keep the marked player networked to the Tracker even outside their PVS, so the wallhack is accurate
	ROLE.SetupPlayerVisibility = function(ply)
		local m = marks[ply]
		if not m then return end
		if CurTime() > m.untilT or not IsValid(m.target) then
			marks[ply] = nil
			return
		end
		if m.target:Alive() then AddOriginToPVS(m.target:GetPos()) end
	end

	local function Reset()
		last = {}
		buffer, buffer_n = {}, 0
		marks = {}
		marks_used = {}
	end

	local function Equip(ply)
		if not B2.IsAliveTerror(ply) or ply:GetRole() ~= ROLE.id then return end
		if not ply:HasWeapon(WEAPON) then ply:Give(WEAPON) end
		B2.SetPrivate(ply, "trk_left", TR.MarksLeft(ply))
	end

	ROLE.PlayerLoadout = function(ply)
		if not B2.RoundActive() then return end
		Equip(ply)
	end

	ROLE.TTTPlayerRoleAssigned = function(ply, role)
		if role == ROLE.id and B2.RoundActive() then Equip(ply) end
	end

	ROLE.TTTPlayerRoleChanged = function(ply, old_role, new_role)
		if not IsValid(ply) then return end
		if new_role == ROLE.id then
			if B2.RoundActive() then Equip(ply) end
		elseif old_role == ROLE.id then
			ply:StripWeapon(WEAPON)
			marks[ply] = nil
			B2.SetPrivate(ply, "trk_target", nil)
		end
	end

	ROLE.TTTPrepareRound = Reset
	ROLE.TTTEndRound = Reset

	ROLE.PlayerDisconnected = function(ply)
		last[ply] = nil
		marks[ply] = nil
		marks_used[ply] = nil
	end
end

if CLIENT then
	B2.AddLanguage(ROLE, {
		info_popup_tracker = [[You are the TRACKER! You are on the innocent team.

You can see the footprints everyone leaves behind,
coloured per player. Follow the trail to find out who went where.

Your Tracking Dart marks one player per round:
you will see them through walls for a short time.]],
	})

	local MAX = 700
	local fp_pos, fp_time, fp_yaw, fp_idx, fp_left = {}, {}, {}, {}, {}
	local head = 0
	local colors = {}
	local fp_col = Color(255, 255, 255, 255)
	local foot_mat = Material("vgui/ttt/rmh/rmh_i_footprint")
	local UP = Vector(0, 0, 1)

	local function ColorFor(idx)
		local c = colors[idx]
		if not c then
			c = HSVToColor((idx * 67) % 360, 0.75, 1)
			colors[idx] = c
		end
		return c
	end

	local function Clear()
		fp_pos, fp_time, fp_yaw, fp_idx, fp_left = {}, {}, {}, {}, {}
		head = 0
	end

	net.Receive("RMH_B2_TrkPrints", function()
		local now = CurTime()
		for i = 1, net.ReadUInt(8) do
			local idx = net.ReadUInt(8)
			local x, y, z = net.ReadInt(17), net.ReadInt(17), net.ReadInt(17)
			local yaw = net.ReadUInt(8) / 255 * 360
			local left = net.ReadBool()
			head = head % MAX + 1
			-- side offset so left/right steps don't overlap
			local r = math.rad(yaw)
			local off = left and 5 or -5
			fp_pos[head] = Vector(x + math.sin(r) * off, y - math.cos(r) * off, z + 1.5)
			fp_time[head] = now
			fp_yaw[head] = yaw
			fp_idx[head] = idx
			fp_left[head] = left
		end
	end)

	local function IsTracker(client)
		return IsValid(client) and client:GetRole() == ROLE.id and client:Alive() and client:IsTerror() and GetRoundState() == ROUND_ACTIVE
	end

	ROLE.PostDrawTranslucentRenderables = function(depth, sky)
		if depth or sky then return end
		local client = LocalPlayer()
		if not IsTracker(client) or head == 0 then return end
		local now = CurTime()
		local life = math.max(1, B2.Num(NL, "footprint_time", 25))
		local range = B2.Num(NL, "footprint_range", 1500)
		range = range * range
		local eye = EyePos()
		local me = client:EntIndex()
		render.SetMaterial(foot_mat)
		for i = 1, MAX do
			local t = fp_time[i]
			if t then
				local age = now - t
				if age <= life and fp_idx[i] ~= me then
					local pos = fp_pos[i]
					if pos:DistToSqr(eye) <= range then
						local c = ColorFor(fp_idx[i])
						fp_col.r, fp_col.g, fp_col.b = c.r, c.g, c.b
						fp_col.a = 230 * (1 - age / life)
						render.DrawQuadEasy(pos, UP, fp_left[i] and -9 or 9, 14, fp_col, fp_yaw[i] - 180)
					end
				end
			end
		end
	end

	-- marked player: halo through walls + screen marker
	local halo_list = {}
	local function MarkTarget()
		local t = B2.GetPrivate("trk_target")
		if not (IsValid(t) and t:IsPlayer() and t:Alive()) then return nil end
		if B2.GetPrivate("trk_until", 0) < CurTime() then return nil end
		return t
	end

	ROLE.PreDrawHalos = function()
		if not IsTracker(LocalPlayer()) then return end
		local t = MarkTarget()
		if not t or t:IsDormant() then return end
		halo_list[1] = t
		halo.Add(halo_list, ROLE.color, 2, 2, 2, true, true)
	end

	local status = {{label = "Footprints"}, {label = "Darts left"}, {label = "Tracking Dart: MOUSE1 on a player"}}
	local poly = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}
	local HEAD = Vector(0, 0, 80)

	ROLE.HUDPaint = function()
		local client = LocalPlayer()
		if not IsTracker(client) then return end

		local t = MarkTarget()
		if t then
			local sp = (t:GetPos() + HEAD):ToScreen()
			if sp.visible then
				local T, UI = RMHTTT.Theme, RMHTTT.UI
				local d = math.Round(client:GetPos():Distance(t:GetPos()) * 0.01905) -- units -> metres
				draw.NoTexture()
				surface.SetDrawColor(ROLE.color)
				local s = T.S(7)
				poly[1].x, poly[1].y = sp.x, sp.y - s
				poly[2].x, poly[2].y = sp.x + s, sp.y
				poly[3].x, poly[3].y = sp.x, sp.y + s
				poly[4].x, poly[4].y = sp.x - s, sp.y
				surface.DrawPoly(poly)
				UI.Text(t:Nick() .. "  " .. d .. "m", T.Font(14, 700), sp.x, sp.y - T.S(16), ROLE.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
			end
		end

		local left = B2.GetPrivate("trk_left", B2.Int(NL, "marks", 1))
		if t then
			local rem = B2.GetPrivate("trk_until", 0) - CurTime()
			status[1].label = "Tracking " .. t:Nick()
			status[1].value = string.format("%.0fs", rem)
			status[1].frac = rem / math.max(1, B2.Num(NL, "mark_time", 20))
		else
			status[1].label = "Footprints"
			status[1].value = "visible"
			status[1].frac = nil
		end
		status[1].col = ROLE.color
		status[2].value = tostring(left)
		status[2].col = left > 0 and RMHTTT.Theme.Col("text") or RMHTTT.Theme.Bad
		B2.DrawStatus(ROLE, status)
	end

	ROLE.TTTPrepareRound = Clear
	ROLE.TTTEndRound = Clear
end

RegisterTOTRole(ROLE)
