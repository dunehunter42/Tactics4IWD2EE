-- Tactics #2: private Xvimian Monk order abilities, attached through permanent effects.
if I2TX_OrderLoaded then return end
I2TX_OrderLoaded=true
local function member(id)
 if not IEex_IsSprite(id,false) then return false end
 local found=false
 IEex_IterateActorEffects(id,function(e)
  if IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==225
   and IEex_ReadLString(e+0x30,8):upper()=='I2TXHIT' then found=true end
 end)
 return found
end
local function level(id) return IEex_GetActorStat(id,101) end
local function living(p)
 return p and p>0 and IEex_ReadSignedWord(p+0x5C0,0)>0
  and bit.band(IEex_ReadDword(p+0x5BC),0xFC0)==0
end
function I2TXAUR(effect,creature)
 if IEex_CheckForEffectRepeat(effect,creature) then return end
 local source=IEex_GetActorIDShare(creature)
 if not member(source) or level(source)<2 or not living(creature) then return end
 local now=IEex_GetGameTick()
 if IEex_GetActorLocal(source,'I2TX_AuraNext')>now then return end
 -- Native LOCALS persist in saves; no global variables or polling are added.
 IEex_SetActorLocal(source,'I2TX_AuraNext',now+105)
 local area=IEex_ReadDword(creature+0x12)
 if area==0 then return end
 local x,y=IEex_GetActorLocation(source)
 local savebonus=math.floor(level(source)/2)+math.floor((IEex_GetActorStat(source,39)-10)/2)
 IEex_IterateIDs(area,0x31,function(target)
  if target==source or not IEex_IsSprite(target,false)
   or IEex_CompareActorAllegiances(source,target)~=-1 then return end
  local p=IEex_GetActorShare(target)
  if not living(p) or IEex_ReadDword(p+0x12)~=area or IEex_ReadByte(p+0x838,0)~=0 then return end
  local tx,ty=IEex_GetActorLocation(target)
  if ((tx-x)/16)^2+((ty-y)/12)^2>400 then return end
  -- Engine savebonus is DC minus 10. Native fear handles saves and immunity.
  IEex_ApplyEffectToActor(target,{opcode=24,target=2,timing=0,duration=7,
   parameter2=0,savingthrow=16,savebonus=savebonus,resist_dispel=2,
   casterlvl=level(source),parent_resource='I2TXAUR',source_id=source,source_target=target})
 end)
end
function I2TXHIT(effect,creature)
 if IEex_CheckForEffectRepeat(effect,creature) then return end
 local source=IEex_ReadDword(effect+0x10C)
 if not member(source) or level(source)<6 then return end
 local s=IEex_GetActorShare(source)
 if not living(s) or not living(creature) or IEex_ReadDword(s+0x12)~=IEex_ReadDword(creature+0x12) then return end
 if bit.band(IEex_ReadDword(creature+0x5BC),0xC)==0 then return end
 local target=IEex_GetActorIDShare(creature)
 local damage=2+math.floor((level(source)-6)/4)
 -- The permanent native 225 effect has matchHeader=1: successful melee hits only.
 -- Native physical damage, no additional attack/on-hit dispatch or save.
 IEex_ApplyEffectToActor(target,{opcode=12,target=2,timing=1,
  parameter1=damage,parameter2=0,resist_dispel=2,
  parent_resource='I2TXORD',source_id=source,source_target=target})
end
