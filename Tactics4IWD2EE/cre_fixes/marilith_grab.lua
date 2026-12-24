-- Private Marilith Improved Grab. Native Grapple DC and target-side restraint.
-- Size uses current collision extents, so transformations are reflected.
function I2PMRSizeBonus(source, target)
    if not IEex_IsSprite(source,false) or not IEex_IsSprite(target,false) then return nil end
    local s=IEex_GetActorShare(source)
    local t=IEex_GetActorShare(target)
    local sa=IEex_ReadDword(s+0x50F0)
    local ta=IEex_ReadDword(t+0x50F0)
    if sa<=0 or ta<=0 then return nil end
    local ss=IEex_ReadDword(sa+0x10)
    local ts=IEex_ReadDword(ta+0x10)
    if ss<=0 or ts<=0 or ts>ss then return nil end
    return ts<ss and 4 or 0
end
function I2PMRCanGrab()
    local s=IEex_Lua_ActorID
    local t=IEex_ReadDword(IEex_GetActorShare(s)+0x34C)
    return I2PMRSizeBonus(s,t)~=nil
end
local function aliveTogether(source,target)
    if not IEex_IsSprite(source,false) or not IEex_IsSprite(target,false) then return false end
    local s,t=IEex_GetActorShare(source),IEex_GetActorShare(target)
    return IEex_ReadSignedWord(s+0x5C0,0)>0 and IEex_ReadSignedWord(t+0x5C0,0)>0
        and IEex_ReadDword(s+0x12)==IEex_ReadDword(t+0x12)
end
local function damage(source,target,multiplier)
    if not aliveTogether(source,target) then return end
    local mod=math.floor((IEex_GetActorFullStat(source,36)-10)/2)
    IEex_ApplyEffectToActor(target,{opcode=12,target=2,timing=1,
        parameter1=math.floor(mod*multiplier),parameter2=0,dicenumber=4,dicesize=6,
        resist_dispel=2,parent_resource="I2PMRCON",source_id=source,source_target=target})
end
local function constrict(source,target)
    if not aliveTogether(source,target) or I2PMRSizeBonus(source,target)==nil then return end
    damage(source,target,1.5)
    if not aliveTogether(source,target) then return end
    -- Native savebonus encodes DC minus 10; stat 95 is total class level.
    local savebonus=math.floor(IEex_GetActorStat(source,95)/2)
        + math.floor((IEex_GetActorFullStat(source,36)-10)/2)
    IEex_ApplyEffectToActor(target,{opcode=39,target=2,timing=0,duration=7,
        parameter2=1,savingthrow=4,savebonus=savebonus,resist_dispel=2,
        parent_resource="I2PMRCON",source_id=source,source_target=target})
end
-- Called last in the successful Grapple payload, after its native restraint marker.
function I2PMRST(effectData,creatureData)
    if IEex_CheckForEffectRepeat(effectData,creatureData) then return end
    local source=IEex_ReadDword(effectData+0x10C)
    local target=IEex_GetActorIDShare(creatureData)
    if not aliveTogether(source,target) then return end
    local marker=nil
    IEex_IterateActorEffects(target,function(e)
        if IEex_ReadDword(e+0x114)==0
            and IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==186
            and IEex_ReadLString(e+0x94,8)=="I2PMRGD"
            and IEex_ReadDword(e+0x110)==source then marker=e end
    end)
    if not marker then return end -- Immunity prevented the actual restraint.
    -- Store the next pulse in the saved effect, not a volatile Lua timer.
    IEex_WriteDword(marker+0x48,IEex_GetGameTick()+105)
    damage(source,target,0.5)
    constrict(source,target)
end
-- No hand-reservation effect: the Marilith's tail performs this Grab.
function I2PMRNOH(effectData,creatureData) end
function I2PMRConstrictTick(data)
    local target=IEex_GetActorIDShare(data)
    local due={}
    IEex_IterateActorEffects(target,function(e)
        if IEex_ReadDword(e+0x114)==0
            and IEex_ReadDword(e+0x10)==288 and IEex_ReadDword(e+0x20)==186
            and IEex_ReadLString(e+0x94,8)=="I2PMRGD" then
            local source=IEex_ReadDword(e+0x110)
            local nextTick=IEex_ReadDword(e+0x48)
            if not aliveTogether(source,target) then
                due[#due+1]={release=true}
            elseif nextTick>0 and IEex_GetGameTick()>=nextTick then
                IEex_WriteDword(e+0x48,IEex_GetGameTick()+105)
                due[#due+1]={source=source}
            end
        end
    end)
    for _,pulse in ipairs(due) do
        if pulse.release then I2PG_Release(target) else constrict(pulse.source,target) end
    end
end
ex_on_tick_functions["I2PMRConstrictTick"]=0

function I2PMRGR(effectData, creatureData)
	if IEex_CheckForEffectRepeat(effectData, creatureData) then return end
	local sourceID = IEex_ReadDword(effectData + 0x10C)
	if not IEex_IsSprite(sourceID, false) then return end
	local targetID = IEex_GetActorIDShare(creatureData)
	local sourceData = IEex_GetActorShare(sourceID)
    local sizeBonus = I2PMRSizeBonus(sourceID, targetID)
    if sizeBonus == nil then return end
	local spellRES = IEex_ReadLString(effectData + 0x18, 8)
	local savingthrow = bit.band(IEex_ReadDword(effectData + 0x3C), 0xFFFFFFE3)
	local savebonus = IEex_ReadDword(effectData + 0x40) + sizeBonus
	local saveBonusLevel = IEex_ReadByte(effectData + 0x45, 0x0)
	local parent_resource = IEex_ReadLString(effectData + 0x90, 8)
	local newSavingThrow = 0
	local saveBonusStatBonus = IEex_GetActorFullStat(sourceID, 36)
	local handsUsed = 0
	local spriteHands = 2
	local animation = IEex_ReadDword(sourceData + 0x5C4)
	if extra_hands[animation] ~= nil then
		spriteHands = extra_hands[animation]
	end
--	if IEex_GetActorSpellState(sourceID, 241) then
		IEex_IterateActorEffects(sourceID, function(eData)
			local theopcode = IEex_ReadDword(eData + 0x10)
			local theparameter1 = IEex_ReadDword(eData + 0x20)
			local theparameter2 = IEex_ReadDword(eData + 0x20)
			if theopcode == 288 and theparameter2 == 241 then
				local thesavingthrow = IEex_ReadDword(eData + 0x40)
				local thespecial = IEex_ReadByte(eData + 0x48, 0x0)
				if (thespecial >= 3 and thespecial <= 5 and theparameter1 ~= 41) then
					if bit.band(thesavingthrow, 0x20000) == 0 then
						handsUsed = handsUsed + 1
					else
						handsUsed = handsUsed + 2
					end
				end
			end
		end)
--	end
	if handsUsed >= spriteHands then
		IEex_ApplyEffectToActor(sourceID, {
["opcode"] = 139,
["target"] = 2,
["timing"] = 1,
["parameter1"] = ex_tra_917,
["parent_resource"] = "I2PMRGRB",
["source_id"] = sourceID
})
		return
	end
	IEex_ApplyEffectToActor(sourceID, {
["opcode"] = 139,
["target"] = 2,
["timing"] = 1,
["parameter1"] = ex_tra_916,
["parent_resource"] = "I2PMRGRB",
["source_id"] = sourceID
})
	if IEex_GetActorStat(sourceID, 40) > saveBonusStatBonus then
		saveBonusStatBonus = IEex_GetActorStat(sourceID, 40)
	end
	local stateValue = bit.bor(IEex_ReadDword(creatureData + 0x5BC), IEex_ReadDword(creatureData + 0x920))
	if IEex_CompareActorAllegiances(sourceID, targetID) < 1 or bit.band(stateValue, 0x29) == 0 then
		newSavingThrow = bit.bor(newSavingThrow, 0x8)
	end
	savebonus = savebonus + math.floor(IEex_GetActorBaseAttackBonus(sourceID, true) / 2) + math.floor((saveBonusStatBonus - 10) / 2)
	if handsUsed == 0 then
		savebonus = savebonus + 4
	end
	IEex_IterateActorEffects(sourceID, function(eData)
		local theopcode = IEex_ReadDword(eData + 0x10)
		local theparameter2 = IEex_ReadDword(eData + 0x20)
		local thesavingthrow = IEex_ReadDword(eData + 0x40)
		if theopcode == 288 and theparameter2 == 236 and bit.band(thesavingthrow, 0x10000) == 0 then
			local theparameter1 = IEex_ReadDword(eData + 0x1C)
			local theresource = IEex_ReadLString(eData + 0x30, 8)
			local thespecial = IEex_ReadDword(eData + 0x48)
			if bit.band(thesavingthrow, 0x20000) == 0 then
				if theresource == "" or theresource == parent_resource then
					savebonus = savebonus + theparameter1
				end
			end
		end
	end)
	local hasMirrorImage = false
	IEex_IterateActorEffects(targetID, function(eData)
		local theopcode = IEex_ReadDword(eData + 0x10)
		local theparameter2 = IEex_ReadDword(eData + 0x20)
		local thesavingthrow = IEex_ReadDword(eData + 0x40)
		if theopcode == 288 and theparameter2 == 236 and bit.band(thesavingthrow, 0x10000) > 0 then
			local theparameter1 = IEex_ReadDword(eData + 0x1C)
			local theresource = IEex_ReadLString(eData + 0x30, 8)
			local thespecial = IEex_ReadDword(eData + 0x48)
			if bit.band(thesavingthrow, 0x20000) == 0 then
				if theresource == "" or theresource == parent_resource then
					savebonus = savebonus + theparameter1
				end
			end
		elseif theopcode == 119 then
			hasMirrorImage = true
			local numImages = IEex_ReadDword(eData + 0x1C)
			if numImages > 0 then
				numImages = numImages - 1
			end
			IEex_WriteDword(eData + 0x1C, numImages)
			if numImages == 0 then
				IEex_WriteDword(eData + 0x114, 1)
			end
		end
	end)
	if hasMirrorImage then return end
	IEex_ApplyEffectToActor(targetID, {
["opcode"] = 288,
["target"] = 2,
["timing"] = 0,
["duration"] = 70,
["parameter1"] = -4,
["parameter2"] = 236,
["savingthrow"] = 0x10000,
["resource"] = "I2PMRGD",
["parent_resource"] = parent_resource,
["source_target"] = targetID,
["source_id"] = sourceID
})
		IEex_ApplyEffectToActor(targetID, {
["opcode"] = 500,
["target"] = 2,
["timing"] = 0,
["parameter2"] = 13,
["resource"] = "MESPLPR2",
["parent_resource"] = "I2PMRGD",
["source_target"] = targetID,
["source_id"] = sourceID
})
	IEex_ApplyEffectToActor(targetID, {
["opcode"] = 402,
["target"] = 2,
["timing"] = 0,
["duration"] = 4,
["savingthrow"] = newSavingThrow,
["savebonus"] = savebonus,
["resource"] = "I2PMRGD",
["parent_resource"] = "I2PMRGD",
["source_target"] = targetID,
["source_id"] = sourceID
})
end
