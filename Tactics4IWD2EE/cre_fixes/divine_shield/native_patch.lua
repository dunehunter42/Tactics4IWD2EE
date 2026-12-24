-- Only effects sourced by I2TDVSHD skip Tortoise Shell's action-lock section.
-- Keep its spell state, overlay, pool assignment, damage absorption and removal.
IEex_AbsoluteOnce('I2T_DivineShieldMobile',function()
 if IEex_Vanilla then return end
 local address=0x56AB5D
 local bytes={0x8B,0x0D,0xDC,0xF6,0x8C,0x00}
 for i,b in ipairs(bytes) do
  assert(IEex_ReadByte(address+i-1,0)==b,'Divine Shield: unsupported Tortoise Shell action-lock entry')
 end
 local code=IEex_WriteAssemblyAuto({[[
  9C
  81 BD 90 00 00 00 49 32 54 44
  !jne_dword >ordinary
  81 BD 94 00 00 00 56 53 48 44
  !jne_dword >ordinary
  9D
  !jmp_dword :56AB92
  @ordinary
  9D
  8B 0D DC F6 8C 00
  !jmp_dword :56AB63
 ]]})
 IEex_DisableCodeProtection()
 IEex_WriteAssembly(address,{'!jmp_dword',{code,4,4},'90'})
 IEex_EnableCodeProtection()
end)
