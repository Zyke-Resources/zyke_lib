-- Adds to a player's status in the status system (systems/status.lua), on the 0-100 scale Z.getStatus reads. Checked
-- against the sources on 2026-12-22: zyke_status server/functions.lua, esx_status server/main.lua and client/main.lua in
-- esx-framework/ESX-Legacy-Addons (today's and 0be43b23d), qb-core server/player.lua and server/events.lua, qb-hud
-- server.lua and qbx_core server/player.lua

-- esx_status counts to this
local esxMax = 1000000

-- zyke_status keeps these per substance, so an amount without one has nowhere to go
local perSubstance = {high = true, addiction = true}

---@param plyId PlayerId
---@param name string
---@param amount number
---@param before number
local function addEsxStatus(plyId, name, amount, before)
    local value = math.floor(amount / 100.0 * esxMax)

    TriggerEvent("esx_status:add", plyId, name, value)

    if (Functions.getStatus(plyId, name) ~= before) then return end

    -- Before 1.16 only the player's client changes a status, and its server has no such event
    TriggerClientEvent(value < 0 and "esx_status:remove" or "esx_status:add", plyId, name, math.abs(value))
end

---@param plyId PlayerId
---@param name string
---@param value number
---@return boolean written
local function setFrameworkStatus(plyId, name, value)
    if (not Functions.setPlayerMetadata(plyId, name, value)) then return false end
    if (Framework ~= "QB") then return true end

    -- QBCore's huds only listen to these
    if (name == "stress") then
        TriggerClientEvent("hud:client:UpdateStress", plyId, value)
    else
        TriggerClientEvent("hud:client:UpdateNeeds", plyId, Functions.getStatus(plyId, "hunger"), Functions.getStatus(plyId, "thirst"))
    end

    return true
end

-- A client status of an older esx_status reaches Z.getStatus with the client's next update, up to about 30 seconds late
---@param plyId PlayerId
---@param name string @ Such as "hunger", "thirst" or "stress"
---@param amount number @ -100 to 100, a negative one takes away
---@return boolean added @ False when the status system has no such status for the player
function Functions.addStatus(plyId, name, amount)
    local before = Functions.getStatus(plyId, name)
    if (not before) then return false end

    if (StatusSystem == "zyke_status") then
        if (perSubstance[name]) then return false end

        exports["zyke_status"]:AutoToStatus(plyId, {name}, amount + 0.0)

        return true
    end

    if (StatusSystem == "esx_status") then
        addEsxStatus(plyId, name, amount, before)

        return true
    end

    return setFrameworkStatus(plyId, name, math.max(0.0, math.min(100.0, before + amount)))
end

return Functions.addStatus