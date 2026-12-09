local awaitSystemStarting, override, awaitAnySystemStarting = ...

if (override == "none") then
    Functions.debug.internal("^2Status system override set to 'none', skipping detection^7")

    return
end

-- Needs scripts such as esx_optionalneeds add their statuses to esx_status, which holds them all
local systems = {
    {fileName = "zyke_status", variable = "zyke_status"},
    {fileName = "esx_status", variable = "esx_status"},
}

if (override ~= "auto") then
    for i = 1, #systems do
        if (systems[i].fileName == override) then
            local resState = awaitSystemStarting(override)

            if (resState ~= "started") then
                print("^1========== [WARNING] ==========^7")
                print(("^1> Status override '%s' is set, but the resource is not started (state: %s)^7"):format(override, resState))
                print("^1> Please make sure the resource is installed and started in your server.cfg^7")
                print("^1> You can change this in dependency_override.lua or with a convar in server.cfg^7")
            else
                StatusSystem = systems[i].variable

                Functions.debug.internal("^2Using " .. override .. " as status system (override)^7")
            end

            return
        end
    end

    local valid = {}
    for i = 1, #systems do valid[#valid + 1] = systems[i].fileName end

    print(("^1[zyke_lib] Invalid status override '%s'. Valid options: %s^7"):format(override, table.concat(valid, ", ")))
else
    local system = awaitAnySystemStarting(systems)
    if (system) then
        StatusSystem = system.variable

        Functions.debug.internal("^2Using " .. system.fileName .. " as status system^7")
    end
end