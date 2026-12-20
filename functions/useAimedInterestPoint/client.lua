-- For a key press on an aim set: an option with a submenu opens it, only an option that does something itself, or a
-- point without options, is handed back to run. Drawn by zyke_target
---@param id string @ Set identifier within the calling resource
---@return string? pointId @ Nil when nothing is aimed at or the press moved between menus
---@return string? optionId @ Selected option of the aimed point when it has options
function Functions.useAimedInterestPoint(id)
    if (GetResourceState("zyke_target") ~= "started") then return nil, nil end

    return exports["zyke_target"]:useAimedInterestPoint(id)
end

return Functions.useAimedInterestPoint