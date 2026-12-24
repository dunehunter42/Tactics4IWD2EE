-- Read SPL casting time as signed, matching IWD2EE's negative instant casts.
-- No scripts, abilities, animations, or on-disk executable bytes are changed.
IEex_AbsoluteOnce("I2EEP_ForceSpellSignedTime", function()
    if IEex_Vanilla then return end
    local patches = {
        {address=0x461646,
         original={0x33,0xC0,0x66,0x8B,0x43,0x12,0x8D,0x04,0x80},
         patched={0x0F,0xBF,0x43,0x12,0x90,0x90,0x8D,0x04,0x80},
         assembly="0F BF 43 12 90 90"}, -- ForceSpell: EBX = spell header.
        {address=0x461F26,
         original={0x33,0xC0,0x66,0x8B,0x46,0x12,0x8D,0x04,0x80},
         patched={0x0F,0xBF,0x46,0x12,0x90,0x90,0x8D,0x04,0x80},
         assembly="0F BF 46 12 90 90"}, -- ForceSpellPoint: ESI = spell header.
    }
    local function matches(address, bytes)
        for i, byte in ipairs(bytes) do
            if IEex_ReadByte(address+i-1, 0) ~= byte then return false end
        end
        return true
    end
    -- Check both sites before writing either one.
    local pending = {}
    for _, patch in ipairs(patches) do
        if not matches(patch.address, patch.patched) then
            if not matches(patch.address, patch.original) then
                print("IWD2EE Patch #34 skipped: unexpected ForceSpell casting-time instructions.")
                return
            end
            pending[#pending+1] = patch
        end
    end
    if #pending == 0 then return end
    IEex_DisableCodeProtection()
    for _, patch in ipairs(pending) do
        IEex_WriteAssembly(patch.address, {patch.assembly})
    end
    IEex_EnableCodeProtection()
    print("IWD2EE Patch #34: signed ForceSpell/ForceSpellPoint casting times applied.")
end)
