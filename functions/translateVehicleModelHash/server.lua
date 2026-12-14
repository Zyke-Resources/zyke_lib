-- Vehicle model hash translator, uses centralized caching
-- Note that we use the auto-refetch if the key is not found, you should double check if the model is valid before calling this function
-- This is a safety measure to prevent our cache from getting stale in case people add new vehicles to the server

return {
    cached = true,

    fetch = function()
        local timeout = 3000
        local timeoutAdd = 500

        local status, modelHashes
        repeat
            local plyId = Functions.getRandomSpawner()
            if (not plyId) then break end

            status, modelHashes = Z.callback.request(plyId, "zyke_lib:GetVehicleModelHashTranslations", {status = true, timeout = timeout})
            timeout = timeout + timeoutAdd
        until (status and status.ok == true)

        return modelHashes
    end,

    -- A hash keeps its model, so only one the local copy lacks goes to the getCachedValue export, which re-fetches
    get = function(cache, modelHash)
        modelHash = tonumber(modelHash)
        if (not modelHash) then return nil end

        local model = cache[modelHash]
        if (model ~= nil) then return model end

        model = exports.zyke_lib:getCachedValue("translateVehicleModelHash", modelHash)
        cache[modelHash] = model

        return model
    end
}