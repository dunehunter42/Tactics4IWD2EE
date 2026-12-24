-- Patch #48: MEDAMSLV feedback only. No game access during initialization.
if I2PDRFeedbackLoaded then return end
local native=MEDAMSLV
if type(native)~='function' then
 print('Patch #48: MEDAMSLV unavailable; feedback disabled without changing damage.')
 return
end
I2PDRFeedbackLoaded=true
-- Existing material/compound types retain their own translated description.
-- Type13 is the verified Good-flag bypass used by Xvim's otherwise silent DR.
local labels={[12]='good',[13]='non-good'}
local function message(sprite,text)
 local actor=IEex_GetActorIDShare(sprite)
 local name=IEex_GetActorName(actor)
 -- Same native status-message body color and major-palette name color as
 -- Tactics' existing Subvocal Casting feedback. Do not change the log font.
 local bodyColor=0x00BED7D7
 local index=IEex_ReadByte(sprite+0x5CA,0)
 local nameColor=IEex_ReadDword(0x85E8D8+index*4)
 IEex_RunWithStackManager({
  {name='textChars',struct='string',constructor={luaArgs={text}}},
  {name='nameChars',struct='string',constructor={luaArgs={name}}},
  {name='textCString',struct='CString',constructor={variant='fromString',args={'textChars'}}},
  {name='nameCString',struct='CString',constructor={variant='fromString',args={'nameChars'}}},
 },function(manager)
  IEex_Call(0x692290,{0,-1,bodyColor,nameColor,manager:getAddress('textCString'),
   manager:getAddress('nameCString')},IEex_GetEngineWorld(),0)
 end)
end
local function textFor(origin,reference,removed)
 if reference>0 then
  -- Preserve existing translated wording and bypass conditions where present.
  local old=IEex_FetchString(reference)
  local text,count=old:gsub('%d+',tostring(removed),1)
  if count>0 then return text end
 end
 local kind=IEex_ReadWord(origin+0x1C,0)
 if kind==0 then
  return string.format('%d damage resisted from weapon of less than +%d enchantment',
   removed,IEex_ReadWord(origin+0x1E,0)+1)
 elseif kind==22 then
  return removed..' damage resisted except from a good-aligned piercing weapon'
 elseif labels[kind] then
  return removed..' damage resisted from '..labels[kind]..' weapon'
 end
 return removed..' damage resisted by damage reduction'
end
MEDAMSLV=function(origin,e,sprite)
 local before=IEex_ReadDword(e+0x18)
 local reference=IEex_ReadDword(origin+0x44)
 -- This field controls only the old fixed-value feedback. Restore even if
 -- native processing errors; keep its damage, bypass checks and return value.
 IEex_WriteDword(origin+0x44,0)
 local ok,result=xpcall(function()return native(origin,e,sprite)end,debug.traceback)
 IEex_WriteDword(origin+0x44,reference)
 if not ok then error(result) end
 local removed=before-IEex_ReadDword(e+0x18)
 if removed>0 then message(sprite,textFor(origin,reference,removed)) end
 return result
end
print('IWD2EE Patch #48: actual weapon damage-reduction feedback enabled.')
