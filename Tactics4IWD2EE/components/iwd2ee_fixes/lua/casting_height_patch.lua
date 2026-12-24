dofile("override/I2P_VisualOwner_Patch.lua")
IEex_AbsoluteOnce("I2PCVH_CastingHeight",function()
    if IEex_Vanilla then return end
    local signatures={
        {0x57D087,{0x8B,0x6F,0x0E,0x8B,0x4F,0x0A}},
        {0x57865B,{0x66,0x0F,0xB6,0x15,0x3C,0xBB,0x85,0x00}},
    }
    for _,s in ipairs(signatures) do
        for i,b in ipairs(s[2]) do
            if IEex_ReadByte(s[1]+i-1,0)~=b then error("Casting visuals: unexpected draw instructions") end
        end
    end
    local function dword(v)
        return string.format("%02X %02X %02X %02X",v%256,math.floor(v/256)%256,
            math.floor(v/65536)%256,math.floor(v/16777216)%256)
    end
    local function height(visualIsEDI)
        -- ECX = owner ID. Resolve with native array bounds and generation checks.
        return IEex_FlattenTable({[[
            83 F9 FF
            !je_dword >cvh_done
            85 C9
            !jl_dword >cvh_done
            8B 15 DC F6 8C 00
            85 D2
            !jz_dword >cvh_done
            8B 92 54 1C 00 00
            85 D2
            !jz_dword >cvh_done
            8B C1 C1 E8 10 25 FF 7F 00 00
            0F B7 9A 54 37 00 00
            3B C3
            !ja_dword >cvh_done
            66 85 C9
            !jl_dword >cvh_done
            66 3B 8A 56 37 00 00
            !jae_dword >cvh_done
            8B 92 4C 37 00 00
            85 D2
            !jz_dword >cvh_done
            8D 04 40 8D 14 82
            66 39 4A 06
            !jne_dword >cvh_done
            8B 52 08
            85 D2
            !jz_dword >cvh_done
            80 7A 04 31
            !jne_dword >cvh_done
            8B 42 12
        ]],visualIsEDI and "3B 47 12" or "3B 46 12",[[
            !jne_dword >cvh_done
            8B 52 0E
        ]]})
    end
    IEex_DisableCodeProtection()
    -- Preserve the native glow's own offset and terrain height; adjust only
    -- the local rendering Z, never its world position or persistent height.
    -- Actor +0xE is negative for elevation (EXSETZ writes -parameter1).
    -- Glow draws Y-Z, so Z must subtract actor height; transient Y adds it.
    IEex_HookAfterRestore(0x57D087,0,6,IEex_FlattenTable({[[
        9C 50 51 52 53
        8B 4F 76
    ]],height(true),[[
        2B EA
        @cvh_done
        5B 5A 59 58 9D
    ]]}))
    -- Actor-bound transient flashes share the creation-time owner event with #35.
    -- Unbound ground/area effects stay untouched. The complete native clipping
    -- and drawing path sees the adjusted Y, including the large-cell branch.
    IEex_HookAfterRestore(0x57865B,0,8,IEex_FlattenTable({[[
        9C 50 51 52 53
        8B 4E 5C
        83 F9 FF
        !je_dword >cvh_done
        8B C1 C1 E8 10 25 FF 7F 00 00
        8D 04 40 C1 E0 02
        05 ]],dword(I2PCVH_Records),[[
        39 08
        !jne_dword >cvh_done
        39 70 04
        !jne_dword >cvh_done
        8B 48 08
    ]],height(false),[[
        01 54 24 08
        01 54 24 38
        @cvh_done
        5B 5A 59 58 9D
    ]]}))
    IEex_EnableCodeProtection()
    print("Casting visuals: native casting glows and actor-bound spell flashes follow current actor elevation.")
end)

