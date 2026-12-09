---@param veh integer
---@return number fuel
function Functions.getFuel(veh)
    local fuel

    if (FuelSystem == "LegacyFuel") then
        fuel = exports["LegacyFuel"]:GetFuel(veh)
    elseif (FuelSystem == "OX") then
        fuel = GetVehicleFuelLevel(veh)
    elseif (FuelSystem == "CDNFuel") then
        fuel = exports["cdn-fuel"]:GetFuel(veh)
    elseif (FuelSystem == "LCFuel") then
        fuel = exports["lc_fuel"]:GetFuel(veh)
    elseif (FuelSystem == "RcoreFuel") then
        fuel = exports["rcore_fuel"]:GetVehicleFuelPercentage(veh)
    elseif (FuelSystem == "Renewed-Fuel") then
        fuel = exports["Renewed-Fuel"]:GetFuel(veh)
    elseif (FuelSystem == "LyreFuel") then
        fuel = exports["lyre_fuel"]:GetFuel(veh)
    elseif (FuelSystem == "PSFuel") then
        fuel = exports["ps-fuel"]:GetFuel(veh)
    elseif (FuelSystem == "QBFuel") then
        fuel = exports["qb-fuel"]:GetFuel(veh)
    elseif (FuelSystem == "QSFuelStations") then
        fuel = exports["qs-fuelstations"]:GetFuel(veh)
    elseif (FuelSystem == "BigDaddyFuel") then
        fuel = exports["BigDaddy-Fuel"]:GetFuel(veh)
    elseif (FuelSystem == "EsxSnaFuel") then
        fuel = exports["esx-sna-fuel"]:GetFuel(veh)
    elseif (FuelSystem == "TiFuel") then
        fuel = exports["ti_fuel"]:getFuel(veh)
    elseif (FuelSystem == "KoraFuel") then
        -- Whole numbers, an electric vehicle's charge is kept in the same level
        fuel = exports["kora_fuel"]:GetFuel(veh)
    else
        fuel = GetVehicleFuelLevel(veh)
    end

    fuel = (fuel and tonumber(fuel)) or GetVehicleFuelLevel(veh) or 100.0

    return Functions.numbers.round(fuel, 1)
end

return Functions.getFuel