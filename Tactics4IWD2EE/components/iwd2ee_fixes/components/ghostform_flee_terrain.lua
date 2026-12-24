-- Automatic Ghostform retreat must not step into solid search-map terrain.
-- Explicit ghost movement and other action types retain their original behavior.
function I2PGhostFleeTrace(sx, sy, nx, ny, passable, cellX, cellY)
    if not passable(sx,sy) then return sx,sy end
    local steps=math.ceil(math.max(math.abs(nx-sx),math.abs(ny-sy)))
    if steps==0 then return sx,sy end
    local lastX,lastY=sx,sy
    for i=1,steps do
        local x=math.floor(sx+(nx-sx)*i/steps+0.5)
        local y=math.floor(sy+(ny-sy)*i/steps+0.5)
        if not passable(x,y) then return lastX,lastY end
        -- Do not cut a blocked corner when both search-map cells change.
        if math.floor(x/cellX)~=math.floor(lastX/cellX)
            and math.floor(y/cellY)~=math.floor(lastY/cellY)
            and (not passable(x,lastY) or not passable(lastX,y)) then
            return lastX,lastY
        end
        lastX,lastY=x,y
    end
    return lastX,lastY
end

function I2PGhostFleeClamp(p,sx,sy,nx,ny)
    if sx==nx and sy==ny then return sx,sy end
    local area=IEex_ReadDword(p+0x12)
    if area==0 then return sx,sy end
    local wrapper=IEex_DemandRes(IEex_ReadLString(area,8).."SR","BMP")
    if not wrapper:isValid() then wrapper:free();return sx,sy end
    local okay,x,y=pcall(function()
        local data=wrapper:getData()
        local cellX,cellY=IEex_ReadByte(0x84D6A0,0),IEex_ReadByte(0x84D6A1,0)
        if cellX<=0 or cellY<=0 then return sx,sy end
        -- One search-map read per distinct cell during this movement step.
        local cells={}
        local function passable(px,py)
            local cx,cy=math.floor(px/cellX),math.floor(py/cellY)
            local key=cx..":"..cy
            if cells[key]~=nil then return cells[key] end
            local terrain=IEex_GetBitmapPixelIndex(data,cx,cy)
            local valid=terrain>=0 and terrain<16
                and IEex_ReadByte(p+0x50BB+terrain,0)~=255
            cells[key]=valid
            return valid
        end
        return I2PGhostFleeTrace(sx,sy,nx,ny,passable,cellX,cellY)
    end)
    wrapper:free()
    if not okay then return sx,sy end
    return x,y
end
