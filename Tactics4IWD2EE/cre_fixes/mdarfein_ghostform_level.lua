-- Match the existing Thorasskus duration repair, scoped to M'darfein's self buff.
-- Correct only a level-0/1 Ghostform from his scripted casting path.
local timedOpcodes = {
    [288]=true,[184]=true,[436]=true,[59]=true,[66]=true,
    [206]=true,[266]=true,[500]=true,[142]=true
}
function I2PMDFixGhostLevel(effectData, creatureData)
    if I2TBCL_Loaded then return end -- Tactics #0 owns the generic repair.
    if IEex_ReadLString(effectData+0x90,8) ~= "USWI552" then return end
    local opcode=IEex_ReadDword(effectData+0xC)
    local timing=IEex_ReadDword(effectData+0x20)
    local duration=IEex_ReadDword(effectData+0x24)
    if not timedOpcodes[opcode] or (timing~=0 and timing~=4096) or duration<=0 then return end
    local packed=IEex_ReadDword(effectData+0xC4)
    local oldLevel=bit.band(packed,0xFF)
    if oldLevel>1 then return end
    local sourceID=IEex_ReadDword(effectData+0x10C)
    if not IEex_IsSprite(sourceID,true) or sourceID~=IEex_GetActorIDShare(creatureData) then return end
    local source=IEex_GetActorShare(sourceID)
    local sourceName=IEex_ReadLString(source+0x554,32):upper()
    if sourceName~="62MDARF" and sourceName~="MDARFEIN" then return end
    local wizardLevel=IEex_GetActorStat(sourceID,106)
    local bonus=IEex_GetActorStat(sourceID,79)
    if not wizardLevel or wizardLevel<=1 then return end
    local level=math.max(1,math.min(255,wizardLevel+(bonus or 0)))
    local corrected=7*level
    if timing==4096 then
        local applied=IEex_ReadDword(effectData+0x68)
        if applied==0 then applied=IEex_GetGameTick() end
        corrected=applied+corrected*15
    end
    IEex_WriteDword(effectData+0xC4,packed-oldLevel+level)
    IEex_WriteDword(effectData+0x24,corrected)
end
-- Preserve the original effect filters, including the Thorasskus repair.
local originalCheck=IEex_Extern_OnCheckAddScreenEffectsHook
function IEex_Extern_OnCheckAddScreenEffectsHook(effectData,creatureData)
    I2PMDFixGhostLevel(effectData,creatureData)
    return originalCheck(effectData,creatureData)
end
