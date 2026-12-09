---@return table | nil
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getPlayerData()
    if (Framework == "ESX") then
        local player = ESX.GetPlayerData()

        return player
    elseif (Framework == "QB") then
        local player = QB.Functions.GetPlayerData()

        return player
    elseif (Framework == "QBX") then
        local player = exports["qbx_core"]:GetPlayerData()

        return player
    elseif (Framework == "KORA") then
        return exports["kora_core"]:getPlayerData()
    end

    return nil
end

return Functions.getPlayerData