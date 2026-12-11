-- TGIANN keeps the 0-100 durability in durabilityPercent and sets durability itself, as the decay timestamp
---@param metadata? table<string, any>
---@return table<string, any>? info
local function getTgiannInfo(metadata)
    if (not metadata or metadata.durability == nil) then return metadata end

    local info = {}
    for k, v in pairs(metadata) do
        info[k] = v
    end

    info.durabilityPercent = metadata.durability
    info.durability = nil

    return info
end

---@param player Character | CharacterIdentifier | PlayerId
---@param item string | table @ An item name, or a list of items as formatItemInput takes them
---@param amount integer
---@param metadata table<string, any> | nil
---@return boolean? success
function Functions.addItem(player, item, amount, metadata)
    local player = Functions.getPlayerData(player)
    if (not player) then return end

    local items = Formatting.formatItemInput(item, amount, metadata)

    for i = 1, #items do
        if (Inventory == "TGIANN") then items[i].metadata = getTgiannInfo(items[i].metadata) end

        if (Inventory == "CODEM") then
            -- True when added, as CodeM's own es_extended passes it on from addInventoryItem
            if (not exports["codem-inventory"]:AddItem(Functions.getPlayerId(player), items[i].name, items[i].amount, nil, items[i].metadata)) then return false end
        elseif (Inventory == "ONE") then
            local success = exports["one_inventory"]:AddItem(Functions.getPlayerId(player), items[i].name, items[i].amount, items[i].metadata)
            if (not success) then return false end
        elseif (Inventory == "QS") then
            exports['qs-inventory']:AddItem(Functions.getPlayerId(player), items[i].name, items[i].amount, nil, items[i].metadata)
        elseif (Inventory == "KORA") then
            -- False with a reason when it does not fit, nothing is added then
            if (exports["kora_inventory"]:addItem(Functions.getPlayerId(player), items[i].name, items[i].amount, nil, items[i].metadata) ~= true) then return false end
        elseif (Framework == "ESX") then
            -- ox_inventory under ESX answers false when it does not fit, older ESX answers nothing and ESX alone adds past its weight limit
            if (player.addInventoryItem(items[i].name, items[i].amount, items[i].metadata) == false) then return false end
        elseif (Framework == "QB") then
            -- False when the inventory refuses it, such as when it is full
            if (not player.Functions.AddItem(items[i].name, items[i].amount, nil, items[i].metadata)) then return false end
        elseif (Framework == "QBX") then
            -- Qbox only runs with ox_inventory
            if (not exports["ox_inventory"]:AddItem(Functions.getPlayerId(player), items[i].name, items[i].amount, items[i].metadata)) then return false end
        elseif (Framework == "KORA") then
            -- kora_core passes it on to kora_inventory, or adds it to its own inventory without it
            if (exports["kora_core"]:addItem(Functions.getPlayerId(player), items[i].name, items[i].amount, nil, items[i].metadata) ~= true) then return false end
        end
    end

    return true
end

return Functions.addItem