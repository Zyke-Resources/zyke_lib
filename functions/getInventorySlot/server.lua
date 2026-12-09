---@param plyId integer
---@param slot integer
---@return Item? item
function Functions.getInventorySlot(plyId, slot)
    if (Inventory == "OX") then
        return Formatting.formatItem(exports["ox_inventory"]:GetSlot(plyId, slot))
    elseif (Inventory == "ONE") then
        return Formatting.formatItem(exports["one_inventory"]:GetSlot(plyId, slot))
    elseif (Inventory == "KORA") then
        return Formatting.formatItem(exports["kora_inventory"]:getItemBySlot(plyId, slot))
    elseif (Inventory == "TGIANN") then
        -- An empty slot comes back as {amount = 0}
        local slotItem = exports["tgiann-inventory"]:GetItemBySlot(plyId, slot, nil)
        if (not slotItem or not slotItem.name) then return nil end

        return Formatting.formatItem(slotItem)
    elseif (Inventory == "CODEM") then
        return Formatting.formatItem(exports["codem-inventory"]:GetItemBySlot(plyId, slot))
    elseif (Inventory == "C8RE") then
        -- Player data only holds the items core_inventory loaded at login
        local slotItem = Formatting.formatItem(exports["core_inventory"]:getItemBySlot(plyId, slot))
        if (slotItem) then slotItem.slot = slot end

        return slotItem
    elseif (Inventory == "QS") then
        local playerItems = Functions.getPlayerItems(plyId)
        for i = 1, #playerItems do
            if (playerItems[i].slot == slot) then
                return playerItems[i]
            end
        end

        return nil
    end

    -- QB default or fallback
    if (Framework == "QB") then
        local playerItems = Functions.getPlayerItems(plyId)
        for i = 1, #playerItems do
            if (playerItems[i].slot == slot) then
                return playerItems[i]
            end
        end

        return nil
   end

   if (Framework == "KORA") then return Formatting.formatItem(exports["kora_core"]:getItemBySlot(plyId, slot)) end

   error("Your inventory does not support this function.")
end

return Functions.getInventorySlot