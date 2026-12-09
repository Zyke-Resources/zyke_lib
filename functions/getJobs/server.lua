-- Returns a raw table of the jobs

---@return table @Raw table of jobs
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getJobs()
    if (Framework == "ESX") then return ESX.GetJobs() end
    if (Framework == "QB") then return QB.Shared.Jobs end
    if (Framework == "QBX") then return exports["qbx_core"]:GetJobs() end

    if (Framework == "KORA") then
        -- Kora lists its jobs in an array, they are keyed by name here as the other frameworks key them
        local jobs = {}
        for _, job in ipairs(exports["kora_core"]:allShared("jobs")) do jobs[job.name] = job end

        return jobs
    end

    return {}
end

Functions.callback.register(ResName .. ":GetJobs", function()
    return Functions.getJobs()
end)

return Functions.getJobs