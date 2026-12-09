---@param player Character | CharacterIdentifier | PlayerId
---@param item string
---@param amount integer
---@param metadata table | nil @Unused?
---@return boolean
function Functions.removeItem(player, item, amount, metadata)
    local player = Functions.getPlayerData(player)
    if (not player) then return false end

    local toRemove = Formatting.formatItemInput(item, amount)

    if (Inventory == "ONE") then
        for i = 1, #toRemove do
            local success = exports["one_inventory"]:RemoveItem(Functions.getPlayerId(player), toRemove[i].name, toRemove[i].amount, metadata)
            if (not success) then return false end
        end

        return true
    elseif (Inventory == "KORA") then
        -- kora_inventory removes nothing when the player has too few
        local plyId = Functions.getPlayerId(player)

        for i = 1, #toRemove do
            if (exports["kora_inventory"]:removeItem(plyId, toRemove[i].name, toRemove[i].amount) ~= true) then return false end
        end

        return true
    elseif (Framework == "ESX") then
        for i = 1, #toRemove do
            player.removeInventoryItem(toRemove[i].name, toRemove[i].amount, metadata)
        end

        return true
    elseif (Framework == "QB") then
        -- If you are using QB, the default inventory doesn't handle multi-removal of unique items properly
        -- This may be fixed in later versions, but is a risk for older ones
        -- Check if the item is unique, and remove one at a time
        -- If it's not unique, just remove them normally

        for i = 1, #toRemove do
            local success = true
            local isUnique = Functions.isItemUnique(toRemove[i].name)

            if (isUnique) then
                for _ = 1, toRemove[i].amount do
                    local _success = player.Functions.RemoveItem(toRemove[i].name, 1)
                    if (not _success) then success = false end
                end
            else
                local _success = player.Functions.RemoveItem(toRemove[i].name, toRemove[i].amount)
                if (not _success) then success = false end
            end

            if (not success) then
                local identifier = Functions.getIdentifier(player)
                error(("CRITICAL ERROR! Attempting to remove %s from %s failed!"):format(toRemove[i], identifier))
            end
        end

        return true
    elseif (Framework == "QBX") then
        -- Qbox only runs with ox_inventory, which removes nothing when the player has too few
        local plyId = Functions.getPlayerId(player)

        for i = 1, #toRemove do
            if (not exports["ox_inventory"]:RemoveItem(plyId, toRemove[i].name, toRemove[i].amount, metadata)) then return false end
        end

        return true
    elseif (Framework == "KORA") then
        -- kora_core passes it on to kora_inventory, or takes it from its own inventory without it, removing nothing when
        -- the player has too few
        local plyId = Functions.getPlayerId(player)

        for i = 1, #toRemove do
            if (exports["kora_core"]:removeItem(plyId, toRemove[i].name, toRemove[i].amount) ~= true) then return false end
        end

        return true
    end

    return true
end

return Functions.removeItem