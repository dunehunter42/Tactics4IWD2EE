-- Natural flight is controlled by the equipped modifier, never by combat BCS.
-- Timed payloads have their own source; Flight/Ghostform effects are not removed.
local contactInterval=15 -- One second at 15 ticks/second.
local source='I2TFLACT'
local untilLocal='I2TF_Contact'
local seen,areas={},{}
local attacks={[3]=true,[94]=true,[98]=true,[105]=true,[134]=true,
 [31]=true,[95]=true,[113]=true,[114]=true,[191]=true,[192]=true}
local function live(p)
 return p and p>0 and IEex_ReadSignedWord(p+0x5C0,0)>0
  and bit.band(IEex_ReadDword(p+0x5BC),0xFC0)==0
end
local function ids(area,now)
 local c=areas[area]
 if c and now>=c.tick and now-c.tick<15 then return c.ids end
 c={tick=now,ids={}};areas[area]=c
 IEex_IterateIDs(area,0x31,function(id)c.ids[#c.ids+1]=id end)
 return c.ids
end
local function contact(id,p,now)
 local area=IEex_ReadDword(p+0x12)
 if area==0 or IEex_ReadByte(p+0x838,0)~=0 or IEex_InCutsceneMode() then return false end
 local seeInvisible=bit.band(IEex_Call(0x6F2C70,{},p,0),0xFF)
 for _,other in ipairs(ids(area,now)) do
  if other~=id and IEex_IsSprite(other,false) and IEex_CompareActorAllegiances(id,other)==-1 then
   local q=IEex_GetActorShare(other)
   if live(q) and IEex_ReadDword(q+0x12)==area and IEex_ReadByte(q+0x838,0)==0 then
    -- Incoming attacks/casts count even if their source is invisible or the hit misses.
    if attacks[IEex_ReadWord(q+0x476,0)] and IEex_ReadDword(q+0x4BE)==id then return true end
    if IEex_Call(0x727B80,{seeInvisible},q,0)~=0 and IEex_Call(0x44DAC0,{0,q},p,0)~=0 then return true end
   end
  end
 end
 return false
end
local function ownEffects(id)
 local own,other={},false
 IEex_IterateActorEffects(id,function(e)
  local op=IEex_ReadDword(e+0x10)
  local res=IEex_ReadLString(e+0x30,8):upper()
  local parent=IEex_ReadLString(e+0x94,8):upper()
  if parent==source and IEex_ReadDword(e+0x114)==0 then own[#own+1]=e
  elseif op==500 and res=='MEGHOSTW' and IEex_ReadDword(e+0x114)==0 then
   -- Old saved equipment instances can retain the previous four equipped effects.
   -- Retire only those four effects, not the modifier's other equipped properties.
   if parent=='I2TFLYB' or parent=='I2TFLYP' then IEex_WriteDword(e+0x114,1)
   else other=true end
  end
  if (parent=='I2TFLYB' or parent=='I2TFLYP') and
   ((op==288 and IEex_ReadDword(e+0x20)==184) or
    (op==184 and res=='MEGHOSTW') or (op==142 and IEex_ReadDword(e+0x20)==175 and res=='MEGHOSTW')) then
   IEex_WriteDword(e+0x114,1)
  end
 end)
 return own,other
end
local function extend(effects,now)
 for _,e in ipairs(effects) do
  local timing=IEex_ReadDword(e+0x24)
  -- Active timed effects use absolute 15-Hz ticks. Never multiply by caster level.
  if timing==4096 then IEex_WriteDword(e+0x28,now+105)
  elseif timing==0 then IEex_WriteDword(e+0x28,7) end
 end
end
local function grant(id,now,other)
 for _,a in ipairs({
  {opcode=288,parameter2=184},
  {opcode=184,parameter2=1,resource='MEGHOSTW'},
  {opcode=500,resource='MEGHOSTW'},
  {opcode=142,parameter2=175,resource='MEGHOSTW'},
 }) do
  -- Ghostform can supply movement without supplying natural Flight's state 184.
  -- Keep the flight state, terrain handling and icon; share its movement controller.
  if not other or a.opcode~=500 then
   a.target=2;a.timing=0;a.duration=7;a.resist_dispel=2
   a.parent_resource=source;a.source_id=id;a.source_target=id
   IEex_ApplyEffectToActor(id,a)
  end
 end
end
local function ground(id,p)
 local area=IEex_ReadDword(p+0x12)
 if area==0 then return false end
 local wrapper=IEex_DemandRes(IEex_ReadLString(area,8)..'SR','BMP')
 if not wrapper:isValid() then wrapper:free();return false end
 local ok,allowed=pcall(function()
  local data=wrapper:getData()
  local w,h=IEex_ReadDword(data+0x12),IEex_ReadDword(data+0x16)
  local cw,ch=IEex_ReadByte(0x84D6A0,0),IEex_ReadByte(0x84D6A1,0)
  if w<1 or h<1 or cw<1 or ch<1 then return false end
  local x,y=IEex_GetActorLocation(id);x=math.floor(x/cw);y=math.floor(y/ch)
  if x<0 or y<0 or x>=w or y>=h then return false end
  local terrain=IEex_GetBitmapPixelIndex(data,x,y)
  return terrain>=0 and terrain<16 and IEex_ReadByte(p+0x50BB+terrain,0)~=255
 end)
 wrapper:free();return ok and allowed
end
local function clearMovement(id)
 local key=tostring(id)
 if ex_ghostwalk_dest then ex_ghostwalk_dest[key]=nil end
 if ex_ghostwalk_direction then ex_ghostwalk_direction[id]=nil end
 if ex_previous_ghostwalk_tick then ex_previous_ghostwalk_tick[id]=nil end
 if ex_current_ghostwalk_target_offset then
  local old=ex_current_ghostwalk_target_offset[key]
  if old and ex_ghostwalk_offsets_taken then
   local slots=ex_ghostwalk_offsets_taken[tostring(old[1])]
   if slots then slots[old[2]..'.'..old[3]]=nil end
  end
  ex_current_ghostwalk_target_offset[key]=nil
 end
end
local function update(id,p,now,forced)
 if not live(p) then return end
 local area=IEex_ReadDword(p+0x12)
 local c=seen[id]
 if not c or c.ptr~=p or c.area~=area or now<c.tick then
  c={ptr=p,area=area,tick=now-15,refresh=now-15,contactTick=now-contactInterval,hasContact=false};seen[id]=c
 end
 if not forced and now>=c.tick and now-c.tick<15 then return end
 c.tick=now
 -- Ending a cutscene, revealing an actor or changing allegiance invalidates
 -- the old "no contact" result. These cheap gates do not scan other actors.
 local hidden=IEex_ReadByte(p+0x838,0)~=0
 local cutscene=IEex_InCutsceneMode()
 local ea=IEex_ReadByte(p+0x24,0)
 local recheck=(c.hidden and not hidden) or (c.cutscene and not cutscene)
  or (c.ea~=nil and c.ea~=ea)
 c.hidden=hidden;c.cutscene=cutscene;c.ea=ea
 local deadline=IEex_GetActorLocal(id,untilLocal) or 0
 if deadline>now+90 then deadline=0 end
 -- Hostile visibility scans and lightweight maintenance run once per second.
 -- Hostile hit callbacks still bypass the throttle.
 if forced then
  c.hasContact=true;c.contactTick=now
 elseif recheck or now<c.contactTick or now-c.contactTick>=contactInterval then
  c.hasContact=contact(id,p,now);c.contactTick=now
 end
 if c.hasContact then
  deadline=now+90;IEex_SetActorLocal(id,untilLocal,deadline)
 end
 local own,other=ownEffects(id)
 local expected=other and 3 or 4
 if #own>0 and #own~=expected then
  IEex_ApplyEffectToActor(id,{opcode=254,target=2,timing=1,resource=source,source_id=id,resist_dispel=2});own={}
 end
 if deadline>now then
  if #own==0 then grant(id,now,other);c.refresh=now
  elseif now<c.refresh or now-c.refresh>=15 then extend(own,now);c.refresh=now end
 elseif #own>0 then
  if ground(id,p) then
   IEex_ApplyEffectToActor(id,{opcode=254,target=2,timing=1,resource=source,source_id=id,resist_dispel=2})
   if not other then clearMovement(id) end
  elseif now<c.refresh or now-c.refresh>=15 then
   -- Wait for walkable terrain rather than landing inside a wall or over a gap.
   extend(own,now);c.refresh=now
  end
 end
end
function I2TCFLY(effect,p,special)
 if not special then return end
 local id=IEex_GetActorIDShare(p)
 if not id or not IEex_IsSprite(id,false) then return end
 update(id,p,IEex_GetGameTick(),false)
end
function I2TCFHIT(effect,p)
 if IEex_CheckForEffectRepeat(effect,p) then return end
 local id=IEex_GetActorIDShare(p);local attacker=IEex_ReadDword(effect+0x10C)
 if not attacker or not IEex_IsSprite(attacker,false) or IEex_CompareActorAllegiances(id,attacker)~=-1 then return end
 update(id,p,IEex_GetGameTick(),true)
end
-- Existing native opcode-500 dispatch, restricted to equipped actors. No global tick hook.
ex_on_tick_functions['I2TCFLY']=1
