-- Runs the handler with the local player's framework data, in the framework's own shape, each time it changes
-- QBCore sends the whole player data with every change and Qbox sends the same event
-- Kora sends each changed path on its own, so the changes of one frame reach the handler once, and the full player data
-- it sends at login and on a resync is passed on too
-- ESX sends one key at a time and has already written it when its event comes
---@param handler fun(playerData: table)
function Functions.onPlayerDataChange(handler)
    if (Framework == "QB" or Framework == "QBX") then
        ---@param playerData table
        RegisterNetEvent("QBCore:Player:SetPlayerData", function(playerData)
            handler(playerData)
        end)
    elseif (Framework == "KORA") then
        local queued = false

        local function queueHandler()
            if (queued) then return end

            queued = true

            SetTimeout(0, function()
                queued = false

                local playerData = Functions.getPlayerData()
                if (not playerData) then return end

                handler(playerData)
            end)
        end

        exports["kora_core"]:onPlayerDataChange({}, queueHandler)
        AddEventHandler("kora_core:client:playerLoaded", queueHandler)
    elseif (Framework == "ESX") then
        AddEventHandler("esx:setPlayerData", function()
            local playerData = Functions.getPlayerData()
            if (not playerData) then return end

            handler(playerData)
        end)
    end
end