-- Generated from all level headers: opcode 111 or the I2EPCWEP duration-fix callback.
-- No resource reads, effect scans, or LastMarkedObject changes during a trigger.
local weapons=dofile("override/I2T_WeaponSpellItems.lua")
function I2T_EquippedWeaponFromSpell(spell,actor)
 if type(spell)~="string" then return false end
 local items=weapons[spell:upper()]
 actor=actor or IEex_Lua_ActorID
 if not items or type(actor)~="number" or not IEex_IsSprite(actor,true) then return false end
 local res=IEex_GetEquippedWeaponRES(actor)
 return type(res)=="string" and items[res:upper()]==true
end

-- Called only while applying preparation, never during area scans.
-- Skip this weapon and its matching spontaneous-use cost; keep all other actions.
function I2T_WeaponPreparationActions(actor,actions)
 local skip,cost={},{}
 for i,a in ipairs(actions) do
  if a.op=="spell" and I2T_EquippedWeaponFromSpell(a.res,actor) then
   skip[i]=true
   if a.res:sub(1,4)=="SPWI" then
    local key="US_Sorcerer_Level_"..a.res:sub(5,5)
    cost[key]=(cost[key] or 0)+1
   end
  end
 end
 if next(skip)==nil then return actions end
 local result={}
 for i,a in ipairs(actions) do
  if not skip[i] then
   if a.op=="increment" and a.value<0 and (cost[a.name] or 0)>0 then
    local restored=math.min(-a.value,cost[a.name]);cost[a.name]=cost[a.name]-restored
    if a.value+restored~=0 then
     local copy={};for k,v in pairs(a) do copy[k]=v end
     copy.value=a.value+restored;result[#result+1]=copy
    end
   else result[#result+1]=a end
  end
 end
 return result
end
