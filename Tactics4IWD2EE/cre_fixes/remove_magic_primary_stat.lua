-- Tactics #2: restore the casting-ability bonus lost by classless I2PW352 calls.
-- Do not change ordinary Remove Magic or effects with a native DC power/class.
if MESPLSAV == I2TRemoveMagicPrimaryStat then return end
local native = assert(MESPLSAV, 'Remove Magic: MESPLSAV missing')
local classes = {
    {106,38}, -- Wizard / Intelligence
    {105,42}, -- Sorcerer / Charisma
    {97,42},  -- Bard / Charisma
    {98,39},  -- Cleric / Wisdom
    {99,39},  -- Druid / Wisdom
    {102,39}, -- Paladin / Wisdom
    {103,39}, -- Ranger / Wisdom
}
local function primaryScore(source)
    local level, score = 0, 0
    for _, entry in ipairs(classes) do
        local n = IEex_GetActorStat(source, entry[1])
        if n > 0 then
            local ability = IEex_GetActorStat(source, entry[2])
            if n > level or (n == level and ability > score) then
                level, score = n, ability
            end
        end
    end
    -- Innate/psionic callers without a spellcasting class use their best mental stat.
    if level == 0 then
        score = math.max(IEex_GetActorStat(source,38),
                         IEex_GetActorStat(source,39),
                         IEex_GetActorStat(source,42))
    end
    return score
end
local function corrected(effect, creature)
    if IEex_ReadLString(effect+0x90,8):upper() ~= 'I2PW352'
        or IEex_ReadByte(effect+0xC5,0) ~= 0
        or IEex_ReadDword(effect+0x14) ~= 0 then
        return native(effect, creature)
    end
    local source = IEex_ReadDword(effect+0x10C)
    if not IEex_IsSprite(source,true) then return native(effect,creature) end
    local bonus = IEex_ReadDword(effect+0x40)
    IEex_WriteDword(effect+0x40, bonus + math.floor((primaryScore(source)-10)/2))
    local ok, result = pcall(native, effect, creature)
    IEex_WriteDword(effect+0x40, bonus)
    if not ok then error(result,0) end
    return result
end
I2TRemoveMagicPrimaryStat = corrected
MESPLSAV = corrected
