local awaitSystemStarting, override, awaitAnySystemStarting = ...

if (override == "none") then
    Functions.debug.internal("^2Fuel system override set to 'none', skipping detection^7")
    return
end

local systems = {
    {fileName = "ox_fuel", variable = "OX"},
    -- Provides LegacyFuel, qb-fuel, ps-fuel and cdn-fuel, so it is listed before them
    {fileName = "kora_fuel", variable = "KoraFuel"},
    {fileName = "LegacyFuel", variable = "LegacyFuel"},
    {fileName = "cdn-fuel", variable = "CDNFuel"},
    {fileName = "lc_fuel", variable = "LCFuel"},
    {fileName = "rcore_fuel", variable = "RcoreFuel"},
    {fileName = "Renewed-Fuel", variable = "Renewed-Fuel"},
    {fileName = "lyre_fuel", variable = "LyreFuel"},
    {fileName = "ps-fuel", variable = "PSFuel"},
    {fileName = "qb-fuel", variable = "QBFuel"},
    {fileName = "qs-fuelstations", variable = "QSFuelStations"},
    {fileName = "BigDaddy-Fuel", variable = "BigDaddyFuel"},
    {fileName = "esx-sna-fuel", variable = "EsxSnaFuel"},
    {fileName = "ti_fuel", variable = "TiFuel"},
}

if (override ~= "auto") then
    for i = 1, #systems do
        if (systems[i].fileName == override) then
            local resState = awaitSystemStarting(override)

            if (resState ~= "started") then
                print("^1========== [WARNING] ==========^7")
                print(("^1> Fuel override '%s' is set, but the resource is not started (state: %s)^7"):format(override, resState))
                print("^1> Please make sure the resource is installed and started in your server.cfg^7")
                print("^1> You can change this in dependency_override.lua or with a convar in server.cfg^7")
            else
                FuelSystem = systems[i].variable
                Functions.debug.internal("^2Using " .. override .. " as fuel system (override)^7")
            end

            return
        end
    end

    local valid = {}
    for i = 1, #systems do valid[#valid+1] = systems[i].fileName end
    print(("^1[zyke_lib] Invalid fuel override '%s'. Valid options: %s^7"):format(override, table.concat(valid, ", ")))
else
    local system = awaitAnySystemStarting(systems)
    if (system) then
        FuelSystem = system.variable
        Functions.debug.internal("^2Using " .. system.fileName .. " as fuel system^7")
    end
end