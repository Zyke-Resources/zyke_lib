-- The framework's own list of vehicles with prices, the one its vehicle shops sell from, in QBCore's shape. ESX keeps
-- no such list, esx_vehicleshop holds its vehicles in its own table

---@class FrameworkVehicle
---@field model string
---@field name string
---@field brand? string
---@field price number
---@field category? string @ QBCore's category key, such as "compacts" or "sportsclassics"
---@field type? string @ GTA vehicle type, such as "automobile", "bike" or "boat"

-- Kora's categories are labels, most of which give QBCore's key once lowercased without spaces
local koraCategoryAliases = {
    compact = "compacts",
    sedan = "sedans",
    suv = "suvs",
}

-- Kora's records carry no vehicle type
local koraCategoryTypes = {
    boats = "boat",
    motorcycles = "bike",
    cycles = "bike",
}

---@return table<string, FrameworkVehicle>? vehicles @ By model, nil where the framework keeps no vehicle list
---@return string? resourceName @ Resource the list came from
function Functions.getFrameworkVehicles()
    -- Qbox's QBCore bridge runs as QB, its own export holds the list either way
    if (Framework == "QBX" or (Framework == "QB" and GetResourceState("qbx_core") == "started")) then
        return exports["qbx_core"]:GetVehiclesByName(), "qbx_core"
    end

    if (Framework == "QB") then return QB.Shared.Vehicles, "qb-core" end

    if (Framework == "KORA") then
        local vehicles = {}

        for _, record in ipairs(exports["kora_core"]:allShared("vehicles")) do
            -- The records are kora_core's live registry, so they are copied before they are changed
            local vehicle = {}
            for key, value in pairs(record) do
                vehicle[key] = value
            end

            if (type(vehicle.category) == "string") then
                local category = vehicle.category:lower():gsub("[^%w]", "")

                vehicle.category = koraCategoryAliases[category] or category
            end

            vehicle.type = vehicle.type or koraCategoryTypes[vehicle.category] or "automobile"
            vehicles[vehicle.model] = vehicle
        end

        return vehicles, "kora_core"
    end

    return nil, nil
end

return Functions.getFrameworkVehicles