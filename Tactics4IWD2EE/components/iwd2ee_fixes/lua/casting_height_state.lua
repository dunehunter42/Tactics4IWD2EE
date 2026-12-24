-- Creation-time ownership only. Rendering never calls Lua or searches effects.
IEex_Helper_SynchronizedBridgeOperation("I2PCVH_Records",function(bridge)
    I2PCVH_Records=IEex_Helper_GetBridgeNL(bridge,"memory")
    if not I2PCVH_Records then
        I2PCVH_Records=IEex_Malloc(32768*12)
        for i=0,32767 do IEex_WriteDword(I2PCVH_Records+i*12,0xFFFFFFFF) end
        IEex_Helper_SetBridgeNL(bridge,"memory",I2PCVH_Records)
    end
end)
local function record(id) return I2PCVH_Records+(math.floor(id/65536)%32768)*12 end
local oldAdded=IEex_Extern_OnGameObjectAdded
function IEex_Extern_OnGameObjectAdded(id)
    -- Invalidate on every new object, including slot reuse and save reloads.
    if id and id~=-1 and id~=0xFFFFFFFF then IEex_WriteDword(record(id),0xFFFFFFFF) end
    return oldAdded(id)
end
function I2PCVH_BindVisual(visual,sprite)
    if not visual or visual<0x10000 or not sprite or sprite<0x10000 then return end
    if IEex_ReadDword(visual)~=0x851234 or IEex_ReadByte(sprite+4,0)~=0x31 then return end
    local id=IEex_ReadDword(visual+0x5C)
    if id==0xFFFFFFFF then return end
    local p=record(id)
    IEex_WriteDword(p,0xFFFFFFFF)
    IEex_WriteDword(p+4,visual)
    IEex_WriteDword(p+8,IEex_GetActorIDShare(sprite))
    IEex_WriteDword(p,id)
end
