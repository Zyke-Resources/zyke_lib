-- Jails an online player through the detected jail script
---@param plyId PlayerId
---@param minutes integer
---@param reason string
---@return boolean jailed
function Functions.jailPlayer(plyId, minutes, reason)
    -- kora_core jails by itself or through the prison it finds, and keeps injail as a release time, not qb-prison's minutes
    if (Framework == "KORA" and (not JailSystem or JailSystem == "qb-prison")) then
        return exports["kora_core"]:jailPlayer(plyId, minutes, reason) == true
    end

    if (JailSystem == "qb-prison") then
        local player = Functions.getPlayerData(plyId)
        if (not player) then return false end

        -- qb-prison counts minutes and only lets qb-policejob's client event send a player in
        if (Framework == "QBX") then
            exports["qbx_core"]:SetMetadata(plyId, "injail", minutes)
        else
            player.Functions.SetMetaData("injail", minutes)
        end

        TriggerClientEvent("police:client:SendToJail", plyId, minutes)

        return true
    end

    if (JailSystem == "rcore_prison") then
        exports["rcore_prison"]:Jail(plyId, minutes, reason)

        return true
    end

    if (JailSystem == "esx_jail") then
        if (not Functions.getPlayerData(plyId)) then return false end

        -- esx_jail counts seconds
        TriggerEvent("esx_jail:sendToJail", plyId, minutes * 60)

        return true
    end

    return false
end

return Functions.jailPlayer