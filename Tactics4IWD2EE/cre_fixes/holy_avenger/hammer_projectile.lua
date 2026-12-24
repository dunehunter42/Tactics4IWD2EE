-- Private visual replacement for Veddion's thrown hammer; preserve Boulder mechanics.
IEex_MutatorGlobalFunctions["I2PJAWH"] = {
    typeMutator = function(source, creatureData, missileIndex, sourceRES) end,
    projectileMutator = function(source, creatureData, projectileData, sourceRES)
        if source < 11 or source > 14 or creatureData <= 0 then return end
        if IEex_ReadDword(projectileData) ~= 0x84E1D4 then return end
        if IEex_ReadWord(projectileData + 0x6E,0) + 1 ~= 375 then return end
        local slot=IEex_ReadByte(creatureData + 0x4BA4,0)
        if slot < 43 or slot > 50 then return end
        local item=IEex_ReadDword(creatureData + 0x4AD8 + slot*4)
        if item <= 0 or IEex_ReadLString(item+12,8) ~= "USCWKAI2" then return end
        -- Play a supported swing only when an actual ranged shot is dispatched.
        -- Source 11 is the preliminary range check, not a released attack.
        if source >= 12 and IEex_ReadDword(creatureData+0x5C4) == 0xF308 then
            local animation=IEex_ReadDword(creatureData+0x50F0)
            if animation > 0 then
                local setSequence=IEex_ReadDword(IEex_ReadDword(animation)+0xAC)
                if setSequence == 0x6EEE20 then
                    -- Cosmetic animation object only: do not change actor actions or timers.
                    IEex_Call(setSequence,{11},animation,0)
                end
            end
        end
        local cell=IEex_ReadDword(projectileData+0x192)
        if cell <= 0 or IEex_ReadLString(cell+0xAC,8) ~= "BOULDER" then return end
        local sequence=IEex_ReadWord(cell+0xC4,0)
        IEex_RunWithStack(8,function(esp)
            IEex_WriteLString(esp,"I2PWHBIG",8)
            IEex_Call(0x7AD0F0,{},cell,0)
            IEex_Call(0x7ACE50,{0,IEex_ReadDword(esp+4),IEex_ReadDword(esp)},cell,0)
        end)
        IEex_Call(0x7AE290,{sequence},cell,0)
        IEex_Call(0x7ADFF0,{0},cell,0)
    end,
    effectMutator = function(source,creatureData,projectileData,effectData) end,
}
