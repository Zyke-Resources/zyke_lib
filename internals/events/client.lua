-- Catching events on the client to translate them

-- Framework updates
-- For QB there is no event dispatched, has to catch the SetPlayerData event
if (Inventory == "OX") then
    AddEventHandler("ox_inventory:updateInventory", function(changes)
        TriggerEvent("zyke_lib:InventoryUpdated", changes)
        TriggerServerEvent("zyke_lib:InventoryUpdated", changes)
    end)
elseif (Inventory == "ONE") then
    -- The payload holds every slot rather than the changed ones, so it is not passed on
    RegisterNetEvent("one_inventory:onInventoryUpdate", function()
        TriggerEvent("zyke_lib:InventoryUpdated")
        TriggerServerEvent("zyke_lib:InventoryUpdated")
    end)
elseif (Inventory == "TGIANN") then
    RegisterNetEvent("tgiann-inventory:updateInventory", function()
        Wait(250) -- There is a delay for the items to actually update and exist, so we wait a bit before triggering the event

        TriggerEvent("zyke_lib:InventoryUpdated")
        TriggerServerEvent("zyke_lib:InventoryUpdated")
    end)
elseif (Inventory == "CODEM") then
    local events = {
        "codem-inventory:removeitemtoclientInventory",
        "codem-inventory:client:additem",
    }

    for i = 1, #events do
        RegisterNetEvent(events[i], function()
            Wait(250) -- There is a delay for the items to actually update and exist, so we wait a bit before triggering the event

            TriggerEvent("zyke_lib:InventoryUpdated")
            TriggerServerEvent("zyke_lib:InventoryUpdated")
        end)
    end
else
    if (Framework == "QB") then
        -- Create a slight delay, because all player updates triggers this event (hunger, thirst, stress, inventory etc)
        -- For example, updating hunger, water & stress at the same time will trigger 3 updates, and probably a fourth if you ate
        local lastUpdate = GetGameTimer()
        local awaitingSync = false

        RegisterNetEvent("QBCore:Player:SetPlayerData", function()
            if (awaitingSync == true) then return end

            awaitingSync = true

            lastUpdate = GetGameTimer()
            while (GetGameTimer() - lastUpdate < 200) do Wait(25) end

            awaitingSync = false

            TriggerEvent("zyke_lib:InventoryUpdated")
            TriggerServerEvent("zyke_lib:InventoryUpdated")
        end)
    elseif (Framework == "KORA") then
        -- kora_inventory and kora_core's own inventory change the items in kora_core's player data, several of them at
        -- once when a stack moves
        local awaitingSync = false

        exports["kora_core"]:onPlayerDataChange({"items"}, function()
            if (awaitingSync) then return end

            awaitingSync = true

            SetTimeout(200, function()
                awaitingSync = false

                TriggerEvent("zyke_lib:InventoryUpdated")
                TriggerServerEvent("zyke_lib:InventoryUpdated")
            end)
        end)
    elseif (Framework == "ESX") then
        RegisterNetEvent("esx:addInventoryItem", function()
            TriggerEvent("zyke_lib:InventoryUpdated")
            TriggerServerEvent("zyke_lib:InventoryUpdated")
        end)

        RegisterNetEvent("esx:removeInventoryItem", function()
            TriggerEvent("zyke_lib:InventoryUpdated")
            TriggerServerEvent("zyke_lib:InventoryUpdated")
        end)

        RegisterNetEvent("esx:setInventoryItem", function()
            TriggerEvent("zyke_lib:InventoryUpdated")
            TriggerServerEvent("zyke_lib:InventoryUpdated")
        end)
    end
end

-- Death, which QBCore and Qbox keep in the player's metadata. Kept in a state bag only this client has for every resource's
-- Functions.isPlayerDead, nil until it is known
if (Framework == "QB" or Framework == "QBX") then
    local stateKey = "zyke_lib:isDead"

    ---@type {isdead?: boolean, inlaststand?: boolean}
    local death = {}

    local function updateDeath()
        local isDead = (death.isdead or death.inlaststand) and true or false
        if (LocalPlayer.state[stateKey] == isDead) then return end

        LocalPlayer.state:set(stateKey, isDead, false)
    end

    ---@param metadata? table
    local function readMetadata(metadata)
        if (type(metadata) ~= "table") then return end

        death.isdead, death.inlaststand = metadata.isdead, metadata.inlaststand

        updateDeath()
    end

    local function readPlayerData()
        local playerData = Functions.getPlayerData()

        readMetadata(playerData and playerData.metadata)
    end

    if (Framework == "QBX") then
        ---@param key string
        ---@param value any
        RegisterNetEvent("qbx_core:client:onSetMetaData", function(key, _, value)
            if (key ~= "isdead" and key ~= "inlaststand") then return end

            death[key] = value

            updateDeath()
        end)
    else
        -- Newer versions of qb-core send the changed key alone
        ---@param key string @ "all" with all of the player data
        ---@param value any
        RegisterNetEvent("QBCore:Client:OnPlayerUpdated", function(key, value)
            if (key == "metadata") then return readMetadata(value) end
            if (key == "all") then readMetadata(value and value.metadata) end
        end)

        -- Older ones send all of the player data with every change. An event is copied into the resource even once its
        -- handler is removed, so this one is only listened to where it is needed
        local source = LoadResourceFile("qb-core", "client/events.lua")

        if (not source or not source:find("QBCore:Client:OnPlayerUpdated", 1, true)) then
            ---@param playerData? table
            RegisterNetEvent("QBCore:Player:SetPlayerData", function(playerData)
                readMetadata(playerData and playerData.metadata)
            end)
        end
    end

    AddEventHandler("zyke_lib:OnCharacterSelect", readPlayerData)

    RegisterNetEvent("zyke_lib:OnCharacterLogout", function()
        death = {}

        LocalPlayer.state:set(stateKey, nil, false)
    end)

    -- A character who was in before this resource started
    readPlayerData()
end

-- Character Selection, qbx_core fires the QBCore event itself
if (Framework == "QB" or Framework == "QBX") then
    RegisterNetEvent("QBCore:Client:OnPlayerLoaded", function()
        Wait(1)

        TriggerEvent("zyke_lib:OnCharacterSelect")
    end)
elseif (Framework == "KORA") then
    -- kora_core sends this with every snapshot of the player data, resyncs included, so one character only selects once
    local selectedIdentifier = nil

    ---@param playerData table
    AddEventHandler("kora_core:client:playerLoaded", function(playerData)
        local identifier = type(playerData) == "table" and playerData.citizenid
        if (not identifier or identifier == selectedIdentifier) then return end

        selectedIdentifier = identifier

        Wait(1)

        TriggerEvent("zyke_lib:OnCharacterSelect")
    end)

    AddEventHandler("kora_core:client:playerLoggedOut", function()
        selectedIdentifier = nil
    end)
elseif (Framework == "ESX") then -- Not tested (Not in use for any active releases yet)
    RegisterNetEvent("esx:playerLoaded", function()
        Wait(1)

        TriggerEvent("zyke_lib:OnCharacterSelect")
    end)
end