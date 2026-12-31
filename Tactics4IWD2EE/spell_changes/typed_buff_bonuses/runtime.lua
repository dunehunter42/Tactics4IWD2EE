-- Called once during the engine's stat-scaling pass when any marker is active.
-- Luck here is a modifier category, independent of the engine's Luck stat.
local name = "I2TBNSTK"
ex_noncumulative_opcode_functions[name] = true

local function addWord(sprite, offset, amount)
    if amount ~= 0 then
        IEex_WriteWord(sprite + offset, IEex_ReadSignedWord(sprite + offset, 0) + amount)
    end
end

function I2TBNSTK(effect, sprite, isSpecialCall)
    if not isSpecialCall then return end
    local actor = IEex_GetActorIDShare(sprite)
    local bless, chant, prayer, recitation, wrathBase, wrathExtra, hope = 0, 0, 0, 0, 0, 0, 0
    local insightAttack, insightAC, insightSaves, nativeInsightAttack = 0, 0, 0, 0
    IEex_IterateActorEffects(actor, function(entry)
        if IEex_ReadDword(entry + 0x10) ~= 500 then return end
        local resource = IEex_ReadLString(entry + 0x30, 8)
        if resource == "MEOP427" then
            -- Executioner's Eyes and high-level Kai share one native +4 AB.
            nativeInsightAttack = 4
        end
        if resource ~= name then return end
        local amount = IEex_ReadDword(entry + 0x1C)
        local kind = IEex_ReadDword(entry + 0x20)
        if kind == 1 then bless = math.max(bless, amount)
        elseif kind == 2 then chant = math.max(chant, amount)
        elseif kind == 3 then prayer = math.max(prayer, amount)
        elseif kind == 4 then recitation = math.max(recitation, amount)
        elseif kind == 5 then wrathBase = math.max(wrathBase, amount)
        elseif kind == 6 then wrathExtra = math.max(wrathExtra, amount)
        elseif kind == 7 then hope = math.max(hope, amount)
        elseif kind == 8 then insightAttack = math.max(insightAttack, amount)
        elseif kind == 9 then insightAC = math.max(insightAC, amount)
        elseif kind == 10 then insightSaves = math.max(insightSaves, amount)
        end
    end)

    -- Aid's native opcode includes HP and its own +1 AB, saves and damage.
    -- Count its contribution toward the morale maximum without reapplying it.
    local state = IEex_ReadDword(sprite + 0x920)
    local aid = bit.band(state, 0x08000000) ~= 0 and 1 or 0
    if bless > 0 then state = bit.bor(state, 0x00800000) end
    if chant > 0 then state = bit.bor(state, 0x01000000) end
    IEex_WriteDword(sprite + 0x920, state)

    local wrath = wrathBase + wrathExtra
    local attackAndSaves = math.max(bless, aid, wrath, hope) - aid
        + math.max(chant, prayer, recitation)
    local damage = math.max(aid, wrath, hope) - aid + math.max(chant, prayer)
    local additionalInsightAttack = math.max(insightAttack - nativeInsightAttack, 0)
    addWord(sprite, 0x92C, insightAC)
    addWord(sprite, 0x938, attackAndSaves + additionalInsightAttack)
    addWord(sprite, 0x93C, attackAndSaves + insightSaves)
    addWord(sprite, 0x93E, attackAndSaves + insightSaves)
    addWord(sprite, 0x940, attackAndSaves + insightSaves)
    addWord(sprite, 0x9A6, damage)
end
