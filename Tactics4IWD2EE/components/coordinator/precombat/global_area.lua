dofile("override/I2T_BuffNative.lua")
-- One area pass; native creature BCS retains every refresh and spawn fallback.
dofile("override/I2T_GlobalPlans.lua")
dofile("override/I2T_SorcererPlans.lua")
local refs={0x810,0x750,0x748,0x818,0x820,0x828,0x830}
local busy={}
local quiet={}
function I2TAG_QuietPrebuff(actor) return quiet[actor]==true or I2TN_Quiet(actor) end
local function localValue(id,key)
    local n=IEex_GetActorLocal(id,key) or 0
    return n>=2147483648 and n-4294967296 or n
end
local function log(text)
    local f=io.open("I2T_AreaPrebuff_Global.log","a")
    if f then f:write(IEex_GetGameTick()," ",text,"\n");f:close() end
end
local function actorArea(id)
    if not id then return 0 end
    local p=IEex_GetActorShare(id)
    if not p or p<=0 then return 0 end
    return IEex_ReadDword(p+0x12)
end
function I2TAG_InScope()
    local area=actorArea(IEex_Lua_ActorID)
    return area~=0 and I2TAG_Areas[IEex_ReadLString(area,8):upper()]==true
end
local function predicate(v,actor,p,now)
    if v.op=="timer" then return localValue(actor,v.name)<=now end
    if v.op=="gt" then return IEex_GetActorStat(actor,95+v.class)>v.value end
    if v.op=="lt" then return IEex_GetActorStat(actor,95+v.class)<v.value end
    if v.op=="name" then return IEex_ReadLString(p+0x554,32):upper()==v.name end
    if v.op=="not" then return not predicate(v.item,actor,p,now) end
    if v.op=="or" then
        for _,c in ipairs(v.items) do if predicate(c,actor,p,now) then return true end end
        return false
    end
    return false -- Hidden-gated plans are deliberately left to the native BCS.
end
local function metadata(actor,plan,res)
    return I2TBCL_ScriptedMetadata(actor) -- same level/class as native BCS ReallyForceSpell
end
local whiteDragonScripts={
    I2T50DRA=true, I2T51DRA=true, ["50DRAWY0"]=true, ["51DRAWY1"]=true,
}
local function initializeWhiteDragonRage(actor,now)
    if localValue(actor,"US_Rage_Reset")>now then return false end
    local level=IEex_GetActorStat(actor,96) or 0
    if level<=0 then return false end
    IEex_SetActorLocal(actor,"US_Rage_Count",math.min(8,1+math.floor(level/4)))
    IEex_SetActorLocal(actor,"US_Rage_Reset",now+36000)
    return true
end
local function initializeSorcerer(actor,now,stats)
    if localValue(actor,"US_Sorcerer_Rest")>now then return end
    local level=IEex_GetActorStat(actor,105) or 0
    local counts=I2TAG_SorcererCounts[math.min(level,20)]
    if not counts then return end
    local old={US_Sorcerer_Rest=localValue(actor,"US_Sorcerer_Rest")}
    for i in ipairs(counts) do old["US_Sorcerer_Level_"..i]=localValue(actor,"US_Sorcerer_Level_"..i) end
    local okay,err=pcall(function()
        IEex_SetActorLocal(actor,"US_Sorcerer_Rest",now+36000)
        for i,n in ipairs(counts) do IEex_SetActorLocal(actor,"US_Sorcerer_Level_"..i,n) end
    end)
    if not okay then
        for key,v in pairs(old) do IEex_SetActorLocal(actor,key,v) end
        error(err)
    end
    stats.initialized=stats.initialized+1
end
local function hasContingencyLevel(actor,minLevel)
    local sorcerer=IEex_GetActorStat(actor,105) or 0
    local wizard=IEex_GetActorStat(actor,106) or 0
    return math.max(sorcerer,wizard)>=math.max(20,minLevel)
end
-- #0 prebuff policy. Both banks remain independent; never changes Chain Contingency.
-- Called only when an existing prebuff is applied, not by an additional tick poll.
function I2TAG_PrepareContingency(minLevel,kind,trigger,spells,actor)
    actor=actor or IEex_Lua_ActorID
    if type(I2TC_Setup)~="function" or not actor or not IEex_IsSprite(actor,false) then return false end
    if not hasContingencyLevel(actor,minLevel) then return false end
    local previousQuiet=quiet[actor]
    local sprite=IEex_GetActorShare(actor)
    if sprite and sprite>0 and IEex_ReadByte(sprite+0x838,0)~=0 then quiet[actor]=true end
    local okay,result=pcall(I2TC_Setup,kind,trigger,spells,actor)
    quiet[actor]=previousQuiet
    if not okay then error(result) end
    return result
end
-- Coordinator policy; BCS supplies these parameters explicitly.
function I2TAG_HitContingency(actor)
    return I2TAG_PrepareContingency(20,1,4,{"SPWI405"},actor)
end
local function applyPlan(actor,p,script,plan,now,stats)
    if localValue(actor,plan.timer)>now then return end
    for _,v in ipairs(plan.conditions) do if not predicate(v,actor,p,now) then return end end
    if plan.defer_hidden then stats.hidden=stats.hidden+1;return end
    local canStoreContingency=hasContingencyLevel(actor,20)
    local cost={}
    for _,a in ipairs(plan.actions) do
        if a.op=="increment" and a.value<0 then cost[a.name]=(cost[a.name] or 0)-a.value end
        if a.op=="contingency" and canStoreContingency and type(I2TC_Setup)~="function" then return end
        if a.op=="spell" and not metadata(actor,plan,a.res) then return end
    end
    for key,n in pairs(cost) do
        if localValue(actor,key)<n then stats.counters=stats.counters+1;return end
    end
    local original={[plan.timer]=localValue(actor,plan.timer)}
    for _,a in ipairs(plan.actions) do
        if a.op=="increment" then original[a.name]=localValue(actor,a.name) end
    end
    local x,y=IEex_GetActorLocation(actor)
    -- The original timer is reserved before synchronous effects or nested scripts.
    IEex_SetActorLocal(actor,plan.timer,now+15*plan.seconds)
    local previousQuiet=quiet[actor]
    if IEex_ReadByte(p+0x838,0)~=0 then quiet[actor]=true end
    local okay,err=pcall(function()
        if canStoreContingency and plan.timer=="I2TPA_PreBuff"
            and (not I2TAG_ContingencyScripts or I2TAG_ContingencyScripts[script]) then
            I2TAG_HitContingency(actor)
        end
        for _,a in ipairs(plan.actions) do
            if a.op=="increment" then
                IEex_SetActorLocal(actor,a.name,localValue(actor,a.name)+a.value)
            elseif a.op=="spell" then
                if not I2TN_AreaCast(actor,script,a.res,metadata(actor,plan,a.res)) then
                IEex_ApplyEffectToActor(actor,{
                    opcode=402,target=2,timing=1,resource=a.res,parent_resource=a.res,
                    casterlvl=metadata(actor,plan,a.res),spell_penetration=2*(IEex_GetActorStat(actor,223) or 0),
                    source_id=actor,source_target=actor,source_x=x,source_y=y,
                    target_x=x,target_y=y,resist_dispel=2,
                })
                end
            elseif a.op=="contingency" and canStoreContingency then
                assert(I2TAG_PrepareContingency(20,a.kind,a.condition,a.spells,actor),"Contingency setup failed")
            end
        end
    end)
    quiet[actor]=previousQuiet
    if okay then
        stats.applied=stats.applied+1
        log("APPLY area="..stats.area.." actor="..actor.." script="..script
            .." timer="..plan.timer.." due="..(now+15*plan.seconds))
    else
        for key,value in pairs(original) do IEex_SetActorLocal(actor,key,value) end
        stats.errors=stats.errors+1
        log("ERROR actor="..actor.." script="..script.." "..tostring(err))
    end
end
function I2TAG_AreaPreBuff()
    local area=actorArea(IEex_Lua_ActorID)
    if area==0 then return false end
    local name=IEex_ReadLString(area,8):upper()
    if not I2TAG_Areas[name] then return false end
    local now=IEex_GetGameTick()
    local stats={area=name,actors=0,applied=0,hidden=0,counters=0,errors=0,initialized=0,rageInitialized=0}
    IEex_IterateIDs(area,0x31,function(actor)
        if busy[actor] or not IEex_IsSprite(actor,false) or IEex_GetActorStat(actor,200)<=0 then return end
        local p=IEex_GetActorShare(actor)
        if IEex_ReadDword(p+0x12)~=area then return end
        local stopped,immune=IEex_CheckGlobalEffectOnActor(actor,2)
        if stopped and not immune then return end
        busy[actor]=true
        local seen={}
        local okay,err=pcall(function()
            -- Initialize the matching ability counters before any prebuff.
            local sorcerer,whiteDragon=false,false
            for _,offset in ipairs(refs) do
                local script=IEex_ReadLString(p+offset,8):upper()
                sorcerer=sorcerer or I2TAG_SorcererScripts[script]
                whiteDragon=whiteDragon or whiteDragonScripts[script]
            end
            if sorcerer then initializeSorcerer(actor,now,stats) end
            if whiteDragon and (name=="AR5005" or name=="AR5100") and initializeWhiteDragonRage(actor,now) then
                stats.rageInitialized=stats.rageInitialized+1
            end
            for _,offset in ipairs(refs) do
                local script=IEex_ReadLString(p+offset,8):upper()
                local plans=I2TAG_Plans[script]
                if plans and not seen[script] then
                    seen[script]=true;stats.actors=stats.actors+1
                    for _,plan in ipairs(plans) do applyPlan(actor,p,script,plan,now,stats) end
                end
            end
        end)
        busy[actor]=nil
        if not okay then stats.errors=stats.errors+1;log("ERROR dispatch actor="..actor.." "..tostring(err)) end
    end)
    log("INIT area="..name.." matched="..stats.actors.." applied="..stats.applied
        .." initialized="..stats.initialized.." rage_initialized="..stats.rageInitialized.." native_hidden="..stats.hidden.." native_counters="..stats.counters.." errors="..stats.errors)
    return stats.applied>0
end

-- Only independent feedback effects are suppressed, never gameplay effects.
IEex_AddScreenEffectsGlobal("I2TAGQUI",function(effect,sprite)
    if not next(quiet) or not quiet[IEex_GetActorIDShare(sprite)] then return end
    local opcode=IEex_ReadDword(effect+0xC)
    if opcode==139 or opcode==233 then return true end
end)
