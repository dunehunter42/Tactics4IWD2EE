-- Called before the native cone initializer builds its polygon and visual axis.
-- savedRegisters uses IEex's push_all_registers_iwd2 layout.
local function signedDword(address)
    local value=IEex_ReadDword(address)
    if value>=0x80000000 then return value-0x100000000 end
    return value
end
function I2PConeVector(projectile, nativeFrame, savedRegisters)
    local index=IEex_ReadWord(projectile+0x6E,0)+1
    -- Match the verified native CProjectileCone class, not an approximate ID table.
    if IEex_ReadDword(projectile)~=0x850DDC then return end
    local sourceID=IEex_ReadDword(projectile+0x72)
    if not IEex_IsSprite(sourceID,true) then return end
    local sx,sy=IEex_GetActorLocation(sourceID)
    local tx=signedDword(nativeFrame+0x14)
    local ty=signedDword(nativeFrame+0x18)
    local dx,dy=tx-sx,ty-sy
    if dx==0 and dy==0 then
        -- Identical centers do not define an axis: retain the caster's facing.
        local facing=IEex_GetActorDirection(sourceID)%16
        local angle=facing*math.pi/8
        dx=math.floor(-math.sin(angle)*1024+0.5)
        dy=math.floor(math.cos(angle)*1024+0.5)
    end
    -- Start the polygon/visual axis at the caster center: a forward-offset apex
    -- can otherwise sit beyond a touching target, even with the correct axis.
    IEex_WriteDword(projectile+0x318,sx)
    IEex_WriteDword(projectile+0x31C,sy)
    -- EBX is delta-X, EAX is delta-Y at native address 0x579FCD.
    -- Keep the target coordinates and native cone dimensions unchanged.
    IEex_WriteDword(savedRegisters+0x14,dx)
    IEex_WriteDword(savedRegisters+0x18,dy)
    local f=io.open("I2PCONE-debug.log","a")
    if f then
        f:write(string.format("%d projectile=%d source=%d center=(%d,%d) target=(%d,%d) vector=(%d,%d)\n",
            IEex_GetGameTick(),index,sourceID,sx,sy,tx,ty,dx,dy))
        f:close()
    end
end
