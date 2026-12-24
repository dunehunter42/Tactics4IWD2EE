-- GREEHIT visuals for SPIN225; no changes to projectile mechanics.
local function I2P_GuardianAcidSetString(address, value)
    IEex_RunWithStack(16, function(esp)
        IEex_WriteLString(esp, value, 8)
        IEex_WriteByte(esp + 8, 0)
        IEex_Call(0x537220, {#value, esp}, address, 0)
    end)
end
IEex_MutatorGlobalFunctions["I2PGREEH"] = {
    typeMutator = function(source, creatureData, missileIndex, sourceRES) end,
    projectileMutator = function(source, creatureData, projectileData, sourceRES) end,
    effectMutator = function(source, creatureData, projectileData, effectData)
        local parent = string.upper(IEex_ReadLString(effectData + 0x90, 8))
        if parent ~= "SPIN225" then return end
        local index = IEex_ReadWord(projectileData + 0x6E, 0)
        if index ~= 380 or IEex_ReadDword(projectileData) ~= 0x84F1C4 then return end
        local ptr = IEex_ReadDword(projectileData + 0x4E6)
        local old = ptr ~= 0 and string.upper(IEex_ReadLString(ptr, 8)) or ""
        if old == "I2PACDSP" then return end
        if old ~= "GABREAX" and old ~= "I2PACDBR" then return end
        I2P_GuardianAcidSetString(projectileData + 0x4E2, "I2PACDSP")
        I2P_GuardianAcidSetString(projectileData + 0x540, "I2PACDIM")
    end,
}
