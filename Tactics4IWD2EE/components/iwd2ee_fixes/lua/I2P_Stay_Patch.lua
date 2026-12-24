-- Runs during startup while IEex assembly labels and its allocator are available.
IEex_AbsoluteOnce("I2PStayCastSongPrototype", function()
    if IEex_Vanilla then return end
    local address = 0x7338E0
    local expected = {0x64,0xA1,0x00,0x00,0x00,0x00} -- mov eax,fs:[0]
    for i, byte in ipairs(expected) do
        if IEex_ReadByte(address+i-1,0) ~= byte then
            print("I2PSTAY protection skipped: unexpected SetCurrAction entry.")
            return
        end
    end
    IEex_DisableCodeProtection()
    IEex_HookRestore(address, 0, 6, IEex_FlattenTable({[[
        !mark_esp
        !push_all_registers_iwd2
    ]], IEex_GenLuaCall("I2PStayRejectAttack", {
        ["args"] = {
            {"!push(ecx)"},
            {"!marked_esp !push([esp+0x4])"},
        },
        ["returnType"] = IEex_LuaCallReturnType.Boolean,
    }), [[
        !test_eax_eax
        !pop_all_registers_iwd2
        !jz_dword >allow_action
        !ret(0x4)
        @call_error
        !pop_all_registers_iwd2
        @allow_action
    ]]}))
    -- The native attack path calls this only when a target needs approach.
    local chase = 0x73EDD0
    local valid = true
    for i, byte in ipairs(expected) do
        if IEex_ReadByte(chase+i-1,0) ~= byte then valid = false break end
    end
    if valid then
        IEex_HookRestore(chase, 0, 6, IEex_FlattenTable({[[
            !push_all_registers_iwd2
        ]], IEex_GenLuaCall("I2PStayBlockChase", {
            ["args"] = {{"!push(ecx)"}},
            ["returnType"] = IEex_LuaCallReturnType.Boolean,
        }), [[
            !test_eax_eax
            !pop_all_registers_iwd2
            !jz_dword >allow_chase
            !mov_eax #FFFFFFFE
            !ret(0x4)
            @call_error
            !pop_all_registers_iwd2
            @allow_chase
        ]]}))
        print("I2PSTAY: native melee-approach guard installed (prototype v2).")
    else
        print("I2PSTAY melee-approach guard skipped: unexpected native entry.")
    end
    IEex_EnableCodeProtection()
    print("I2PSTAY: spell/song attack-command protection installed (prototype).")
end)
