-- Tactics #2: Xvim's spell level is independent of his multiclass levels.
-- Match the unique script name, not the target, party, spell or summoned caster.
if I2TXCastingLoaded then return end
I2TXCastingLoaded=true
local function isXvim(p)
 if not p or p<=0 then return false end
 local name=IEex_ReadLString(p+0x554,32):upper()
 -- AR6500 overrides the template's IytXvm name. Exclude the separate statue.
 return name=='IYACHTU_XVIM' or name=='IYTXVM'
end
function I2TX_NativeCasterLevel(p)
 if not isXvim(p) then return 0 end
 return IEex_GetGameDifficulty()==6 and 40 or 24
end
function I2TX_GetCasterLevel(id)
 if not id or not IEex_IsSprite(id,true) then return 0 end
 return I2TX_NativeCasterLevel(IEex_GetActorShare(id))
end
function I2TX_SetLevelArgument(p,arg)
 local level=I2TX_NativeCasterLevel(p)
 if level>0 then IEex_WriteByte(arg,level) end
end
local spellCache={}
local function isSpell(res)
 if not res or res=='' then return false end
 res=res:upper()
 if spellCache[res]==nil then
  local w=IEex_DemandRes(res,'SPL')
  spellCache[res]=w:isValid();w:free()
 end
 return spellCache[res]
end
local function normalize(e)
 local source=IEex_ReadDword(e+0x10C)
 local level=I2TX_GetCasterLevel(source)
 if level==0 then return end
 local parent=IEex_ReadLString(e+0x90,8)
 if not isSpell(parent) then return end
 local packed=IEex_ReadDword(e+0xC4)
 IEex_WriteDword(e+0xC4,packed-bit.band(packed,255)+level)
end
-- Lua-created ApplySpell children must carry the level before native decode.
-- Copy the argument table rather than changing a caller's reusable template.
local apply=assert(IEex_ApplyEffectToActor)
function IEex_ApplyEffectToActor(id,args)
 local level=I2TX_GetCasterLevel(args.source_id)
 if level>0 and (isSpell(args.parent_resource) or
   ((args.opcode==402 or args.opcode==430) and isSpell(args.resource))) then
  local copy={};for k,v in pairs(args) do copy[k]=v end
  local packed=copy.casterlvl or 1
  copy.casterlvl=packed-bit.band(packed,255)+level
  return apply(id,copy)
 end
 return apply(id,args)
end
-- Native ApplySpell children reach this filter before their application.
local filter=assert(IEex_ScreenEffectsGlobalFunctions.EXEFFMOD)
IEex_ScreenEffectsGlobalFunctions.EXEFFMOD=function(e,creature)
 normalize(e)
 return filter(e,creature)
end
-- Add divine rank only while the engine actually tests a saving throw.
-- Restore immediately afterwards: no serialized marker, inherited DC or stacking.
-- Frightful Presence already includes rank in its explicit ability DC.
local saves={}
local logged=0
function I2TX_BeforeSave(e)
 if bit.band(IEex_ReadDword(e+0x3C),0x1C)==0 then return end
 local source=IEex_ReadDword(e+0x10C)
 if I2TX_GetCasterLevel(source)==0 then return end
 local parent=IEex_ReadLString(e+0x90,8):upper()
 if parent=='I2TXVFP' or not isSpell(parent) then return end
 local rank=I2T_GetDivineRank(source)
 if rank<=0 then return end
 local old=IEex_ReadDword(e+0x40)
 local stack=saves[e] or {};saves[e]=stack;stack[#stack+1]=old
 IEex_WriteDword(e+0x40,old+rank)
 if logged<80 then
  logged=logged+1
  local f=io.open('I2T_XvimCasting.log','a')
  if f then f:write(string.format('tick=%d source=%d spell=%s level=%d class=%d power=%d savebonus=%d rank=%d\n',
   IEex_GetGameTick(),source,parent,IEex_ReadByte(e+0xC4,0),IEex_ReadByte(e+0xC5,0),IEex_ReadDword(e+0x14),old,rank));f:close() end
 end
end
function I2TX_AfterSave(e)
 local stack=saves[e]
 if not stack then return end
 IEex_WriteDword(e+0x40,stack[#stack]);stack[#stack]=nil
 if #stack==0 then saves[e]=nil end
end
