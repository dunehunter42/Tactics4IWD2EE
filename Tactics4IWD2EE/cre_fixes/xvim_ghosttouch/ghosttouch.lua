-- Tactics #2. Ignore only the native Ghostform physical-damage miss check,
-- and only for damage delivered by Xvim's private weapon resource.
local hooks=IEex_ScreenEffectsGlobalFunctions
if hooks.MEETHERE==I2TXvimGhostTouch then return end
local native=assert(hooks.MEETHERE,'Xvim Ghost Touch: native MEETHERE hook missing')
local weapons={I2TXVSWN=true,I2TXVSWH=true}
local function special(effect)
    local parent=IEex_ReadLString(effect+0x90,8):upper()
    if parent=='IEEX_DAM' then
        return weapons[IEex_ReadLString(effect+0x6C,8):upper()]
            or weapons[IEex_ReadLString(effect+0x74,8):upper()]
    end
    return weapons[parent]
end
local function filter(effect,p)
    if IEex_ReadDword(effect+0xC)==12 and special(effect) then
        local target=IEex_GetActorIDShare(p)
        if IEex_GetActorSpellState(target,189) and not IEex_GetActorSpellState(target,182) then
            local damage=IEex_ReadWord(effect+0x1E,0)
            if damage==0 or bit.band(damage,0xF90)~=0 then
                return false
            end
        end
    end
    return native(effect,p)
end
IEex_AddScreenEffectsGlobal('MEETHERE',filter)
I2TXvimGhostTouch=filter
