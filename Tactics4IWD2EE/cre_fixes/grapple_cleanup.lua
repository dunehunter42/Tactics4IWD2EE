-- Shared cleanup for native and Elder Brain Grapple.
local grappleParents = {USGRAPP=true, USGRAPPD=true, I2PEBGRP=true, I2PMRGD=true}
local grappleLinks = {}
local cleanupBusy = false
local lastPoll = -1
local nativeApply = IEex_ApplyEffectToActor
-- IterateActorEffects passes CGameEffect* minus four bytes. The native
-- callback's +0x110 expiration flag is therefore +0x114 in this iterator.
-- Never use opcode254 here: release can run inside an effect's own callback.
local removalParents = {USGRAPP=true, USGRAPPD=true, I2PEBGRP=true,
    I2PMRGD=true, I2PMRCON=true}
local function clearEffects(actor)
    if not IEex_IsSprite(actor,true) then return end
    IEex_IterateActorEffects(actor,function(e)
        if removalParents[IEex_ReadLString(e+0x94,8)] then
            IEex_WriteDword(e+0x114,1)
        end
    end)
end

function I2PG_Release(actor)
    if cleanupBusy then return end
    cleanupBusy=true
    local release={[actor]=true}
    for target,link in pairs(grappleLinks) do
        if target==actor or link.source==actor then
            release[target]=true
            release[link.source]=true
            grappleLinks[target]=nil
        end
    end
    for id in pairs(release) do clearEffects(id) end
    cleanupBusy=false
end
function I2PGTEL(effectData,creatureData)
    IEex_WriteDword(effectData+0x110,1)
    I2PG_Release(IEex_GetActorIDShare(creatureData))
end
function I2PG_Track(data)
    local actor=IEex_GetActorIDShare(data)
    if not IEex_IsSprite(actor,true) then return end
    if IEex_GetActorSpellState(actor,186) then
        IEex_IterateActorEffects(actor,function(e)
            if IEex_ReadDword(e+0x114)==0
                and IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==186 then
                local parent=IEex_ReadLString(e+0x94,8)
                local source=IEex_ReadDword(e+0x110)
                if grappleParents[parent] and source~=actor then
                    grappleLinks[actor]={source=source}
                end
            end
        end)
    end
    local tick=IEex_GetGameTick()
    if tick==lastPoll then return end
    lastPoll=tick
    local releases={}
    for target,link in pairs(grappleLinks) do
        if not IEex_IsSprite(target,false) or not IEex_IsSprite(link.source,false) then
            releases[#releases+1]=target
        elseif IEex_ReadDword(IEex_GetActorShare(target)+0x12)~=IEex_ReadDword(IEex_GetActorShare(link.source)+0x12) then
            releases[#releases+1]=target
        elseif not IEex_GetActorSpellState(target,186) then
            grappleLinks[target]=nil
        end
    end
    for _,target in ipairs(releases) do I2PG_Release(target) end
end
ex_on_tick_functions["I2PG_Track"]=0
-- Lua-driven teleports (Simple Summoning, transposition, and other opcode124 calls).
function IEex_ApplyEffectToActor(actor,effect)
    if effect.opcode==124 or effect.opcode==186 then I2PG_Release(actor) end
    return nativeApply(actor,effect)
end
-- Release before native Grapple pulling, including caster death and dead targets.
local nativeWing=MEWINGBU
function MEWINGBU(effectData,creatureData,isSpecialCall)
    local parent=IEex_ReadLString(effectData+0x90,8)
    if grappleParents[parent] then
        local target=IEex_GetActorIDShare(creatureData)
        local source=IEex_ReadDword(effectData+0x10C)
        grappleLinks[target]={source=source}
        if not IEex_IsSprite(source,false) or not IEex_IsSprite(target,false) then
            I2PG_Release(target)
            return
        end
    end
    return nativeWing(effectData,creatureData,isSpecialCall)
end
