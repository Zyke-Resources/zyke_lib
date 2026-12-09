-- ms, for resources that need a duration
local defaultLength = 5000

-- Z.notify runs inside the calling resource, whose T only reads that resource's own locales
---@type table<string, string>
local titles = {}

---@param language string
---@return string? title
local function readTitle(language)
    -- The player picks the language, so it never reaches a file path unchecked
    if (type(language) ~= "string" or not language:find("^[%a_%-]+$")) then return nil end

    local source = LoadResourceFile(LibName, ("locales/%s.lua"):format(language))
    local chunk = source and load(source, ("@@%s/locales/%s.lua"):format(LibName, language))
    local strings = chunk and chunk()

    return type(strings) == "table" and strings.notificationTitle or nil
end

-- Follows the language zyke_lib's own text is shown in
---@return string title
local function getTitle()
    local language = LocalPlayer.state["zyke_lib:language"] or LibConfig.language or "en"
    if (not titles[language]) then titles[language] = readTitle(language) or readTitle("en") or "" end

    return titles[language]
end

-- For resources without zyke_lib's primary & inform types
---@param notifyType string
---@return string notifyType
local function toInfoType(notifyType)
    if (notifyType == "primary" or notifyType == "inform") then return "info" end

    return notifyType
end

---@param key string
---@param formatting? any[] | string | number @ Values for the %s placeholders; a single value fills the only one
---@param length? number @ ms
---@param raw? boolean @ If true, we will not translate the key & use it as the translated string, it also does not apply any formatting
---@param _notifyType? string @ If provided, we will use it as the notification type instead of the default, primarily meant to substitute for raw
---@param position? string @ ox_lib or lation_ui notification position. Ignored by fallback framework notifications
---@diagnostic disable-next-line: duplicate-set-field
function Functions.notify(key, formatting, length, raw, _notifyType, position)
    local notifyStr, notifyType = nil, _notifyType
    if (raw == true) then
        notifyStr = key
    else
        local localePosition = nil

        notifyStr, notifyType, localePosition = T(key, formatting)
        notifyType = notifyType or _notifyType
        position = position or localePosition
    end

    notifyType = notifyType or "primary"

    if (NotificationSystem == "OX" or NotificationSystem == "LATION") then
        -- Both take the same notification fields and have no "primary" type
        local data = {
            description = notifyStr,
            type = notifyType == "primary" and "info" or notifyType,
            duration = length,
            position = position,
        }

        if (NotificationSystem == "LATION") then
            exports["lation_ui"]:notify(data)
        else
            TriggerEvent("ox_lib:notify", data)
        end

        return
    end

    if (NotificationSystem == "WASABI") then
        -- WasabiUIKit requires at least one title to maintain consistency.
        local data = {
            title = getTitle(),
            text = notifyStr,
            type = notifyType == "primary" and "info" or notifyType,
            time = length,
        }

        exports["wasabi_uikit"]:Notification(data)

        return
    end

    if (NotificationSystem == "WASABI_NOTIFY") then
        exports["wasabi_notify"]:notify(getTitle(), notifyStr, length, toInfoType(notifyType))

        return
    end

    if (NotificationSystem == "OKOK") then
        exports["okokNotify"]:Alert(getTitle(), notifyStr, length or defaultLength, toInfoType(notifyType))

        return
    end

    if (NotificationSystem == "BRUTAL") then
        exports["brutal_notify"]:SendAlert(getTitle(), notifyStr, length or defaultLength, toInfoType(notifyType))

        return
    end

    if (NotificationSystem == "TNOTIFY") then
        -- Its tags turn ![url] into an image & {{url}} into a link, so text a player wrote could load any URL
        -- No position, its type check refuses the position string its docs describe
        exports["t-notify"]:Alert({
            style = toInfoType(notifyType),
            message = (tostring(notifyStr):gsub("!%[", "!\u{200B}["):gsub("{", "{\u{200B}")),
            duration = length,
        })

        return
    end

    if (Framework == "QB") then QB.Functions.Notify(notifyStr, notifyType, length) return end

    if (Framework == "ESX") then
        if (notifyType == "primary") then notifyType = "info" end
        if (notifyType == "warning") then notifyType = "error" end

        ESX.ShowNotification(notifyStr, notifyType, length)
        return
    end
end

RegisterNetEvent(ResName .. ":notify", function(key, formatting, length, raw, _notifyType, position)
    Functions.notify(key, formatting, length, raw, _notifyType, position)
end)

return Functions.notify