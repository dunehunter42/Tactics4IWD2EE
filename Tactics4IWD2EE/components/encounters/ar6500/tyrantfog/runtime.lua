-- Cast-time only: permanent CRE rank, no polling or creature-specific fallback.
if not I2T_GetDivineRank then
 function I2T_GetDivineRank(actor)
  local rank=0
  IEex_IterateActorEffects(actor,function(e)
   if IEex_ReadDword(e+0x10)==500 and IEex_ReadLString(e+0x30,8):upper()=="I2TDRANK" then
    local value=IEex_ReadDword(e+0x1C)
    local hof=IEex_ReadDword(e+0x20)
    if hof>0 and IEex_GetGameDifficulty()==6 then value=hof end
    rank=math.max(rank,value)
   end
  end)
  return rank
 end
end
function I2TTYRFG(effectData,creatureData)
 if IEex_ReadDword(effectData+0x110)~=0 then return end
 IEex_WriteDword(effectData+0x110,1)
 if IEex_CheckForEffectRepeat(effectData,creatureData) then return end
 local actor=IEex_GetActorIDShare(creatureData)
 local rank=I2T_GetDivineRank(actor)
 local level=IEex_ReadDword(effectData+0xC4)
 -- Refresh this Buff only; other sources of AB/AC/saves remain intact.
 IEex_ApplyEffectToActor(actor,{opcode=254,target=2,timing=1,resource="I2TTYRFG",source_id=actor,resist_dispel=2})
 if rank<=0 then return end
 for _,opcode in ipairs({54,0,238}) do
  IEex_ApplyEffectToActor(actor,{
   opcode=opcode,target=2,timing=0,duration=7200,parameter1=rank,parameter2=0,
   resist_dispel=2,parent_resource="I2TTYRFG",source_id=actor,source_target=actor,
   casterlvl=level,
  })
 end
end
