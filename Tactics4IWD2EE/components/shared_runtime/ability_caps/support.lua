-- Patch #45: opt-in ability limits. Profiles are supplied separately by a mod.
-- Keys are persistent CRE script names, not transient actor IDs or combat BCS.
function I2P_AbilityCapAllowed(actorID, statID)
    if statID ~= 36 and statID ~= 40 and statID ~= 41 then return false end
    local share = IEex_GetActorShare(actorID)
    if not share or share <= 0 then return false end
    local profiles = I2T_AbilityCapProfiles
    if not profiles then return false end
    local name = string.upper(IEex_ReadLString(share + 0x554, 32))
    local profile = profiles[name]
    return profile ~= nil and profile[statID] == true
end

local abilityOffsets = {[36]=0, [40]=6, [41]=8}
function I2P_ApplyAbilityCaps(actorID, share, refreshTemp)
    for statID, offset in pairs(abilityOffsets) do
        if IEex_ReadSignedWord(share + 0x974 + offset, 0) == 40
            and I2P_AbilityCapAllowed(actorID, statID) then
            -- Match IWD2EE's Barbarian write-back; avoid signed-word overflow.
            local full = math.min(32767, IEex_GetActorFullStat(actorID, statID))
            IEex_WriteWord(share + 0x974 + offset, full)
            if refreshTemp then IEex_WriteWord(share + 0x17CC + offset, full) end
        end
    end
end

function I2P_RefreshPartyAbilityCaps()
    for slot = 0, 5 do
        local actorID = IEex_GetActorIDCharacter(slot)
        local share = IEex_GetActorShare(actorID)
        if share and share > 0 then I2P_ApplyAbilityCaps(actorID, share, true) end
    end
end
