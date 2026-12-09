local awaitSystemStarting, override, awaitAnySystemStarting = ...

-- Left unset, interactions show as the library's own interaction points
if (override == "none") then
    Functions.debug.internal("^2Interaction system override set to 'none', using interaction points^7")

    return
end

-- Every interaction goes to the target system picked above, whatever a resource's own style says
if (override == "target") then
    InteractionSystem = "TARGET"

    Functions.debug.internal("^2Using the target system for interactions (override)^7")

    return
end

local systems = {
    {fileName = "sleepless_interact", variable = "SLEEPLESS"},
}

if (override ~= "auto") then
    for i = 1, #systems do
        if (systems[i].fileName == override) then
            local resState = awaitSystemStarting(override)

            if (resState ~= "started") then
                print("^1========== [WARNING] ==========^7")
                print(("^1> Interaction override '%s' is set, but the resource is not started (state: %s)^7"):format(override, resState))
                print("^1> Please make sure the resource is installed and started in your server.cfg^7")
                print("^1> You can change this in dependency_override.lua or with a convar in server.cfg^7")
            else
                InteractionSystem = systems[i].variable

                Functions.debug.internal("^2Using " .. override .. " as interaction system (override)^7")
            end

            return
        end
    end

    local valid = {"none", "target"}
    for i = 1, #systems do valid[#valid+1] = systems[i].fileName end
    print(("^1[zyke_lib] Invalid interaction override '%s'. Valid options: %s^7"):format(override, table.concat(valid, ", ")))
else
    local system = awaitAnySystemStarting(systems)
    if (system) then
        InteractionSystem = system.variable

        Functions.debug.internal("^2Using " .. system.fileName .. " as interaction system^7")
    end
end