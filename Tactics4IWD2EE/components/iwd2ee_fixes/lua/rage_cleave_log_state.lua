-- Logging only: never select targets, roll dice or apply effects here.
local function report(actor,target,mode)
    local actorID=IEex_GetActorIDShare(actor)
    local prefix=IEex_GetActorName(actorID).."- Cleaving (Greatsword of Rage +5): "
    if target==-1 then
        IEex_DisplayString(prefix.."triggered; no eligible nearby target")
    else
        IEex_DisplayString(prefix.."extra attack "..mode.." -> "..IEex_GetActorName(target))
    end
end
function I2P_RageCleaveNative(effect,actor,target)
    if string.upper(IEex_ReadLString(effect+0x90,8))~="00SWDT94" then return end
    report(actor,target,"queued")
end
function I2P_RageCleaveLua(source,target,res)
    if string.upper(res)~="00SWDT94" then return end
    report(IEex_GetActorShare(source),target,"added")
end
