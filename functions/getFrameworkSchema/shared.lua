-- Where the framework keeps characters, owned vehicles and needs, so a resource reads them without comparing framework
-- names. Table and column entries are plain names to put in backticks, the rest are SQL expressions over the table

---@class FrameworkCharacterSchema
---@field table string
---@field identifier string @ Column holding the character identifier
---@field name string @ SQL expression giving the full name
---@field active? string @ SQL condition a character that was not deleted meets, nil where deleting removes the row

---@class FrameworkVehicleSchema
---@field table string
---@field plate string @ Column
---@field owner string @ Column holding the owner's character identifier
---@field properties string @ Column holding the vehicle properties as JSON
---@field model string @ SQL expression giving the model name, or its hash where the framework stores one
---@field garage? string @ Column naming the garage a stored vehicle is in, nil where the framework keeps none
---@field stored string @ SQL condition a vehicle stored in a garage meets
---@field active? string @ SQL condition a vehicle that was not deleted meets, nil where deleting removes the row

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
            stored = "`stored` = 1",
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
            garage = "garage",
            stored = "`state` = 1",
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
            garage = "garage_id",
            stored = "`state` = 'garaged'",
            active = "`deleted_at` IS NULL",
        },
        needsInMetadata = true,
    },
}

-- Qbox keeps its characters and vehicles in QBCore's tables
schemas.QBX = schemas.QB

-- Nil before the framework is known or for one the library does not support
---@return FrameworkSchema? schema
function Functions.getFrameworkSchema()
    return schemas[Framework]
end

return Functions.getFrameworkSchema