IEex_AbsoluteOnce("I2EEP_CtrlDropHooks", function()
    -- CUIControlButtonInventorySlot::OnLButtonDown / OnLButtonUp vtable entries.
    if IEex_ReadDword(0x855278) ~= 0x62D7B0 or IEex_ReadDword(0x85527C) ~= 0x62D890 then
        print("I2EEP Ctrl-click drop: unexpected inventory handlers; hooks disabled")
        return
    end
    local down = IEex_WriteAssemblyAuto(IEex_FlattenTable({
        {"!push_all_registers_iwd2"},
        IEex_GenLuaCall("I2EEP_CtrlDropBegin", {args = {{"!push(ecx)"}}}),
        {[[
            @call_error
            !pop_all_registers_iwd2
            !jmp_dword :62D7B0
        ]]},
    }))
    local up = IEex_WriteAssemblyAuto(IEex_FlattenTable({
        {[[
            !push(esi)
            !mov(esi,ecx)
            !push([esp+0xC])
            !push([esp+0xC])
            !call :62D890
            !push_all_registers_iwd2
        ]]},
        IEex_GenLuaCall("I2EEP_CtrlDropFinish", {args = {{"!push(esi)"}}}),
        {[[
            @call_error
            !pop_all_registers_iwd2
            !pop(esi)
            !ret(8)
        ]]},
    }))
    IEex_DisableCodeProtection()
    IEex_WriteDword(0x855278, down)
    IEex_WriteDword(0x85527C, up)
    IEex_EnableCodeProtection()
end)
