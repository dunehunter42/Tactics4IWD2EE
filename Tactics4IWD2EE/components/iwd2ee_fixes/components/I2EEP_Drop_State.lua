-- Experimental Ctrl-click drop, using CScreenInventory's native item transfer.
local pending
local function ctrlDown()
    return IEex_IsKeyDown(IEex_KeyIDS.LEFT_CTRL)
        or IEex_IsKeyDown(IEex_KeyIDS.RIGHT_CTRL)
end
local function inventoryEngine()
    local chitin = IEex_ReadDword(0x8CF6DC)
    if chitin == 0 then return 0 end
    return IEex_ReadDword(chitin + 0x1C68)
end
local function backpackControl(id)
    return (id >= 30 and id <= 45) or (id >= 73 and id <= 80)
end

function I2EEP_CtrlDropBegin(control)
    pending = nil
    if not ctrlDown() then return end
    local engine = inventoryEngine()
    if engine == 0 or IEex_GetActiveEngine() ~= engine then return end
    if IEex_GetCHUResrefFromEngine(engine) ~= "GUIINV" then return end
    if IEex_ReadDword(engine + 0x49C) ~= 0 then return end -- Popup stack
    if IEex_ReadDword(engine + 0x110) ~= 0 then return end -- Already holding an item
    local panel = IEex_GetControlPanel(control)
    if IEex_GetPanelID(panel) ~= 2 then return end
    if not backpackControl(IEex_GetControlID(control)) then return end
    pending = {control = control, engine = engine, portrait = IEex_ReadWord(engine + 0x28, 0)}
end

function I2EEP_CtrlDropFinish(control)
    local request = pending
    pending = nil
    if not request or request.control ~= control or not ctrlDown() then return end
    local engine = request.engine
    if inventoryEngine() ~= engine or IEex_GetActiveEngine() ~= engine then return end
    if IEex_ReadWord(engine + 0x28, 0) ~= request.portrait then return end
    if IEex_ReadDword(engine + 0x49C) ~= 0 then return end
    if IEex_ReadDword(engine + 0x110) == 0 then return end -- Pickup failed / empty slot
    local x, y = IEex_GetCursorXY()
    if not IEex_IsPointOverControl(control, x, y) then return end -- Ordinary dragging
    local game = IEex_GetGameData()
    if game == 0 then return end
    -- CScreenInventory::GetGroundContainer, CInfGame::GetContainerItemCount.
    local pile = IEex_Call(0x626940, {0, request.portrait}, engine, 0)
    if pile == -1 or pile == 0xFFFFFFFF then return end
    local count = bit.band(IEex_Call(0x5B7FF0, {pile}, game, 0), 0xFFFF)
    if count < 0 or count >= 32767 then return end
    local oldTop = IEex_ReadDword(engine + 0x454)
    -- Point ground control 68 at the first empty entry, so no ground item is picked up.
    IEex_WriteDword(engine + 0x454, count)
    local ok, err = pcall(function()
        IEex_Call(0x62F100, {}, engine, 0) -- Begin inventory update
        IEex_Call(0x62F360, {1, 0xFFFF, 1, 68}, engine, 0) -- Native whole-stack transfer
        IEex_Call(0x62F230, {}, engine, 0) -- Finish inventory update
    end)
    IEex_WriteDword(engine + 0x454, oldTop)
    IEex_PanelInvalidate(IEex_GetControlPanel(control))
    if not ok then
        print("I2EEP Ctrl-click drop: " .. tostring(err))
    elseif IEex_ReadDword(engine + 0x110) == 0 then
        IEex_DisplayString("Ctrl-click: item dropped")
    end
end
