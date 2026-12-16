
if( SERVER ) then
    AddCSLuaFile( "animations.lua" );
end

local plymeta = FindMetaTable("Player")
function plymeta:PortalGroundCheck(b)
	if self:OnGround() and (not IsValid(self.InPortal)) then return true end
	if IsValid(self.InPortal) and self.InPortal.IsHorizontal and self.InPortal:IsHorizontal() then
		local z = self.InPortal:WorldToLocal( self:GetPos() ).z
		local min = b and -55 or -55.1
		if z >= min then
			return true
		end
	end
	return false
end

-- RMH: the original replaced GAMEMODE's whole player animation code (UpdateAnimation, CalcMainActivity,
-- TranslateActivity, DoAnimationEvent, GrabEarAnimation, ...) with a copy of an old sandbox version.
-- That broke TTT for EVERY player: TTT's UpdateAnimation (gesture runner for radio/chat gestures) was lost and
-- the chat "ear grab" that TTT deliberately disables came back (reveals who is typing).
-- Now the portal-aware variants are only used while a player is actually inside a portal (ply.InPortal);
-- otherwise the gamemode's own functions run unchanged. Unused overrides were dropped.
local P = {}


	
	function P.HandlePlayerJumping( self, ply, velocity )
		
		if ( ply:GetMoveType() == MOVETYPE_NOCLIP ) and not IsValid( ply.InPortal ) then
			ply.m_bJumping = false;
			return
		end

		-- airwalk more like hl2mp, we airwalk until we have 0 velocity, then it's the jump animation
		-- underwater we're alright we airwalking
		if ( !ply.m_bJumping && !ply:PortalGroundCheck() && ply:WaterLevel() <= 0 ) then
		
			if ( !ply.m_fGroundTime ) then

				ply.m_fGroundTime = CurTime()
				
			elseif (CurTime() - ply.m_fGroundTime) > 0 && velocity:Length2D() < 0.5 then

				ply.m_bJumping = true
				ply.m_bFirstJumpFrame = false
				ply.m_flJumpStartTime = 0

			end
		end
		
		if ply.m_bJumping then
		
			if ply.m_bFirstJumpFrame then

				ply.m_bFirstJumpFrame = false
				ply:AnimRestartMainSequence()

			end
			
			if ( ply:WaterLevel() >= 2 ) ||	( (CurTime() - ply.m_flJumpStartTime) > 0.2 ) then
				if IsValid(ply.InPortal) and ply.InPortal.IsHorizontal and ply.InPortal:IsHorizontal() then
					local z = ply.InPortal:WorldToLocal( ply:GetPos() ).z
					if z == -55 then
						ply.m_bJumping = false
						ply.m_fGroundTime = nil
						ply:AnimRestartMainSequence()
					end
				elseif ply:OnGround() then
					ply.m_bJumping = false
					ply.m_fGroundTime = nil
					ply:AnimRestartMainSequence()
				end

			end
			
			if ply.m_bJumping then
				ply.CalcIdeal = ACT_MP_JUMP
				return true
			end
		end
		
		return false
	end

	function P.HandlePlayerNoClipping( self, ply, velocity )

		if ( ply:GetMoveType() != MOVETYPE_NOCLIP || ply:InVehicle() or IsValid(ply.InPortal)) then 

			if ( ply.m_bWasNoclipping ) then

				ply.m_bWasNoclipping = nil
				ply:AnimResetGestureSlot( GESTURE_SLOT_CUSTOM )
				if ( CLIENT ) then ply:SetIK( true ); end

			end

			return

		end

		if ( !ply.m_bWasNoclipping ) then

			ply:AnimRestartGesture( GESTURE_SLOT_CUSTOM, ACT_GMOD_NOCLIP_LAYER, false )
			if ( CLIENT ) then ply:SetIK( false ); end

		end

		return true

	end

	function P.HandlePlayerVaulting( self, ply, velocity )

		if ( velocity:Length() < 1000 ) then return end
		if ( ply:PortalGroundCheck() ) then return end
		ply.CalcIdeal = ACT_MP_SWIM	
		
		return true

	end

	function P.HandlePlayerSwimming( self, ply, velocity )

		if ( ply:WaterLevel() < 2 or ply:PortalGroundCheck()) then 
			ply.m_bInSwim = false
			return false 
		end
		
		ply.CalcIdeal = ACT_MP_SWIM
			
		ply.m_bInSwim = true
		return true
		
	end

	function P.HandlePlayerLanding( self, ply, velocity, WasOnGround ) 

		if ( ply:GetMoveType() == MOVETYPE_NOCLIP ) and not IsValid( ply.InPortal ) then return end
		if ( ply:PortalGroundCheck() && !WasOnGround ) then
			ply:AnimRestartGesture( GESTURE_SLOT_JUMP, ACT_LAND, true );
		end

	end

	function P.CalcMainActivity( self, ply, velocity )	

		ply.CalcIdeal = ACT_MP_STAND_IDLE
		ply.CalcSeqOverride = -1

		self:HandlePlayerLanding( ply, velocity, ply.m_bWasOnGround );

		if ( self:HandlePlayerNoClipping( ply, velocity ) ||
			self:HandlePlayerDriving( ply ) ||
			self:HandlePlayerVaulting( ply, velocity ) ||
			self:HandlePlayerJumping( ply, velocity ) ||
			self:HandlePlayerDucking( ply, velocity ) ||
			self:HandlePlayerSwimming( ply, velocity ) ) then

		else

			local len2d = velocity:Length2D()
			if ( len2d > 150 ) then ply.CalcIdeal = ACT_MP_RUN elseif ( len2d > 0.5 ) then ply.CalcIdeal = ACT_MP_WALK end

		end

		ply.m_bWasOnGround = ply:PortalGroundCheck(true)
		ply.m_bWasNoclipping = ( ply:GetMoveType() == MOVETYPE_NOCLIP && !ply:InVehicle() and not ply:PortalGroundCheck() )

		return ply.CalcIdeal, ply.CalcSeqOverride

	end


local wrapped = { "HandlePlayerJumping", "HandlePlayerNoClipping", "HandlePlayerVaulting",
	"HandlePlayerSwimming", "HandlePlayerLanding", "CalcMainActivity" }

timer.Simple(.1, function()
	local GM_ = GAMEMODE or GM
	if not GM_ or GM_.RMH_PortalAnimsWrapped then return end
	GM_.RMH_PortalAnimsWrapped = true

	for _, name in ipairs( wrapped ) do
		local orig = GM_[ name ]
		local portalfn = P[ name ]
		GM_[ name ] = function( self, ply, ... )
			if IsValid( ply ) and IsValid( ply.InPortal ) then
				return portalfn( self, ply, ... )
			end
			if orig then return orig( self, ply, ... ) end
		end
	end
end)
