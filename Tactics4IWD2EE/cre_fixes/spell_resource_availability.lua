-- Component #2 uses its own spell-slot check and does not require IWD2EE Patch.
function I2TPA_HaveSpellRES(spellRES)
    if type(spellRES) ~= "string" or not IEex_Lua_ActorID then
        return false
    end

    local wanted = string.upper(spellRES)
    local spellInfo = IEex_FetchSpellInfo(IEex_Lua_ActorID, {1, 2, 3, 4, 5, 6, 7, 8})
    if not spellInfo then
        return false
    end

    for casterType, levels in pairs(spellInfo) do
        for _, level in ipairs(levels) do
            local slotsAvailable = level[2] or 0
            for _, spell in ipairs(level[3] or {}) do
                if spell.resref and string.upper(spell.resref) == wanted then
                    if casterType == 1 or casterType == 6 then
                        if slotsAvailable > 0 then return true end
                    elseif (spell.castableCount or 0) > 0 then
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- #2: read-only BCS guards for ordinary and free Quicken casts.
do
local function actorID(actor) return actor or IEex_Lua_ActorID end
function I2T_QuickenReady(actor)
    actor=actorID(actor)
    if not actor or not IEex_IsSprite(actor,true) then return false end
    local ready=true
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)==206
            and IEex_ReadLString(e+0x30,8)=='USMM007D' then ready=false end
    end)
    return ready
end
local function available(ct,info)
    if not info or #(info[3] or {})==0 then return false end
    if ct==1 or ct==6 then return (info[2] or 0)>0 end
    for _,s in ipairs(info[3] or {}) do
        if (s.castableCount or 0)>0 then return true end
    end
    return false
end
local function choose(actor,p,res,books)
    local existing=IEex_ReadByte(p+0x530,0)
    local domain=IEex_ReadByte(p+0x531,0)
    local best,score=nil,-1
    for ct=1,8 do
        local class=IEex_CasterTypeToClass[ct]
        local level=class and IEex_GetActorStat(actor,95+class) or 0
        if level>0 then
            for sl,info in ipairs(books[ct] or {}) do
                for _,entry in ipairs(info[3] or {}) do
                    local canCast=((ct==1 or ct==6) and (info[2] or 0)>0)
                        or (ct~=1 and ct~=6 and (entry.castableCount or 0)>0)
                    if entry.resref==res and canCast then
                        local d=ct==8 and domain or 0
                        if ct==8 and d==0 then
                            local kit=IEex_GetActorStat(actor,89)
                            for k=1,9 do if bit.band(kit,2^(k+14))~=0 then d=k end end
                        end
                        local rank=level
                        if class==existing and ((ct==8 and domain>0) or (ct~=8 and domain==0)) then rank=rank+1000 end
                        if (ct~=8 or d>0) and rank>score then
                            best={class=class,domain=d,level=sl,type=ct};score=rank
                        end
                    end
                end
            end
        end
    end
    return best
end
local function cost(actor,wanted,baseCost)
    local total=baseCost
    local modifiers={[wanted]=baseCost}
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==251 then
            local res=IEex_ReadLString(e+0x30,8)
            local value=IEex_ReadDword(e+0x1C)
            if res==wanted then total=total-modifiers[wanted]+value;modifiers[wanted]=value
            elseif ex_metamagic_list[res] and IEex_ReadDword(e+0x48)~=0
                and (res~='EXQUISPL' or I2T_QuickenReady(actor)) then
                total=total+value;modifiers[res]=value
            end
        end
    end)
    local minimumOne=false
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==240 then
            local res=IEex_ReadLString(e+0x30,8)
            if res=='' or modifiers[res]~=nil then
                if bit.band(IEex_ReadDword(e+0x40),0x10000)>0 then minimumOne=true end
                local reduction=math.min(IEex_ReadDword(e+0x1C),total)
                if reduction==total and minimumOne then reduction=total-1 end
                if modifiers[res]~=nil then
                    reduction=math.min(reduction,modifiers[res]);modifiers[res]=modifiers[res]-reduction
                end
                total=total-reduction
            end
        end
    end)
    return total
end
local function canUseMetamagic(res,actor,wanted,baseCost)
    actor=actorID(actor)
    if type(res)~='string' or not actor or not IEex_IsSprite(actor,true) then return false end
    if wanted=='EXQUISPL' and not I2T_QuickenReady(actor) then return false end
    res=res:upper()
    local p=IEex_GetActorShare(actor)
    local books=IEex_FetchSpellInfo(actor,{1,2,3,4,5,6,7,8})
    local c=choose(actor,p,res,books)
    if not c then return false end
    local needed=c.level+cost(actor,wanted,baseCost)
    local types={IEex_CasterClassToType[c.class]}
    if c.class==3 and c.domain>0 then types[#types+1]=8 end
    -- Native accounting selects the lowest usable slot at or above the required level.
    for sl=needed,9 do
        for _,ct in ipairs(types) do
            if available(ct,(books[ct] or {})[sl]) then return true end
        end
    end
    local cap=ex_caster_max_spell_level[c.class]
    if not cap or IEex_GetActorStat(actor,95+c.class)<cap[1] then return false end
    local extra=false
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==197
            and IEex_ReadDword(e+0x60)<IEex_ReadDword(e+0x1C) then
            local sl=IEex_ReadDword(e+0x48)
            if bit.band(IEex_ReadDword(e+0x40),0x10000)>0 then sl=cap[2]+sl end
            if sl>=needed then extra=true end
        end
    end)
    return extra
end
function I2T_CanQuickenSpell(res,actor)
    return canUseMetamagic(res,actor,'EXQUISPL',4)
end
function I2T_CanSafeSpell(res,actor)
    return canUseMetamagic(res,actor,'EXSAFSPL',1)
end
end
