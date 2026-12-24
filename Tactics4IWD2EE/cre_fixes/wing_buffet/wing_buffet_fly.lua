-- Preserve IWD2EE's native Wing Buffet callback. Its special-call updates
-- drive the actual movement; only exclude the dragon from its own area spell.
local I2PWB_OriginalMEWINGBU = MEWINGBU
function MEWINGBU(effectData, creatureData, isSpecialCall)
    if IEex_ReadLString(effectData + 0x90, 8) == "USWINGBU"
        and IEex_ReadDword(effectData + 0x10C) == IEex_GetActorIDShare(creatureData) then
        return
    end
    return I2PWB_OriginalMEWINGBU(effectData, creatureData, isSpecialCall)
end
