---@param gangName string
---@return Gang | nil
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getGangData(gangName)
    local gang
    if (GangSystem == "pug") then
        local gangId = tonumber(gangName)
        if (not gangId) then return nil end

        local rawGang = exports["pug-gangs"]:GetGangById(gangId)
        if (not rawGang) then return nil end

        return {
            name = tostring(rawGang.id),
            label = rawGang.name or tostring(rawGang.id),
            grades = {},
            bossRanks = {},
        }
    elseif (Framework == "QB") then
        gang = QB.Shared.Gangs[gangName]
    elseif (Framework == "QBX") then
        gang = exports["qbx_core"]:GetGang(gangName)
    elseif (Framework == "KORA") then
        gang = exports["kora_core"]:getShared("gangs", gangName)
    end

    if (not gang) then return nil end

    -- A gang does not carry its own name, it is the key the gang is listed under
    local formatted = Formatting.formatGang(gang)
    if (formatted) then formatted.name = gangName end

    return formatted
end

---@param playerId PlayerId @ Player server ID
---@param gangName string @ Gang name
---@return Gang | nil gang
Functions.callback.register(ResName .. ":GetGangData", function(playerId, gangName)
    return Functions.getGangData(gangName)
end)

return Functions.getGangData