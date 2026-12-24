-- #2: defer only hidden Xvim/fiend opcode417 auras before projectile creation.
-- Return success without setting m_done: equipped effects remain pending and
-- native processing can apply them after HideCreature(FALSE). No Lua callback.
IEex_AbsoluteOnce('I2T_HiddenNativeAura417',function()
 if IEex_Vanilla then return end
 local slot=0x84BED8
 if IEex_ReadDword(slot)~=0x569470 then
  print('[Tactics] Hidden aura guard disabled: conflicting opcode417 ApplyEffect.')
  return
 end
 local signature={0x6A,0xFF,0x68,0x57,0xF9,0x81,0x00}
 for i,v in ipairs(signature) do
  if IEex_ReadByte(0x569470+i-1,0)~=v then
   print('[Tactics] Hidden aura guard disabled: unsupported opcode417 entry.')
   return
  end
 end
 local hook=IEex_WriteAssemblyAuto({
  '8B 44 24 04 80 B8 38 08 00 00 00 0F 84 48 00 00 00 81 B9 90 00 00 00 30 30 43 49 0F 85 10 00 00 00 81 B9 94 00 00 00 50 46 4E 44 0F 84 20 00 00 00 81 B9 90 00 00 00 49 32 54 58 0F 85 18 00 00 00 81 B9 94 00 00 00 41 55 50 00 0F 85 08 00 00 00 B8 01 00 00 00 C2 04 00',
  '!jmp_dword :569470',
 })
 IEex_DisableCodeProtection()
 IEex_WriteDword(slot,hook)
 IEex_EnableCodeProtection()
end)
