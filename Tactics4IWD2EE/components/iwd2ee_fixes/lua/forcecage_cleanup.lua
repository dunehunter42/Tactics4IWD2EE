-- A fallback for missed native Forcecage active -> inactive transitions.
-- This function only requests the original cleanup block; it never moves actors.
local missingSince={}
function I2PFCCLN(creatureData,areaData,areaRES,flags,previousFlags)
    local actor=IEex_GetActorIDShare(creatureData)
    local key=tostring(actor)..":"..tostring(areaData)..":"..areaRES
    local now=IEex_GetGameTick()
    local activeTimer=false
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==230
            and bit.band(IEex_ReadDword(e+0x48),0x10000)~=0
            and bit.band(IEex_ReadDword(e+0x40),0x10000)~=0
            and IEex_ReadDword(e+0x114)==0 then
            local timing=IEex_ReadDword(e+0x24)
            if timing~=4096 or IEex_ReadDword(e+0x28)>now then activeTimer=true end
        end
    end)
    if bit.band(flags,0x10000)~=0 or activeTimer then
        missingSince[key]=nil
        return false
    end
    -- Preserve the original immediate cleanup when its transition is observed.
    if bit.band(previousFlags,0x10000)~=0 then
        missingSince[key]=nil
        return true
    end
    local remnants=false
    IEex_IterateIDs(areaData,0x30,function(id)
        local s=IEex_GetActorShare(id)
        local name=IEex_ReadLString(s+0x6E,32)
        if (name==areaRES.."COFL" or name==areaRES.."COFR"
            or name==areaRES.."COFB" or name==areaRES.."COFT")
            and bit.band(IEex_ReadWord(s+0xA2,0),1)~=0 then remnants=true end
    end)
    IEex_IterateIDs(areaData,0x31,function(id)
        local s=IEex_GetActorShare(id)
        if IEex_ReadLString(s+0x554,32)=="USCOFORC"
            and bit.band(bit.bor(IEex_ReadDword(s+0x5BC),IEex_ReadDword(s+0x920)),0x800)==0 then
            remnants=true
        end
    end)
    if not remnants then missingSince[key]=nil;return false end
    local first=missingSince[key]
    if not first or now<first then missingSince[key]=now;return false end
    -- One game second: allow creation/load-time effect registration to settle.
    if now-first<15 then return false end
    missingSince[key]=nil
    return true
end
