local EVENT = {}
EVENT.Title = "All Seeing I"
EVENT.Description = "The Informant’s scanner identifies targets instantaneously"
EVENT.id = "allseeingi"
EVENT.Categories = {"biased_traitor","biased","moderateimpact"}

CreateConVar("randomat_allseeingi_informantscannertime", "0.1", {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Time in seconds to scan a target (def. 0.1)", 0,10)


local function SetScantime(scantime)
    if scantime == nil then return end
	RunConsoleCommand("ttt_informant_scanner_time", scantime)
end


function EVENT:Begin()
	self.defaultScantime = GetConVar("ttt_informant_scanner_time"):GetFloat() --remembers old scanner time for reseting at the end of the round
	local scantime = GetConVar("randomat_allseeingi_informantscannertime"):GetFloat() --sets scanner time to whatever is defined by the randomat's convar
	SetScantime(scantime)
end	


function EVENT:End()
	-- RMH: these were accidental globals
	SetScantime(self.defaultScantime)
	self.defaultScantime = nil
end


function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"scantime"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end

    return sliders
end


function EVENT:Condition()
    -- Don't allow this if Informant role is disabled
    if not Randomat:CanRoleSpawn(ROLE_INFORMANT) then -- RMH: the convar does not exist when the role is missing
        return false
    end

	---AND
    local has_informant = false
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_INFORMANT then
            has_informant = true
        end
    end

    -- Only run this event if we have an Informant alive
    return has_informant
end

Randomat:register(EVENT)