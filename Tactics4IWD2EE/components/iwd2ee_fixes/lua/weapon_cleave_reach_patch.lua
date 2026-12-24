-- Modify only opcode 442's native search radius; keep its target filters and action.
IEex_AbsoluteOnce("I2P_WeaponCleaveReach",function()
    if IEex_Vanilla then return end
    local site=0x4B9B44
    local bytes={0x83,0xC5,0x32,0x3A,0xD9}
    for i,b in ipairs(bytes) do
        if IEex_ReadByte(site+i-1,0)~=b then
            IEex_Error("Patch #5 weapon Cleaving reach: unexpected opcode 442 search instructions.")
            return
        end
    end
    IEex_DisableCodeProtection()
    IEex_HookRestore(site,0,#bytes,IEex_FlattenTable({[[
        !mark_esp
        !push_all_registers_iwd2
    ]],IEex_GenLuaCall("I2P_WeaponCleaveRadius",{
        ["args"]={{"!marked_esp !push([esp+0x14])"},{"!push(esi)"},{"!push(ebp)"}},
        ["returnType"]=IEex_LuaCallReturnType.Number,
    }),[[
        89 44 24 08
        @call_error
        !pop_all_registers_iwd2
    ]]}))
    IEex_EnableCodeProtection()
end)
