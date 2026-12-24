-- Ordinary melee/ranged weapon attacks share this native concealment function.
IEex_AbsoluteOnce("I2T_TrueSeeingConcealment",function()
    if IEex_Vanilla then return end
    local site=0x73C519
    local expected={0x0F,0xBF,0x86,0x5C,0x09,0x00,0x00}
    for i,b in ipairs(expected) do
        if IEex_ReadByte(site+i-1,0)~=b then
            IEex_Error("True Seeing concealment: unexpected native attack instructions.")
            return
        end
    end
    -- ESI is attacker, EDI target. The native stack/unwind frame stays intact.
    -- Resume the native success epilogue with EAX=1; don't roll or log Blind Fight.
    local code=IEex_FlattenTable({[[
        9C
        !push_all_registers_iwd2
    ]],IEex_GenLuaCall("I2T_TrueSeeingIgnoresConcealment",{
        args={{"!push(esi)"}},returnType=IEex_LuaCallReturnType.Boolean,
    }),[[
        !test_eax_eax
        !pop_all_registers_iwd2
        !jz_dword >ordinary_concealment
        9D
        B8 01 00 00 00
    ]]})
    code[#code+1]="!jmp_dword"
    code[#code+1]={0x73C688,4,4}
    code[#code+1]=[[
        @call_error
        !pop_all_registers_iwd2
        @ordinary_concealment
        9D
        0F BF 86 5C 09 00 00
    ]]
    code[#code+1]="!jmp_dword"
    code[#code+1]={0x73C520,4,4}
    IEex_DisableCodeProtection()
    local ok,err=pcall(function()
        local hook=IEex_WriteAssemblyAuto(code)
        IEex_WriteAssembly(site,{"!jmp_dword",{hook,4,4},"90 90"})
    end)
    IEex_EnableCodeProtection()
    if not ok then IEex_Error("True Seeing concealment assembly failed: "..tostring(err)) end
end)
