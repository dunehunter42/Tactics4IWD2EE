-- True Seeing appearance prototype v2: BAM-font icon offset +65, eye shifted up 40 pixels. No detection, duration or casting changes.
I2ETrueSeeingVisuals = I2ETrueSeeingVisuals or {}
local function hide(entry)
    local data=IEex_GetActorShare(entry.id)
    if data>0 and IEex_ReadLString(data+0x6E,32)==entry.name then
        IEex_WriteWord(data+0xA2,bit.band(IEex_ReadWord(data+0xA2,0),0xFFFE))
    end
end
function I2ETSEYE(effectData,creatureData)
    if IEex_CheckForEffectRepeat(effectData,creatureData) then return end
    local actor=IEex_GetActorIDShare(creatureData)
    local area=IEex_ReadDword(creatureData+0x12)
    if area<=0 then return end
    local x,y=IEex_GetActorLocation(actor)
    local name="I2ETSEYE_"..actor
    local entry=I2ETrueSeeingVisuals[actor]
    local data=entry and IEex_GetActorShare(entry.id) or 0
    if data<=0 or IEex_ReadDword(data+0x12)~=area or IEex_ReadLString(data+0x6E,32)~=name then
        if entry then hide(entry) end
        data=IEex_CreateStatic(area,{name=name,locX=x,locY=y,locZ=80,
            animationResRef="I2PTSEYE",animationNum=0,frameNum=0,appearanceFlags=3})
        if data<=0 then return end
        entry={id=IEex_GetActorIDShare(data),name=name,area=area}
        I2ETrueSeeingVisuals[actor]=entry
    end
    IEex_WriteWord(data+0xA6,80) -- Foreground sort position; MoveStatic preserves screen height.
    IEex_MoveStatic(data,x,y-40)
    IEex_WriteWord(data+0x17E,0)
    IEex_WriteWord(data+0x180,0)
    IEex_WriteWord(data+0xA2,bit.bor(IEex_ReadWord(data+0xA2,0),1))
    entry.expires=IEex_GetGameTick()+60 -- One 60-frame cycle at the native 15 fps.
end
function I2ETrueSeeingUpdate()
    local tick=IEex_GetGameTick()
    if I2ETrueSeeingLastTick==tick then return end
    I2ETrueSeeingLastTick=tick
    for actor,entry in pairs(I2ETrueSeeingVisuals) do
        if entry.expires then
            local data=IEex_GetActorShare(entry.id)
            local source=IEex_GetActorShare(actor)
            if tick>=entry.expires or source<=0 or data<=0
                or IEex_ReadLString(data+0x6E,32)~=entry.name
                or IEex_ReadDword(source+0x12)~=entry.area then
                hide(entry)
                entry.expires=nil
            else
                local x,y=IEex_GetActorLocation(actor)
                IEex_MoveStatic(data,x,y-40)
            end
        end
    end
end
if not I2ETrueSeeingExtraBase then I2ETrueSeeingExtraBase=IEex_ExtraAttacks end
function IEex_ExtraAttacks(creatureData)
    I2ETrueSeeingUpdate()
    return I2ETrueSeeingExtraBase(creatureData)
end
