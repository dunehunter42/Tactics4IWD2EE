local M={}
function M.combat(all)
 for _,row in ipairs(all["I2T51H01"] or {}) do
  if row.phase==1 then
   for i=#row.actions,1,-1 do
    local a=row.actions[i]
    if a.op=="spell" and a.res=="SPWI597" then table.remove(row.actions,i) end
   end
   table.insert(row.actions,1,{op="spell",res="SPWI597"})
  end
 end
 return all
end
return M
