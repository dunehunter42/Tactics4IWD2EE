-- Scoped lifetime corrections; keep native weapon creation and ranger dual wield.
I2PCWSpells = {
    SPPR110={5,1}, SPPR206={5,1}, SPPR213={10,1}, SPPR428={5,1},
    SPPR524={0,1}, SPWI525={0,1}, SPWI610={0,1}, SPWI704={0,1},
    SPWI907={0,1}, USIW907={0,1}, USIP251={10,1}, USIP428={5,1},
    USIP752={0,1}, SPIN113={0,1},
    SPPR318={10,0}, SPIN215={20,0}, SPIN205={10,0}, SPPR420={30,0},
    SPPR606={10,0}, SPWI221={10,0}, SPWI521={20,0},
    SPWI618={5,0}, USPR351={30,0},
}
local aliases={USIW907="SPWI907",USIP251="SPPR213",USIP428="SPPR428",
    SPIN113="SPPR213"}
local castingClasses={2,3,4,7,8,10,11}

local function spellClass(source,spell)
    local bestClass,bestLevel=0,0
    for _,candidate in ipairs(castingClasses) do
        local n=IEex_GetActorStat(source,95+candidate)
        if n>0 and IEex_GetClassSpellLevel(source,candidate,(ex_source_spell and ex_source_spell[spell]) or aliases[spell] or spell)>0 then
            if candidate==7 or candidate==8 then n=math.max(1,math.floor(n/2)) end
            if n>bestLevel then bestClass,bestLevel=candidate,n end
        end
    end
    return bestClass,bestLevel
end

-- Set only a missing/impossible class on these scripted no-decrement casts.
-- This lets the engine choose the correct ability tier before effects exist.
function I2PCWAction(action,s)
    local id=IEex_GetActionID(action)
    if id~=191 and id~=192 then return end
    local source=IEex_GetActorIDShare(s)
    local spell=IEex_GetActorSpellRES(source)
    if not I2PCWSpells[spell] then return end
    local class=IEex_ReadByte(s+0x530,0)
    if class>0 and class<=11 and IEex_GetActorStat(source,95+class)>0 then return end
    local chosen=spellClass(source,spell)
    if chosen>0 then IEex_WriteByte(s+0x530,chosen) end
end
IEex_AddActionHookGlobal("I2PCWAction")

function I2PCWLog(message)
    local f=io.open("I2PCWEP-debug.log","a")
    if f then f:write(tostring(IEex_GetGameTick()).." "..message.."\n");f:close() end
end

-- Keep explicit item/innate caster levels and genuine multiclass spell choices.
-- Recover only an impossible class tag, using this spell's class/domain lists.
function I2PCWLevel(effectData, spell)
    local level=math.max(1,IEex_ReadByte(effectData+0xC4,0))
    local class=IEex_ReadByte(effectData+0xC5,0)
    local source=IEex_ReadDword(effectData+0x10C)
    if class==0 or not IEex_IsSprite(source,true) then return level,class,false end
    if class<=11 and IEex_GetActorStat(source,95+class)>0 then return level,class,false end
    local bestClass,bestLevel=spellClass(source,spell)
    if bestClass==0 then return level,class,false end
    return bestLevel,bestClass,true
end

local weaponCallbacks={I2EPCWEP=true,MERNWEAP=true,MEMOONBL=true,MECRWEAP=true,MEOFFANI=true}
function I2PCWNormalize(e,s)
    local spell=IEex_ReadLString(e+0x90,8)
    local formula=I2PCWSpells[spell]
    if not formula then return end
    -- A weapon already created from our callback has its final expiry duration.
    if bit.band(IEex_ReadDword(e+0xD4),0x2000000)~=0 then return end
    local opcode=IEex_ReadDword(e+0xC)
    local resource=IEex_ReadLString(e+0x2C,8)
    local timing=IEex_ReadDword(e+0x20)
    if timing~=0 and timing~=3 and timing~=4 then return end
    if opcode~=111 and opcode~=174 and not(opcode==500 and weaponCallbacks[resource]) then return end
    local level,class,corrected=I2PCWLevel(e,spell)
    if corrected then
        IEex_WriteByte(e+0xC4,level)
        IEex_WriteByte(e+0xC5,class)
        I2PCWLog(spell.." recovered caster level="..level.." class="..class)
    end
    IEex_WriteDword(e+0x24,7*(formula[1]+formula[2]*level))
end

-- Normalize before IWD2EE applies Extend Spell and duration modifiers, once.
local nativeModifiers=IEex_ScreenEffectsGlobalFunctions.EXEFFMOD
assert(nativeModifiers,"IWD2EE effect modifiers are required")
IEex_ScreenEffectsGlobalFunctions.EXEFFMOD=function(e,s)
    I2PCWNormalize(e,s)
    return nativeModifiers(e,s)
end

-- These four spells need an explicit native item-expiry effect. Its duration is
-- the already normalized, modifier-adjusted duration, not a second calculation.
function I2EPCWEP(e,s)
    IEex_WriteDword(e+0x110,1)
    if IEex_CheckForEffectRepeat(e,s) then return end
    local actor=IEex_GetActorIDShare(s)
    local item=IEex_ReadLString(e+0x18,8)
    local formula=IEex_ReadDword(e+0x44)
    local timing=IEex_ReadDword(e+0x20)
    local duration=IEex_ReadDword(e+0x24)
    if timing==4096 then duration=math.max(1,math.floor((duration-IEex_ReadDword(e+0x68))/15)) end
    local parent=IEex_ReadLString(e+0x90,8)
    IEex_ApplyEffectToActor(actor,{
        opcode=111,target=2,power=IEex_ReadDword(e+0x14),timing=0,duration=duration,
        parameter1=bit.band(bit.rshift(formula,16),0xFF),resource=item,
        resist_dispel=IEex_ReadDword(e+0x58),parent_resource=parent,
        casterlvl=IEex_ReadDword(e+0xC4),
        internal_flags=0x2000000, -- do not apply duration modifiers twice
        source_id=IEex_ReadDword(e+0x10C),
    })
    I2PCWLog(parent.." create item="..item.." duration="..duration
        .." selected="..IEex_GetEquippedWeaponRES(actor))
end

-- Retain narrow diagnostics for the previously intermittent failed Black Blade.
for key,filter in pairs(IEex_ScreenEffectsGlobalFunctions) do
    local name,original=key,filter
    IEex_ScreenEffectsGlobalFunctions[name]=function(e,s)
        local blocked=original(e,s)
        if blocked then
            local parent=IEex_ReadLString(e+0x90,8)
            if parent=="SPWI907" or parent=="USIW907" then
                I2PCWLog(parent.." blocked by "..name)
            end
        end
        return blocked
    end
end
