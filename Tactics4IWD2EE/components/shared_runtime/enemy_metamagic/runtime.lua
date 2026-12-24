-- Shared hostile-NPC metamagic. Party members and neutral NPCs use native handling.
if EXMETAMA==I2TEnemyMetamagicWrapper then return end
local function active(actor)
    local found=false
    IEex_IterateActorEffects(actor,function(e)
        if IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==251
            and ex_metamagic_list[IEex_ReadLString(e+0x30,8)]
            and IEex_ReadDword(e+0x48)~=0 then found=true end
    end)
    return found
end
local function context(actor,p,res)
    local existing=IEex_ReadByte(p+0x530,0)
    local domain=IEex_ReadByte(p+0x531,0)
    local chosen,score=nil,-1
    local spells=IEex_FetchSpellInfo(actor,{1,2,3,4,5,6,7,8})
    for ct=1,8 do
        local class=IEex_CasterTypeToClass[ct]
        if ct==8 then class=3 end
        local level=class and IEex_GetActorStat(actor,95+class) or 0
        if level>0 then
            for sl,info in ipairs(spells[ct] or {}) do
                for _,entry in ipairs(info[3] or {}) do
                    local spontaneous=(ct==1 or ct==6)
                    local available=(spontaneous and info[2]>0)
                        or (not spontaneous and entry.castableCount>0)
                    if entry.resref==res and available then
                        local d=ct==8 and domain or 0
                        if ct==8 and d==0 then
                            local kit=IEex_GetActorStat(actor,89)
                            for k=1,9 do if bit.band(kit,2^(k+14))~=0 then d=k end end
                        end
                        local rank=level
                        if class==existing and ((ct==8 and domain>0) or (ct~=8 and domain==0)) then rank=rank+1000 end
                        if (ct~=8 or d>0) and rank>score then
                            chosen={class=class,domain=d,level=sl,type=ct};score=rank
                        end
                    end
                end
            end
        end
    end
    return chosen
end

local function eligible(res)
    local wrapper=IEex_DemandRes(res,'SPL')
    local okay=wrapper:isValid()
    if okay then
        okay=bit.band(IEex_ReadDword(wrapper:getData()+0x18),0x10000000)==0
            and ex_source_spell[res]==nil
    end
    wrapper:free()
    return okay
end

-- Discover activation abilities by their native control and modifier effects.
-- New metamagic registered in ex_metamagic_list needs no resource-name whitelist.
local function activation(res)
    local wrapper=IEex_DemandRes(res,'SPL')
    if not wrapper:isValid() then wrapper:free();return false end
    local data=wrapper:getData()
    local effects=IEex_ReadDword(data+0x6A)
    local headers=IEex_ReadDword(data+0x64)
    local count=IEex_ReadWord(data+0x68,0)
    local control,modifier=false,false
    local function scan(first,n)
        for i=first,first+n-1 do
            local e=data+effects+i*48
            if IEex_ReadWord(e,0)==288 then
                local state=IEex_ReadDword(e+8)
                local resource=IEex_ReadLString(e+0x14,8)
                if state==250 and resource=='EXMETAMA' then control=true end
                if state==251 and ex_metamagic_list[resource] then modifier=true end
            end
        end
    end
    scan(0,IEex_ReadWord(data+0x70,0))
    for i=0,count-1 do
        local h=data+headers+i*40
        scan(IEex_ReadWord(h+0x20,0),IEex_ReadWord(h+0x1E,0))
    end
    wrapper:free()
    return control and modifier
end

local nativeMeta=EXMETAMA
local pendingAura={}
function EXMETAMA(action,p)
    local actor=IEex_GetActorIDShare(p)
    -- Complete only the preceding free Quicken spell's aura reset.
    if pendingAura[actor] then
        if pendingAura[actor]==p then IEex_WriteWord(p+0x54E8,0xFFFF) end
        pendingAura[actor]=nil
    end
    if IEex_IsPartyMember(actor) or IEex_ReadByte(p+0x24,0)<200 then
        return nativeMeta(action,p)
    end
    local id=IEex_GetActionID(action)
    if id==181 then
        local res=IEex_GetActionString1(action):upper()
        if activation(res) then
            IEex_SetActionID(action,0)
            IEex_ApplyEffectToActor(actor,{
                opcode=402,target=2,timing=1,resource=res,parent_resource=res,
                casterlvl=1,source_id=actor,source_target=actor,
            })
        end
        return nativeMeta(action,p)
    end
    if id==191 then
        local selected,markers={},{}
        local blocked=false
        IEex_IterateActorEffects(actor,function(e)
            local op=IEex_ReadDword(e+0x10)
            local res=IEex_ReadLString(e+0x30,8)
            if op==206 and res=='USMM007D' then blocked=true end
            if op==288 and IEex_ReadDword(e+0x20)==251
                and ex_metamagic_list[res] and IEex_ReadDword(e+0x48)~=0 then
                markers[#markers+1]={effect=e,resource=res}
            end
        end)
        for _,m in ipairs(markers) do
            if m.resource~='EXQUISPL' or not blocked then selected[m.resource]=true end
        end
        if not next(selected) or not eligible(IEex_GetActorSpellRES(actor)) then
            return nativeMeta(action,p)
        end
        -- Nil context makes native EXMETALV exit before refunds/debits (EXMODMEM).
        ex_can_use_metamagic[actor]=nil
        ex_metamagic_in_use[actor]=selected
        ex_is_first_spell[actor]={}
        ex_quicken_spell[actor]=nil
        -- Native EXMETALV consumes non-Quicken charges only on its paid-slot path.
        -- Free casts therefore consume all selected finite markers here, exactly once.
        for _,m in ipairs(markers) do
            if selected[m.resource] then
                local charges=IEex_ReadDword(m.effect+0x48)
                if charges>0 then IEex_WriteDword(m.effect+0x48,charges-1) end
            end
        end
        if selected.EXQUISPL then
            ex_quicken_spell[actor]=true
            if IEex_ReadSignedWord(p+0x54E8,0)~=-1 then ex_quicken_spell[actor]=nil end
            local function apply(t)
                t.target=2;t.timing=0;t.duration=6;t.source_id=actor;t.source_target=actor
                IEex_ApplyEffectToActor(actor,t)
            end
            apply{opcode=288,parameter1=30,parameter2=193,special=2,parent_resource='USMM007D'}
            apply{opcode=188,parameter2=1,parent_resource='USMM007E'}
            apply{opcode=206,resource='USMM007D',parent_resource='USMM007F'}
            pendingAura[actor]=p
        end
        return
    end
    if (id~=31 and id~=95) or not active(actor)
        or not eligible(IEex_GetActorSpellRES(actor)) then return nativeMeta(action,p) end
    local res=IEex_GetActorSpellRES(actor)
    -- Drop stale context from a previous spell before native slot selection.
    ex_can_use_metamagic[actor]=nil
    local c=context(actor,p,res)
    if c then
        IEex_WriteByte(p+0x530,c.class)
        IEex_WriteByte(p+0x531,c.domain)
        IEex_WriteDword(p+0x534,c.level)

    else

        -- Leave the ordinary native action intact; do not run with stale class data.
        ex_metamagic_in_use[actor]=nil
        ex_quicken_spell[actor]=nil
        return
    end
    local result=nativeMeta(action,p)
    return result
end
I2TEnemyMetamagicWrapper=EXMETAMA
