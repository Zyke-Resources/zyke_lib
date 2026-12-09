---@return string | nil
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getIdentifier()
    if (Framework == "ESX") then return Functions.getPlayerData().identifier end
    if (Framework == "QB" or Framework == "QBX" or Framework == "KORA") then return Functions.getPlayerData().citizenid end

    return nil
end

return Functions.getIdentifier