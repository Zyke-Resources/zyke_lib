local awaitSystemStarting, override, awaitAnySystemStarting = ...

if (override == "none") then
    Functions.debug.internal("^2Skills system override set to 'none', skipping detection^7")

    return
end

local systems = {
    {fileName = "pickle_xp", variable = "pickle_xp"},
    {fileName = "evolent_skills", variable = "evolent_skills"},
    {fileName = "OT_skills", variable = "OT_skills"},
    {fileName = "kora_skills", variable = "kora_skills"},
    -- A skill tree, servers may run it beside an XP resource for its perks
    {fileName = "devhub_skillTree", variable = "devhub_skillTree"},
}

if (override ~= "auto") then
    for i = 1, #systems do
        if (systems[i].fileName == override) then
            local resState = awaitSystemStarting(override)

            if (resState ~= "started") then
                print("^1========== [WARNING] ==========^7")
                print(("^1> Skills override '%s' is set, but the resource is not started (state: %s)^7"):format(override, resState))
                print("^1> Please make sure the resource is installed and started in your server.cfg^7")
                print("^1> You can change this in dependency_override.lua or with a convar in server.cfg^7")
            else
                SkillsSystem = systems[i].variable

                Functions.debug.internal("^2Using " .. override .. " as skills system (override)^7")
            end

            return
        end
    end

    local valid = {}
    for i = 1, #systems do valid[#valid + 1] = systems[i].fileName end

    print(("^1[zyke_lib] Invalid skills override '%s'. Valid options: %s^7"):format(override, table.concat(valid, ", ")))
else
    local system = awaitAnySystemStarting(systems)
    if (system) then
        SkillsSystem = system.variable

        Functions.debug.internal("^2Using " .. system.fileName .. " as skills system^7")
    end
end