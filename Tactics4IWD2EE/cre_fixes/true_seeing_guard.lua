-- Prototype for the currently installed IWD2EE True Seeing implementation.
-- USSTTS01 invokes MEAOESP2 with maxradius=512 and no LOS flag.
-- Returns true, partyActorID when a hostile party member can strip this actor.
-- Read-only: does not evaluate See/Detect or change LastMarkedObject.
local function hasTrueSeeingPulse(id)
    local found = false
    local now = IEex_GetGameTick()
    IEex_IterateActorEffects(id, function(e)
        if found or IEex_ReadDword(e + 0x114) ~= 0 then return end
        if IEex_ReadDword(e + 0x10) ~= 288
            or IEex_ReadDword(e + 0x20) ~= 224
            or IEex_ReadLString(e + 0x30, 8) ~= "USSTTS01" then return end
        local timing = IEex_ReadDword(e + 0x24)
        local expires = IEex_ReadDword(e + 0x28)
        if (timing == 4096 and expires > now)
            or (timing == 0 and expires > 0)
            or timing == 1 or timing == 2 or timing == 9 then
            found = true
        end
    end)
    return found
end

function I2T_HostilePartyTrueSeeing(actorID)
    local selfID = actorID or IEex_Lua_ActorID
    if not selfID or not IEex_IsSprite(selfID, false) then return false end
    local self = IEex_GetActorShare(selfID)
    local area = IEex_ReadDword(self + 0x12)
    if area == 0 then return false end
    local x = IEex_ReadDword(self + 0x6)
    local y = IEex_ReadDword(self + 0xA)
    for slot = 0, 5 do
        local id = IEex_GetActorIDCharacter(slot)
        if id ~= selfID and IEex_IsSprite(id, false)
            and IEex_CompareActorAllegiances(id, selfID) == -1 then
            local party = IEex_GetActorShare(id)
            if IEex_ReadDword(party + 0x12) == area
                and IEex_GetDistanceIsometric(x, y,
                    IEex_ReadDword(party + 0x6),
                    IEex_ReadDword(party + 0xA)) < 512
                and hasTrueSeeingPulse(id) then
                return true, id
            end
        end
    end
    return false
end

-- True Seeing's active pulse; equipment-based see-invisible is not this spell.
function I2T_HasTrueSeeing(actorID)
    local id=actorID or IEex_Lua_ActorID
    return id and IEex_IsSprite(id,false) and hasTrueSeeingPulse(id) or false
end
