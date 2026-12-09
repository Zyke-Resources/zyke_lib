-- Returns a raw table of the gangs

---@return table @Raw table of gangs
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getGangs()
    if (GangSystem == "pug") then return {} end
    if (Framework == "QB") then return QB.Shared.Gangs or {} end
    if (Framework == "QBX") then return exports["qbx_core"]:GetGangs() end

    return {}
end

return Functions.getGangs