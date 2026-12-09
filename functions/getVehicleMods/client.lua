local performanceMods = {
    {name = "engine", idx = 11},
    {name = "brakes", idx = 12},
    {name = "gearbox", idx = 13},
    {name = "suspension", idx = 15},
    {name = "armor", idx = 16},
    {name = "turbo", idx = 18, max = 1} -- No way to check turbo
}

---@param veh integer
---@return table | nil
function Functions.getVehicleMods(veh)
    if (not DoesEntityExist(veh)) then return nil end

    local mods = {}
    if (Framework == "ESX") then
        mods = ESX.Game.GetVehicleProperties(veh)
    elseif (Framework == "QB") then
        mods = QB.Functions.GetVehicleProperties(veh)
    elseif (Framework == "QBX") then
        -- Qbox has no vehicle properties of its own, it uses ox_lib's
        mods = exports["ox_lib"]:getVehicleProperties(veh)
    elseif (Framework == "KORA") then
        -- kora_lib answers false for an entity that is not a vehicle
        mods = exports["kora_lib"]:vehicle_getProperties(veh) or {}
    end

    mods.modelName = GetEntityArchetypeName(veh)

    -- Frameworks fold the native livery into modLivery and QB drops livery 0, so store it separately
    mods.livery = GetVehicleLivery(veh)

    local maxPerformanceMods = {}

    SetVehicleModKit(veh, 0)

    for _, mod in pairs(performanceMods) do
        maxPerformanceMods[mod.name] = mod.name == "turbo" and 1 or GetNumVehicleMods(veh, mod.idx)
    end

    mods.maxPerformanceMods = maxPerformanceMods

    return mods
end

return Functions.getVehicleMods