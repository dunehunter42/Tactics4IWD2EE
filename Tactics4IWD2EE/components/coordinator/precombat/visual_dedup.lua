-- Tactics #0: deduplicate only audited instant recipient visuals of group buffs.
-- No spell effects, projectile travel, source visuals, or persistent appearances change.
if I2TBV_Loaded then return end
I2TBV_Loaded=true
local window=15 -- one game second; suppressed copies never extend the window
local namespace='I2TBV_RecipientV1'
local visuals={
 ["EFFC1"]={[31]=true},
 ["EFFC2"]={[32]=true},
 ["EFFEE"]={[8]=true},
 ["EFFP1"]={[33]=true},
 ["EFFP2"]={[32]=true},
 ["EFFR1"]={[34]=true},
 ["EFFR2"]={[32]=true},
 ["EFFRWF1"]={[56]=true},
 ["EFFRWF2"]={[69]=true},
 ["SPPR101"]={[31]=true},
 ["SPPR108"]={[1]=true},
 ["SPPR203"]={[31]=true,[32]=true},
 ["SPPR312"]={[50]=true},
 ["SPPR313"]={[32]=true,[33]=true},
 ["SPPR406"]={[6]=true},
 ["SPPR414"]={[32]=true,[34]=true},
 ["SPPR511"]={[56]=true,[69]=true},
 ["SPWI419"]={[6]=true},
 ["SPWI421"]={[6]=true},
 ["SPWI623"]={[2]=true},
 ["SPWI709"]={[7]=true},
 ["SPWI910"]={[8]=true},
}
local reported=false
local function screen(e,p)
 if IEex_ReadDword(e+0xC)~=233 then return end
 local kinds=visuals[IEex_ReadLString(e+0x90,8):upper()]
 if not kinds then return end
 local animation=IEex_ReadDword(e+0x1C)
 if not kinds[animation] then return end
 if IEex_ReadByte(p+0x838,0)~=0 then return end -- preserve hidden-prebuff silence
 local now=IEex_GetGameTick()
 local key='visual:'..p..':'..IEex_GetActorIDShare(p)..':'..IEex_ReadDword(p+0x12)..':'..animation..':'..IEex_ReadDword(e+0x18)..':'..IEex_ReadLString(e+0x2C,8)
 local blocked=false
 IEex_Helper_SynchronizedBridgeOperation(namespace,function()
  local last=IEex_Helper_GetBridgeNL(namespace,key)
  if type(last)=='number' and now>=last and now-last<window then
   blocked=true
  else
   IEex_Helper_SetBridgeNL(namespace,key,now)
  end
 end)
 if blocked then return true end
end
IEex_AddScreenEffectsGlobal('I2TBV',function(e,p)
 local ok,result=xpcall(function() return screen(e,p) end,debug.traceback)
 if not ok then
  if not reported then print('Tactics #0 buff visual deduplication: '..tostring(result));reported=true end
  return -- visual-filter errors must never cancel actual spell effects
 end
 return result
end)
