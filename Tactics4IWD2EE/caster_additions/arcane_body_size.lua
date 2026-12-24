-- Force-cast Ghostform must use the High caster's level, not a level-0/1 packet.
-- Scope to NPC self buffs inside the existing US_Prepare window.
local ghostTimed={[288]=true,[184]=true,[436]=true,[59]=true,[66]=true,[206]=true,[266]=true,[500]=true,[142]=true}
function I2TPA_FixGhostformLevel(e,p)
    if IEex_ReadLString(e+0x90,8)~="USWI552" then return end
    local op,timing,duration=IEex_ReadDword(e+0xC),IEex_ReadDword(e+0x20),IEex_ReadDword(e+0x24)
    if not ghostTimed[op] or (timing~=0 and timing~=4096) or duration<=0 then return end
    local packed=IEex_ReadDword(e+0xC4);local old=bit.band(packed,255)
    if old>1 then return end
    local id=IEex_ReadDword(e+0x10C)
    if id~=IEex_GetActorIDShare(p) or IEex_ReadByte(p+0x24,0)<200 then return end
    local hash=IEex_ReadDword(p+0x72B2)
    if hash==0 then return end
    local now=IEex_GetGameTick()
    if (IEex_GetVariable(hash,"US_PREPARE") or 0)<=now and (IEex_GetVariable(hash,"I2TPA_SEEN") or 0)<=now then return end
    local level=math.max(IEex_GetActorStat(id,105),IEex_GetActorStat(id,106))
    if level<15 then return end
    level=math.max(1,math.min(255,level+IEex_GetActorStat(id,79)))
    local corrected=7*level
    if timing==4096 then
        local applied=IEex_ReadDword(e+0x68)
        if applied==0 then applied=IEex_GetGameTick() end
        corrected=applied+corrected*15
    end
    IEex_WriteDword(e+0xC4,packed-old+level)
    IEex_WriteDword(e+0x24,corrected)
end
local previousGhostCheck=IEex_Extern_OnCheckAddScreenEffectsHook
function IEex_Extern_OnCheckAddScreenEffectsHook(e,p)
    I2TPA_FixGhostformLevel(e,p)
    return previousGhostCheck(e,p)
end
