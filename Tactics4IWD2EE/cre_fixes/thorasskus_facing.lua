-- Containers are AI bases, not sprites. Select a living party member directly;
-- do not assume Detect() refreshes the container's LastMarkedObject.
function I2PTHSpawnDirection(expected,spawnX,spawnY)
    local caller=IEex_Lua_ActorID
    local source=IEex_GetActorShare(caller)
    if not source or source<=0 then return -1 end
    local x,y=IEex_GetActorLocation(caller)
    if spawnX~=nil and spawnY~=nil then x,y=spawnX,spawnY end
    local sourceArea=IEex_ReadDword(source+0x12)
    local nearest,nearestDistance=nil,nil
    for slot=0,5 do
        local id=IEex_GetActorIDCharacter(slot)
        if IEex_IsSprite(id,false) then
            local pc=IEex_GetActorShare(id)
            if IEex_ReadSignedWord(pc+0x5C0,0)>0
                and IEex_ReadDword(pc+0x12)==sourceArea then
                local px,py=IEex_GetActorLocation(id)
                local distance=IEex_GetDistance(x,y,px,py)
                if nearestDistance==nil or distance<nearestDistance then
                    nearest,nearestDistance=id,distance
                end
            end
        end
    end
    if not nearest then return -1 end
    local reverse=IEex_GetActorRequiredDirection(nearest,x,y)
    if reverse==nil then return -1 end
    local direction=(reverse+8)%16
    if expected==direction then
        local px,py=IEex_GetActorLocation(nearest)
        print(string.format('I2PTH spawn: container=%d xy=%d,%d nearest=%d target=%d,%d facing=%d',
            caller,x,y,nearest,px,py,direction))
    end
    return direction
end
