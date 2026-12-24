// Audited conditions only; preserve all other branches and actions.
PATCH_IF (~%i2tf_condition%~ STRING_EQUAL_CASE ~SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,16,CLERIC)!GLOBALTIMERNOTEXPIRED("US_PREPARE","LOCALS")~) BEGIN
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=5 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,CLERIC_CHAOTIC_COMMANDS)\|ReallyForceSpellRES("SPPR508",Myself)~ END
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=5 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,CLERIC_IRON_SKINS)\|ReallyForceSpellRES("SPPR520",Myself)~ END
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=7 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,CLERIC_IMPERVIOUS_SANCTITY_OF_MIND)\|ReallyForceSpellRES("SPPR716",Myself)~ END
END
PATCH_IF (~%i2tf_condition%~ STRING_EQUAL_CASE ~SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,28,CLERIC)!GLOBALTIMERNOTEXPIRED("US_PREPARE","LOCALS")~) BEGIN
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=5 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,CLERIC_CHAOTIC_COMMANDS)\|ReallyForceSpellRES("SPPR508",Myself)~ END
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=5 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,CLERIC_IRON_SKINS)\|ReallyForceSpellRES("SPPR520",Myself)~ END
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=7 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,CLERIC_IMPERVIOUS_SANCTITY_OF_MIND)\|ReallyForceSpellRES("SPPR716",Myself)~ END
END
