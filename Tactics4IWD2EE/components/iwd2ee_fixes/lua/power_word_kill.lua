-- Power Word Kill: immunity precedes SR/HP/save resolution.
local function immune(actor)
    if IEex_GetActorSpellState(actor,8) then return true end -- Death Ward
    local protected=false
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x114)==0 then
            local op=IEex_ReadDword(e+0x10)
            if (op==101 or op==261) and IEex_ReadDword(e+0x20)==420 then protected=true end
            if op==206 or op==290 then
                local res=IEex_ReadLString(e+0x30,8)
                if res=="SPWI903" or res=="I2PPWKD" or res=="USWI903D" then protected=true end
            end
        end
    end)
    return protected
end
local function spellName()
    local res=IEex_DemandRes("SPWI903","SPL")
    local name="Power Word: Kill"
    if res:isValid() then name=IEex_FetchString(IEex_ReadDword(res:getData()+8)) end
    res:free()
    return name
end
local function message(actor,textRef,name)
    IEex_SetToken("RESOURCE",spellName())
    IEex_DisplayString((name or IEex_GetActorName(actor)).."- "..IEex_FetchString(textRef))
end
function I2PPWCHK(effect,sprite)
    if IEex_CheckForEffectRepeat(effect,sprite) then return end
    IEex_WriteDword(effect+0x110,1)
    local actor=IEex_GetActorIDShare(sprite)
    if immune(actor) then message(actor,IEex_ReadDword(effect+0x18));return end
    IEex_ApplyEffectToActor(actor,{
        opcode=402,target=2,power=9,timing=0,resist_dispel=1,resource="I2PPWKD",
        parent_resource="SPWI903",source_id=IEex_ReadDword(effect+0x10C),
        casterlvl=IEex_ReadDword(effect+0xC4),spell_penetration=IEex_ReadDword(effect+0xC8),
        internal_flags=bit.bor(IEex_ReadDword(effect+0xCC),IEex_ReadDword(effect+0xD4)),
    })
end
function I2PPWKIL(effect,sprite)
    if IEex_CheckForEffectRepeat(effect,sprite) then return end
    IEex_WriteDword(effect+0x110,1)
    local actor=IEex_GetActorIDShare(sprite)
    if not IEex_IsSprite(actor,false) then return end
    -- Recheck if protection changed while a delayed child was resolving.
    if immune(actor) then message(actor,26818);return end
    local name=IEex_GetActorName(actor)
    local text=IEex_ReadDword(effect+0x18)
    IEex_ApplyEffectToActor(actor,{
        opcode=420,target=2,power=9,parameter2=8,timing=0,resist_dispel=3,
        parent_resource="USWI903D",source_id=IEex_ReadDword(effect+0x10C),
        casterlvl=IEex_ReadDword(effect+0xC4),
        internal_flags=bit.bor(IEex_ReadDword(effect+0xCC),IEex_ReadDword(effect+0xD4)),
    })
    -- AddEffect resolves synchronously. Removal also covers slain summons.
    -- No message merely because a save failed: require actual death/removal.
    if not IEex_IsSprite(actor,false) then message(actor,text,name) end
end
