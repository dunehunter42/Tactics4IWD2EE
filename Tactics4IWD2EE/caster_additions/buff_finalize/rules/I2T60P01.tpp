// Audited conditions only; preserve all other branches and actions.
PATCH_IF (~%i2tf_condition%~ STRING_EQUAL_CASE ~SEE(NEARESTENEMYOF(MYSELF),0)LEVELINCLASSGT(MYSELF,20,SORCERER)!GLOBALTIMERNOTEXPIRED("US_PREPARE","LOCALS")~) BEGIN
 LPF I2TF_RemoveBuff INT_VAR i2tf_level=4 STR_VAR i2tf_pattern=~ReallyForceSpell(Myself,WIZARD_IMPROVED_INVISIBILITY)\|ReallyForceSpellRES("SPWI405",Myself)~ END
END
