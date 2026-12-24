-- Temporary read-only diagnostics for the all-controlled-target attack failure.
I2PEB_DiagTicks = I2PEB_DiagTicks or {}
function I2PEBDiag(tag, result, source)
    source = source or IEex_Lua_ActorID
    if not IEex_IsSprite(source, true) then return result == true end
    local tick = IEex_GetGameTick()
    local key = tostring(source) .. ":" .. tag
    local last = I2PEB_DiagTicks[key]
    if last and tick >= last and tick-last < 15 then return result == true end
    I2PEB_DiagTicks[key] = tick
    local data = IEex_GetActorShare(source)
    local x,y = IEex_GetActorLocation(source)
    local fields = {"[I2P_EB_DIAG]", "tag="..tag, "tick="..tick, "actor="..source,
        "ea="..IEex_ReadByte(data+0x24,0), "action="..IEex_ReadWord(data+0x476,0),
        "target="..IEex_ReadDword(data+0x4BE), "marked="..IEex_ReadDword(data+0x34C),
        "xy="..x..","..y, "cast="..IEex_ReadSignedWord(data+0x54E8,0)}
    local marked = IEex_ReadDword(data + 0x34C)
    if IEex_IsSprite(marked, true) then
        local markedData = IEex_GetActorShare(marked)
        local mx,my = IEex_GetActorLocation(marked)
        fields[#fields+1] = "markEA="..IEex_ReadByte(markedData+0x24,0)
        fields[#fields+1] = "markState="..bit.bor(IEex_ReadDword(markedData+0x5BC),IEex_ReadDword(markedData+0x920))
        fields[#fields+1] = "markxy="..mx..","..my
        fields[#fields+1] = "markRawD2="..((mx-x)^2+(my-y)^2)
    end
    if tag == "heartbeat" then
        for i=0,5 do
            local id = IEex_GetActorIDCharacter(i)
            if IEex_IsSprite(id,true) then
                local p=IEex_GetActorShare(id)
                local px,py=IEex_GetActorLocation(id)
                fields[#fields+1]="P"..(i+1).."="..id..",ea:"..IEex_ReadByte(p+0x24,0)
                    ..",state:"..bit.bor(IEex_ReadDword(p+0x5BC),IEex_ReadDword(p+0x920))
                    ..",xy:"..px..","..py
            else fields[#fields+1]="P"..(i+1).."=absent" end
        end
    end
    print(table.concat(fields," "))
    return result == true
end

ex_source_spell["SPIN219D"] = "SPIN219"

-- Record the complete, signed AB used by the native roll, before the d20.
-- The hook observes the engine calculation; it does not change an attack roll.
I2PEB_GrappleRolls = I2PEB_GrappleRolls or {}
function I2PEB_RecordGrappleAttack(sourceData, targetData, attackBonus)
    local slot = IEex_ReadByte(sourceData + 0x4BA4, 0)
    local item = IEex_ReadDword(sourceData + 0x4AD8 + slot * 4)
    if item <= 0 then return end
    local res = IEex_ReadLString(item + 0xC, 8)
    if res ~= "I2PEBTEN" and res ~= "I2PEBTHF" then return end
    attackBonus = attackBonus % 65536
    if attackBonus >= 32768 then attackBonus = attackBonus - 65536 end
    I2PEB_GrappleRolls[IEex_GetActorIDShare(sourceData)] = {
        target=IEex_GetActorIDShare(targetData), bonus=attackBonus,
        tick=IEex_GetGameTick()
    }
end

-- A smaller target grants +4; equal size grants none; larger targets cannot
-- be grappled. Use live collision extents, so size-changing spells count.
function I2PEB_GrappleDC(attackBonus, sourceSize, targetSize)
    if sourceSize <= 0 or targetSize <= 0 or targetSize > sourceSize then return nil end
    return attackBonus + (targetSize < sourceSize and 4 or 0)
end

-- Target-side Grapple remains native; the Elder Brain's tentacles need no free hands.
function I2PEBGR2(effectData, creatureData) end
function I2PEBHIT(effectData, creatureData)
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    local flags = bit.bor(IEex_ReadDword(effectData + 0xCC), IEex_ReadDword(effectData + 0xD4))
    if bit.band(flags, 0x4000000) ~= 0 then return end
    local sourceID = IEex_ReadDword(effectData + 0x10C)
    if not IEex_IsSprite(sourceID, false) then return end
    local targetID = IEex_GetActorIDShare(creatureData)
    if IEex_ReadSignedWord(creatureData + 0x5C0, 0) <= 0 then return end
    I2PEB_ShowTentacle(sourceID, targetID, false)
    local states = bit.bor(IEex_ReadDword(creatureData + 0x5BC), IEex_ReadDword(creatureData + 0x920))
    -- Check control before this hit's new Grapple attempt: sleep, stun, helpless/paralysis, Grapple.
    local controlled = bit.band(states, 0x29) ~= 0 or IEex_GetActorSpellState(targetID, 186)
        or IEex_GetActorStat(targetID, 58) > 0
    if controlled then
        IEex_ApplyEffectToActor(targetID, {
            ["opcode"] = 139, ["target"] = 2, ["timing"] = 1,
            ["parameter1"] = %i2p_eb_devour_strref%,
            ["source_id"] = sourceID, ["source_target"] = targetID
        })
        -- Native Mind Flayer Intelligence-drain portrait icon (USCWMFLA).
        IEex_ApplyEffectToActor(targetID, {
            ["opcode"] = 142, ["target"] = 2, ["timing"] = 0, ["duration"] = 70,
            ["parameter2"] = 101, ["resist_dispel"] = 0,
            ["resource"] = "MEMODSTA", ["parent_resource"] = "I2PEBTEN",
            ["source_id"] = sourceID, ["source_target"] = targetID
        })
        IEex_ApplyEffectToActor(targetID, {
            ["opcode"] = 500, ["target"] = 2, ["timing"] = 0, ["duration"] = 70,
            ["parameter1"] = -20, ["parameter2"] = 0, ["special"] = 38,
            ["resource"] = "MEMODSTA", ["parent_resource"] = "I2PEBTEN",
            ["source_id"] = sourceID, ["source_target"] = targetID
        })
        -- MEMODSTA itself triggers native attribute-exhaustion death; no second kill implementation.
    end
    local sourceData = IEex_GetActorShare(sourceID)
    local sourceAnimation = IEex_ReadDword(sourceData + 0x50F0)
    local targetAnimation = IEex_ReadDword(creatureData + 0x50F0)
    if sourceAnimation <= 0 or targetAnimation <= 0 then return end
    local roll = I2PEB_GrappleRolls[sourceID]
    -- Never reuse a different target's roll or a previous attack's stale AB.
    if not roll or roll.target ~= targetID or IEex_GetGameTick() - roll.tick > 2 then return end
    I2PEB_GrappleRolls[sourceID] = nil
    local dc = I2PEB_GrappleDC(roll.bonus,
        IEex_ReadDword(sourceAnimation + 0x10), IEex_ReadDword(targetAnimation + 0x10))
    if not dc then return end
    IEex_ApplyEffectToActor(targetID, {
        ["opcode"] = 402, ["target"] = 2, ["timing"] = 0, ["duration"] = 4,
        ["savingthrow"] = 0x8, ["savebonus"] = dc - 10, -- Native save DC is 10 + savebonus.
        ["resource"] = "I2PEBGRP", ["parent_resource"] = "I2PEBGRP",
        ["source_id"] = sourceID, ["source_target"] = targetID
    })
end
ex_source_spell["I2PEBGRP"] = "USGRAPPD"


-- Protect allies, neutrals and the caster before the private Mass Dominate payload.
function I2PMDPR(effectData, creatureData)
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    IEex_WriteDword(effectData + 0x110, 1)
    local source = IEex_ReadDword(effectData + 0x10C)
    local target = IEex_GetActorIDShare(creatureData)
    local hostile = false
    if source ~= target and IEex_IsSprite(source, false) then
        local sourceEA = IEex_ReadByte(IEex_GetActorShare(source) + 0x24, 0)
        local targetEA = IEex_ReadByte(creatureData + 0x24, 0)
        hostile = (sourceEA >= 200 and targetEA <= 30)
            or (sourceEA <= 30 and targetEA >= 200)
    end
    if not hostile then
        IEex_ApplyEffectToActor(target, {
            opcode=290, target=2, timing=0, duration=0,
            resource="I2PEBDOM", parent_resource="I2PEBDOM",
            source_id=source, source_target=target
        })
    end
end

-- Select an actual controlled actor, not just test whichever WeakestOf happens to return.
-- Range is checked by the BCS after marking; farthest/nearest selection avoids skipping eligible actors.
function I2PEBControlled(farthest)
    local source=IEex_Lua_ActorID
    if not IEex_IsSprite(source,false) then return false end
    local share=IEex_GetActorShare(source)
    local sx,sy=IEex_GetActorLocation(source)
    local best=nil
    local bestDistance=farthest and -1 or math.huge
    for _,id in ipairs(IEex_GetIDArea(source,0x31)) do
        if id~=source and IEex_IsSprite(id,false) and IEex_CheckActorLOSObject(source,id) then
            local data=IEex_GetActorShare(id)
            local states=bit.bor(IEex_ReadDword(data+0x5BC),IEex_ReadDword(data+0x920))
            local controlled=bit.band(states,0x2029)~=0 or IEex_GetActorStat(id,58)>0
            for _,state in ipairs({72,123,124,127,186}) do
                controlled=controlled or IEex_GetActorSpellState(id,state)
            end
            if controlled then
                local x,y=IEex_GetActorLocation(id)
                local distance=IEex_GetDistanceIsometric(sx,sy,x,y)
                if (farthest and distance>bestDistance) or (not farthest and distance<bestDistance) then
                    best=id bestDistance=distance
                end
            end
        end
    end
    if best then IEex_WriteDword(share+0x34C,best) return true end
    return false
end

-- BCS supplies only visible, hostile, out-of-range, uncharmed candidates.
-- Keep native Range semantics and consider all six selectors before choosing HP.
I2PEB_TKChoices = I2PEB_TKChoices or {}
function I2PEBTKBegin()
    I2PEB_TKChoices[IEex_Lua_ActorID] = nil
    return true
end
function I2PEBTKConsider()
    local source = IEex_Lua_ActorID
    local share = IEex_GetActorShare(source)
    local target = IEex_ReadDword(share + 0x34C)
    if not IEex_IsSprite(target, false) then return false end
    local hp = IEex_ReadSignedWord(IEex_GetActorShare(target) + 0x5C0, 0)
    if hp <= 0 then return false end
    local best = I2PEB_TKChoices[source]
    -- Equal HP keeps the earlier (nearer) candidate.
    if not best or hp < best.hp then
        I2PEB_TKChoices[source] = {target=target, hp=hp}
    end
    return true
end
function I2PEBTKSelect()
    local source = IEex_Lua_ActorID
    local best = I2PEB_TKChoices[source]
    I2PEB_TKChoices[source] = nil
    if not best or not IEex_IsSprite(best.target, false) then return false end
    if IEex_ReadSignedWord(IEex_GetActorShare(best.target) + 0x5C0, 0) <= 0 then return false end
    IEex_WriteDword(IEex_GetActorShare(source) + 0x34C, best.target)
    return true
end

-- A charm/death can invalidate an attack without emptying its action queue.
-- Let the BCS retarget only that stale attack; do not interrupt spells or moves.
function I2PEBStaleAttack()
    local source = IEex_Lua_ActorID
    local data = IEex_GetActorShare(source)
    local action = IEex_ReadWord(data + 0x476, 0)
    if action ~= 3 and action ~= 94 and action ~= 98 and action ~= 105 and action ~= 134 then return false end
    local target = IEex_ReadDword(data + 0x4BE)
    if not IEex_IsSprite(target, false) then return true end
    if IEex_CompareActorAllegiances(source, target) == -1 then return false end
    -- A controlled/charmed party member is a deliberate fallback victim.
    -- Do not requeue that attack every AI pass and prevent the swing finishing.
    local targetData = IEex_GetActorShare(target)
    local states = bit.bor(IEex_ReadDword(targetData + 0x5BC), IEex_ReadDword(targetData + 0x920))
    if bit.band(states, 0x2029) ~= 0 or IEex_GetActorStat(target, 58) > 0 then return false end
    for _,state in ipairs({72, 123, 124, 127, 186}) do
        if IEex_GetActorSpellState(target, state) then return false end
    end
    return true
end

-- Weapon-only swing visual, independent of hit success and combat BCS.
-- Preserve the native ExtraAttacks implementation and all its gameplay changes.
I2PEB_VineSeen = I2PEB_VineSeen or {}
if not I2PEB_ExtraAttacksBase then
    I2PEB_ExtraAttacksBase = IEex_ExtraAttacks
end
function IEex_ExtraAttacks(creatureData)
    I2PEB_CleanupVisuals()
    local result = I2PEB_ExtraAttacksBase(creatureData)
    local slot = IEex_ReadByte(creatureData + 0x4BA4, 0)
    local item = IEex_ReadDword(creatureData + 0x4AD8 + slot * 4)
    if item <= 0 then return result end
    local weaponRes = IEex_ReadLString(item + 0xC, 8)
    if weaponRes ~= "I2PEBTEN" and weaponRes ~= "I2PEBTHF" then return result end
    I2PEBDiag("heartbeat", false, IEex_GetActorIDShare(creatureData))
    local counter = IEex_ReadSignedByte(creatureData + 0x5622, 0)
    if counter < 0 or counter >= 100 then return result end
    local source = IEex_GetActorIDShare(creatureData)
    local target = IEex_ReadDword(creatureData + 0x4BE)
    if not IEex_IsSprite(target, false) then target = IEex_ReadDword(creatureData + 0x5690) end
    if not IEex_IsSprite(target, false) then return result end
    -- RNDBASE also advances while approaching: require melee reach first.
    -- Match IWD2EE's own weapon reach units rather than BCS Range units.
    local header = IEex_ReadByte(creatureData + 0x4BA6, 0)
    local weapon = IEex_DemandRes(weaponRes, "ITM")
    if not weapon:isValid() then weapon:free() return result end
    local weaponData = weapon:getData()
    local count = IEex_ReadWord(weaponData + 0x68, 0)
    if header >= count then weapon:free() return result end
    local headers = IEex_ReadDword(weaponData + 0x64)
    local reach = IEex_ReadWord(weaponData + headers + header * 0x38 + 0xE, 0) * 20 + 40
    weapon:free()
    local sx,sy = IEex_GetActorLocation(source)
    local tx,ty = IEex_GetActorLocation(target)
    if IEex_GetDistance(sx,sy,tx,ty) > reach then return result end
    local targetData = IEex_GetActorShare(target)
    if targetData <= 0 or IEex_ReadDword(creatureData + 0x12) ~= IEex_ReadDword(targetData + 0x12) then return result end
    if math.abs(IEex_ReadDword(creatureData + 0xE) - IEex_ReadDword(targetData + 0xE)) > reach then return result end
    local apr = IEex_GetActorStat(source, 8)
    local speed = IEex_ReadByte(creatureData + 0x5604, 0)
    local bitmap = IEex_DemandRes("RNDBASE" .. apr, "BMP")
    local strike = false
    if bitmap:isValid() then
        strike = IEex_GetBitmapPixelColor(bitmap:getData(), counter + 1, speed) == 0xFF0000
            or IEex_GetBitmapPixelColor(bitmap:getData(), counter, speed) == 0xFF0000
    end
    bitmap:free()
    local tick = IEex_GetGameTick()
    local last = I2PEB_VineSeen[source]
    if strike and (not last or last.counter ~= counter or tick - last.tick > 2) then
        I2PEB_VineSeen[source] = {counter=counter, tick=tick}
        I2PEB_ShowTentacle(source, target, true)
    end
    return result
end

-- ENTANGA vine visual test using the verified SPCOMEND area BAM playback route.
I2PEB_VisualTicks = I2PEB_VisualTicks or {}
I2PEB_VineStatics = I2PEB_VineStatics or {}
I2PEB_PortalStatics = I2PEB_PortalStatics or {}
function I2PEB_CleanupVisuals()
    local tick = IEex_GetGameTick()
    if I2PEB_VisualCleanupTick == tick then return end
    I2PEB_VisualCleanupTick = tick
    I2PEB_ProcessTKPulls(tick)
    for key, entry in pairs(I2PEB_VineStatics) do
        if entry.expires and tick >= entry.expires then
            local data = IEex_GetActorShare(entry.id)
            if data > 0 and IEex_ReadLString(data + 0x6E, 32) == entry.name then
                IEex_WriteWord(data + 0xA2, bit.band(IEex_ReadWord(data + 0xA2, 0), 0xFFFE))
            end
            entry.expires = nil
        end
    end
    for key, entry in pairs(I2PEB_PortalStatics) do
        if entry.expires and tick >= entry.expires then
            local data = IEex_GetActorShare(entry.id)
            if data > 0 and IEex_ReadLString(data + 0x6E, 32) == entry.name then
                IEex_WriteWord(data + 0xA2, bit.band(IEex_ReadWord(data + 0xA2, 0), 0xFFFE))
            end
            entry.expires = nil
        end
    end
end
function I2PEB_ShowTentacle(source, target, swing)
    local tick = IEex_GetGameTick()
    local last = I2PEB_VisualTicks[source]
    if last and last.target == target and tick - last.tick <= 2 then return end
    I2PEB_VisualTicks[source] = {target=target, tick=tick}
    local targetData = IEex_GetActorShare(target)
    if targetData <= 0 then return end
    local area = IEex_ReadDword(targetData + 0x12)
    if area <= 0 then return end
    local x,y = IEex_GetActorLocation(target)
    local areaName = IEex_ReadLString(area, 8)
    local key = areaName .. ":" .. source
    local name = "I2PVINE_" .. source
    local entry = I2PEB_VineStatics[key]
    local data = entry and IEex_GetActorShare(entry.id) or 0
    if data <= 0 or IEex_ReadDword(data + 0x12) ~= area or IEex_ReadLString(data + 0x6E,32) ~= name then
        data = IEex_CreateStatic(area, {
            name=name, locX=x, locY=y, locZ=40,
            animationResRef="I2PVINE", appearanceFlags=0x3
        })
        entry = {id=IEex_GetActorIDShare(data), name=name}
        I2PEB_VineStatics[key] = entry
    end
    -- MoveStatic adds the static height to world Y; rendering subtracts it.
    -- Keep the visual at the target while testing a foreground sort position.
    IEex_MoveStatic(data,x,y)
    IEex_WriteWord(data + 0x17E,0)
    IEex_WriteWord(data + 0x180,0)
    IEex_WriteWord(data + 0xA2,bit.bor(IEex_ReadWord(data + 0xA2,0),1))
    entry.expires = tick + 15
end

-- Telekinesis visual: requested blue summoning sigil (CWELEMX) (no green motes).
-- Neither native teleport nor another spell payload is invoked.
function I2PTKPOR(effectData, creatureData)
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    local target = IEex_GetActorIDShare(creatureData)
    local data = IEex_GetActorShare(target)
    if data <= 0 then return end
    local area = IEex_ReadDword(data + 0x12)
    if area <= 0 then return end
    local x,y = IEex_GetActorLocation(target)
    local areaName = IEex_ReadLString(area, 8)
    local tick = IEex_GetGameTick()
    for _,part in ipairs({{"I2PTKRG",30,"RG",0}}) do
        local key = areaName .. ":" .. target .. ":" .. part[3]
        local name = "I2PTK" .. part[3] .. "_" .. target
        local entry = I2PEB_PortalStatics[key]
        local static = entry and IEex_GetActorShare(entry.id) or 0
        if static <= 0 or IEex_ReadDword(static + 0x12) ~= area
            or IEex_ReadLString(static + 0x6E,32) ~= name then
            static = IEex_CreateStatic(area, {
                name=name, locX=x, locY=y, locZ=part[4],
                animationResRef=part[1], appearanceFlags=0x3
            })
            entry = {id=IEex_GetActorIDShare(static), name=name}
            I2PEB_PortalStatics[key] = entry
        end
        IEex_MoveStatic(static,x,y)
        IEex_WriteWord(static + 0x17E,0)
        IEex_WriteWord(static + 0x180,0)
        IEex_WriteWord(static + 0xA2,bit.bor(IEex_ReadWord(static + 0xA2,0),1))
        entry.expires = tick + part[2]
    end
end

-- Raise the private height modifiers over eight ticks (about half a second).
-- Start pulling only after the actual height reaches 40 (about 20 screen pixels).
-- A three-tick minimum gives the raised pose a visible lead-in without a 1s delay.
-- Match only this spell's explicitly tagged height effects, not Levitate/flight.
function I2PEB_SetTKLiftHeight(target, height)
    IEex_IterateActorEffects(target, function(eData)
        if IEex_ReadDword(eData + 0x10) == 288
            and IEex_ReadDword(eData + 0x20) == 190
            and IEex_ReadLString(eData + 0x30, 8) == "I2PTKUP" then
            local special = IEex_ReadDword(eData + 0x48)
            if special == 3 or special == 5 then
                IEex_WriteDword(eData + 0x1C, height)
            elseif special == 4 then
                IEex_WriteDword(eData + 0x1C, height + 2)
            end
        end
    end)
end
I2PEB_TKPending = I2PEB_TKPending or {}
function I2PTKLFT(effectData, creatureData)
    if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
    local target = IEex_GetActorIDShare(creatureData)
    local tick = IEex_GetGameTick()
    I2PEB_TKPending[target] = {
        source=IEex_ReadDword(effectData + 0x10C),
        earliest=tick + 3, expires=tick + 90, liftStart=tick,
        area=IEex_ReadDword(creatureData + 0x12)
    }
end
function I2PEB_ProcessTKPulls(tick)
    for target, entry in pairs(I2PEB_TKPending) do
        local targetData = IEex_IsSprite(target, false) and IEex_GetActorShare(target) or 0
        local sourceData = IEex_IsSprite(entry.source, false) and IEex_GetActorShare(entry.source) or 0
        if tick >= entry.expires or not IEex_IsSprite(target, false)
            or not IEex_IsSprite(entry.source, false)
            or targetData <= 0 or sourceData <= 0
            or IEex_ReadDword(targetData + 0x12) ~= entry.area
            or IEex_ReadDword(sourceData + 0x12) ~= entry.area
            or IEex_ReadSignedWord(targetData + 0x5C0, 0) <= 0
            or IEex_ReadSignedWord(sourceData + 0x5C0, 0) <= 0 then
            I2PEB_TKPending[target] = nil
        else
            local liftHeight = math.min(40, math.max(0, tick - entry.liftStart) * 5)
            I2PEB_SetTKLiftHeight(target, liftHeight)
            if tick >= entry.earliest and liftHeight >= 40
                and IEex_ReadSignedWord(targetData + 0x720, 0) >= 40 then
                I2PEB_TKPending[target] = nil
                local sx,sy = IEex_GetActorLocation(entry.source)
                local tx,ty = IEex_GetActorLocation(target)
                IEex_ApplyEffectToActor(target, {
                    opcode=402, target=2, timing=1, resist_dispel=2, resource="I2PTKPUL",
                    parent_resource="I2PTKPUL", source_id=entry.source, source_target=target,
                    source_x=sx, source_y=sy, target_x=tx, target_y=ty
                })
            end
        end
    end
end
