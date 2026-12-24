-- Patch #46 trial: use the native Ctrl+1 EquipArmor drawing method only.
-- Snapshot lives in a permanent effect, so it can be restored after loading.
local types={
 [0x85B7E4]={method=0x6C64E0,current=0x412,maximum=0x413,tail=0x6C6FD1,helmet=0x6C6FE0,helmetTail=0x6C7D42,helmetName=0xFB2,helmetCell=0xFB6},
 [0x85B8B8]={method=0x6D4FC0,current=0x40E,maximum=0x40F,tail=0x6D62D2,helmet=0x6D62E0,helmetTail=0x6D7A80,helmetName=0x1FE8,helmetCell=0x1FEC},
}
local validated={}
local function animation(sprite)
 local p=IEex_ReadDword(sprite+0x50F0)
 if p<=65535 then return end
 local kind=types[IEex_ReadDword(p)]
 if not kind or IEex_ReadDword(IEex_ReadDword(p)+0x10)~=kind.method then return end
 if validated[kind.method]==nil then
  local bytes={0x64,0xA1,0,0,0,0,0x6A,0xFF}
  local valid=true
  for i,v in ipairs(bytes)do if IEex_ReadByte(kind.method+i-1,0)~=v then valid=false end end
  if IEex_ReadByte(kind.tail,0)~=0xC2 or IEex_ReadWord(kind.tail+1,0)~=8 then valid=false end
  validated[kind.method]=valid
 end
 if not validated[kind.method]then return end
 return p,kind
end
local function helmetMethod(anim,kind)
 if IEex_ReadDword(IEex_ReadDword(anim)+0x14)~=kind.helmet then return false end
 if IEex_ReadDword(kind.helmet)~=0x0000A164 or IEex_ReadWord(kind.helmet+4,0)~=0 then return false end
 return IEex_ReadByte(kind.helmetTail,0)==0xC2 and IEex_ReadWord(kind.helmetTail+1,0)==8
end
local function helmetName(anim,kind)
 local p=IEex_ReadDword(anim+kind.helmetName)
 if p<=65535 then return '' end
 return IEex_ReadLString(p,2):gsub('%z.*','')
end
function I2PSimAppearanceCapture(targetID,sourceID)
 if not IEex_IsSprite(targetID,false) or not IEex_IsSprite(sourceID,false)then return end
 local source=IEex_GetActorShare(sourceID)
 local anim,kind=animation(source)
 if not anim then return end
 local armor=IEex_ReadByte(anim+kind.current,0)
 if armor<49 or armor>52 then return end
 local colors={}
 for i=0,6 do colors[i+1]=IEex_ReadByte(source+0x5C8+i,0)end
 local c1=colors[1]+colors[2]*256+colors[3]*65536+colors[4]*16777216
 local c2=colors[5]+colors[6]*256+colors[7]*65536
 IEex_ApplyEffectToActor(targetID,{
  opcode=500,target=2,timing=9,resist_dispel=0,
  parameter1=armor,parameter2=IEex_ReadDword(source+0x5C4),
  parameter3=c1,parameter4=c2,resource='I2PSIMAV',
  parent_resource='I2PSIMA',source_id=targetID,source_target=targetID,
 })
 if helmetMethod(anim,kind)then
  local name=helmetName(anim,kind)
  if #name>0 and name:match('^%w+$')then
   local code=name:byte(1)+(name:byte(2)or 0)*256
   IEex_ApplyEffectToActor(targetID,{
    opcode=500,target=2,timing=9,resist_dispel=0,
    parameter1=code,parameter2=IEex_ReadDword(source+0x5C4),
    parameter3=c1,parameter4=c2,resource='I2PSIMHV',
    parent_resource='I2PSIMA',source_id=targetID,source_target=targetID,
   })
  end
 end
end
function I2PSIMAV(effectData,sprite)
 local id=IEex_GetActorIDShare(sprite)
 -- Never cover a real armor item equipped later or a different polymorph form.
 if IEex_GetItemSlotRES(id,1)~='' then return end
 if IEex_ReadDword(sprite+0x5C4)~=IEex_ReadDword(effectData+0x1C)then return end
 local anim,kind=animation(sprite)
 if not anim then return end
 local armor=IEex_ReadDword(effectData+0x18)
 if armor<49 or armor>52 or armor>IEex_ReadByte(anim+kind.maximum,0)then return end
 if IEex_ReadByte(anim+kind.current,0)==armor then return end
 -- IEex_Call arguments are in push order: palette pointer, then armor code.
 -- The two whitelisted native methods use thiscall and pop 8 argument bytes.
 IEex_Call(kind.method,{effectData+0x5C,armor},anim,0)
end

-- Saved helmet art and palette only: no item, AC, or item effects.
function I2PSIMHV(effectData,sprite)
 local id=IEex_GetActorIDShare(sprite)
 if IEex_GetItemSlotRES(id,6)~='' then return end
 if IEex_ReadDword(sprite+0x5C4)~=IEex_ReadDword(effectData+0x1C)then return end
 local anim,kind=animation(sprite)
 if not anim or not helmetMethod(anim,kind)then return end
 local code=IEex_ReadDword(effectData+0x18)
 if code<1 or code>65535 then return end
 local name=string.char(code%256)
 if code>=256 then name=name..string.char(math.floor(code/256))end
 if not name:match('^%w+$')then return end
 if helmetName(anim,kind)==name and IEex_ReadDword(anim+kind.helmetCell)~=0 then return end
 local manager=IEex_NewMemoryManager({
  {name='chars',struct='string',constructor={luaArgs={name}}},
  {name='text',struct='CString',constructor={variant='fromString',args={'chars'}}},
 })
 -- Native EquipHelmet(CString&, palette), reverse push order, ret 8.
 IEex_Call(kind.helmet,{effectData+0x5C,manager:getAddress('text')},anim,0)
 manager:free()
end

-- Re-evaluate saved art through IEex's existing actor effect-list callback.
-- Mode 1: at most once per actor effect pass, only when its marker is present.
-- Native item equipping can reset the animation after the first application.
ex_on_tick_functions['I2PSIMAV']=1
ex_on_tick_functions['I2PSIMHV']=1
