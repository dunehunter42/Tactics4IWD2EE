-- Divine Shield uses the original Tortoise Shell pool; only its action lock
-- is bypassed by the narrowly scoped native hook. No actor/tick polling.
local resource='I2TDVSHD'
function I2T_DivineShieldActive(actor)
 local active=false
 IEex_IterateActorEffects(actor,function(e)
  if IEex_ReadDword(e+0x10)==432 and IEex_ReadDword(e+0x1C)>0
   and IEex_ReadDword(e+0x114)==0
   and IEex_ReadLString(e+0x94,8):upper()==resource then active=true end
 end)
 return active
end
function I2TDVSHD(effect,sprite)
 if IEex_ReadDword(effect+0x110)~=0 then return end
 IEex_WriteDword(effect+0x110,1)
 if IEex_CheckForEffectRepeat(effect,sprite) then return end
 local actor=IEex_GetActorIDShare(sprite)
 if I2T_DivineShieldActive(actor) then return end
 local con=IEex_GetActorFullStat(actor,41)
 local points=(I2T_GetDivineRank(actor)+math.floor((con-10)/2))*10
 if points<=0 then return end
 IEex_ApplyEffectToActor(actor,{
  opcode=432,target=1,timing=9,parameter1=points,parameter2=0,
  resist_dispel=2,parent_resource=resource,source_id=actor,source_target=actor,
 })
end
