-- Match the native actor-name/body split and the original combat-log control.
-- Native status messages use the actor's major-color palette for their name:
-- CGameSprite+0x5CA -> dword[0x85E8D8 + index*4] (e.g. native 0x7349A0).
function I2TSVMSG(text,actor)
    if I2TAG_QuietPrebuff and I2TAG_QuietPrebuff(actor) then return end
    local speaker=""
    local bodyColor=0x00BED7D7
    local nameColor=bodyColor
    if actor and IEex_IsSprite(actor,true) then
        speaker=IEex_GetActorName(actor)
        local p=IEex_GetActorShare(actor)
        local index=IEex_ReadByte(p+0x5CA,0)
        nameColor=IEex_ReadDword(0x85E8D8+index*4)
    end
    IEex_RunWithStackManager({
        {name="textChars",struct="string",constructor={luaArgs={text}}},
        {name="nameChars",struct="string",constructor={luaArgs={speaker}}},
        {name="textCString",struct="CString",constructor={variant="fromString",args={"textChars"}}},
        {name="nameCString",struct="CString",constructor={variant="fromString",args={"nameChars"}}},
    },function(manager)
        -- Same six-argument native DisplayText used by ordinary status messages.
        -- The control supplies the name separator and font layout; no font override.
        IEex_Call(0x692290,{0,-1,bodyColor,nameColor,manager:getAddress("textCString"),manager:getAddress("nameCString")},IEex_GetEngineWorld(),0)
    end)
end

