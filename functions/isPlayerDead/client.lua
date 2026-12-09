---@return boolean
function Functions.isPlayerDead()
    if (DeathSystem == "sky_ambulancejob") then
        return exports["sky_ambulancejob"]:isDead()
    end

    if (DeathSystem == "wasabi_ambulance") then
        return exports["wasabi_ambulance"]:isPlayerDead()
    end

    if (DeathSystem == "wasabi_ambulance_v2") then
        return exports["wasabi_ambulance_v2"]:isPlayerDead()
    end

    if (DeathSystem == "osp_ambulance") then
        local bodyDamage = LocalPlayer.state.BodyDamage or {}

        return bodyDamage.isDead == true or bodyDamage.inLastStand == true
    end

    -- esx_death resurrects the downed ped, so only its state bag shows the death
    if (DeathSystem == "esx_death") then return LocalPlayer.state.isDead == true end

    -- kora_ambulance replicates emsDown as "laststand" or "dead", false while alive
    if (DeathSystem == "kora_ambulance") then return LocalPlayer.state.emsDown == "laststand" or LocalPlayer.state.emsDown == "dead" end

    if (DeathSystem == "p_ambulancejob") then
        local bodyState = exports['p_ambulancejob']:getDeathInfo()
        return bodyState.isDead
    end

    if (Framework == "ESX") then return IsEntityDead(PlayerPedId()) end

    if (Framework == "QB" or Framework == "QBX" or Framework == "KORA") then
        local player = Functions.getPlayerData()
        if (not player) then return false end

        return player.metadata.isdead or player.metadata.inlaststand
    end

    return false
end

return Functions.isPlayerDead