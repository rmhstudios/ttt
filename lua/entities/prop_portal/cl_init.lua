include( "shared.lua" )

local dlightenabled = CreateClientConVar("portal_dynamic_light", "0", true) --Pretty laggy, default it to off
-- local lightteleport = CreateClientConVar("portal_light_teleport", "0", true)
local bordersenabled = CreateClientConVar("portal_borders", "1", true)
local betabordersenabled = CreateClientConVar("portal_beta_borders", "1", true)
local renderportals = CreateClientConVar("portal_render", 1, true) --Some people can't handle portals at all.

local texFSB = render.GetSuperFPTex() -- I'm really not sure if I should even be using these D:
local texFSB2 = render.GetSuperFPTex2()

 -- Make our own material to use, so we aren't messing with other effects.
local PortalMaterial = CreateMaterial(
                "PortalMaterial",
                "UnlitGeneric",
                -- "GMODScreenspace",
                {
                        [ '$basetexture' ] = texFSB,
                        [ '$model' ] = "1",
                        -- [ '$basetexturetransform' ] = "center .5 .5 scale 1 1 rotate 0 translate 0 0",
                        [ '$alphatest' ] = "0",
                        [ '$additive' ] = "0",
                        [ '$translucent' ] = "0",
                        [ '$ignorez' ] = "0"
                }
        )

if CLIENT then

end

// rendergroup
ENT.RenderGroup = RENDERGROUP_BOTH

/*------------------------------------
        Initialize()
------------------------------------*/
function ENT:Initialize( )

        self:SetRenderBounds( self:OBBMins()*20, self:OBBMaxs()*20 )
       
        self.openpercent = 0
		
		self:SetRenderMode(RENDERMODE_TRANSALPHA)
		
		if self:OnFloor() then
			self:SetRenderOrigin( self:GetPos() - Vector(0,0,20))
		else
			self:SetRenderOrigin( self:GetPos() )
		end
		
		-- self:SetRenderClipPlaneEnabled( true )
		-- self:SetRenderClipPlane( self:GetForward(), 5 )
       
end

usermessage.Hook("Portal:Moved", function(umsg)
        local ent = umsg:ReadEntity()
		local pos = umsg:ReadVector()
		local ang = umsg:ReadAngle()
        if ent and ent:IsValid() and ent.openpercent then
                ent.openpercent = 0
				
				ent:SetAngles(ang)
				if ent:OnFloor() then
					ent:SetRenderOrigin( pos - Vector(0,0,20) )
				else
					ent:SetRenderOrigin(pos)
				end
				-- ent:SetRenderClipPlane( ent:GetForward(), 5 )
        end
end)

--I think this is from sassilization..
local function IsInFront( posA, posB, normal )

        local Vec1 = ( posB - posA ):GetNormalized()

        return ( normal:Dot( Vec1 ) < 0 )
		-- return true

end

-- RMH perf: constant glow / render colours (were new Color objects every frame per portal; only read, never mutated)
local GLOW_BLUE, GLOW_ORANGE = Color( 64, 144, 255, 255 ), Color( 255, 160, 32, 255 )
local PORTAL_RENDER_COLOR = Color(255,255,255,0)

function ENT:Think()

        if self:GetNWBool("Potal:Activated",false) == false then return end
       
        self.openpercent = math.Approach( self.openpercent, 1, FrameTime() * 3 * ( 1 - self.openpercent + 0.1 ) )

        if dlightenabled:GetBool() == false then return end
       
        local portaltype = self:GetNWInt("Potal:PortalType",TYPE_BLUE)

        local glowcolor = GLOW_BLUE
       
        if portaltype == TYPE_ORANGE then
                glowcolor = GLOW_ORANGE
        end
       
        --[[if lightteleport:GetBool() then
       
                local portal = self:GetNWEntity( "Potal:Other", nil )
       
                if IsValid( portal ) then

                        glowvec = render.GetLightColor( portal:GetPos() ) * 255
                        glowcolor = Color( glowvec.x, glowvec.y, glowvec.z )
                       
                end
                       
        end]]
       -- if AvgFPS() > 60 then
        local dlight = DynamicLight( self:EntIndex() )
        if dlight then
			local col = glowcolor
			dlight.Pos = self:GetRenderOrigin() + self:GetAngles():Forward()
			dlight.r = col.r
			dlight.g = col.g
			dlight.b = col.b
			dlight.Brightness = 2
			dlight.Decay = 256
			dlight.Size = self.openpercent * 256
			dlight.DieTime = CurTime() + .9
			dlight.Style = 5
        end
	   -- end
end

local nonlinkedblue = surface.GetTextureID( "sprites/noblue" )
local nonlinkedorange = surface.GetTextureID( "sprites/nored" )
local bluebordermat = surface.GetTextureID( "sprites/blborder" )
local orangebordermat = surface.GetTextureID( "sprites/ogborder" )
local bluebetabordermat = surface.GetTextureID( "sprites/blueborder" )
local orangebetabordermat = surface.GetTextureID( "sprites/redborder" )
local nonlinkedbluebeta = surface.GetTextureID( "sprites/n0blue" )
local nonlinkedorangebeta = surface.GetTextureID( "sprites/n0red" )
local bluebetarefract = surface.GetTextureID( "sprites/refract_blue" )
local orangebetarefract = surface.GetTextureID( "sprites/refract_orange" )

function ENT:DrawPortalEffects( portaltype )

        local ang = self:GetAngles()
       
        local res = 0.1
       
        local percentopen = self.openpercent
       
        local width = ( percentopen ) * 105
        local height = ( percentopen ) * 114
       
        if betabordersenabled:GetBool() then
                height = ( percentopen ) * 112
        end
		
       
        ang:RotateAroundAxis( ang:Right(), -90 )
        ang:RotateAroundAxis( ang:Up(), 90 )
       
        local origin = self:GetRenderOrigin() + ( self:GetForward() * 0.1 ) - ( self:GetUp() * height / -2 ) - ( self:GetRight() * width / -2 )
       
        cam.Start3D2D( origin, ang, res )
       
                surface.SetDrawColor( 255, 255, 255, 255 )
       
                if ( RENDERING_PORTAL or !self:GetNWBool( "Potal:Linked", false ) or !self:GetNWBool( "Potal:Activated", false )) then
               
                        if portaltype == TYPE_BLUE then
						
						if betabordersenabled:GetBool() then
                               
                               surface.SetTexture( nonlinkedbluebeta )
							   
							   else
                       
                                surface.SetTexture( nonlinkedblue )
						
						end
                               
                        elseif portaltype == TYPE_ORANGE then
						
						if betabordersenabled:GetBool() then
                               
                               surface.SetTexture( nonlinkedorangebeta )
							   
							   else
                       
                                surface.SetTexture( nonlinkedorange )
                               
                        end
						end
                       
                        surface.DrawTexturedRect( 0, 0, width / res , height / res )
                       
                end
				
                if bordersenabled:GetBool() == true then
                        if portaltype == TYPE_BLUE then
                               
                                if betabordersenabled:GetBool() then
                               
                                        surface.SetTexture( bluebetabordermat )
                                       
                                else
                               
                                        surface.SetTexture( bluebordermat )
                                       
                                end
                               
                                surface.DrawTexturedRect( 0, 0, width / res , height / res )
                               
                        elseif portaltype == TYPE_ORANGE then
                               
                                if betabordersenabled:GetBool() then
                               
                                        surface.SetTexture( orangebetabordermat )
                                       
                                else
                               
                                        surface.SetTexture( orangebordermat )
                                       
                                end
                               
                                surface.DrawTexturedRect( 0, 0, width / res , height / res )
                               
                        end
                       
                end
               
        cam.End3D2D()
       
end

function ENT:Draw()
	self:SetModelScale( self.openpercent,0 )
	self:DrawModel()
	self:SetColor(PORTAL_RENDER_COLOR)
end
-- RMH: cached overlay materials for DrawPortal
local BlueNoDrawMat = Material("sprites/blueNoDraw.png", "unlitgeneric")
local OrangeNoDrawMat = Material("sprites/orangeNoDraw.png", "unlitgeneric")
function ENT:DrawPortal()
	local viewent = GetViewEntity()
	local pos = ( IsValid( viewent ) and viewent != LocalPlayer() ) and GetViewEntity():GetPos() or EyePos()

	if IsInFront( pos, self:GetRenderOrigin(), self:GetForward() ) and self:GetNWBool("Potal:Activated",false) then
		
		render.ClearStencil() -- Make sure the stencil buffer is all zeroes before we begin
		render.SetStencilEnable( true )
		
			cam.Start3D2D(self:GetRenderOrigin(),self:GetAngles(),1)
				
				render.SetStencilWriteMask(3)
				render.SetStencilTestMask(3)
				render.SetStencilFailOperation( STENCILOPERATION_KEEP )
				render.SetStencilZFailOperation( STENCILOPERATION_KEEP )  -- Don't change anything if the pixel is occoludded (so we don't see things thru walls)
				render.SetStencilPassOperation( STENCILOPERATION_REPLACE ) -- Replace the value of the buffer's pixel with the reference value
				render.SetStencilCompareFunction( STENCILCOMPARISONFUNCTION_ALWAYS) -- Always replace regardless of whatever is in the stencil buffer currently

				render.SetStencilReferenceValue( 1 )
			   
				local percentopen = self.openpercent
				self:SetModelScale( percentopen,0 )
				self:DrawModel()
				
				render.SetStencilCompareFunction( STENCILCOMPARISONFUNCTION_EQUAL )
				
				--Draw portal.
				local portaltype = self:GetNWInt( "Potal:PortalType",TYPE_BLUE )
				if renderportals:GetBool() then
					local ToRT = portaltype == TYPE_BLUE and texFSB or texFSB2
					PortalMaterial:SetTexture( "$basetexture", ToRT )
					render.SetMaterial( PortalMaterial )
					render.DrawScreenQuad()
				end
				
				--Draw colored overlay.
				-- RMH: cached (was two Material() lookups per portal per frame)
				local color = portaltype == TYPE_ORANGE and OrangeNoDrawMat or BlueNoDrawMat
				local other = self:GetNWEntity("Potal:Other")
				if other and other:IsValid() and other.openpercent then
					if renderportals:GetBool() then
						color:SetFloat("$alpha", 1-math.min(percentopen,other.openpercent))
					else
						color:SetFloat("$alpha", 1)
					end
					render.SetMaterial(color)
					render.DrawScreenQuad()
				end
				
			cam.End3D2D()
		
		render.SetStencilEnable( false )
		
		self:DrawPortalEffects( portaltype )
	end
end
-- RMH (performance): walks the portal set instead of ents.FindByClass (all entities) in every render pass, and
-- skips the 3D-skybox and depth passes, where the portal can't be seen.
hook.Add("PostDrawOpaqueRenderables","DrawPortals", function(bDepth, bSkybox)
	if bDepth or bSkybox then return end
	for v in PortalIterate() do
		v:DrawPortal()
	end
end)

function ENT:RenderPortal( origin, angles)
	if renderportals:GetBool() then
		local portal = self:GetNWEntity( "Potal:Other", nil )
		if IsValid( portal ) and self:GetNWBool( "Potal:Linked", false ) and self:GetNWBool( "Potal:Activated", false ) then
   
			local portaltype = self:GetNWInt( "Potal:PortalType", TYPE_BLUE )
		   
			local normal = self:GetForward()
			local distance = normal:Dot( self:GetRenderOrigin() )
		   
			othernormal = portal:GetForward()
			otherdistance = othernormal:Dot( portal:GetRenderOrigin() )
		   
			// quick access
			local forward = angles:Forward()
			local up = angles:Up()
		   
			// reflect origin
			local dot = origin:DotProduct( normal ) - distance
			origin = origin + ( -2 * dot ) * normal
		   
			// reflect forward
			local dot = forward:DotProduct( normal )
			forward = forward + ( -2 * dot ) * normal
		   
			// reflect up          
			local dot = up:DotProduct( normal )
			up = up + ( -2 * dot ) * normal
		   
			// convert to angles
			angles = math.VectorAngles( forward, up )
		   
			local LocalOrigin = self:WorldToLocal( origin )
			local LocalAngles = self:WorldToLocalAngles( angles )
		   
			// repair
			if self:OnFloor() and not portal:OnFloor() then
				LocalOrigin.x = LocalOrigin.x + 20
			end
			LocalOrigin.y = -LocalOrigin.y
			LocalAngles.y = -LocalAngles.y
			LocalAngles.r = -LocalAngles.r
		   
			view = {}
			view.x = 0
			view.y = 0
			view.w = ScrW()
			view.h = ScrH()
			view.origin = portal:LocalToWorld( LocalOrigin )
			view.angles = portal:LocalToWorldAngles( LocalAngles )
			view.drawhud = false
			view.drawviewmodel = false
			
			local oldrt = render.GetRenderTarget()
		   
			local ToRT = portaltype == TYPE_BLUE and texFSB or texFSB2
		   
			render.SetRenderTarget( ToRT )
				render.PushCustomClipPlane( othernormal, otherdistance )
				local b = render.EnableClipping(true)
					render.Clear( 0, 0, 0, 255 )
					render.ClearDepth()
					render.ClearStencil()
					
					portal:SetNoDraw( true )
						RENDERING_PORTAL = self
							render.RenderView( view )
							render.UpdateScreenEffectTexture()
						RENDERING_PORTAL = false
					portal:SetNoDraw( false )
					
				render.PopCustomClipPlane()
				render.EnableClipping(b)
			render.SetRenderTarget( oldrt ) 
		end
	end
end

/*------------------------------------
        ShouldDrawLocalPlayer()
------------------------------------*/
--Draw yourself into the portal.. YES YOU CAN SEE YOURSELF! (Bug? Can't see your weapons)
hook.Add( "ShouldDrawLocalPlayer", "Portal.ShouldDrawLocalPlayer", function()
        if RENDERING_PORTAL then
			return true
        end
end )
hook.Add( 'PostDrawEffects', 'PortalSimulation_PlayerRenderFix', function()
	cam.Start3D( EyePos(), EyeAngles() )
	cam.End3D()
end)

-- RMH (performance): each linked portal in front of you costs a full extra render of the scene every frame, even
-- when it is behind you or off to the side. Portals outside the view cone (with margin for the portal's size and
-- wide FOVs) are skipped now; they can't be seen, so the picture is the same. Portals near you always render.
local function PortalInView( origin, fwd, portalpos )
	local dir = portalpos - origin
	local dist = dir:Length()
	if dist < 160 then return true end
	local margin = math.deg( math.asin( math.min( 1, 80 / dist ) ) )
	local limit = math.min( 89, 78 + margin )
	return fwd:Dot( dir ) / dist >= math.cos( math.rad( limit ) )
end

hook.Add( "RenderScene", "Portal.RenderScene", function( Origin, Angles )
	if not renderportals:GetBool() then return end
	local fwd = Angles:Forward()
	// render each portal
	for v in PortalIterate() do
		if v:GetNWBool( "Potal:Linked", false ) and IsInFront( Origin, v:GetRenderOrigin(), v:GetForward() ) --if the player is in front of the portal, then render it..
			and PortalInView( Origin, fwd, v:GetRenderOrigin() ) then
			// call into it to render
			v:RenderPortal( Origin, Angles )
		end
	end
end )
local cvDebugMonitor = CreateClientConVar("portal_debugmonitor", 0, false, false)
local cvCheats = GetConVar("sv_cheats") -- RMH: cached (were two GetConVarNumber lookups every frame)
hook.Add( "HUDPaint", "Portal.BlueMonitor", function( w,h )
	if cvDebugMonitor:GetInt() == 1 and cvCheats:GetInt() == 1 then
		// render each portal
		for v in PortalIterate() do
		  // debug monitor
			if view and v:GetNWInt("Potal:PortalType", TYPE_BLUE) == TYPE_BLUE then
				
				surface.DrawLine(ScrW()/2-10,ScrH()/2,ScrW()/2+10,ScrH()/2)
				surface.DrawLine(ScrW()/2,ScrH()/2-10,ScrW()/2,ScrH()/2+10)
				
				local b = render.EnableClipping(true)
				render.PushCustomClipPlane( othernormal, otherdistance )
					view.w = 500
					view.h = 280
					RENDERING_PORTAL = true
						render.RenderView( view )
					RENDERING_PORTAL = false
				render.PopCustomClipPlane( )
				render.EnableClipping(b)
			end

		end
	end
end )

/*------------------------------------
        GetMotionBlurValues()
------------------------------------*/
hook.Add( "GetMotionBlurValues", "Portal.GetMotionBlurValues", function( x, y, fwd, spin )
        if RENDERING_PORTAL then
                return 0, 0, 0, 0
        end
end )

hook.Add( "PostProcessPermitted", "Portal.PostProcessPermitted", function( element )
        if element == "bloom" and RENDERING_PORTAL then
                return false
        end
end )

-- RMH: entities currently inside a portal (replaces an ents.GetAll() loop every frame)
local InPortalEnts = {}

usermessage.Hook( "Portal:ObjectInPortal", function(umsg)
        local portal = umsg:ReadEntity()
        local ent = umsg:ReadEntity()
        if IsValid( ent ) and IsValid( portal ) then
			ent.InPortal = portal
			InPortalEnts[ ent ] = true
			
			ent:SetRenderClipPlaneEnabled( true )
			ent:SetGroundEntity( portal )
		end
end )

usermessage.Hook( "Portal:ObjectLeftPortal", function(umsg)
        local ent = umsg:ReadEntity()
        if IsValid( ent ) then
			ent.InPortal = false
			ent:SetRenderClipPlaneEnabled(false)
        end
end )

-- RMH: a player is only cut at the portal's plane while they are really in it: in the portal's noclip move type
-- and close to its plane. The "left the portal" message isn't sent in every case (or arrives before the move
-- type does), and players then stayed cut in half after walking away.
local function ReallyInPortal( v, portal, normal, distance )
	if v:IsPlayer() and ( v:GetMoveType() != MOVETYPE_NOCLIP or not v:Alive() ) then return false end
	local d = normal:Dot( v:GetPos() ) - distance
	return d > -80 and d < 80
end

hook.Add( "RenderScreenspaceEffects", "Portal.RenderScreenspaceEffects", function()
        for v in pairs( InPortalEnts ) do
                if not IsValid( v ) or not IsValid( v.InPortal ) then
                        InPortalEnts[ v ] = nil
                        if IsValid( v ) then v:SetRenderClipPlaneEnabled( false ) end
                else
                        --local plane = Plane(v.InPortal:GetForward(),v.InPortal:GetPos())
                       
                        local normal = v.InPortal:GetForward()
                        local distance = normal:Dot( v.InPortal:GetRenderOrigin() )
                       
                        if ReallyInPortal( v, v.InPortal, normal, distance ) then
                                v:SetRenderClipPlaneEnabled(true)
                                v:SetRenderClipPlane( normal, distance )
                        else
                                v:SetRenderClipPlaneEnabled(false)
                        end
                end
        end
		
end )

/*------------------------------------
        VectorAngles()
------------------------------------*/
function math.VectorAngles( forward, up )

        local angles = Angle( 0, 0, 0 )

        local left = up:Cross( forward )
        left:Normalize()
       
        local xydist = math.sqrt( forward.x * forward.x + forward.y * forward.y )
       
        // enough here to get angles?
        if( xydist > 0.001 ) then
       
                angles.y = math.deg( math.atan2( forward.y, forward.x ) )
                angles.p = math.deg( math.atan2( -forward.z, xydist ) )
                angles.r = math.deg( math.atan2( left.z, ( left.y * forward.x ) - ( left.x * forward.y ) ) )

        else
       
                angles.y = math.deg( math.atan2( -left.x, left.y ) )
                angles.p = math.deg( math.atan2( -forward.z, xydist ) )
                angles.r = 0
       
        end


        return angles
       
end

--red = in blue = out
usermessage.Hook("DebugOverlay_LineTrace", function(umsg)
	local p1,p2,b = umsg:ReadVector(),umsg:ReadVector(),umsg:ReadBool()
	local col
	if b then col = Color(255,0,0,255) else col = Color(0,0,255,255) end
	debugoverlay.Line(p1,p2,5, col)
end)
usermessage.Hook("DebugOverlay_Cross", function(umsg)
	local point = umsg:ReadVector()
	local b = umsg:ReadBool()
	if b then 
		b = Color(0,255,0)
	else 
		b = Color(255,0,0) 
	end
	debugoverlay.Cross(point,5, 5, b,true)
end)

hook.Add("Think", "Reset Camera Roll", function()
	-- RMH: LocalPlayer() is NULL for the first frames after joining -> error every tick.
	local lp = LocalPlayer()
	if not IsValid( lp ) then return end
	if not LocalPlayer():InVehicle() then
		local a = LocalPlayer():EyeAngles()
		if a.r != 0 then
			a.r = math.ApproachAngle(a.r, 0, FrameTime()*160)
			LocalPlayer():SetEyeAngles(a)
		end
	end
end) 

-- local fps = {30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30}
-- function AvgFPS()
	-- table.remove(fps,1)
	-- table.insert(fps,1/FrameTime())
	-- local avg = 0
	-- for i=1,#fps do
		-- avg = avg+fps[i]
	-- end
	-- return avg/#fps
-- end
-- hook.Add("Tick","Calc AVG FPS",AvgFPS)

-- hook.Add("HUDPaint","PrintVelocity", function() 
	
	-- draw.SimpleText(LocalPlayer():GetVelocity():__tostring(),"DermaLarge",100,100,Color(100,255,100),TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP)

-- end)