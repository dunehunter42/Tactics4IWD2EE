-- BCS action helper: current actor's LOCALS timer, inclusive bounds in ticks.
-- Example: IEex_Lua("I2T_SetRandomTimer('US_CounterOpen',0,30)")
-- Does not seed the RNG, register a listener or modify any other timer.
function I2T_SetRandomTimer(name,minTicks,maxTicks)
    local actor=IEex_Lua_ActorID
    if not actor or not IEex_IsSprite(actor,false) then return false end
    if type(name)~='string' or #name==0 or #name>32 then return false end
    if type(minTicks)~='number' or type(maxTicks)~='number'
        or minTicks~=minTicks or maxTicks~=maxTicks
        or minTicks<0 or maxTicks<minTicks or maxTicks>2147483647
        or minTicks~=math.floor(minTicks) or maxTicks~=math.floor(maxTicks) then return false end
    local now=IEex_GetGameTick()
    if now<0 or now+maxTicks>2147483647 then return false end
    local ticks=minTicks==maxTicks and minTicks or math.random(minTicks,maxTicks)
    local expires=now+ticks
    IEex_SetActorLocal(actor,name,expires)
    return expires
end
