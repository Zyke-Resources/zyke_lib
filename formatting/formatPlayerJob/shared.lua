---@class PlayerJobGrade
---@field level integer
---@field name string

---@class PlayerJob
---@field name string
---@field label string
---@field grade PlayerJobGrade
---@field onDuty boolean?

---@param rawJob table
---@return PlayerJob?
function Formatting.formatPlayerJob(rawJob)
    local onDuty = rawJob.onduty
    if (onDuty == nil) then onDuty = rawJob.onDuty end

    if (Framework == "ESX") then
        local formattedJob = {
            name = rawJob.name,
            label = rawJob.label,
            grade = {
                level = rawJob.grade,
                name = rawJob.grade_name
            },
            onDuty = onDuty
        }

        return formattedJob
    elseif (Framework == "QB" or Framework == "QBX") then
        local formattedJob = {
            name = rawJob.name,
            label = rawJob.label,
            grade = {
                level = rawJob.grade.level,
                name = rawJob.grade.name
            },
            onDuty = onDuty
        }

        return formattedJob
    elseif (Framework == "KORA") then
        -- Kora counts grades from 1, zyke_lib from 0 as QBCore does, which Kora's own QBCore layer also hands out
        local formattedJob = {
            name = rawJob.name,
            label = rawJob.label,
            grade = {
                level = math.max((tonumber(rawJob.grade.level) or 1) - 1, 0),
                name = rawJob.grade.name
            },
            onDuty = onDuty
        }

        return formattedJob
    end

    return error("Could not find framework.")
end

return Formatting.formatPlayerJob