-- Vehicle max seats lookup, uses centralized caching
-- Note that we use the auto-refetch if the key is not found, you should double check if the model is valid before calling this function
-- This is a safety measure to prevent our cache from getting stale in case people add new vehicles to the server

return {
    cached = true,

    fetch = function()
        local timeout = 3000
        local timeoutAdd = 500

        local status, maxSeats
        repeat
            local plyId = Functions.getRandomSpawner()
            if (not plyId) then break end

            status, maxSeats = Z.callback.request(plyId, "zyke_lib:GetVehicleMaxSeats", {status = true, timeout = timeout})
            timeout = timeout + timeoutAdd
        until (status and status.ok == true)

        return maxSeats
    end,

    -- A model keeps its seats, so only one the local copy lacks goes to the getCachedValue export, which re-fetches
    get = function(cache, model)
        -- Convert string model names to hashes since the cache uses hashes as keys
        -- Use tonumber first to handle string hashes like "418536135"
        model = tonumber(model) or joaat(model)

        local maxSeats = cache[model]
        if (maxSeats ~= nil) then return maxSeats end

        maxSeats = exports.zyke_lib:getCachedValue("getModelMaxSeats", model)
        cache[model] = maxSeats

        return maxSeats
    end
}