-- Visual-only Time Stop checks. Never change game pause, AI or effect timers.
local frozenFrames = {}
local ownerCaches = {}
local nativeFrameLocks = {}
I2PTSV_Stats = {spriteFrozen=0, staticFrozen=0}

-- One process-wide deadline, shared by the update and drawing Lua states.
-- Only effect changes and save-load initialization publish here. No polling.
IEex_Helper_SynchronizedBridgeOperation("I2PTSV_EventGate", function(bridge)
    I2PTSV_StopMemory = IEex_Helper_GetBridgeNL(bridge, "memory")
    if not I2PTSV_StopMemory then
        I2PTSV_StopMemory = IEex_Malloc(8)
        IEex_WriteDword(I2PTSV_StopMemory, 0)
        IEex_WriteDword(I2PTSV_StopMemory+4, 0)
        IEex_Helper_SetBridgeNL(bridge, "memory", I2PTSV_StopMemory)
    end
end)
function I2PTSV_PublishTimeStop(expiration)
    -- Close first; readers never see an active deadline with an older epoch.
    IEex_WriteDword(I2PTSV_StopMemory, 0)
    local revision = (IEex_ReadDword(I2PTSV_StopMemory+4)+1)%0x100000000
    IEex_WriteDword(I2PTSV_StopMemory+4, revision)
    IEex_WriteDword(I2PTSV_StopMemory, expiration or 0)
end
local observedRevision = -1
local function stopped()
    local expiration = IEex_ReadDword(I2PTSV_StopMemory)
    if expiration == 0 or expiration <= IEex_GetGameTick() then return false end
    local revision = IEex_ReadDword(I2PTSV_StopMemory+4)
    if revision ~= observedRevision then
        frozenFrames = {}; ownerCaches = {}; nativeFrameLocks = {}
        observedRevision = revision
    end
    return true
end

function I2PTSV_FrozenSprite(sprite)
    if not sprite or sprite < 0x10000 or IEex_ReadByte(sprite+4,0) ~= 0x31 then return false end
    if not stopped() then return false end
    local actor = IEex_GetActorIDShare(sprite)
    if not IEex_IsSprite(actor, true) then return false end
    local immune = false
    -- Same exemption as IEex_CheckGlobalEffectOnActor(actor, 0x2).
    IEex_IterateActorEffects(actor, function(effect)
        if IEex_ReadDword(effect+0x10)==206
            and IEex_ReadLString(effect+0x30,8)=="EXGLOBEF"
            and bit.band(IEex_ReadDword(effect+0x48),0x2)~=0 then immune=true end
    end)
    if immune then return false end
    I2PTSV_Stats.spriteFrozen=I2PTSV_Stats.spriteFrozen+1
    return true
end

local function attachedOwners(area)
    local tick=IEex_GetGameTick()
    local cached=ownerCaches[area]
    if cached and cached.tick==tick then return cached.owners end
    local areaName=IEex_ReadLString(area,8)
    local owners={}
    -- EXVISEFF already records attached-static ownership on the area controller.
    -- Read only that controller's tracking effects, once per area/game tick.
    IEex_IterateIDs(area,0x31,function(actor)
        local sprite=IEex_GetActorShare(actor)
        if sprite>0 and IEex_ReadLString(sprite+0x554,32)==areaName.."AREAGL" then
            IEex_IterateActorEffects(actor,function(effect)
                if IEex_ReadDword(effect+0x10)==288
                    and IEex_ReadDword(effect+0x20)==230
                    and bit.band(IEex_ReadDword(effect+0x40),0x40000)~=0
                    and IEex_ReadDword(effect+0x114)==0 then
                    local visual=IEex_ReadLString(effect+0x30,8)
                    local constant=IEex_ReadDword(effect+0x60)
                    local owner=IEex_ReadDword(effect+0x110)
                    if constant>0 then owners[areaName.."#"..visual..constant]=owner end
                end
            end)
        end
    end)
    ownerCaches[area]={tick=tick,owners=owners}
    return owners
end

function I2PTSV_FreezeStaticFrame(static)
    if not static or static<0x10000 then return end
    if not stopped() then
        frozenFrames={};ownerCaches={}
        return
    end
    local area=IEex_ReadDword(static+0x12)
    if area==0 then frozenFrames[static]=nil;return end
    local name=IEex_ReadLString(static+0x6E,32)
    if not name:find("#",1,true) then return end
    local owner=attachedOwners(area)[name]
    if not owner or not IEex_IsSprite(owner,true) then frozenFrames[static]=nil;return end
    local sprite=IEex_GetActorShare(owner)
    if sprite<=0 or IEex_ReadDword(sprite+0x12)~=area
        or not I2PTSV_FrozenSprite(sprite) then frozenFrames[static]=nil;return end
    if bit.band(IEex_ReadWord(static+0xA2,0),1)==0 then frozenFrames[static]=nil;return end
    local sequence=IEex_ReadWord(static+0x180,0)
    local record=frozenFrames[static]
    if not record or record.name~=name or record.owner~=owner or record.sequence~=sequence then
        record={name=name,owner=owner,sequence=sequence,frame=IEex_ReadWord(static+0x17E,0)}
        frozenFrames[static]=record
    else
        IEex_WriteWord(static+0x17E,record.frame)
    end
    I2PTSV_Stats.staticFrozen=I2PTSV_Stats.staticFrozen+1
end

-- Transient native spell visuals are separate area objects, not sprite overlays.
-- Associate them at PlayVisualEffect's factory return; never guess by position.
-- Visual creation and drawing can run in different Lua states.
-- The native bridge shares ownership; frame locks stay local to drawing.
function I2PTSV_BindVisual(visual,sprite)
    if not visual or visual<0x10000 or not sprite or sprite<0x10000 then return end
    if IEex_ReadByte(sprite+4,0)~=0x31 then return end
    local vtable=IEex_ReadDword(visual)
    if vtable~=0x851234 and vtable~=0x850F9C then return end
    IEex_Helper_SetBridge("I2PTSV_NativeOwners",visual,{
        actor=IEex_GetActorIDShare(sprite),vtable=vtable,
    })
    I2PTSV_Stats.nativeBound=(I2PTSV_Stats.nativeBound or 0)+1
end
local function visualOwner(visual)
    if not visual or visual<0x10000 then return end
    local vtable=IEex_ReadDword(visual)
    local actor
    if vtable==0x850F9C then
        -- CGameCastingGlow records its target actor natively, including
        -- glows already present when Time Stop starts.
        actor=IEex_ReadDword(visual+0x76)
    elseif vtable==0x851234 then
        if IEex_Helper_GetBridge("I2PTSV_NativeOwners",visual,"vtable")~=vtable then return end
        actor=IEex_Helper_GetBridge("I2PTSV_NativeOwners",visual,"actor")
    else
        return
    end
    if not actor or not IEex_IsSprite(actor,true) then return end
    local sprite=IEex_GetActorShare(actor)
    if sprite<=0 or IEex_ReadDword(visual+0x12)~=IEex_ReadDword(sprite+0x12) then return end
    return actor,sprite,vtable
end
function I2PTSV_FrozenVisual(visual)
    if not stopped() then return false end
    local actor,sprite=visualOwner(visual)
    if not actor or not I2PTSV_FrozenSprite(sprite) then return false end
    I2PTSV_Stats.nativeFrozen=(I2PTSV_Stats.nativeFrozen or 0)+1
    return true
end
function I2PTSV_FreezeVisualFrame(visual)
    if not stopped() then nativeFrameLocks[visual]=nil;return end
    local actor,sprite,vtable=visualOwner(visual)
    if not actor or not I2PTSV_FrozenSprite(sprite) then nativeFrameLocks[visual]=nil;return end
    -- CGameCastingGlow embeds CVidCell; CGameAnimation points to one.
    local cell=vtable==0x850F9C and visual+0x192 or IEex_ReadDword(visual+0x192)
    if not cell or cell<0x10000 then return end
    local epoch=observedRevision
    local id=IEex_ReadDword(visual+0x5C)
    local lock=nativeFrameLocks[visual]
    if not lock or lock.actor~=actor or lock.id~=id or lock.cell~=cell or lock.epoch~=epoch then
        nativeFrameLocks[visual]={actor=actor,id=id,cell=cell,epoch=epoch,
            frame=IEex_ReadWord(cell+0xC4,0),sequence=IEex_ReadWord(cell+0xC6,0)}
    else
        IEex_WriteWord(cell+0xC4,lock.frame)
        IEex_WriteWord(cell+0xC6,lock.sequence)
    end
    I2PTSV_Stats.nativeDrawFrozen=(I2PTSV_Stats.nativeDrawFrozen or 0)+1
end
