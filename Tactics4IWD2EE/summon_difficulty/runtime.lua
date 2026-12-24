-- Called only at native opcode-12 difficulty entry for a non-party recipient.
-- Reuse the engine's multiplier; never multiply damage or apply another effect here.
function I2T_SummonUsesPartyDifficulty(sprite)
 if type(sprite)~='number' or sprite<=0 then return false end
 local ea=IEex_ReadByte(sprite+0x24,0)
 if ea<2 or ea>30 then return false end
 local actor=IEex_GetActorIDShare(sprite)
 if not IEex_IsSprite(actor,false) then return false end
 -- STATE_SUMMONED survives saving/loading; GENERAL_SUMMONED also covers clones.
 if IEex_GetActorState(actor,0x10000000) or IEex_ReadByte(sprite+0x25,0)==4 then return true end
 -- Some mod summons carry only IEex's native summoner link.
 local summoner=IEex_GetActorSummonerID(actor)
 return type(summoner)=='number' and summoner>0 and summoner~=actor and IEex_IsSprite(summoner,false)
end
