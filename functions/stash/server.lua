Functions.stash = {}

local oneStashes = {}

---@type integer | nil
local qbInvMajor = nil

--- Returns the major version of qb-inventory if it can be determined, otherwise nil.
--- Result is cached after the first lookup.
---@return integer | nil
local function getQbInvMajor()
    if (qbInvMajor == nil) then
        local version = GetResourceMetadata("qb-inventory", "version", 0)
        local major = version and version:match("(%d+)")

        qbInvMajor = major and math.tointeger(major) or nil
    end

    return qbInvMajor
end

-- qb-inventory's stash items. 2.2.1 is the first version that saves a stash changed while nobody has it open, before it
-- the goods were gone after a restart. 1.x has no exports for a stash at all
local qbStashVersion = {2, 2, 1}

---@type table<string, {label: string, maxweight: integer, slots: integer, coords?: vector3, groups?: table<string, integer>}>
local qbStashes = {}

-- Milliseconds qb-inventory gets to read its stashes from the database after a start. Goods added to a stash it hasn't
-- read yet would replace what is saved
local qbLoadTime = 5000
local qbLoadedAt = GetGameTimer() + qbLoadTime

-- Metres a player may stand from a registered stash to open it, as in ox_inventory
local qbOpenRange = 10.0

---@type boolean?
local hasQbItems = nil

---@return boolean
local function usesQbItems()
    if (Inventory ~= "DEFAULT" or Framework ~= "QB" or GetResourceState("qb-inventory") ~= "started") then return false end
    if (hasQbItems ~= nil) then return hasQbItems end

    local major, minor, patch = (GetResourceMetadata("qb-inventory", "version", 0) or ""):match("(%d+)%.(%d+)%.?(%d*)")
    local version = {tonumber(major) or 0, tonumber(minor) or 0, tonumber(patch) or 0}

    hasQbItems = true

    for i = 1, #qbStashVersion do
        if (version[i] ~= qbStashVersion[i]) then
            hasQbItems = version[i] > qbStashVersion[i]

            break
        end
    end

    return hasQbItems
end

---@param id string
local function createQbStash(id)
    local stash = qbStashes[id]
    if (not stash) then return end

    exports["qb-inventory"]:CreateInventory(id, {label = stash.label, maxweight = stash.maxweight, slots = stash.slots})
end

-- qb-inventory saves a stash without its size and forgets it with every restart. The resource that registered the stash
-- gives it again, which can be another one than the resource that asks
---@param id string
---@return table? inventory
local function getQbStash(id)
    if (qbStashes[id]) then createQbStash(id) end

    local inventory = exports["qb-inventory"]:GetInventory(id)
    if (inventory and inventory.slots and inventory.maxweight) then return inventory end

    TriggerEvent("zyke_lib:QbStashNeeded", id)

    return exports["qb-inventory"]:GetInventory(id)
end

---@param id string
AddEventHandler("zyke_lib:QbStashNeeded", function(id)
    if (usesQbItems()) then createQbStash(id) end
end)

---@param resource string
AddEventHandler("onResourceStart", function(resource)
    if (resource ~= "qb-inventory") then return end

    qbLoadedAt = GetGameTimer() + qbLoadTime
    hasQbItems = nil
end)

-- A stash with gaps can come back from the database with its slots as text, qb-inventory then sees them as free and puts
-- a second item there, which replaces the first one at the next save
---@param id string
---@param inventory table
---@return table<integer, table> items
local function getQbItems(id, inventory)
    local items, others = {}, {}

    for key, item in pairs(inventory.items or {}) do
        if (type(item) == "table") then
            if (math.type(key) == "integer") then items[key] = item else others[#others + 1] = item end
        end
    end

    if (#others == 0) then return items end

    for i = 1, #others do
        local slot = math.tointeger(tonumber(others[i].slot)) or 1

        while (items[slot]) do slot += 1 end

        others[i].slot = slot
        items[slot] = others[i]
    end

    exports["qb-inventory"]:SetInventory(id, items, "zyke_lib: slots as numbers")

    return items
end

---@param a any
---@param b any
---@return boolean
local function isSame(a, b)
    if (type(a) ~= "table" or type(b) ~= "table") then return a == b end

    for key, value in pairs(a) do
        if (not isSame(value, b[key])) then return false end
    end

    for key in pairs(b) do
        if (a[key] == nil) then return false end
    end

    return true
end

-- qb-inventory stacks by name alone and drops the metadata of what it adds, so the slot is always ours to name
---@param id string
---@param name string
---@param count integer
---@param metadata? table
---@return boolean added
local function addQbItem(id, name, count, metadata)
    if (GetGameTimer() < qbLoadedAt) then return false end

    local inventory = getQbStash(id)
    if (not inventory or not inventory.slots) then return false end

    local items = getQbItems(id, inventory)
    local info = metadata or {}
    local slot

    for i = 1, inventory.slots do
        local item = items[i]

        if (not item) then
            slot = slot or i
        elseif (item.name == name and not item.unique and isSame(type(item.info) == "table" and item.info or {}, info)) then
            slot = i

            break
        end
    end

    if (not slot) then return false end

    return exports["qb-inventory"]:AddItem(id, name, count, slot, info, ResName) == true
end

-- SetInventory only changes what qb-inventory has in memory. Taking none of an item is what makes it save a closed stash
---@param id string
---@param items table<integer, table>
---@param item table @ Any of them
local function setQbItems(id, items, item)
    exports["qb-inventory"]:SetInventory(id, items, ResName)
    exports["qb-inventory"]:RemoveItem(id, item.name, 0, item.slot, ResName)
end

-- qb-inventory takes from one slot only. What was taken goes back when a later slot refuses
---@param id string
---@param name string
---@param count integer
---@param slot? integer
---@return boolean removed
local function removeQbItem(id, name, count, slot)
    if (slot) then return exports["qb-inventory"]:RemoveItem(id, name, count, slot, ResName) == true end

    local inventory = getQbStash(id)
    if (not inventory) then return false end

    local items = getQbItems(id, inventory)
    local stacks, total = {}, 0

    for _, item in pairs(items) do
        if (item.name == name) then
            stacks[#stacks + 1] = item
            total += item.amount
        end
    end

    if (total < count) then return false end

    table.sort(stacks, function(a, b) return a.slot < b.slot end)

    local left = count

    for i = 1, #stacks do
        local taken = math.min(left, stacks[i].amount)

        if (not exports["qb-inventory"]:RemoveItem(id, name, taken, stacks[i].slot, ResName)) then
            if (i > 1) then setQbItems(id, items, stacks[1]) end

            return false
        end

        left -= taken
        if (left <= 0) then break end
    end

    return true
end

---@param id string
---@param slot integer
---@param metadata table<string, any>
---@return boolean written
local function setQbMetadata(id, slot, metadata)
    if (GetGameTimer() < qbLoadedAt) then return false end

    local inventory = exports["qb-inventory"]:GetInventory(id)
    local items = inventory and getQbItems(id, inventory)
    local item = items and items[slot]
    if (not item) then return false end

    item.info = metadata

    setQbItems(id, items, item)

    return true
end

---@param id string @ Unique stash identifier
---@param label string @ Display label for the stash
---@param slots integer @ Number of slots
---@param weight integer @ Maximum weight in grams
---@param coords? vector3 @ Where the stash stands, ox_inventory and qb-inventory then refuse opens a player asks for from further away
---@param groups? table<string, integer> @ Lowest grade by job or gang name, ox_inventory and qb-inventory then refuse everyone else
function Functions.stash.register(id, label, slots, weight, coords, groups)
    if (Inventory == "OX") then
        -- ox_inventory resizes and relabels a stash that is already loaded, so a new size applies at once
        exports["ox_inventory"]:RegisterStash(id, label, slots, weight, nil, groups, coords)
    elseif (Inventory == "KORA") then
        exports["kora_inventory"]:RegisterStash(id, label, slots, weight, nil, nil, coords)
    elseif (Inventory == "ONE") then
        oneStashes[id] = {
            id = id,
            label = label,
            slots = slots,
            maxWeight = weight,
        }
    elseif (usesQbItems()) then
        qbStashes[id] = {label = label, slots = slots, maxweight = weight, coords = coords, groups = groups}

        createQbStash(id)
    end
end

if (Inventory == "ONE") then
    ---@param _ PlayerId
    ---@param id string
    ---@return table? stash
    Functions.callback.register(ResName .. ":GetOneStash", function(_, id)
        return oneStashes[id]
    end)
end

---@param id string @ Unique stash identifier
---@param plyId integer @ Server ID of the player to open the stash for
---@diagnostic disable-next-line: duplicate-set-field
function Functions.stash.open(id, plyId)
    if (Inventory == "OX") then
        return exports["ox_inventory"]:forceOpenInventory(plyId, "stash", id)
    elseif (Inventory == "KORA") then
        return exports["kora_inventory"]:stashOpen(plyId, id)
    elseif (Inventory == "ONE") then
        return exports["one_inventory"]:OpenInventory(plyId, "stash", oneStashes[id] or {id = id})
    elseif (usesQbItems()) then
        getQbStash(id)

        return exports["qb-inventory"]:OpenInventory(plyId, id)
    end
end

---@param id string @ Unique stash identifier
---@return table? @ Stash data table, or nil if not found
function Functions.stash.get(id)
    if (Inventory == "OX") then
        return exports["ox_inventory"]:GetInventory(id)
    elseif (Inventory == "KORA") then
        -- kora_inventory hands out a stash's slots only, and creates a stash that does not exist yet
        return {id = id, items = exports["kora_inventory"]:stashGet(id)}
    elseif (Inventory == "ONE") then
        return exports["one_inventory"]:GetInventory("stash:" .. id)
    elseif (usesQbItems()) then
        local inventory = getQbStash(id)
        if (not inventory) then return nil end

        inventory.id = id
        inventory.maxWeight = inventory.maxweight
        inventory.weight = exports["qb-inventory"]:GetTotalWeight(inventory.items)

        return inventory
    end

    return nil
end

---@param id string @ Unique stash identifier
---@return boolean success @ Whether the stash was cleared, or the active inventory has no persistent stash cleanup
---@return any? err @ Error returned by the inventory export, if one was raised
function Functions.stash.clear(id)
    if (type(id) ~= "string" or id == "") then return false, "invalidStash" end

    local ok, result

    if (Inventory == "OX") then
        ok, result = pcall(function()
            return exports["ox_inventory"]:ClearInventory(id)
        end)
    elseif (Inventory == "ONE") then
        return exports["one_inventory"]:ClearInventory("stash:" .. id)
    elseif (Inventory == "KORA") then
        ok, result = pcall(function()
            return exports["kora_inventory"]:stashSet(id, {})
        end)
    elseif (Inventory == "QS") then
        ok, result = pcall(function()
            return exports["qs-inventory"]:ClearOtherInventory("stash", id)
        end)
    elseif (Inventory == "TGIANN") then
        ok, result = pcall(function()
            return exports["tgiann-inventory"]:DeleteInventory("stash", id)
        end)
    elseif (Inventory == "CODEM") then
        ok, result = pcall(function()
            return exports["codem-inventory"]:UpdateStash(id, {})
        end)
    elseif (Inventory == "C8RE") then
        ok, result = pcall(function()
            return exports["core_inventory"]:clearInventory(id)
        end)
    elseif (Framework == "QB" and GetResourceState("qb-inventory") == "started") then
        ok, result = pcall(function()
            -- qb-inventory's ClearStash only updates stashes that exist in its
            -- in-memory Inventories table, so seed that table before clearing
            exports["qb-inventory"]:CreateInventory(id, {})
            return exports["qb-inventory"]:ClearStash(id)
        end)
    else
        return true
    end

    if (not ok) then return false, result end

    return result ~= false, result
end

-- Stash items by exact slot work on the inventories whose stashes register and open above, qb-inventory from 2.2.1
---@return boolean supported
function Functions.stash.supportsItems()
    return Inventory == "OX" or Inventory == "ONE" or Inventory == "KORA" or usesQbItems()
end

---@param id string @ Unique stash identifier
---@return Item[] items @ Occupied slots only, empty when the inventory has no stash items
function Functions.stash.getItems(id)
    local rawItems

    if (Inventory == "OX") then
        rawItems = exports["ox_inventory"]:GetInventoryItems(id)
    elseif (Inventory == "KORA") then
        rawItems = exports["kora_inventory"]:stashGet(id)
    elseif (Inventory == "ONE") then
        rawItems = exports["one_inventory"]:GetInventoryItems("stash:" .. id)
    elseif (usesQbItems()) then
        local inventory = exports["qb-inventory"]:GetInventory(id)

        rawItems = inventory and getQbItems(id, inventory)
    end

    local items = {}
    for _, rawItem in pairs(rawItems or {}) do
        local item = Formatting.formatItem(rawItem)
        if (item and item.slot) then items[#items + 1] = item end
    end

    return items
end

---@param id string @ Unique stash identifier
---@param slot integer
---@return Item? item
function Functions.stash.getSlot(id, slot)
    if (Inventory == "OX") then
        return Formatting.formatItem(exports["ox_inventory"]:GetSlot(id, slot))
    elseif (Inventory == "KORA") then
        return Formatting.formatItem(exports["kora_inventory"]:stashGet(id)[slot])
    elseif (Inventory == "ONE") then
        return Formatting.formatItem(exports["one_inventory"]:GetSlot("stash:" .. id, slot))
    elseif (usesQbItems()) then
        local inventory = exports["qb-inventory"]:GetInventory(id)

        return inventory and Formatting.formatItem(getQbItems(id, inventory)[slot]) or nil
    end

    return nil
end

-- Replaces the metadata of the item in one slot of a stash
---@param id string @ Unique stash identifier
---@param slot integer
---@param metadata table<string, any>
---@return boolean written @ False when the inventory has no stash items
function Functions.stash.setSlotMetadata(id, slot, metadata)
    if (Inventory == "OX") then
        exports["ox_inventory"]:SetMetadata(id, slot, metadata)

        return true
    elseif (Inventory == "ONE") then
        exports["one_inventory"]:SetItemMetadata("stash:" .. id, slot, metadata)

        return true
    elseif (Inventory == "KORA") then
        -- Through the ox_inventory kora_inventory serves, its own exports have no metadata setter
        exports["ox_inventory"]:SetMetadata("stash:" .. id, slot, metadata)

        return true
    elseif (usesQbItems()) then
        return setQbMetadata(id, slot, metadata)
    end

    return false
end

---@param id string @ Unique stash identifier
---@param plyId integer
---@return boolean? isOpen @ Nil when the inventory does not say which stash a player has open
function Functions.stash.isOpenBy(id, plyId)
    if (Inventory == "OX") then
        local inventory = exports["ox_inventory"]:GetInventory(plyId)

        return inventory ~= nil and inventory.open == id
    elseif (usesQbItems()) then
        local inventory = exports["qb-inventory"]:GetInventory(id)

        return inventory ~= nil and inventory.isOpen == plyId
    end

    return nil
end

-- Fill check included, false when the items don't fit
---@param id string @ Unique stash identifier
---@param name string
---@param count integer
---@param metadata? table
---@return boolean added
function Functions.stash.addItem(id, name, count, metadata)
    local added = false

    if (Inventory == "OX") then
        added = exports["ox_inventory"]:AddItem(id, name, count, metadata)
    elseif (Inventory == "KORA") then
        -- kora_inventory's own addItem only fills players, the ox_inventory it serves fills stashes
        added = exports["ox_inventory"]:AddItem("stash:" .. id, name, count, metadata)
    elseif (Inventory == "ONE") then
        added = exports["one_inventory"]:AddItem("stash:" .. id, name, count, metadata)
    elseif (usesQbItems()) then
        added = addQbItem(id, name, count, metadata)
    end

    return added == true
end

-- With a slot, removes only when that slot holds the item and enough of it, since ox_inventory takes the rest from
-- other slots otherwise
---@param id string @ Unique stash identifier
---@param name string
---@param count integer
---@param slot? integer
---@return boolean removed
function Functions.stash.removeItem(id, name, count, slot)
    if (not Functions.stash.supportsItems()) then return false end

    if (slot) then
        local item = Functions.stash.getSlot(id, slot)
        if (not item or item.name ~= name or item.amount < count) then return false end
    end

    local removed = false

    if (Inventory == "OX") then
        removed = exports["ox_inventory"]:RemoveItem(id, name, count, nil, slot)
    elseif (Inventory == "KORA") then
        removed = exports["ox_inventory"]:RemoveItem("stash:" .. id, name, count, nil, slot)
    elseif (Inventory == "ONE") then
        removed = exports["one_inventory"]:RemoveItem("stash:" .. id, name, count, nil, slot)
    elseif (usesQbItems()) then
        removed = removeQbItem(id, name, count, slot)
    end

    return removed == true
end

---@param plyId PlayerId
---@param groups table<string, integer>
---@return boolean
local function hasGroup(plyId, groups)
    if (not next(groups)) then return true end

    for _, group in pairs({job = Functions.getJob(plyId), gang = Functions.getGang(plyId)}) do
        local lowest = groups[group.name]
        if (lowest and (group.grade.level or 0) >= lowest) then return true end
    end

    return false
end

-- Internal handler for qb-inventory v2.x stash opens. The new version dropped the
-- inventory:server:OpenInventory event in favour of an OpenInventory export, so the
-- client routes here when v2.x is detected.
---@param invId string
---@param slots integer?
---@param weight integer?
RegisterNetEvent(ResName .. ":server:openStash", function(invId, slots, weight)
    local plyId = source

    if (Framework ~= "QB") then return end
    if (type(invId) ~= "string") then return end

    local major = getQbInvMajor()
    if (not major or major < 2) then return end

    -- A stash the server registered keeps its own size, place and jobs, whatever the client says
    local stash = usesQbItems() and qbStashes[invId]

    if (stash) then
        if (stash.coords and #(GetEntityCoords(GetPlayerPed(plyId)) - stash.coords) > qbOpenRange) then return end
        if (stash.groups and not hasGroup(plyId, stash.groups)) then return end

        return Functions.stash.open(invId, plyId)
    end

    exports["qb-inventory"]:OpenInventory(plyId, invId, {
        maxweight = tonumber(weight) or 4000,
        slots = tonumber(slots) or 20,
    })
end)

return Functions.stash