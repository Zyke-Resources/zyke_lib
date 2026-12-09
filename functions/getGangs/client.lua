-- Returns a raw table of the gangs

---@return table @Raw table of gangs
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getGangs()
    if (GangSystem == "pug") then return {} end
    if (Framework == "QB") then return QB.Shared.Gangs or {} end
    if (Framework == "QBX") then return exports["qbx_core"]:GetGangs() end

    if (Framework == "KORA") then
        -- Kora lists its gangs in an array, they are keyed by name here as the other frameworks key them
        local gangs = {}
        for _, gang in ipairs(exports["kora_core"]:allShared("gangs")) do gangs[gang.name] = gang end

        return gangs
    end

    return {}
end

return Functions.getGangs