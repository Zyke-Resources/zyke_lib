Functions.licenses = {}

-- Names of the QBCore licences in players.metadata.licences
local qbLicenseLabels = {
    driver = "Driver's licence",
    weapon = "Weapon licence",
    business = "Business licence",
}

-- Qbox gives a character these instead, in the same place
local qbxLicenseLabels = {
    id = "ID card",
    driver = "Driver's licence",
    weapon = "Weapon licence",
}

-- Kora gives a character these, in the same place
local koraLicenseLabels = {
    driver = "Driver's licence",
    weapon = "Weapon licence",
}

-- The live character's licences, or the stored ones through Kora's own load while it is offline
---@param identifier CharacterIdentifier
---@return table<string, boolean>? held
local function getKoraLicences(identifier)
    local player = Functions.getPlayerData(identifier) or Functions.getOfflinePlayer(identifier)
    local metadata = player and player.metadata

    return type(metadata) == "table" and metadata.licences or nil
end

---@class CharacterLicense
---@field id string
---@field label string
---@field active boolean @ The character holds it

-- Every licence the framework knows, with whether the character holds it, also while offline
---@param identifier CharacterIdentifier
---@return CharacterLicense[]? licenses @ Nil when there is no licence system
function Functions.licenses.get(identifier)
    if (Framework == "ESX") then
        if (GetResourceState("esx_license") ~= "started") then return nil end

        local rows = MySQL.query.await([[
            SELECT l.`type`, l.`label`, EXISTS(SELECT 1 FROM `user_licenses` u WHERE u.`type` = l.`type` AND u.`owner` = ?) AS `active`
            FROM `licenses` l ORDER BY l.`label`
        ]], {identifier}) or {}

        local licenses = {}

        for i = 1, #rows do
            licenses[i] = {id = rows[i].type, label = rows[i].label or rows[i].type, active = rows[i].active == 1 or rows[i].active == true}
        end

        return licenses
    end

    if (Framework ~= "QB" and Framework ~= "QBX" and Framework ~= "KORA") then return nil end

    local labels = Framework == "QBX" and qbxLicenseLabels or Framework == "KORA" and koraLicenseLabels or qbLicenseLabels
    local held = nil

    if (Framework == "KORA") then
        held = getKoraLicences(identifier)
    else
        local player = Functions.getPlayerData(identifier)

        held = player and player.PlayerData.metadata.licences
    end

    if (not held and Framework ~= "KORA") then
        local stored = MySQL.scalar.await("SELECT JSON_EXTRACT(`metadata`, '$.licences') FROM `players` WHERE `citizenid` = ?", {identifier})

        held = type(stored) == "string" and json.decode(stored) or nil
    end

    if (type(held) ~= "table") then held = {} end

    local licenses = {}

    for id, label in pairs(labels) do
        licenses[#licenses + 1] = {id = id, label = label, active = held[id] == true}
    end

    for id, active in pairs(held) do
        if (not labels[id]) then licenses[#licenses + 1] = {id = id, label = id, active = active == true} end
    end

    table.sort(licenses, function(a, b)
        return a.label < b.label
    end)

    return licenses
end

-- Takes a licence away, also from an offline character
---@param identifier CharacterIdentifier
---@param id string @ Letters, digits and underscores only, as it is a JSON path key on QBCore and Qbox
---@return boolean removed
function Functions.licenses.remove(identifier, id)
    if (type(id) ~= "string" or not id:match("^[%w_]+$")) then return false end

    if (Framework == "ESX") then
        if (GetResourceState("esx_license") ~= "started") then return false end

        return (tonumber(MySQL.update.await("DELETE FROM `user_licenses` WHERE `type` = ? AND `owner` = ?", {id, identifier})) or 0) > 0
    end

    if (Framework == "KORA") then
        local plyId = Functions.getPlayerId(identifier)

        if (plyId) then
            local licences = exports["kora_core"]:getMetaData(plyId, "licences")
            if (type(licences) ~= "table") then licences = {} end

            licences[id] = false

            return exports["kora_core"]:setMetaData(plyId, "licences", licences) == true
        end

        -- Kora refuses an offline write while the character is busy or online, so a write it refused returns false
        local player = Functions.getOfflinePlayer(identifier)
        if (not player) then return false end

        player.metadata = type(player.metadata) == "table" and player.metadata or {}
        player.metadata.licences = type(player.metadata.licences) == "table" and player.metadata.licences or {}
        player.metadata.licences[id] = false

        return exports["kora_core"]:saveOfflinePlayer(player, {"metadata"}) == true
    end

    if (Framework ~= "QB" and Framework ~= "QBX") then return false end

    local player = Functions.getPlayerData(identifier)

    if (player) then
        local licences = player.PlayerData.metadata.licences or {}

        licences[id] = false

        if (Framework == "QB") then player.Functions.SetMetaData("licences", licences) end
        if (Framework == "QBX") then exports["qbx_core"]:SetMetadata(player.PlayerData.citizenid, "licences", licences) end

        return true
    end

    return (tonumber(MySQL.update.await("UPDATE `players` SET `metadata` = JSON_SET(`metadata`, ?, CAST('false' AS JSON)) WHERE `citizenid` = ?", {"$.licences." .. id, identifier})) or 0) > 0
end

return Functions.licenses