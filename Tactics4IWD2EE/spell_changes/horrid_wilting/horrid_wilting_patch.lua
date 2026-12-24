IEex_AbsoluteOnce("I2THW_AreaVisual",function()
    if IEex_Vanilla then return end
    -- CProjectileArea::OnArrival, after ESI has the projectile and before
    -- cloud/sound creation. No damage/range instructions are changed.
    local site=0x56F4AF
    local bytes={0x8B,0x96,0x66,0x01,0x00,0x00}
    for i,b in ipairs(bytes) do
        if IEex_ReadByte(site+i-1,0)~=b then
            print("Tactics Horrid Wilting visual skipped: unexpected OnArrival instructions.")
            return
        end
    end
    IEex_DisableCodeProtection()
    IEex_HookRestore(site,0,#bytes,IEex_FlattenTable({[[
        !push(eax)
        !push_registers_iwd2
    ]],IEex_GenLuaCall("I2THW_OnArrival",{
        ["args"]={{"!push(esi)"}},
    }),[[
        @call_error
        !pop_registers_iwd2
        !pop(eax)
    ]]}))
    IEex_EnableCodeProtection()
end)
