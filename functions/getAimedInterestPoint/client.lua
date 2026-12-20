-- Aim sets judge the aim on an interval; this reads the result of the last judgement. Drawn by zyke_target
---@param id string @ Set identifier within the calling resource
---@return string? pointId
---@return string? optionId @ Selected option of the aimed point when it has options
function Functions.getAimedInterestPoint(id)
    if (GetResourceState("zyke_target") ~= "started") then return nil, nil end

    return exports["zyke_target"]:getAimedInterestPoint(id)
end

return Functions.getAimedInterestPoint