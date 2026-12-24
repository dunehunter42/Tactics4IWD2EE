-- Use a native escape waypoint only if it does not point towards the threat.
-- Otherwise mirror the threat across the actor, preserving incorporeal movement.
function I2PGhostFleeDestination(sx, sy, tx, ty, nx, ny)
    local nativeValid = nx and ny and nx > 0 and ny > 0
        and (nx ~= sx or ny ~= sy)
    if tx and ty and (tx ~= sx or ty ~= sy) then
        local ax, ay = sx - tx, sy - ty
        if nativeValid and (nx - sx) * ax + (ny - sy) * ay >= 0 then
            return nx, ny
        end
        return sx + ax, sy + ay
    end
    if nativeValid then return nx, ny end
    return nil
end
