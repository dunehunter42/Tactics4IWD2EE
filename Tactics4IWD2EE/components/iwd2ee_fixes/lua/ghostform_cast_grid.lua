-- Mirrors CGameSprite::IsSpellInRange (IWD2.exe 0x7567F0): divide each
-- endpoint into integer search-map cells BEFORE taking the squared distance.
-- Resolve only uniform touch ranges: different ability ranges remain native.
function I2PGhostPointRange(spellData)
    local abilities=IEex_ReadDword(spellData+0x64)
    local count=IEex_ReadWord(spellData+0x68,0)
    if abilities<=0 or count<1 or count>1024 then return nil end
    local range=IEex_ReadWord(spellData+abilities+14,0)
    for i=1,count-1 do
        if IEex_ReadWord(spellData+abilities+i*40+14,0)~=range then return nil end
    end
    return range
end

function I2PGhostTouchRange(spellData)
    local abilities = IEex_ReadDword(spellData + 0x64)
    local count = IEex_ReadWord(spellData + 0x68, 0)
    if abilities <= 0 or count < 1 or count > 1024 then return nil end
    local range = IEex_ReadWord(spellData + abilities + 14, 0)
    if range > 1 then return nil end
    for i = 1, count - 1 do
        if IEex_ReadWord(spellData + abilities + i * 40 + 14, 0) ~= range then
            return nil
        end
    end
    return range
end

function I2PGhostTouchInRange(sx, sy, tx, ty, range)
    local cellX = IEex_ReadByte(0x84D6A0, 0)
    local cellY = IEex_ReadByte(0x84D6A1, 0)
    if cellX < 1 or cellY < 1 then return false end
    local dx = math.floor(sx / cellX) - math.floor(tx / cellX)
    local dy = math.floor(sy / cellY) - math.floor(ty / cellY)
    return dx * dx + dy * dy <= (range + 2) * (range + 2)
end

-- Stop at the FIRST reachable integer point entering native touch range.
-- Checking before JumpActorToPoint avoids overshooting by a whole movement tick.
function I2PGhostTouchClamp(sx, sy, nx, ny, tx, ty, range)
    if I2PGhostTouchInRange(sx, sy, tx, ty, range) then return sx, sy end
    if not I2PGhostTouchInRange(nx, ny, tx, ty, range) then return nx, ny end
    local steps = math.ceil(math.max(math.abs(nx - sx), math.abs(ny - sy)))
    if steps == 0 then return sx, sy end
    for i = 1, steps do
        local x = math.floor(sx + (nx - sx) * i / steps + 0.5)
        local y = math.floor(sy + (ny - sy) * i / steps + 0.5)
        if I2PGhostTouchInRange(x, y, tx, ty, range) then return x, y end
    end
    return nx, ny
end
