-- RMH TTT - player model picker (server): remembers each player's model, puts it on them when they spawn, and
-- keeps detectives in the detective uniform. See sh_playermodels.lua.
--
-- When the model is put on:
--   * at every spawn (TTT's PlayerSetModel step), and right away when the choice changes while the player is dead,
--     spectating, or alive outside a round (preparation, round over)
--   * a choice changed while alive during a round waits for the next spawn: swapping outfits mid-round would let a
--     traitor shake off "the guy in the red jacket" (rmh_pm_midround 1: right away)
--   * at round start and whenever someone's role changes (any way: role tools, Randomat, admin commands), so a new
--     detective gets the uniform and a former detective gets their own model back
-- A model something else put on the player (a Randomat event, a disguise, the Jihad Bomb's charred body) is left
-- alone: the model is only switched when it is still the one this file put on.

local R = RMHTTT
local PM = R.PlayerModels

util.AddNetworkString("RMH_PM_Set")   -- client -> server: string model ("" = TTT's default)
util.AddNetworkString("RMH_PM_Mine")  -- server -> client: string model, bool waits for next spawn
util.AddNetworkString("RMH_PM_List")  -- server -> client: the models players may pick (compressed JSON)

if sql.Query([[CREATE TABLE IF NOT EXISTS rmh_playermodels (
	sid TEXT NOT NULL PRIMARY KEY,
	model TEXT NOT NULL,
	changed INTEGER NOT NULL
)]]) == false then
	R.Log("player models: could not create the rmh_playermodels table: %s", tostring(sql.LastError()))
end

local function SID(ply)
	local sid = ply:SteamID64()
	if not sid or sid == "" or sid == "0" then return nil end
	return sid
end

local function Load(ply)
	local sid = SID(ply)
	if not sid then return "" end
	local v = sql.QueryValue("SELECT model FROM rmh_playermodels WHERE sid = " .. sql.SQLStr(sid))
	return isstring(v) and PM.Norm(v) or ""
end

local function Save(ply, model)
	local sid = SID(ply)
	if not sid then return end
	if model == "" then
		sql.Query("DELETE FROM rmh_playermodels WHERE sid = " .. sql.SQLStr(sid))
	else
		sql.Query("INSERT OR REPLACE INTO rmh_playermodels (sid, model, changed) VALUES (" .. sql.SQLStr(sid) .. ", "
			.. sql.SQLStr(model) .. ", " .. os.time() .. ")")
	end
end

local function TTTDefault()
	local m = GAMEMODE and GAMEMODE.playermodel
	return PM.Norm(isstring(m) and m ~= "" and m or "models/player/phoenix.mdl")
end

-- the model this player should wear now
local function Wanted(ply)
	if PM.IsDetective(ply) then return PM.DetectiveModel() end
	local m = ply.rmh_pm_model
	if m and m ~= "" and PM.Allowed(m) then return m end
	return TTTDefault()
end

local function Put(ply, model)
	util.PrecacheModel(model)
	ply:SetModel(model)
	ply:SetupHands() -- first-person arms for the new model
	ply.rmh_pm_applied = model
end

-- force: put it on even if something else changed the model since we last did
local function Apply(ply, force)
	if not (IsValid(ply) and ply:Alive() and ply:IsTerror()) then return end
	ply.rmh_pm_det = PM.IsDetective(ply)
	local want = Wanted(ply)
	local cur = PM.Norm(ply:GetModel())
	if cur == want then ply.rmh_pm_applied = want return end
	if not force and ply.rmh_pm_applied and cur ~= ply.rmh_pm_applied then return end -- someone else's model
	Put(ply, want)
end
PM.Apply = Apply

local function SendMine(ply, waits)
	net.Start("RMH_PM_Mine")
	net.WriteString(ply.rmh_pm_model or "")
	net.WriteBool(waits == true)
	net.Send(ply)
end

-- the server's list goes to every player, so the picker shows exactly the models the server has and accepts
local list_data, list_key
local function SendList(target)
	local key = PM.ListKey()
	if list_key ~= key then
		local rows = {}
		for i, e in ipairs(PM.List()) do rows[i] = {e.name, e.label, e.model} end
		list_data, list_key = util.Compress(util.TableToJSON(rows)), key
	end
	if not list_data then return end
	net.Start("RMH_PM_List")
	net.WriteUInt(#list_data, 32)
	net.WriteData(list_data, #list_data)
	if target then net.Send(target) else net.Broadcast() end
end

hook.Add("PlayerInitialSpawn", "RMH_PlayerModels", function(ply)
	ply.rmh_pm_model = Load(ply)
	timer.Simple(3, function()
		if not IsValid(ply) then return end
		SendList(ply)
		SendMine(ply)
	end)
end)

-- a setting changed, or an addon registered models after start-up: send everyone the new list
timer.Create("RMH_PlayerModelList", 5, 0, function()
	if list_key and list_key ~= PM.ListKey() then SendList() end
end)

-- TTT calls PlayerSetModel on every spawn; returning true skips its default (which only sets the round's model)
hook.Add("PlayerSetModel", "RMH_PlayerModels", function(ply)
	if not IsValid(ply) then return end
	ply.rmh_pm_det = PM.IsDetective(ply)
	local want = Wanted(ply)
	if want == TTTDefault() then
		ply.rmh_pm_applied = want
		return -- TTT's own model: let TTT do it
	end
	util.PrecacheModel(want)
	ply:SetModel(want)
	ply:SetColor(color_white) -- what TTT's own PlayerSetModel also does (colour effects start from white)
	ply.rmh_pm_applied = want
	return true
end)

-- roles are handed out after everyone has spawned: detectives change into the uniform now
hook.Add("TTTBeginRound", "RMH_PlayerModels", function()
	for _, p in player.Iterator() do Apply(p, false) end
end)

hook.Add("TTTPlayerRoleChanged", "RMH_PlayerModels", function(ply)
	timer.Simple(0, function() Apply(ply, false) end)
end)

-- roles changed by code that doesn't run TTTPlayerRoleChanged (some Randomat events, admin tools): check once a
-- second whether anyone became or stopped being a detective
timer.Create("RMH_PlayerModels", 1, 0, function()
	if not PM.DetectiveModel() then return end
	for _, p in player.Iterator() do
		if p.rmh_pm_det ~= nil and p:Alive() and p:IsTerror() and PM.IsDetective(p) ~= p.rmh_pm_det then
			Apply(p, false)
		end
	end
end)

net.Receive("RMH_PM_Set", function(_, ply)
	local model = PM.Norm(string.sub(net.ReadString(), 1, 200))
	if (ply.rmh_pm_cd or 0) > CurTime() then return end
	ply.rmh_pm_cd = CurTime() + 1
	if model ~= "" and not PM.Allowed(model) then SendMine(ply) return end -- not on the list: resend the real one

	ply.rmh_pm_model = model
	Save(ply, model)

	local alive = ply:Alive() and ply:IsTerror()
	local waits = alive and GetRoundState() == ROUND_ACTIVE and not PM.cv_midround:GetBool()
	if alive and not waits then Apply(ply, true) end
	SendMine(ply, waits)
end)

concommand.Add("rmh_pm_reset", function(ply, _, args)
	-- admins: clear a player's model choice (by name or SteamID64), e.g. for an unfitting custom model
	if IsValid(ply) and not R.CanConfigure(ply) then return end
	local q = string.lower(string.Trim(args[1] or ""))
	if q == "" then return end
	local function Say(msg)
		msg = "[RMH TTT] " .. msg
		if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else print(msg) end
	end
	local found = false
	for _, p in player.Iterator() do
		if p:SteamID64() == q or string.find(string.lower(p:Nick()), q, 1, true) then
			found = true
			p.rmh_pm_model = ""
			Save(p, "")
			SendMine(p)
			Say("reset the player model of " .. p:Nick())
		end
	end
	if not found and string.match(q, "^7656%d+$") then
		-- a player who isn't on the server: clear the saved row
		sql.Query("DELETE FROM rmh_playermodels WHERE sid = " .. sql.SQLStr(q))
		Say("cleared the saved player model of " .. q)
	elseif not found then
		Say("no player matches \"" .. q .. "\"")
	end
end)
