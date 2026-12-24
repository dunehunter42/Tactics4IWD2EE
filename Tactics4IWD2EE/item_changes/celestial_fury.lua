-- Called only after the weapon's native Fortitude save: +3 DC21 / HoF +5 DC32.
function I2TCFVIS(effectData, creatureData)
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    local weapon=IEex_ReadLString(effectData+0x90,8):upper()
    if weapon~="USHFSK46" then weapon="USSWDK46" end
    local targetID=IEex_GetActorIDShare(creatureData)
    local immune=false
    IEex_IterateActorEffects(targetID,function(e)
        local opcode=IEex_ReadDword(e+0x10)
        if (opcode==101 or opcode==261) and IEex_ReadDword(e+0x20)==45 then
            immune=true
        end
    end)
    if immune then return end
    IEex_ApplyEffectToActor(targetID,{
        opcode=500,target=2,timing=0,duration=7,resist_dispel=2,
        parameter1=0x43543249,parameter2=0x474E5246, -- I2TCFRNG
        savingthrow=0x30000,resource="EXVISEFF",parent_resource=weapon,
        source_id=IEex_ReadDword(effectData+0x10C),source_target=targetID,
        internal_flags=bit.bor(IEex_ReadDword(effectData+0xCC),IEex_ReadDword(effectData+0xD4))
    })
end
