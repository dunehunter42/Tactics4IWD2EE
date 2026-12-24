-- Use the game's attached-static controller, without native overlay rendering hooks.
ex_custom_visual_effects["I2PMGVIS"]={animationResRef="MGOINVC",locZ=1,appearanceFlags=0x2,cycle=0,enlarge=false,enlargeOnLargeTarget=true}
ex_custom_visual_effects["I2PGOVIS"]={animationResRef="GOINVUC",locZ=1,appearanceFlags=0x2,cycle=0,enlarge=false,enlargeOnLargeTarget=true}
-- The original EXVISEFF still owns movement, size, lifetime and area transitions.
if not I2P_ShieldVisualWrapped then
    I2P_ShieldVisualWrapped=true
    local original=EXVISEFF
    function EXVISEFF(effectData,creatureData,isSpecialCall)
        original(effectData,creatureData,isSpecialCall)
        local visual=IEex_ReadLString(effectData+0x18,8)
        if visual~="USSPLTRA" and visual~="I2PMGVIS" and visual~="I2PGOVIS" then return end
        -- Disable only this shield's native artwork. Immunity / spell-state data are separate.
        local nativeMask=visual=="I2PMGVIS" and 0x40 or (visual=="I2PGOVIS" and 0x80 or 0)
        if nativeMask~=0 then
            IEex_WriteDword(creatureData+0xA2C,bit.band(IEex_ReadDword(creatureData+0xA2C),bit.bnot(nativeMask)))
        end
        if bit.band(IEex_ReadDword(effectData+0x3C),0x10000)==0 then return end
        local constantID=IEex_ReadDword(effectData+0x5C)
        local area=IEex_ReadDword(creatureData+0x12)
        if constantID==0 or area==0 then return end
        local height=IEex_ReadDword(creatureData+0xE)
        if height>=0x80000000 then height=height-0x100000000 end
        local entry=ex_custom_visual_effects[visual]
        local baseZ=entry and entry.locZ or 1
        local z=math.max(-32768,math.min(32767,baseZ-height))
        local x=IEex_ReadDword(creatureData+0x6)
        local y=IEex_ReadDword(creatureData+0xA)+10
        local name=IEex_ReadLString(area,8).."#"..visual..constantID
        IEex_IterateIDs(area,0x30,function(id)
            local data=IEex_GetActorShare(id)
            if data>0 and IEex_ReadLString(data+0x6E,32)==name
                and bit.band(IEex_ReadWord(data+0xA2,0),1)>0 then
                -- Match EXVISEFF's normal active sorting anchor, never subtract altitude from Y.
                IEex_WriteDword(data+0x6,x)
                IEex_WriteDword(data+0xA,y)
                IEex_WriteWord(data+0x8E,x)
                IEex_WriteWord(data+0x90,y)
                IEex_WriteDword(data+0xE,z)
                IEex_WriteWord(data+0xA6,z)
            end
        end)
    end
end
