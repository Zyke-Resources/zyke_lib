-- Shakes a point's expanded prompt, such as when the player can't do its action right now. Drawn by zyke_target
---@param id string @ Set identifier within the calling resource
---@param pointId string
function Functions.shakeInterestPoint(id, pointId)
    if (GetResourceState("zyke_target") ~= "started") then return end

    exports["zyke_target"]:shakeInterestPoint(id, pointId)
end

return Functions.shakeInterestPoint