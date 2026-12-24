-- Temporary, bounded read/load diagnostics for independent Patch47.
local traceCount=0
local function trace(message)
 if traceCount>=240 then return end
 traceCount=traceCount+1
 local file=io.open('I2P_SimQuick_Trace.log','a')
 if file then file:write(tostring(os.time())..' sync='..tostring(IEex_InSyncState)..' '..message..'\n');file:close()end
end
trace('MODULE LOAD mode2; helper='..tostring(type(IEex_Helper_GetBridge)))
local traced={}
local function bar(sprite)
 local a={}
 for i=0,8 do a[#a+1]=tostring(IEex_ReadDword(sprite+0x3D14+i*4))end
 return table.concat(a,',')
end
-- Patch #47: snapshot bindings, never copy runtime spell counts or pointers.
local spellMethod,itemMethod=0x714410,0x714DB0
local function nativeOK()
 return IEex_ReadByte(spellMethod,0)==0x6A and IEex_ReadByte(spellMethod+1,0)==0xFF
  and IEex_ReadByte(0x714D9B,0)==0xC2 and IEex_ReadWord(0x714D9C,0)==28
  and IEex_ReadByte(itemMethod,0)==0x6A and IEex_ReadByte(itemMethod+1,0)==0xFF
end
local function slot(code)
 if code>=0 and code<27 then
  local group=math.floor(code/9)+1
  return ({0x360C,0x38DC,0x3AF8})[group]+code%9*0x3C,group
 elseif code>=32 and code<40 then return 0x342C+(code-32)*0x3C,0
 elseif code>=48 and code<51 then return 0x3828+(code-48)*0x3C,0 end
end
local function descriptor(p,kind)
 if kind==0 then
  if IEex_ReadWord(p+0x1A,0)~=2 then return 4294967295,'' end
  return IEex_ReadWord(p+0x1C,0)+IEex_ReadWord(p+0x1E,0)*65536,''
 end
 return IEex_ReadByte(p+0x36,0)+IEex_ReadByte(p+0x37,0)*256+IEex_ReadWord(p+0x38,0)*65536,IEex_ReadLString(p+0x20,8)
end
local function layout(sprite,first,last)
 local value=0
 for i=first,last do
  local v=IEex_ReadDword(sprite+0x3D14+i*4)
  if v<0 or v>255 then v=100 end
  value=value+v*256^(i-first)
 end
 return value
end
-- Native quickslot builder can read per-spell sorcerer counters, which are
-- not the shared pool used for casting. Refresh UI only from the actor books.
local function syncCount(sprite,dest,kind)
 if kind==0 then return end
 local res=IEex_ReadLString(dest+0x20,8)
 if res=='' then return end
 local casterType,level,names
 if kind==1 then
  casterType=IEex_CasterClassToType[IEex_ReadByte(dest+0x36,0)]
  level=IEex_ReadByte(dest+0x37,0)
  if casterType==2 and IEex_ReadWord(dest+0x38,0)~=0 then casterType=8 end
  if not casterType or level<1 or level>9 then return end
  names=IEex_LISTSPLL
 elseif kind==2 then casterType=9;level=1;names=IEex_LISTINNT
 elseif kind==3 then casterType=10;level=1;names=IEex_LISTSONG
 else return end
 local base
 if casterType<=7 then base=sprite+0x4284+(casterType-1)*0x100+(level-1)*0x1C
 elseif casterType==8 then base=sprite+0x4984+(level-1)*0x1C
 elseif casterType==9 then base=sprite+0x4A84
 else base=sprite+0x4AA0 end
 local first,last=IEex_ReadDword(base+4),IEex_ReadDword(base+8)
 if first==0 and last==0 then
  IEex_WriteWord(dest+0x18,0);IEex_WriteByte(dest+0x3A,1);return
 end
 if first<=65535 or last<first or last-first>160000 or (last-first)%16~=0 or not names then return end
 local found,count=false,0
 for p=first,last-1,16 do
  if names[IEex_ReadDword(p)]==res then
   found=true
   local available=IEex_ReadDword(p+8)
   if available==4294967295 then count=-1;break end
   count=count+available
  end
 end
 if found and (casterType==1 or casterType==6)then
  count=IEex_ReadDword(base+0x18)
  if count==4294967295 then count=-1 end
 end
 -- These are CButtonData fields only. Never change spellbook entries/pools.
 IEex_WriteWord(dest+0x18,count<0 and 65535 or math.min(count,32767))
 IEex_WriteByte(dest+0x3A,count==0 and 1 or 0)
end
function I2PSimQuickCapture(targetID,sourceID)
 if not IEex_IsSprite(targetID,false)or not IEex_IsSprite(sourceID,false)then return end
 local source=IEex_GetActorShare(sourceID)
 local function add(code,p2,res,p3,p4)
  IEex_ApplyEffectToActor(targetID,{opcode=500,target=2,timing=9,resist_dispel=0,
   parameter1=code,parameter2=p2,parameter3=p3 or 0,parameter4=p4 or 0,
   resource='I2PSIMQB',vvcresource=res or '',parent_resource='I2PSIMQB',
   source_id=targetID,source_target=targetID})
 end
 for code=0,50 do
  local off,kind=slot(code)
  if off then local p2,res=descriptor(source+off,kind);add(code,p2,res)end
 end
 add(64,layout(source,0,3),'',layout(source,4,7),layout(source,8,8))
 -- Retire original layout-only markers so clearing a clone shortcut remains
 -- possible; our snapshots now persist both its layout and concrete bindings.
 IEex_IterateActorEffects(targetID,function(e)
  if IEex_ReadDword(e+0x10)==500 and IEex_ReadLString(e+0x30,8)=='EXBUTTON'
   and IEex_ReadDword(e+0x1C)<9 then IEex_WriteDword(e+0x114,1)end
 end)
end
local function quickEffect(effectData,sprite)
 local id=IEex_GetActorIDShare(sprite)
 if not IEex_IsSprite(id,false)then return end
 local code=IEex_ReadDword(effectData+0x18)
 local key='I2PSimQuick'..code
 -- GameObjectData is erased on object deletion/load: restores once per load,
 -- then saves the clone's own edits instead of forcing the original layout.
 local epoch=IEex_Helper_GetBridge('IEex_GameObjectData',id,'I2PSimQuickEpoch')or 0
 local ready=IEex_Helper_GetBridge('IEex_GameObjectData',id,key)==epoch
 local tk=tostring(id)..':'..code
 if (traced[tk]or 0)<2 then
  traced[tk]=(traced[tk]or 0)+1
  trace('CALL id='..id..' code='..code..' ready='..tostring(ready)..' epoch='..epoch..' p2='..IEex_ReadDword(effectData+0x1C)..' res='..IEex_ReadLString(effectData+0x6C,8)..' bar='..bar(sprite))
 end
 if code==64 and not ready then trace('LAYOUT RESTORE before='..bar(sprite)..' data='..IEex_ReadDword(effectData+0x1C)..','..IEex_ReadDword(effectData+0x5C)..','..IEex_ReadDword(effectData+0x60))end
 if code==64 then
  if ready then
   IEex_WriteDword(effectData+0x1C,layout(sprite,0,3))
   IEex_WriteDword(effectData+0x5C,layout(sprite,4,7))
   IEex_WriteDword(effectData+0x60,layout(sprite,8,8))
  else
   local values={IEex_ReadDword(effectData+0x1C),IEex_ReadDword(effectData+0x5C),IEex_ReadDword(effectData+0x60)}
   for i=0,8 do
    local group=math.floor(i/4)+1
    local button=math.floor(values[group]/256^(i%4))%256
    IEex_SetActionbarButton(id,i,button)
   end
  end
 else
  local off,kind=slot(code)
  if not off then return end
  local dest=sprite+off
  if ready then
   local p2,res=descriptor(dest,kind)
   IEex_WriteDword(effectData+0x1C,p2)
   IEex_WriteLString(effectData+0x6C,res,8)
  else
   if not nativeOK()then return end
   local p2=IEex_ReadDword(effectData+0x1C)
   if kind==0 then
    local itemSlot=p2%65536;local ability=math.floor(p2/65536)
    if itemSlot<51 and ability<256 and IEex_GetItemSlotRES(id,itemSlot)~='' then
     IEex_Call(itemMethod,{dest,0,ability,itemSlot},sprite,0)
    end
   else
    local res=IEex_ReadLString(effectData+0x6C,8)
    if res~='' then
     local wrapper=IEex_DemandRes(res,'SPL')
     if wrapper:isValid()then
      -- CResRef passed by value (8 bytes), then type, destination, class,
      -- level and auxiliary class selector. Native code reads clone spellbook.
      IEex_Call(spellMethod,{math.floor(p2/65536),math.floor(p2/256)%256,p2%256,
       dest,kind,IEex_ReadDword(effectData+0x70),IEex_ReadDword(effectData+0x6C)},sprite,0)
     end
     wrapper:free()
    end
   end
  end
 end
 local off,kind=slot(code)
 if off then syncCount(sprite,sprite+off,kind)end
 if code==64 and not ready then trace('LAYOUT RESTORE after='..bar(sprite))end
 IEex_Helper_SetBridge('IEex_GameObjectData',id,key,epoch)
end
-- Mode2 is required: every slot has its own marker under the same resource.
-- Mode1 would execute only the first marker per actor and skip the other38.
ex_on_tick_functions['I2PSIMQB']=2

-- An effect pass is forced inside CGameSprite construction. Restoration there
-- is provisional: invalidate it after construction/default-button assignment
-- so a normal post-initialization pass restores instead of saving empty slots.
local function invalidate(sprite)
 local id=IEex_GetActorIDShare(sprite)
 if not IEex_IsSprite(id,true)then return end
 if bit.band(IEex_ReadDword(sprite+0x740),0x400000)==0 then return end
 trace('INIT id='..IEex_GetActorIDShare(sprite)..' flags='..IEex_ReadDword(sprite+0x740)..' bar='..bar(sprite))
 local epoch=IEex_Helper_GetBridge('IEex_GameObjectData',id,'I2PSimQuickEpoch')or 0
 IEex_Helper_SetBridge('IEex_GameObjectData',id,'I2PSimQuickEpoch',epoch+1)
end
local afterConstruct=IEex_Extern_OnAfterConstructSprite
function IEex_Extern_OnAfterConstructSprite(sprite)
 afterConstruct(sprite)
 invalidate(sprite)
end
local defaultButtons=IEex_Extern_ShouldForceDefaultButtons
function IEex_Extern_ShouldForceDefaultButtons(sprite)
 local result=defaultButtons(sprite)
 invalidate(sprite)
 return result
end
local reported={}
function I2PSIMQB(effectData,sprite)
 local ok,err=xpcall(function()quickEffect(effectData,sprite)end,debug.traceback)
 if not ok then
  trace('ERROR '..tostring(err))
  local code=IEex_ReadDword(effectData+0x18)
  if not reported[code]then
   reported[code]=true
   print('IWD2EE Patch #47 quickbar restore: '..tostring(err))
  end
 end
end

-- MESUCREA runs after constructor-time restoration on loaded summons.
-- Its generic layout must yield only when this actor owns a saved quickbar.
function I2PSimQuickOwnsLayout(id)
 if not IEex_IsSprite(id,true)then return false end
 local found=false
 IEex_IterateActorEffects(id,function(e)
  if IEex_ReadDword(e+0x10)==500 and IEex_ReadLString(e+0x30,8)=='I2PSIMQB'
   and IEex_ReadDword(e+0x1C)==64 then found=true end
 end)
 if found and not traced['owns:'..id]then
  traced['owns:'..id]=true;trace('SKIP MESUCREA DEFAULT id='..id)
 end
 return found
end
