-- Opcode 166, parameter2=1: retain the greater value at both native writes.
-- Temporary effects are not removed or rewritten, so expiry/dispel still works.
IEex_AbsoluteOnce("I2EEP_SpellResistanceMax", function()
    if IEex_Vanilla then return end
    local sites = {
        {address=0x4BDD35, bytes={0x8A,0x57,0x18,0x88,0x96,0xF5,0x05,0,0}, code={
            "8A 57 18",                       -- mov dl,[edi+18]
            "3A 96 F5 05 00 00",             -- cmp dl,[esi+5F5] (signed base SR)
            "!jle_dword", {0x4BDD3E,4,4},
            "88 96 F5 05 00 00",             -- native permanent assignment
            "!jmp_dword", {0x4BDD3E,4,4},
        }},
        {address=0x4BDD4C, bytes={0x66,0x8B,0x47,0x18,0x66,0x89,0x86,0x4A,0x09,0,0}, code={
            "66 8B 47 18",                   -- mov ax,[edi+18]
            "66 3B 86 4A 09 00 00",          -- cmp ax,[esi+94A] (signed derived SR)
            "!jle_dword", {0x4BDD57,4,4},
            "66 89 86 4A 09 00 00",          -- native temporary assignment
            "!jmp_dword", {0x4BDD57,4,4},
        }},
    }
    -- Both locations are reached only for set mode; additive mode stays native.
    local checks = {
        {address=0x4BDD25,bytes={0x8B,0x47,0x1C,0x83,0xE8,0,0x74,0x2C,0x48,0x75,0x58}},
        {address=0x4BDD30,bytes={0x39,0x5F,0x20,0x75,0x17}},
    }
    for _,site in ipairs(sites) do table.insert(checks,site) end
    for _,check in ipairs(checks) do
        for i,b in ipairs(check.bytes) do
            if IEex_ReadByte(check.address+i-1,0) ~= b then
                print("IWD2EE Patch #40 skipped: unexpected spell-resistance instructions.")
                return
            end
        end
    end
    IEex_DisableCodeProtection()
    local ok,err=pcall(function()
        for _,site in ipairs(sites) do site.hook=IEex_WriteAssemblyAuto(site.code) end
        for _,site in ipairs(sites) do
            local code={"!jmp_dword",{site.hook,4,4}}
            for i=6,#site.bytes do table.insert(code,"90") end
            IEex_WriteAssembly(site.address,code)
        end
    end)
    IEex_EnableCodeProtection()
    if not ok then print("IWD2EE Patch #40 assembly failed: "..tostring(err));return end
    print("IWD2EE Patch #40: set spell resistance retains the higher value.")
end)
