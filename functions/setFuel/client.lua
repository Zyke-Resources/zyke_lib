---@param veh Vehicle
---@param amount number
function Functions.setFuel(veh, amount)
    if (FuelSystem == "LegacyFuel") then return exports["LegacyFuel"]:SetFuel(veh, amount) end
    if (FuelSystem == "OX") then Entity(veh).state.fuel = amount return end
    if (FuelSystem == "CDNFuel") then return exports["cdn-fuel"]:SetFuel(veh, amount) end
    if (FuelSystem == "LCFuel") then return exports["lc_fuel"]:SetFuel(veh, amount) end
    if (FuelSystem == "RcoreFuel") then return exports["rcore_fuel"]:SetVehicleFuel(veh, amount) end
    if (FuelSystem == "LyreFuel") then return exports["lyre_fuel"]:SetFuel(veh, amount) end
    if (FuelSystem == "PSFuel") then return exports["ps-fuel"]:SetFuel(veh, amount) end
    if (FuelSystem == "QBFuel") then return exports["qb-fuel"]:SetFuel(veh, amount) end
    if (FuelSystem == "QSFuelStations") then return exports["qs-fuelstations"]:SetFuel(veh, amount) end
    if (FuelSystem == "BigDaddyFuel") then return exports["BigDaddy-Fuel"]:SetFuel(veh, amount) end

    -- Sets the game's own level, which it reads back on every tick and syncs from the client that controls the vehicle
    if (FuelSystem == "KoraFuel") then return exports["kora_fuel"]:SetFuel(veh, amount) end

    -- Its SetFuel adds garage charging time to electric vehicles and skips one without it, ApplyFuel sets the level as given
    if (FuelSystem == "EsxSnaFuel") then return exports["esx-sna-fuel"]:ApplyFuel(veh, amount) end

    -- Requires obtaining the fuel type
    if (FuelSystem == "Renewed-Fuel") then
        local fuelType = Entity(veh).state.fuelType
        return exports["Renewed-Fuel"]:SetFuel(veh, amount, fuelType)
    end

    -- Its setFuel also sets the fuel type, so the vehicle keeps the one it has
    if (FuelSystem == "TiFuel") then
        local _, fuelType = exports["ti_fuel"]:getFuel(veh)

        return exports["ti_fuel"]:setFuel(veh, amount, fuelType)
    end

    SetVehicleFuelLevel(veh, amount)
end

return Functions.setFuel