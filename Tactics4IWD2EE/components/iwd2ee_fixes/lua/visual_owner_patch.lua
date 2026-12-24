IEex_AbsoluteOnce("I2P_VisualOwnerHooks",function()
    if IEex_Vanilla then return end
    local sites={
        {address=0x76252B,bytes={0x83,0xC4,0x0C,0x81,0xC6,0x00,0x10,0x00,0x00},bind=true},
        {address=0x76254D,bytes={0x83,0xC4,0x0C,0x89,0x44,0x24,0x28},bind=true},
        {address=0x482078,bytes={0x83,0xC4,0x0C,0x81,0xC6,0x00,0x10,0x00,0x00},bind=true},
        {address=0x48209A,bytes={0x83,0xC4,0x0C,0x89,0x44,0x24,0x28},bind=true},
        {address=0x56025C,bytes={0x83,0xC4,0x10,0x89,0x44,0x24,0x24},bind=true,visualRegister="ebx",ownerRegister="esi"},
        {address=0x586E2C,bytes={0x83,0xC4,0x10,0x89,0x5C,0x24,0x20},bind=true,visualRegister="ebp",ownerRegister="esi"},
    }
    for _,site in ipairs(sites) do
        for i,b in ipairs(site.bytes) do
            if IEex_ReadByte(site.address+i-1,0)~=b then error("Visual ownership: unexpected factory instructions") end
        end
    end
    IEex_DisableCodeProtection()
    for _,site in ipairs(sites) do
        IEex_HookAfterRestore(site.address,0,#site.bytes,IEex_FlattenTable({[[
            !push(eax)
            !push_registers_iwd2
        ]],IEex_GenLuaCall("I2P_NotifyVisualOwner",{
            ["args"]={{"!push("..(site.visualRegister or "eax")..")"},{"!push("..(site.ownerRegister or "edi")..")"}},
        }),[[
            @call_error
            !pop_registers_iwd2
            !pop(eax)
        ]]}))
    end
    IEex_EnableCodeProtection()
end)
