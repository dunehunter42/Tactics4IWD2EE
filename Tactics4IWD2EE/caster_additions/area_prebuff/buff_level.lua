-- Shared Tactics #0 repair for custom scripted buffs whose caster level is lost.
-- No CRE/script-name whitelist. Preserve explicit item levels and valid levels.
if I2TBCL_Loaded then return end
I2TBCL_Loaded=true
local spells={
 USWI552={rounds=1,ops={[288]=true,[184]=true,[436]=true,[59]=true,[66]=true,[206]=true,[266]=true,[500]=true,[142]=true}},
 USPR853={rounds=1,ops={[0]=true,[166]=true,[238]=true,[261]=true,[288]=true}},
 USIP652={rounds=2,ops={[0]=true,[142]=true,[288]=true}},
}
local classes={2,3,4,7,8,10,11}
local logged={}
local growthLogged={}
-- ReallyForceSpell(symbolic/numeric) uses the native sprite level byte at
-- 0x966 (0x461253), and stores class 0. Match that exact BCS path, including
-- current HoF levels; do not add class-only bonuses or choose a new class.
function I2TBCL_ScriptedMetadata(id)
 -- #2 can explicitly override a named actor without changing other casters.
 if I2TX_GetCasterLevel then
  local level=I2TX_GetCasterLevel(id)
  if level>0 then return level end
 end
 if not IEex_IsSprite(id,true) then return 1 end
 local p=IEex_GetActorShare(id)
 if not p or p<=0 then return 1 end
 return math.max(1,IEex_ReadByte(p+0x966,0))
end
local function casterLevel(id,class)
 local n=IEex_GetActorStat(id,95+class) or 0
 if n<=0 then return 0 end
 if class==7 or class==8 then n=math.floor(n/2) end
 return math.max(0,math.min(255,n+(IEex_GetActorStat(id,(class==2 or class==10 or class==11) and 79 or 80) or 0)))
end
local function eligible(id,class,res)
 return casterLevel(id,class)>0 and (IEex_GetClassSpellLevel(id,class,res) or 0)>0
end
local function resolve(id,class,res)
 if eligible(id,class,res) then return casterLevel(id,class),class end
 local best,selected=0,0
 for _,c in ipairs(classes) do
  if eligible(id,c,res) then
   local level=casterLevel(id,c)
   if level>best then best,selected=level,c end
  end
 end
 return best,selected
end
function I2TBCL_Normalize(e,creature)
 local res=IEex_ReadLString(e+0x90,8):upper()
 -- I2THG_ReceiptLog: bounded observation only; do not alter effects.
 if res=="SPWI597" then
  local source=IEex_ReadDword(e+0x10C)
  local count=growthLogged[source] or 0
  if count<40 then
   growthLogged[source]=count+1
   local f=io.open('I2T_AnimalGrowth.log','a')
   if f then
    f:write(string.format('%d source=%d target=%d opcode=%d timing=%d duration=%d caster=%d\n',
     IEex_GetGameTick(),source,IEex_GetActorIDShare(creature),IEex_ReadDword(e+0xC),
     IEex_ReadDword(e+0x20),IEex_ReadDword(e+0x24),IEex_ReadDword(e+0xC4)))
    f:close()
   end
  end
 end
 local rule=spells[res]
 if not rule then return end
 local packed=IEex_ReadDword(e+0xC4)
 local old=bit.band(packed,255)
 if old>1 or IEex_ReadDword(e+0x8C)==2 then return end -- explicit item effect
 local op=IEex_ReadDword(e+0xC)
 local timing=IEex_ReadDword(e+0x20)
 local duration=IEex_ReadDword(e+0x24)
 if not rule.ops[op] or (timing~=0 and timing~=4096) then return end
 if op==500 and IEex_ReadLString(e+0x2C,8)~='MEGHOSTW' then return end
 if duration<=0 then return end
 local source=IEex_ReadDword(e+0x10C)
 if not IEex_IsSprite(source,true) then return end
 local class=bit.band(math.floor(packed/256),255)
 local level,selected
 if class==0 and not IEex_IsPartyMember(source) then
  -- Custom RES scripted casts default to 1, unlike symbolic ForceSpell.
  -- Recover the NPC's native scripted level; player casts retain class rules.
  level,selected=I2TBCL_ScriptedMetadata(source),0
 else
  level,selected=resolve(source,class,res)
 end
 if level<=1 then return end
 local seconds=7*rule.rounds*level
 if timing==4096 then
  local applied=IEex_ReadDword(e+0x68)
  if applied==0 or duration<=applied then return end
  -- Late absolute expiry already includes duration modifiers: preserve their ratio.
  seconds=math.ceil(seconds*(duration-applied)/(15*7*rule.rounds*math.max(1,old)))
  duration=applied+seconds*15
 else
  duration=seconds -- before EXEFFMOD; its original duration modifiers run once.
 end
 -- Retain domain/high metadata while restoring the actual caster class/level.
 IEex_WriteDword(e+0xC4,packed-bit.band(packed,65535)+selected*256+level)
 IEex_WriteDword(e+0x24,duration)
 local key=tostring(source)..':'..res
 if not logged[key] then
  logged[key]=true
  local f=io.open('I2T_BuffLevel.log','a')
  if f then
   f:write(string.format('%d source=%d spell=%s level=%d->%d class=%d duration=%d timing=%d\n',
    IEex_GetGameTick(),source,res,old,level,selected,duration,timing));f:close()
  end
 end
end
local original=assert(IEex_ScreenEffectsGlobalFunctions.EXEFFMOD,'Missing native effect modifiers')
IEex_ScreenEffectsGlobalFunctions.EXEFFMOD=function(e,creature)
 I2TBCL_Normalize(e,creature)
 return original(e,creature)
end
