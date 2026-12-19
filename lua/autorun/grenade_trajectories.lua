MsgN("Loadded Grenade Trajectories by Chibill based off of VELKON GAMING's grenade trajectory code.")

-- RMH: kept as a global (other code may extend it) but the helpers below are now locals, they
-- used to leak PositionFromPhysicsParams / GetViewModelPosition / DrawDefaultThrowPath / wep / cb as globals.
grenade_list = grenade_list or {"weapon_tttbasegrenade",}

-- Utility functions

local function PositionFromPhysicsParams(P, V, G, T, A)
    -- D = Vi * t + 1/2 * a * t ^ 2
    -- RMH (performance): A (gravity * G) can be passed in; it was fetched from the engine for each of ~100 steps a frame
    A = A or G * physenv.GetGravity()
    return P + (V * T + 0.5 * A * T ^ 2)
end

--Functions being patched into the grenades

local function GetViewModelPosition(wep_self,pos, ang)
    wep_self.V_pos = pos
end

-- RMH: per-frame allocations removed (one Color + one filter table per step, up to 200 steps per frame),
-- the trace table is reused and the step doubled (100 segments max, visually identical).
local beam_col = Color(255, 40, 40)
local traj_tr_out = {}
local traj_tr = {output = traj_tr_out, filter = {}}

local function DrawDefaultThrowPath(wep_self,wep, ply)
    local enabled = GetConVar("grenade_trajectories_enabled")    
    if enabled and enabled:GetBool() and IsValid(ply) then
        if (not wep_self.V_pos) then
            return
        end

        local ang = ply:EyeAngles()
        local src = ply:EyePos() + (ang:Forward() * 8) + (ang:Right() * 10)
        local target = ply:GetEyeTraceNoCursor().HitPos
        local tang = (target-src):Angle() -- A target angle to actually throw the grenade to the crosshair instead of fowards
        -- Makes the grenade go upgwards
        if tang.p < 90 then
            tang.p = -10 + tang.p * ((90 + 10) / 90)
        else
            tang.p = 360 - tang.p
            tang.p = -10 + tang.p * -((90 + 10) / 90)
        end
        tang.p = math.Clamp(tang.p,-90,90) -- Makes the grenade not go backwards :/
        local vel = math.min(800, (90 - tang.p) * 6)
        local thr = tang:Forward() * vel + ply:GetVelocity()

        local P = wep_self.V_pos - ply:EyePos() + src
        local V = thr
        local G = 1

        render.SetColorMaterial()
        cam.Start3D(EyePos(), EyeAngles())
            local step = 0.01
            local A = G * physenv.GetGravity()
            local lastpos = PositionFromPhysicsParams(P, V, G, step, A)

            local frac = (SysTime() % 1) / 1 * 2

            local i = frac > 1 and 1 or 0
            frac = frac - math.floor(frac)
            local filter = traj_tr.filter
            filter[1], filter[2] = ply, wep
            for T = step * 2, 1, step do
                local pos = PositionFromPhysicsParams(P, V, G, T, A)
                traj_tr.start = lastpos
                traj_tr.endpos = pos
                local t = util.TraceLine(traj_tr)

                local from, to = lastpos, t.Hit and t.HitPos or pos
                local norm = to - from
                norm:Normalize()
                local len = from:Distance(to)

                i = (i + 1) % 2
                if (i == 0) then
                    render.DrawBeam(from, from + norm * (frac * len), 0.2, 0, 1, beam_col)
                else
                    render.DrawBeam(to - norm * ((1 - frac) * len), to, 0.2, 0, 1, beam_col)
                end
 
                if (t.Hit) then
                    break
                end
                lastpos = pos
            end
        cam.End3D()
    end
end


-- RMH: client convar only on the client (it was also being created as a stray server convar)
if CLIENT and (not ConVarExists("grenade_trajectories_enabled")) then
    CreateClientConVar("grenade_trajectories_enabled", 1, true)
end

if CLIENT then

    hook.Add("TTTSettingsTabs", "grenade_trails_Settings", function(dtabs)

        -- Get the settings tab in the F1 menu
        local settings_Panel  = nil
        for _,tab in ipairs(dtabs:GetItems()) do
            if tab.Name == LANG.GetTranslation("help_settings") then
                settings_Panel = tab.Panel 
            end 
        end
        --Just check that it exists. Who knows why it wouldn't
        if not settings_Panel then 
            return
        end

        --Make a colapable tab
        local dplay = vgui.Create("DForm", settings_Panel)
        dplay:SetName("Grenade Trajectories")
        --Make a checkbox in it 
        local cb = dplay:CheckBox("Displaying grenade trajectories.", "grenade_trajectories_enabled")
        cb:SetTooltip("Sets if grenade trajectories are shown.")

        --Add it to the end of the panel
        settings_Panel:AddItem(dplay)
        end)
 
        hook.Add("OnPlayerChat", "grenade_toggle_command", function(ply, text)
        -- RMH: the second clause had no player check, so ANY player typing !grenade toggled everyone's setting
        if ply == LocalPlayer() and isstring(text) and text:lower() == "!grenade" then
            local enabled = GetConVar("grenade_trajectories_enabled") 
            enabled:SetBool(!enabled:GetBool())
            return true
        end
end)
    

end

-- RMH: patching is idempotent and retried on InitPostEntity: whether weapons are already registered at
-- OnGamemodeLoaded depends on load order, so on some setups the original printed "Failed!" and never patched.
-- Also fixed the `pl` typo that passed nil as the player to the previous PostDrawViewModel.
local function PatchGrenades()
    for _,name in ipairs(grenade_list) do
        local wep = weapons.GetStored(name)
        if wep and not wep.RMH_TrajectoriesPatched then
            wep.RMH_TrajectoriesPatched = true
            wep.GetViewModelPosition = GetViewModelPosition
            wep.DrawDefaultThrowPath = DrawDefaultThrowPath
            wep.OldPostDrawViewModel = wep.PostDrawViewModel
            wep.PostDrawViewModel = function(wep_self,vm, weapon, ply)
                wep_self:DrawDefaultThrowPath(weapon, ply)
                if wep_self.OldPostDrawViewModel then
                    wep_self:OldPostDrawViewModel(vm,weapon,ply)
                end
            end
            MsgN("Grenade Trajectories: patched " .. name)
        end
    end
end

hook.Add("OnGamemodeLoaded","mod_grenades", PatchGrenades)
hook.Add("InitPostEntity","mod_grenades", PatchGrenades)
