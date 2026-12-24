-- Observe native opcode 442 after its target search; do not alter the search/actions.
IEex_AbsoluteOnce("I2P_RageCleaveLogging",function()
    if IEex_Vanilla then return end
    local sites={
        {address=0x4B9BCA,bytes={0x8A,0x86,0x36,0x56,0,0},target="!push(edi)"},
        {address=0x4B9E0A,bytes={0x8B,0x54,0x24,0x14,0xBB,0x01,0,0,0},target="!push(-1)"},
    }
    for _,site in ipairs(sites) do
        for i,b in ipairs(site.bytes) do
            if IEex_ReadByte(site.address+i-1,0)~=b then
                IEex_Error("Patch #5 Cleaving log: unexpected opcode 442 instructions.")
                return
            end
        end
    end
    IEex_DisableCodeProtection()
    for _,site in ipairs(sites) do
        IEex_HookRestore(site.address,0,#site.bytes,IEex_FlattenTable({[[
            !mark_esp
            !push_all_registers_iwd2
        ]],IEex_GenLuaCall("I2P_RageCleaveNative",{
            ["args"]={{"!marked_esp !push([esp+0x14])"},{"!push(esi)"},{site.target}},
        }),[[
            @call_error
            !pop_all_registers_iwd2
        ]]}))
    end
    IEex_EnableCodeProtection()
end)
