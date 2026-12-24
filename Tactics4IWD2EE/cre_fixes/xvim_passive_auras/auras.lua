-- Tactics #2. Equipment native periodic pulse; no BCS or global tick listener.
function I2TXAUC(effect,creature)
 IEex_WriteDword(effect+0x110,1)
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
  or IEex_ReadSignedWord(creature+0x5C0,0)<=0
  or IEex_ReadByte(self+0x838,0)~=0 then return end
 -- Native sight radius, walls, hidden/invisible checks, without marking targets.
 local seeInvisible=bit.band(IEex_Call(0x6F2C70,{},self,0),0xFF)
 if IEex_Call(0x727B80,{seeInvisible},creature,0)==0
  or IEex_Call(0x44DAC0,{0,creature},self,0)==0 then return end
 for _,res in ipairs({'I2TXADS','I2TXAEV'}) do
  IEex_ApplyEffectToActor(target,{
   opcode=402,target=2,timing=1,resource=res,parent_resource=res,
   resist_dispel=2,casterlvl=IEex_ReadDword(effect+0xC4),
   source_id=source,source_target=target,
  })
 end
end
