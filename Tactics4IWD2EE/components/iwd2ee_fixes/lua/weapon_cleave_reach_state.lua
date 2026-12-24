-- Opcode 442's native search uses EBP+50. Return its replacement EBP base.
-- Only weapon-origin effects with an unambiguous melee ability are changed.
function I2P_WeaponCleaveRadius(effect,actor,nativeBase)
    local res=string.upper(IEex_ReadLString(effect+0x90,8))
    if res=="" or not EX_PATCH_CleaveWeaponRange then return nativeBase end
    local wrapper=IEex_DemandRes(res,"ITM")
    if not wrapper:isValid() then wrapper:free();return nativeBase end
    local item=wrapper:getData()
    local count=IEex_ReadWord(item+0x68,0)
    local header=nil
    if count==1 then
        header=0
    elseif count>1 then
        local id=IEex_GetActorIDShare(actor)
        local sourceSlot=IEex_ReadDword(effect+0xA0)
        if sourceSlot>=0x80000000 then sourceSlot=sourceSlot-0x100000000 end
        local main=IEex_ReadByte(actor+0x4BA4,0)
        if sourceSlot==main and string.upper(IEex_GetItemSlotRES(id,main))==res then
            header=IEex_ReadByte(actor+0x4BA6,0)
        elseif sourceSlot>=0 then
            local offhand=IEex_Call(0x726800,{},actor,0)
            if sourceSlot==offhand and string.upper(IEex_GetItemSlotRES(id,offhand))==res then header=0 end
        end
    end
    wrapper:free()
    if not header or header>=count then return nativeBase end
    local range=EX_PATCH_CleaveWeaponRange(IEex_GetActorIDShare(actor),res,header)
    if not range or range<=0 or range>32767 then return nativeBase end
    return range-50
end
