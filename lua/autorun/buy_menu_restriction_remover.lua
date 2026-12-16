if engine.ActiveGamemode() == "terrortown" then
    local ID = 8

    hook.Add("PreRegisterSWEP", "zBuyMenuRestrictionRemover", function(SWEP, _)
        -- RMH: istable guard (a weapon with a non-table CanBuy errored here and aborted its registration).
        -- Note: Stig's PreRegisterSWEP fixes may also touch Slot; for buyable weapons the end result is
        -- Slot 6 whichever hook runs first, so the order between the two hooks does not matter.
        if istable(SWEP.CanBuy) and not table.IsEmpty(SWEP.CanBuy) then
            ID = ID + 1
            SWEP.Kind = ID
            SWEP.Slot = 6
        end
    end)

    if CLIENT then
        -- RMH: Better Equipment Menu convar; it is not installed here, so only set it if it exists
        -- (unconditionally it just printed "Unknown command" on every client).
        hook.Add("InitPostEntity", "zBuyMenuRestrictionRemoverBEM", function()
            if ConVarExists("ttt_bem_marker_slot") then RunConsoleCommand("ttt_bem_marker_slot", "0") end
        end)

        -- Makes it so repeatedly pressing number keys cycles through weapons in that slot, to add support for players without a scroll wheel/mouse (I know...)
        -- TTT2 already does this so don't do this if its installed
        hook.Add("InitPostEntity", "zBuyMenuRestrictionRemover", function()
            if TTT2 then return end

            function WSWITCH:SelectSlot(slot)
                if not slot then return end
                self:Enable()
                self:UpdateWeaponCache()
                slot = slot - 1
                local toselect = self.Selected
                local cycle = self.WeaponCache[toselect]
                cycle = IsValid(cycle) and slot == cycle.Slot

                if cycle then
                    local w = self.WeaponCache[toselect + 1]

                    if IsValid(w) and w.Slot == slot then
                        toselect = toselect + 1
                    else
                        cycle = false
                    end
                end

                if not cycle then
                    for k, w in pairs(self.WeaponCache) do
                        if w.Slot == slot then
                            toselect = k
                            break
                        end
                    end
                end

                self:DoSelect(toselect)
                self.NextSwitch = CurTime() + 0.03
            end
        end)
    end
end