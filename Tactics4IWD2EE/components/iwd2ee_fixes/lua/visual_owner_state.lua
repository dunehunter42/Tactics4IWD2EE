-- Creation-only dispatch shared by #28 and #35, without rendering-time Lua.
function I2P_NotifyVisualOwner(visual,sprite)
    if I2PTSV_BindVisual then I2PTSV_BindVisual(visual,sprite) end
    if I2PCVH_BindVisual then I2PCVH_BindVisual(visual,sprite) end
end
