-- Writes one key of an online player's framework metadata, such as a need where Z.getFrameworkSchema says needs live
-- there. The framework sends the change to the player's client
---@param player Character | CharacterIdentifier | PlayerId
---@param key string
---@param value any
---@return boolean written @ False when the player is not online or the framework refused
function Functions.setPlayerMetadata(player, key, value)
    local plyId = Functions.getPlayerId(player)
    if (not plyId) then return false end

    if (Framework == "KORA") then return exports["kora_core"]:setMetaData(plyId, key, value) == true end

    if (Framework == "QBX") then
        exports["qbx_core"]:SetMetadata(plyId, key, value)

        return true
    end

    local character = Functions.getPlayerData(plyId)
    if (not character) then return false end

    if (Framework == "QB") then
        character.Functions.SetMetaData(key, value)

        return true
    end

    if (Framework == "ESX") then
        character.setMeta(key, value)

        return true
    end

    return false
end

return Functions.setPlayerMetadata