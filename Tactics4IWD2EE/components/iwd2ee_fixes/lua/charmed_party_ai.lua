-- Only bypass CGameSprite's native charmed-PC stop branch.
-- The normal path retains the other incapacitation and AI-inhibition checks.
-- No actor enumeration, injected attack actions, or saved-game changes.
IEex_AbsoluteOnce("I2EEP_CharmedPartyAI", function()
    if IEex_Vanilla then return end
    local address = 0x72D717
    local original = {
        0xF6,0xC4,0x20,                         -- test ah, STATE_CHARMED >> 8
        0x0F,0x84,0xF6,0x00,0x00,0x00,         -- je 0x72D816
        0x8A,0x86,0x3A,0x3E,0x00,0x00,         -- original allegiance
        0x3A,0x05,0x3B,0x7C,0x84,0x00,         -- GOODCUTOFF
        0x0F,0x87,0xE4,0x00,0x00,0x00,
        0x8A,0x4E,0x24,                         -- current allegiance
        0x3A,0x0D,0x41,0x7C,0x84,0x00,         -- CHARMED_PC
        0x0F,0x85,0xD5,0x00,0x00,0x00,
    }
    local patched = {}
    for i, byte in ipairs(original) do patched[i] = byte end
    -- Six-byte conditional jump becomes a five-byte unconditional jump + NOP.
    -- 0x72D71A + 5 + 0xF7 = 0x72D816.
    local jump = {0xE9,0xF7,0x00,0x00,0x00,0x90}
    for i, byte in ipairs(jump) do patched[i + 3] = byte end
    local function matches(bytes)
        for i, byte in ipairs(bytes) do
            if IEex_ReadByte(address + i - 1, 0) ~= byte then return false end
        end
        return true
    end
    if matches(patched) then return end
    if not matches(original) then
        print("IWD2EE Patch #22: charmed-party AI fix disabled; unexpected native instructions.")
        return
    end
    IEex_DisableCodeProtection()
    IEex_WriteAssembly(0x72D71A, {"E9 F7 00 00 00 90"})
    IEex_EnableCodeProtection()
    print("IWD2EE Patch #22: charmed-party AI script fix applied.")
end)
