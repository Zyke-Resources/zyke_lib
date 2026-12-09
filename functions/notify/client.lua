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

-- For resources that show the text as HTML, so a < or & in it reads as written
local htmlEscapes = {["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&#39;"}

---@param text string
---@return string escaped
local function escapeHtml(text)
    return (tostring(text):gsub("[&<>\"']", htmlEscapes))
end

local pNotifyLayouts = {
    ["top"] = "topCenter",
    ["top-right"] = "topRight",
    ["top-left"] = "topLeft",
    ["bottom"] = "bottomCenter",
    ["bottom-right"] = "bottomRight",
    ["bottom-left"] = "bottomLeft",
    ["center-right"] = "centerRight",
    ["center-left"] = "centerLeft",
}

---@param key string
---@param formatting? any[] | string | number @ Values for the %s placeholders; a single value fills the only one
---@param length? number @ ms
---@param raw? boolean @ If true, we will not translate the key & use it as the translated string, it also does not apply any formatting
---@param _notifyType? string @ If provided, we will use it as the notification type instead of the default, primarily meant to substitute for raw
---@param position? string @ ox_lib position name, used by ox_lib, lation_ui & pNotify. The others show their own position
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

    if (NotificationSystem == "PNOTIFY") then
        exports["pNotify"]:SendNotification({
            text = escapeHtml(notifyStr),
            type = toInfoType(notifyType),
            timeout = length,
            layout = pNotifyLayouts[position],
        })

        return
    end

    if (NotificationSystem == "MYTHIC") then
        -- Its exports differ between versions, this event does not. It only has success, error & inform
        local mythicType = notifyType == "warning" and "error" or notifyType
        if (mythicType ~= "success" and mythicType ~= "error") then mythicType = "inform" end

        TriggerEvent("mythic_notify:client:SendAlert", {
            type = mythicType,
            text = escapeHtml(notifyStr),
            length = length,
        })

        return
    end

    if (Framework == "QB") then QB.Functions.Notify(notifyStr, notifyType, length) return end

    if (Framework == "QBX") then
        -- Qbox notifies through ox_lib, which has no "primary" type
        if (notifyType == "primary") then notifyType = "info" end

        exports["qbx_core"]:Notify(notifyStr, notifyType, length, nil, position)

        return
    end

    if (Framework == "KORA") then
        -- kora_lib takes info, success, warning or error, and a whole number of ms up to its configured maximum
        exports["kora_lib"]:notify_send({
            message = notifyStr,
            type = toInfoType(notifyType),
            duration = math.max(1, math.floor(tonumber(length) or defaultLength)),
            position = position,
        })

        return
    end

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