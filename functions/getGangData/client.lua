---@param gangName string
---@return Gang | nil
---@diagnostic disable-next-line: duplicate-set-field
function Functions.getGangData(gangName)
    local gang
    if (GangSystem == "pug") then
        local status, gangData = Functions.callback.request(ResName .. ":GetGangData", {
            timeout = 2000,
            retry = 2,
            status = true
        }, gangName)
        if (status.ok ~= true) then return nil end

        return gangData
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

return Functions.getGangData