-- Pick an unoccupied approach point. Preserve cardinal radii and project the
-- first candidate onto the exact attacker-target line instead of a square corner.
function I2EEP_GhostAttackOffset(cx, cy, sx, sy, multiplier, slots)
    local candidates = {}
    local dx, dy = sx-cx, sy-cy
    local distance = math.sqrt(dx*dx+dy*dy)
    local function rounded(value) return math.floor(value+0.5) end
    if distance > 0 then
        candidates[1] = {rounded(20*dx/distance),rounded(20*dy/distance),false}
    end
    for _, offset in ipairs(ex_ghostwalk_offsets) do
        local length = math.sqrt(offset[1]*offset[1]+offset[2]*offset[2])
        if length > 0 then
            local outer = math.abs(offset[1])==30 or math.abs(offset[2])==30
            local radius = outer and 30 or 20
            candidates[#candidates+1] = {rounded(radius*offset[1]/length),rounded(radius*offset[2]/length),outer}
        end
    end
    local best, bestScore = nil, math.huge
    for index, candidate in ipairs(candidates) do
        local x,y = candidate[1],candidate[2]
        local free = true
        for key in pairs(slots) do
            local dot = string.find(key,'.',1,true)
            if dot then
                local ox = tonumber(string.sub(key,1,dot-1))
                local oy = tonumber(string.sub(key,dot+1))
                if ox and oy and (ox-x)^2+(oy-y)^2 < 12^2 then free=false break end
            end
        end
        if free then
            if index==1 and distance>0 then return {x,y} end
            local px=cx+math.floor(x*multiplier)
            local py=cy+math.floor(y*multiplier)
            local score=(px-sx)^2+(py-sy)^2
            if candidate[3] then score=score+1000000000 end
            if score<bestScore then best,bestScore={x,y},score end
        end
    end
    return best
end
