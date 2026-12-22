-- Milliseconds
local esxAnswerTimeout = 5000

-- Only intended for online-players
---@param player Character | CharacterIdentifier | PlayerId
---@param licenseType string
---@return boolean
function Functions.hasLicense(player, licenseType)
    local translations = {
        ["QB"] = {
            -- One licence covers every road vehicle
            ["car"] = "driver",
            ["bike"] = "driver",
            ["truck"] = "driver"
        },
        ["ESX"] = {
            ["car"] = "drive",
            ["bike"] = "drive_bike",
            ["truck"] = "drive_truck"
        }
    }

    -- Qbox and Kora name their licences as QBCore does
    translations.QBX = translations.QB
    translations.KORA = translations.QB

    -- A licence without a translation, such as "weapon", has the same name in every framework
    local frameworkLicense = translations[Framework][licenseType] or licenseType

    if (Framework == "QB" or Framework == "QBX") then
        local player = Functions.getPlayerData(player)
        if (not player) then return false end

        local licenses = player.PlayerData.metadata["licences"]
        if (not licenses) then return false end

        -- A server can add its own "bike" or "truck" licence next to the default one
        if (licenses[licenseType] ~= nil) then return licenses[licenseType] end

        return licenses[frameworkLicense] or false
    elseif (Framework == "KORA") then
        local plyId = Functions.getPlayerId(player)
        if (not plyId) then return false end

        local licenses = exports["kora_core"]:getMetaData(plyId, "licences")
        if (type(licenses) ~= "table") then return false end

        if (licenses[licenseType] ~= nil) then return licenses[licenseType] == true end

        return licenses[frameworkLicense] == true
    elseif (Framework == "ESX") then
        local playerId = Functions.getPlayerId(player)
        if (not playerId) then return false end

        local p = promise.new()
        TriggerEvent('esx_license:getLicenses', playerId, function(licenses)
            for _, license in pairs(licenses) do
                if (license.type == frameworkLicense) then
                    p:resolve(true)
                end
            end

            p:resolve(false)
		end)

        -- Nothing answers without esx_license or a replacement that handles its event
        SetTimeout(esxAnswerTimeout, function()
            p:resolve(false)
        end)

        return Citizen.Await(p)
    end

    return false
end

return Functions.hasLicense