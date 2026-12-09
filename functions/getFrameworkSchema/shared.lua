-- Where the framework keeps characters, owned vehicles and needs, so a resource reads them without comparing framework
-- names. Table and column entries are plain names to put in backticks, the rest are SQL expressions over the table

---@class FrameworkCharacterSchema
---@field table string
---@field identifier string @ Column holding the character identifier
---@field name string @ SQL expression giving the full name
---@field active? string @ SQL condition a character that was not deleted meets, nil where deleting removes the row

---@class FrameworkVehicleStateSchema
---@field column string
---@field out string | integer @ Written while the vehicle is out of its garage
---@field stored string | integer @ Written while it is stored in a garage
---@field impounded? string | integer @ Written while it is impounded, nil where the framework keeps no such state

---@class FrameworkVehicleSchema
---@field table string
---@field plate string @ Column
---@field owner string @ Column holding the owner's character identifier
---@field properties string @ Column holding the vehicle properties as JSON
---@field model string @ SQL expression giving the model name, or its hash where the framework stores one
---@field modelColumns string[] @ Columns a new vehicle's model name is written to, empty where only its properties hold it
---@field modelHash? string @ Column a new vehicle's model hash is written to, nil where the framework writes none
---@field garage? string @ Column naming the garage a stored vehicle is in, nil where the framework keeps none
---@field stored string @ SQL condition a vehicle stored in a garage meets
---@field state FrameworkVehicleStateSchema @ How the framework writes whether a vehicle is out, stored or impounded
---@field active? string @ SQL condition a vehicle that was not deleted meets, nil where deleting removes the row
---@field ownerIsCharacter? boolean @ The owner column only takes an existing character (a foreign key), so a job or gang cannot own a vehicle there

---@class FrameworkSchema
---@field characters FrameworkCharacterSchema
---@field vehicles FrameworkVehicleSchema
---@field needsInMetadata boolean @ hunger, thirst and stress are player data metadata, written with Z.setPlayerMetadata

local qbNameSql = "CONCAT_WS(' ', JSON_UNQUOTE(JSON_EXTRACT(`charinfo`, '$.firstname')), "
    .. "JSON_UNQUOTE(JSON_EXTRACT(`charinfo`, '$.lastname')))"

---@type table<string, FrameworkSchema>
local schemas = {
    ESX = {
        characters = {table = "users", identifier = "identifier", name = "CONCAT_WS(' ', `firstname`, `lastname`)"},
        vehicles = {
            table = "owned_vehicles",
            plate = "plate",
            owner = "owner",
            properties = "vehicle",
            model = "IF(JSON_VALID(`vehicle`), JSON_UNQUOTE(JSON_EXTRACT(`vehicle`, '$.model')), NULL)",
            modelColumns = {},
            stored = "`stored` = 1",
            state = {column = "stored", out = 0, stored = 1},
        },
        needsInMetadata = false,
    },
    -- state is 1 while the vehicle is in a garage
    QB = {
        characters = {table = "players", identifier = "citizenid", name = qbNameSql},
        vehicles = {
            table = "player_vehicles",
            plate = "plate",
            owner = "citizenid",
            properties = "mods",
            model = "COALESCE(`hash`, `vehicle`)",
            modelColumns = {"vehicle"},
            modelHash = "hash",
            garage = "garage",
            stored = "`state` = 1",
            state = {column = "state", out = 0, stored = 1, impounded = 2},
        },
        needsInMetadata = true,
    },
    -- Kora writes the model to model and vehicle, the garage to garage_id, keeps state as a word and soft deletes
    KORA = {
        characters = {table = "players", identifier = "citizenid", name = qbNameSql, active = "`deleted_at` IS NULL"},
        vehicles = {
            table = "player_vehicles",
            plate = "plate",
            owner = "citizenid",
            properties = "mods",
            model = "COALESCE(`hash`, `model`, `vehicle`)",
            modelColumns = {"model", "vehicle"},
            garage = "garage_id",
            stored = "`state` = 'garaged'",
            state = {column = "state", out = "out", stored = "garaged", impounded = "impounded"},
            active = "`deleted_at` IS NULL",
        },
        needsInMetadata = true,
    },
}

-- Qbox keeps its characters and vehicles in QBCore's tables, where qbx_vehicles ties each vehicle to a character
local qbxVehicles = {ownerIsCharacter = true}
for key, value in pairs(schemas.QB.vehicles) do
    qbxVehicles[key] = value
end

schemas.QBX = {characters = schemas.QB.characters, vehicles = qbxVehicles, needsInMetadata = schemas.QB.needsInMetadata}

-- Nil before the framework is known or for one the library does not support
---@return FrameworkSchema? schema
function Functions.getFrameworkSchema()
    -- Qbox's QBCore bridge runs as QB on Qbox's tables
    if (Framework == "QB" and GetResourceState("qbx_core") == "started") then return schemas.QBX end

    return schemas[Framework]
end

return Functions.getFrameworkSchema