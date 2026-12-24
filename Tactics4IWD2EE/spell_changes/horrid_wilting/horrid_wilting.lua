-- One complete animation, divided into nonrepeating render sections below the native 512-pixel limit.
local partSets={normal={"I2HN00"},wide={"I2HW00","I2HW01","I2HW02","I2HW03"}}

I2THW_Pools={}
local function valid(entry,area)
    local p=IEex_GetActorShare(entry.id)
    if p<=0 or IEex_ReadDword(p+0x12)~=area or IEex_ReadLString(p+0x6E,32)~=entry.name then return nil end
    return p
end
local function hide(p)
    IEex_WriteWord(p+0xA2,bit.band(IEex_ReadWord(p+0xA2,0),0xFFFE))
end
local function poolFor(area)
    if I2THW_Pools[area] then return I2THW_Pools[area] end
    local pool={};I2THW_Pools[area]=pool
    IEex_IterateIDs(area,0x30,function(id)
        local p=IEex_GetActorShare(id)
        if p>0 then
            local name=IEex_ReadLString(p+0x6E,32)
            -- Clear legacy grid puffs left in saved areas as well.
            if name:sub(1,6)=="I2THW_" or name:sub(1,6)=="I2TH30" or name:sub(1,6)=="I2TH45" then hide(p) end
            local resource=name:match("^I2THP_(%w+)_")
            if resource then
                hide(p);pool[#pool+1]={id=id,name=name,res=resource,expires=0}
            end
        end
    end)
    return pool
end
function I2THW_Update(creature)
    if IEex_GetCurrentThreadName()~="Async" then return end
    if creature and creature>0 then
        local area=IEex_ReadDword(creature+0x12)
        if area>0 then poolFor(area) end
    end
    local tick=IEex_GetGameTick()
    if I2THW_LastTick==tick then return end
    I2THW_LastTick=tick
    for area,pool in pairs(I2THW_Pools) do
        for _,entry in ipairs(pool) do
            if entry.expires>0 then
                local p=valid(entry,area)
                if tick>=entry.expires then
                    if p then hide(p) end
                    entry.expires=0
                elseif p and entry.started then
                    -- Bit 8 suspends the native static updater. The complete
                    -- animation follows game time, independent of display FPS.
                    local frame=math.min(99,math.floor((tick-entry.started)*100/90))
                    IEex_WriteWord(p+0x17E,math.max(0,frame))
                    IEex_WriteWord(p+0x180,0)
                end
            end
        end
    end
end
function I2THW_OnArrival(projectile)
    if IEex_GetCurrentThreadName()~="Async" then return end
    if IEex_ReadDword(projectile)~=0x84F1C4 or IEex_ReadWord(projectile+0x6E,0)+1~=318 then return end
    local area=IEex_ReadDword(projectile+0x12)
    local radius=IEex_ReadWord(projectile+0x2AE,0)
    if area<=0 or radius<=0 or radius>1500 then return end
    local parts=radius>=450 and partSets.wide or partSets.normal
    local tick=IEex_GetGameTick()
    local pool=poolFor(area)
    local x,y=IEex_ReadDword(projectile+6),IEex_ReadDword(projectile+10)
    local created=0
    for _,res in ipairs(parts) do
        local entry,p
        for _,candidate in ipairs(pool) do
            if candidate.res==res and candidate.expires<=tick then
                p=valid(candidate,area)
                if p then entry=candidate;break end
            end
        end
        if not p then
            local name="I2THP_"..res.."_"..tostring(#pool+1)
            p=IEex_CreateStatic(area,{name=name,locX=x,locY=y,locZ=1,animationResRef=res,
                animationNum=0,frameNum=0,appearanceFlags=11})
            if p and p>0 then
                entry={id=IEex_GetActorIDShare(p),name=name,res=res,expires=0};pool[#pool+1]=entry
            end
        end
        if p and p>0 then
            IEex_MoveStatic(p,x,y)
            IEex_WriteWord(p+0x17E,0)
            IEex_WriteWord(p+0x180,0)
            IEex_WriteWord(p+0xA2,bit.bor(IEex_ReadWord(p+0xA2,0),9))
            entry.started=tick
            entry.expires=tick+90
            created=created+1
        end
    end
    if created==#parts then IEex_Call(0x537220,{0,0},projectile+0x4E2,0) end
end
local previousExtraAttacks=IEex_ExtraAttacks
function IEex_ExtraAttacks(creature)
    I2THW_Update(creature)
    return previousExtraAttacks(creature)
end
