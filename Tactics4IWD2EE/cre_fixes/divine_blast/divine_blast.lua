-- Register a separate holy type on a free native magic-damage alternative.
-- No ordinary/holy-fire payload and no fire-resistance lookup are involved.
local holyName = I2T_DIVINE_HOLY_NAME
local types = assert(ex_alternative_damage_type[0x400000])
local holyIndex
for i=1,15 do
    if types[i] and types[i][1]==holyName and types[i][2]==2 then holyIndex=i;break end
end
if not holyIndex then
    for i=1,15 do if not types[i] then holyIndex=i;break end end
end
assert(holyIndex, 'Divine Blast: no free alternate damage slot')
types[holyIndex]={holyName,2,''}
local holyFlag=holyIndex*0x8000000

-- CRE-persistent, undispellable rank marker. Ordinary creatures have no marker.
function I2TDRANK(effectData, creatureData) end

function I2T_GetDivineRank(actorID)
    local rank = 0
    IEex_IterateActorEffects(actorID, function(e)
        if IEex_ReadDword(e + 0x10) == 500
            and IEex_ReadLString(e + 0x30, 8):upper() == 'I2TDRANK' then
            local value = IEex_ReadDword(e + 0x1C)
            local hof = IEex_ReadDword(e + 0x20)
            if hof > 0 and IEex_GetGameDifficulty() == 6 then value = hof end
            rank = math.max(rank, value)
        end
    end)
    return rank
end

-- Native Sunscorch hit visual, copied from SPPR113 -> EFFS1/2/3.
function I2TDVANI(effectData, creatureData)
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    local sourceID=IEex_ReadDword(effectData+0x10C)
    IEex_ApplyEffectToActor(IEex_GetActorIDShare(creatureData), {
        opcode=233,target=2,timing=1,parameter1=0,parameter2=72,
        parent_resource='I2TDVBLS',source_id=sourceID,
    })
end

-- Called only by the successful-hit child of native MESPLATK.
-- MESPLATK carries its ranged-hit and confirmed-critical flags into this effect.
function I2TDVDMG(effectData, creatureData)
    local sourceID = IEex_ReadDword(effectData + 0x10C)
    if not IEex_IsSprite(sourceID, true) then return end
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    -- CHR=42, current derived value includes equipment and temporary buffs.
    local cha = IEex_GetActorStat(sourceID, 42)
    local modifier = math.floor((cha - 10) / 2)
    local rank = I2T_GetDivineRank(sourceID)
    local dice = math.max(0, modifier + rank)
    if dice == 0 then return end
    local total = 0
    for i=1,dice do total=total+math.random(12) end
    local flags=bit.bor(IEex_ReadDword(effectData+0xCC),IEex_ReadDword(effectData+0xD4))
    local critical=bit.band(flags,0x8000)~=0
    if critical then total=total*2 end
    -- Do not pass the alternate holy flags through EXDAMAGE's save flags:
    -- that interface also interprets 0x10000000 as a positive-energy rule.
    IEex_ApplyEffectToActor(IEex_GetActorIDShare(creatureData), {
        opcode=12,target=2,timing=1,parameter1=total,parameter2=0x400000,
        parameter3=holyFlag,savingthrow=0,savebonus=0,
        parent_resource='I2TDVBLS',source_id=sourceID,
        source_target=IEex_GetActorIDShare(creatureData),
    })
end
