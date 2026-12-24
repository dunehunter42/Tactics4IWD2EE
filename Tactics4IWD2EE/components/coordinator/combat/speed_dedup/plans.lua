local rules={["I2T12CAB"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,13,SORCERER)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"}},["I2T53MAJ"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,16,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"},["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,14,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"}},["I2T60GUA"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,19,SORCERER)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI305"}},["I2T60P01"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,20,SORCERER)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"}},["I2T62MDA"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,28,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"},["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,16,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"}},["I2T62SAA"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,28,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"},["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,16,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"}},["I2T63VES"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,28,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"},["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,19,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI405"}},["I2TPSERA"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,10,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI305"}},["I2TSGUAR"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,19,SORCERER)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI305"}},["I2TUSHDR"]={["SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,10,MAGE)!GLOBALTIMERNOTEXPIRED(\"US_PREPARE\",\"LOCALS\")"]={"SPWI305"}}}
local levels={["SPWI305"]=3,["SPWI405"]=4}
local function norm(s)
 s=s:gsub('[^\n]*IEex_LuaTrigger%("return not I2TCB_Owns[^\n]*\n','')
 return s:gsub('%s+',''):upper()
end
return function(all)
 for script,plans in pairs(all) do
  local rs=rules[script]
  if rs then for _,p in ipairs(plans) do
   local remove=rs[norm(p.condition or '')]
   if remove then
    local wanted={};for _,res in ipairs(remove) do wanted[res]=true end
    local actions,counts={},{}
    for _,a in ipairs(p.actions) do
     if a.op=='spell' and wanted[a.res] then local lv=levels[a.res];counts[lv]=(counts[lv] or 0)+1
     else actions[#actions+1]=a end
    end
    local result={}
    for _,a in ipairs(actions) do
     local lv=a.op=='increment' and a.name:match('^US_Sorcerer_Level_(%d+)$')
     lv=lv and tonumber(lv)
     if lv and a.value==-1 and (counts[lv] or 0)>0 then counts[lv]=counts[lv]-1
     else result[#result+1]=a end
    end
    p.actions=result
   end
  end end
 end
 return all
end
