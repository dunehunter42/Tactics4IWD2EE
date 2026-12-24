-- Native ApplyEffect pointers: opcode +0x0C, parameter2 +0x1C, parent +0x90.
-- Protect every native nausea application, including repeated effect processing.
-- Only nausea-generated AWAKE effects carry our parent tag; plot wakeups do not.
function I2PNauseaReject(effect, sprite)
    local opcode = IEex_ReadDword(effect + 0x0C)
    if opcode ~= 404 then
        if opcode ~= 138 or IEex_ReadByte(effect + 0x1C, 0) ~= 1
            or IEex_ReadLString(effect + 0x90, 8) ~= "I2PNWAKE" then
            return false
        end
    end
    local state = bit.bor(IEex_ReadDword(sprite + 0x5BC),
        IEex_ReadDword(sprite + 0x920))
    if IEex_ReadSignedWord(sprite + 0x5C0, 0) > 0
        and bit.band(state, 0xFC0) == 0 then
        return false
    end
    -- Mark this effect finished; do not heal, kill, or rewrite the creature state.
    IEex_WriteDword(effect + 0x110, 1)
    return true
end
