-- BCS shorthand: check the current actor's LastMarkedObject, without changing it.
-- Keep the filters visible in BCS; delegate immunity semantics to IEex_CheckTarget.
function I2T_CanAffectLastMarkedTarget(check)
    local source=IEex_Lua_ActorID
    if type(check)~='table' or not source or not IEex_IsSprite(source,false) then return false end
    local target=IEex_GetBCSObjectID(source,'LastMarkedObject')
    if not target or not IEex_IsSprite(target,false) then return false end
    return IEex_CheckTarget(source,target,check) and true or false
end
