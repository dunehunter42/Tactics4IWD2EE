-- Extend only opcode-12's party-recipient eligibility check. All native
-- damage-mode, source, difficulty, friendly-fire and resistance logic remains.
IEex_AbsoluteOnce('I2T_SummonDifficulty',function()
 if IEex_Vanilla then return end
 local site=0x4A7CAF
 local expected={0x0F,0x84,0x08,0x01,0x00,0x00}
 for i,b in ipairs(expected) do
  if IEex_ReadByte(site+i-1,0)~=b then
   print('[I2T Summon Difficulty] Disabled: unsupported or conflicting opcode-12 party branch.')
   return
  end
 end
 local code=IEex_FlattenTable({[[
  !jne_dword :4A7CB5
  9C
  !push_all_registers_iwd2
 ]],IEex_GenLuaCall('I2T_SummonUsesPartyDifficulty',{
  args={{'!push(esi)'}},returnType=IEex_LuaCallReturnType.Boolean,
 }),[[
  !test_eax_eax
  !pop_all_registers_iwd2
  !jz_dword >ordinary_nonparty
  9D
  !jmp_dword :4A7CB5
  @call_error
  !pop_all_registers_iwd2
  @ordinary_nonparty
  9D
  !jmp_dword :4A7DBD
 ]]})
 -- Assemble before touching executable memory. Errors or Lua failures use the
 -- unmodified non-party path; don't corrupt native registers, flags or stack.
 local hook=IEex_WriteAssemblyAuto(code)
 IEex_DisableCodeProtection()
 IEex_WriteAssembly(site,{'!jmp_dword',{hook,4,4},'90'})
 IEex_EnableCodeProtection()
end)
