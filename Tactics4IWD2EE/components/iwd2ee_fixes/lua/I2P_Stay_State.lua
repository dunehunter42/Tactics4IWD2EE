-- Shared opt-in gate: no other party members, controlled PCs, or cutscenes.
function I2PStaySelected(sprite)
    if sprite <= 0 then return false end
    if IEex_InCutsceneMode() or IEex_IsDialogWindowOpen() then return false end
    local actor = IEex_GetActorIDShare(sprite)
    if not IEex_IsPartyMember(actor) or IEex_ReadByte(sprite + 0x24, 0) > 30 then return false end
    for offset = 0x3F6, 0x40E, 4 do
        local script = IEex_ReadDword(sprite + offset)
        if script > 0 and string.upper(IEex_ReadLString(script, 8)) == "I2PSTAY" then return true end
    end
    return false
end

function I2PStayRejectAttack(sprite, incoming)
    if incoming <= 0 or not IEex_IsActionIDAttack(IEex_ReadWord(incoming, 0)) then return false end
    if not I2PStaySelected(sprite) then return false end
    if IEex_ReadByte(sprite + 0x4C53, 0) == 1 then return true end
    return IEex_IsActionIDSpellCast(IEex_ReadWord(sprite + 0x476, 0))
end

-- Called only when the native attack code has decided it must approach.
-- The engine, rather than a copied distance formula, decides whether a hit is in reach.
I2PStayChaseLog = I2PStayChaseLog or {}
function I2PStayBlockChase(sprite)
    if sprite <= 0 or not IEex_IsActionIDAttack(IEex_ReadWord(sprite + 0x476, 0)) then return false end
    if not I2PStaySelected(sprite) then return false end
    local actor = IEex_GetActorIDShare(sprite)
    local wrapper = IEex_DemandRes(IEex_GetEquippedWeaponRES(actor), "ITM")
    if not wrapper:isValid() then wrapper:free() return false end
    local item = wrapper:getData()
    local header = IEex_GetEquippedWeaponHeader(actor)
    local melee = false
    if header >= 0 and header < IEex_ReadWord(item + 0x68, 0) then
        local ability = item + IEex_ReadDword(item + 0x64) + header * 0x38
        melee = IEex_ReadByte(ability, 0) == 1
    end
    wrapper:free()
    if not melee then return false end
    local tick = IEex_GetGameTick()
    local last = I2PStayChaseLog[actor]
    if not last or tick < last or tick-last >= 15 then
        I2PStayChaseLog[actor] = tick
        print("[I2PSTAY] blocked melee approach: actor="..actor)
    end
    return true
end

-- Ghostform has a separate movement path; the native approach hook cannot stop it.
I2PStayGhostOriginal = I2PStayGhostOriginal or MEGHOSTW
function MEGHOSTW(effectData, creatureData, isSpecialCall)
    if isSpecialCall and I2PStayBlockChase(creatureData) then
        local actor = IEex_GetActorIDShare(creatureData)
        local key = tostring(actor)
        ex_ghostwalk_dest[key] = nil
        local old = ex_current_ghostwalk_target_offset[key]
        if old then
            local reserved = ex_ghostwalk_offsets_taken[tostring(old[1])]
            if reserved then reserved[old[2].."."..old[3]] = nil end
            ex_current_ghostwalk_target_offset[key] = nil
        end
        return
    end
    return I2PStayGhostOriginal(effectData, creatureData, isSpecialCall)
end
