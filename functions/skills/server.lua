Functions.skills = {}

-- XP is the total a player earned in a skill, on the same scale as getNextLevelXp. Levels are the skills system's own,
-- see docs/skills.md for where each one starts and what it can answer

---@class SkillDefinition
---@field label string @ Shown in the skills system's menu
---@field description? string @ Shown with the label where the skills system has room for it, the label when left out
---@field maxLevel? integer @ 10 when left out
---@field providers? table<string, table> @ Settings by skills resource name, passed over zyke_lib's defaults

-- Registered again whenever the skills resource restarts, it forgets them
---@type table<string, SkillDefinition>
local definitions = {}
local isFollowingRestarts = false

---@param skill any
---@return boolean isValid
local function isValidSkill(skill)
    return type(skill) == "string" and skill ~= ""
end

---@param rawAmount any
---@return integer? amount @ nil when it is not a number above 0
local function toAmount(rawAmount)
    local amount = math.floor(tonumber(rawAmount) or 0)
    if (amount <= 0) then return nil end

    return amount
end

-- pickle_xp's GetLevelXP is the total XP that ends a level, and stays the same past the highest level
---@param skill string
---@param level integer
---@return number? xp @ nil at the highest level or for a skill pickle_xp does not have
local function getPickleNextLevelXp(skill, level)
    local xp = tonumber(exports["pickle_xp"]:GetLevelXP(skill, level))
    if (not xp or xp <= 0) then return nil end
    if (xp == tonumber(exports["pickle_xp"]:GetLevelXP(skill, level + 1))) then return nil end

    return xp
end

-- evolent_skills keeps its skills only in its config.lua, which it ships to both sides
---@param skill string
---@return {label: string, baseXp: number, nextLevelMultiplier: number, maxLevel: integer}? settings
local function getEvolentSkill(skill)
    local chunk = LoadResourceFile("evolent_skills", "config.lua")
    local func = chunk and load(chunk, "@@evolent_skills/config.lua")
    local config = func and func()
    local skills = type(config) == "table" and config.Skills

    return type(skills) == "table" and skills[skill] or nil
end

-- evolent_skills ends level 1 at baseXp and each next level at the last one's XP times nextLevelMultiplier, rounded up
---@param skill string
---@param level integer
---@return number? xp @ nil at the highest level or for a skill evolent_skills does not have
local function getEvolentNextLevelXp(skill, level)
    local settings = getEvolentSkill(skill)
    if (not settings or level < 1 or level >= settings.maxLevel) then return nil end

    local xp = settings.baseXp
    for _ = 2, level do
        xp = math.ceil(xp * settings.nextLevelMultiplier)
    end

    return xp
end

-- kora_skills keeps its skills only in its config, its skill records answer the rest
---@param skill string
---@return string? label @ nil for a skill kora_skills does not have
local function getKoraLabel(skill)
    local skills = exports["kora_skills"]:GetSkillsData()

    return type(skills) == "table" and skills[skill] or nil
end

---@return boolean available
function Functions.skills.isAvailable()
    return SkillsSystem ~= nil and GetResourceState(SkillsSystem) == "started"
end

---@param plyId PlayerId
---@param skill string
---@return number? xp @ nil without a skills system, or when it can not tell on the server
function Functions.skills.getXp(plyId, skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "evolent_skills") then
        return tonumber(exports["evolent_skills"]:getSkillXp(plyId, skill))
    elseif (SkillsSystem == "OT_skills") then
        local skillData = exports["OT_skills"]:getSkill(plyId, skill)

        return type(skillData) == "table" and tonumber(skillData.xp) or nil
    elseif (SkillsSystem == "devhub_skillTree") then
        return tonumber(exports["devhub_skillTree"]:getPlayerTotalXp(skill, plyId))
    elseif (SkillsSystem == "kora_skills") then
        local skillData = exports["kora_skills"]:getRep(plyId, skill)

        return type(skillData) == "table" and tonumber(skillData.xp) or nil
    end

    -- pickle_xp has no server export for a player's XP
    return nil
end

---@param plyId PlayerId
---@param skill string
---@return integer? level @ nil without a skills system
function Functions.skills.getLevel(plyId, skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        return tonumber(exports["pickle_xp"]:GetPlayerLevel(plyId, skill))
    elseif (SkillsSystem == "evolent_skills") then
        return tonumber(exports["evolent_skills"]:getSkillLevel(plyId, skill))
    elseif (SkillsSystem == "OT_skills") then
        local skillData = exports["OT_skills"]:getSkill(plyId, skill)

        return type(skillData) == "table" and tonumber(skillData.level) or nil
    elseif (SkillsSystem == "devhub_skillTree") then
        return tonumber(exports["devhub_skillTree"]:getPlayerLevel(skill, plyId))
    elseif (SkillsSystem == "kora_skills") then
        local skillData = exports["kora_skills"]:getRep(plyId, skill)

        return type(skillData) == "table" and tonumber(skillData.level) or nil
    end

    return nil
end

---@param plyId PlayerId
---@param skill string
---@param level integer @ Lowest level that passes
---@return boolean hasLevel @ Always true without a skills system, false when the skills system can not tell
function Functions.skills.hasLevel(plyId, skill, level)
    if (not Functions.skills.isAvailable()) then return true end

    local current = Functions.skills.getLevel(plyId, skill)
    if (not current) then return false end

    return current >= (tonumber(level) or 0)
end

---@param plyId PlayerId
---@param skill string
---@param amount integer
---@return boolean sent @ false without a skills system, for an invalid skill or amount, or when the skills system can not take it yet
function Functions.skills.addXp(plyId, skill, amount)
    local xp = toAmount(amount)
    if (not xp or not isValidSkill(skill) or not Functions.skills.isAvailable()) then return false end

    if (SkillsSystem == "pickle_xp") then
        exports["pickle_xp"]:AddPlayerXP(plyId, skill, xp)
    elseif (SkillsSystem == "evolent_skills") then
        -- It throws an error for a player it has not loaded yet, whose level it reads as 0
        if ((tonumber(exports["evolent_skills"]:getSkillLevel(plyId, skill)) or 0) < 1) then return false end

        exports["evolent_skills"]:addXp(plyId, skill, xp)
    elseif (SkillsSystem == "OT_skills") then
        exports["OT_skills"]:addXP(plyId, skill, xp)
    elseif (SkillsSystem == "devhub_skillTree") then
        exports["devhub_skillTree"]:addXp(skill, xp, plyId)
    elseif (SkillsSystem == "kora_skills") then
        -- False for a skill missing from its config, a player without a character, or above its Config.maxAward
        return exports["kora_skills"]:addRep(plyId, skill, xp) == true
    end

    return true
end

---@param plyId PlayerId
---@param skill string
---@param amount integer
---@return boolean sent @ false without a skills system, for an invalid skill or amount, or when the skills system can not take it yet
function Functions.skills.removeXp(plyId, skill, amount)
    local xp = toAmount(amount)
    if (not xp or not isValidSkill(skill) or not Functions.skills.isAvailable()) then return false end

    if (SkillsSystem == "pickle_xp") then
        exports["pickle_xp"]:RemovePlayerXP(plyId, skill, xp)
    elseif (SkillsSystem == "evolent_skills") then
        -- It throws an error for a player it has not loaded yet, whose level it reads as 0
        if ((tonumber(exports["evolent_skills"]:getSkillLevel(plyId, skill)) or 0) < 1) then return false end

        exports["evolent_skills"]:removeXp(plyId, skill, xp)
    elseif (SkillsSystem == "OT_skills") then
        exports["OT_skills"]:removeXP(plyId, skill, xp)
    elseif (SkillsSystem == "devhub_skillTree") then
        exports["devhub_skillTree"]:removeXp(skill, xp, plyId)
    elseif (SkillsSystem == "kora_skills") then
        -- It only ever adds XP
        return false
    end

    return true
end

---@param skill string
---@return string? label @ nil without a skills system, or when it has no label for the skill on the server
function Functions.skills.getLabel(skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        -- It lists every category with its label for any player ID
        local categories = exports["pickle_xp"]:GetPlayerXPData(0, skill)
        local category = type(categories) == "table" and categories[skill]

        return type(category) == "table" and category.label or nil
    elseif (SkillsSystem == "evolent_skills") then
        local settings = getEvolentSkill(skill)

        return settings and settings.label
    elseif (SkillsSystem == "kora_skills") then
        return getKoraLabel(skill)
    end

    return nil
end

---@param plyId PlayerId
---@param skill string
---@return number? xp @ Total XP that reaches the next level, nil at the highest level or when the skills system can not tell
function Functions.skills.getNextLevelXp(plyId, skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        local level = tonumber(exports["pickle_xp"]:GetPlayerLevel(plyId, skill))
        if (not level) then return nil end

        return getPickleNextLevelXp(skill, level)
    elseif (SkillsSystem == "evolent_skills") then
        local level = tonumber(exports["evolent_skills"]:getSkillLevel(plyId, skill))
        if (not level) then return nil end

        return getEvolentNextLevelXp(skill, level)
    elseif (SkillsSystem == "kora_skills") then
        -- At the highest level its nextLevelXp is that level's own XP
        local skillData = exports["kora_skills"]:getRep(plyId, skill)
        if (type(skillData) ~= "table" or skillData.level >= skillData.maxLevel) then return nil end

        return tonumber(skillData.nextLevelXp)
    end

    return nil
end

---@param skill string
---@param definition SkillDefinition
---@return boolean registered
local function registerSkill(skill, definition)
    local settings = definition.providers and definition.providers[SkillsSystem] or {}

    if (SkillsSystem == "pickle_xp") then
        -- RegisterXPCategory replaces a category, GetLevelXP answers 0 for a missing one, so the owner's own stays
        if ((tonumber(exports["pickle_xp"]:GetLevelXP(skill, 1)) or 0) > 0) then return true end

        exports["pickle_xp"]:RegisterXPCategory(skill, definition.label, settings.xpStart or 1000, settings.xpFactor or 0.2, settings.maxLevel or definition.maxLevel or 10)

        return true
    elseif (SkillsSystem == "evolent_skills") then
        if (getEvolentSkill(skill)) then return true end

        print(("^3[zyke_lib] %s uses the skill '%s', which evolent_skills only takes from Skills in its config.lua. Add it there^7"):format(ResName, skill))

        return false
    elseif (SkillsSystem == "OT_skills") then
        -- OT_skills warns that registering while players are online can break it
        if (GetNumPlayerIndices() > 0) then return false end

        local data = {
            name = skill,
            label = definition.label,
            description = definition.description or definition.label,
            multiplier = 2.5,
            maxlevel = definition.maxLevel or 10,
            maxReward = 20,
            maxDeduction = 20,
        }

        for key, value in pairs(settings) do
            data[key] = value
        end

        exports["OT_skills"]:registerSkill(data)

        return true
    elseif (SkillsSystem == "kora_skills") then
        if (getKoraLabel(skill)) then return true end

        print(("^3[zyke_lib] %s uses the skill '%s', which kora_skills only takes from Config.skills and Config.skillOrder in its shared/config.lua. Add it there^7"):format(ResName, skill))

        return false
    end

    return false
end

local function followRestarts()
    if (isFollowingRestarts) then return end

    isFollowingRestarts = true

    ---@param resourceName string
    AddEventHandler("onResourceStart", function(resourceName)
        if (resourceName ~= SkillsSystem) then return end

        -- The resource still reads as starting during its own start event
        CreateThread(function()
            while (GetResourceState(resourceName) == "starting") do Wait(100) end

            if (resourceName ~= SkillsSystem or not Functions.skills.isAvailable()) then return end

            for skill, definition in pairs(definitions) do
                registerSkill(skill, definition)
            end
        end)
    end)
end

-- Call it from a thread that waited for HasLoaderFinished, the skills system is selected while the loader runs
---@param skill string
---@param definition SkillDefinition
---@return boolean registered @ false without a skills system, or when it takes no register call and its config has to list the skill
function Functions.skills.register(skill, definition)
    if (not isValidSkill(skill) or type(definition) ~= "table" or type(definition.label) ~= "string") then return false end

    definitions[skill] = definition

    followRestarts()

    if (not Functions.skills.isAvailable()) then return false end

    return registerSkill(skill, definition)
end

return Functions.skills