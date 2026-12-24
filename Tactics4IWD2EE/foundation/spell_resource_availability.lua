-- IEex_LuaTrigger helper: test whether the current script actor can cast a
-- memorized/known spell by resource name, including custom USWI/USPR spells.
function I2EEP_HaveSpellRES(spellRES)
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
