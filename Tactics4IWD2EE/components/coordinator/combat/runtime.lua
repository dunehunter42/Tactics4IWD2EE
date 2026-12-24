dofile("override/I2T_BuffNative.lua")
-- Tactics #0 combat preparation: apply the caster synchronously; preserve native area delivery.
local S={healthy=true,busy=false,lastTick=-1,cache={},schedules={},nextScan=0,fastUntil=0,stats={scans=0,conditions=0,cooldownSkips=0,batches=0,applied=0}}
I2TCB_State=S
local refs={0x810,0x750,0x748,0x818,0x820,0x828,0x830}
local plans=dofile("override/I2TCB_Plans.lua")
local function log(message)
    local f=io.open("I2T_CombatBuff.log","a")
    if f then f:write(IEex_GetGameTick()," ",message,"\n");f:close() end
end
local function inScope(id)
    if not id or not IEex_IsSprite(id,false) then return false end
    local p=IEex_GetActorShare(id)
    local a=IEex_ReadDword(p+0x12)
    return a~=0
end
-- Dialogue can close before the native cross-actor effect protection clears.
-- CGameEffect::CheckAdd rejects ally payloads while CInfGame +0x43E6 is 1.
-- Do not reserve preparation timers until both the UI and native gate are open.
local function preparationBlocked()
    if IEex_IsGamePaused() or IEex_InCutsceneMode() or IEex_IsDialogWindowOpen() then return true end
    local engine=IEex_ReadDword(0x8CF6DC)
    if not engine or engine==0 then return true end
    local game=IEex_ReadDword(engine+0x1C54)
    return not game or game==0 or IEex_ReadDword(game+0x43E6)==1
end
local prepareActor
function I2TCB_Owns(script)
    local id=IEex_Lua_ActorID
    if not S.healthy or not inScope(id) or IEex_IsPartyMember(id) then return false end
    local p=IEex_GetActorShare(id)
    if IEex_ReadByte(p+0x24,0)<200 or (script and not plans[script]) then return false end
    if not script then return false end
    for _,offset in ipairs(refs) do
        if IEex_ReadLString(p+offset,8):upper()==script then return prepareActor(id,p) end
    end
    -- Later mods may clone this BCS under a different resource name. Its native
    -- preparation must remain available until the clone has a matching plan.
    return false
end
local function compileCondition(text)
    if S.cache[text] then return S.cache[text] end
    local m=IEex_NewMemoryManager({
        {name="parser",struct="CAIScriptFile"},
        {name="chars",struct="string",constructor={luaArgs={text}}},
        {name="cstring",struct="CString",constructor={variant="fromString",args={"chars"}},noDestruct=true},
    })
    local p=m:getAddress("parser")
    -- CAIScriptFile::ParseConditionString(CString), consuming the by-value CString.
    IEex_Call(0x40FFA0,{IEex_ReadDword(m:getAddress("cstring"))},p,0)
    local errorText=IEex_ReadString(IEex_ReadDword(p+0x16))
    if errorText~="" then m:free();error("Condition parse: "..errorText) end
    local cond=IEex_ReadDword(p+0xE)
    if cond==0 then m:free();error("Missing native condition") end
    local c={manager=m,condition=cond}
    S.cache[text]=c
    return c
end
local function evaluate(text,id,p)
    S.stats.conditions=S.stats.conditions+1
    local c=compileCondition(text)
    -- CAICondition::Hold(triggerList, actor); all extracted conditions are state
    -- predicates. A valid empty event list prevents accidental transient events.
    if not S.events then
        S.events=IEex_Malloc(0x1C)
        IEex_Call(0x7FB239,{10},S.events,0)
    end
    return IEex_Call(0x404150,{p,S.events},c.condition,0)%256~=0
end
-- Read current locals every scan; never cache actor IDs, completion flags or
-- cooldown values across scans. Reloads, new spawns and script changes stay visible.
local function gateState(id,row,now,values)
    local gate=row.gate or {kind="timer",name="US_Prepare",value=row.seconds}
    local value=values[gate.name]
    if value==nil then value=IEex_GetActorLocal(id,gate.name) or 0;values[gate.name]=value end
    if value>=2147483648 then value=value-4294967296 end
    if gate.kind=="flag" then return value~=gate.value,nil end
    if value>now then return false,value end
    return true,nil
end
local function choose(id,p,script,now)
    local rows=plans[script]
    if not rows then return nil,false,nil end
    local open={}
    local values={}
    local due=nil
    for _,row in ipairs(rows) do
        local available,expires=gateState(id,row,now,values)
        if available then open[#open+1]=row
        else
            S.stats.cooldownSkips=S.stats.cooldownSkips+1
            if expires and (not due or expires<due) then due=expires end
        end
    end
    -- Avoid the native parser, See/LOS, prefix predicates and target save/restore
    -- entirely when all of this script's preparation gates are closed.
    if #open==0 then return nil,false,due end
    local savedActor=IEex_Lua_ActorID
    local seen,marked=IEex_ReadDword(p+0x25C),IEex_ReadDword(p+0x34C)
    IEex_Lua_ActorID=id
    local ok,result=pcall(function()
        for _,row in ipairs(open) do
            for _,condition in ipairs(row.blockers) do
                if evaluate(condition,id,p) then return nil end
            end
            if evaluate(row.condition,id,p) then return row end
        end
    end)
    IEex_WriteDword(p+0x25C,seen)
    IEex_WriteDword(p+0x34C,marked)
    IEex_Lua_ActorID=savedActor
    if not ok then error(result) end
    return result,true,due
end
local function metadata(id,hint)
    return I2TBCL_ScriptedMetadata(id) -- same level/class as native BCS ReallyForceSpell
end
local function collect(area,now,onlyActor)
    local jobs={}
    local pending=false
    local earliest=nil
    local function visit(id)
        if not IEex_IsSprite(id,false) or IEex_IsPartyMember(id) or IEex_GetActorStat(id,200)<=0 then return end
        local p=IEex_GetActorShare(id)
        if IEex_ReadDword(p+0x12)~=area then return end
        -- Do not wake hidden / non-hostile actors or ones disabled by Time Stop.
        if IEex_ReadByte(p+0x24,0)<200 or IEex_ReadByte(p+0x838,0)~=0 then return end
        local stopped,immune=IEex_CheckGlobalEffectOnActor(id,2)
        if stopped and not immune then return end
        local seen,claimed,candidates={},{},{}
        local actorPending=false
        local actorEarliest=nil
        local nativeFallback=false
        for slot,offset in ipairs(refs) do
            local script=IEex_ReadLString(p+offset,8):upper()
            if not seen[script] then
                seen[script]=true
                local row,open,due=choose(id,p,script,now)
                if open then actorPending=true end
                if due and (not actorEarliest or due<actorEarliest) then actorEarliest=due end
                if row then
                    -- An issued projectile/message is not a completed Buff. Yield the
                    -- entire actor before reserving timers, spending counters or casting.
                    -- Do not run a second slot's potion/preparation before native fallback.
                    for _,action in ipairs(row.actions) do
                        if action.op=="spell" and
                            (type(I2TN_CombatImmediate)~="function" or not I2TN_CombatImmediate(action.res)) then
                            nativeFallback=true
                        end
                    end
                    local gate=row.gate or {kind="timer",name="US_Prepare",value=row.seconds}
                    if not claimed[gate.name] then
                        claimed[gate.name]=true
                        candidates[#candidates+1]={id=id,row=row,script=script,gate=gate,slot=slot}
                    end
                end
            end
        end
        if nativeFallback then return end
        if actorPending then pending=true end
        if actorEarliest and (not earliest or actorEarliest<earliest) then earliest=actorEarliest end
        for _,job in ipairs(candidates) do jobs[#jobs+1]=job end
    end
    if onlyActor then visit(onlyActor) else IEex_IterateIDs(area,0x31,visit) end
    -- Simulated opening potions may dispel existing buffs: complete that phase
    -- before applying spell preparation. Never reinterpret real UseItem actions.
    table.sort(jobs,function(a,b)
        local ap,bp=a.row.phase or 1,b.row.phase or 1
        if ap~=bp then return ap<bp end
        if a.id~=b.id then return a.id<b.id end
        return a.slot<b.slot
    end)
    return jobs,pending,earliest
end
local function batch(area,now,onlyActor)
    local jobs,pending,earliest=collect(area,now,onlyActor)
    if #jobs==0 then return 0,pending,earliest end
    S.stats.batches=S.stats.batches+1
    -- Reserve every US_Prepare first, before any spell can re-enter the hook.
    for _,job in ipairs(jobs) do
        job.old=IEex_GetActorLocal(job.id,job.gate.name) or 0
        local value=job.gate.kind=="flag" and job.gate.value or now+15*job.gate.value
        IEex_SetActorLocal(job.id,job.gate.name,value)
    end
    for index,job in ipairs(jobs) do
        local id,row=job.id,job.row
        local ok,err=pcall(function()
            local x,y=IEex_GetActorLocation(id)
            for _,a in ipairs(I2T_WeaponPreparationActions and I2T_WeaponPreparationActions(id,row.actions) or row.actions) do
                if a.op=="timer" then
                    IEex_SetActorLocal(id,a.name,now+15*a.value)
                elseif a.op=="local" then
                    IEex_SetActorLocal(id,a.name,a.value)
                elseif a.op=="increment" then
                    IEex_SetActorLocal(id,a.name,(IEex_GetActorLocal(id,a.name) or 0)+a.value)
                elseif a.op=="display" then
                    IEex_ApplyEffectToActor(id,{opcode=139,target=2,timing=1,parameter1=a.strref,source_id=id})
                elseif a.op=="spell" then
                    if not I2TN_CombatCast(id,a.res,metadata(id,row.hint)) then
                    IEex_ApplyEffectToActor(id,{
                        opcode=402,target=2,timing=1,resource=a.res,parent_resource=a.res,
                        source_id=id,source_target=id,source_x=x,source_y=y,target_x=x,target_y=y,
                        casterlvl=metadata(id,row.hint),spell_penetration=2*(IEex_GetActorStat(id,223) or 0),resist_dispel=2,
                    })
                    end
                end
            end
        end)
        if not ok then
            for i=index,#jobs do IEex_SetActorLocal(jobs[i].id,jobs[i].gate.name,jobs[i].old) end
            error("Apply actor="..id..": "..tostring(err))
        end
        S.stats.applied=S.stats.applied+1
    end
    return #jobs,pending,earliest
end
-- A native BCS may run first. Attempt only immediately resolved preparation.
-- Always leave ownership with native BCS: its original gates skip completed jobs,
-- while unclaimed/asynchronous jobs remain eligible for its original action queue.
-- No per-tick "done" cache: another script slot may become eligible in this tick.
prepareActor=function(id,p)
    if S.busy then return false end
    if preparationBlocked() then return false end
    local now=IEex_GetGameTick()
    local area=IEex_ReadDword(p+0x12)
    local oldActor=IEex_Lua_ActorID
    local seen,marked=IEex_ReadDword(p+0x25C),IEex_ReadDword(p+0x34C)
    S.busy=true
    local ok,count=pcall(batch,area,now,id)
    IEex_WriteDword(p+0x25C,seen)
    IEex_WriteDword(p+0x34C,marked)
    IEex_Lua_ActorID=oldActor
    S.busy=false
    if not ok then
        S.healthy=false
        log("ERROR sync disabled; native preparation restored: "..tostring(count))
        return false
    end
    if count>0 then
        local schedule=S.schedules[area]
        if not schedule or now<schedule.lastTick then
            schedule={lastTick=-1,nextScan=now,fastUntil=now+30}
            S.schedules[area]=schedule
        else schedule.fastUntil=now+30 end
    end
    return false
end
function I2TCB_Tick(p)
    if not S.healthy or S.busy then return false end
    local id=IEex_GetActorIDShare(p)
    if not IEex_IsPartyMember(id) or not inScope(id) then return false end
    local now=IEex_GetGameTick()
    local area=IEex_ReadDword(p+0x12)
    -- Split parties may have callbacks in multiple loaded areas in the same tick.
    -- Keep a separate schedule per area; never let one party member starve another area.
    local schedule=S.schedules[area]
    if schedule and now<schedule.lastTick then
        schedule=nil;S.schedules[area]=nil
    end
    if not schedule then
        schedule={lastTick=-1,nextScan=now,fastUntil=now+30}
        S.schedules[area]=schedule
    end
    if preparationBlocked() then
        schedule.suspended=true
        return false
    end
    if now<schedule.lastTick or schedule.suspended then
        schedule.nextScan=now;schedule.fastUntil=now+30;schedule.suspended=false
    end
    if schedule.lastTick==now then return false end
    schedule.lastTick=now
    if now<schedule.nextScan then return false end
    S.busy=true;S.stats.scans=S.stats.scans+1
    local oldActor=IEex_Lua_ActorID
    local ok,count,pending,earliest=pcall(batch,area,now)
    IEex_Lua_ActorID=oldActor
    S.busy=false
    if not ok then
        S.healthy=false
        log("ERROR disabled; native preparation restored: "..tostring(count))
        return false
    end
    if count>0 then schedule.fastUntil=now+30 end
    -- Dormant areas still see later spawns, hostility changes and plot reveals.
    -- Native BCS guards can also request synchronous preparation between scans.
    local interval=now<schedule.fastUntil and 1 or (pending and 3 or 15)
    schedule.nextScan=now+interval
    if earliest and earliest>now and earliest<schedule.nextScan then schedule.nextScan=earliest end
    -- Diagnostic counters and the most recently scanned schedule remain readable.
    S.lastTick=now;S.nextScan=schedule.nextScan;S.fastUntil=schedule.fastUntil;S.area=area
    return false
end
ex_on_tick_functions["I2TCB_Tick"]=0
