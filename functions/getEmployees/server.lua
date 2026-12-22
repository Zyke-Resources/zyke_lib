-- Milliseconds. oxmysql never answers a query it can get no connection for
local answerTimeout = 30000

---@class Employee
---@field identifier CharacterIdentifier
---@field name string
---@field job string
---@field grade integer @ Grade level, from 0 on every framework

---@param sql string
---@param params any[]
---@return table[]? rows @ Nil when the query failed or was not answered in time
local function awaitRows(sql, params)
    local answer = promise.new()

    CreateThread(function()
        local called, result = pcall(function() return MySQL.query.await(sql, params) end)
        if (not called) then print(("^1[zyke_lib] Listing employees failed: %s^7"):format(tostring(result))) end

        answer:resolve(called and result or false)
    end)

    SetTimeout(answerTimeout, function() answer:resolve(false) end)

    return Citizen.Await(answer) or nil
end

-- Every character saved with one of the jobs, online or not. An online character's job may be newer than its saved one.
-- Waits for the database, at most 30 seconds. The calling resource must load @oxmysql/lib/MySQL.lua
---@param jobName string | string[]
---@return Employee[]? employees @ Nil when the database did not answer
function Functions.getEmployees(jobName)
    local jobNames = type(jobName) == "table" and jobName or {jobName}
    if (#jobNames == 0) then return {} end

    local schema = Functions.getFrameworkSchema()
    if (not schema) then return nil end

    local characters = schema.characters
    local isEsx = Framework == "ESX"

    -- MySQL refuses the whole query over one row that is not valid JSON
    local jobSql = isEsx and "`job`" or "IF(JSON_VALID(`job`), JSON_UNQUOTE(JSON_EXTRACT(`job`, '$.name')), NULL)"
    local sql = ("SELECT `%s` AS `identifier`, %s AS `name`, `job`%s FROM `%s` WHERE %s IN (?)"):format(
        characters.identifier,
        characters.name,
        isEsx and ", `job_grade`" or "",
        characters.table,
        jobSql
    )

    if (characters.active) then sql = sql .. " AND " .. characters.active end

    local rows = awaitRows(sql, {jobNames})
    if (not rows) then return nil end

    local employees = {}

    for i = 1, #rows do
        local row = rows[i]
        local job = isEsx and {name = row.job, grade = tonumber(row.job_grade) or 0} or json.decode(row.job)
        local formatted = Formatting.formatPlayerJob(job)

        if (formatted) then employees[#employees + 1] = {identifier = row.identifier, name = row.name or "", job = formatted.name, grade = formatted.grade.level or 0} end
    end

    return employees
end

return Functions.getEmployees