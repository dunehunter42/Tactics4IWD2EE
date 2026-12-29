function I2TWD_RecordRetreatHealth()
    local actorID = IEex_Lua_ActorID
    if not actorID or not IEex_IsSprite(actorID, false) then return end

    local actor = IEex_GetActorShare(actorID)
    local hp = IEex_ReadSignedWord(actor + 0x5C0, 0)
    local maxHP = IEex_GetActorStat(actorID, 1)
    if hp <= 0 or maxHP <= 0 then return end

    local percent = math.max(1, math.floor(100 * hp / maxHP))
    IEex_SetGlobal("5005_DRAGON_HP", percent)
end

-- The arrival script calls this while the cave copy is still hidden.
function I2TWD_ApplyRetreatHealth()
    local actorID = IEex_Lua_ActorID
    local actor = IEex_GetActorShare(actorID)
    local maximum = IEex_GetActorStat(actorID, 1)
    local health = math.max(1, math.floor(maximum * 60 / 100))
    IEex_WriteWord(actor + 0x5C0, health)
end
