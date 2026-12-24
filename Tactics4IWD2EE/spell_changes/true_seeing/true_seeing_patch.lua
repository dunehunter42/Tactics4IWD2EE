-- A saved area retains the static eye but not its Lua expiration record.
-- Hide only our transient eye when constructed (including save reload).
-- I2ETSEYE explicitly activates a newly cast eye after construction returns.
IEex_AbsoluteOnce("I2T_TrueSeeingSavedEye",function()
    if IEex_Vanilla then return end
    local site=0x4CA5C8
    local expected={0x66,0x8B,0x8B,0xA6,0x00,0x00,0x00}
    for i,b in ipairs(expected) do
        if IEex_ReadByte(site+i-1,0)~=b then
            IEex_Error("True Seeing saved-eye fix: unexpected static constructor instructions.")
            return
        end
    end
    IEex_DisableCodeProtection()
    IEex_HookRestore(site,0,#expected,{[[
        9C
        81 7B 6E 49 32 45 54
        0F 85 >eye_done
        81 7B 72 53 45 59 45
        0F 85 >eye_done
        80 7B 76 5F
        0F 85 >eye_done
        81 BB 96 00 00 00 49 32 50 54
        0F 85 >eye_done
        81 BB 9A 00 00 00 53 45 59 45
        0F 85 >eye_done
        80 A3 A2 00 00 00 FE
        @eye_done
        9D
    ]]})
    IEex_EnableCodeProtection()
end)
