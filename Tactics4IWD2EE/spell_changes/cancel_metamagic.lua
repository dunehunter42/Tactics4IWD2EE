-- One reusable innate per party member with at least one metamagic feat.
local ability="I2TMMOFF"
local featNames={"ME_EMPOWER_SPELL","ME_EXTEND_SPELL","ME_MAXIMIZE_SPELL","ME_PERSISTENT_SPELL","ME_QUICKEN_SPELL","ME_SAFE_SPELL","ME_WIDEN_SPELL","ME_MASS_SPELL"}
local manualParents={USMM001=true,USMM002=true,USMM003=true,USMM004=true,USMM006=true,USMM007=true,USMM008=true,USMM009=true}
local modifiers={EXEMPSPL=true,EXEXTSPL=true,EXINTSPL=true,EXIRRSPL=true,EXMASSPL=true,EXMAXSPL=true,EXPERSPL=true,EXQUISPL=true,EXSAFSPL=true,EXWIDSPL=true}
local checked={}
local busy={}

local function counts(actor)
    local info=IEex_FetchSpellInfo(actor,{9})
    -- Innates use [9][1], unlike the [class][level][3] normal-spell shape.
    for _,entry in ipairs((info[9] and info[9][1]) or {}) do
        if entry.resref==ability then return entry.memorizedCount,entry.castableCount end
    end
    return 0,0
end

function I2TMMEnsure(creatureData)
    local actor=IEex_GetActorIDShare(creatureData)
    if busy[actor] or not IEex_IsPartyMember(actor) or not ex_feat_name_id
        or not IEex_LISTINNT_Reverse or not IEex_LISTINNT_Reverse[ability] then return end
    local ranks={}
    local qualified=false
    for _,name in ipairs(featNames) do
        local id=ex_feat_name_id[name]
        local rank=id and IEex_ReadByte(creatureData+0x744+id,0) or 0
        ranks[#ranks+1]=rank
        if rank>0 then qualified=true end
    end
    local signature=table.concat(ranks,",")
    local now=IEex_GetGameTick()
    local old=checked[actor]
    if old and old.share==creatureData and old.signature==signature and now>=old.tick and now-old.tick<15 then return end
    checked[actor]={share=creatureData,signature=signature,tick=now}
    busy[actor]=true
    local memorized,castable=counts(actor)
    local wanted=qualified and 1 or 0
    if memorized~=wanted or castable~=wanted then
        IEex_AlterSpellInfo(actor,9,1,ability,wanted-memorized,wanted-castable)
    end
    busy[actor]=nil
end

function I2TMMOFF(effectData,creatureData)
    IEex_WriteDword(effectData+0x110,1)
    local actor=IEex_GetActorIDShare(creatureData)
    if IEex_CheckForEffectRepeat(effectData,creatureData) then return end
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)~=288 then return end
        local parent=IEex_ReadLString(e+0x94,8)
        if not manualParents[parent] then return end
        local state=IEex_ReadDword(e+0x20)
        local resource=IEex_ReadLString(e+0x30,8)
        if state==251 and modifiers[resource] then
            -- Disable pending modifiers immediately, before the next cast action.
            IEex_WriteDword(e+0x48,0)
        elseif state==250 and resource=="EXMETAMA" then
            IEex_WriteDword(e+0x114,1)
        end
    end)
    -- Remove the eight manual activation packages, including their pending markers.
    -- Keep feat grants, passive item modifiers, Quicken cooldowns and projectile data.
    for parent in pairs(manualParents) do
        IEex_ApplyEffectToActor(actor,{opcode=254,target=2,timing=1,resource=parent,source_id=actor})
    end
    checked[actor]=nil
    I2TMMEnsure(creatureData)
    -- Share Vocalize / Aura Cleansed body color (RGB #D7D7BE).
    I2TSVMSG("Cancel Metamagic",actor)
end
