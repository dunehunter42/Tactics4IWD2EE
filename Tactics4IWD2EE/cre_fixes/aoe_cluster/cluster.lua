-- Opt-in clustered selection for enemy circular AOE spells.
-- Legacy calls without strict=true retain their original behavior.
-- No listener, polling, action injection, or spell casting occurs here.
local legacyMatch = IEex_MatchAOE
-- #3 changes Animus Blizzard's projectile radius without changing its SPL header.
local animusRadius=dofile('override/I2T_AOEGeometry.lua')
local function compare(v,w,op)
    if op=='lt' then return v<w end
    if op=='gt' then return v>w end
    return v==w
end
local function rule(source,target,r)
    local op=r[1]
    if op=='not' then return not rule(source,target,r[2]) end
    if op=='self' then return rule(source,source,r[2]) end
    if op=='any' then
        for i=2,#r do if rule(source,target,r[i]) then return true end end
        return false
    end
    if op=='stat' then return compare(IEex_GetActorStat(target,r[2]),r[3],r[4]) end
    if op=='class' then return compare(IEex_GetActorStat(target,95+r[2]),r[3],r[4]) end
    if op=='state' then return IEex_GetActorState(target,r[2]) end
    if op=='spellState' then return IEex_GetActorSpellState(target,r[2]) end
    if op=='alignment' then return bit.band(IEex_ReadByte(IEex_GetActorShare(target)+0x35,0),r[2])==r[3] end
    if op=='hp' then return compare(IEex_ReadSignedWord(IEex_GetActorShare(target)+0x5C0,0),r[2],r[3]) end
    if op=='hpPercent' then
        local maximum=IEex_GetActorStat(target,1)
        if maximum<=0 then return false end
        return compare(math.floor(100*IEex_ReadSignedWord(IEex_GetActorShare(target)+0x5C0,0)/maximum),r[2],r[3])
    end
    if op=='spellValid' then
        -- Same read-only query as the existing IsSpellTargetValid BCS trigger.
        -- CGameSprite::IsSpellTargetValid(target, spellID, flags), ret 0xC.
        return IEex_Call(0x764880,{r[3],r[2],IEex_GetActorShare(target)},IEex_GetActorShare(source),0)~=0
    end
    if op=='general' then return IEex_ReadByte(IEex_GetActorShare(target)+0x25,0)==r[2] end
    if op=='race' then return IEex_ReadByte(IEex_GetActorShare(target)+0x26,0)==r[2] end
    if op=='range' then
        local x,y=IEex_GetActorLocation(source)
        local tx,ty=IEex_GetActorLocation(target)
        -- Native Range at 0x454851: truncate BOTH positions to search-grid
        -- cells (0x45B2D0), compare squared distance with (range+1)^2.
        local gx=IEex_ReadByte(0x84D6A0,0)
        local gy=IEex_ReadByte(0x84D6A1,0)
        if gx<=0 or gy<=0 then return false end
        local function trunc(n)return n<0 and math.ceil(n)or math.floor(n)end
        local dx=trunc(x/gx)-trunc(tx/gx)
        local dy=trunc(y/gy)-trunc(ty/gy)
        local d,limit=dx*dx+dy*dy,(r[2]+1)^2
        if r[3]=='LESS_THAN' then return d<limit end
        if r[3]=='GREATER_THAN' then return d>limit end
        return d==limit
    end
    return false -- Unknown filters must never silently admit a target.
end
local function rules(source,target,list)
    for _,r in ipairs(list or {}) do if not rule(source,target,r) then return false end end
    return true
end
function IEex_MatchAOE(minTargets,radius,check)
    if not check or not check.strict then return legacyMatch(minTargets,radius,check) end
    if check.spell=='USES013' then radius=animusRadius end
    local source=IEex_Lua_ActorID
    if not IEex_IsSprite(source,false) then return false end
    local self=IEex_GetActorShare(source)
    local area=IEex_ReadDword(self+0x12)
    if area==0 or minTargets<1 or radius<=0 then return false end
    -- Small-party cap uses living party members in this area BEFORE immunity,
    -- resistance, visibility or allegiance filters; summons never affect it.
    local partyCount=0
    for slot=0,5 do
        local id=IEex_GetActorIDCharacter(slot)
        if IEex_IsSprite(id,false) then
            local p=IEex_GetActorShare(id)
            if IEex_ReadDword(p+0x12)==area and IEex_ReadSignedWord(p+0x5C0,0)>0 then
                partyCount=partyCount+1
            end
        end
    end
    if partyCount==0 then return false end
    minTargets=math.min(minTargets,partyCount)
    -- Party slots only: summons are never candidates or counted victims.
    local victims,centers={},{}
    local seeInvisible=bit.band(IEex_Call(0x6F2C70,{},self,0),0xFF)
    for slot=0,5 do
        local id=IEex_GetActorIDCharacter(slot)
        if IEex_IsSprite(id,false) and IEex_CompareActorAllegiances(source,id)==-1 then
            local p=IEex_GetActorShare(id)
            if IEex_ReadDword(p+0x12)==area and IEex_ReadByte(p+0x838,0)==0
                and IEex_ReadSignedWord(p+0x5C0,0)>0 and IEex_CheckTarget(source,id,check)
                and rules(source,id,check.target) then
                victims[#victims+1]=id
                if IEex_Call(0x727B80,{seeInvisible},p,0)~=0
                    and IEex_CheckActorLOSObject(source,id) and rules(source,id,check.center) then
                    centers[#centers+1]=id
                end
            end
        end
    end
    local best,bestCount=nil,0
    for _,center in ipairs(centers) do
        local x,y=IEex_GetActorLocation(center)
        local count=0
        for _,id in ipairs(victims) do
            local tx,ty=IEex_GetActorLocation(id)
            if (id==center or (IEex_GetDistanceIsometric(x,y,tx,ty)<radius
                and IEex_CheckActorLOSObject(center,id))) then count=count+1 end
        end
        -- Stable party-slot order breaks ties; no transient global reservation.
        if count>bestCount then best,bestCount=center,count end
    end
    if not best or bestCount<minTargets then return false end
    IEex_WriteDword(self+0x34C,best)
    return true
end
