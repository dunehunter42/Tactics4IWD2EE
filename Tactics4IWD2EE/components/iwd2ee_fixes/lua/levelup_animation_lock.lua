-- Keep each character's base animation when level-up changes their class.
-- Set Enabled=0 in LevelupAnimationLock.ini and restart to disable.
local config_path = IEex_Helper_GetGameDirectory() .. "Override\\LevelupAnimationLock.ini"
local enabled = false
local saved_animation = nil
local restore_ticks = 0

function IEex_LevelupAnimationLock_Tick()
    if not enabled then return end
    local g_pBaldurChitin = IEex_ReadDword(0x8CF6DC)
    local levelUpData = IEex_ReadDword(g_pBaldurChitin + 0x1C60)
    if levelUpData > 0 then
        local actorID = IEex_ReadDword(levelUpData + 0x136)
        local panelID = IEex_GetEngineCharacterPanelID()
        if panelID == 54 then
            if saved_animation == nil or saved_animation.actorID ~= actorID then
                local share = IEex_GetActorShare(actorID)
                if share > 0 then
                    saved_animation = {
                        actorID = actorID,
                        animation = IEex_ReadDword(share + 0x5C4),
                    }
                    restore_ticks = 0
                end
            end
        elseif saved_animation ~= nil
            and saved_animation.actorID == actorID
            and (panelID <= 0 or panelID == 2)
            and restore_ticks == 0 then
            restore_ticks = 60
        end
    end

    if saved_animation ~= nil and restore_ticks > 0 then
        restore_ticks = restore_ticks - 1
        if restore_ticks <= 58 then
            local actorID = saved_animation.actorID
            local share = IEex_GetActorShare(actorID)
            if share > 0 then
                local currentAnimation = IEex_ReadDword(share + 0x5C4)
                if currentAnimation ~= saved_animation.animation then
                    IEex_ApplyEffectToActor(actorID, {
                        ["opcode"] = 53, ["target"] = 2, ["timing"] = 1,
                        ["parameter1"] = saved_animation.animation,
                        ["parameter2"] = 2, ["source_id"] = actorID,
                    })
                    IEex_ApplyEffectToActor(actorID, {
                        ["opcode"] = 53, ["target"] = 2, ["timing"] = 0,
                        ["duration"] = 0,
                        ["parameter1"] = saved_animation.animation,
                        ["parameter2"] = 0, ["source_id"] = actorID,
                    })
                    saved_animation = nil
                    restore_ticks = 0
                end
            end
        end
        if restore_ticks == 0 then
            saved_animation = nil
        end
    end
end

local function register_listener()
    enabled = not IEex_Vanilla and
        IEex_GetPrivateProfileInt("LevelupAnimationLock", "Enabled", 1, config_path) ~= 0
    saved_animation = nil
    restore_ticks = 0
    if enabled then
        IEex_AddInputStateListener("IEex_LevelupAnimationLock_Tick")
    end
end

function IEex_LevelupAnimationLock_Reload()
    register_listener()
    IEex_ReaddReloadListener("IEex_LevelupAnimationLock_Reload")
end

-- Input listeners run in Async. Define callbacks in both states, but register once there.
if not IEex_InSyncState then
    IEex_AbsoluteOnce("IEex_LevelupAnimationLock_Init", function()
        register_listener()
        print("IWD2EE Patch #23: level-up animation lock " .. (enabled and "enabled." or "disabled."))
        IEex_AddReloadListener("IEex_LevelupAnimationLock_Reload")
    end)
end
