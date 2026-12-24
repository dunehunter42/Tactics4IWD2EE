-- Private Xvim combat Buffs. No polling, new durations or fixed caster levels.
if I2TXBuffLoaded then return end
I2TXBuffLoaded=true
dofile("override/I2T_BuffNative.lua")
local payloads={
 I2TXBF01={"I2TXBP01","SPWI623"}, -- Mass Haste
 I2TXBF02={"I2TXBP02","USWI958"}, -- Improved Haste
 I2TXBF03={"I2TXBP03","SPWI203"}, -- True Seeing
 I2TXBF04={"I2TXBP04","SPPR215"}, -- Draw Upon Holy Might
 I2TXBF05={"I2TXBP05","SPPR609"}, -- Divine Shell
 I2TXBF06={"I2TXBP06","USPR853"}, -- Unholy Aura
 I2TXBF07={"I2TXBP07","SPWI909"}, -- Aegis
 I2TXBF09={"I2TXBP09","SPWI910"}, -- Executioner's Eyes (HoF)
}
local originals={I2TXBP08="USPR215D",I2TXBE02="EFFEE2",I2TXBE01="EFFEE"}
for _,row in pairs(payloads) do originals[row[1]]=row[2] end
I2TN_RegisterProjectileAlias("I2TXBP01","SPWI623")
I2TN_RegisterProjectileAlias("I2TXBP06","USPR853")

-- Xvim-only doubled area. IWD2 projectiles are built into the engine; modify
-- the actual private payload projectile, including opcode-430 native delivery.
-- Keep ordinary spells, caster metadata, durations and child missiles unchanged.
local doubledProjectiles={I2TXBP01=367,I2TXBP06=258}
IEex_MutatorGlobalFunctions["I2TX_BUFF_RADIUS"] = {
 typeMutator=function(source,actor,missile,res) end,
 projectileMutator=function(source,actor,projectile,res)
  local expected=doubledProjectiles[res]
  if not expected then return end
  if source~=0 and source~=1 and source~=2 and source~=3 and source~=5 then return end
  if IEex_ReadWord(projectile+0x6E,0)+1~=expected then return end
  -- Native area-projectile radius, also used by Widen Spell.
  local radius=IEex_ReadWord(projectile+0x2AE,0)
  IEex_WriteWord(projectile+0x2AE,radius*2)
 end,
 effectMutator=function(source,actor,projectile,effect) end,
}

-- The native numeric ReallyForceSpell path uses the sprite's total-level byte.
-- A custom RES action may arrive with level 1, so set that same native level
-- before decoding the real payload and selecting its level-dependent header.
function I2TXBUFF(effectData,creatureData)
 -- Opcode 500 must be completed explicitly; timing=1 alone is insufficient.
 if IEex_ReadDword(effectData+0x110)~=0 then return end
 IEex_WriteDword(effectData+0x110,1)
 if IEex_CheckForEffectRepeat(effectData,creatureData) then return end
 local wrapper=IEex_ReadLString(effectData+0x90,8):upper()
 local row=payloads[wrapper]
 if not row then return end
 local actor=IEex_ReadDword(effectData+0x10C)
 if not IEex_IsSprite(actor,true) then return end
 local level=I2TBCL_ScriptedMetadata(actor)
 if I2TN_CombatCast(actor,row[1],level) then return end
 local x,y=IEex_GetActorLocation(actor)
 IEex_ApplyEffectToActor(actor,{
  opcode=402,target=2,timing=1,resource=row[1],parent_resource=row[1],
  casterlvl=level,spell_penetration=2*(IEex_GetActorStat(actor,223) or 0),
  source_id=actor,source_target=actor,source_x=x,source_y=y,
  target_x=x,target_y=y,resist_dispel=2,
 })
end

-- Retain native stacking, spell-school handling, duration modifiers and logs.
-- Only effects decoded from these private payloads lose their dispellable bit.
-- Native ApplySpell can retain a lower-level duration even when the copied
-- effect carries the correct caster metadata. Restore SPL V2 per-level duration
-- before native duration modifiers; fixed durations and children stay untouched.
local durationRules={}
local function durationRule(res)
 if durationRules[res]~=nil then return durationRules[res] end
 local wrapper=IEex_DemandRes(res,"SPL")
 if not wrapper:isValid() then wrapper:free();error("Missing original Buff: "..res) end
 local data=wrapper:getData()
 local rule=false
 if bit.band(IEex_ReadDword(data+0x18),0x4000)~=0 then
  rule={IEex_ReadByte(data+0x72,0),IEex_ReadByte(data+0x73,0)}
 end
 wrapper:free()
 durationRules[res]=rule
 return rule
end
local original=assert(IEex_ScreenEffectsGlobalFunctions.EXEFFMOD)
IEex_ScreenEffectsGlobalFunctions.EXEFFMOD=function(e,creature)
 local parent=IEex_ReadLString(e+0x90,8):upper()
 local base=originals[parent]
 if not base then return original(e,creature) end
 -- Keep the private identity on ApplySpell dispatch itself. Its decoded payload
 -- must reach this filter before restoring the stock stacking identity.
 if IEex_ReadDword(e+0xC)==402 and IEex_ReadLString(e+0x2C,8):upper()==parent then
  return original(e,creature)
 end
 local rule=durationRule(base)
 local timing=IEex_ReadDword(e+0x20)
 if rule and (timing==0 or timing==3 or timing==4) then
  local packed=IEex_ReadDword(e+0xC4)
  local level=bit.band(packed,255)
  local source=IEex_ReadDword(e+0x10C)
  -- Opcode 402 may decode a private payload at a lower native level before its
  -- caster metadata is finalized. Recover the same scripted level used above.
  if IEex_IsSprite(source,true) then
   level=I2TBCL_ScriptedMetadata(source)
   IEex_WriteDword(e+0xC4,packed-bit.band(packed,255)+level)
  end
  IEex_WriteDword(e+0x24,7*(rule[2]+rule[1]*math.max(1,level)))
 end
 IEex_WriteLString(e+0x90,base,8)
 IEex_WriteDword(e+0x58,bit.band(IEex_ReadDword(e+0x58),0xFFFFFFFE))
 local result=original(e,creature)
 IEex_WriteDword(e+0x58,bit.band(IEex_ReadDword(e+0x58),0xFFFFFFFE))
 return result
end
