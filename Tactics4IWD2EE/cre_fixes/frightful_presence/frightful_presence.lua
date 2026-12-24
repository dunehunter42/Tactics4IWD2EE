-- Tactics #2: native per-round aura delivery; no per-tick listener or actor queue.
-- I2T_GetDivineRank is supplied by the preceding Divine Blast module.
function I2TXVFRC(effect,creature)
 if IEex_CheckForEffectRepeat(effect,creature) then return end
 local source=IEex_ReadDword(effect+0x10C)
 local target=IEex_GetActorIDShare(creature)
 if source==target or not IEex_IsSprite(source,false)
  or not IEex_IsSprite(target,false)
  or IEex_CompareActorAllegiances(source,target)~=-1 then return end
 local self=IEex_GetActorShare(source)
 local area=IEex_ReadDword(self+0x12)
 if area==0 or IEex_ReadDword(creature+0x12)~=area
  or IEex_ReadSignedWord(self+0x5C0,0)<=0
  or IEex_ReadSignedWord(creature+0x5C0,0)<=0 then return end
 -- Same native visibility checks used by our BCS targeting helpers: hidden,
 -- invisibility, current sight radius and walls are checked without marking.
 local seeInvisible=bit.band(IEex_Call(0x6F2C70,{},self,0),0xFF)
 if IEex_Call(0x727B80,{seeInvisible},creature,0)==0
  or IEex_Call(0x44DAC0,{0,creature},self,0)==0 then return end
 local modifier=math.floor((IEex_GetActorStat(source,42)-10)/2)
 -- Native savebonus means DC minus 10. It is deliberately independent of
 -- spell level, caster class, spell focus and the metamagic DC adjustments.
 IEex_ApplyEffectToActor(target,{
  opcode=24,target=2,timing=0,duration=21,parameter2=0,
  savingthrow=16,savebonus=modifier+I2T_GetDivineRank(source),
  resist_dispel=2,casterlvl=IEex_GetActorStat(source,95),
  parent_resource='I2TXVFP',source_id=source,source_target=target,
 })
end
