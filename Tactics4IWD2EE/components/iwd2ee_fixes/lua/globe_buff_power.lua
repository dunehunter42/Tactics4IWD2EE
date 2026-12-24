-- Patch #1: preserve recipient targeting and bypass both native level checks.
-- Projectile +0x186 is checked before effect +0x14; Power0 alone is insufficient.
-- No actor polling; this runs only while a projectile receives an effect.
local covered={SPWI212=true,SPWI114=true,SPWI201=true,USWI152=true,
 USWI151=true,SPWI323=true,SPPR115=true,USPR156=true,USPR151=true,
 SPPR323=true,SPPR520=true}
IEex_MutatorGlobalFunctions.I2PGLBP0={
 typeMutator=function()end,
 projectileMutator=function()end,
 effectMutator=function(source,actor,projectile,effect)
  local res=IEex_ReadLString(effect+0x90,8):upper()
  res=(ex_true_spell and ex_true_spell[res]) or res
  if covered[res] and IEex_ReadDword(effect+0x10)==2 then
   -- Added effects arrive after native spell setup assigned the projectile level.
   -- Do not change SPL level, caster level, target or spell-slot bookkeeping.
   if IEex_ReadDword(projectile+0x186)~=0 then
    IEex_WriteDword(projectile+0x186,0)
   end
   if IEex_ReadDword(effect+0x14)~=0 then
    IEex_WriteDword(effect+0x14,0)
   end
  end
 end,
}
