-- Is the preceding See/Detect target's selected save the lowest among enemies
-- the caster can currently see? Ties qualify unless strict=true.
-- Native visibility queries do not select a new BCS object or alter LastMarkedObject.
local function saveLowestAmong(saveStat, targetID, strict, eligible)
    local actor=IEex_Lua_ActorID
    if not actor or not IEex_IsSprite(actor,false) then return false end
    local self=IEex_GetActorShare(actor)
    local area=IEex_ReadDword(self+0x12)
    if area==0 then return false end
    if targetID==nil then targetID=IEex_GetBCSObjectID(actor,LastMarkedObject) end
    if not targetID or not IEex_IsSprite(targetID,false) then return false end
    local seeInvisible=bit.band(IEex_Call(0x6F2C70,{},self,0),0xFF)
    local function visibleEnemy(id)
        if id==actor or not IEex_IsSprite(id,false)
            or IEex_CompareActorAllegiances(actor,id)~=-1 then return false end
        local target=IEex_GetActorShare(id)
        if IEex_ReadDword(target+0x12)~=area then return false end
        if eligible and not eligible(id) then return false end
        -- Native SeeTarget checks hidden status, current sight radius and LOS.
        -- IsVisibleToCaller applies the same native invisibility visibility test.
        return IEex_Call(0x727B80,{seeInvisible},target,0)~=0
            and IEex_Call(0x44DAC0,{0,target},self,0)~=0
    end
    if not visibleEnemy(targetID) then return false end
    local save=IEex_GetActorStat(targetID,saveStat) -- Current derived save.
    local lowest=true
    IEex_IterateIDs(area,0x31,function(id)
        if not lowest or id==targetID or id==actor or not IEex_IsSprite(id,false) then return end
        local other=IEex_GetActorStat(id,saveStat)
        if (other<save or (strict and other==save)) and visibleEnemy(id) then lowest=false end
    end)
    return lowest
end

-- Generic ranking retains its original behavior and call signature.
function I2T_FortitudeLowest(targetID, strict)
    return saveLowestAmong(9, targetID, strict)
end

-- Spell-specific eligibility applies to the candidate AND every competitor.
-- Current CGameObject GENERAL is +0x25; GENERAL.IDS UNDEAD=4.
-- SPLSTATE.IDS DEATH_WARD=8. Unknown spell profiles fail closed.
local function deathSpellTargetEligible(id)
    return IEex_ReadByte(IEex_GetActorShare(id) + 0x25, 0) ~= 4
        and not IEex_GetActorSpellState(id, 8)
end
local fortitudeSpellFilters = {
    SPWI903 = deathSpellTargetEligible,
    SPWI702 = deathSpellTargetEligible,
}
function I2T_FortitudeLowestForSpell(spellRES, targetID, strict)
    if type(spellRES) ~= "string" then return false end
    local eligible = fortitudeSpellFilters[string.upper(spellRES)]
    if not eligible then return false end
    return saveLowestAmong(9, targetID, strict, eligible)
end

-- SPWI705: all ten exclusions apply to the marked target and competitors.
local stunExcludedSpellStates = {115, 129, 159, 160, 41} -- shield, mind blank, rage, greater rage, chaotic commands
local function stunSpellTargetEligible(id)
    if IEex_ReadByte(IEex_GetActorShare(id) + 0x25, 0) == 4 then return false end
    for _,state in ipairs(stunExcludedSpellStates) do
        if IEex_GetActorSpellState(id, state) then return false end
    end
    return not IEex_GetActorState(id, 0x8000002C) -- confused, helpless, stunned, panic
end
function I2T_WillLowestForSpell(spellRES, targetID, strict)
    if type(spellRES) ~= "string" or string.upper(spellRES) ~= "SPWI705" then return false end
    return saveLowestAmong(11, targetID, strict, stunSpellTargetEligible)
end

-- Read-only count of other living allies within radius feet, including unseen allies.
-- At most maxAllies may be inside the inclusive radius; default limit is one.
-- Leaves the preceding See/Detect and LastMarkedObject unchanged.
function I2T_AlliesInRangeAtMost(radius,maxAllies)
    if maxAllies==nil then maxAllies=1 end
    if type(radius)~="number" or radius~=radius or radius<0 or radius==math.huge
        or type(maxAllies)~="number" or maxAllies~=maxAllies or maxAllies<0
        or maxAllies==math.huge or maxAllies%1~=0 then return false end
    local actor=IEex_Lua_ActorID
    if not actor or not IEex_IsSprite(actor,false) then return false end
    local self=IEex_GetActorShare(actor)
    local area=IEex_ReadDword(self+0x12)
    if area==0 then return false end
    local x,y=IEex_GetActorLocation(actor)
    local count=0
    IEex_IterateIDs(area,0x31,function(id)
        if count>maxAllies or id==actor or not IEex_IsSprite(id,false)
            or IEex_CompareActorAllegiances(actor,id)~=1 then return end
        if IEex_ReadDword(IEex_GetActorShare(id)+0x12)~=area then return end
        local ax,ay=IEex_GetActorLocation(id)
        if ((ax-x)/16)^2+((ay-y)/12)^2<=radius^2 then count=count+1 end
    end)
    return count<=maxAllies
end

-- Compatibility for older saved or externally authored scripts.
function I2T_SunfireAlliesSafe()
    return I2T_AlliesInRangeAtMost(6,1)
end
