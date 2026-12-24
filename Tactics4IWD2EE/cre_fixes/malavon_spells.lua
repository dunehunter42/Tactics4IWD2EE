-- Tactics #2: equipment-only Malavon perks; original spell resources and slots.
if I2PM_GearLoaded then return end
I2PM_GearLoaded=true
local spellActions={[31]=true,[95]=true,[113]=true,[114]=true,[181]=true,[191]=true,[192]=true,[337]=true}
function I2PMCAST(origin,action,p)
 local id=IEex_GetActorIDShare(p)
 -- Called only by the equipped opcode250 marker. Clear the previous spell's
 -- temporary adjustment before resolving the next action, including interruptions.
 IEex_ApplyEffectToActor(id,{opcode=254,target=2,timing=1,resource='I2PMFAST',source_id=id,source_target=id})
 if not spellActions[IEex_GetActionID(action)] then return end
 local res=IEex_GetActionString1(action):upper()
 if res~='USWI955' then return end
 IEex_ApplyEffectToActor(id,{
  opcode=189,target=2,timing=0,duration=15,parameter1=9,
  resource='I2PMFAST',parent_resource='I2PMFAST',resist_dispel=2,
  source_id=id,source_target=id,
 })
end
IEex_AddActionHookOpcode('I2PMCAST')
-- Decode the native MEWINGBU effect, then hand ownership to the projectile's
-- own effect list. No secondary spell, spell-slot bookkeeping or damage changes.
local function addKnockback(p,e,id)
 local raw=IEex_Malloc(0x30)
 local points=IEex_Malloc(0x10)
 for i=0,0x2F do IEex_WriteByte(raw+i,0) end
 IEex_WriteWord(raw,500);IEex_WriteByte(raw+2,2)
 IEex_WriteDword(raw+4,4);IEex_WriteDword(raw+8,2)
 IEex_WriteDword(raw+0xE,1);IEex_WriteByte(raw+0x12,100)
 IEex_WriteLString(raw+0x14,'MEWINGBU',8)
 IEex_WriteDword(raw+0x24,8);IEex_WriteDword(raw+0x28,2)
 local x,y=IEex_GetActorLocation(id)
 IEex_WriteDword(points,x);IEex_WriteDword(points+4,y)
 IEex_WriteDword(points+8,x);IEex_WriteDword(points+12,y)
 local decoded=IEex_Call(0x48C800,{points+8,id,points,raw},nil,0x10)
 IEex_Free(points);IEex_Free(raw)
 if not decoded or decoded==0 then error('Unable to create Malavon knockback effect') end
 IEex_WriteLString(decoded+0x90,'SPWI707',8)
 for _,offset in ipairs({0x48,0x4C,0x98,0x9C,0xC4,0xC8}) do
  IEex_WriteDword(decoded+offset,IEex_ReadDword(e+offset))
 end
 -- Mark this as an ordinary spell effect, retaining its source/target pipeline.
 IEex_WriteDword(decoded+0x58,IEex_ReadDword(e+0x58))
 IEex_WriteDword(decoded+0x10C,id)
 IEex_Call(0x7FBE4E,{decoded},p+0x7E,0)
end
IEex_MutatorOpcodeFunctions['I2PMKNO']={
 typeMutator=function()end,
 projectileMutator=function()end,
 effectMutator=function(source,origin,creature,p,e)
  if IEex_ReadDword(e+0xC)~=500 or IEex_ReadLString(e+0x2C,8)~='EXDAMAGE'
   or IEex_ReadLString(e+0x90,8)~='SPWI707' then return end
  local flags=ex_projectile_flags[p]
  if not flags or flags.I2PMKnockback then return end
  flags.I2PMKnockback=true
  addKnockback(p,e,IEex_GetActorIDShare(creature))
 end,
}

-- Equipped screen-effect filter: evaluate current allegiance on every packet.
-- Neutral protection ends immediately on Enemy(), without a script-tick delay.
function I2PMIMM(origin,e,p)
 if IEex_ReadByte(p+0x24,0)~=128 then return false end
 local opcode=IEex_ReadDword(e+0xC)
 return opcode==12 or (opcode==500 and IEex_ReadLString(e+0x2C,8)=='EXDAMAGE')
end
