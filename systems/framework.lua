local awaitSystemStarting, override, awaitAnySystemStarting = ...

local systems = {
    {fileName = "es_extended", variable = "ESX", fetching = function(fileName)
        -- Since FiveM is... FiveM... a resource is registered as started before it's actually started
        -- So we need to wrap this in a pcall because this will most likely fail and throw and error if your resource starting sequence is chaotic

        local success = false
        repeat
            success, ESX = pcall(function() return exports[fileName]:getSharedObject() end)
            Wait(50)
        until success
    end},
    -- Above qb-core and qbx_core, as kora_core answers to qb-core. Its exports are registered once its modules have
    -- loaded, and its server reports when its player module is ready
    {fileName = "kora_core", variable = "KORA", fetching = function(fileName)
        local ready = false

        repeat
            local success, result = pcall(function()
                if (Context == "server") then return exports[fileName]:isCoreReady() end

                exports[fileName]:getPlayerData()

                return true
            end)

            ready = success and result == true
            if (not ready) then Wait(50) end
        until ready
    end},
    -- Above qb-core, which qbx_core also answers to. Qbox has no core object, so this waits until its exports answer
    -- On the client, qbx_core registers GetPlayerData after a callback it awaits while starting
    {fileName = "qbx_core", variable = "QBX", fetching = function(fileName)
        local success = false

        repeat
            success = pcall(function()
                if (Context == "server") then return exports[fileName]:GetPlayer(0) end

                return exports[fileName]:GetPlayerData()
            end)

            Wait(50)
        until success
    end},
    {fileName = "qb-core", variable = "QB", fetching = function(fileName)
        local success = false

        repeat
            success, QB = pcall(function() return exports[fileName]:GetCoreObject() end)
            Wait(50)
        until success
    end}
}

-- qbx_core answers to qb-core, but has no QBCore object to fetch with its QBCore bridge turned off
if (override == "qb-core" and GetResourceState("qbx_core") ~= "missing" and GetConvar("qbx:enablebridge", "true") == "false") then
    print("^3[zyke_lib] The framework override is qb-core, but qbx_core's QBCore bridge is off (qbx:enablebridge), so qbx_core is used^7")

    override = "qbx_core"
end

-- kora_core answers to qb-core, and zyke_lib's QBCore branches read QBCore's tables, which Kora keeps differently
if (override == "qb-core" and GetResourceState("kora_core") ~= "missing") then
    print("^3[zyke_lib] The framework override is qb-core, but qb-core is kora_core on this server, so kora_core is used^7")

    override = "kora_core"
end

if (override ~= "auto") then
    for i = 1, #systems do
        if (systems[i].fileName == override) then
            local resState = awaitSystemStarting(override)

            if (resState ~= "started") then
                print("^1========== [WARNING] ==========^7")
                print(("^1> Framework override '%s' is set, but the resource is not started (state: %s)^7"):format(override, resState))
                print("^1> Please make sure the resource is installed and started in your server.cfg^7")
                print("^1> You can change this in dependency_override.lua or with a convar in server.cfg^7")
            else
                systems[i].fetching(override)
                Framework = systems[i].variable
                Functions.debug.internal("^2Using " .. override .. " as framework (override)^7")
            end

            return
        end
    end

    local valid = {}
    for i = 1, #systems do valid[#valid+1] = systems[i].fileName end
    print(("^1[zyke_lib] Invalid framework override '%s'. Valid options: %s^7"):format(override, table.concat(valid, ", ")))
else
    local system = awaitAnySystemStarting(systems)
    if (system) then
        system.fetching(system.fileName)
        Framework = system.variable
        Functions.debug.internal("^2Using " .. system.fileName .. " as framework^7")
    end
end