-- Tactics #3. Query only when an attack actually encounters concealment.
-- No per-tick scan, cached actor state, target changes or dispelling.
function I2T_TrueSeeingIgnoresConcealment(creatureData)
    if not creatureData or creatureData<=0 then return false end
    local state=bit.bor(IEex_ReadDword(creatureData+0x5BC),IEex_ReadDword(creatureData+0x920))
    if bit.band(state,0x40000)~=0 then return false end -- Attacker's own blindness.
    local actor=IEex_GetActorIDShare(creatureData)
    local guarding=IEex_ReadWord(creatureData+0x476,0)==27 -- ProtectPoint: native Guard.
    local seesInvisible=IEex_GetActorStat(actor,81)>0
    if not guarding and not seesInvisible then return false end
    local found=false
    IEex_IterateActorEffects(actor,function(e)
        if found or IEex_ReadDword(e+0x114)~=0 then return end
        local opcode=IEex_ReadDword(e+0x10)
        if seesInvisible and opcode==193
            and string.upper(IEex_ReadLString(e+0x94,8))=="SPWI203" then
            found=true
        elseif guarding and opcode==288 and IEex_ReadDword(e+0x20)==224
            and string.upper(IEex_ReadLString(e+0x30,8))=="USPHGU3" then
            -- This permanent pulse is granted by USPAL11M, not the lower tiers.
            -- Check the real feature, rather than duplicating kit/level thresholds.
            local timing=IEex_ReadDword(e+0x24)
            local expires=IEex_ReadDword(e+0x28)
            found=timing==1 or timing==2 or timing==9
                or (timing==4096 and expires>IEex_GetGameTick())
        end
    end)
    return found
end
