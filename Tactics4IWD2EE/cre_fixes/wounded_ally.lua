-- Select the lowest HP ratio among living, visible, non-summoned healable allies and self.
-- Only marks LastMarkedObject on success; failed checks leave targeting intact.
function I2T_MarkWoundedAllyBelow(percent)
    if type(percent)~="number" or percent~=percent or percent<=0 or percent>100 then return false end
    local actor=IEex_Lua_ActorID
    if not actor or not IEex_IsSprite(actor,false) then return false end
    local self=IEex_GetActorShare(actor)
    local area=IEex_ReadDword(self+0x12)
    if area==0 then return false end
    local seeInvisible=bit.band(IEex_Call(0x6F2C70,{},self,0),0xFF)
    local best,bestHP,bestMax=nil,0,1
    local function consider(id)
        if not IEex_IsSprite(id,false) then return end
        if IEex_GetActorState(id,0x10000000) then return end -- Native STATE_SUMMONED
        if id~=actor and IEex_CompareActorAllegiances(actor,id)~=1 then return end
        local target=IEex_GetActorShare(id)
        if IEex_ReadDword(target+0x12)~=area or IEex_ReadByte(target+0x25,0)==4 then return end
        local hp=IEex_ReadSignedWord(target+0x5C0,0)
        local maximum=IEex_GetActorStat(id,1)
        if hp<=0 or maximum<=0 or hp*100>=maximum*percent then return end
        if id~=actor and (IEex_Call(0x727B80,{seeInvisible},target,0)==0
            or IEex_Call(0x44DAC0,{0,target},self,0)==0) then return end
        if not best or hp*bestMax<bestHP*maximum
            or (hp*bestMax==bestHP*maximum and id<best) then
            best,bestHP,bestMax=id,hp,maximum
        end
    end
    consider(actor)
    IEex_IterateIDs(area,0x31,consider)
    if not best then return false end
    IEex_WriteDword(self+0x34C,best)
    return true
end
