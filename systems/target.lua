local awaitSystemStarting, override, awaitAnySystemStarting = ...

-- zyke_target answers ox_target's exports and starts after zyke_lib, so it is waited for by its own name. kora_target
-- goes ahead of qb-target, which it also answers to
local systems = {
    {fileName = "zyke_target", variable = "OX"},
    {fileName = "kora_target", variable = "KORA"},
    {fileName = "ox_target", variable = "OX"},
    {fileName = "qb-target", variable = "QB"},
}

if (override ~= "auto") then
    for i = 1, #systems do
        if (systems[i].fileName == override) then
            local resState = awaitSystemStarting(override)

            if (resState ~= "started") then
                print("^1========== [WARNING] ==========^7")
                print(("^1> Target override '%s' is set, but the resource is not started (state: %s)^7"):format(override, resState))
                print("^1> Please make sure the resource is installed and started in your server.cfg^7")
                print("^1> You can change this in dependency_override.lua or with a convar in server.cfg^7")
            else
                Target = systems[i].variable
                Functions.debug.internal("^2Using " .. override .. " as target system (override)^7")
            end

            return
        end
    end

    local valid = {}
    for i = 1, #systems do valid[#valid+1] = systems[i].fileName end
    print(("^1[zyke_lib] Invalid target override '%s'. Valid options: %s^7"):format(override, table.concat(valid, ", ")))
else
    local system = awaitAnySystemStarting(systems)
    if (system) then
        Target = system.variable
        Functions.debug.internal("^2Using " .. system.fileName .. " as target system^7")
    end
end