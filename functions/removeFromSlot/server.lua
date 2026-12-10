-- For qs-inventory and codem-inventory, whose docs do not say what RemoveItem returns once it removed something
---@param plyId PlayerId | string
---@param item string
---@param slot integer
---@return integer amount @ 0 when the slot is empty or holds another item
local function getSlotAmount(plyId, item, slot)
    -- Only player inventories can be read by slot here, so a container is never removed from
    if (type(plyId) == "string") then return 0 end

    local slotItem = Functions.getInventorySlot(plyId, slot)
    if (not slotItem or slotItem.name ~= item) then return 0 end

    return slotItem.amount
end

-- For a call without a slot and for an inventory without slots, where the first matching items are taken instead
---@param plyId PlayerId | string
---@param item string
---@param amount integer
---@return boolean removed
local function removeByName(plyId, item, amount)
    if (type(plyId) == "string") then return false end
    if (not Functions.hasItem(plyId, item, amount)) then return false end

    return Functions.removeItem(plyId, item, amount)
end

---@param plyId PlayerId | string @ Player or container inventory identifier
---@param item string
---@param amount integer
---@param slot? integer @ Without one, or on an inventory without slots, the first matching items are taken
---@return boolean removed
---@return string? reason
function Functions.removeFromSlot(plyId, item, amount, slot)
    local _, itemName = Functions.getItem(item)
    item = itemName or item

    if (not slot) then return removeByName(plyId, item, amount) end

    if (Inventory == "OX") then
        -- Returns true, or false with ox_inventory's reason such as no_item_in_slot
        return exports["ox_inventory"]:RemoveItem(plyId, item, amount, nil, slot)
    elseif (Inventory == "ONE") then
        return exports["one_inventory"]:RemoveItem(plyId, item, amount, nil, slot)
    elseif (Inventory == "TGIANN") then
        return exports["tgiann-inventory"]:RemoveItem(plyId, item, amount, slot) == true
    elseif (Inventory == "KORA") then
        -- Refuses a slot holding another item or too few, with kora_inventory's reason such as item not in slot
        if (type(plyId) == "string") then return Functions.stash.removeItem(plyId, item, amount, slot) end

        return exports["kora_inventory"]:removeItem(plyId, item, amount, slot)
    elseif (Inventory == "QS") then
        local held = getSlotAmount(plyId, item, slot)
        if (held < amount) then return false end

        exports["qs-inventory"]:RemoveItem(plyId, item, amount, slot)

        return getSlotAmount(plyId, item, slot) < held
    elseif (Inventory == "C8RE") then
        local slotItem = exports["core_inventory"]:getItemBySlot(plyId, slot)
        if (not slotItem or slotItem.name ~= item or not slotItem.id) then return false end

        -- Takes the stack's unique id, not a slot
        return exports["core_inventory"]:removeItemExact("content-" .. Z.getIdentifier(plyId), slotItem.id, amount) == true
    elseif (Inventory == "CODEM") then
        local held = getSlotAmount(plyId, item, slot)
        if (held < amount) then return false end

        exports["codem-inventory"]:RemoveItem(plyId, item, amount, slot)

        return getSlotAmount(plyId, item, slot) < held
    end

    local player = Functions.getPlayerData(plyId)
    if (not player) then return false, Functions.debug.internal("Player not found (CRITICAL!)") end

    if (Framework == "QB") then
        local inv = player.PlayerData.items

        for i, itemData in pairs(inv) do
            if (itemData.slot == slot) then
                if (itemData.name ~= item or itemData.amount < amount) then return false end

                itemData.amount = itemData.amount - amount
                if (itemData.amount <= 0) then inv[i] = nil end

                player.Functions.SetPlayerData("items", inv)

                return true
            end
        end

        return false
    end

    -- kora_core's own inventory empties a slot holding less than the amount and falls back to any slot, so the slot is
    -- checked first, in the same tick as the removal
    if (Framework == "KORA") then
        local slotItem = exports["kora_core"]:getItemBySlot(plyId, slot)
        if (not slotItem or slotItem.name ~= item or (slotItem.amount or 0) < amount) then return false end

        return exports["kora_core"]:removeItem(plyId, item, amount, slot) == true
    end

    return removeByName(plyId, item, amount)
end

return Functions.removeFromSlot