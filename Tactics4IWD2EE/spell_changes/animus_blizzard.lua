
-- Animus Blizzard keeps its own animation and matches Animus Blast's base radius.
IEex_MutatorGlobalFunctions["I2T_ANIMUS_BLIZZARD"] = {
    typeMutator = function(source, actor, missile, res) end,
    projectileMutator = function(source, actor, projectile, res)
        if ex_true_spell and ex_true_spell[res] then res = ex_true_spell[res] end
        if res ~= "USES013" or IEex_ReadWord(projectile + 0x6E, 0) + 1 ~= 349 then return end
        IEex_WriteWord(projectile + 0x2AE, 256)
    end,
    effectMutator = function(source, actor, projectile, effect) end,
}
