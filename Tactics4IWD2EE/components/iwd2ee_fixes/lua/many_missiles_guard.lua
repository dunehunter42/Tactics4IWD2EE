-- Many Missiles: damage may kill/remove the target before the next volley.
-- Native opcode 430 uses that target's area without checking for NULL.
local children = {"USES014E", "USES014F", "USES014G"}
function I2PMMFOL(effect, creature)
    IEex_WriteDword(effect + 0x110, 1)
    if not IEex_IsObjectSprite(creature, false) then return end
    if IEex_ReadDword(creature + 0x12) == 0 then return end
    if IEex_CheckForEffectRepeat(effect, creature) then return end
    local child = children[IEex_ReadDword(effect + 0x1C)]
    if not child then return end
    -- Keep the original native missile projectile and all casting metadata.
    IEex_ApplyEffectToSprite(creature, {
        opcode = 430, target = 2, timing = 1,
        parameter1 = 0, parameter2 = IEex_ReadDword(effect + 0x18),
        resource = child,
        power = IEex_ReadDword(effect + 0x14),
        source_id = IEex_ReadDword(effect + 0x10C),
        source_x = IEex_ReadDword(effect + 0x7C),
        source_y = IEex_ReadDword(effect + 0x80),
        target_x = IEex_ReadDword(effect + 0x84),
        target_y = IEex_ReadDword(effect + 0x88),
        restype = IEex_ReadDword(effect + 0x8C),
        parent_resource = IEex_ReadLString(effect + 0x90, 8),
        resource_flags = IEex_ReadDword(effect + 0x98),
        impact_projectile = IEex_ReadDword(effect + 0x9C),
        sourceslot = IEex_ReadDword(effect + 0xA0),
        casterlvl = IEex_ReadDword(effect + 0xC4),
        spell_penetration = IEex_ReadDword(effect + 0xC8),
        effect_identifier = IEex_ReadDword(effect + 0xD0),
        internal_flags = bit.bor(IEex_ReadDword(effect + 0xCC), IEex_ReadDword(effect + 0xD4)),
    })
end
