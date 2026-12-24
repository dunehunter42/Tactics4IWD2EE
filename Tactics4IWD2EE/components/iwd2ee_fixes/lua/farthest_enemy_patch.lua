-- Shared native area search: farthest mode starts with bestDistance=0.
-- Its two nearest-only vertical-distance cutoffs must not stop that search.
IEex_AbsoluteOnce("I2EEP_FarthestEnemyPruning", function()
    if IEex_Vanilla then return end
    local sites = {
        {address=0x46B612, proceed=0x46B625},
        {address=0x46B87F, proceed=0x46B892},
    }
    local checks = {
        {address=0x46B612, bytes={0x3B,0x74,0x24,0x18,0x7C,0x0D}},
        {address=0x46B87F, bytes={0x3B,0x74,0x24,0x18,0x7C,0x0D}},
        -- Verify the farthest-mode stack slot and zero-distance initialization.
        {address=0x46B545, bytes={0x8B,0x84,0x24,0xB8,0x00,0x00,0x00}},
        {address=0x46B564, bytes={0xC7,0x44,0x24,0x18,0x00,0x00,0x00,0x00}},
    }
    -- Validate every site before allocating or changing any executable code.
    for _,check in ipairs(checks) do
        for i,byte in ipairs(check.bytes) do
            if IEex_ReadByte(check.address+i-1,0) ~= byte then
                print("IWD2EE Patch #39 skipped: unexpected farthest-search instructions.")
                return
            end
        end
    end
    IEex_DisableCodeProtection()
    local ok,err = pcall(function()
        -- Assemble BOTH trampolines before writing either native entry.
        for _,site in ipairs(sites) do
            site.hook = IEex_WriteAssemblyAuto({
                "83 BC 24 B8 00 00 00 01", -- cmp dword ptr [esp+0xB8],1
                "!je_dword", {site.proceed,4,4},
                "3B 74 24 18",           -- Original nearest-mode comparison.
                "!jl_dword", {site.proceed,4,4},
                "!jmp_dword", {site.address+6,4,4},
            })
        end
        for _,site in ipairs(sites) do
            IEex_WriteAssembly(site.address, {
                "!jmp_dword", {site.hook,4,4}, "90",
            })
        end
    end)
    IEex_EnableCodeProtection()
    if not ok then
        print("IWD2EE Patch #39 assembly failed: "..tostring(err))
        return
    end
    print("IWD2EE Patch #39: farthest-search pruning fixed; nearest mode unchanged.")
end)
