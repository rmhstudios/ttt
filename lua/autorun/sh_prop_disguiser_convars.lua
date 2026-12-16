-- RMH balance: 10 s as a prop (at half health) then 30 s of cooldown was too short to hide or set up an ambush;
-- now 20 s / 20 s (originals 10 / 30)
CreateConVar("ttt_prop_disguiser_time", 20, {FCVAR_NOTIFY, FCVAR_ARCHIVE})
CreateConVar("ttt_prop_disguiser_cooldown", 20, {FCVAR_NOTIFY, FCVAR_ARCHIVE})
CreateConVar("ttt_prop_disguiser_min_prop_size", 5, {FCVAR_NOTIFY, FCVAR_ARCHIVE})
CreateConVar("ttt_prop_disguiser_max_prop_size", 100, {FCVAR_NOTIFY, FCVAR_ARCHIVE})

hook.Add('TTTUlxInitCustomCVar', 'TTTdisguiserInitRWCVar', function(name)
	ULib.replicatedWritableCvar('ttt_prop_disguiser_time', 'rep_ttt_prop_disguiser_time', GetConVar('ttt_prop_disguiser_time'):GetInt(), true, false, name)
	ULib.replicatedWritableCvar('ttt_prop_disguiser_cooldown', 'rep_ttt_prop_disguiser_cooldown', GetConVar('ttt_prop_disguiser_cooldown'):GetInt(), true, false, name)
	ULib.replicatedWritableCvar('ttt_prop_disguiser_min_prop_size', 'rep_ttt_prop_disguiser_min_prop_size', GetConVar('ttt_prop_disguiser_min_prop_size'):GetInt(), true, false, name)
	ULib.replicatedWritableCvar('ttt_prop_disguiser_max_prop_size', 'rep_ttt_prop_disguiser_max_prop_size', GetConVar('ttt_prop_disguiser_max_prop_size'):GetInt(), true, false, name)
end)

if SERVER then
	AddCSLuaFile()

	-- ConVar replication is broken in GMod, so we do this, at least Alf added a hook!
	-- I don't like it any more than you do, dear reader. Copycat!
	hook.Add("TTT2SyncGlobals", "ttt_prop_disguiser_sync_convars", function()
		SetGlobalInt("ttt_prop_disguiser_time", GetConVar("ttt_prop_disguiser_time"):GetInt())
		SetGlobalInt("ttt_prop_disguiser_cooldown", GetConVar("ttt_prop_disguiser_cooldown"):GetInt())
		SetGlobalInt("ttt_prop_disguiser_min_prop_size", GetConVar("ttt_prop_disguiser_min_prop_size"):GetInt())
		SetGlobalInt("ttt_prop_disguiser_max_prop_size", GetConVar("ttt_prop_disguiser_max_prop_size"):GetInt())
    end)

    -- RMH: "TTT2SyncGlobals" only exists in TTT2, so under vanilla TTT the globals were never set and the
    -- weapon always used its hard-coded defaults, ignoring the server's convars. Sync them ourselves.
    local function RMH_SyncPDGlobals()
		SetGlobalInt("ttt_prop_disguiser_time", GetConVar("ttt_prop_disguiser_time"):GetInt())
		SetGlobalInt("ttt_prop_disguiser_cooldown", GetConVar("ttt_prop_disguiser_cooldown"):GetInt())
		SetGlobalInt("ttt_prop_disguiser_min_prop_size", GetConVar("ttt_prop_disguiser_min_prop_size"):GetInt())
		SetGlobalInt("ttt_prop_disguiser_max_prop_size", GetConVar("ttt_prop_disguiser_max_prop_size"):GetInt())
    end
    hook.Add("InitPostEntity", "RMH_PropDisguiserSyncGlobals", RMH_SyncPDGlobals)
    hook.Add("TTTPrepareRound", "RMH_PropDisguiserSyncGlobals", RMH_SyncPDGlobals)

    cvars.AddChangeCallback("ttt_prop_disguiser_time", function(cv, old, new)
		SetGlobalInt("ttt_prop_disguiser_time", tonumber(new))
	end)
    cvars.AddChangeCallback("ttt_prop_disguiser_cooldown", function(cv, old, new)
		SetGlobalInt("ttt_prop_disguiser_cooldown", tonumber(new))
	end)
    cvars.AddChangeCallback("ttt_prop_disguiser_min_prop_size", function(cv, old, new)
		SetGlobalInt("ttt_prop_disguiser_min_prop_size", tonumber(new))
	end)
    cvars.AddChangeCallback("ttt_prop_disguiser_max_prop_size", function(cv, old, new)
		SetGlobalInt("ttt_prop_disguiser_max_prop_size", tonumber(new))
	end)
    
end

if CLIENT then
	hook.Add('TTTUlxModifyAddonSettings', 'TTT2DisguiserModifySettings', function(name)
		local tttrspnl = xlib.makelistlayout{w = 415, h = 318, parent = xgui.null}

		local tttrsclp = vgui.Create('DCollapsibleCategory', tttrspnl)
		tttrsclp:SetSize(390, 60)
		tttrsclp:SetExpanded(1)
		tttrsclp:SetLabel('Basic Settings')

		local tttrslst = vgui.Create('DPanelList', tttrsclp)
		tttrslst:SetPos(5, 25)
		tttrslst:SetSize(390, 150)
		tttrslst:SetSpacing(5)

		tttrslst:AddItem(xlib.makeslider{
			label = "ttt_prop_disguiser_time (Def. 10)",
			repconvar = "rep_ttt_prop_disguiser_time",
			min = 1, max = 100,
			parent = tttrslst
		})

		tttrslst:AddItem(xlib.makeslider{
			label = "ttt_prop_disguiser_cooldown (Def. 30)",
			repconvar = "rep_ttt_prop_disguiser_cooldown",
			min = 1, max = 100,
			parent = tttrslst
        })
        
		tttrslst:AddItem(xlib.makeslider{
			label = "ttt_prop_disguiser_min_prop_size (Def. 5)",
			repconvar = "ttt_prop_disguiser_min_prop_size",
			min = 1, max = 200,
			parent = tttrslst
		})
        
        tttrslst:AddItem(xlib.makeslider{
			label = "ttt_prop_disguiser_max_prop_size (Def. 100)",
			repconvar = "ttt_prop_disguiser_max_prop_size",
			min = 1, max = 200,
			parent = tttrslst
		})


		xgui.hookEvent('onProcessModules', nil, tttrspnl.processModules)
		xgui.addSubModule('Prop Disguiser', tttrspnl, nil, name)
	end)
end