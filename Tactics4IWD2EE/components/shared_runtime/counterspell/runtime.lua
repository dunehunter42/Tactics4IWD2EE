-- Bounded test diagnostics, invoked only by the existing BCS predicates.
-- No background listener or new native hooks; at most 64 lines per game session.
I2T_Counterspell_Debug=true
local traceSeen={}
local traceCount=0
local function trace(actor,stage,detail)
 if not I2T_Counterspell_Debug or traceCount>=64 then return end
 local line=tostring(actor).." "..stage.." "..tostring(detail or "")
 if traceSeen[line] then return end
 traceSeen[line]=true;traceCount=traceCount+1
 local f=io.open("I2T_Counterspell.log","a")
 if f then f:write("v4 ",line,"\n");f:close() end
end
function I2T_CounterspellReady(actor)
 actor=actor or IEex_Lua_ActorID
 if not actor or not IEex_IsSprite(actor,false) then return false end
 local info=IEex_FetchSpellInfo(actor,{9})
 for _,spell in ipairs((info[9] or {})[1] or {}) do
  if type(spell.resref)=="string" and spell.resref:upper()=="USCOUNTE" then
   local count=spell.castableCount or 0
   trace(actor,"ability",count)
   return count>0
  end
 end
 trace(actor,"ability","missing")
 return false
end
-- BCS-only Counterspell selection; no listener, hooks or effect interception.
-- Match the original MECOUNTE action set and memorized-spell availability.
local counterActions={[31]=true,[95]=true,[113]=true,[114]=true,[191]=true,[192]=true}
local casterTypes={1,2,3,4,5,6,7,8}
local function availableSpells(actor)
 local available={}
 for casterType,levels in pairs(IEex_FetchSpellInfo(actor,casterTypes)) do
  for level=1,math.min(9,#levels) do
   local row=levels[level]
   for _,spell in ipairs(row[3] or {}) do
    local ready
    if casterType==1 or casterType==6 then ready=(row[2] or 0)>0
    else ready=(spell.castableCount or 0)>0 end
    if ready then available[spell.resref]=true end
   end
  end
 end
 return available
end
local function normalize(res)
 if type(res)~='string' or res=='' then return nil end
 res=res:upper()
 return ex_true_spell[res] or res
end
-- Reservation is scoped to a live casting instance, not merely spell name/timestamp.
-- All decisions run inside existing BCS predicates; no listener or native hook.
local casts={}
local policiesByScript={}
local policiesByActor={}
local serial=0
local lastNow=-1
local leaseTicks=15 -- one second to enter the BCS response; committed attempts persist until cast ends
local function timer(actor,name)
 local value=IEex_GetActorLocal(actor,name or "US_Counterspell") or 0
 if value>=2147483648 then value=value-4294967296 end
 return value
end
local function script(p)
 local name=IEex_ReadLString(p+0x820,8):upper()
 if name=="" or name=="NONE" then return nil end
 return name
end
local function policy(actor,p)
 local own=policiesByActor[actor]
 if own and own.ptr==p then return own end
 return policiesByScript[script(p)]
end
local function visible(source,p,target,tp)
 local see=bit.band(IEex_Call(0x6F2C70,{},p,0),0xFF)
 return IEex_Call(0x727B80,{see},tp,0)~=0 and IEex_Call(0x44DAC0,{0,tp},p,0)~=0
end
local function dist(a,b)
 local x,y=IEex_GetActorLocation(a);local tx,ty=IEex_GetActorLocation(b)
 return ((x-tx)/16)^2+((y-ty)/12)^2
end
local function live(actor,area)
 if not IEex_IsSprite(actor,false) then return nil end
 local p=IEex_GetActorShare(actor)
 if IEex_ReadDword(p+0x12)~=area or IEex_ReadByte(p+0x838,0)~=0 or IEex_ReadSignedWord(p+0x5C0,0)<=0 then return nil end
 return p
end
-- Apply the same immediate-casting eligibility to caller, allied candidates
-- and uncommitted reservations. Movement alone does not disqualify a caster.
local function canStart(actor,p,now)
 if timer(actor,"US_Cast")>now then return false end
 if IEex_ReadSignedWord(p+0x54E8,0)>=0 then return false end
 if counterActions[IEex_ReadWord(p+0x476,0)] then return false end
 return true
end
local function casting(target,tp,now)
 local action=IEex_ReadWord(tp+0x476,0)
 local counter=IEex_ReadSignedWord(tp+0x54E8,0)
 local res=normalize(IEex_GetActorSpellRES(target))
 if not counterActions[action] or counter<0 or not res then casts[target]=nil;return nil end
 local area=IEex_ReadDword(tp+0x12)
 local state=casts[target]
 local start=now-counter
 if not state or state.ptr~=tp or state.area~=area or state.res~=res or state.action~=action
  or counter<state.counter or math.abs(start-state.start)>2 then
  serial=serial+1
  state={ptr=tp,area=area,res=res,action=action,counter=counter,start=start,generation=serial,tried={}}
  casts[target]=state
 end
 state.counter=counter
 return state
end
local function claimed(state,target,tp,now)
 local claim=state.claim
 if not claim then return false end
 local op=live(claim.owner,state.area)
 if op and op==claim.ptr and IEex_CompareActorAllegiances(claim.owner,target)==-1 then
  if timer(claim.owner)>claim.previousTimer then claim.committed=true end
  -- Once its BCS response starts, prevent a second attempt against the same cast.
  if claim.committed then return true end
  if now-claim.tick<leaseTicks and canStart(claim.owner,op,now) and I2T_CounterspellReady(claim.owner)
   and availableSpells(claim.owner)[state.res] and visible(claim.owner,op,target,tp) then return true end
 end
 state.tried[claim.owner]=true
 state.claim=nil
 trace(claim.owner,"reservation-released",tostring(target)..":"..state.generation)
 return false
end
function I2T_MarkCounterspellTarget(spellQueue)
 if spellQueue==nil then spellQueue={} end
 if type(spellQueue)~="table" then return false end
 local allowed={}
 for _,res in ipairs(spellQueue) do res=normalize(res);if res then allowed[res]=true end end
 if next(spellQueue)==nil then allowed=nil elseif not next(allowed) then return false end
 local actor=IEex_Lua_ActorID
 if not actor or not IEex_IsSprite(actor,false) then return false end
 local self=IEex_GetActorShare(actor)
 local area=IEex_ReadDword(self+0x12)
 if area==0 or not live(actor,area) then return false end
 local now=IEex_GetGameTick()
 if now<lastNow then casts={};policiesByActor={} end
 lastNow=now
 local ownPolicy={ptr=self,allowed=allowed}
 policiesByActor[actor]=ownPolicy
 local ownScript=script(self)
 if ownScript then policiesByScript[ownScript]=ownPolicy end
 if timer(actor)>now or not canStart(actor,self,now) or not I2T_CounterspellReady(actor) then return false end
 local ownBook=availableSpells(actor)
 if not next(ownBook) then return false end
 local ids={}
 IEex_IterateIDs(area,0x31,function(id) ids[#ids+1]=id end)
 local bookCache={[actor]=ownBook}
 local readyCache={[actor]=true}
 local function eligible(id,target,tp,state)
  if state.tried[id] or IEex_CompareActorAllegiances(actor,id)~=1
   or IEex_CompareActorAllegiances(id,target)~=-1 then return nil end
  local p=live(id,area)
  if not p or timer(id)>now or not canStart(id,p,now) then return nil end
  local rule=policy(id,p)
  if not rule or (rule.allowed and not rule.allowed[state.res]) then return nil end
  if readyCache[id]==nil then readyCache[id]=I2T_CounterspellReady(id) end
  if not readyCache[id] then return nil end
  if not bookCache[id] then bookCache[id]=availableSpells(id) end
  if not bookCache[id][state.res] or not visible(id,p,target,tp) then return nil end
  -- Idle is not required; casting or US_Cast cooldown is excluded above.
  return p
 end
 local best,bestDistance,bestState
 for _,target in ipairs(ids) do
  if target~=actor and IEex_CompareActorAllegiances(actor,target)==-1 then
   local tp=live(target,area)
   local state=tp and casting(target,tp,now)
   if state and (not allowed or allowed[state.res]) and ownBook[state.res] and not claimed(state,target,tp,now) then
    local winner,winnerDistance,winnerPtr
    for _,id in ipairs(ids) do
     local p=eligible(id,target,tp,state)
     if p then
      local distance=dist(id,target)
      if not winner or distance<winnerDistance or (distance==winnerDistance and id<winner) then
       winner,winnerDistance,winnerPtr=id,distance,p
      end
     end
    end
    if winner==actor and (not best or winnerDistance<bestDistance or (winnerDistance==bestDistance and target<best)) then
     best,bestDistance,bestState=target,winnerDistance,state
    end
   end
  end
 end
 if not best then return false end
 -- Serial Lua predicate evaluation + deterministic election prevents order-based double selection.
 if bestState.claim then return false end
 bestState.claim={owner=actor,ptr=self,tick=now,previousTimer=timer(actor)}
 trace(actor,"reserved",tostring(best)..":"..bestState.res..":cast="..bestState.generation)
 IEex_WriteDword(self+0x34C,best)
 return true
end
