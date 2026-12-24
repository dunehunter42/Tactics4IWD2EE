-- Optional character script I2PSWAP: independent temporary bracer/ring/amulet swaps.
I2PBMemory=I2PBMemory or {}
I2PRMemory=I2PRMemory or {}
I2PAMemory=I2PAMemory or {}
local bracers={slot=5,prefix="I2PB",memory="I2PBMemory"}
local rings={slot=8,prefix="I2PR",memory="I2PRMemory"}
local amulets={slot=0,prefix="I2PA",memory="I2PAMemory"}
local function localGet(id,name) return IEex_GetActorLocal(id,name) or 0 end
local function localSet(id,name,value) IEex_SetActorLocal(id,name,value) end
local function item(sprite,slot) return IEex_ReadDword(sprite+0x4AD8+slot*4) end
local function itemRes(ptr) return ptr>0 and IEex_ReadLString(ptr+0xC,8) or "" end
local function selected(sprite)
    local id=IEex_GetActorIDShare(sprite)
    if not IEex_IsPartyMember(id) or IEex_ReadByte(sprite+0x24,0)>30 then return false end
    for off=0x3F6,0x40E,4 do
        local ptr=IEex_ReadDword(sprite+off)
        if ptr>0 and string.upper(IEex_ReadLString(ptr,8))=="I2PSWAP" then return true end
    end
    return false
end
local function pack(text,offset)
    local n=0
    for i=0,3 do n=n+(string.byte(text,offset+i) or 0)*256^i end
    return n
end
local function storeRes(id,prefix,text)
    localSet(id,prefix.."1",pack(text,1));localSet(id,prefix.."2",pack(text,5))
end
local function loadRes(id,prefix)
    local out={}
    for word=1,2 do
        local n=localGet(id,prefix..word)%4294967296
        for i=1,4 do local b=n%256;if b>0 then out[#out+1]=string.char(b) end;n=math.floor(n/256) end
    end
    return table.concat(out)
end
local function bagSlot(sprite,ptr,res)
    for slot=18,41 do
        local p=item(sprite,slot)
        if ptr and p==ptr or not ptr and itemRes(p)==res and p>0 then return slot end
    end
end
local function emptySlot(sprite,preferred)
    if preferred>=18 and preferred<=41 and item(sprite,preferred)==0 then return preferred end
    for slot=18,41 do if item(sprite,slot)==0 then return slot end end
end
local function cursed(ptr)
    if ptr<=0 then return false end
    local r=IEex_DemandRes(itemRes(ptr),"ITM")
    if not r:isValid() then r:free();return true end
    local result=bit.band(IEex_ReadDword(r:getData()+0x18),0x10)~=0
    r:free();return result
end
-- Exactly the native XEquipItem equip/unequip sequence, with an explicit instance.
-- No action queue is replaced, and pointers are exchanged only between real slots.
local function swap(sprite,slot,equip)
    local old,new=item(sprite,equip),item(sprite,slot)
    if new==0 or cursed(old) or cursed(new) then return false end
    IEex_Call(0x4E8860,{0,equip,sprite},new,0)
    if old>0 then IEex_Call(0x4E8DF0,{0,1,equip,sprite},old,0) end
    IEex_WriteDword(sprite+0x4AD8+slot*4,old)
    IEex_WriteDword(sprite+0x4AD8+equip*4,new)
    return true
end
local function clear(id,cfg)
    localSet(id,cfg.prefix.."_ACTIVE",0)
    _G[cfg.memory][id]=nil
end
local function restore(sprite,cfg)
    local id=IEex_GetActorIDShare(sprite)
    if localGet(id,cfg.prefix.."_ACTIVE")==0 then return end
    local current=item(sprite,cfg.slot)
    local untilTick=localGet(id,cfg.prefix.."_UNTIL")
    local mem=_G[cfg.memory][id]
    if mem and (mem.sprite~=sprite or mem.untilTick~=untilTick) then mem=nil;_G[cfg.memory][id]=nil end
    -- Respect manual gear changes instead of overwriting them on expiry.
    if itemRes(current)~=loadRes(id,cfg.prefix.."_NOW") or mem and mem.current~=current then clear(id,cfg);return end
    if IEex_GetGameTick()<untilTick then return end
    local original=loadRes(id,cfg.prefix.."_OLD")
    local slot=localGet(id,cfg.prefix.."_SLOT")
    if original=="" then
        slot=emptySlot(sprite,slot)
        if not slot then return end -- Keep the item equipped until there is safe storage.
        if cursed(current) then clear(id,cfg);return end
        IEex_Call(0x4E8DF0,{0,1,cfg.slot,sprite},current,0)
        IEex_WriteDword(sprite+0x4AD8+cfg.slot*4,0)
        IEex_WriteDword(sprite+0x4AD8+slot*4,current)
    else
        if mem and mem.original and bagSlot(sprite,mem.original) then slot=bagSlot(sprite,mem.original)
        elseif slot<18 or slot>41 or itemRes(item(sprite,slot))~=original then
            -- Do not guess between duplicate copies after a save/load or manual sorting.
            local found=nil
            for s=18,41 do
                if itemRes(item(sprite,s))==original then
                    if found then clear(id,cfg);print("I2PSWAP: original equipment ambiguous; restore manually.");return end
                    found=s
                end
            end
            slot=found
        end
        if not slot then clear(id,cfg);print("I2PSWAP: original equipment missing; restore manually.");return end
        if not swap(sprite,slot,cfg.slot) then clear(id,cfg);return end
    end
    clear(id,cfg)
end
local function switch(sprite,wanted,duration,cfg)
    local id=IEex_GetActorIDShare(sprite)
    restore(sprite,cfg)
    local slot=nil
    for _,res in ipairs(wanted) do slot=bagSlot(sprite,nil,res);if slot then break end end
    local current=item(sprite,cfg.slot)
    local active=localGet(id,cfg.prefix.."_ACTIVE")~=0
    local already=false
    for _,res in ipairs(wanted) do if itemRes(current)==res then already=true break end end
    if already and not active then return end
    if not already and not slot then return end
    local old=current
    if not already and not swap(sprite,slot,cfg.slot) then return end
    if not active then
        storeRes(id,cfg.prefix.."_OLD",itemRes(old));localSet(id,cfg.prefix.."_SLOT",slot)
        _G[cfg.memory][id]={sprite=sprite,original=old}
    end
    local untilTick=IEex_GetGameTick()+duration
    storeRes(id,cfg.prefix.."_NOW",itemRes(item(sprite,cfg.slot)))
    localSet(id,cfg.prefix.."_UNTIL",untilTick);localSet(id,cfg.prefix.."_ACTIVE",1)
    local mem=_G[cfg.memory][id]
    if mem then mem.current=item(sprite,cfg.slot);mem.untilTick=untilTick end
end
function I2PBRestore(sprite) restore(sprite,bracers) end
function I2PBSwitch(sprite,wanted,duration) switch(sprite,wanted,duration,bracers) end
function I2PRRestore(sprite) restore(sprite,rings) end
function I2PARestore(sprite) restore(sprite,amulets) end
function I2PBracerAction(action,sprite)
    if not selected(sprite) or IEex_InCutsceneMode() or IEex_IsDialogWindowOpen() then return end
    local aid=IEex_GetActionID(action)
    if not IEex_IsActionIDSpellCast(aid) and aid~=181 then return end
    local res=IEex_GetActorSpellRES(IEex_GetActorIDShare(sprite))
    if res=="SPWI003" or res=="SPWI112" or res=="SPWI422" or res=="USWI652" then
        I2PBSwitch(sprite,{"00BRACLA","00HFBCLA"},45)
    elseif res=="SPIN152" then I2PBSwitch(sprite,{"USBRAC43"},90) end
    if res=="SPWI003" or res=="SPWI112" or res=="SPWI422" then
        switch(sprite,{"00RING67"},45,rings)
    end
    if res=="SPWI314" then switch(sprite,{"USAMULBO"},45,amulets) end
end
IEex_AddActionHookGlobal("I2PBracerAction")
if not I2PBExtraBase then I2PBExtraBase=IEex_ExtraAttacks end
function IEex_ExtraAttacks(sprite)
    I2PBRestore(sprite)
    I2PRRestore(sprite)
    I2PARestore(sprite)
    return I2PBExtraBase(sprite)
end
