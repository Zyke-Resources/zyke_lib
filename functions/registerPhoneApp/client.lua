---@class PhoneApp
---@field id string @ Unique across every resource, such as "zyke_laptop_browser"
---@field name string
---@field description string @ Shown in the phone's App Store
---@field ui string @ A page of the calling resource as "resource/path/page.html"
---@field icon string @ An image URL, such as "https://cfx-nui-resource/icon.svg"
---@field developer? string
---@field preinstalled? boolean @ On every phone from the start, otherwise players get it from the phone's App Store
---@field price? integer @ What installing it costs, on phones that sell apps (lb-phone, qs-smartphone)
---@field remSizing? boolean @ The page sizes everything in rem or em, lb-phone then draws it sharp instead of scaling it

-- Apps on the running phone, yseries and qs-smartphone document no removal of an app they do not have
---@type table<string, boolean>
local added = {}

-- Phones that take apps of other resources, keyed by PhoneSystem
-- sd-phone replaces an app registered again, the others take it away first so a new name shows
-- yseries and qs-smartphone want the page's full address, qs-smartphone is the current one, not qs-smartphone-legacy
---@type table<string, fun(app: PhoneApp): boolean, string?>
local adds = {
    ["sd-phone"] = function(app)
        return exports["sd-phone"]:addCustomApp({
            identifier = app.id,
            name = app.name,
            description = app.description,
            developer = app.developer,
            defaultApp = app.preinstalled == true,
            ui = app.ui,
            icon = app.icon,
        })
    end,
    ["lb-phone"] = function(app)
        exports["lb-phone"]:RemoveCustomApp(app.id)

        return exports["lb-phone"]:AddCustomApp({
            identifier = app.id,
            name = app.name,
            description = app.description,
            developer = app.developer,
            defaultApp = app.preinstalled == true,
            ui = app.ui,
            icon = app.icon,
            price = app.price,
            fixBlur = app.remSizing == true,
        })
    end,
    -- yseries documents no return value
    ["yseries"] = function(app)
        if (added[app.id]) then exports.yseries:RemoveCustomApp(app.id) end

        exports.yseries:AddCustomApp({
            key = app.id,
            name = app.name,
            description = app.description,
            defaultApp = app.preinstalled == true,
            ui = "https://cfx-nui-" .. app.ui,
            icon = app.icon,
        })

        return true
    end,
    -- Refuses an app without a category ("missing_category"), Utilities is the only one its docs name
    ["qs-smartphone"] = function(app)
        if (added[app.id]) then exports["qs-smartphone"]:removeCustomApp(app.id) end

        return exports["qs-smartphone"]:addCustomApp({
            id = app.id,
            label = app.name,
            category = "Utilities",
            description = app.description,
            creator = app.developer,
            icon = app.icon,
            appStoreOnly = app.preinstalled ~= true,
            price = app.price,
            iframe = {url = "https://cfx-nui-" .. app.ui},
            custom = {enabled = true},
        })
    end,
    -- Replaces an app registered again. It runs the frame on the NUI origin of the resource in the ui, and covers the
    -- page until the page loads its compat.js, see docs/phone.md
    ["kora_phone"] = function(app)
        return exports["kora_phone"]:RegisterApp({
            identifier = app.id,
            name = app.name,
            description = app.description,
            resource = app.ui:match("^([^/]+)/"),
            ui = app.ui,
            icon = app.icon,
            defaultApp = app.preinstalled == true,
        })
    end,
}

-- Added again whenever the phone starts, it forgets the apps of other resources when it stops
---@type table<string, PhoneApp>
local apps = {}

---@param app PhoneApp
---@return boolean registered
---@return string? reason
local function add(app)
    local addApp = PhoneSystem and adds[PhoneSystem]
    if (not addApp) then return false, "unsupported" end

    local registered, err = addApp(app)
    added[app.id] = registered == true or nil
    if (registered) then return true end

    print(("^1[zyke_lib] %s could not add the %s app to %s: %s^7"):format(ResName, app.id, PhoneSystem, tostring(err)))

    return false, "failed"
end

-- The phone's exports answer a moment after it reports started
---@param resourceName string
AddEventHandler("onClientResourceStart", function(resourceName)
    if (resourceName ~= PhoneSystem or next(apps) == nil) then return end

    added = {}

    SetTimeout(1000, function()
        for _, app in pairs(apps) do
            add(app)
        end
    end)
end)

-- Puts an app of the calling resource on the running phone, which shows its page in a frame of its own
-- The page reaches its resource's NUI callbacks with fetch like any NUI page, call it again to change the app
---@param app PhoneApp
---@return boolean registered @ False while no phone that takes apps runs, the app is added once one starts
---@return string? reason @ "unsupported" or "failed"
function Functions.registerPhoneApp(app)
    apps[app.id] = app

    return add(app)
end

return Functions.registerPhoneApp