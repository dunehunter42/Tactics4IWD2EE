-- Observe the final native AB at CGameSprite::RollAttack, without the d20.
-- The eight overwritten bytes are restored by IEex_HookRestore.
(function()
    if I2PEB_GrappleABHookInstalled then return end
    local expected = {0x8B,0x44,0x24,0x30,0x66,0x3D,0x14,0x00}
    for i,byte in ipairs(expected) do
        if IEex_ReadByte(0x73BE3B + i - 1, 0) ~= byte then
            IEex_Error("Elder Brain Grapple: unexpected native attack-roll instructions.")
        end
    end
    IEex_DisableCodeProtection()
    IEex_HookRestore(0x73BE3B, 0, 8, IEex_FlattenTable({[[
        !mark_esp
        !push_all_registers_iwd2
        ]], IEex_GenLuaCall("I2PEB_RecordGrappleAttack", {
            ["args"] = {{"!push(esi)"}, {"!push(ebx)"}, {"!push(edi)"}},
        }), [[
        @call_error
        !pop_all_registers_iwd2
    ]]}))
    IEex_EnableCodeProtection()
    I2PEB_GrappleABHookInstalled = true
end)()
