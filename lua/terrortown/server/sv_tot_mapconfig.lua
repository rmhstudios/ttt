-- Town of Terror - Map Config Menu (SERVER) - saves/loads each group as its own JSON file

util.AddNetworkString("totmapconfig_save")
util.AddNetworkString("totmapconfig_delete")
util.AddNetworkString("totmapconfig_request")
util.AddNetworkString("totmapconfig_data")
util.AddNetworkString("totmapconfig_prefixes_request")
util.AddNetworkString("totmapconfig_prefixes_data")
util.AddNetworkString("totmapconfig_prefixes_save")
util.AddNetworkString("totmapconfig_content_request")
util.AddNetworkString("totmapconfig_content_data")

local SAVE_DIR = "totmapconfig"

-- deliberately not inside SAVE_DIR, since that folder's *.json glob treats every file as a saved group
local PREFIX_FILE = "tot_map_prefixes.json"

local function LoadMapPrefixes()
	local json = file.Exists(PREFIX_FILE, "DATA") and file.Read(PREFIX_FILE, "DATA")
	local prefixes = json and util.JSONToTable(json)
	return prefixes or { "ttt_", "cs_" }
end

local function EnsureSaveDir()
	if not file.IsDir(SAVE_DIR, "DATA") then
		file.CreateDir(SAVE_DIR)
	end
end

-- RMH: the three *_request receivers answered ANY player with no rate limit. totmapconfig_request reads every group
-- file and content_request scans maps/*.bsp + all weapons/entities - a non-admin could spam them to lag the server
-- and read the admin configs. Only the admin-only menus send them, so they now require admin + a 0.5s per-player cooldown.
-- (prefixes_request keeps answering everyone - tiny reply - but is rate-limited too.)
local function RateLimited(ply, key, delay)
	local now = CurTime()
	ply.RMH_TOTMapCfgNext = ply.RMH_TOTMapCfgNext or {}
	if (ply.RMH_TOTMapCfgNext[key] or 0) > now then return true end
	ply.RMH_TOTMapCfgNext[key] = now + delay
	return false
end

-- groupname becomes part of a file path - reject anything that could escape SAVE_DIR
local function IsSafeGroupName(groupname)
	return groupname ~= "" and not string.find(groupname, "[/\\]") and not string.find(groupname, "%.%.")
end

net.Receive("totmapconfig_save", function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end

	local groupname = net.ReadString()
	local json = net.ReadString()
	if not IsSafeGroupName(groupname) then return end

	EnsureSaveDir()
	file.Write(SAVE_DIR .. "/" .. groupname .. ".json", json)
end)

net.Receive("totmapconfig_delete", function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end

	local groupname = net.ReadString()
	if not IsSafeGroupName(groupname) then return end

	local path = SAVE_DIR .. "/" .. groupname .. ".json"
	if file.Exists(path, "DATA") then
		file.Delete(path)
	end
end)

net.Receive("totmapconfig_request", function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end -- RMH: admin-only
	if RateLimited(ply, "request", 0.5) then return end

	EnsureSaveDir()

	local files = file.Find(SAVE_DIR .. "/*.json", "DATA") or {}

	-- RMH: a net message holds 64 KB; with many saved maps the old version errored and sent nothing at all
	local out, bytes = {}, 0
	for _, fname in ipairs(files) do
		local name, body = string.StripExtension(fname), file.Read(SAVE_DIR .. "/" .. fname, "DATA") or ""
		bytes = bytes + #name + #body + 2
		if bytes > 60000 then break end
		out[#out + 1] = {name, body}
	end

	net.Start("totmapconfig_data")
	net.WriteUInt(#out, 16)
	for _, e in ipairs(out) do
		net.WriteString(e[1])
		net.WriteString(e[2])
	end
	net.Send(ply)
end)

net.Receive("totmapconfig_prefixes_request", function(len, ply)
	if not IsValid(ply) then return end
	if RateLimited(ply, "prefixes", 0.5) then return end -- RMH

	local prefixes = LoadMapPrefixes()

	net.Start("totmapconfig_prefixes_data")
	net.WriteUInt(#prefixes, 8)
	for _, prefix in ipairs(prefixes) do
		net.WriteString(prefix)
	end
	net.Send(ply)
end)

net.Receive("totmapconfig_prefixes_save", function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end

	local count = net.ReadUInt(8)
	local prefixes = {}
	for i = 1, count do
		table.insert(prefixes, net.ReadString())
	end

	file.Write(PREFIX_FILE, util.TableToJSON(prefixes))
end)

-- the admin's own client has no business deciding what exists on this server, since its own install can differ
net.Receive("totmapconfig_content_request", function(len, ply)
	if not IsValid(ply) or not ply:IsAdmin() then return end -- RMH: admin-only
	if RateLimited(ply, "content", 0.5) then return end

	local prefixes = LoadMapPrefixes()
	local maps = {}
	for _, f in ipairs(file.Find("maps/*.bsp", "GAME") or {}) do
		local name = string.StripExtension(f)
		for _, prefix in ipairs(prefixes) do
			if string.StartWith(name, prefix) then
				table.insert(maps, name)
				break
			end
		end
	end
	table.sort(maps)

	-- mirrors cl_tot_mapconfig.lua's weapon-pool filter, just resolved server-side
	local weapon_classes = {}
	for _, w in pairs(weapons.GetList()) do
		if w and (w.AutoSpawnable or w.Totmapweapon) and not WEPS.IsEquipment(w) then
			table.insert(weapon_classes, WEPS.GetClass(w))
		end
	end

	local ammo_classes = {}
	for cls, v in pairs(scripted_ents.GetList()) do
		local t = v.t or v
		if t and t.AutoSpawnable then
			table.insert(ammo_classes, cls)
		end
	end

	local shop_classes = {}
	for _, w in pairs(weapons.GetList()) do
		if w and w.CanBuy and #w.CanBuy > 0 then
			table.insert(shop_classes, WEPS.GetClass(w))
		end
	end

	net.Start("totmapconfig_content_data")
	net.WriteUInt(#maps, 16)
	for _, m in ipairs(maps) do net.WriteString(m) end
	net.WriteUInt(#weapon_classes, 16)
	for _, c in ipairs(weapon_classes) do net.WriteString(c) end
	net.WriteUInt(#ammo_classes, 16)
	for _, c in ipairs(ammo_classes) do net.WriteString(c) end
	net.WriteUInt(#shop_classes, 16)
	for _, c in ipairs(shop_classes) do net.WriteString(c) end
	net.Send(ply)
end)
