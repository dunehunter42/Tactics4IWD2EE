
-- Called once by the I2P022FX / I2P033FX opcode-500 effects.
-- Opcode 18 in these SPLs changes maximum HP; this callback changes current HP.
function I2PHEAL(effectData, creatureData)
    print("I2PHEAL entered")
    IEex_WriteDword(effectData + 0x110, 1)
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    local amount = IEex_ReadDword(effectData + 0x18)
    local current = IEex_ReadSignedWord(creatureData + 0x5C0, 0x0)
    if amount > 0 and amount <= 25 and current > 0 then
        IEex_WriteWord(creatureData + 0x5C0, current + amount)
        print("I2PHEAL applied " .. current .. " + " .. amount)
    end
end
