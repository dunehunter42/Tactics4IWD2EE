-- Mark the visible enemy with the lowest effective AC against this actor.
-- Include the ordinary attack height penalty in selection only; never change AC/AB.
-- Use native visibility/LOS checks, including this actor's ability to see invisible.
-- Equal AC chooses the nearer enemy, then a stable actor ID.
-- Called only by a BCS attack block; no per-tick listener or background scan.
-- The installed ordinary attack rule uses ability range * 20 + 40.
-- Read the live ITM so enlarged reach and summoned weapons are respected.
local function heightReach(actor)
    local res=IEex_GetEquippedWeaponRES(actor)
    local header=IEex_GetEquippedWeaponHeader(actor)
    if not res or res=='' then return 60 end -- native unarmed reach
    local wrapper=IEex_DemandRes(res,'ITM')
    if not wrapper:isValid() then wrapper:free();return 60 end
    local ok,reach=pcall(function()
        local data=wrapper:getData()
        if header<0 or header>=IEex_ReadWord(data+0x68,0) then return 60 end
        local ability=data+IEex_ReadDword(data+0x64)+header*0x38
        return IEex_ReadWord(ability+0xE,0)*20+40
    end)
    wrapper:free()
    return ok and reach or 60
end

function I2T_MarkLowestACVisibleEnemy()
    local actor=IEex_Lua_ActorID
    if not actor or not IEex_IsSprite(actor,false) then return false end
    local self=IEex_GetActorShare(actor)
    local area=IEex_ReadDword(self+0x12)
    if area==0 then return false end
    local seeInvisible=bit.band(IEex_Call(0x6F2C70,{},self,0),0xFF)
    local x,y=IEex_GetActorLocation(actor)
    local reach=heightReach(actor)
    local sourceHeight=IEex_ReadDword(self+0xE)
    local best,bestAC,bestDistance
    IEex_IterateIDs(area,0x31,function(id)
        if id==actor or not IEex_IsSprite(id,false)
            or IEex_CompareActorAllegiances(actor,id)~=-1 then return end
        local target=IEex_GetActorShare(id)
        if IEex_ReadDword(target+0x12)~=area
            or IEex_ReadSignedWord(target+0x5C0,0)<=0 then return end
        if IEex_Call(0x727B80,{seeInvisible},target,0)==0
            or IEex_Call(0x44DAC0,{0,target},self,0)==0 then return end
        local ac=IEex_GetActorStat(id,2) -- IWD2EE returns current total ARMORCLASS.
        if math.abs(IEex_ReadDword(target+0xE)-sourceHeight)>reach then
            ac=ac+20 -- equivalent to the existing height-based AB -20
        end
        local tx,ty=IEex_GetActorLocation(id)
        local distance=((tx-x)/16)^2+((ty-y)/12)^2
        if not best or ac<bestAC or (ac==bestAC and
            (distance<bestDistance or (distance==bestDistance and id<best))) then
            best,bestAC,bestDistance=id,ac,distance
        end
    end)
    if not best then return false end
    IEex_WriteDword(self+0x34C,best)
    return true
end
