-- Turns the framework's own hunger and thirst drain on or off, for a resource that drains the needs itself. Only Kora
-- has a switch for it (kora_core's needs module): QBCore and Qbox drain them by their config, ESX in a status resource
---@param enabled boolean
---@return boolean switched @ False where the framework has no switch
function Functions.setFrameworkNeedsDecay(enabled)
    if (Framework ~= "KORA") then return false end

    if (enabled) then
        exports["kora_core"]:startNeedsDecay()
    else
        exports["kora_core"]:stopNeedsDecay()
    end

    return true
end

return Functions.setFrameworkNeedsDecay