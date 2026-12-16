if !VMS then
	VMS = {}
	if CLIENT then
		VMS.Materials = {}
		VMS.MatCache = {}
		VMS.Details = {}
	end
end

local vms_sv_enable = CreateConVar("vms_sv_enable", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Whether Viewmodel Stains should be enabled")
local vms_sv_distance = CreateConVar("vms_sv_distance", "140", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The range of blood stains")
local vms_sv_crouchonly = CreateConVar("vms_sv_crouchonly", "0", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "If enabled, only crouch-walking will create mud stains etc.")
local vms_sv_step = CreateConVar("vms_sv_step", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Whether stains should be applied when walking in mud etc.")


-- Block these for now. Just kinda ruins it
VMS.DMGBlacklist = {
	[DMG_BURN] = true,
	[DMG_SLOWBURN] = true,
	[DMG_DISSOLVE] = true,
	[DMG_FALL] = true,
	[DMG_VEHICLE] = true,
	[DMG_DROWN] = true,
	[DMG_PHYSGUN] = true,
	[DMG_SHOCK] = true
}


-- All the textures
VMS.WalkTextures = {
	["snow"] = {"vmdecals/snow", "vmdecals/ysnow"},
	["sand"] = {"vmdecals/sand", "vmdecals/sand_dust"},
	["dirt"] = {"vmdecals/dirt"},
	["mud"] = {"vmdecals/mud"},
	["blood"] = {"vmdecals/blood"},
	["alien"] = {"vmdecals/tblood"}
}

VMS.BloodTextures = {
	{ -- Normal blood
		"vmdecals/blood"
	},
	{ -- Yellow blood
		"vmdecals/yblood"
	},
	{ -- Green blood
		"vmdecals/zblood"
	},
	{}, -- Mech blood?
	{ -- Antlion blood
		"vmdecals/yblood"
	},
	{ -- Zombie blood
		"vmdecals/zblood"
	},
	{ -- Antlion worker blood
		"vmdecals/tblood"
	}
}


for _,files in pairs(VMS.WalkTextures) do
	for _,v in pairs(files) do
		resource.AddFile("materials/"..v..".vmt")
	end
end

resource.AddFile("materials/yblood.vmt")
resource.AddFile("materials/zblood.vmt")


if SERVER then
	util.AddNetworkString("vms_add")
	util.AddNetworkString("vms_footstep")
	util.AddNetworkString("vms_clear")
	
	
	local function SendViewModelDecal(ply, scale, texture)
		net.Start("vms_add")
			net.WriteFloat(scale)
			net.WriteString(texture)
		net.Send(ply)
	end
	
	local function GetBloodTexture(ent)
		local color = ent:GetBloodColor()
		local textures = VMS.BloodTextures[color + 1]
		if !textures then return false end
		return table.Random(textures)
	end
	
	
	hook.Add("PlayerFootstep", "VMS_Footstep", function(ply, pos, foot, sound, volume, filter)
		if !vms_sv_enable:GetBool() then return end -- Not enabled
		if !vms_sv_step:GetBool() then return end -- Footsteps not enabled
		if !ply:Crouching() and (vms_sv_crouchonly:GetBool() or ply:GetInfoNum("vms_cl_crouchonly", 0) == 1) then return end -- Only crouching and proning works
		if ply:GetInfoNum("vms_cl_enable", 1) != 1 then return end
		if ply:GetInfoNum("vms_cl_step", 1) != 1 then return end
		if (ply.b_nextstain or 0) > CurTime() then return end
		ply.b_nextstain = CurTime() + 0.25
		
		net.Start("vms_footstep")
			net.WriteVector(pos)
		net.Send(ply)
	end)
	
	hook.Add("EntityTakeDamage", "VMS_TakeDamage", function(ent, dmginfo)
		if !vms_sv_enable:GetBool() then return end
		
		local dmgtype = dmginfo:GetDamageType()
		if VMS.DMGBlacklist[dmgtype] then return end
		local dmg = dmginfo:GetDamage()
		-- RMH: MaxHealth 0 (props etc.) divided by zero -> NaN scale
		local scale = math.Clamp(dmg / (math.max(ent:GetMaxHealth(), 1) / 5), 0, 2)
		
		if ent:IsPlayer() and ent:GetInfoNum("vms_cl_enable", 1) == 1 then
			if dmgtype == DMG_BLAST then
				for i = 1, math.random(2, 3) do
					SendViewModelDecal(ent, scale * 0.8, table.Random(VMS.WalkTextures["dirt"]))
				end
			end
			
			local tex = GetBloodTexture(ent)
			
			local att = dmginfo:GetAttacker() -- RMH: NULL attacker guard
			if IsValid(att) and att:GetClass() == "npc_antlion_worker" and dmgtype == DMG_ACID then -- Antlion workers spit acid...
				tex = GetBloodTexture(dmginfo:GetAttacker())
			end
			
			if tex then
				SendViewModelDecal(ent, scale, tex)
			end
		end
		
		local range = vms_sv_distance:GetInt()
		if ent.Type == "ai" or ent:IsNPC() or type(ent) == "NextBot" or ent:IsPlayer() then -- NPCs, SNPCs, NextBots, Players
			for _,ply in pairs(ents.FindInSphere(ent:GetPos(), range)) do
				-- RMH: skip dead players / TTT spectators (they have no viewmodel; it was wasted net traffic)
				if IsValid(ply) and ply:IsPlayer() and ply != ent and ply:Alive() and (not ply.IsSpec or not ply:IsSpec()) and ply:GetInfoNum("vms_cl_enable", 1) == 1  then
					local dist = (ply:EyePos() - ent:GetPos()):Length()
					
					local tex = GetBloodTexture(ent)
					
					if tex then
						SendViewModelDecal(ply, 0.5 * scale * (1 - (dist / range)), tex) -- Mama, just killed a man
					end
				end
			end
		end
	end)
	
	hook.Add("PlayerDeath", "VMS_PlayerDeath", function(ply)
		net.Start("vms_clear")
		net.Send(ply)
	end)
else
	local vms_cl_enable = GetConVar("vms_cl_enable")
	local vms_cl_step = GetConVar("vms_cl_step")
	local vms_cl_oneclean = GetConVar("vms_cl_oneclean")
	local vms_cl_rain = GetConVar("vms_cl_rain")
	local vms_cl_nodecal = GetConVar("vms_cl_nodecal")
	local vms_cl_scale = GetConVar("vms_cl_scale")
	local vms_cl_time = GetConVar("vms_cl_time")
	local vms_cl_dev = GetConVar("vms_cl_dev")
	local vms_cl_beans = GetConVar("vms_cl_beans")
	
	if vms_cl_enable == nil then
		vms_cl_enable = CreateClientConVar("vms_cl_enable", "1", true, true, "Whether Viewmodel Stains should be enabled")
	end
	if vms_cl_step == nil then
		vms_cl_step = CreateClientConVar("vms_cl_step", "1", true, true, "Whether stains should be applied when walking in mud etc.")
	end
	if vms_cl_crouchonly == nil then
		vms_cl_crouchonly = CreateClientConVar("vms_cl_crouchonly", "0", true, true, "If enabled, only crouch-walking will create mud stains etc.")
	end
	if vms_cl_oneclean == nil then
		vms_cl_oneclean = CreateClientConVar("vms_cl_oneclean", "1", true, false, "Whether only the currently held weapon should be cleaned")
	end
	if vms_cl_rain == nil then
		vms_cl_rain = CreateClientConVar("vms_cl_rain", "1", true, false, "Whether rain should be able to wipe off stains")
	end
	if vms_cl_nodecal == nil then
		vms_cl_nodecal = CreateClientConVar("vms_cl_nodecal", "1", true, false, "Whether the $nodecal parameter should be ignored")
	end
	if vms_cl_scale == nil then
		vms_cl_scale = CreateClientConVar("vms_cl_scale", "1", true, false, "Scale of viewmodel stains")
	end
	if vms_cl_time == nil then
		vms_cl_time = CreateClientConVar("vms_cl_time", "120", true, false, "Time before all stains are cleared. 0 means until manually cleaned or death")
	end
	if vms_cl_dev == nil then
		vms_cl_dev = CreateClientConVar("vms_cl_dev", "0", false, false, "Enable developer mode. I advice you to leave this alone")
	end
	if vms_cl_beans == nil then
		vms_cl_beans = CreateClientConVar("vms_cl_beans", "0", false, false, "beans")
	end
	
	local stainvars = {}
	local stainscale = {
		["alien"] = 0.16,
		["blood"] = 0.16,
		["dirt"] = 0.07,
		["mud"] = 0.11,
		["sand"] = 0.1,
		["snow"] = 0.11
	}
	
	for k,v in pairs(stainscale) do
		if GetConVar("vms_cl_"..k) == nil then
			CreateClientConVar("vms_cl_"..k, v, true, false, "Scale of "..k.."-stains when walking")
		end
		stainvars[k] = GetConVar("vms_cl_"..k)
	end
	
	cvars.AddChangeCallback("vms_cl_enable", function(con, old, new)
		if new == "0" then
			VMS.ClearViewModelStains()
		end
	end, "vms_cl_enable_identifier")
	
	-- RMH: one render target is created PER stained viewmodel material and is never freed. At 1080p the old
	-- formula gave 1024x1024 (4 MB each), at 4K 2048x2048 (16 MB each), and below 512px height 0 (broken).
	-- With dozens of weapons that is hundreds of MB of VRAM on low-end machines; 512 looks the same for stains.
	VMS.RTSize = math.Clamp(math.Truncate(math.min(ScrW(), ScrH()) / 512) * 512, 256, 512)
	VMS.WipeTime = 0
	VMS.RainTime = 0
	VMS.ProneTime = 0
	
	VMS.MATEnums = {
		[MAT_ALIENFLESH]    = "alien",
		[MAT_ANTLION]       = "alien",
		[MAT_FLESH]         = "blood",
		[MAT_BLOODYFLESH]   = "blood",
		[MAT_GRASS]         = "dirt",
		[MAT_DIRT]          = "mud",
		[MAT_SLOSH]         = "mud",
		[MAT_SAND]          = "sand",
		[MAT_SNOW]      	= "snow"
	}
	
	
	-- Helper functions
	local sin,cos,rad = math.sin,math.cos,math.rad
	function VMS.GeneratePolyCircle(x, y, radius, quality)
		local circle = {}
		local tmp = 0
		local s,c
		for i = 1, quality do
			tmp = rad(i * 360) / quality
			s = sin(tmp)
			c = cos(tmp)
			circle[i] = {x = x + c * radius, y = y + s * radius, u = (c + 1) / 2, v = (s + 1) / 2}
		end
		return circle
	end
	
	function VMS.GetModelMaterials(mdl)
		if !VMS.Materials[mdl:GetModel()] then return {} end
		local mats = {}
		for _,v in pairs(VMS.Materials[mdl:GetModel()]) do
			if VMS.MatCache[v] then
				table.insert(mats, VMS.MatCache[v])
			end
		end
		return mats
	end
	
	function VMS.GetViewModels()
		local ply = LocalPlayer()
		local wep = ply:GetActiveWeapon()
		
		local mdls = {}
		
		table.insert(mdls, ply:GetViewModel()) -- Some worldmodels use viewmodel textures, nothing I can fix
		table.insert(mdls, ply:GetHands()) -- Viewmodel hands
		
		table.insert(mdls, UH_Gren) -- Underhell grenades
		table.insert(mdls, UH_LeftHandFlash) -- Underhell flashlight
		
		if IsValid(wep) then
			table.insert(mdls, wep.Wep) -- FAS:2.0 VM
			table.insert(mdls, wep.Gren) -- FAS:2.0 Grenade
			table.insert(mdls, wep.CW_VM) -- CW:2.0 VM
			table.insert(mdls, wep.CW_GREN) -- CW:2.0 Grenade
			
			if wep.AttachmentModelsVM then -- CW:2.0 Attachments
				for _,data in pairs(wep.AttachmentModelsVM) do
					table.insert(mdls, data.ent)
				end
			end
			
			if wep.VElements then -- TFA Attachments among other things
				for _,data in pairs(wep.VElements) do
					if !data.curmodel then continue end
					
					table.insert(mdls, data.curmodel)
				end
			end
		end
		
		return mdls
	end
	
	
	-- Apply and remove per model
	function VMS.AddModelStain(vm, sc, tex)
		if !IsValid(vm) then return end
		
		local scale = math.Clamp((sc or 0.5), 0, 1)
		local mdl = vm:GetModel()
		if !mdl then return end
		
		if !VMS.Materials[mdl] then
			VMS.Materials[mdl] = vm:GetMaterials()
		end
        local mats = VMS.Materials[mdl]
		
		for _,v in pairs(mats) do
			if string.find(v, "reticle") or string.find(v, "lens") or string.find(v, "scope") or string.find(v, "sight") then continue end -- Lenses should be clean
			
			if VMS.MatCache[v] == nil then
				local r = file.Exists(v, "GAME") and file.Read(v, "GAME") or ""

				if string.find(r, "translucent") or string.find(r, "alphatest") or !vms_cl_nodecal:GetBool() and string.find(r, "nodecal") then
					VMS.MatCache[v] = false
				else
					VMS.MatCache[v] = Material(v)
				end
			end
			
			local mat = VMS.MatCache[v]
			if !mat then continue end
			
			local name = mat:GetName()
			local olddetail = mat:GetTexture("$detail")
			
			local rt = GetRenderTargetEx("vms_rt_"..util.CRC(name), VMS.RTSize, VMS.RTSize, RT_SIZE_OFFSCREEN, MATERIAL_RT_DEPTH_SHARED, 0, CREATERENDERTARGETFLAGS_HDR, IMAGE_FORMAT_ARGB8888)
			
			render.PushRenderTarget(rt)
			
			if olddetail and olddetail != rt and olddetail:GetName() != rt:GetName() then
				render.Clear(0, 0, 0, 0, true)
			end
			
			local size = VMS.RTSize * scale
			local x,y = math.random(0, VMS.RTSize), math.random(0, VMS.RTSize)
			local rot = math.Rand(-180, 180)
			
			cam.Start2D()
				surface.SetDrawColor( 255, 255, 255, 255 )
				surface.SetTexture( tex )
				surface.DrawTexturedRectRotated( x, y, size, size, rot )
			cam.End2D()
			
			render.PopRenderTarget()
			
			local blend = 0
			if mat != rt and olddetail and olddetail != rt and olddetail:GetName() != rt:GetName() then
				VMS.Details[name] = {}
				VMS.Details[name].detail = olddetail
				VMS.Details[name].scale = mat:GetFloat("$detailscale") or 1
				VMS.Details[name].blendfactor = mat:GetFloat("$detailblendfactor") or 0
				blend = mat:GetInt("$detailblendmode") or 0
				VMS.Details[name].blendmode = blend
			end
			
			if blend > 0 then continue end
			
			mat:SetTexture("$detail", rt)
			mat:SetFloat("$detailscale", 1)
			mat:SetFloat("$detailblendfactor", 1)
			mat:SetInt("$detailblendmode", 2)
		end
	end
	
	function VMS.AddModelRaindrop(vm, sc)
		if !IsValid(vm) then return end
		
		local scale = math.Clamp((sc or 0.5), 0, 1)
		local mdl = vm:GetModel()
		if !mdl then return end
		local mats = VMS.Materials[mdl] -- Model never got dirty in the first place
		if !mats then return end
		
		for _,v in pairs(mats) do
			local mat = VMS.MatCache[v]
			if !mat then continue end -- This material has never been cleaner
			
			local name = mat:GetName()
			local olddetail = mat:GetTexture("$detail")
			
			local rt = GetRenderTargetEx("vms_rt_"..util.CRC(name), VMS.RTSize, VMS.RTSize, RT_SIZE_OFFSCREEN, MATERIAL_RT_DEPTH_SHARED, 0, CREATERENDERTARGETFLAGS_HDR, IMAGE_FORMAT_ARGB8888)
			
			if olddetail and olddetail != rt and olddetail:GetName() != rt:GetName() then continue end -- This rendertarget has just been cleaned
			
			render.PushRenderTarget(rt)
			
			local radius = VMS.RTSize * scale
			local x,y = math.random(0, VMS.RTSize), math.random(0, VMS.RTSize)
			local rot = math.Rand(-180, 180)
			
			render.SetStencilEnable( true )
			render.ClearStencil()
			render.SetStencilWriteMask( 184 )
			render.SetStencilTestMask( 184 )

			render.SetStencilReferenceValue( 57 )
			render.SetStencilCompareFunction( STENCIL_ALWAYS )
			render.SetStencilPassOperation( STENCIL_REPLACE )

			cam.Start2D()
				surface.SetDrawColor(255, 255, 255, 255)
				surface.DrawPoly( VMS.GeneratePolyCircle(x, y, radius * 0.75, 25) )
			cam.End2D()

			render.SetStencilCompareFunction( STENCIL_EQUAL )
			
			render.ClearBuffersObeyStencil( 0, 0, 0, 0, false )
			
			cam.Start2D()
				surface.SetDrawColor( 255, 255, 255, 25 )
				surface.SetTexture( surface.GetTextureID("effects/bubble") )
				surface.DrawTexturedRectRotated( x, y, radius * 2, radius * 2, rot )
			cam.End2D()
			
			render.SetStencilEnable( false )
			
			render.PopRenderTarget()
			
			local blend = 0
			if mat and mat != rt and mat:GetTexture("$detail") != rt and olddetail and olddetail != rt and olddetail:GetName() != rt:GetName() then
				VMS.Details[name] = {}
				VMS.Details[name].detail = olddetail
				VMS.Details[name].blendfactor = mat:GetFloat("$detailblendfactor") or 0
				blend = mat:GetInt("$detailblendmode") or 0
				VMS.Details[name].blendmode = blend
				VMS.Details[name].scale = mat:GetFloat("$detailscale") or 1
			end
			
			if blend > 0 then continue end
			
			mat:SetTexture("$detail", rt)
			mat:SetFloat("$detailscale", 1)
			mat:SetFloat("$detailblendfactor", 1)
			mat:SetInt("$detailblendmode", 2)
		end
	end
	
	
	-- Clearing and fading materials
	function VMS.ClearViewModelStains(specific)
		local mats = VMS.MatCache
		if specific then
			mats = {}
			local mdls = VMS.GetViewModels()
			for _,mdl in pairs(mdls) do
				table.Add(mats, VMS.GetModelMaterials(mdl))
			end
		end
		
		for _,mat in pairs(mats) do
			local v = VMS.Details[mat:GetName()]
			if v then
				local tex = v.detail
				if tex and !string.find(tex:GetName(), "error") then
					mat:SetTexture("$detail", tex)
				else
					mat:SetString("$detail", "")
				end
				mat:SetFloat("$detailscale", v.scale or 1)
				mat:SetFloat("$detailblendfactor", v.blendfactor or 0)
				mat:SetInt("$detailblendmode", v.blendmode or 0)
			else
				mat:SetString("$detail", "")
				mat:SetFloat("$detailscale", 1)
				mat:SetFloat("$detailblendfactor", 0)
				mat:SetInt("$detailblendmode", 0)
			end
		end
	end
	
	function VMS.FadeViewModelStains(specific)
		if VMS.WipeTime < CurTime() then
			VMS.WipeTime = CurTime() + 1
			
			timer.Simple(1, function() VMS.ClearViewModelStains(specific) end)
		end
	end
	
	
	-- Applying and removing from the entire viewmodel
	function VMS.ApplyViewModelStains(sc, tex)
		if !vms_sv_enable:GetBool() then return end
		if !vms_cl_enable:GetBool() then return end
		if LocalPlayer():WaterLevel() >= 3 then return end
		
		vlastclean = CurTime()
		
        local scale = sc * vms_cl_scale:GetFloat()
        
        local beans = vms_cl_beans:GetBool() or os.date("%d-%m") == "01-04"
        local texID = surface.GetTextureID(beans and "vmdecals/beans" or tex)
		
		for _,mdl in pairs(VMS.GetViewModels()) do
			VMS.AddModelStain(mdl, scale, texID)
		end
	end
	
	function VMS.ApplyViewModelRaindrops(scale)
		if !vms_sv_enable:GetBool() then return end
		if !vms_cl_enable:GetBool() then return end
		if LocalPlayer():WaterLevel() >= 3 then return end
		
		for _,mdl in pairs(VMS.GetViewModels()) do
			VMS.AddModelRaindrop(mdl, scale)
		end
	end
	
	function VMS.ApplyFootstepStains(scale, mat)
		local snowing = StormFox and StormFox.GetWeatherID() == "rain" and StormFox.GetNetworkData("Temperature", 20) < 0 and StormFox.Env.IsOutside()
		
		local enum = VMS.MATEnums[mat]
		if enum then
			if stainvars[enum]:GetFloat() > 0 then
				VMS.ApplyViewModelStains(scale * stainvars[enum]:GetFloat(), table.Random(VMS.WalkTextures[enum]))
			end
		end
	end
	
	
	-- Hooks
	hook.Add("HUDPaint", "VMS_DevHUD", function()
		if !vms_cl_dev:GetBool() then return end
		
		local size = ScrH() / 5
		local height = ScrH()
		
		local x,y = 0,0
		for _,mat in pairs(VMS.MatCache) do
			surface.SetDrawColor(255, 255, 255)
			surface.SetMaterial( mat )
			surface.DrawTexturedRect( x, y, size, size )
			
			y = y + size
			if y >= height then
				x = x + size
				y = 0
			end
		end
	end)
	
	hook.Add("Think", "VMS_Think", function()
		if !vms_sv_enable:GetBool() then return end
		if !vms_cl_enable:GetBool() then return end
		
		if LocalPlayer():WaterLevel() >= 3 then
			VMS.FadeViewModelStains(vms_cl_oneclean:GetBool())
		end
		
		if vms_cl_rain:GetBool() and StormFox and StormFox.GetWeatherID() == "rain" and StormFox.Env.IsOutside() then
			if VMS.RainTime < CurTime() then
				if StormFox.GetNetworkData("Temperature", 20) < 0 then
					VMS.RainTime = CurTime() + 0.25
					VMS.ApplyViewModelStains(0.04, table.Random(VMS.WalkTextures["snow"]))
				else
					VMS.RainTime = CurTime() + 0.1
					VMS.ApplyViewModelRaindrops(0.02 + math.Rand(0, 0.02))
				end
			end
		end
		
		if LocalPlayer().IsProne and LocalPlayer():IsProne() and LocalPlayer():GetVelocity():LengthSqr() > 1 and (VMS.ProneTime or 0) < CurTime() then
			VMS.ProneTime = CurTime() + 0.6
			
			local trace = {}
			trace.start = EyePos()
			trace.endpos = trace.start + Vector(0, 0, -32)
			trace.filter = {LocalPlayer(), LocalPlayer():GetActiveWeapon()}
			local tr = util.TraceLine(trace)
			
			if tr.HitWorld then
				VMS.ApplyFootstepStains(2, tr.MatType)
			end
		end
		
		if VMS.WipeTime > CurTime() then -- Gradually clean the viewmodel
			local p = VMS.WipeTime - CurTime()
			
			local mats = VMS.MatCache
			if vms_cl_oneclean:GetBool() then
				mats = {}
				local mdls = VMS.GetViewModels()
				for _,mdl in pairs(mdls) do
					table.Add(mats, VMS.GetModelMaterials(mdl))
				end
			end
			
			for _,mat in pairs(mats) do
				mat:SetFloat("$detailblendfactor", p)
			end
		end
		
		local num = vms_cl_time:GetFloat()
		if num != 0 and vlastclean then
			if vlastclean < CurTime() - num then
				vlastclean = nil
				VMS.FadeViewModelStains()
			end
		end
	end)
	
	hook.Add("PostCleanupMap", "VMS_Cleanup", function()
		VMS.ClearViewModelStains()
	end)
	
	
	-- Networking
	net.Receive("vms_add", function(len)
		local scale = net.ReadFloat()
		local tex = net.ReadString()
		
		VMS.ApplyViewModelStains(scale, tex)
	end)
	
	net.Receive("vms_footstep", function(len)
		local pos = net.ReadVector()
		
		if LocalPlayer():WaterLevel() > 0 then return end
		
		local trace = {}
		trace.start = pos
		trace.endpos = pos + Vector(0, 0, -12)
		trace.filter = {LocalPlayer(), LocalPlayer():GetActiveWeapon()}
		local tr = util.TraceLine(trace)
		
		if tr.HitWorld then
			VMS.ApplyFootstepStains(LocalPlayer():Crouching() and 2 or 1, tr.MatType)
		end
	end)
	
	net.Receive("vms_clear", function(len)
		VMS.ClearViewModelStains()
	end)
	
	
	-- Commands
	concommand.Add("vms_clear", function(ply, cmd, args)
		VMS.ClearViewModelStains()
	end)
	
	concommand.Add("vms_clearcurrent", function(ply, cmd, args)
		VMS.ClearViewModelStains(true)
	end)
	
	
	-- Settings panel
	local function VMSAdminSettingsPanel(panel)
		panel:ClearControls()
		
		panel:AddControl("CheckBox", {
			Label = "Enable viewmodel stains",
			Command = "vms_sv_enable"
		})
		
		panel:AddControl("CheckBox", {
			Label = "Enable dirt on viewmodels",
			Command = "vms_sv_step"
		})
		
		panel:AddControl("CheckBox", {
			Label = "Force stains to only appear when crouched",
			Command = "vms_sv_crouchonly"
		})
		
		panel:AddControl( "Slider", {
			Label = "Spurt distance",
			Command = "vms_sv_distance",
			Min = 0,
			Max = 300
		})
	end
	
	local function VMSSettingsPanel(panel)
		panel:ClearControls()
		
		panel:AddControl("CheckBox", {
			Label = "Enable viewmodel stains on client",
			Command = "vms_cl_enable"
		})
		
		panel:AddControl("CheckBox", {
			Label = "Enable dirt on client",
			Command = "vms_cl_step"
		})
		
		panel:AddControl("CheckBox", {
			Label = "Only stain when crouched",
			Command = "vms_cl_crouchonly"
		})
		
		panel:AddControl("CheckBox", {
			Label = "Only clean the current viewmodel",
			Command = "vms_cl_oneclean"
		})
		
		if StormFox then
			panel:AddControl("CheckBox", {
				Label = "Enable rain cleansing",
				Command = "vms_cl_rain"
			})
		end
		
		panel:AddControl("CheckBox", {
			Label = "Ignore the $nodecal parameter",
			Command = "vms_cl_nodecal"
		})
		
		panel:AddControl( "Slider", {
			Label = "Stain scale",
			Command = "vms_cl_scale",
			Type = "Float",
			Min = 0.01,
			Max = 4
		})
		
		panel:AddControl( "Slider", {
			Label = "Stain lifetime",
			Command = "vms_cl_time",
			Min = 0,
			Max = 600
		})
		
		panel:AddControl("Button", {
			Label = "Clear current viewmodel",
			Command = "vms_clearcurrent"
		})
		
		panel:AddControl("Button", {
			Label = "Clear all viewmodels",
			Command = "vms_clear"
		})
	end
	
	local function VMSOptionsPanel(panel)
		panel:ClearControls()
		
		local cmd = ""
		for k,v in pairs(stainscale) do
			panel:AddControl("Slider", {
				Label = k.."-stain scale",
				Command = "vms_cl_"..k,
				Type = "Float",
				Min = 0,
				Max = 1
			})
			cmd = cmd.."vms_cl_"..k.." "..v.."\n"
		end
		
		panel:AddControl("Button", {
			Label = "Reset settings",
			Command = cmd
		})
	end
	
	hook.Add("PopulateToolMenu", "VMS_CVars", function()
		spawnmenu.AddToolMenuOption("Options", "Viewmodel Stains", "VMS_Admin", "Admin Settings", "", "", VMSAdminSettingsPanel)
		spawnmenu.AddToolMenuOption("Options", "Viewmodel Stains", "VMS_Setting", "Settings", "", "", VMSSettingsPanel)
		spawnmenu.AddToolMenuOption("Options", "Viewmodel Stains", "VMS_Stains", "Stains", "", "", VMSOptionsPanel)
	end)
end