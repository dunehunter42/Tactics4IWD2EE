-- Tactics #0 shared native projectile delivery. Original spell resources remain unchanged.
-- Source-only effects follow native ForceSpell routing; recipient effects use original projectiles.
if I2TN_Loaded then return end
I2TN_Loaded=true
-- I2THG_GhostformDelivery: only the private spell crosses from Harshom to animals.
if type(ex_ethereal_sources)=="table" then ex_ethereal_sources["SPWI597"]=true end

dofile("override/I2T_BuffLevel.lua")
dofile("override/I2T_BuffVisuals.lua")
local pending={}
local launching
local combatReceipts={}
local projectiles={SPWI597=366,SPPR101=235,SPPR108=237,SPPR203=242,SPPR312=251,SPPR313=252,SPPR319=307,SPPR406=256,SPPR408=257,SPPR414=259,SPPR511=265,SPPR610=310,SPPR729=358,SPWI419=254,SPWI421=254,SPWI623=366,SPWI709=272,USIP729=358,USPR853=257}
-- Register private variants without altering the original projectile definitions.
local projectileOriginals={}
function I2TN_RegisterProjectileAlias(alias,original)
 alias,original=alias:upper(),original:upper()
 projectiles[alias]=projectiles[original]
 projectileOriginals[alias]=original
end
local function hidden(id)
 if not id or not IEex_IsSprite(id,false) then return false end
 local p=IEex_GetActorShare(id)
 return p and p>0 and IEex_ReadByte(p+0x838,0)~=0
end
local function area(id)
 local p=IEex_GetActorShare(id)
 if not p or p<=0 then return '' end
 local a=IEex_ReadDword(p+0x12)
 return a~=0 and IEex_ReadLString(a,8):upper() or ''
end
local function log(msg)
 local f=io.open('I2T_BuffNative.log','a')
 if f then f:write(IEex_GetGameTick(),' ',msg,'\n');f:close() end
end
function I2TN_Quiet(id) return false end -- synchronous area quiet context remains in I2TAG.

-- The stock ForceSpell implementation (0x4618E0) transfers target1 effects into
-- CMessageAddEffect (vtable0x8487CC), marking resist/dispel bit2. Route the same
-- already-decoded effect object through the same message, without rebuilding it.
-- The message owns the effect; returning true prevents the projectile list owning it too.
local previousAdd=assert(IEex_Extern_OnAddEffectToProjectile,'Projectile hook unavailable')
assert(IEex_ReadDword(0x8487CC+0x18)==0x4F8CA0,'Unsupported CMessageAddEffect vtable')
function IEex_Extern_OnAddEffectToProjectile(list,esp)
 local context=launching
 if context then
  local e=IEex_ReadDword(esp+4)
  if context.combat and IEex_ReadDword(e+0x10C)==context.id
   and (IEex_ReadLString(e+0x90,8):upper()==context.res
    or IEex_ReadLString(e+0x90,8):upper()==context.original) then
   -- SPL effects have no effect-variable name. Its unused final DWORD is copied
   -- by native CGameEffect::CopyFromBase (0x48C7BA), unlike IEex's +D0 identity.
   -- Clear this transport receipt before an ally's effect is allowed to execute.
   assert(IEex_ReadDword(e+0xC0)==0,'Unexpected group effect-variable data')
   local token=math.random(0x7FFFFFFF)
   IEex_WriteDword(e+0xC0,token)
   local parent=IEex_ReadLString(e+0x90,8):upper()
   local key=tostring(context.id)..":"..tostring(token)..":"..parent
   local started=IEex_GetGameTick()
   IEex_Helper_SetBridge('I2TN_CombatReceipts',key,'started',started)
   IEex_Helper_SetBridge('I2TN_CombatReceipts',key,'expires',started+180)
   combatReceipts[key]=started+180
  end
  if IEex_ReadDword(e+0x10)==1
    and IEex_ReadDword(e+0x10C)==context.id
    and (IEex_ReadLString(e+0x90,8):upper()==context.res
     or IEex_ReadLString(e+0x90,8):upper()==context.original) then
   local game=IEex_ReadDword(0x8CF6DC)
   assert(game and game>0,'Game message handler unavailable')
   -- Allocate with the game operator new; CMessageAddEffect later frees this object.
   local message=IEex_Call(0x7FC95B,{0x10},nil,0x4)
   assert(message and message>0,'Unable to allocate native buff effect message')
   IEex_WriteDword(e+0x58,bit.bor(IEex_ReadDword(e+0x58),2))
   -- AddEffectToProjectile stamps an impact projectile before its Lua hook.
   -- Original caster-only effects never enter a projectile; restore their default.
   IEex_WriteDword(e+0x9C,0)
   IEex_WriteDword(message,0x8487CC)
   IEex_WriteDword(message+4,context.id)
   IEex_WriteDword(message+8,context.id)
   IEex_WriteDword(message+0xC,e)
   IEex_Call(0x4F7500,{0,message},game+0x4980,0)
   context.self=context.self+1
   return true
  end
 end
 return previousAdd(list,esp)
end
-- Share pending feedback metadata: delivery may occur after this Lua call,
-- including in another IEex Lua state. No gameplay effects are stored here.
local function quietKey(id,res) return tostring(id)..":"..res end
local function publish(id,res,row)
 local key=quietKey(id,res)
 if row then
  IEex_Helper_SetBridge('I2TN_AreaQuiet',key,'started',row.started)
  IEex_Helper_SetBridge('I2TN_AreaQuiet',key,'expires',row.expires)
  IEex_Helper_SetBridge('I2TN_AreaQuiet',key,'area',row.area)
 else
  IEex_Helper_EraseBridgeKey('I2TN_AreaQuiet',key)
 end
end
local function launch(id,res,casterlvl,prebuff,combat)
 res=res:upper()
 local previousPending=pending[id] and pending[id][res]
 if prebuff and hidden(id) then
  local now=IEex_GetGameTick()
  pending[id]=pending[id] or {}
  pending[id][res]={started=now,expires=now+180,area=area(id)}
  publish(id,res,pending[id][res])
 end
 -- Register even when the caller falls back to the original opcode 402 route.
 local projectile=projectiles[res]
 if not projectile then return false end
 assert(type(casterlvl)=='number','Missing group buff caster metadata')
 local x,y=IEex_GetActorLocation(id)
 local outer=launching
 local context={id=id,res=res,original=projectileOriginals[res],self=0,combat=combat}
 launching=context
 local ok,err=xpcall(function()
  IEex_ApplyEffectToActor(id,{
   opcode=430,target=2,timing=1,parameter2=projectile,
   resource=res,parent_resource=res,casterlvl=casterlvl,
   spell_penetration=2*(IEex_GetActorStat(id,223) or 0),
   source_id=id,source_target=id,source_x=x,source_y=y,
   target_x=x,target_y=y,resist_dispel=2,
  })
 end,debug.traceback)
 launching=outer
 if not ok then
  if pending[id] then pending[id][res]=previousPending end
  publish(id,res,previousPending)
  error(err)
 end
 log('NATIVE_PROJECTILE source='..id..' res='..res..' missile='..(projectile+1)..' self='..context.self..' prebuff='..tostring(prebuff))
 return true
end
function I2TN_AreaCast(id,script,res,casterlvl) return launch(id,res,casterlvl,true) end
-- The coordinator may reserve a plan only when caster delivery is synchronous.
-- Known group spells resolve on the caster through the same opcode 402 path as
-- personal buffs; their original projectile still delivers to every other recipient.
function I2TN_CombatImmediate(res)
 return type(res)=="string" and type(IEex_AddScreenEffectsGlobal)=="function"
end
function I2TN_CombatCast(id,res,casterlvl)
 res=res:upper()
 if pending[id] then pending[id][res]=nil end
 publish(id,res,nil) -- a new combat cast must not inherit prebuff silence
 if not projectiles[res] then return false end
 -- I2THG_RecipientOnly: an ineligible caster must not immunize the launch.
 -- Keep native Animal Growth targeting and all recipient effects unchanged.
 if res=="SPWI597" and not (IEex_ReadByte(IEex_GetActorShare(id)+0x25,0)==2) then
  return launch(id,res,casterlvl,false,true)
 end
 local x,y=IEex_GetActorLocation(id)
 IEex_ApplyEffectToActor(id,{
  opcode=402,target=2,timing=1,resource=res,parent_resource=res,
  source_id=id,source_target=id,source_x=x,source_y=y,target_x=x,target_y=y,
  casterlvl=casterlvl,spell_penetration=2*(IEex_GetActorStat(id,223) or 0),resist_dispel=2,
 })
 return launch(id,res,casterlvl,false,true)
end
IEex_AddScreenEffectsGlobal('I2TNCAS',function(e,p)
 local source=IEex_ReadDword(e+0x10C)
 local token=IEex_ReadDword(e+0xC0)
 if token==0 then return end
 local res=IEex_ReadLString(e+0x90,8):upper()
 local key=tostring(source)..":"..tostring(token)..":"..res
 local expires=IEex_Helper_GetBridge('I2TN_CombatReceipts',key,'expires')
 if not expires then return end
 local started=IEex_Helper_GetBridge('I2TN_CombatReceipts',key,'started')
 local now=IEex_GetGameTick()
 if started and now>=started and now<=expires then
  if source==IEex_GetActorIDShare(p) then return true end
  IEex_WriteDword(e+0xC0,0) -- original recipient effect data, before native execution
 end
end)
local function quietProjectile(source,res)
 if not hidden(source) then return false end
 local row=pending[source] and pending[source][res]
 if not row then
  local key=quietKey(source,res)
  local expires=IEex_Helper_GetBridge('I2TN_AreaQuiet',key,'expires')
  if expires then row={expires=expires,started=IEex_Helper_GetBridge('I2TN_AreaQuiet',key,'started'),area=IEex_Helper_GetBridge('I2TN_AreaQuiet',key,'area')} end
 end
 local now=IEex_GetGameTick()
 return row and row.started and now>=row.started and now<=row.expires and row.area==area(source) or false
end
function I2TN_RecordAreaVisual(visual,projectile)
 if not visual or visual<0x10000 or not projectile or projectile<0x10000 then return end
 if IEex_ReadDword(visual)~=0x84F0DC or IEex_ReadDword(projectile)~=0x84F1C4 then return end
 local index=math.floor(visual/8)%32768
 local entry=I2TN_AreaVisualRecords+index*8
 IEex_WriteDword(entry+4,0) -- reused pointers never inherit silence
 IEex_WriteDword(entry,visual)
 local source=IEex_ReadDword(projectile+0x76)
 local res=IEex_ReadLString(projectile+0x18A,8):upper()
 if quietProjectile(source,res) then IEex_WriteDword(entry+4,1) end
end
IEex_AddScreenEffectsGlobal('I2TNQUI',function(e,p)
 local op=IEex_ReadDword(e+0xC)
 if op~=139 and op~=233 and op~=218 and op~=407 then return end
 if IEex_ReadByte(p+0x838,0)==0 then return end
 local source=IEex_ReadDword(e+0x10C)
 if not hidden(source) then return end
 local res=IEex_ReadLString(e+0x90,8):upper()
 local bank=pending[source]
 local row=bank and bank[res]
 if not row then
  local key=quietKey(source,res)
  local expires=IEex_Helper_GetBridge('I2TN_AreaQuiet',key,'expires')
  if expires then row={expires=expires,started=IEex_Helper_GetBridge('I2TN_AreaQuiet',key,'started'),area=IEex_Helper_GetBridge('I2TN_AreaQuiet',key,'area')} end
 end
 local now=IEex_GetGameTick()
 if not row or not row.started or now<row.started or now>row.expires or row.area~=area(source) then return end
 if op==139 or op==233 then return true end
 -- Opcodes 218 and 407 create native Iron Skins/Stoneskin/Death Ward feedback.
 -- Its native +CC checks gate only the message; keep the effect and metadata.
 local flags=IEex_ReadDword(e+0xCC)
 if flags~=0 then
  IEex_WriteDword(e+0xD4,bit.bor(flags,IEex_ReadDword(e+0xD4)))
  IEex_WriteDword(e+0xCC,0)
 end
end)
ex_on_tick_functions['I2TN_Cleanup']=0
local lastCleanup=-1
function I2TN_Cleanup()
 local now=IEex_GetGameTick()
 if now==lastCleanup then return end
 lastCleanup=now
 for key,expires in pairs(combatReceipts) do
  if now>expires or now<expires-180 then
   if IEex_Helper_GetBridge('I2TN_CombatReceipts',key,'expires')==expires then
    IEex_Helper_EraseBridgeKey('I2TN_CombatReceipts',key)
   end
   combatReceipts[key]=nil
  end
 end
 for id,bank in pairs(pending) do
  for res,row in pairs(bank) do
   if now<row.started or now>row.expires or not IEex_IsSprite(id,false) or area(id)~=row.area then
    local key=quietKey(id,res)
    if IEex_Helper_GetBridge('I2TN_AreaQuiet',key,'expires')==row.expires then publish(id,res,nil) end
    bank[res]=nil
   end
  end
  if not next(bank) then pending[id]=nil end
 end
end

-- The range pulse is a child CGameFireball, separate from opcode 233 visuals.
-- Record ownership once at creation; drawing does no Lua calls or actor scans.
if IEex_AbsoluteOnce then
 IEex_Helper_SynchronizedBridgeOperation('I2TN_AreaVisualRecords',function(bridge)
  I2TN_AreaVisualRecords=IEex_Helper_GetBridgeNL(bridge,'memory')
  if not I2TN_AreaVisualRecords then
   I2TN_AreaVisualRecords=IEex_Malloc(32768*8)
   for i=0,32768*8-1,4 do IEex_WriteDword(I2TN_AreaVisualRecords+i,0) end
   IEex_Helper_SetBridgeNL(bridge,'memory',I2TN_AreaVisualRecords)
  end
 end)
 IEex_AbsoluteOnce('I2TN_HiddenAreaVisualV1',function()
  if IEex_Vanilla then return end
  local sites={{0x56F58C,{0xE8,0x9F,0xC9,0xFF,0xFF}},{0x56D730,{0x8B,0x44,0x24,0x08,0x83,0xEC,0x4C}}}
  for _,site in ipairs(sites) do for i,b in ipairs(site[2]) do
   if IEex_ReadByte(site[1]+i-1,0)~=b then error('Tactics #0: unsupported area visual instructions') end
  end end
  IEex_DisableCodeProtection()
  IEex_HookAfterCall(0x56F58C,IEex_FlattenTable({[[
   !push_all_registers_iwd2
  ]],IEex_GenLuaCall('I2TN_RecordAreaVisual',{['args']={{'!push(eax)'},{'!push(esi)'}}}),[[
   @call_error
   !pop_all_registers_iwd2
  ]]}))
  local function dword(v) return string.format('%02X %02X %02X %02X',v%256,math.floor(v/256)%256,math.floor(v/65536)%256,math.floor(v/16777216)%256) end
  IEex_HookRestore(0x56D730,0,7,IEex_FlattenTable({[[
   9C 50 52
   8B C1 C1 E8 03 25 FF 7F 00 00 C1 E0 03
   05 ]],dword(I2TN_AreaVisualRecords),[[
   39 08
   !jne_dword >area_visual_allow
   83 78 04 01
   !jne_dword >area_visual_allow
   5A 58 9D
   !ret(0xC)
   @area_visual_allow
   5A 58 9D
  ]]}))
  IEex_EnableCodeProtection()
  print('Tactics #0: hidden prebuff range visuals suppressed at drawing only.')
 end)
end
