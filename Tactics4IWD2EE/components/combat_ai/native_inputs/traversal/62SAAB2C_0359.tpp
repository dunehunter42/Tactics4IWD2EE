// Enhanced input first; native guards and all actions stay intact.
 SET i2t_native_traversal=0
 PATCH_IF i2t_native_traversal=0 BEGIN
  SET i2t_native_traversal=1
  REPLACE_BCS_BLOCK ~Tactics4IWD2EE/cre_fixes/target_traversal/62SAAB2C_0359_before.baf~ ~Tactics4IWD2EE/cre_fixes/target_traversal/62SAAB2C_0359_after.baf~ ON_MISMATCH SET i2t_native_traversal=0 END
 END
 PATCH_IF i2t_native_traversal=0 BEGIN
  SET i2t_native_traversal=1
  REPLACE_BCS_BLOCK ~Tactics4IWD2EE/components/combat_ai/native_inputs/traversal/62SAAB2C_0359_before.baf~ ~Tactics4IWD2EE/components/combat_ai/native_inputs/traversal/62SAAB2C_0359_after.baf~ ON_MISMATCH SET i2t_native_traversal=0 END
 END
 PATCH_IF i2t_native_traversal=0 BEGIN
  SET i2t_native_traversal=1
  REPLACE_BCS_BLOCK ~Tactics4IWD2EE/cre_fixes/target_traversal/62SAAB2C_0359_after.baf~ ~Tactics4IWD2EE/cre_fixes/target_traversal/62SAAB2C_0359_after.baf~ ON_MISMATCH SET i2t_native_traversal=0 END
 END
 PATCH_IF i2t_native_traversal=0 BEGIN
  SET i2t_native_traversal=1
  REPLACE_BCS_BLOCK ~Tactics4IWD2EE/components/combat_ai/native_inputs/traversal/62SAAB2C_0359_after.baf~ ~Tactics4IWD2EE/components/combat_ai/native_inputs/traversal/62SAAB2C_0359_after.baf~ ON_MISMATCH SET i2t_native_traversal=0 END
 END
 PATCH_IF i2t_native_traversal=0 BEGIN PATCH_FAIL ~Unknown native/enhanced traversal input; preserve current script.~ END
