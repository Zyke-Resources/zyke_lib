---@param player Character | CharacterIdentifier | PlayerId
---@param itemName string
---@param itemAmount integer
---@return boolean
function Functions.canCarryItem(player, itemName, itemAmount)
    local plyId = Functions.getPlayerId(player)
    if (not plyId) then return false end

    local _, normalizedName = Functions.getItem(itemName)
    if (not normalizedName) then
        error("^1[zyke_lib] Item not found: " .. itemName .. "^7")
        return false
    end

    itemName = normalizedName
    itemAmount = itemAmount or 1

    if (Inventory == "OX") then return exports["ox_inventory"]:CanCarryItem(plyId, itemName, itemAmount) and true or false end
    if (Inventory == "ONE") then return exports["one_inventory"]:CanCarryItem(plyId, itemName, itemAmount) end
    if (Inventory == "TGIANN") then return exports["tgiann-inventory"]:CanCarryItem(plyId, itemName, itemAmount) and true or false end
    if (Inventory == "QS") then return exports['qs-inventory']:CanCarryItem(plyId, itemName, itemAmount) and true or false end
    if (Inventory == "KORA") then return exports["kora_inventory"]:canCarry(plyId, itemName, itemAmount) == true end

    return true
end

return Functions.canCarryItem