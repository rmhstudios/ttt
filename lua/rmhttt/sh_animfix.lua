-- RMH TTT - third-person player animation fixes (any player model).
--
-- 1. Your own attack/reload gestures. Many weapons, TTT's crowbar among them, call SetAnimation(PLAYER_ATTACK1)
--    on the server only. The engine sends that animation event to everyone EXCEPT the player who caused it: it
--    expects their game to have played it already, as a predicted weapon would. So in third person (a Randomat
--    event, a third-person view) you never saw your own crowbar swing or shove. The server now tells that player
--    too, and their game plays it, unless the weapon already did so on their side (no double swing).
--
-- 2. Custom models missing animations. A Workshop player model can lack the sequences for some hold types
--    (melee, knife, camera...). The engine then finds no sequence for the activity and the model T-poses or stands
--    frozen. When the model has no sequence for the activity the weapon asks for, the plain "normal" hold type's
--    activity is used instead (what Garry's Mod plays with no weapon), if the model has that one.

local R = RMHTTT
local PLY = FindMetaTable("Player")

---------------------------------------------------------------------------
-- 1. own gestures
---------------------------------------------------------------------------
local EVENTS = {[PLAYER_ATTACK1] = PLAYERANIMEVENT_ATTACK_PRIMARY, [PLAYER_RELOAD] = PLAYERANIMEVENT_RELOAD}

-- The engine's SetAnimation is on the Entity metatable: players inherit it, but a lookup on the Player metatable
-- itself doesn't fall through to Entity. If it's in neither, leave it alone instead of breaking every weapon.
local orig = PLY.RMH_OrigSetAnimation or PLY.SetAnimation or FindMetaTable("Entity").SetAnimation
PLY.RMH_OrigSetAnimation = orig

if not orig then
	ErrorNoHalt("[RMH TTT] SetAnimation not found: own third-person attack animations are off\n")
elseif SERVER then
	util.AddNetworkString("RMH_OwnAnim")

	function PLY:SetAnimation(anim, ...)
		orig(self, anim, ...)
		-- only while this player's own command is being run: that's when the engine leaves them out
		if EVENTS[anim] and GetPredictionPlayer() == self and not self:IsBot() then
			net.Start("RMH_OwnAnim", true)
			net.WriteUInt(anim, 8)
			net.Send(self)
		end
	end
else
	-- weapon class + animation pairs the local player's game plays by itself (predicted weapons)
	local predicted = {}
	local function Key(ply, anim)
		local w = ply:GetActiveWeapon()
		return (IsValid(w) and w:GetClass() or "") .. "|" .. anim
	end

	function PLY:SetAnimation(anim, ...)
		if EVENTS[anim] and self == LocalPlayer() then predicted[Key(self, anim)] = true end
		return orig(self, anim, ...)
	end

	net.Receive("RMH_OwnAnim", function()
		local anim = net.ReadUInt(8)
		local lp = LocalPlayer()
		local ev = EVENTS[anim]
		if not ev or not IsValid(lp) or not lp:Alive() or predicted[Key(lp, anim)] then return end
		hook.Run("DoAnimationEvent", lp, ev, 0)
	end)
end

---------------------------------------------------------------------------
-- 2. activities the model has no sequence for
---------------------------------------------------------------------------
-- the "normal" hold type, as Garry's Mod's base gamemode translates it (IdleActivityTranslate)
local NORMAL = {
	[ACT_MP_STAND_IDLE] = ACT_HL2MP_IDLE,
	[ACT_MP_WALK] = ACT_HL2MP_WALK,
	[ACT_MP_RUN] = ACT_HL2MP_RUN,
	[ACT_MP_CROUCH_IDLE] = ACT_HL2MP_IDLE_CROUCH,
	[ACT_MP_CROUCHWALK] = ACT_HL2MP_WALK_CROUCH,
	[ACT_MP_ATTACK_STAND_PRIMARYFIRE] = ACT_HL2MP_GESTURE_RANGE_ATTACK,
	[ACT_MP_ATTACK_CROUCH_PRIMARYFIRE] = ACT_HL2MP_GESTURE_RANGE_ATTACK,
	[ACT_MP_RELOAD_STAND] = ACT_HL2MP_GESTURE_RELOAD,
	[ACT_MP_RELOAD_CROUCH] = ACT_HL2MP_GESTURE_RELOAD,
	[ACT_MP_JUMP] = ACT_HL2MP_JUMP_SLAM,
	[ACT_MP_SWIM] = ACT_HL2MP_SWIM,
	[ACT_LAND] = ACT_LAND,
}

-- per model: activity -> has a sequence (models never change their sequences, so this is cached for good)
local has = {}
local function Has(ply, model, act)
	local m = has[model]
	if not m then m = {} has[model] = m end
	local v = m[act]
	if v == nil then
		v = ply:SelectWeightedSequence(act) >= 0
		m[act] = v
	end
	return v
end

local function Wrap()
	local GM_ = GAMEMODE or GM
	if not GM_ or GM_.RMH_AnimFixWrapped or not GM_.TranslateActivity then return end
	GM_.RMH_AnimFixWrapped = true
	local orig = GM_.TranslateActivity
	GM_.TranslateActivity = function(self, ply, act)
		local out = orig(self, ply, act)
		if not isnumber(out) or out < 0 or not IsValid(ply) then return out end
		local model = ply:GetModel()
		if not model or Has(ply, model, out) then return out end
		local fb = NORMAL[act]
		if fb and fb ~= out and Has(ply, model, fb) then return fb end
		return out
	end
	if R and R.Log then R.Log("Third-person animation fallback for player models is on") end
end
hook.Add("Initialize", "RMH_AnimFix", Wrap)
if GAMEMODE then Wrap() end
