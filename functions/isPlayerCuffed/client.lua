---@return boolean cuffed
function Functions.isPlayerCuffed()
    if (IsPedCuffed(PlayerPedId())) then return true end
    if (Framework ~= "QB" and Framework ~= "QBX" and Framework ~= "KORA") then return false end

    -- qb-policejob, qbx_police and kora_police keep the cuffs in metadata.ishandcuffed. Only read on QBCore, Qbox and
    -- Kora, as the player data is a copy of the whole table
    local player = Functions.getPlayerData()
    local metadata = player and player.metadata

    return type(metadata) == "table" and metadata.ishandcuffed == true
end

return Functions.isPlayerCuffed