-- Tactics #2: equipped Fortification, evaluated only when damage is resolved.
-- Native weapon damage and its separate sneak packet share the current hit.
-- EXDAMAGE touch attacks decide once before either critical or sneak damage.
if I2TFortification then return end
local F={debug=true,serial=0,hits={},frames={},packets={},packetSlots={},packetNext=1}
I2TFortification=F
local marker='I2TXFORT'
local band,bor=bit.band,bit.bor
local function chance(p)
    -- Cheap identity gate: do not scan effects on unrelated creatures.
    local name=IEex_ReadLString(p+0x554,32):lower()
    if name~='iyachtu_xvim' and name~='iytxvm' then return 0 end
    local n=0
    IEex_IterateActorEffects(IEex_GetActorIDShare(p),function(e)
        if IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==224
            and IEex_ReadLString(e+0x30,8)==marker then
            n=math.max(n,IEex_ReadDword(e+0x1C))
        end
    end)
    return math.min(n,100)
end
local function message(sprite,text)
    local name=IEex_GetActorName(IEex_GetActorIDShare(sprite))
    -- Exactly the native body/name colors used by Patch #48 DR feedback.
    local bodyColor=0x00BED7D7
    local index=IEex_ReadByte(sprite+0x5CA,0)
    local nameColor=IEex_ReadDword(0x85E8D8+index*4)
    IEex_RunWithStackManager({
        {name='textChars',struct='string',constructor={luaArgs={text}}},
        {name='nameChars',struct='string',constructor={luaArgs={name}}},
        {name='textCString',struct='CString',constructor={variant='fromString',args={'textChars'}}},
        {name='nameCString',struct='CString',constructor={variant='fromString',args={'nameChars'}}},
    },function(manager)
        IEex_Call(0x692290,{0,-1,bodyColor,nameColor,manager:getAddress('textCString'),
            manager:getAddress('nameCString')},IEex_GetEngineWorld(),0)
    end)
end
local function log(c,kind,detail)
    if not F.debug then return end
    local msg=string.format('[I2T Fortification #%d] %s -> %s; %s; d100=%d / %d%%; %s%s',
        c.id,IEex_GetActorName(c.source),IEex_GetActorName(c.target),kind,
        c.roll,c.chance,c.negated and 'NEGATED' or 'PASSED',detail and '; '..detail or '')
    print(msg)
    local body=string.format('Fortification #%d: %s; %s; d100=%d / %d%%; %s%s',
        c.id,IEex_GetActorName(c.source),kind,c.roll,c.chance,
        c.negated and 'NEGATED' or 'PASSED',detail and '; '..detail or '')
    message(IEex_GetActorShare(c.target),body)
end
local function key(s,t) return tostring(s)..':'..tostring(t) end
local function roll(s,t,n,weapon)
    F.serial=F.serial+1
    local c={id=F.serial,source=s,target=t,chance=n,roll=math.random(100),
        tick=IEex_GetGameTick(),weapon=weapon}
    c.negated=c.roll<=n
    return c
end
local function frame(s,t)
    local c=F.frames[#F.frames]
    if c and c.source==s and c.target==t then return c end
end
local function multiplier(e)
    local weapon=IEex_ReadLString(e+0x6C,8):upper()
    local w=IEex_DemandRes(weapon,'ITM')
    local m=2
    if w:isValid() then
        local info=ex_item_type_critical[IEex_ReadWord(w:getData()+0x1C,0)]
        if info then m=info[2] end
    end
    w:free()
    return m,weapon
end

-- Wrap EXEFFMOD itself: pairs() ordering of other screen hooks is irrelevant.
local originalScreen=assert(IEex_ScreenEffectsGlobalFunctions.EXEFFMOD)
IEex_AddScreenEffectsGlobal('EXEFFMOD',function(e,p)
    if IEex_ReadDword(e+0xC)==12 and IEex_ReadLString(e+0x90,8)=='IEEX_DAM' then
        local s,t=IEex_ReadDword(e+0x10C),IEex_GetActorIDShare(p)
        if not frame(s,t) then
            local n=chance(p)
            if n>0 then
                local m,weapon=multiplier(e)
                -- The engine may screen one effect again; use its generated ID.
                local token=IEex_ReadDword(e+0xD0)
                local k=key(s,t)
                local c=F.hits[k]
                if not c or c.effect~=e or c.token~=token or c.tick~=IEex_GetGameTick() then
                    c=roll(s,t,n,weapon);c.effect=e;c.token=token;F.hits[k]=c
                end
                local flags=IEex_ReadDword(e+0x5C)
                if band(flags,0x10000)~=0 and not c.criticalSeen then
                    c.criticalSeen=true
                    local before=IEex_ReadDword(e+0x18)
                    if c.negated then
                        IEex_WriteDword(e+0x18,math.floor(before/m))
                        IEex_WriteDword(e+0x5C,band(flags,0xFFFEFFFF))
                    end
                    log(c,'weapon critical',string.format('damage before modifiers %d -> %d (x%d)',
                        before,IEex_ReadDword(e+0x18),m))
                end
            end
        end
    end
    return originalScreen(e,p)
end)

local originalDamage=assert(EXDAMAGE)
EXDAMAGE=function(e,p)
    local n=chance(p)
    if n==0 then return originalDamage(e,p) end
    local s,t=IEex_ReadDword(e+0x10C),IEex_GetActorIDShare(p)
    local saves=IEex_ReadDword(e+0x3C)
    local flagsA,flagsB=IEex_ReadDword(e+0xCC),IEex_ReadDword(e+0xD4)
    local flags=bor(flagsA,flagsB)
    local multiple=IEex_ReadDword(e+0x60)
    local critical=multiple>1 or band(flags,0x8000)~=0
    local sneak=band(saves,0x880000)~=0 and IEex_IsSprite(s,true)
        and (IEex_GetActorStat(s,104)>0 or IEex_GetActorSpellState(s,192))
    if not critical and not sneak then return originalDamage(e,p) end
    local pureSneak=band(saves,0x1000000)~=0
    local token=IEex_ReadDword(e+0xD0)
    local cached=F.packets[e]
    local c=cached and cached.token==token and cached.tick==IEex_GetGameTick() and cached.context or nil
    if not c and pureSneak then
        local previous=F.hits[key(s,t)]
        local parent=IEex_ReadLString(e+0x90,8):upper()
        if previous and previous.tick==IEex_GetGameTick() and previous.weapon==parent
            and not previous.sneakSeen then c=previous end
    end
    if not c then c=roll(s,t,n,IEex_ReadLString(e+0x90,8)) end
    if not cached or cached.context~=c then
        local slot=F.packetNext
        local old=F.packetSlots[slot]
        if old and F.packets[old.effect]==old then F.packets[old.effect]=nil end
        local entry={effect=e,token=token,tick=IEex_GetGameTick(),context=c}
        F.packets[e]=entry;F.packetSlots[slot]=entry;F.packetNext=slot%128+1
    end
    if pureSneak then c.sneakSeen=true end
    if not cached or cached.context~=c then
        if critical then log(c,'touch / extended critical') end
        if sneak then log(c,pureSneak and 'sneak damage packet' or 'extended sneak component') end
    end
    if c.negated and pureSneak then
        -- This packet contains no ordinary weapon damage. Suppress the whole
        -- packet, including constant bonuses and sneak-only secondary effects.
        IEex_WriteDword(e+0x110,1)
        return
    end
    if c.negated then
        IEex_WriteDword(e+0x60,0)
        IEex_WriteDword(e+0xCC,band(flagsA,0xFFFF7FFF))
        IEex_WriteDword(e+0xD4,band(flagsB,0xFFFF7FFF))
        IEex_WriteDword(e+0x3C,band(saves,0xFF77FFFF))
    end
    -- Generated opcode12 children have already had their critical/sneak handled.
    F.frames[#F.frames+1]=c
    local ok,result=pcall(originalDamage,e,p)
    F.frames[#F.frames]=nil
    IEex_WriteDword(e+0x60,multiple)
    IEex_WriteDword(e+0xCC,flagsA);IEex_WriteDword(e+0xD4,flagsB)
    IEex_WriteDword(e+0x3C,saves)
    if not ok then error(result) end
    return result
end
print('Tactics: Xvim Fortification enabled (Normal Moderate 50%, HoF Heavy 75%); debug log ON.')
