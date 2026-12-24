-- No polling. Recognize both a casting action and the feat's own on-cast event.
local i2pFeatSwingCasts={}
local i2pFeatSwingSkills={USFEINT=true,USKNKDO=true,USKNKDI=true}
function I2P_FeatCastBegin(sprite,res)
    if i2pFeatSwingSkills[res:upper()] then
        i2pFeatSwingCasts[sprite]={id=IEex_GetActorIDShare(sprite),tick=IEex_GetGameTick(),onCast=true}
    else
        i2pFeatSwingCasts[sprite]=nil
    end
end
function I2P_FeatCastShouldSwing(sprite)
    local res=IEex_GetObjectSpellRES(sprite):upper()
    local id=IEex_GetActorIDShare(sprite)
    local tick=IEex_GetGameTick()
    if i2pFeatSwingSkills[res] then
        local previous=i2pFeatSwingCasts[sprite]
        i2pFeatSwingCasts[sprite]={id=id,tick=tick,onCast=previous~=nil and previous.id==id and previous.onCast}
        return true
    end
    local pending=i2pFeatSwingCasts[sprite]
    i2pFeatSwingCasts[sprite]=nil
    -- A player's instant cast can have no CONJURE phase: by the first CAST
    -- request, both action 31 and the resource have already been cleared.
    return pending~=nil and pending.id==id and tick>=pending.tick
        and tick-pending.tick<=30 and res==""
        and IEex_ReadWord(sprite+0x476,0)==0
        and (pending.onCast or IEex_ReadWord(sprite+0x50F4,0)==12)
end
local i2pFeatOriginalOnCast=MEONCAST
function MEONCAST(effectData,creatureData)
    I2P_FeatCastBegin(creatureData,IEex_ReadLString(effectData+0x18,8))
    return i2pFeatOriginalOnCast(effectData,creatureData)
end
