-- Interaction points are drawn by zyke_target
---@param id string @ Set identifier within the calling resource
function Functions.clearInterestPoints(id)
    if (GetResourceState("zyke_target") ~= "started") then return end

    exports["zyke_target"]:clearInterestPoints(id)
end

return Functions.clearInterestPoints