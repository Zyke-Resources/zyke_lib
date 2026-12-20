-- The selection holds while the marker is expanded and starts over at the first option once it collapses. Drawn by
-- zyke_target
---@param id string @ Set identifier within the calling resource
---@param pointId string
---@return string? optionId
function Functions.getInterestPointOption(id, pointId)
    if (GetResourceState("zyke_target") ~= "started") then return nil end

    return exports["zyke_target"]:getInterestPointOption(id, pointId)
end

return Functions.getInterestPointOption