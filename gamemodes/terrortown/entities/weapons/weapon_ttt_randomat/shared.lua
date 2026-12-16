if SERVER then
    AddCSLuaFile()
    util.AddNetworkString("TTT_ResetBuyableWeaponsCache")
end

if CLIENT then
    SWEP.PrintName = "Randomat-4000"
    SWEP.Slot = 7

    SWEP.ViewModelFOV = 60
    SWEP.ViewModelFlip = false

    SWEP.Icon = "VGUI/ttt/icon_randomat"
    SWEP.EquipMenuData = {
        type = "weapon",
        desc = "The Randomat-4000 will do something Random! \nWho guessed that!"
    }

    function SWEP:PrimaryAttack() end
end

if SERVER then
    CreateConVar("ttt_randomat_chooseevent", 0, FCVAR_NONE, "Allows you to choose out of a selection of events")
end

-- RMH: set the stock limit from ttt_randomat_rebuyable at load time (and whenever it changes) so the very first
-- purchase is already limited. Before, the stored SWEP was only updated when the first Randomat spawned, so the
-- server's purchase check (vanilla and the RMH shop both read LimitedStock) allowed a second purchase.
if SERVER then
    local rebuyable = GetConVar("ttt_randomat_rebuyable")
    SWEP.LimitedStock = not (rebuyable and rebuyable:GetBool())
    cvars.AddChangeCallback("ttt_randomat_rebuyable", function(_, _, new)
        local stored = weapons.GetStored("weapon_ttt_randomat")
        if stored then stored.LimitedStock = not tobool(new) end
    end, "RMH_RdmtRebuyable")
end

SWEP.ViewModel = "models/weapons/gamefreak/c_csgo_c4.mdl"
SWEP.WorldModel = "models/weapons/gamefreak/w_c4_planted.mdl"
SWEP.Weight = 2

SWEP.Base = "weapon_tttbase"
SWEP.Spawnable = true
SWEP.AutoSpawnable = false
SWEP.HoldType = "slam"
SWEP.AdminSpawnable = true
SWEP.AutoSwitchFrom = false
SWEP.AutoSwitchTo = false
SWEP.Kind = WEAPON_EQUIP2

SWEP.InLoadoutFor = nil
SWEP.AllowDrop = false
SWEP.IsSilent = false
SWEP.NoSights = true
SWEP.UseHands = true
SWEP.HeadshotMultiplier = 0
SWEP.CanBuy = { ROLE_DETECTIVE }
SWEP.AmmoEnt = nil

SWEP.Primary.Delay = 10
SWEP.Primary.Recoil = 0
SWEP.Primary.Automatic = false
SWEP.Primary.NumShots = 1
SWEP.Primary.Damage = 0
SWEP.Primary.Cone = 0
SWEP.Primary.Ammo = nil
SWEP.Primary.ClipSize = -1
SWEP.Primary.ClipMax = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Sound = ""

SWEP.EventId = nil
SWEP.EventSilent = false
SWEP.EventArgs = nil

function SWEP:SetupDataTables()
    self:DTVar("Bool", 0, "limited_stock")
    return self.BaseClass.SetupDataTables(self)
 end

function SWEP:Initialize()
    util.PrecacheSound("weapons/c4_initiate.mp3")

    -- Update the LimitedStock state based on the convar
    if SERVER then
        self.LimitedStock = not GetConVar("ttt_randomat_rebuyable"):GetBool()
        self.dt.limited_stock = self.LimitedStock
    else
        self.LimitedStock = self.dt.limited_stock
    end
    weapons.GetStored("weapon_ttt_randomat").LimitedStock = self.LimitedStock

    -- RMH: only Custom Roles has a client receiver for this message; vanilla TTT / Town of Terror clients would
    -- log an unhandled net message every time a Randomat is created
    if SERVER and CR_VERSION then
        -- Reset the weapons cache so the shop UI on the client shows correctly
        net.Start("TTT_ResetBuyableWeaponsCache")
        net.Broadcast()
    end
end

function SWEP:OnRemove()
    if not CLIENT then return end

    local owner = self:GetOwner()
    if IsValid(owner) and owner == LocalPlayer() and owner:Alive() then
        RunConsoleCommand("lastinv")
    end
end

function SWEP:RMHTrigger(owner)
    if self.EventId then
        local args = {}
        if self.EventId then
            if type(self.EventArgs) == "table" then
                args = self.EventArgs
            else
                args = {self.EventArgs}
            end
        end
        if self.EventSilent then
            Randomat:SilentTriggerEvent(self.EventId, owner, unpack(args))
        else
            Randomat:TriggerEvent(self.EventId, owner, unpack(args))
        end
    else
        if GetConVar("ttt_randomat_chooseevent"):GetBool() then
            Randomat:SilentTriggerEvent("choose", owner)
        else
            Randomat:TriggerRandomEvent(owner)
        end
    end
end

function SWEP:PrimaryAttack()
    if SERVER and IsFirstTimePredicted() then
        local owner = self:GetOwner()
        -- RMH: Randomat:TriggerRandomEvent errors when no event can run right now (all disabled, or none whose
        -- conditions are met). Keep the device and tell the owner instead of throwing a SWEP error.
        local ok, err = pcall(self.RMHTrigger, self, owner)
        if not ok then
            ErrorNoHalt("[Randomat] Randomat-4000 could not start an event: " .. tostring(err) .. "\n")
            if IsPlayer(owner) then
                owner:PrintMessage(HUD_PRINTTALK, "The Randomat-4000 could not find an event to start right now. Try again later.")
            end
            self:SetNextPrimaryFire(CurTime() + 2)
            return
        end

        if IsPlayer(owner) then
            DamageLog("RANDOMAT: " .. owner:Nick() .. " [" .. owner:GetRoleString() .. "] used a Randomat")
        end

        self:SetNextPrimaryFire(CurTime() + 10)
        self:Remove()
    end
end