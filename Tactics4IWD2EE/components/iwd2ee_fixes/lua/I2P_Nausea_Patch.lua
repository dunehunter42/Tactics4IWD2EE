IEex_AbsoluteOnce("I2PNauseaDeathGuard", function()
    if IEex_Vanilla then return end
    local expected = {
        {0x568A00, {0x83,0xEC,0x10,0x53,0x8B,0xD9}},
        {0x4BBC00, {0x56,0x8B,0xF1,0x8B,0x4C,0x24,0x08}},
        {0x568B93, {0xE8,0x68,0x3C,0xF2,0xFF}}, -- DecodeEffect -> 0x48C800
    }
    -- Validate all sites first: an incompatible build must not get a partial fix.
    for _, site in ipairs(expected) do
        for i, byte in ipairs(site[2]) do
            if IEex_ReadByte(site[1] + i - 1, 0) ~= byte then
                print("IWD2EE Patch #26 skipped: unexpected nausea/wake native bytes.")
                return
            end
        end
    end
    local function guard(address, size)
        IEex_HookRestore(address, 0, size, IEex_FlattenTable({[[
            !mark_esp
            !push_all_registers_iwd2
        ]], IEex_GenLuaCall("I2PNauseaReject", {
            ["args"] = {
                {"!push(ecx)"},
                {"!marked_esp !push([esp+0x4])"},
            },
            ["returnType"] = IEex_LuaCallReturnType.Boolean,
        }), [[
            !test_eax_eax
            !pop_all_registers_iwd2
            !jz_dword >allow_effect
            !mov(eax,1)
            !ret(0x4)
            @call_error
            !pop_all_registers_iwd2
            @allow_effect
        ]]}))
    end
    IEex_DisableCodeProtection()
    -- Nausea creates a delayed AWAKE effect through this particular DecodeEffect
    -- call. Tag that private effect, leaving all other wakeups unmodified.
    IEex_HookAfterCall(0x568B93, {[[
        !test_eax_eax
        !jz_dword >no_wake_effect
        !mov([eax+0x90],0x4E503249)
        !mov([eax+0x94],0x454B4157)
        @no_wake_effect
    ]]})
    guard(0x568A00, 6)
    guard(0x4BBC00, 7)
    IEex_EnableCodeProtection()
    print("IWD2EE Patch #26: nausea and its delayed wake cannot interrupt death.")
end)
