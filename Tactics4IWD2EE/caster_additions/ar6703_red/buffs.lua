-- Private AR6703 preparation only. Never edit the shared 63THAYMC plans.
local function copy(v)
 if type(v)~="table" then return v end
 local r={};for k,x in pairs(v) do r[k]=copy(x) end;return r
end
local spells={"SPWI212","SPWI317","SPWI323","SPWI405","SPWI305","SPWI427","SPWI426","SPPR306","SPWI406"}
local function combat(all)
 local rows=copy(assert(all["I2T63THA"],"Missing base Red Wizard plans"))
 for _,row in ipairs(rows) do
  if row.phase==1 then
   local actions={}
   for _,a in ipairs(row.actions) do if a.op~="spell" then actions[#actions+1]=a end end
   for _,res in ipairs(spells) do actions[#actions+1]={op="spell",res=res} end
   row.actions=actions
   if row.index then row.index=row.index+1 end
  end
 end
 all["I2T67RWZ"]=rows
 return all
end
local function pre()
 I2TAG_Plans["I2T67RWZ"]={{conditions={{op="timer",name="I2TPA_PreBuff"},{op="gt",class=11,value=14}},
 timer="I2TPA_PreBuff",seconds=2400,actions={{op="spell",res="SPWI102"},{op="spell",res="SPWI114"},{op="spell",res="SPWI310"}},
 hint=11,defer_hidden=false,_order=0}}
end
return {combat=combat,pre=pre}
