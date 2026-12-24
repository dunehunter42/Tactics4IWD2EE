local M={}
function M.combat(all)
 for _,row in ipairs(all["I2T62MDA"] or {}) do
  if row.phase==1 then
   local found=false
   for _,a in ipairs(row.actions) do if a.op=="spell" and a.res=="USWI451" then found=true end end
   if not found then
    local at=#row.actions+1
    for i,a in ipairs(row.actions) do if a.op=="spell" and a.res=="SPWI909" then at=i+1;break end end
    table.insert(row.actions,at,{op="spell",res="USWI451"})
   end
  end
 end
 return all
end
function M.pre(all)
 for _,row in ipairs(all["I2T62MDA"] or {}) do
  if row.timer=="I2TPA_PreBuff" then
   local found=false
   for _,a in ipairs(row.actions) do if a.op=="contingency" and a.kind==3 then found=true end end
   if not found then table.insert(row.actions,{op="contingency",kind=3,condition=6,spells={"SPWI712","USWI752","SPWI909"}}) end
  end
 end
 return all
end
return M
