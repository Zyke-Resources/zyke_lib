-- Milliseconds. oxmysql never answers a query it can get no connection for
local answerTimeout = 30000

-- Runs a call that waits for the database and stops waiting when it takes too long, which does not stop the call
---@param call fun(): any
---@return boolean succeeded
local function awaitAnswer(call)
    local answer = promise.new()

    CreateThread(function()
        local called, result = pcall(call)
        if (not called) then print(("^1[zyke_lib] Setting a job failed: %s^7"):format(tostring(result))) end

        answer:resolve(called and result == true)
    end)

    SetTimeout(answerTimeout, function() answer:resolve(false) end)

    return Citizen.Await(answer)
end

-- Only the job is written: saving a whole offline character through qb-core also writes its inventory, which an offline
-- one has not loaded
---@param identifier CharacterIdentifier
---@param assignments string @ SQL
---@param values any[]
---@return boolean isSaved @ False for a character that does not exist
local function saveOfflineJob(identifier, assignments, values)
    local characters = Functions.getFrameworkSchema().characters
    local where = ("WHERE `%s` = ?"):format(characters.identifier)

    local findSql = ("SELECT 1 FROM `%s` %s"):format(characters.table, where)
    local saveSql = ("UPDATE `%s` SET %s %s"):format(characters.table, assignments, where)

    -- An update that changes nothing can answer 0 rows, like one that finds nobody
    if (not MySQL.scalar.await(findSql, {identifier})) then return false end

    values[#values + 1] = identifier

    return MySQL.update.await(saveSql, values) ~= nil
end

-- The job as qb-core stores it
---@param jobName string
---@param grade integer
---@return table job
local function getQbJob(jobName, grade)
    local job = QB.Shared.Jobs[jobName]
    local gradeData = job.grades[tostring(grade)] or job.grades[grade]
    local isBoss = gradeData.isboss == true

    return {
        name = jobName,
        label = job.label,
        type = job.type or "none",
        onduty = job.defaultDuty == true,
        payment = gradeData.payment or 0,
        isboss = isBoss,
        grade = {name = gradeData.name, level = grade, payment = gradeData.payment or 0, isboss = isBoss},
    }
end

---@param plyId PlayerId
---@param jobName string
---@param grade integer
---@return boolean isSet
local function setOnlineJob(plyId, jobName, grade)
    local player = Functions.getPlayerData(plyId)
    if (not player) then return false end
    if (Framework == "QB") then return player.Functions.SetJob(jobName, grade) == true end

    player.setJob(jobName, grade)

    -- It answers nothing, and the player here is a copy from before the change
    local job = Functions.getJob(plyId)

    return job ~= nil and job.name == jobName and job.grade.level == grade
end

---@param identifier CharacterIdentifier
---@param jobName string
---@param grade integer
---@return boolean isSet
local function setOfflineJob(identifier, jobName, grade)
    local isSaved
    if (Framework == "ESX") then
        isSaved = saveOfflineJob(identifier, "`job` = ?, `job_grade` = ?", {jobName, grade})
    else
        isSaved = saveOfflineJob(identifier, "`job` = ?", {json.encode(getQbJob(jobName, grade))})
    end

    -- A character that was chosen meanwhile may have loaded the old job
    local plyId = isSaved and Functions.getPlayerId(identifier)
    if (plyId) then return setOnlineJob(plyId, jobName, grade) end

    return isSaved
end

-- Sets a character's job through the framework, online or offline. Waits for the database where the framework does, at
-- most 30 seconds. The calling resource must load @oxmysql/lib/MySQL.lua to set the job of an offline character
---@param player Character | CharacterIdentifier | PlayerId
---@param jobName string
---@param grade integer @ Grade level, from 0 on every framework
---@return boolean isSet @ False when the job, the grade or the character does not exist, or the database did not answer
function Functions.setJob(player, jobName, grade)
    local level = math.tointeger(tonumber(grade))
    local job = level and type(jobName) == "string" and Functions.getJobData(jobName)
    if (not job or not job.grades[level + 1]) then return false end

    local plyId = Functions.getPlayerId(player)
    if (not plyId and type(player) ~= "string") then return false end

    local identifier = player --[[@as CharacterIdentifier]]

    if (Framework == "KORA") then
        -- Kora counts grades from 1
        return awaitAnswer(function()
            if (plyId) then return (exports["kora_core"]:setJob(plyId, jobName, level + 1)) end

            return (exports["kora_core"]:setOfflineJob(identifier, jobName, level + 1))
        end)
    end

    -- Qbox also keeps its jobs in player_groups, which its QBCore bridge does not change for an offline character
    if (Framework == "QBX" or GetResourceState("qbx_core") == "started") then
        return awaitAnswer(function() return (exports["qbx_core"]:SetJob(plyId or identifier, jobName, level)) end)
    end

    if (plyId) then return setOnlineJob(plyId, jobName, level) end

    return awaitAnswer(function() return setOfflineJob(identifier, jobName, level) end)
end

return Functions.setJob