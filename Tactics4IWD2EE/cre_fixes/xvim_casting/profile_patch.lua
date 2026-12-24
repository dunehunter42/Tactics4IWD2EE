-- Only selected native spell/save entry points; no tick or actor scan.
IEex_AbsoluteOnce('I2TXCastingProfile',function()
 if IEex_Vanilla then return end
 local sites={
  {0x75E940,{0x51,0x53,0x55,0x8B,0x6C,0x24,0x18}},
  {0x54A5CF,{0x8B,0x4C,0x24,0x44,0x83,0xC8,0xFF}},
  {0x461292,{0x66,0x3D,0x01,0x00,0x89,0x44,0x24,0x1C}},
  {0x461C90,{0x66,0x3D,0x01,0x00,0x89,0x44,0x24,0x20}},
  {0x4A3E70,{0x51,0x52,0x53,0x8B,0xCD}},
  {0x4A3E78,{0x85,0xC0,0x0F,0x84,0xD0,0xFE,0xFF,0xFF}},
 }
 for _,site in ipairs(sites) do
  for i,v in ipairs(site[2]) do
   assert(IEex_ReadByte(site[1]+i-1,0)==v,'Xvim casting: unsupported or conflicting native hook at '..string.format('%X',site[1]))
  end
 end
 local function invoke(name,args)
  return IEex_FlattenTable({[[!mark_esp !push_all_registers_iwd2]],
   IEex_GenLuaCall(name,{args=args}),[[ @call_error !pop_all_registers_iwd2 ]]})
 end
 local function spriteGate(reg,body)
  -- Other actors return to the original instructions without entering Lua.
  return IEex_FlattenTable({[[9C 50 !mov(eax,]]..reg..[[)
   85 C0 !jz_dword >skip
   80 78 04 31 !jne_dword >skip
   8B 80 54 05 00 00 0D 20 20 20 20
   3D 69 79 61 63 !je_dword >candidate
   3D 69 79 74 78 !jne_dword >skip
   @candidate 58 9D
  ]],body,[[!jmp_dword >gate_end @skip 58 9D @gate_end]]})
 end
 local function saveGate(body)
  return IEex_FlattenTable({[[F7 45 3C 1C 00 00 00 !jz_dword >skip_save]],body,[[ @skip_save ]]})
 end
 IEex_DisableCodeProtection()
 -- GetCasterLevel(CSpell*, class, domain), before callers select a SPL header.
 IEex_HookRestore(0x75E940,0,7,spriteGate('ecx',IEex_FlattenTable({[[!push_registers_iwd2]],
  IEex_GenLuaCall('I2TX_NativeCasterLevel',{args={{'!push(ecx)'}},returnType=IEex_LuaCallReturnType.Number}),[[
  !test_eax_eax !jz_dword >normal
  !pop_registers_iwd2 !ret_word 0C 00
  @call_error @normal !pop_registers_iwd2
 ]]})))
 -- CSpell::GetAbilityEffect: explicit levels, per-level duration and children.
 IEex_HookRestore(0x54A5CF,0,7,spriteGate('esi',invoke('I2TX_SetLevelArgument',{
  {'!push(esi)'},{'!lea_using_marked_esp(eax,[esp+44]) !push(eax)'},
 })))
 -- Numeric and RES ForceSpell / ForceSpellPoint bypass GetCasterLevel.
 for _,site in ipairs({{0x461292,0x1C},{0x461C90,0x20}}) do
  IEex_HookRestore(site[1],0,8,spriteGate('edi',IEex_FlattenTable({[[!push_registers_iwd2 !push_eax]],
   IEex_GenLuaCall('I2TX_NativeCasterLevel',{args={{'!push(edi)'}},returnType=IEex_LuaCallReturnType.Number}),[[
   !test_eax_eax !jz_dword >unchanged
   !add_esp_byte 04 !jmp_dword >resolved
   @call_error @unchanged !pop_eax
   @resolved !pop_registers_iwd2
  ]]})))
 end
 -- Native CheckSave virtual call: savebonus is modified only across this call.
 IEex_HookRestore(0x4A3E70,0,5,saveGate(invoke('I2TX_BeforeSave',{{'!push(ebp)'}})))
 -- Re-emit the relative branch explicitly instead of relocating its raw bytes.
 local finish=IEex_WriteAssemblyAuto(IEex_FlattenTable({saveGate(invoke('I2TX_AfterSave',{{'!push(ebp)'}})),[[
  !test_eax_eax !jz_dword :4A3D50 !jmp_dword :4A3E80
 ]]}))
 IEex_WriteAssembly(0x4A3E78,{'!jmp_dword',{finish,4,4},'90 90 90'})
 IEex_EnableCodeProtection()
end)


