-- Patch #14: substitute the casting pose, including action-cleared completion.
IEex_AbsoluteOnce("I2P_FeatCastSwingV3",function()
    if IEex_Vanilla then return end
    local site=0x7078F6
    local signature={0x8B,0x8E,0xF0,0x50,0,0,0x66,0x89,0x86,0xF4,0x50,0,0}
    for i,b in ipairs(signature) do
        if IEex_ReadByte(site+i-1,0)~=b then
            IEex_Error("Patch #14: unexpected native SetSequence instructions.")
            return
        end
    end
    IEex_DefineAssemblyLabel("I2P_FeatCastResumeFacing",0x707913)
    IEex_DisableCodeProtection()
    IEex_HookRestore(site,0,6,IEex_FlattenTable({[[
        9C
        66 83 F8 02
        0F 84 >check_skill
        66 83 F8 03
        0F 85 >ordinary_sequence
        @check_skill
        !push_all_registers_iwd2
    ]],IEex_GenLuaCall("I2P_FeatCastShouldSwing",{
        ["args"]={{"!push(esi)"}},
        ["returnType"]=IEex_LuaCallReturnType.Boolean,
    }),[[
        !test_eax_eax
        !pop_all_registers_iwd2
        !jz_dword >ordinary_sequence
        66 83 BE F4 50 00 00 0C
        0F 85 >start_swing
        9D
        !jmp_dword >I2P_FeatCastResumeFacing
        @start_swing
        66 B8 0C 00
        E9 >ordinary_sequence
        @call_error
        !pop_all_registers_iwd2
        @ordinary_sequence
        9D
    ]]}))
    IEex_EnableCodeProtection()
end)
