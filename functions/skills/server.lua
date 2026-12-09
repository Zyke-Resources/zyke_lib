Functions.skills = {}

-- XP is the total a player earned in a skill, on the same scale as getNextLevelXp. Levels are the skills system's own,
-- see docs/skills.md for where each one starts and what it can answer

---@class SkillDefinition
---@field label string @ Shown in the skills system's menu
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

---@return boolean available
function Functions.skills.isAvailable()
    return SkillsSystem ~= nil and GetResourceState(SkillsSystem) == "started"
end

---@param plyId PlayerId
---@param skill string
---@return number? xp @ nil without a skills system, or when it can not tell on the server
function Functions.skills.getXp(plyId, skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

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
---@return boolean sent @ false without a skills system, or for an invalid skill or amount
function Functions.skills.addXp(plyId, skill, amount)
    local xp = toAmount(amount)
    if (not xp or not isValidSkill(skill) or not Functions.skills.isAvailable()) then return false end

    if (SkillsSystem == "pickle_xp") then
        exports["pickle_xp"]:AddPlayerXP(plyId, skill, xp)
    end

    return true
end

---@param plyId PlayerId
---@param skill string
---@param amount integer
---@return boolean sent @ false without a skills system, or for an invalid skill or amount
function Functions.skills.removeXp(plyId, skill, amount)
    local xp = toAmount(amount)
    if (not xp or not isValidSkill(skill) or not Functions.skills.isAvailable()) then return false end

    if (SkillsSystem == "pickle_xp") then
        exports["pickle_xp"]:RemovePlayerXP(plyId, skill, xp)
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