-- Correct only the two demonstrated level-1 scripted buffs from Thorasskus.
-- Preserve the original casting path, projectile/AoE, targeting, spell resources,
-- instant effects, and all unrelated casters/abilities.
local timedBuffs={
    USPR853={rounds=1,opcodes={[0]=true,[166]=true,[238]=true,[261]=true,[288]=true}},
    USIP652={rounds=2,opcodes={[0]=true,[142]=true,[288]=true}}
}
function I2PTHFixBuffLevel(effectData,creatureData)
    if I2TBCL_Loaded then return end -- Tactics #0 owns the generic repair.
    local parent=IEex_ReadLString(effectData+0x90,8)
    local config=timedBuffs[parent]
    if not config then return end
    local packed=IEex_ReadDword(effectData+0xC4)
    local oldLevel=bit.band(packed,0xFF)
    if oldLevel>1 then return end
    local sourceID=IEex_ReadDword(effectData+0x10C)
    if not IEex_IsSprite(sourceID,true) then return end
    local source=IEex_GetActorShare(sourceID)
    if IEex_ReadLString(source+0x554,32):upper()~='THORASSKUS' then return end
    local level=IEex_GetActorStat(sourceID,98) -- Current Cleric level, including HoF.
    if not level or level<=1 then return end
    local opcode=IEex_ReadDword(effectData+0xC)
    local timing=IEex_ReadDword(effectData+0x20)
    if not config.opcodes[opcode] or (timing~=0 and timing~=4096) then return end
    local duration=IEex_ReadDword(effectData+0x24)
    local seconds=7*config.rounds*level
    local corrected=seconds
    if timing==4096 then
        local applied=IEex_ReadDword(effectData+0x68)
        if applied==0 then applied=IEex_GetGameTick() end
        corrected=applied+seconds*15
    end
    IEex_WriteDword(effectData+0xC4,packed-oldLevel+level)
    IEex_WriteDword(effectData+0x24,corrected)
    print(string.format('I2PTHCL: %s source=%d target=%d op=%d level=%d->%d timing=%d duration=%d->%d',
        parent,sourceID,IEex_GetActorIDShare(creatureData),opcode,oldLevel,level,timing,duration,corrected))
end
-- Run before the existing filters so duration modifiers still process the corrected
-- base duration; preserve every original filter result.
local originalCheck=IEex_Extern_OnCheckAddScreenEffectsHook
function IEex_Extern_OnCheckAddScreenEffectsHook(effectData,creatureData)
    I2PTHFixBuffLevel(effectData,creatureData)
    return originalCheck(effectData,creatureData)
end
