-- Contingency / Chain Contingency. Persistent data lives in CRE locals, not Lua caches.
-- Companion selection follows IWD2EE MESPLSEQ: cancel the cast command,
-- consume one matching spell use with EXMODMEM, and store immediately.
local setupWindow=12*15 -- Two rounds of game time.
local duration=8*4500 -- Game hours: 4500 ticks, rather than 3600 real seconds.
local spells={ [1]="I2TCN1",[3]="I2TCN3" }
-- Keep the deprecated innate row only to preserve existing save indices.
local choices={"I2TCHIT","I2TCSEE","I2TCH50","I2TCH25","I2TCHELP","I2TCDISP","I2TCCAN"}
local legacyChoices={"I2TCCE","I2TCCC","I2TCCH","I2TCARM"}
ex_listspll["I2TCN1"]={0,0,0,0,0,6,6}
ex_listspll["I2TCN3"]={0,0,0,0,0,9,9}
local busy,lastTick={},{}
local function registeredSprite(p,actor)
    if not actor or actor==-1 or actor==4294967295 or IEex_ReadDword(p+0x12)==0 then return false end
    local objectTable=IEex_ReadDword(IEex_GetGameData()+0x374C)
    if objectTable==0 then return false end
    local entry=objectTable+(math.floor(actor/65536)%32768)*12
    return IEex_ReadWord(entry+6,0)==actor%65536 and IEex_ReadDword(entry+8)==p
end
local function actorOrSelf(actor) return actor or IEex_Lua_ActorID end
local function get(actor,key)
    local p=IEex_GetActorShare(actor)
    if p<=0 then return 0 end
    local hash=IEex_ReadDword(p+0x72B2)
    if hash==0 then return 0 end
    return IEex_GetVariable(hash,key) or 0
end
local function put(actor,key,value) IEex_SetActorLocal(actor,key,value) end
local function key(bank,suffix) return "I2TC"..bank..suffix end
local function signed(n) return n>=2147483648 and n-4294967296 or n end
local function encode(s)
    local a,b=0,0
    for i=1,4 do a=a+(s:byte(i) or 0)*256^(i-1);b=b+(s:byte(i+4) or 0)*256^(i-1) end
    return signed(a),signed(b)
end
local function decode(a,b)
    local out={}
    for _,v in ipairs({a%4294967296,b%4294967296}) do
        for i=1,4 do local c=v%256;if c~=0 then out[#out+1]=string.char(c) end;v=math.floor(v/256) end
    end
    return table.concat(out)
end
local function load(actor,bank)
    local mode=get(actor,key(bank,"M"));if mode==0 then return nil end
    local r={deadline=get(actor,key(bank,"T")),hit=get(actor,key(bank,"H")),marker=get(actor,key(bank,"D")),kind=bank,mode=mode,condition=get(actor,key(bank,"C")),expires=get(actor,key(bank,"E")),generation=get(actor,key(bank,"G")),slots={}}
    for i=1,get(actor,key(bank,"N")) do
        local p=key(bank,"S"..i)
        r.slots[i]={res=decode(get(actor,p.."A"),get(actor,p.."B")),caster=get(actor,p.."L"),penetration=get(actor,p.."P")}
    end
    return r
end
local function save(actor,r)
    local bank=r.kind
    -- Commit mode last; callbacks cannot observe a partially written armed bank.
    put(actor,key(bank,"M"),0)
    put(actor,key(bank,"G"),r.generation or (get(actor,key(bank,"G"))+1));put(actor,key(bank,"C"),r.condition);put(actor,key(bank,"E"),r.expires);put(actor,key(bank,"N"),#r.slots)
    for i,slot in ipairs(r.slots) do
        local p=key(bank,"S"..i);local a,b=encode(slot.res)
        put(actor,p.."A",a);put(actor,p.."B",b);put(actor,p.."L",slot.caster);put(actor,p.."P",slot.penetration)
    end
    put(actor,key(bank,"T"),r.deadline or 0);put(actor,key(bank,"H"),r.hit or 0);put(actor,key(bank,"D"),r.marker or 0)
    put(actor,"I2TCHIT",get(actor,"I2TCHIT"))
    put(actor,key(bank,"M"),r.mode)
    put(actor,"I2TCACT",1)
end
local function markerResource(bank) return "I2TCMK"..bank end
local function removeMarker(actor,bank)
    IEex_ApplyEffectToActor(actor,{opcode=254,target=2,timing=1,resource=markerResource(bank),source_id=actor,resist_dispel=2})
end
local metadata
local function arm(actor,r)
    r.mode=3;r.deadline=0;r.hit=get(actor,"I2TCHIT");r.marker=r.condition==6 and 1 or 0
    save(actor,r)
    removeMarker(actor,r.kind)
    if r.marker==1 then
        local level=metadata(actor)
        IEex_ApplyEffectToActor(actor,{opcode=206,target=2,timing=0,duration=math.max(1,math.ceil((r.expires-IEex_GetGameTick())/15)),
            resource=markerResource(r.kind),parent_resource=markerResource(r.kind),casterlvl=level,source_id=actor,resist_dispel=1})
    end
end
local function clear(actor,bank)
    put(actor,key(bank,"M"),0)
    removeMarker(actor,bank)
    if get(actor,"I2TCEDIT")==bank then put(actor,"I2TCEDIT",0) end
    if get(actor,key(1,"M"))==0 and get(actor,key(3,"M"))==0 then put(actor,"I2TCACT",0) end
end
local function message(actor,text)
    if I2TSVMSG then I2TSVMSG(text,actor) end
end
local function storedMessage(actor,res,kind)
    local name=kind==3 and "Chain Contingency" or "Contingency"
    message(actor,IEex_FetchString(IEex_GetSpellNameRef(res)).." has been stored in "..name)
end
local function innate(actor,res,wanted)
    local info=IEex_FetchSpellInfo(actor,{9});local memorized,castable=0,0
    for _,e in ipairs((info[9] and info[9][1]) or {}) do
        if e.resref==res then memorized=e.memorizedCount;castable=e.castableCount;break end
    end
    if memorized~=wanted or castable~=wanted then IEex_AlterSpellInfo(actor,9,1,res,wanted-memorized,wanted-castable) end
end
local function refresh(actor)
    if not IEex_IsPartyMember(actor) then return end
    local r=load(actor,get(actor,"I2TCEDIT"))
    for i,res in ipairs(choices) do
        local wanted=r and ((i<=6 and r.mode==1) or (i==7 and r.mode<3))
        innate(actor,res,wanted and 1 or 0)
    end
    for _,res in ipairs(legacyChoices) do innate(actor,res,0) end
end
metadata=function(actor)
    local p=IEex_GetActorShare(actor);local class=IEex_ReadByte(p+0x530,0)
    if class~=2 and class~=3 and class~=4 and class~=7 and class~=8 and class~=10 and class~=11 then
        class=IEex_GetActorStat(actor,105)>IEex_GetActorStat(actor,106) and 10 or 11
    end
    local level=IEex_GetActorStat(actor,95+class)
    if class==2 or class==10 or class==11 then level=level+IEex_GetActorStat(actor,79) else level=level+IEex_GetActorStat(actor,80) end
    return math.max(1,math.min(255,level))+class*256,2*IEex_GetActorStat(actor,223)
end
local excluded={I2TCHIT=true,I2TCSEE=true,I2TCH50=true,I2TCH25=true,I2TCHELP=true,I2TCDISP=true,I2TCN1=true,I2TCN3=true,I2TCCE=true,I2TCCC=true,I2TCCH=true,I2TCARM=true,I2TCCAN=true}
local function eligible(actor,res,bank,selfTarget)
    if excluded[res] then return false,"Cannot store Contingency or its selection abilities" end
    local wrapper=IEex_DemandRes(res,"SPL")
    if not wrapper:isValid() then wrapper:free();return false,"Spell resource not found" end
    local p=wrapper:getData();local typ=IEex_ReadWord(p+0x1C,0);local level=IEex_ReadDword(p+0x34)
    local class=IEex_ReadByte(IEex_GetActorShare(actor)+0x530,0)
    local classLevel=IEex_GetClassSpellLevel(actor,class,res)
    if classLevel>0 then level=classLevel end
    local ho=IEex_ReadDword(p+0x64);local n=IEex_ReadWord(p+0x68,0)
    local personal=false
    for i=0,n-1 do
        local target=IEex_ReadByte(p+ho+i*40+0xC,0)
        if target==5 or (target==1 and selfTarget) then personal=true end
    end
    wrapper:free()
    if typ~=1 and typ~=2 then return false,"Only normal spells can be stored" end
    if level<1 or level>(bank==1 and 6 or 9) then return false,"Spell exceeds the contingency's level limit" end
    if not personal then return false,"The companion spell must target the caster" end
    return true
end
function I2TC_Begin(kind,actor)
    actor=actorOrSelf(actor);if (kind~=1 and kind~=3) or not actor or not IEex_IsSprite(actor,false) then return false end
    local editing=get(actor,"I2TCEDIT")
    if editing~=0 and editing~=kind then clear(actor,editing) end
    removeMarker(actor,kind)
    save(actor,{deadline=IEex_GetGameTick()+setupWindow,kind=kind,mode=1,condition=0,expires=IEex_GetGameTick()+duration,slots={}})
    put(actor,"I2TCEDIT",kind);refresh(actor)
    return true
end
function I2TC_Choose(condition,actor)
    actor=actorOrSelf(actor);if not actor or condition<1 or condition>6 then return false end
    local r=load(actor,get(actor,"I2TCEDIT"));if not r or r.mode~=1 then return false end
    if r.deadline>0 and IEex_GetGameTick()>=r.deadline then I2TC_Cancel(actor);return false end
    r.condition=condition;r.mode=2;r.deadline=IEex_GetGameTick()+setupWindow;save(actor,r);refresh(actor);return true
end
function I2TC_Finish(actor)
    actor=actorOrSelf(actor);if not actor then return false end
    local r=load(actor,get(actor,"I2TCEDIT"))
    if not r or r.mode~=2 or #r.slots<r.kind then refresh(actor);return false end
    arm(actor,r);put(actor,"I2TCEDIT",0);refresh(actor)
    return true
end
function I2TC_Cancel(actor)
    actor=actorOrSelf(actor);if not actor then return false end
    local bank=get(actor,"I2TCEDIT");if bank==0 then return false end
    clear(actor,bank);refresh(actor);return true
end
function I2TC_Recording(kind,actor)
    actor=actorOrSelf(actor);if not actor then return false end
    local r=load(actor,kind or get(actor,"I2TCEDIT"))
    return r~=nil and r.mode==2 and IEex_GetGameTick()<r.expires and (r.deadline==0 or IEex_GetGameTick()<r.deadline)
end
local function store(actor,a,caster,penetration)
    local r=load(actor,a.bank)
    if not r or r.mode~=2 or (r.expires~=a.expires or r.generation~=a.generation) or IEex_GetGameTick()>=r.expires then return false end
    r.slots[#r.slots+1]={res=a.res,caster=caster,penetration=penetration}
    r.deadline=IEex_GetGameTick()+setupWindow
    save(actor,r)
    storedMessage(actor,a.res,r.kind)
    if #r.slots>=r.kind then I2TC_Finish(actor) else refresh(actor) end
    return true
end
function I2TCACT(actionData,p)
    local actor=IEex_GetActorIDShare(p);local action=IEex_GetActionID(actionData)
    if action==0 or not registeredSprite(p,actor) or busy[actor] then return end
    local hash=IEex_ReadDword(p+0x72B2)
    if hash==0 or IEex_GetVariable(hash,"I2TCACT")==0 then return end
    if action~=31 and action~=113 and action~=181 and action~=191 then return end
    local r=load(actor,get(actor,"I2TCEDIT"));if not r or r.mode~=2 then return end
    local res=string.upper(IEex_GetActorSpellRES(actor));if excluded[res] then return end
    local target=IEex_GetActionObjectID(actionData)
    local okay,reason=eligible(actor,res,r.kind,target==actor)
    if not okay then IEex_SetActionID(actionData,0);message(actor,reason);return end
    -- Explicitly reject a personal spell directed at somebody else.
    local w=IEex_DemandRes(res,"SPL");local d=w:getData();local h=IEex_ReadDword(d+0x64)
    local selfOnly=IEex_ReadByte(d+h+0xC,0)==5;w:free()
    if not selfOnly and target~=actor then IEex_SetActionID(actionData,0);message(actor,"The companion spell must target the caster");return end
    if r.deadline>0 and IEex_GetGameTick()>=r.deadline then IEex_SetActionID(actionData,0);I2TC_Cancel(actor);return end
    local caster,penetration=metadata(actor)
    local class=math.floor(caster/256)
    local classLevel=IEex_ReadByte(p+0x534,0)
    if classLevel<=0 then classLevel=IEex_GetClassSpellLevel(actor,class,res) end
    if classLevel<1 or classLevel>(r.kind==1 and 6 or 9) then
        IEex_SetActionID(actionData,0);message(actor,"Spell exceeds the contingency's level limit");return
    end
    -- Match native Spell Sequencer: no cast animation, projectile, aura reset,
    -- or MEONCAST/metamagic bookkeeping. Only the selected use is consumed.
    IEex_SetActionID(actionData,0)
    busy[actor]=true
    local success,err=pcall(function()
        IEex_ApplyEffectToActor(actor,{opcode=500,target=2,timing=0,duration=0,
            parameter1=-1,parameter2=classLevel,special=classLevel,savingthrow=0x2000000,
            resource="EXMODMEM",vvcresource=res,parent_resource=spells[r.kind],
            casterlvl=caster,source_id=actor})
        assert(store(actor,{res=res,bank=r.kind,expires=r.expires,generation=r.generation},caster,penetration),
            "Contingency selection expired before it could be stored")
    end)
    busy[actor]=nil
    if not success then error(err) end
end
IEex_AddActionHookGlobal("I2TCACT")
-- Triggered companions still bypass ordinary cast/metamagic bookkeeping.
IEex_AddScreenEffectsGlobal("I2TCGLOB",function(e,p)
    local actor=IEex_GetActorIDShare(p)
    if busy[actor] and IEex_ReadDword(e+0x10C)==actor and IEex_ReadDword(e+0xC)==500 then
        local fn=IEex_ReadLString(e+0x2C,8)
        if fn=="EXMETALV" or fn=="MEONCAST" then return true end
    end
end)
local function visibleEnemy(actor,p)
    local area=IEex_ReadDword(p+0x12);if area<=0 then return false end
    local see=bit.band(IEex_Call(0x6F2C70,{},p,0),0xFF)
    local found=false
    IEex_IterateIDs(area,0x31,function(id)
        if found or id==actor or not IEex_IsSprite(id,false) or IEex_CompareActorAllegiances(actor,id)~=-1 then return end
        local target=IEex_GetActorShare(id)
        if bit.band(bit.bor(IEex_ReadDword(target+0x5BC),IEex_ReadDword(target+0x920)),0xFC0)~=0 then return end
        if IEex_Call(0x727B80,{see},target,0)~=0 and IEex_Call(0x44DAC0,{0,target},p,0)~=0 then found=true end
    end)
    return found
end
local function condition(actor,p,c,r)
    if c==1 then return visibleEnemy(actor,p) end
    if c==2 then
        return IEex_GetActorState(actor,0x8010202D) or IEex_GetActorStat(actor,58)>0
    end
    if c==3 then
        local hp,max=IEex_GetActorStat(actor,200),IEex_GetActorStat(actor,1)
        return hp>0 and max>0 and hp*2<max
    end
    if c==4 then return get(actor,"I2TCHIT")~=r.hit end
    if c==5 then
        local hp,max=IEex_GetActorStat(actor,200),IEex_GetActorStat(actor,1)
        return hp>0 and max>0 and hp*4<max
    end
    if c==6 and r.marker==1 then
        local found=false
        IEex_IterateActorEffects(actor,function(e)
            if IEex_ReadDword(e+0x10)==206 and IEex_ReadLString(e+0x94,8)==markerResource(r.kind)
                and IEex_ReadDword(e+0x114)==0 then found=true end
        end)
        return not found
    end
    return false
end
function I2TC_Update(p)
    if IEex_GetCurrentThreadName()~="Async" or not p or p<=0 then return end
    local actor=IEex_GetActorIDShare(p)
    -- Level-up uses temporary creature copies with the same ID. Never resolve
    -- that ID or inspect another creature's locals while handling a copy.
    if not registeredSprite(p,actor) then return end
    local hash=IEex_ReadDword(p+0x72B2)
    if hash==0 or IEex_GetVariable(hash,"I2TCACT")==0 then return end
    local now=IEex_GetGameTick()
    if lastTick[actor]==now or busy[actor] then return end
    lastTick[actor]=now
    for _,bank in ipairs({1,3}) do
        local r=load(actor,bank)
        if r then
            if r.mode==1 and r.deadline==0 then r.deadline=now+setupWindow;save(actor,r) end
            -- Older saves may contain a zero deadline from the former cast-
            -- completion recording mode. Resume their two-round idle window.
            if r.mode==2 and r.deadline==0 then r.deadline=now+setupWindow;save(actor,r) end
            if IEex_GetActorState(actor,0xFC0) or now>=r.expires or (r.mode<3 and r.deadline>0 and now>=r.deadline) then clear(actor,bank);refresh(actor)
            elseif r.mode==3 and condition(actor,p,r.condition,r) then
                -- Consume before releasing, including nested effects and both banks.
                clear(actor,bank);refresh(actor);busy[actor]=true
                message(actor,bank==1 and "Contingency triggered" or "Chain Contingency triggered")
                local okay,err=pcall(function()
                    for _,slot in ipairs(r.slots) do
                        IEex_ApplyEffectToActor(actor,{opcode=402,target=2,timing=1,resource=slot.res,
                            parent_resource=slot.res,casterlvl=slot.caster,spell_penetration=slot.penetration,
                            source_id=actor,source_target=actor,source_x=IEex_ReadDword(p+6),source_y=IEex_ReadDword(p+10),
                            target_x=IEex_ReadDword(p+6),target_y=IEex_ReadDword(p+10),resist_dispel=2})
                    end
                end)
                busy[actor]=nil;if not okay then error(err) end
            end
        end
    end
end
local oldUpdate=IEex_ExtraAttacks
function IEex_ExtraAttacks(p) I2TC_Update(p);return oldUpdate(p) end
function I2TCBEG(e,p) IEex_WriteDword(e+0x110,1);if not IEex_CheckForEffectRepeat(e,p) then I2TC_Begin(IEex_ReadDword(e+0x18),IEex_GetActorIDShare(p)) end end
function I2TCSEL(e,p) IEex_WriteDword(e+0x110,1);if not IEex_CheckForEffectRepeat(e,p) then I2TC_Choose(IEex_ReadDword(e+0x18),IEex_GetActorIDShare(p)) end end
function I2TCFIN(e,p) IEex_WriteDword(e+0x110,1);if not IEex_CheckForEffectRepeat(e,p) then I2TC_Finish(IEex_GetActorIDShare(p)) end end
function I2TCDEL(e,p) IEex_WriteDword(e+0x110,1);if not IEex_CheckForEffectRepeat(e,p) then I2TC_Cancel(IEex_GetActorIDShare(p)) end end
-- Enemy prebuff entry point. Like existing scripted prebuffs, consumes no slots.
-- Validate the entire plan first, then install it atomically. No changes to NPC scripts here.
function I2TC_Setup(kind,trigger,list,actor)
    actor=actorOrSelf(actor)
    if not actor or not IEex_IsSprite(actor,false) or (kind~=1 and kind~=3) or trigger<1 or trigger>6 or #list<1 or #list>kind then return false end
    for _,res in ipairs(list) do local okay=eligible(actor,string.upper(res),kind,true);if not okay then return false end end
    local caster,pen=metadata(actor);local slots={}
    for _,res in ipairs(list) do slots[#slots+1]={res=string.upper(res),caster=caster,penetration=pen} end
    arm(actor,{kind=kind,mode=3,condition=trigger,expires=IEex_GetGameTick()+duration,slots=slots})
    if get(actor,"I2TCEDIT")==kind then put(actor,"I2TCEDIT",0) end
    refresh(actor)
    for _,slot in ipairs(slots) do storedMessage(actor,slot.res,kind) end
    return true
end
-- Explicit testing helper; never called automatically and never changes class levels.
function I2TC_TestGive(actor)
    actor=actorOrSelf(actor)
    if not actor or not IEex_IsPartyMember(actor) then return false end
    local level=math.max(IEex_GetActorStat(actor,105),IEex_GetActorStat(actor,106))
    if level<11 then return false end
    local typ=IEex_GetActorStat(actor,105)>IEex_GetActorStat(actor,106) and 6 or 7
    IEex_SetSpellInfo(actor,typ,6,spells[1],1,1)
    if level>=17 then IEex_SetSpellInfo(actor,typ,9,spells[3],1,1) end
    return true
end

-- Observe native HitBy events, rather than attempted attacks or HP changes.
-- Only update an existing local through this raw sprite; never resolve actor shares here.
function I2TC_OnTrigger(p,t)
    if IEex_ReadWord(t,0)~=0x20 or IEex_ReadByte(p+4,0)~=0x31 then return end
    local actor=IEex_GetActorIDShare(p)
    if not registeredSprite(p,actor) then return end
    local hash=IEex_ReadDword(p+0x72B2)
    if hash==0 or IEex_GetVariable(hash,"I2TCACT")==0 then return end
    local v=IEex_GetCVariable(hash,"I2TCHIT")
    if v~=0 then IEex_WriteDword(v+0x28,(IEex_ReadDword(v+0x28)+1)%2147483647) end
end
if IEex_AbsoluteOnce then IEex_AbsoluteOnce("I2TC_HitTrigger",function()
    if IEex_Vanilla then return end
    local site=0x50A43B
    local bytes={0x66,0x8B,0x07,0x66,0x89,0x06}
    for i,b in ipairs(bytes) do
        if IEex_ReadByte(site+i-1,0)~=b then error("Contingency Hit: unexpected SetTrigger instructions") end
    end
    IEex_DisableCodeProtection()
    IEex_HookRestore(site,0,#bytes,IEex_FlattenTable({[[
        !push(eax)
        !push_registers_iwd2
    ]],IEex_GenLuaCall("I2TC_OnTrigger",{["args"]={{"!push(ebx)"},{"!push(edi)"}}}),[[
        @call_error
        !pop_registers_iwd2
        !pop(eax)
    ]]}))
    IEex_EnableCodeProtection()
end) end
