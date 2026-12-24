-- #41: retain helpless auto-hit while using native threat/damage/feat logic.
IEex_AbsoluteOnce("I2P_HelplessCritical",function()
    if IEex_Vanilla then return end
    local sites={
        {address=0x73B8A0,bytes={0xB0,0x01,0xE9,0x99,0x0B,0,0},code={
            -- Enter native item demand/header setup. Other early auto-hit paths stay native.
            "!jmp_dword",{0x73B955,4,4},
        }},
        {address=0x73BE45,bytes={0x0F,0xBF,0xD0,0x0F,0xBF,0x44,0x24,0x28},code={[[
            F6 83 20 09 00 00 20
            0F 84 >ordinary_hit
            ]],"!jmp_dword",{0x73BE5E,4,4},[[
            @ordinary_hit
            0F BF D0 0F BF 44 24 28
            ]],"!jmp_dword",{0x73BE4D,4,4},
        }},
        {address=0x73BEBF,bytes={0x0F,0xBF,0x96,0x5C,0x09,0,0,0x52},code={[[
            F6 83 20 09 00 00 20
            0F 84 >ordinary_confirm
            8B 6C 24 30
            C6 44 24 13 01
            ]],"!jmp_dword",{0x73BEE4,4,4},[[
            @ordinary_confirm
            0F BF 96 5C 09 00 00 52
            ]],"!jmp_dword",{0x73BEC7,4,4},
        }},
        {address=0x73C195,bytes={0x66,0x83,0x7C,0x24,0x30,0x01},code={[[
            50
            8B 84 24 D0 00 00 00
            F6 80 20 09 00 00 20
            58
            0F 84 >ordinary_one
            ]],"!jmp_dword",{0x73C429,4,4},[[
            @ordinary_one
            66 83 7C 24 30 01
            ]],"!jmp_dword",{0x73C19B,4,4},
        }},
    }
    -- All signatures must match before any branch is changed.
    local checks={
        {address=0x73B897,bytes={0xF6,0x83,0x20,0x09,0,0,0x20,0x74,0x07}},
        {address=0x73BEB6,bytes={0xF6,0x83,0x9F,0x08,0,0,0x02,0x75,0x25}},
        {address=0x73BF3D,bytes={0x8B,0x8C,0x24,0xD8,0,0,0,0xC7,0x01,0x01,0,0,0}},
    }
    for _,site in ipairs(sites) do checks[#checks+1]=site end
    for _,check in ipairs(checks) do
        for i,b in ipairs(check.bytes) do
            if IEex_ReadByte(check.address+i-1,0)~=b then
                IEex_Error("Patch #41 helpless critical: unexpected attack instructions at "..string.format("%X",check.address))
                return
            end
        end
    end
    IEex_DisableCodeProtection()
    local ok,err=pcall(function()
        for _,site in ipairs(sites) do site.hook=IEex_WriteAssemblyAuto(site.code) end
        for _,site in ipairs(sites) do
            local code={"!jmp_dword",{site.hook,4,4}}
            for i=6,#site.bytes do code[#code+1]="90" end
            IEex_WriteAssembly(site.address,code)
        end
    end)
    IEex_EnableCodeProtection()
    if not ok then IEex_Error("Patch #41 assembly failed: "..tostring(err));return end
    print("IWD2EE Patch #41: helpless attacks auto-hit and use native critical threats; confirmation auto-succeeds.")
end)
