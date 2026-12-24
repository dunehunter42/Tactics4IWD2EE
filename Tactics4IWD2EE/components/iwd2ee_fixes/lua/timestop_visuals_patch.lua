dofile("override/I2P_VisualOwner_Patch.lua")
IEex_AbsoluteOnce("I2EEP_TimeStopVisualPause",function()
    if IEex_Vanilla then return end
    local sites={
        {address=0x7039BC,bytes={0x8A,0x90,0xE4,0x48,0x00,0x00},setPaused="B2 01"},
        {address=0x708DA9,bytes={0x8A,0x88,0xE4,0x48,0x00,0x00},setPaused="B1 01"},
        {address=0x709482,bytes={0x8A,0x88,0xE4,0x48,0x00,0x00},setPaused="B1 01"},
        {address=0x70FC5D,bytes={0x8A,0x88,0xE4,0x48,0x00,0x00},setPaused="B1 01"},
        {address=0x4CA970,bytes={0x83,0xEC,0x4C,0x8B,0x44,0x24,0x54},static=true},
        -- CGameSprite / CGameAIBase PlayVisualEffect factory returns.




        -- Effect-235 application and native sprite feedback visuals.


        -- Lock native BAM frames at drawing, without waiting for AIUpdate.
        {address=0x578480,bytes={0x8B,0x44,0x24,0x08,0x83,0xEC,0x50},visualDraw=true},
        {address=0x57CFB0,bytes={0x8B,0x44,0x24,0x08,0x83,0xEC,0x68},visualDraw=true},
        -- Native CGameAnimation and CGameCastingGlow AIUpdate.
        {address=0x57E580,bytes={0xA1,0xDC,0xF6,0x8C,0x00},visual=true},
        {address=0x57CEE0,bytes={0xA1,0xDC,0xF6,0x8C,0x00},visual=true},
    }
    for _,site in ipairs(sites) do
        for i,byte in ipairs(site.bytes) do
            if IEex_ReadByte(site.address+i-1,0)~=byte then
                print("IWD2EE Patch #35 skipped: unexpected visual pause instructions.")
                return
            end
        end
    end
    -- Fast native gate: no Lua call, hash lookup or effect iteration while idle.
    -- The deadline comparison closes the gate on expiry even in a cutscene.
    local function dword(value)
        return string.format("%02X %02X %02X %02X", value%256,
            math.floor(value/256)%256, math.floor(value/65536)%256,
            math.floor(value/16777216)%256)
    end
    local function gated(body)
        return IEex_FlattenTable({[[
            9C 50 52
            A1 ]],dword(I2PTSV_StopMemory),[[
            85 C0
            !jz_dword >i2ptsv_gate_skip
            8B 15 DC F6 8C 00
            85 D2
            !jz_dword >i2ptsv_gate_skip
            8B 92 54 1C 00 00
            85 D2
            !jz_dword >i2ptsv_gate_skip
            3B 82 78 1B 00 00
            !jle_dword >i2ptsv_gate_skip
            5A 58 9D
        ]],body,[[
            !jmp_dword >i2ptsv_gate_done
            @i2ptsv_gate_skip
            5A 58 9D
            @i2ptsv_gate_done
        ]]})
    end
    IEex_DisableCodeProtection()
    for _,site in ipairs(sites) do
        if site.visualDraw then
            IEex_HookRestore(site.address,0,#site.bytes,gated(IEex_FlattenTable({[[
                !push_registers_iwd2
            ]],IEex_GenLuaCall("I2PTSV_FreezeVisualFrame",{
                ["args"]={{"!push(ecx)"}},
            }),[[
                @call_error
                !pop_registers_iwd2
            ]]})))
        elseif site.visual then
            IEex_HookRestore(site.address,0,#site.bytes,gated(IEex_FlattenTable({[[
                !push_registers_iwd2
            ]],IEex_GenLuaCall("I2PTSV_FrozenVisual",{
                ["args"]={{"!push(ecx)"}},
                ["returnType"]=IEex_LuaCallReturnType.Boolean,
            }),[[
                !test_eax_eax
                !jz_dword >normal_visual
                !pop_registers_iwd2
                !ret
                @call_error
                @normal_visual
                !pop_registers_iwd2
            ]]})))
        elseif site.static then
            IEex_HookRestore(site.address,0,#site.bytes,gated(IEex_FlattenTable({[[
                !push_registers_iwd2
            ]],IEex_GenLuaCall("I2PTSV_FreezeStaticFrame",{
                ["args"]={{"!push(ecx)"}},
            }),[[
                @call_error
                !pop_registers_iwd2
            ]]})))
        else
            IEex_HookAfterRestore(site.address,0,#site.bytes,gated(IEex_FlattenTable({[[
                !push_registers_iwd2
            ]],IEex_GenLuaCall("I2PTSV_FrozenSprite",{
                ["args"]={{"!push(esi)"}},
                ["returnType"]=IEex_LuaCallReturnType.Boolean,
            }),[[
                !test_eax_eax
                !jz_dword >normal_pause
                !pop_registers_iwd2
            ]],site.setPaused,[[
                !jmp_dword >done
                @call_error
                @normal_pause
                !pop_registers_iwd2
                @done
            ]]})))
        end
    end
    IEex_EnableCodeProtection()
    print("IWD2EE Patch #35: affected-unit overlays, attached and native casting visuals pause (experimental).")
end)
