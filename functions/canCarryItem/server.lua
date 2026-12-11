---@type {MaxWeight?: number, MaxSlots?: integer} | false | nil
local codemConfig = nil

-- codem-inventory exports no carry check and no limits, they are only in its config/config.lua
---@return {MaxWeight?: number, MaxSlots?: integer}? config
local function getCodemConfig()
    if (codemConfig == nil) then
        local chunk = LoadResourceFile("codem-inventory", "config/config.lua")
        -- Its own Config table, so a config that starts with Config = Config or {} never writes into ours
        local env = setmetatable({Config = {}}, {__index = _G})
        local func = chunk and load(chunk, "@@codem-inventory/config/config.lua", "t", env)
        local success = func and pcall(func)
        local config = success and rawget(env, "Config")

        codemConfig = type(config) == "table" and tonumber(config.MaxWeight) and config or false
        if (not codemConfig) then print("^3[zyke_lib] Could not read Config.MaxWeight from codem-inventory/config/config.lua, carry checks answer yes^7") end
    end

    return codemConfig or nil
end

-- Weight and slots as codem-inventory counts them, in grams
---@param plyId PlayerId
---@param itemName string
---@param itemAmount integer
---@return boolean canCarry
local function canCodemCarry(plyId, itemName, itemAmount)
    local config = getCodemConfig()
    if (not config) then return true end

    local inventory = exports["codem-inventory"]:GetInventory(nil, plyId) or {}
    local item = Functions.getItem(itemName)
    local weight = (exports["codem-inventory"]:GetTotalWeight(inventory) or 0) + (item?.weight or 0) * itemAmount
    if (weight > config.MaxWeight) then return false end

    local maxSlots = tonumber(config.MaxSlots)
    if (not maxSlots) then return true end

    local usedSlots = 0
    for _, entry in pairs(inventory) do
        if (entry.name == itemName) then return true end

        usedSlots += 1
    end

    return usedSlots < maxSlots
end

-- Older qb-inventory has no CanAddItem, and a missing export throws
---@param plyId PlayerId
---@param itemName string
---@param itemAmount integer
---@return boolean canCarry
local function canQbCarry(plyId, itemName, itemAmount)
    if (GetResourceState("qb-inventory") ~= "started") then return true end

    local success, canCarry = pcall(function()
        return exports["qb-inventory"]:CanAddItem(plyId, itemName, itemAmount)
    end)

    return not success or canCarry == true
end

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
    if (Inventory == "CODEM") then return canCodemCarry(plyId, itemName, itemAmount) end

    if (Inventory == "DEFAULT") then
        if (Framework == "QB") then return canQbCarry(plyId, itemName, itemAmount) end

        -- ESX before 1.2 counted items against a limit and has no canCarryItem
        if (Framework == "ESX") then
            local xPlayer = Functions.getPlayerData(plyId)
            if (not xPlayer) then return false end
            if (not xPlayer.canCarryItem) then return true end

            return xPlayer.canCarryItem(itemName, itemAmount) == true
        end
    end

    return true
end

return Functions.canCarryItem