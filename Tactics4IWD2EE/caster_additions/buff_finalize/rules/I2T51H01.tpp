// Audited conditions only; preserve all other branches and actions.
PATCH_IF (~%i2tf_condition%~ STRING_EQUAL_CASE ~SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,12,MAGE)!GLOBALTIMERNOTEXPIRED("US_PREPARE","LOCALS")~) BEGIN
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=1 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,WIZARD_ARMOR)\|ReallyForceSpellRES("SPWI102",Myself)~ END
END
PATCH_IF (~%i2tf_condition%~ STRING_EQUAL_CASE ~SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,19,MAGE)!GLOBALTIMERNOTEXPIRED("US_PREPARE","LOCALS")~) BEGIN
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=1 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,WIZARD_ARMOR)\|ReallyForceSpellRES("SPWI102",Myself)~ END
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=8 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,WIZARD_MIND_BLANK)\|ReallyForceSpellRES("SPWI804",Myself)~ END
END
