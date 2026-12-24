-- Stop old duplicate Teleport Field statics, throttled to once per game second.
-- Leave deactivated objects in the native reuse pool; do not destroy live objects.
local cleaned={}
local function cleanup(area)
    if not area or area<=0 then return end
    local tick=IEex_GetGameTick()
    local name=IEex_ReadLString(area,8)
    local old=cleaned[area]
    if old and old.name==name and tick>=old.tick and tick-old.tick<15 then return end
    local prefix=name.."#USTELEFI"
    local active={}
    local removed=0
    IEex_IterateIDs(area,0x30,function(id)
        local p=IEex_GetActorShare(id)
        if not p or p<=0 then return end
        local script=IEex_ReadLString(p+0x6E,32)
        if script:sub(1,#prefix)~=prefix or not script:sub(#prefix+1):match("^%d+$") then return end
        local flags=IEex_ReadWord(p+0xA2,0)
        if bit.band(flags,1)==0 then return end
        if active[script] then
            IEex_WriteWord(p+0xA2,bit.band(flags,0xFFFE))
            removed=removed+1
        else active[script]=true end
    end)
    cleaned[area]={name=name,tick=tick}
    if removed>0 then print("IWD2EE Patch #37: deactivated "..removed.." duplicate Teleport Field animations in "..name..".") end
end
local previousVisual=EXVISEFF
function EXVISEFF(effect,creature,special)
    if IEex_ReadLString(effect+0x18,8)=="USTELEFI" and creature and creature>0 then
        cleanup(IEex_ReadDword(creature+0x12))
    end
    return previousVisual(effect,creature,special)
end
