HasLoaderFinished = false
LibName = "zyke_lib"
Context = IsDuplicityVersion() and "server" or "client"

ResName = GetCurrentResourceName()
local _, trimStart = ResName:find("_")
TrimmedResName = trimStart and ResName:sub(trimStart + 1) or ResName

-- Id/name for keymapping, to track if you are still holding the button
HoldingKeys = {}

if (Context == "client") then
    -- Calling resources store form callbacks locally because Lua functions cannot be sent through the zyke_lib export
    -- zyke_lib calls this private export to run the original onSelect in the resource that opened the form
    FormSelectHandlers = FormSelectHandlers or {}

    ---@param handlerId string @ Handler registration id from the calling resource
    ---@param buttonKey string @ Internal button key generated from button order
    ---@param values? table @ Current form values
    ---@param formId string @ Active form id
    ---@param action string @ Button action value
    ---@return table
    local function runFormSelectExport(handlerId, buttonKey, values, formId, action)
        local handlers = FormSelectHandlers[handlerId]
        local handler = handlers and handlers[buttonKey]

        if (not handler) then
            print(("^1[FORM] No local select handler registered for form '%s' button '%s'.^7"):format(
                tostring(formId),
                tostring(buttonKey)
            ))

            return {}
        end

        local result = handler(values or {}, formId, action)
        if (type(result) ~= "table") then return {} end

        return result
    end

    exports("__zyke_formSelect", runFormSelectExport)
end

local function empty() end

local warnedSystems = {}

-- UnlistedSystems is set by the loader for resources with zyke_systems in their fxmanifest.lua
---@param chunk string
---@param path "functions" | "formatting"
---@param index string
local function warnUnlistedSystems(chunk, path, index)
    if (not UnlistedSystems or LibConfig.silenceWarnings == true) then return end

    for globalName, systemName in pairs(UnlistedSystems) do
        if (not warnedSystems[systemName] and chunk:find("%f[%w_]" .. globalName .. "%f[^%w_]")) then
            warnedSystems[systemName] = true

            print(("^3[zyke_lib] %s uses %s.%s, which reads the %s system, but \"%s\" is not in zyke_systems in its fxmanifest.lua, so it is not awaited while the resource starts^7"):format(
                ResName,
                path == "functions" and "Z" or "Formatting",
                index,
                systemName,
                systemName
            ))
        end
    end
end

-- Load the chunk & function
---@param path "functions" | "formatting"
---@param self table
---@param index string
---@param isForceLoad? boolean @ Loaded for every resource while it starts, so it says nothing about what the resource uses
---@return function?
local function loadFunc(path, self, index, isForceLoad)
    self[index] = empty

    local contextChunk = LoadResourceFile(LibName, ("%s/%s/%s.lua"):format(path, index, Context))
    local sharedChunk = LoadResourceFile(LibName, ("%s/%s/shared.lua"):format(path, index))

    local chunk = sharedChunk or contextChunk
    local _context = sharedChunk and "shared" or Context

    if (chunk) then
        if (not isForceLoad) then warnUnlistedSystems(chunk, path, index) end

        local func, err = load(chunk, ("@@%s/%s/%s/%s.lua"):format(LibName, path, index, _context))
        if (not func or err) then return error(err) end

        local res = func()

        -- Check if this is a cached function
        if (type(res) == "table" and res.cached == true and res.fetch and res.get) then
            -- If we're in zyke_lib itself, register the fetcher with central cache
            if (ResName == LibName and RegisterCachedFunction) then
                RegisterCachedFunction(index, res.fetch)
            end

            -- Create a wrapper that fetches from cache once, then uses local cache
            local cacheKey = "_zykeCache_" .. index
            local getFunc = res.get

            local function cachedWrapper(...)
                local localCache = rawget(_G, cacheKey)
                if (not localCache) then
                    localCache = exports[LibName]:getCachedData(index)

                    -- Only store locally when fetch succeeds, otherwise keep nil so we retry next call
                    if (localCache ~= nil) then
                        rawset(_G, cacheKey, localCache)
                    end
                end

                if (not localCache) then return nil end

                return getFunc(localCache, ...)
            end

            self[index] = cachedWrapper

            return cachedWrapper
        end

        self[index] = res or empty

        return self[index]
    end
end

-- If the function is not cached, load it and cache it
-- Once it is cached, this will no longer run
local function execute(path, self, index, ...)
    local module = loadFunc(path, self, index)

    if (not module) then
        local function export(...)
            -- FiveM Lua exports discard the method-style self slot, so dynamic dot calls pass nil first
            return exports[LibName][index](nil, ...)
        end

        if (not ...) then
            self[index] = export
        end

        return export
    end

    return module
end

local debug_getinfo = debug.getinfo

Functions = setmetatable({
    name = LibName,
}, {
    __newindex = function(self, key, fn)
        rawset(self, key, fn)

        -- Auto-register exports when set from zyke_lib's own interfaces
        if (debug_getinfo(2, 'S').short_src:find('@zyke_lib/interfaces')) then
            exports(key, fn)
        end
    end,
    __index = function(self, index)
        return execute("functions", self, index)
    end,
    __call = function(self, index, ...)
        return execute("functions", self, index, ...)
    end,
})

Formatting = setmetatable({
    name = LibName,
}, {
    __index = function(self, index)
        return execute("formatting", self, index)
    end,
    __call = function(self, index, ...)
        return execute("formatting", self, index, ...)
    end,
})

-- Shorthand
Z = Functions

-- ##### Basics ##### --

-- Server convars win over config.lua, so a server.cfg setting outlives an update
-- A nested setting joins its path with "_", such as zyke_missionTracker_position
local unsetConvar = "__zyke_lib_unset__"

---@param value string
---@param default boolean | number | string @ Value in config.lua, which sets the type
---@return boolean | number | string | nil converted @ nil when the value does not fit the type
local function convertConvarValue(value, default)
    local valueType = type(default)
    if (valueType == "number") then return tonumber(value) end
    if (valueType ~= "boolean") then return value end

    value = value:lower()
    if (value == "true" or value == "1") then return true end
    if (value == "false" or value == "0") then return false end
end

---@param name string
---@param value string
---@param default any
local function warnInvalidConvar(name, value, default)
    print(("^1[zyke_lib] Invalid value '%s' in the %s convar, it needs a %s. Using '%s' from config.lua instead^7"):format(value, name, type(default), tostring(default)))
end

-- Lists are comma separated, so an empty value is an empty list
---@param name string
---@param value string
---@param default any[]
---@return any[] list
local function convertConvarList(name, value, default)
    local list = {}
    for item in value:gmatch("[^,]+") do
        local item = item:match("^%s*(.-)%s*$")

        if (item ~= "") then
            local converted = convertConvarValue(item, default[1] or "")

            if (converted == nil) then
                warnInvalidConvar(name, item, default[1])
            else
                list[#list + 1] = converted
            end
        end
    end

    return list
end

---@param config table @ Settings from config.lua, changed in place
---@param prefix string @ Convar name of the table
---@param used string[] @ Gets the names of the convars that were set
local function applyConfigConvars(config, prefix, used)
    for key, default in pairs(config) do
        local name = prefix .. "_" .. key
        local isTable = type(default) == "table"

        if (isTable and #default == 0 and next(default) ~= nil) then
            applyConfigConvars(default, name, used)
        else
            local value = GetConvar(name, unsetConvar)

            if (value ~= unsetConvar) then
                local converted = isTable and convertConvarList(name, value, default) or convertConvarValue(value, default)

                if (converted == nil) then
                    warnInvalidConvar(name, value, default)
                else
                    config[key] = converted
                    used[#used + 1] = name
                end
            end
        end
    end
end

LibConfig = load(LoadResourceFile(LibName, "config.lua"))()

local configConvars = {}

applyConfigConvars(LibConfig, "zyke", configConvars)

if (#configConvars > 0) then Functions.debug.internal("config.lua settings set by convars:", table.concat(configConvars, ", ")) end

T, Translations, TFor = load(LoadResourceFile(LibName, "translations.lua"))()

-- Verify UI build
local hasUISrc = LoadResourceFile(GetCurrentResourceName(), "nui_source/index.html")
local hasUIBuild = LoadResourceFile(GetCurrentResourceName(), "nui/index.html")
if (hasUISrc and not hasUIBuild) then
    while (1) do
        print("^1UI source files found, but no UI build found. Please build the UI or download the build version from the GitHub repository.^7")
        print("https://docs.zykeresources.com/common-issues/invalid-files#downloading-source-files")

        Wait(1000)
    end
end

local loaderChunk = LoadResourceFile(LibName, "loader.lua")
local loaderFunc, err = load(loaderChunk, ("@@%s/loader.lua"):format(LibName))
if (not loaderFunc or err) then
    error(err)
end

loaderFunc()

-- ##### Force Loading ##### --

-- Force loading to ensure both contexts are started
local forceLoad = {
    "notify/client.lua",
    "createUniqueId/server.lua",
    "hasPermission/server.lua",
    "getPlayersOnJob/server.lua",
    "getJobData/server.lua",
    "getGangData/server.lua",
    "getCharacter/server.lua",
    "getPhoneNumber/server.lua",
    "getVehicles/server.lua",
    "getAccountIdentifier/server.lua",
    "getJobs/server.lua",
    "getPlayers/server.lua",
    "getPlayersInArea/server.lua",
    "getVehicleClass/server.lua",
    "getModelMaxSeats/server.lua",
    "getModelLabel/server.lua",
    "translateVehicleModelHash/server.lua",
    "vehicleKeys/client.lua",
}

for i = 1, #forceLoad do
    local start = forceLoad[i]:find("/")
    local name = forceLoad[i]:sub(1, start - 1)

    -- The resource's files run while the loader waits, a module they used is loaded already and would register its handlers twice
    if (rawget(Functions, name) == nil) then loadFunc("functions", Functions, name, true) end
end

-- Automatically version checking with support for legacy system where we individually imported this
if (Context == "server") then
    ---@param metadataKey string
    ---@param idx integer
    ---@return boolean
    local function isScriptVersionChecker(metadataKey, idx)
        local script = GetResourceMetadata(GetCurrentResourceName(), metadataKey, idx)

        return script:find("@zyke_lib/versionchecker.lua") ~= nil
    end

    -- Legacy support for resources that import the versionchecker in their fxmanifest
    local shouldSkip = false
    local serverScripts = GetNumResourceMetadata(GetCurrentResourceName(), "server_script")
    for i = 1, serverScripts do
        if (isScriptVersionChecker("server_script", i - 1)) then
            shouldSkip = true
            break
        end
    end

    if (not shouldSkip) then
        local loaderScripts = GetNumResourceMetadata(GetCurrentResourceName(), "loader")
        for i = 1, loaderScripts do
            if (isScriptVersionChecker("loader", i - 1)) then
                shouldSkip = true
                break
            end
        end
    end

    if (not shouldSkip) then
        local versionChunk = LoadResourceFile(LibName, "versionchecker.lua")
        local versionFunc, err = load(versionChunk, ("@@%s/versionchecker.lua"):format(LibName))
        if (not versionFunc or err) then
            error(err)
        end

        versionFunc()
    end
end

HasLoaderFinished = true
TriggerEvent("zyke_lib:OnLoaderFinished")