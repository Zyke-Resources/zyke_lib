Functions.doorlock = {}

---@class DoorlockDoor
---@field model string | integer
---@field coords vector3
---@field heading number

---@class DoorlockEntry
---@field name string @ Unique name the door is found by, renaming it adds the door again
---@field doors DoorlockDoor[] @ One door, or both halves of a double door
---@field label? string @ Name door locks show for it, the name when left out
---@field group? string @ Building the door belongs to in door locks that group doors, such as rcore_doorlock
---@field jobs? string | string[] | SpecificJob | SpecificJob[]
---@field locked? boolean @ State a new door starts in, true when left out
---@field distance? number @ Metres from the door a player can use it
---@field auto? boolean @ Opens by itself once unlocked, such as a garage or sliding door, in door locks that tell those apart
---@field pin? string @ Code for door locks that can't take a job from another resource, such as rcore_doorlock

-- Add providers by checking DoorlockSystem inside each method and calling their API directly

-- Seconds a door lock that is still starting is waited for
local startTimeout = 10
-- Metres between a door and one the door lock already has for them to count as the same door
local sameDoorDistance = 0.1

---@param model string | integer
---@return integer modelHash
local function getModelHash(model)
    return type(model) == "string" and joaat(model) or model
end

---@param jobs string | string[] | SpecificJob | SpecificJob[]
---@return table<string, integer> groups @ Job name to lowest grade
local function getJobGrades(jobs)
    if (type(jobs) == "string") then jobs = {jobs} end
    if (jobs.name) then jobs = {jobs} end

    local groups = {}
    for i = 1, #jobs do
        local job = jobs[i]

        if (type(job) == "string") then
            groups[job] = 0
        else
            groups[job.name] = job.minGrade or 0
        end
    end

    return groups
end

-- Door locks are detected while the calling resource's scripts load, so a door added at its start waits for that
---@return boolean started
local function awaitProvider()
    while (not HasLoaderFinished) do Wait(10) end

    if (not DoorlockSystem) then return false end

    local timeoutAt = GetGameTimer() + startTimeout * 1000
    while (GetResourceState(DoorlockSystem) == "starting" and GetGameTimer() < timeoutAt) do
        Wait(100)
    end

    return GetResourceState(DoorlockSystem) == "started"
end

-- ox_doorlock fills its door list after its own start, so its table is read directly to not add a door twice
---@param entry DoorlockEntry
---@return boolean ensured
---@return string? reason
local function ensureOxDoor(entry)
    if (not MySQL) then return false, "databaseUnavailable" end

    local exists = MySQL.scalar.await("SELECT 1 FROM ox_doorlock WHERE name = ? LIMIT 1", {entry.name})
    if (exists) then return true end

    local door = {
        name = entry.name,
        groups = entry.jobs and getJobGrades(entry.jobs) or nil,
        state = entry.locked == false and 0 or 1,
        maxDistance = entry.distance or 2.0,
        auto = entry.auto or nil,
    }

    local doors = {}
    for i = 1, #entry.doors do
        local half = entry.doors[i]
        doors[i] = {
            model = getModelHash(half.model),
            coords = half.coords,
            heading = math.floor(half.heading + 0.5),
        }
    end

    if (#doors == 1) then
        door.model = doors[1].model
        door.coords = doors[1].coords
        door.heading = doors[1].heading
    else
        door.doors = doors
    end

    local doorId = exports["ox_doorlock"]:createDoor(door)
    if (not doorId) then return false, "doorNotAdded" end

    return true
end

-- rcore_doorlock takes one door at a time and has no documented way to give a door a job from another resource,
-- so each half is added on its own and opens with the entry's pin until the server owner sets access in its menu
---@param entry DoorlockEntry
---@return boolean ensured
---@return string? reason
local function ensureRcoreDoor(entry)
    local existing = exports["rcore_doorlock"]:getSqlDoors()

    for i = 1, #entry.doors do
        local half = entry.doors[i]
        local isAdded = false

        for _, door in pairs(existing) do
            local coords = door.coords
            if (coords and #(vec3(coords.x, coords.y, coords.z) - half.coords) < sameDoorDistance) then
                isAdded = true

                break
            end
        end

        if (not isAdded) then
            local added = exports["rcore_doorlock"]:addDoor({
                label = entry.label or entry.name,
                group = entry.group or entry.label or entry.name,
                model = half.model,
                coords = vec4(half.coords.x, half.coords.y, half.coords.z, half.heading),
                distance = entry.distance or 2.0,
                defaultState = entry.locked == false and 0 or 1,
                soundFiles = {lock = "rcore_basic_lock", unlock = "rcore_basic_unlock"},
                access = entry.pin and {pin = {enabled = true, type = "pin", name = entry.pin}} or {},
                createdBy = "admin",
            })
            if (not added) then return false, "doorNotAdded" end
        end
    end

    return true
end

-- Doors added at runtime get an ID of lowercase letters, digits, - and _, so the name is turned into one
---@param name string
---@return string? doorId
local function getKoraDoorId(name)
    local doorId = name:lower():gsub("[^%w_-]", "-"):gsub("^[_-]+", ""):sub(1, 64)
    if (doorId == "") then return nil end

    return doorId
end

-- Its own config may key a door by any name, a door added at runtime has the name turned into an ID
---@param name string
---@return string? doorId
local function findKoraDoorId(name)
    if (exports["kora_doorlock"]:getDoor(name)) then return name end

    local doorId = getKoraDoorId(name)
    if (doorId and exports["kora_doorlock"]:getDoor(doorId)) then return doorId end

    return nil
end

-- kora_doorlock loads its saved doors and takes new ones only once its database is ready, which it does not expose,
-- so a door it does not have yet is added again until it takes it or the wait runs out
---@param entry DoorlockEntry
---@return boolean ensured
---@return string? reason
local function ensureKoraDoor(entry)
    local doorId = getKoraDoorId(entry.name)
    if (not doorId) then return false, "invalidDoor" end

    local door = {
        id = doorId,
        label = entry.label or entry.name,
        groups = entry.jobs and getJobGrades(entry.jobs) or nil,
        locked = entry.locked ~= false,
        distance = entry.distance,
        automatic = entry.auto == true,
    }

    local doors = {}
    for i = 1, #entry.doors do
        local half = entry.doors[i]
        doors[i] = {
            model = getModelHash(half.model),
            coords = half.coords,
            heading = half.heading,
        }
    end

    if (#doors == 1) then
        door.model = doors[1].model
        door.coords = doors[1].coords
        door.heading = doors[1].heading
    else
        door.doors = doors
    end

    local timeoutAt = GetGameTimer() + startTimeout * 1000
    while (true) do
        if (findKoraDoorId(entry.name)) then return true end
        if (exports["kora_doorlock"]:createDoor(door)) then return true end
        if (GetGameTimer() >= timeoutAt) then return false, "doorNotAdded" end

        Wait(500)
    end
end

---@param name string
---@param locked boolean
---@return boolean changed
---@return string? reason
local function setOxDoorLocked(name, locked)
    local door = exports["ox_doorlock"]:getDoorFromName(name)
    if (not door) then return false, "doorNotFound" end

    -- Called from another resource's export there is no player source, so ox_doorlock skips its own access check
    local changed = exports["ox_doorlock"]:setDoorState(door.id, locked and 1 or 0)
    if (not changed) then return false, "doorNotChanged" end

    return true
end

-- rcore_doorlock has no door names, so every door added under the name as its label changes, both halves included
---@param name string
---@param locked boolean
---@return boolean changed
---@return string? reason
local function setRcoreDoorLocked(name, locked)
    local isFound, isChanged = false, true

    for doorId, door in pairs(exports["rcore_doorlock"]:getSqlDoors()) do
        if (door.label == name) then
            isFound = true

            if (not exports["rcore_doorlock"]:changeDoorState(door.id or doorId, locked and 1 or 0)) then isChanged = false end
        end
    end

    if (not isFound) then return false, "doorNotFound" end
    if (not isChanged) then return false, "doorNotChanged" end

    return true
end

---@param name string
---@param locked boolean
---@return boolean changed
---@return string? reason
local function setKoraDoorLocked(name, locked)
    local doorId = findKoraDoorId(name)
    if (not doorId) then return false, "doorNotFound" end

    -- Skips its access checks and changes the door linked to it as well
    if (not exports["kora_doorlock"]:setDoorState(doorId, locked)) then return false, "doorNotChanged" end

    return true
end

-- qb-doorlock only takes a state change from a player with a character, so one stands in and its access check is
-- skipped. It keeps its doors to itself, so a name missing from its configs can't be told apart from a change
---@param name string
---@param locked boolean
---@return boolean changed
---@return string? reason
local function setQbDoorLocked(name, locked)
    local players = Functions.getPlayers()
    local standIn = nil

    for i = 1, #players do
        if (Functions.getIdentifier(players[i])) then
            standIn = players[i]
            break
        end
    end

    if (not standIn) then return false, "noPlayers" end

    -- doorID, locked, src, usedLockpick, unlockAnyway, enableSounds, enableAnimation, sentSource
    TriggerEvent("qb-doorlock:server:updateState", name, locked, false, false, true, true, false, standIn)

    return true
end

---@return string? providerName
function Functions.doorlock.getProvider()
    return DoorlockSystem
end

---@return boolean available
function Functions.doorlock.isAvailable()
    return DoorlockSystem ~= nil and GetResourceState(DoorlockSystem) == "started"
end

-- Adds the door to the door lock unless it already has it, so a door the server owner changed keeps their changes
-- qb-doorlock reads its doors from its own config files, the resource ships those instead
---@param entry DoorlockEntry
---@return boolean ensured @ The door lock has the door, added now or before
---@return string? reason @ doorlockUnavailable, doorlockConfigOnly, invalidDoor, databaseUnavailable or doorNotAdded
function Functions.doorlock.ensure(entry)
    if (not awaitProvider()) then return false, "doorlockUnavailable" end
    if (DoorlockSystem == "qb-doorlock") then return false, "doorlockConfigOnly" end
    if (type(entry) ~= "table" or type(entry.name) ~= "string" or type(entry.doors) ~= "table") then return false, "invalidDoor" end
    if (#entry.doors < 1 or #entry.doors > 2) then return false, "invalidDoor" end

    if (DoorlockSystem == "ox_doorlock") then return ensureOxDoor(entry) end
    if (DoorlockSystem == "rcore_doorlock") then return ensureRcoreDoor(entry) end
    if (DoorlockSystem == "kora_doorlock") then return ensureKoraDoor(entry) end

    return false, "doorlockUnavailable"
end

-- Locks or unlocks a door for every player by the name it was added with, the door's config key in qb-doorlock and kora_doorlock
---@param name string
---@param locked boolean
---@return boolean changed
---@return string? reason @ doorlockUnavailable, invalidDoor, doorNotFound, doorNotChanged or noPlayers
function Functions.doorlock.setLocked(name, locked)
    if (not awaitProvider()) then return false, "doorlockUnavailable" end
    if (type(name) ~= "string" or type(locked) ~= "boolean") then return false, "invalidDoor" end

    if (DoorlockSystem == "ox_doorlock") then return setOxDoorLocked(name, locked) end
    if (DoorlockSystem == "rcore_doorlock") then return setRcoreDoorLocked(name, locked) end
    if (DoorlockSystem == "kora_doorlock") then return setKoraDoorLocked(name, locked) end
    if (DoorlockSystem == "qb-doorlock") then return setQbDoorLocked(name, locked) end

    return false, "doorlockUnavailable"
end

return Functions.doorlock