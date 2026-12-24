-- Patch #43: reject inapplicable death branches before native opcode immunity.
-- No actor scans, polling, replacement saving throws, or manual immunity checks.
function I2PBDETH(effect,sprite)
    if IEex_CheckForEffectRepeat(effect,sprite) then return end
    IEex_WriteDword(effect+0x110,1)
    local actor=IEex_GetActorIDShare(sprite)
    if not IEex_IsSprite(actor,false) then return end
    local level=IEex_GetActorStat(actor,95)
    local maximum=IEex_ReadDword(effect+0x34)
    local minimum=IEex_ReadDword(effect+0x38)
    if level<minimum or (maximum>0 and level>maximum) then return end
    -- Only qualifying low-level creatures enter native death/immunity handling.
    IEex_ApplyEffectToActor(actor,{
        opcode=420,target=2,power=IEex_ReadDword(effect+0x14),
        parameter1=IEex_ReadDword(effect+0x18),parameter2=IEex_ReadDword(effect+0x1C),
        timing=1,resist_dispel=IEex_ReadDword(effect+0x58),
        parent_resource=IEex_ReadLString(effect+0x90,8),
        source_id=IEex_ReadDword(effect+0x10C),
        casterlvl=IEex_ReadDword(effect+0xC4),
        spell_penetration=IEex_ReadDword(effect+0xC8),
        savingthrow=IEex_ReadDword(effect+0x3C),savebonus=IEex_ReadDword(effect+0x40),
        internal_flags=bit.bor(IEex_ReadDword(effect+0xCC),IEex_ReadDword(effect+0xD4)),
    })
end
