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
    end

    return nil
end

---@param skill string
---@return integer? level @ nil without a skills system, or when it can not tell on the client
function Functions.skills.getLevel(skill)
    if (not isValidSkill(skill) or not Functions.skills.isAvailable()) then return nil end

    if (SkillsSystem == "pickle_xp") then
        return tonumber(exports["pickle_xp"]:GetLevel(skill))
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
    end

    return nil
end

return Functions.skills