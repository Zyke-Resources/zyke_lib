-- qb-inventory and kora_inventory run weapon items through a cancellable hook, so a blocked player's weapon is refused
-- before it is drawn; the client handles every other inventory (interfaces/weaponBlock/client.lua)
if (Inventory ~= "DEFAULT" and Inventory ~= "KORA") then return end

---@param payload {source: integer, item: {name: string, type: string}}
---@return boolean? allowed @ False cancels the use, nil leaves it alone
local function refuseWeaponUse(payload)
    if (payload.item.type ~= "weapon") then return nil end
    if (Player(payload.source).state["z:weaponsBlocked"] ~= true) then return nil end

    TriggerClientEvent("zyke_lib:WeaponUseRefused", payload.source)

    return false
end

-- AddHook is missing on older qb-inventory versions, and a missing export throws; the client
-- still puts the weapon away there
local function registerWeaponHook()
    if (GetResourceState("qb-inventory") ~= "started") then return end

    pcall(function()
        exports["qb-inventory"]:AddHook("ItemUsed", refuseWeaponUse)
    end)
end

-- kora_inventory treats an item as a weapon when its definition says so or its name starts with weapon_
---@param payload {source: integer, itemName: string}
---@return boolean? allowed @ False cancels the use, nil leaves it alone
local function refuseKoraWeaponUse(payload)
    local definition = Items[payload.itemName]
    if (definition?.type ~= "weapon" and not payload.itemName:find("^weapon_")) then return nil end
    if (Player(payload.source).state["z:weaponsBlocked"] ~= true) then return nil end

    TriggerClientEvent("zyke_lib:WeaponUseRefused", payload.source)

    return false
end

-- kora_inventory serves qb-inventory as well, its own usingItem hook is used there
local function registerKoraWeaponHook()
    if (GetResourceState("kora_inventory") ~= "started") then return end

    exports["kora_inventory"]:registerHook("usingItem", refuseKoraWeaponUse)
end

if (Inventory == "KORA") then
    registerKoraWeaponHook()
else
    registerWeaponHook()
end

-- Both inventories drop their hooks when they restart
---@param resourceName string
AddEventHandler("onResourceStart", function(resourceName)
    if (Inventory == "KORA") then
        if (resourceName == "kora_inventory") then registerKoraWeaponHook() end

        return
    end

    if (resourceName ~= "qb-inventory") then return end

    registerWeaponHook()
end)