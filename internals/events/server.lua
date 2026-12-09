-- Catching events on the server to translate them
-- qbx_core fires the QBCore events used here itself, also with its QBCore bridge turned off
AddEventHandler("playerDropped", function()
    TriggerEvent("zyke_lib:OnCharacterLogout", source, "exit")
end)

-- Unloading character
if (Framework == "QB" or Framework == "QBX") then
    ---@param src PlayerId
    AddEventHandler("QBCore:Server:OnPlayerUnload", function(src)
        TriggerEvent("zyke_lib:OnCharacterLogout", src, "unload")
        TriggerClientEvent("zyke_lib:OnCharacterLogout", src, "unload")
    end)
elseif (Framework == "ESX") then
    AddEventHandler("esx:playerDropped", function(src)
        TriggerEvent("zyke_lib:OnCharacterLogout", src, "unload")
        TriggerClientEvent("zyke_lib:OnCharacterLogout", src, "unload")
    end)
elseif (Framework == "KORA") then
    -- Fired on a logout or character switch, never on a disconnect, which playerDropped covers
    ---@param plyId PlayerId
    AddEventHandler("kora_core:server:playerLoggedOut", function(plyId)
        TriggerEvent("zyke_lib:OnCharacterLogout", plyId, "unload")
        TriggerClientEvent("zyke_lib:OnCharacterLogout", plyId, "unload")
    end)
end

-- When you select a character
if (Framework == "QB" or Framework == "QBX") then
    ---@param player Character
    AddEventHandler("QBCore:Server:PlayerLoaded", function(player)
        local plyId = Functions.getPlayerId(player)
        if (not plyId) then return end

        Player(plyId).state:set("zyke_lib:identifier", player.PlayerData.citizenid, true)

        TriggerEvent("zyke_lib:OnCharacterSelect", plyId, player)
    end)
elseif (Framework == "ESX") then
    AddEventHandler("esx:playerLoaded", function(plyId, player)
        Player(plyId).state:set("zyke_lib:identifier", player.identifier, true)

        -- ESX sends the client its player data after this event, and es_extended errors on a money change that gets there first
        Wait(0)

        TriggerEvent("zyke_lib:OnCharacterSelect", plyId, player)
    end)
elseif (Framework == "KORA") then
    ---@param plyId PlayerId
    ---@param citizenId string
    AddEventHandler("kora_core:server:playerLoaded", function(plyId, citizenId)
        local player = Functions.getPlayerData(plyId)
        if (not player) then return end

        Player(plyId).state:set("zyke_lib:identifier", citizenId, true)

        TriggerEvent("zyke_lib:OnCharacterSelect", plyId, player)
    end)
end

-- Job & Gang updates, which the frameworks fire on the server only, so a client can never send them
if (Framework == "QB" or Framework == "QBX") then
    ---@param source PlayerId
    ---@param job table
    AddEventHandler("QBCore:Server:OnJobUpdate", function(source, job)
        TriggerEvent("zyke_lib:OnJobUpdate", source, Formatting.formatPlayerJob(job))
        TriggerClientEvent("zyke_lib:OnJobUpdate", source, Formatting.formatPlayerJob(job))
    end)

    ---@param source PlayerId
    ---@param gang table
    AddEventHandler("QBCore:Server:OnGangUpdate", function(source, gang)
        TriggerEvent("zyke_lib:OnGangUpdate", source, Formatting.formatPlayerGang(gang))
        TriggerClientEvent("zyke_lib:OnGangUpdate", source, Formatting.formatPlayerGang(gang))
    end)
elseif (Framework == "ESX") then
    AddEventHandler("esx:setJob", function(source, job)
        TriggerEvent("zyke_lib:OnJobUpdate", source, Formatting.formatPlayerJob(job))
        TriggerClientEvent("zyke_lib:OnJobUpdate", source, Formatting.formatPlayerJob(job))
    end)
end

if (Framework == "KORA") then
    -- Fired by every job change, kora_multijob's included, with Kora's own job
    ---@param plyId PlayerId
    ---@param job table
    AddEventHandler("kora_core:server:jobUpdate", function(plyId, job)
        local formatted = Formatting.formatPlayerJob(job)

        TriggerEvent("zyke_lib:OnJobUpdate", plyId, formatted)
        TriggerClientEvent("zyke_lib:OnJobUpdate", plyId, formatted)
    end)

    ---@param plyId PlayerId
    AddEventHandler("kora_core:server:dutyChange", function(plyId)
        local job = Functions.getJob(plyId)
        if (not job) then return end

        TriggerEvent("zyke_lib:OnJobUpdate", plyId, job)
        TriggerClientEvent("zyke_lib:OnJobUpdate", plyId, job)
    end)

    -- Kora has no gang event of its own, it fires QBCore's with grades counted from 0, so its own gang is read instead
    ---@param plyId PlayerId
    AddEventHandler("QBCore:Server:OnGangUpdate", function(plyId)
        local gang = Functions.getGang(plyId)

        TriggerEvent("zyke_lib:OnGangUpdate", plyId, gang)
        TriggerClientEvent("zyke_lib:OnGangUpdate", plyId, gang)
    end)
end

-- qbx_core reports a duty change with this event only, not with a job update
if (Framework == "QBX") then
    ---@param plyId PlayerId
    AddEventHandler("QBCore:Server:SetDuty", function(plyId)
        local job = Functions.getJob(plyId)
        if (not job) then return end

        TriggerEvent("zyke_lib:OnJobUpdate", plyId, job)
        TriggerClientEvent("zyke_lib:OnJobUpdate", plyId, job)
    end)
end