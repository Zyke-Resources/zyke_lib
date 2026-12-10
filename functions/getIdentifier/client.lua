---@return string | nil
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getIdentifier()
    -- There is no player data before a character is chosen
    local playerData = Functions.getPlayerData()
    if (not playerData) then return nil end

    if (Framework == "ESX") then return playerData.identifier end
    if (Framework == "QB" or Framework == "QBX" or Framework == "KORA") then return playerData.citizenid end

    return nil
end

return Functions.getIdentifier