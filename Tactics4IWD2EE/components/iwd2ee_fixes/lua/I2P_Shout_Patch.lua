IEex_AbsoluteOnce("I2PNativeConeDirection",function()
    if IEex_Vanilla then return end
    local address=0x579FCD
    local expected={0x8B,0x96,0xDA,0x02,0x00,0x00} -- mov edx,[esi+0x2DA]
    for i,byte in ipairs(expected) do
        if IEex_ReadByte(address+i-1,0)~=byte then
            print("IWD2EE Patch #25 skipped: unexpected cone initializer bytes.")
            return
        end
    end
    IEex_DisableCodeProtection()
    IEex_HookRestore(address,0,6,IEex_FlattenTable({[[
        !push_all_registers_iwd2
        !mov_eax_esp
    ]],IEex_GenLuaCall("I2PConeVector",{
        ["args"]={
            {"!push_esi"},
            {"!push_ebp"},
            {"!push_eax"},
        },
    }),[[
        @call_error
        !pop_all_registers_iwd2
    ]]}))
    IEex_EnableCodeProtection()
    print("IWD2EE Patch #25: native cone direction/origin hook installed.")
end)
