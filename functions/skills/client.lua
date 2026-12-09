Functions.skills = {}

-- Read-only, XP is only changed on the server. XP is the total the player earned in a skill, on the same scale as
-- getNextLevelXp

---@param skill any
---@return boolean isValid
local function isValidSkill(skill)
    return type(skill) == "string" and skill ~= ""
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

---@return boolean available
function Functions.skills.isAvailable()
    return SkillsSystem ~= nil and GetResourceState(SkillsSystem) == "started"
end

---@param skill string
---@return number? xp @ nil without a skills system, or when it can not tell on the client
function Functions.skills.getXp(skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        return tonumber(exports["pickle_xp"]:GetXP(skill))
    elseif (SkillsSystem == "evolent_skills") then
        return tonumber(exports["evolent_skills"]:getSkillXp(skill))
    elseif (SkillsSystem == "OT_skills") then
        local skillData = exports["OT_skills"]:getSkill(skill)

        return type(skillData) == "table" and tonumber(skillData.xp) or nil
    elseif (SkillsSystem == "kora_skills") then
        local skillData = exports["kora_skills"]:getRep(skill)

        return type(skillData) == "table" and tonumber(skillData.xp) or nil
    end

    return nil
end

---@param skill string
---@return integer? level @ nil without a skills system, or when it can not tell on the client
function Functions.skills.getLevel(skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        return tonumber(exports["pickle_xp"]:GetLevel(skill))
    elseif (SkillsSystem == "evolent_skills") then
        return tonumber(exports["evolent_skills"]:getSkillLevel(skill))
    elseif (SkillsSystem == "OT_skills") then
        local skillData = exports["OT_skills"]:getSkill(skill)

        return type(skillData) == "table" and tonumber(skillData.level) or nil
    elseif (SkillsSystem == "kora_skills") then
        local skillData = exports["kora_skills"]:getRep(skill)

        return type(skillData) == "table" and tonumber(skillData.level) or nil
    end

    return nil
end

-- For showing a requirement, the server checks it again with its own Z.skills.hasLevel
---@param skill string
---@param level integer @ Lowest level that passes
---@return boolean? hasLevel @ Always true without a skills system, nil when the skills system can not tell on the client
function Functions.skills.hasLevel(skill, level)
    if (not Functions.skills.isAvailable()) then return true end

    local current = Functions.skills.getLevel(skill)
    if (not current) then return nil end

    return current >= (tonumber(level) or 0)
end

---@param skill string
---@return string? label @ nil without a skills system, or when it has no label for the skill on the client
function Functions.skills.getLabel(skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        local categories = exports["pickle_xp"]:GetXPData()
        local category = type(categories) == "table" and categories[skill]

        return type(category) == "table" and category.label or nil
    elseif (SkillsSystem == "evolent_skills") then
        local settings = getEvolentSkill(skill)

        return settings and settings.label
    elseif (SkillsSystem == "devhub_skillTree") then
        local config = exports["devhub_skillTree"]:getConfig()
        local categories = type(config) == "table" and config.SkillsCategory or {}

        for i = 1, #categories do
            if (categories[i].skill == skill) then return categories[i].title end
        end
    elseif (SkillsSystem == "kora_skills") then
        local skills = exports["kora_skills"]:GetSkillsData()

        return type(skills) == "table" and skills[skill] or nil
    end

    return nil
end

---@param skill string
---@return number? xp @ Total XP that reaches the next level, nil at the highest level or when the skills system can not tell
function Functions.skills.getNextLevelXp(skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        local level = tonumber(exports["pickle_xp"]:GetLevel(skill))
        if (not level) then return nil end

        return getPickleNextLevelXp(skill, level)
    elseif (SkillsSystem == "evolent_skills") then
        local level = tonumber(exports["evolent_skills"]:getSkillLevel(skill))
        if (not level) then return nil end

        return getEvolentNextLevelXp(skill, level)
    elseif (SkillsSystem == "kora_skills") then
        -- At the highest level its nextLevelXp is that level's own XP
        local skillData = exports["kora_skills"]:getRep(skill)
        if (type(skillData) ~= "table" or skillData.level >= skillData.maxLevel) then return nil end

        return tonumber(skillData.nextLevelXp)
    end

    return nil
end

return Functions.skills