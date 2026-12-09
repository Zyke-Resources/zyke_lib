Functions.target = {}

---@alias TargetModel string | integer

---@class RegisteredTarget
---@field type "entity" | "zone" | "model" | "globalVehicle" | "globalPlayer"
---@field models? TargetModel | TargetModel[]
---@field names? string[]
---@field labels? string[]
---@field koraId? integer @ kora_target's registration id

---@type table<string | integer, RegisteredTarget>
local targets = {}

---@return integer id
local function generateId()
    local id

    repeat
        id = math.random(1000000, 9999999)
    until targets[id] == nil

    return id
end

---@class TargetOption
---@field num? number @Index in menu, probably never used
---@field name? string @Option identifier
---@field icon string
---@field label string
---@field canInteract? function @Returns boolean if possible to interact
---@field action? function @qb-target
---@field onSelect? function @ox_target
---@field distance? number @ox_target
---@field openMenu? string @ Opens the menu of this name in place of selecting, ox_target
---@field menuName? string @ Menu this option is in, on the start page when omitted

---@class EntityTargetDetails
---@field distance? number @2.0 default
---@field options TargetOption[]

---@class ModelTargetDetails : EntityTargetDetails

---@class GlobalVehicleTargetDetails : EntityTargetDetails

---@class GlobalPlayerTargetDetails : EntityTargetDetails

---@class BoxTargetDetails
---@field name string @id
---@field pos vector3
---@field length number
---@field width number
---@field minZ number
---@field maxZ number
---@field heading number
---@field debugPoly? boolean
---@field options TargetOption[]
---@field distance? number @2.0 default

-- Translating and ensuring distance exists properly
---@param targetDetails EntityTargetDetails | ModelTargetDetails | GlobalVehicleTargetDetails | GlobalPlayerTargetDetails | BoxTargetDetails
---@return EntityTargetDetails | ModelTargetDetails | GlobalVehicleTargetDetails | GlobalPlayerTargetDetails | BoxTargetDetails targetDetails
local function ensureTargetDetails(targetDetails)
    if (not targetDetails.distance) then
        targetDetails.distance = 2.0
    end

    -- Adding distance and action to every option for compatibility
    for i = 1, #targetDetails.options do
        targetDetails.options[i].distance = targetDetails.distance
        targetDetails.options[i].action = targetDetails.options[i].onSelect
    end

    -- qb-target and kora_target have no menus, so every menu's options join the start page in place of the options that
    -- open them
    if (Target == "QB" or Target == "KORA") then
        local options = {}

        for _, option in ipairs(targetDetails.options) do
            if (not option.openMenu) then
                option.menuName = nil
                options[#options + 1] = option
            end
        end

        targetDetails.options = options
    end

    return targetDetails
end

---@param options TargetOption[]
---@param key "name" | "label"
---@return string[] values
local function getTargetOptionValues(options, key)
    local values = {}

    for i = 1, #options do
        local value = options[i][key]
        if (value) then values[#values+1] = value end
    end

    return values
end

---@param options TargetOption[]
---@param id integer
---@param targetType "model" | "globalVehicle" | "globalPlayer"
local function ensureTargetOptionNames(options, id, targetType)
    for i = 1, #options do
        if (not options[i].name) then
            options[i].name = ("zyke_lib:%s:%s:%s"):format(targetType, id, i)
        end
    end
end

---@param entity integer
---@param targetDetails EntityTargetDetails
---@return integer | nil id
---@deprecated Use Z.interact, which also serves interaction points and sleepless_interact
function Functions.target.addEntity(entity, targetDetails)
    ---@type EntityTargetDetails
    ---@diagnostic disable-next-line: assign-type-mismatch
    targetDetails = ensureTargetDetails(targetDetails)

    if (Target == "OX") then
        if (targets[entity]) then
            Functions.target.remove(entity) -- Need to re-add entity, otherwise options stack
        end

        exports["ox_target"]:addLocalEntity(entity, targetDetails.options)

        targets[entity] = {type = "entity"}

        return entity
    elseif (Target == "QB") then
        exports["qb-target"]:AddTargetEntity(entity, {
            options = targetDetails.options,
            distance = targetDetails.distance
        })

        targets[entity] = {type = "entity"}

        return entity
    elseif (Target == "KORA") then
        ---@diagnostic disable-next-line: deprecated
        if (targets[entity]) then Functions.target.remove(entity) end

        -- Nil for an invalid handle
        local koraId = exports["kora_target"]:addEntity(entity, targetDetails.options, targetDetails.distance)
        if (not koraId) then return nil end

        targets[entity] = {type = "entity", koraId = koraId}

        return entity
    end

    return nil
end

---@param targetDetails BoxTargetDetails
---@return string | integer | nil id
---@deprecated Use Z.interact, which also serves interaction points and sleepless_interact
function Functions.target.addBox(targetDetails)
    ---@type BoxTargetDetails
    ---@diagnostic disable-next-line: assign-type-mismatch
    targetDetails = ensureTargetDetails(targetDetails)

    if (Target == "OX" or Target == "KORA") then
        -- Some cursed stuff I did ages ago, not sure if this has to be revised
        local height = (targetDetails.pos.z - targetDetails.minZ) + (targetDetails.maxZ - targetDetails.pos.z)
        local size = vec3(targetDetails.width, targetDetails.length, height)
        local coords = vec3(targetDetails.pos.x, targetDetails.pos.y, (targetDetails.pos.z - (targetDetails.pos.z - targetDetails.minZ)) + (height / 2))

        -- kora_target takes the same centre and full size as ox_target
        local id = exports[Target == "OX" and "ox_target" or "kora_target"]:addBoxZone({
            coords = coords,
            size = size,
            rotation = targetDetails.heading,
            debug = targetDetails.debugPoly,
            options = targetDetails.options
        })

        targets[id] = {type = "zone"}

        return id
    elseif (Target == "QB") then
        local id = generateId()

        exports["qb-target"]:AddBoxZone(id, targetDetails.pos, targetDetails.length, targetDetails.width, {
            name = id,
            heading = targetDetails.heading,
            minZ = targetDetails.minZ,
            maxZ = targetDetails.maxZ,
            debugPoly = targetDetails.debugPoly
        }, {
            distance = targetDetails.distance or 2.0,
            options = targetDetails.options
        })

        targets[id] = {type = "zone"}

        return id
    end

    return nil
end

---@param id string | integer
---@deprecated Use Z.interact, which also serves interaction points and sleepless_interact
function Functions.target.remove(id)
    local details = targets[id]
    -- if (not details) then return error(("Attempting to delete non-existent target: %s"):format(id)) end
    if (not details) then return end -- Fix this because of entities, because they might have other ids saved because of handle changing

    local zoneType = details.type
    targets[id] = nil

    -- kora_target removes by its own registration id, without one it would remove every resource's options there
    if (Target == "KORA") then
        if (zoneType == "zone") then return exports["kora_target"]:removeZone(id) end
        if (not details.koraId) then return end
        if (zoneType == "entity") then return exports["kora_target"]:removeEntity(id, details.koraId) end
        if (zoneType == "model") then return exports["kora_target"]:removeModel(details.models, details.koraId) end

        return exports["kora_target"]:removeGlobalType(zoneType == "globalVehicle" and "vehicle" or "player", details.koraId)
    end

    if (zoneType == "entity") then
        if (Target == "OX") then return exports["ox_target"]:removeLocalEntity(id) end
        if (Target == "QB") then return exports["qb-target"]:RemoveTargetEntity(id) end
    elseif (zoneType == "zone") then
        if (Target == "OX") then return exports["ox_target"]:removeZone(id) end
        if (Target == "QB") then return exports["qb-target"]:RemoveZone(id) end
    elseif (zoneType == "model") then
        if (Target == "OX") then return exports["ox_target"]:removeModel(details.models, details.names) end
        if (Target == "QB") then return exports["qb-target"]:RemoveTargetModel(details.models, details.labels) end
    elseif (zoneType == "globalVehicle") then
        if (Target == "OX") then return exports["ox_target"]:removeGlobalVehicle(details.names) end
        if (Target == "QB") then return exports["qb-target"]:RemoveGlobalVehicle(details.labels) end
    elseif (zoneType == "globalPlayer") then
        if (Target == "OX") then return exports["ox_target"]:removeGlobalPlayer(details.names) end
        if (Target == "QB") then return exports["qb-target"]:RemoveGlobalPlayer(details.labels) end
    end
end

---@param model TargetModel | TargetModel[]
---@param targetDetails ModelTargetDetails
---@return integer | nil id
---@deprecated Use Z.interact, which also serves interaction points and sleepless_interact
function Functions.target.addModel(model, targetDetails)
    if (Target ~= "OX" and Target ~= "QB" and Target ~= "KORA") then return nil end

    ---@type ModelTargetDetails
    ---@diagnostic disable-next-line: assign-type-mismatch
    targetDetails = ensureTargetDetails(targetDetails)

    local id = generateId()
    ensureTargetOptionNames(targetDetails.options, id, "model")

    local koraId

    if (Target == "OX") then
        exports["ox_target"]:addModel(model, targetDetails.options)
    elseif (Target == "QB") then
        exports["qb-target"]:AddTargetModel(model, {
            options = targetDetails.options,
            distance = targetDetails.distance
        })
    else
        koraId = exports["kora_target"]:addModel(model, targetDetails.options, targetDetails.distance)
    end

    targets[id] = {
        type = "model",
        koraId = koraId,
        models = model,
        names = getTargetOptionValues(targetDetails.options, "name"),
        labels = getTargetOptionValues(targetDetails.options, "label"),
    }

    return id
end

---@param targetDetails GlobalVehicleTargetDetails
---@return integer | nil id
---@deprecated Use Z.interact, which also serves interaction points and sleepless_interact
function Functions.target.addGlobalVehicle(targetDetails)
    if (Target ~= "OX" and Target ~= "QB" and Target ~= "KORA") then return nil end

    ---@type GlobalVehicleTargetDetails
    ---@diagnostic disable-next-line: assign-type-mismatch
    targetDetails = ensureTargetDetails(targetDetails)

    local id = generateId()
    ensureTargetOptionNames(targetDetails.options, id, "globalVehicle")

    local koraId

    if (Target == "OX") then
        exports["ox_target"]:addGlobalVehicle(targetDetails.options)
    elseif (Target == "QB") then
        exports["qb-target"]:AddGlobalVehicle({
            options = targetDetails.options,
            distance = targetDetails.distance
        })
    else
        koraId = exports["kora_target"]:addGlobalType("vehicle", targetDetails.options, targetDetails.distance)
    end

    targets[id] = {
        type = "globalVehicle",
        koraId = koraId,
        names = getTargetOptionValues(targetDetails.options, "name"),
        labels = getTargetOptionValues(targetDetails.options, "label"),
    }

    return id
end

-- Options on every other player's ped
---@param targetDetails GlobalPlayerTargetDetails
---@return integer | nil id
---@deprecated Use Z.interact, which also serves interaction points and sleepless_interact
function Functions.target.addGlobalPlayer(targetDetails)
    if (Target ~= "OX" and Target ~= "QB" and Target ~= "KORA") then return nil end

    ---@type GlobalPlayerTargetDetails
    ---@diagnostic disable-next-line: assign-type-mismatch
    targetDetails = ensureTargetDetails(targetDetails)

    local id = generateId()
    ensureTargetOptionNames(targetDetails.options, id, "globalPlayer")

    local koraId

    if (Target == "OX") then
        exports["ox_target"]:addGlobalPlayer(targetDetails.options)
    elseif (Target == "QB") then
        exports["qb-target"]:AddGlobalPlayer({
            options = targetDetails.options,
            distance = targetDetails.distance
        })
    else
        koraId = exports["kora_target"]:addGlobalType("player", targetDetails.options, targetDetails.distance)
    end

    targets[id] = {
        type = "globalPlayer",
        koraId = koraId,
        names = getTargetOptionValues(targetDetails.options, "name"),
        labels = getTargetOptionValues(targetDetails.options, "label"),
    }

    return id
end

---@return boolean
function Functions.target.isTargeting()
    -- kora_target's key can be rebound or made a toggle, so it is asked
    if (Target == "KORA") then return exports["kora_target"]:getState().active == true end

    local key = 19

    return IsControlPressed(0, key) or IsDisabledControlPressed(0, key)
end

---@param resName string
AddEventHandler("onResourceStop", function(resName)
    if (resName ~= ResName) then return end

    for id, details in pairs(targets) do
        Functions.target.remove(id)
    end
end)

return Functions.target