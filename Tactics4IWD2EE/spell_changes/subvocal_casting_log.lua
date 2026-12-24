-- Record the cast command: MEONCAST can run after the native action becomes 0.
-- The shared bridge also works across IEex's Lua states.
function I2TSVACT(actionData, creatureData)
    local action=IEex_GetActionID(actionData)
    if action==0 then return end
    local actor=IEex_GetActorIDShare(creatureData)
    local spell=""
    if IEex_IsActionIDSpellCast(action) then
        spell=IEex_GetActorSpellRES(actor)
    end
    IEex_Helper_SetBridge("I2T_SilenceCast",actor,"spell",spell)
end
IEex_AddActionHookGlobal("I2TSVACT")

-- Opcode 48 is also used by Greater Restoration; its native flag alone is not proof of Vocalize.
local function hasVocalize(actor)
    local found=false
    local now=IEex_GetGameTick()
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)==48
            and IEex_ReadLString(e+0x94,8)=="SPWI219"
            and IEex_ReadDword(e+0x114)==0 then
            local timing=IEex_ReadDword(e+0x24)
            local duration=IEex_ReadDword(e+0x28)
            if (timing==4096 and duration>now) or (timing==0 and duration>0) then
                found=true
            end
        end
    end)
    return found
end

-- Called after MEONCAST's existing repeat guard; changes no casting rules.
function I2TSVOC(effectData, creatureData)
    local actor=IEex_GetActorIDShare(creatureData)
    local recorded=IEex_Helper_GetBridge("I2T_SilenceCast",actor,"spell")
    -- Consume even when no message is needed, so later effects cannot reuse it.
    IEex_Helper_SetBridge("I2T_SilenceCast",actor,"spell","")
    local spell=IEex_ReadLString(effectData+0x18,8)
    if spell=="" or spell=="SPWI219" or recorded~=spell then return end
    if bit.band(IEex_ReadDword(creatureData+0x920),0x1000)==0 then return end
    local source
    -- Native casting checks Vocalize before Subvocal Casting (feat 68).
    if bit.band(IEex_ReadDword(creatureData+0xA1C),0x20000000)~=0 then
        if not hasVocalize(actor) then return end
        source="Vocalize"
    elseif bit.band(IEex_ReadDword(creatureData+0x764),0x10)~=0 then
        source="Subvocal Casting"
    else
        return
    end
    local wrapper=IEex_DemandRes(spell,"SPL")
    if not wrapper:isValid() then wrapper:free();return end
    local spellType=IEex_ReadWord(wrapper:getData()+0x1C,0)
    wrapper:free()
    if spellType~=1 and spellType~=2 then return end
    I2TSVMSG(source,actor)
end

-- Greater Restoration uses opcode 48 to cure silence. The native handler also
-- prints strref 14776 (Vocalize) whenever its initial/internal flags are nonzero.
-- Suppress only this misleading native feedback; still let opcode 48 run.
IEex_AddScreenEffectsGlobal("I2TSVCUR", function(effectData, creatureData)
    if IEex_ReadDword(effectData+0xC)~=48
        or IEex_ReadLString(effectData+0x90,8)~="SPPR725" then return end
    local flags=IEex_ReadDword(effectData+0xCC)
    if flags~=0 then
        -- Keep IEex metadata: its readers combine these two flag fields.
        IEex_WriteDword(effectData+0xD4,bit.bor(flags,IEex_ReadDword(effectData+0xD4)))
        IEex_WriteDword(effectData+0xCC,0)
    end
    -- nil allows the original cure effect, immunity and save checks to continue.
end)
