-- Preserve Teleport Field's native SR check, with its original caster metadata.
function I2PTF_Metadata(effect)
    local packed=IEex_ReadDword(effect+0xC4)
    local penetration=IEex_ReadDword(effect+0xC8)
    local source=IEex_ReadDword(effect+0x10C)
    if IEex_IsSprite(source,true) then
        if bit.band(packed,0xFF)<=1 then
            local class=bit.band(bit.rshift(packed,8),0xFF)
            local levels={[2]=IEex_GetActorStat(source,97),[10]=IEex_GetActorStat(source,105),[11]=IEex_GetActorStat(source,106)}
            local level=levels[class]
            if not level or level<=0 then
                class,level=11,0
                for candidate,value in pairs(levels) do
                    if value>level then class,level=candidate,value end
                end
            end
            if level>1 then
                level=math.max(1,math.min(255,level+IEex_GetActorStat(source,79)))
                packed=bit.band(packed,0xFFFF0000)+class*0x100+level
            end
        end
        -- Native C8 contains the numerical bonus, not the feat rank.
        -- Spell Penetration grants +2 per rank. Never add it twice.
        if penetration==0 then penetration=2*IEex_GetActorStat(source,223) end
    end
    return packed,penetration
end
local previousLingering=EXLNGAOE
function EXLNGAOE(effect,creature,special)
    if IEex_ReadLString(effect+0x18,8)=="USWI451D" then
        local level,penetration=I2PTF_Metadata(effect)
        IEex_WriteDword(effect+0xC4,level)
        IEex_WriteDword(effect+0xC8,penetration)
    end
    return previousLingering(effect,creature,special)
end
local context
local previousApply=IEex_ApplyEffectToActor
function IEex_ApplyEffectToActor(actor,args)
    if context and args.opcode==402 and args.resource=="USWI451D" then
        args.casterlvl=context[1]
        args.spell_penetration=context[2]
    end
    return previousApply(actor,args)
end
local previousAOE=MEAOESP2
function MEAOESP2(effect,creature)
    if IEex_ReadLString(effect+0x18,8)~="USWI451D" then return previousAOE(effect,creature) end
    local previous=context
    local level,penetration=I2PTF_Metadata(effect)
    context={level,penetration}
    local ok,result=pcall(previousAOE,effect,creature)
    context=previous
    if not ok then error(result,0) end
    return result
end
