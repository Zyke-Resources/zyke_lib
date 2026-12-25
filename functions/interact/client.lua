-- One declaration per interaction, shown through the server's interaction system. A new system is a backend here,
-- with sync when it needs points in the world, or add and remove when it takes whole entities. canInteract must not yield
Functions.interact = {}

---@class InteractionContext
---@field id string @ Interaction the option belongs to
---@field option string @ Option id
---@field spot string @ Spot id, "main" for an interaction with a single spot
---@field entity? integer
---@field coords vector3 @ World position of the spot
---@field distance number @ Metres from the player to the spot
---@field data? any @ The spot's data, or the interaction's
---@field aimedAt? vector3 @ Where a target menu's ray landed, for an option that reads which part of an entity was aimed at
---@field look? integer @ Only with mostPoints, where a spot has the same context at every look: another number means another look

---@class InteractionOption
---@field id string @ Unique within the interaction, submenus included
---@field label string | fun(ctx: InteractionContext): string @ A function is read on every refresh; a target menu reads it once, without an entity
---@field icon? string @ Font Awesome classes, for systems that show icons
---@field hint? string | fun(ctx: InteractionContext): string? @ Smaller line under the label, for systems that show one
---@field canInteract? fun(ctx: InteractionContext): boolean? @ Hidden while it returns false
---@field onSelect? fun(ctx: InteractionContext): boolean? @ May yield. Returning false says the action was refused, which shakes the point where a system can
---@field meter? InterestPointMeter @ A level bar in front of the hint, where a system can
---@field attention? boolean @ The hint stands out, such as for something that has run out, where a system can
---@field disabled? boolean @ Listed dimmed and refused where a system can, otherwise hidden. For an option whose hint says why it can not be used
---@field options? InteractionOption[] @ Opens as a submenu, listed with its parent's label where a system has no menus
---@field extras? table<string, table> @ Raw option fields by system: "ox_target", "qb-target", "kora_target" or "sleepless_interact"

---@class InteractionSpot
---@field id? string @ Stable within the interaction, defaults to its index
---@field entity? integer @ What the spot is on, for an interaction without an entity or scope of its own, so it follows it and a system that hides points by kind knows what it is on
---@field offset? vector3 @ Entity-local metres, from the bone when one is given
---@field bone? string | integer @ Bone name or index
---@field coords? vector3 @ World position, taken as is
---@field reach? number @ Metres the player can use it from
---@field flat? boolean @ Reach ignores height
---@field showDistance? number @ Metres it is marked from
---@field opacity? number @ 0 to 1, dims a point that can not be used right now where a system can
---@field exactShowDistance? boolean @ The show distance is held as given where a system would mark the spot from a little past its reach
---@field rooms? integer[] @ Room indexes of the spot's interior that count as one room, for a system that hides spots in other rooms
---@field always? boolean @ Used with the interact key without aiming at it, where a system judges aim. For the one thing a player can do, such as standing up from a seat
---@field options? string[] @ Ids of the top-level options offered here, all of them when omitted
---@field title? string @ Names what the options are for, above several of them, where a system can
---@field note? InterestPointNote @ Text beside the point while the player is near but not aiming at it, where a system can
---@field attention? boolean @ Marks the point as needing the player, where a system can
---@field data? any

---@class InteractionZone
---@field size? vector3 @ Box around the coords, a sphere when omitted
---@field offset? vector3 @ World metres from the coords to the middle of the area, for a point at the edge of what it is on
---@field rotation? number
---@field radius? number
---@field debug? boolean

---@class InteractionDetails : InteractionSpot
---@field entity? integer @ One entity
---@field scope? "vehicle" | "ped" | "player" | "object" | "model" @ Every entity of a kind, in place of one entity or coords
---@field models? (string | integer)[] @ For the model scope
---@field entities? fun(): integer[] @ The scope's entities when the resource knows them, saves reading the game's pools
---@field attached? fun(entity: integer): integer[]? @ Objects fixed to an entity that cover its spots, so a target menu opens on them too
---@field spots? InteractionSpot[] | fun(entity?: integer): InteractionSpot[]? @ Several spots, or the spots an entity has right now
---@field zone? InteractionZone @ Area a target menu opens on for an interaction at coords
---@field targetDistance? number @ Metres a target menu lists the options from, defaults to the reach
---@field enabled? fun(): boolean @ Nothing of the interaction is offered while it returns false, checked before anything else is read
---@field ignoreRooms? boolean @ Marked from other rooms too
---@field priority? number @ Higher lists its options first where spots share a point
---@field style? "auto" | "point" | "target" @ Holds this interaction to one kind, in place of the resource's style
---@field options InteractionOption[]

---@class InteractionSettings
---@field style? "auto" | "point" | "target" @ auto follows the server's interaction system, point and target hold this resource to one kind
---@field canOffer? fun(): boolean @ No interaction of the resource is offered while it returns false
---@field refreshMs? integer
---@field idleMs? integer @ Refresh rate while nothing is near
---@field showDistance? number
---@field mergeDistance? number @ Spots closer together than this share one point
---@field aimRadius? number @ 1080p pixels from the screen centre a point can be and still count as aimed at, for systems that judge aim
---@field keepWhileSelecting? boolean @ Points stay marked while an onSelect runs
---@field mostPoints? integer | false @ At most this many points, the nearest that offer something, and nothing is asked of those further off. What is in reach and what first names always has one
---@field first? table<string, table<string, boolean>> @ Spots by interaction, then by spot id, that take their place before nearer ones, for mostPoints. Read on every refresh

---@class InteractionNode : InteractionOption
---@field name string @ Unique across resources
---@field root string @ Id of its top-level option
---@field parent? InteractionNode
---@field options? InteractionNode[]

---@class InteractionRegistration : InteractionDetails
---@field id string
---@field sequence integer
---@field reach number
---@field nodes InteractionNode[]
---@field byName table<string, InteractionNode>
---@field modelLookup? table<integer, true>
---@field scanned? integer[]
---@field scannedAt? integer
---@field system? string @ The system it is shown through

---@class ResolvedSpot
---@field id string
---@field entity? integer
---@field coords vector3
---@field reach number
---@field flat? boolean
---@field showDistance? number
---@field opacity? number
---@field exactShowDistance? boolean
---@field rooms? integer[]
---@field always? boolean
---@field allowed? table<string, true>
---@field nodes InteractionNode[] @ The options offered here
---@field key? string @ Of a point it heads, made when it first does
---@field entry? InteractionEntry @ What it offered last
---@field context? InteractionContext @ Used again at every look, with mostPoints only
---@field rank? number @ The lowest is chosen first, with mostPoints only
---@field order? integer @ Among those found, with mostPoints only
---@field point? InteractionPoint @ The one it was put on last
---@field isMarked? boolean @ Its point was offered last, with mostPoints only
---@field isChosen? boolean @ In this refresh, with mostPoints only
---@field title? string
---@field note? InterestPointNote
---@field attention? boolean
---@field data? any

---@class InteractionBranch
---@field node InteractionNode
---@field label string
---@field hint? string
---@field options? InteractionBranch[]

---@class InteractionEntry
---@field registration InteractionRegistration
---@field spot ResolvedSpot
---@field branches InteractionBranch[]

---@class InteractionPoint
---@field key string @ Stable between refreshes
---@field entity? integer
---@field coords vector3
---@field reach number
---@field flat? boolean
---@field showDistance? number
---@field opacity? number
---@field exactShowDistance? boolean
---@field rooms? integer[]
---@field always? boolean
---@field ignoreRooms? boolean
---@field held? boolean @ Every spot merged into it only shows while zyke_target's target key is held
---@field inReach boolean
---@field title? string
---@field note? InterestPointNote
---@field attention? boolean
---@field entries InteractionEntry[]
---@field nextInCell? InteractionPoint @ During a refresh, another one near
---@field index integer @ Among those of its refresh

---@class InteractionBackend
---@field sync? fun(points: InteractionPoint[]) @ Fed the points near the player on every refresh
---@field add? fun(registration: InteractionRegistration) @ Fed each interaction once, in place of sync
---@field remove? fun(registration: InteractionRegistration)
---@field tick? fun() @ Runs on the idle interval for a backend without sync
---@field clear fun()
---@field shake? fun(key: string)
---@field getAimed? fun(): string?, string? @ Key of the point the player is on and the name of its selected option

---@type table<string, InteractionRegistration>
local registrations = {}
local sequence = 0

---@type InteractionSettings
local settings = {
    style = "auto",
    refreshMs = 300,
    idleMs = 1000,
    mergeDistance = 0.3,
}

-- zyke_target's own show distance, read once it runs
---@type number?
local targetShowDistance

-- Metres spots are offered from: the resource's own setting, or the one zyke_target draws the points with
---@return number showDistance
local function getShowDistance()
    if (settings.showDistance) then return settings.showDistance end
    if (not targetShowDistance and GetResourceState("zyke_target") == "started") then targetShowDistance = exports["zyke_target"]:getShowDistance() end

    return targetShowDistance or 10.0
end

-- zyke_target's holdToShow setting, read once it runs
---@type table<string, boolean>?
local holdKinds

-- What zyke_target was given last, by set and by the point's id
---@type table<string, {markers: table<string, InterestPoint>, count: integer, aimRadius?: number}>
local sent = {}

-- A restarted zyke_target may draw with other settings, and has no points
---@param resourceName string
AddEventHandler("onClientResourceStart", function(resourceName)
    if (resourceName == "zyke_target") then targetShowDistance, holdKinds, sent = nil, nil, {} end
end)

-- Whether zyke_target only shows this spot while its target key is held: by the kind of thing it sits on, or because
-- the interaction asks for the target style
---@param registration InteractionRegistration
---@param entity? integer
---@return boolean held
local function isHeld(registration, entity)
    if (not holdKinds and GetResourceState("zyke_target") == "started") then holdKinds = exports["zyke_target"]:getHoldToShow() end
    if (not holdKinds) then return false end
    if (holdKinds.targetStyle and (registration.style or settings.style) == "target") then return true end
    if (not entity) then return holdKinds.places == true end

    local entityType = GetEntityType(entity)
    if (entityType == 1) then return holdKinds[IsPedAPlayer(entity) and "players" or "peds"] == true end

    return holdKinds[entityType == 2 and "vehicles" or "objects"] == true
end

local zeroOffset = vector3(0.0, 0.0, 0.0)
local defaultReach = 2.0
-- Metres past the show distance a scope's entities are read from
local scanPadding = 12.0
local scanMs = 1000
local spotCacheMs = 200
local pools = {vehicle = {"CVehicle"}, ped = {"CPed"}, object = {"CObject"}, model = {"CObject", "CVehicle", "CPed"}}

---@type table<string, InteractionBackend>
local backends = {}
---@type table<string, boolean> @ The systems an interaction has been shown through since the resource started
local used = {}
---@type InteractionPoint[]
local points = {}
local running = false
-- An onSelect is running
local selecting = false

-- Milliseconds a refresh of its own accord takes of one frame at least before it goes on in the next one, and within which
-- it is through. What the last two took says how much of a frame that needs, by the shorter, as one can fall on a hitch
local frameMs, spreadMs = 2, 80
---@type integer?, integer?
local lastTookMs, beforeTookMs
-- Counts the refreshes, so one that is spread over frames ends when another begins
local refreshId = 0

---@param regId string
---@param options InteractionOption[]
---@param byName table<string, InteractionNode>
---@param parent? InteractionNode
---@return InteractionNode[] nodes
local function createNodes(regId, options, byName, parent)
    local nodes = {}

    for i = 1, #options do
        local option = options[i]
        local name = ("%s:%s:%s"):format(ResName, regId, option.id)
        if (byName[name]) then error(("[zyke_lib] Z.interact.add: option id '%s' is used twice in '%s'"):format(option.id, regId), 3) end

        local node = {
            id = option.id,
            name = name,
            root = parent and parent.root or option.id,
            parent = parent,
            label = option.label,
            icon = option.icon,
            hint = option.hint,
            canInteract = option.canInteract,
            onSelect = option.onSelect,
            extras = option.extras,
            meter = option.meter,
            attention = option.attention,
            disabled = option.disabled,
        }

        byName[name] = node
        nodes[#nodes + 1] = node

        if (option.options) then node.options = createNodes(regId, option.options, byName, node) end
    end

    return nodes
end

---@param a any
---@param b any
---@return boolean isSame @ Tables by what is in them
local function isSameValue(a, b)
    if (a == b) then return true end
    if (type(a) ~= "table" or type(b) ~= "table") then return false end

    for key, value in pairs(a) do
        if (not isSameValue(value, b[key])) then return false end
    end

    for key in pairs(b) do
        if (a[key] == nil) then return false end
    end

    return true
end

---@class InteractionOffer @ What a spot's list of options comes to
---@field registration InteractionRegistration
---@field listed string[] @ As the list was
---@field allowed table<string, true>
---@field nodes InteractionNode[]

---@type table<string[], InteractionOffer>
local offers = setmetatable({}, {__mode = "k"})

-- A kitchen's spots each name a few of a hundred options, so the list is only read again when it changed
---@param registration InteractionRegistration
---@param options string[]
---@return InteractionOffer offer
local function getOffer(registration, options)
    local offer = offers[options]
    local isSame = offer ~= nil and offer.registration == registration and #offer.listed == #options

    for i = 1, isSame and #options or 0 do
        isSame = isSame and offer.listed[i] == options[i]
    end

    if (isSame) then return offer end

    offer = {registration = registration, listed = {}, allowed = {}, nodes = {}}

    for i = 1, #options do
        offer.listed[i] = options[i]
        offer.allowed[options[i]] = true
    end

    for i = 1, #registration.nodes do
        local node = registration.nodes[i]
        if (offer.allowed[node.id]) then offer.nodes[#offer.nodes + 1] = node end
    end

    offers[options] = offer

    return offer
end

---@type table<InteractionSpot, {registration: InteractionRegistration, spot: ResolvedSpot}> @ As each was read last
local resolved = setmetatable({}, {__mode = "k"})

---@param registration InteractionRegistration
---@param raw InteractionSpot
---@param entity? integer
---@param index integer
---@return ResolvedSpot? spot @ The same table as long as nothing of it changes
local function resolveSpot(registration, raw, entity, index)
    if (not entity and raw ~= registration and raw.entity and DoesEntityExist(raw.entity)) then entity = raw.entity end

    local coords = raw.coords

    if (not coords and entity) then
        local offset = raw.offset or zeroOffset
        local boneIndex = -1

        if (raw.bone) then boneIndex = type(raw.bone) == "number" and raw.bone or GetEntityBoneIndexByName(entity, raw.bone) end

        coords = GetOffsetFromEntityInWorldCoords(entity, offset.x, offset.y, offset.z)

        if (boneIndex ~= -1) then coords = coords - GetEntityCoords(entity) + GetWorldPositionOfEntityBone(entity, boneIndex) end
    end

    if (not coords) then return nil end

    -- An interaction without spots is its own spot, and its options are the options themselves, not a filter
    local offer = raw ~= registration and raw.options and getOffer(registration, raw.options) or nil
    local allowed, nodes = offer and offer.allowed, offer and offer.nodes or registration.nodes
    local id = raw == registration and "main" or raw.id or tostring(index)
    local reach, showDistance = raw.reach or registration.reach, raw.showDistance or registration.showDistance
    local data = raw.data
    if (data == nil) then data = registration.data end

    local last = resolved[raw]
    local spot = last and last.registration == registration and last.spot

    if (
        spot and spot.id == id and spot.entity == entity and spot.coords == coords and spot.reach == reach and spot.flat == raw.flat and spot.showDistance == showDistance
        and spot.opacity == raw.opacity and spot.exactShowDistance == raw.exactShowDistance and spot.rooms == raw.rooms and spot.always == raw.always and spot.allowed == allowed
        and spot.title == raw.title and spot.note == raw.note and spot.attention == raw.attention and spot.data == data
    ) then
        return spot
    end

    spot = {
        id = id,
        entity = entity,
        coords = coords,
        reach = reach,
        flat = raw.flat,
        showDistance = showDistance,
        opacity = raw.opacity,
        exactShowDistance = raw.exactShowDistance,
        rooms = raw.rooms,
        always = raw.always,
        allowed = allowed,
        nodes = nodes,
        title = raw.title,
        note = raw.note,
        attention = raw.attention,
        data = data,
    }

    resolved[raw] = {registration = registration, spot = spot}

    return spot
end

---@param registration InteractionRegistration
---@param entity? integer
---@param pedCoords? vector3 @ Leaves out those at coords of their own that are too far away to be marked
---@param spots? ResolvedSpot[] @ They are added to these
---@return ResolvedSpot[] spots
local function resolveSpots(registration, entity, pedCoords, spots)
    local raws = registration.spots
    if (type(raws) == "function") then raws = raws(entity) end
    if (not raws) then raws = registration.spots and {} or {registration} end

    spots = spots or {}

    local showDistance = pedCoords and (registration.showDistance or getShowDistance())

    for i = 1, #raws do
        local raw = raws[i]
        local isFar = pedCoords and raw.coords and #(raw.coords - pedCoords) > math.max(raw.showDistance or showDistance, raw.reach or registration.reach)

        if (not isFar) then spots[#spots + 1] = resolveSpot(registration, raw, entity, i) end
    end

    return spots
end

---@param registration InteractionRegistration
---@param spot ResolvedSpot
---@param node? InteractionNode
---@param pedCoords vector3
---@return InteractionContext ctx
local function createContext(registration, spot, node, pedCoords)
    return {
        id = registration.id,
        option = node and node.id or "",
        spot = spot.id,
        entity = spot.entity,
        coords = spot.coords,
        distance = #(spot.coords - pedCoords),
        data = spot.data,
    }
end

-- An option in a submenu is only offered while every option that leads to it is
---@param node InteractionNode
---@param ctx InteractionContext
---@return boolean available
local function isAvailable(node, ctx)
    local current = node

    while (current) do
        ctx.option = current.id

        if (current.canInteract and not current.canInteract(ctx)) then return false end

        current = current.parent
    end

    ctx.option = node.id

    return true
end

-- A label or hint can be a function, so it can say what the option does to this entity right now
---@param text? string | fun(ctx: InteractionContext): string?
---@param ctx InteractionContext
---@return string? text
local function readText(text, ctx)
    if (type(text) ~= "function") then return text end

    return text(ctx)
end

---@param nodes InteractionNode[]
---@param ctx InteractionContext
---@param isChecked boolean @ Every option is kept when false
---@param last? InteractionBranch[] @ As they were read last
---@return InteractionBranch[] branches @ The last ones where nothing of them changed
local function createBranches(nodes, ctx, isChecked, last)
    local branches, count = last or {}, 0

    for i = 1, #nodes do
        local node = nodes[i]

        ctx.option = node.id

        if (not isChecked or not node.canInteract or node.canInteract(ctx) == true) then
            local label, hint = readText(node.label, ctx) or "", readText(node.hint, ctx)
            local known = last and last[count + 1]
            local children = node.options and createBranches(node.options, ctx, isChecked, known and known.node == node and known.options or nil) or nil

            -- A menu with nothing left in it is not worth opening
            if (not children or #children > 0) then
                count += 1

                if (not known or known.node ~= node or known.label ~= label or known.hint ~= hint or known.options ~= children) then
                    known = {node = node, options = children, label = label, hint = hint}

                    -- What was read last is still shown, so it is left as it is
                    if (branches == last) then branches = table.move(last, 1, count - 1, 1, {}) end
                end

                if (branches ~= last) then branches[count] = known end
            end
        end
    end

    if (branches == last and #last > count) then branches = table.move(last, 1, count, 1, {}) end

    return branches
end

---@param branches InteractionBranch[]
---@param prefix? string
---@param leaves? {node: InteractionNode, label: string}[]
---@return {node: InteractionNode, label: string}[] leaves @ Every option that acts, labelled with the menus that lead to it
local function flattenBranches(branches, prefix, leaves)
    leaves = leaves or {}

    for i = 1, #branches do
        local branch = branches[i]
        local label = prefix and ("%s: %s"):format(prefix, branch.label) or branch.label

        if (branch.options) then
            flattenBranches(branch.options, label, leaves)
        else
            leaves[#leaves + 1] = {node = branch.node, label = label}
        end
    end

    return leaves
end

local refresh

---@param key? string @ Point the option was selected on
local function shakePoint(key)
    if (not key) then return end

    for name in pairs(used) do
        if (backends[name].shake) then backends[name].shake(key) end
    end
end

-- The points are left as they are until the next refresh, so one that refuses can still shake
---@param registration InteractionRegistration
---@param spot ResolvedSpot
---@param node InteractionNode
---@param key? string @ Point the option was selected on
---@param aimedAt? vector3 @ Where a target menu's ray landed
local function selectNode(registration, spot, node, key, aimedAt)
    if (selecting or not node.onSelect) then return end
    if (spot.entity and not DoesEntityExist(spot.entity)) then return end

    if (node.disabled) then return shakePoint(key) end

    local ctx = createContext(registration, spot, node, GetEntityCoords(PlayerPedId()))

    ctx.aimedAt = aimedAt

    if (not isAvailable(node, ctx)) then return shakePoint(key) end

    selecting = true

    -- The key and menu callbacks come from other resources and an onSelect yields through progress bars and callbacks
    CreateThread(function()
        -- A failing onSelect would otherwise leave every interaction of the resource hidden
        local succeeded, result = xpcall(node.onSelect, debug.traceback, ctx)

        selecting = false

        if (not succeeded) then print(("^1[zyke_lib] Z.interact option '%s' failed: %s^7"):format(node.name, result)) end
        if (succeeded and result == false) then shakePoint(key) end

        refresh()
    end)
end

-- Spots of one interaction that share a point all know its options by name, so the one that offers it goes first
---@param point InteractionPoint
---@param name? string @ Option name, the point's first option when omitted
---@return InteractionEntry? entry
---@return InteractionNode? node
local function findOffered(point, name)
    local known

    for i = 1, #point.entries do
        local entry = point.entries[i]
        local leaves = flattenBranches(entry.branches)

        for j = 1, #leaves do
            if (not name or leaves[j].node.name == name) then return entry, leaves[j].node end
        end

        if (name and not known and entry.registration.byName[name]) then known = entry end
    end

    -- No longer offered since the point was drawn, which selectNode refuses
    if (known) then return known, known.registration.byName[name] end

    return nil, nil
end

---@param key string
---@param name? string @ Option name, the point's first option when omitted
local function selectPoint(key, name)
    if (IsNuiFocused()) then return end

    for i = 1, #points do
        local point = points[i]

        -- Another system judges the distance its own way, so the reach is held here as well
        if (point.key == key and point.inReach) then
            local entry, node = findOffered(point, name)
            if (entry and node) then return selectNode(entry.registration, entry.spot, node, key) end
        end
    end
end

---@type false[]
local noEntity = {false}

---@param registration InteractionRegistration
---@param pedCoords vector3
---@return (integer | false)[] entities @ False stands for an interaction without an entity
local function getCandidates(registration, pedCoords)
    if (registration.entity) then return DoesEntityExist(registration.entity) and {registration.entity} or {} end
    if (not registration.scope) then return noEntity end
    if (registration.entities) then return registration.entities() end

    -- The pools are large and change slowly
    local now = GetGameTimer()
    if (registration.scanned and now - registration.scannedAt < scanMs) then return registration.scanned end

    local radius = (registration.showDistance or getShowDistance()) + scanPadding
    local ownPed = PlayerPedId()
    local entities = {}

    if (registration.scope == "player") then
        local players = GetActivePlayers()

        for i = 1, #players do
            local ped = GetPlayerPed(players[i])

            if (ped ~= ownPed and #(GetEntityCoords(ped) - pedCoords) <= radius) then entities[#entities + 1] = ped end
        end
    else
        local models = registration.modelLookup
        local names = pools[registration.scope]

        for i = 1, #names do
            local pool = GetGamePool(names[i])
            local isPedPool = names[i] == "CPed"

            for j = 1, #pool do
                local entity = pool[j]

                if (#(GetEntityCoords(entity) - pedCoords) <= radius and (not models or models[GetEntityModel(entity)]) and (not isPedPool or not IsPedAPlayer(entity))) then
                    entities[#entities + 1] = entity
                end
            end
        end
    end

    registration.scanned, registration.scannedAt = entities, now

    return entities
end

-- ##### Target menus ##### --

-- A target menu takes its labels when the options are added, before any entity or spot is known
---@param registration InteractionRegistration
---@return InteractionContext ctx
local function createStaticContext(registration)
    return {id = registration.id, option = "", spot = "main", entity = registration.entity, coords = registration.coords or zeroOffset, distance = 0.0, data = registration.data}
end

---@param registration InteractionRegistration
---@param node InteractionNode
---@return string label
local function readStaticLabel(registration, node)
    local ctx = createStaticContext(registration)

    ctx.option = node.id

    return readText(node.label, ctx) or ""
end

---@type table<string, {registration: InteractionRegistration, entity?: integer, at: integer, spots: ResolvedSpot[]}>
local spotCache = {}

-- A target menu asks every option on every frame it is open, so an entity's spots are kept for a moment
---@param registration InteractionRegistration
---@param entity? integer
---@return ResolvedSpot[] spots
local function getCachedSpots(registration, entity)
    local key = ("%s:%s"):format(registration.id, entity or 0)
    local cached = spotCache[key]
    local now = GetGameTimer()

    if (not cached or cached.registration ~= registration or now - cached.at > spotCacheMs) then
        cached = {registration = registration, at = now, spots = resolveSpots(registration, entity)}
        spotCache[key] = cached
    end

    return cached.spots
end

-- The spot in reach that offers the option, nearest to where the player looks
---@param registration InteractionRegistration
---@param node InteractionNode
---@param entity? integer
---@param hit? vector3 @ Where the target system's raycast landed
---@return ResolvedSpot? spot
---@return vector3 pedCoords
local function findTargetSpot(registration, node, entity, hit)
    local pedCoords = GetEntityCoords(PlayerPedId())
    local spots = getCachedSpots(registration, entity)
    local best, bestDistance

    for i = 1, #spots do
        local spot = spots[i]
        local distance = spot.flat and #(spot.coords.xy - pedCoords.xy) or #(spot.coords - pedCoords)

        if (distance <= spot.reach and (not spot.allowed or spot.allowed[node.root])) then
            local aimDistance = #(spot.coords - (hit or pedCoords))

            if (not bestDistance or aimDistance < bestDistance) then best, bestDistance = spot, aimDistance end
        end
    end

    return best, pedCoords
end

---@type table<string, table<integer, integer>> @ [interaction id][attached object] = the entity it is fixed to
local attachedParents = {}

---@param registration InteractionRegistration
---@param passed? integer @ Entity the target system hit
---@return integer? entity
local function getTargetEntity(registration, passed)
    local parents = attachedParents[registration.id]
    if (parents and passed and parents[passed]) then return parents[passed] end
    if (registration.entity) then return registration.entity end
    if (not registration.scope) then return nil end

    return type(passed) == "number" and passed ~= 0 and passed or nil
end

---@param registration InteractionRegistration
---@param node InteractionNode
---@return fun(entity?: integer, distance?: number, coords?: vector3 | table): boolean canInteract
local function createTargetCheck(registration, node)
    return function(entity, distance, coords)
        if (node.disabled) then return false end
        if (settings.canOffer and not settings.canOffer()) then return false end
        if (registration.enabled and not registration.enabled()) then return false end

        local aimedAt = type(coords) == "vector3" and coords or nil
        local spot, pedCoords = findTargetSpot(registration, node, getTargetEntity(registration, entity), aimedAt)
        if (not spot) then return false end

        local ctx = createContext(registration, spot, node, pedCoords)

        ctx.aimedAt = aimedAt

        return isAvailable(node, ctx)
    end
end

---@param registration InteractionRegistration
---@param node InteractionNode
---@return fun(data?: integer | {entity?: integer, coords?: vector3}) onSelect
local function createTargetSelect(registration, node)
    return function(data)
        local isTable = type(data) == "table"
        local entity = getTargetEntity(registration, isTable and data.entity or data)
        local aimedAt = isTable and type(data.coords) == "vector3" and data.coords or nil
        local spot = findTargetSpot(registration, node, entity, aimedAt)

        if (spot) then selectNode(registration, spot, node, nil, aimedAt) end
    end
end

---@param target table
---@param extras? table
---@return table target
local function applyExtras(target, extras)
    if (not extras) then return target end

    for key, value in pairs(extras) do
        target[key] = value
    end

    return target
end

---@param registration InteractionRegistration
---@param nodes InteractionNode[]
---@param distance number
---@param options? table[]
---@return table[] options @ ox_target options, submenus as its own menus
local function createOxOptions(registration, nodes, distance, options)
    options = options or {}

    for i = 1, #nodes do
        local node = nodes[i]

        options[#options + 1] = applyExtras({
            name = node.name,
            label = readStaticLabel(registration, node),
            icon = node.icon,
            distance = distance,
            menuName = node.parent and node.parent.name or nil,
            openMenu = node.options and node.name or nil,
            canInteract = createTargetCheck(registration, node),
            onSelect = not node.options and createTargetSelect(registration, node) or nil,
        }, node.extras and node.extras["ox_target"])

        if (node.options) then createOxOptions(registration, node.options, distance, options) end
    end

    return options
end

-- qb-target has no menus and keeps one option per label, so options sharing a label become one that runs whichever applies
-- kora_target has no menus either and takes the same options
---@param registration InteractionRegistration
---@param system "qb-target" | "kora_target" @ Whose extras apply
---@return table[] options
---@return string[] labels
local function createQbOptions(registration, system)
    local leaves = flattenBranches(createBranches(registration.nodes, createStaticContext(registration), false))
    local options, labels, byLabel = {}, {}, {}

    for i = 1, #leaves do
        local leaf = leaves[i]
        local group = byLabel[leaf.label]

        if (not group) then
            group = {}
            byLabel[leaf.label] = group
            labels[#labels + 1] = leaf.label

            ---@param entity? integer
            ---@param distance? number
            ---@return integer? index
            local function findApplying(entity, distance)
                for j = 1, #group do
                    if (group[j].check(entity, distance)) then return j end
                end
            end

            options[#options + 1] = applyExtras({
                label = leaf.label,
                icon = leaf.node.icon,
                ---@param entity? integer
                ---@param distance? number
                ---@return boolean available
                canInteract = function(entity, distance)
                    return findApplying(entity, distance) ~= nil
                end,
                ---@param entity? integer
                action = function(entity)
                    local index = findApplying(entity)
                    if (index) then group[index].select(entity) end
                end,
            }, leaf.node.extras and leaf.node.extras[system])
        end

        group[#group + 1] = {check = createTargetCheck(registration, leaf.node), select = createTargetSelect(registration, leaf.node)}
    end

    return options, labels
end

---@type table<string, {system: string, kind: string, names: string[], options: table, entity?: integer, zone?: string | integer, models?: (string | integer)[], koraId?: integer, attachedIds?: table<integer, integer>, distance?: number}>
local targets = {}

local oxGlobals = {vehicle = "GlobalVehicle", ped = "GlobalPed", player = "GlobalPlayer", object = "GlobalObject"}

---@param registration InteractionRegistration
local function addOxTarget(registration)
    local distance = registration.targetDistance or registration.reach
    local options = createOxOptions(registration, registration.nodes, distance)
    local target = {system = "OX", names = {}, options = options}

    for i = 1, #options do
        target.names[i] = options[i].name
    end

    if (registration.entity) then
        if (not DoesEntityExist(registration.entity)) then return end

        target.kind, target.entity = "entity", registration.entity

        exports["ox_target"]:addLocalEntity(registration.entity, options)
    elseif (registration.scope == "model") then
        target.kind, target.models = "model", registration.models

        exports["ox_target"]:addModel(registration.models, options)
    elseif (registration.scope) then
        target.kind = oxGlobals[registration.scope]

        exports["ox_target"]["add" .. target.kind](nil, options)
    else
        local zone = registration.zone or {}
        local coords = registration.coords
        if (not coords) then return end
        if (zone.offset) then coords = coords + zone.offset end

        target.kind = "zone"

        if (zone.size) then
            target.zone = exports["ox_target"]:addBoxZone({coords = coords, size = zone.size, rotation = zone.rotation or 0.0, debug = zone.debug, options = options})
        else
            target.zone = exports["ox_target"]:addSphereZone({coords = coords, radius = zone.radius or 0.75, debug = zone.debug, options = options})
        end
    end

    targets[registration.id] = target
end

---@param registration InteractionRegistration
local function addQbTarget(registration)
    local options, labels = createQbOptions(registration, "qb-target")
    local parameters = {options = options, distance = registration.targetDistance or registration.reach}
    local target = {system = "QB", names = labels, options = parameters}

    if (registration.entity) then
        if (not DoesEntityExist(registration.entity)) then return end

        target.kind, target.entity = "entity", registration.entity

        exports["qb-target"]:AddTargetEntity(registration.entity, parameters)
    elseif (registration.scope == "model") then
        target.kind, target.models = "model", registration.models

        exports["qb-target"]:AddTargetModel(registration.models, parameters)
    elseif (registration.scope) then
        target.kind = oxGlobals[registration.scope]

        exports["qb-target"]["Add" .. target.kind](nil, parameters)
    else
        local zone = registration.zone or {}
        local coords = registration.coords
        if (not coords) then return end
        if (zone.offset) then coords = coords + zone.offset end

        local name = ("%s:%s"):format(ResName, registration.id)

        target.kind, target.zone = "zone", name

        if (zone.size) then
            exports["qb-target"]:AddBoxZone(name, coords, zone.size.y, zone.size.x, {
                name = name,
                heading = zone.rotation or 0.0,
                minZ = coords.z - zone.size.z / 2,
                maxZ = coords.z + zone.size.z / 2,
                debugPoly = zone.debug,
            }, parameters)
        else
            exports["qb-target"]:AddCircleZone(name, coords, zone.radius or 0.75, {name = name, useZ = true, debugPoly = zone.debug}, parameters)
        end
    end

    targets[registration.id] = target
end

-- kora_target calls onSelect with the entity first, as qb-target calls action, and keeps a registration id per add
---@param registration InteractionRegistration
local function addKoraTarget(registration)
    local options, labels = createQbOptions(registration, "kora_target")
    local distance = registration.targetDistance or registration.reach
    local target = {system = "KORA", names = labels, options = options, distance = distance, attachedIds = {}}

    for i = 1, #options do
        options[i].onSelect, options[i].action = options[i].action, nil
    end

    if (registration.entity) then
        if (not DoesEntityExist(registration.entity)) then return end

        target.kind, target.entity = "entity", registration.entity
        target.koraId = exports["kora_target"]:addEntity(registration.entity, options, distance)
    elseif (registration.scope == "model") then
        target.kind, target.models = "model", registration.models
        target.koraId = exports["kora_target"]:addModel(registration.models, options, distance)
    elseif (registration.scope) then
        -- The same four scopes as kora_target's global types
        target.kind = registration.scope
        target.koraId = exports["kora_target"]:addGlobalType(registration.scope, options, distance)
    else
        local zone = registration.zone or {}
        local coords = registration.coords
        if (not coords) then return end
        if (zone.offset) then coords = coords + zone.offset end

        target.kind = "zone"

        if (zone.size) then
            target.koraId = exports["kora_target"]:addBoxZone({coords = coords, size = zone.size, rotation = zone.rotation or 0.0, debug = zone.debug, options = options})
        else
            target.koraId = exports["kora_target"]:addSphereZone({coords = coords, radius = zone.radius or 0.75, debug = zone.debug, options = options})
        end
    end

    -- Without its id a removal would take every resource's options off the entity or model
    if (not target.koraId) then return end

    targets[registration.id] = target
end

---@param id string
local function removeTarget(id)
    local target = targets[id]
    if (not target) then return end

    targets[id] = nil

    for attached in pairs(attachedParents[id] or {}) do
        if (target.system == "OX") then
            exports["ox_target"]:removeLocalEntity(attached, target.names)
        elseif (target.system == "KORA") then
            if (target.attachedIds[attached]) then exports["kora_target"]:removeEntity(attached, target.attachedIds[attached]) end
        else
            exports["qb-target"]:RemoveTargetEntity(attached, target.names)
        end
    end

    attachedParents[id] = nil

    if (target.system == "KORA") then
        if (target.kind == "entity") then return exports["kora_target"]:removeEntity(target.entity, target.koraId) end
        if (target.kind == "model") then return exports["kora_target"]:removeModel(target.models, target.koraId) end
        if (target.kind == "zone") then return exports["kora_target"]:removeZone(target.koraId) end

        return exports["kora_target"]:removeGlobalType(target.kind, target.koraId)
    end

    if (target.system == "OX") then
        if (target.kind == "entity") then return exports["ox_target"]:removeLocalEntity(target.entity, target.names) end
        if (target.kind == "model") then return exports["ox_target"]:removeModel(target.models, target.names) end
        if (target.kind == "zone") then return exports["ox_target"]:removeZone(target.zone) end

        return exports["ox_target"]["remove" .. target.kind](nil, target.names)
    end

    if (target.kind == "entity") then return exports["qb-target"]:RemoveTargetEntity(target.entity, target.names) end
    if (target.kind == "model") then return exports["qb-target"]:RemoveTargetModel(target.models, target.names) end
    if (target.kind == "zone") then return exports["qb-target"]:RemoveZone(target.zone) end

    exports["qb-target"]["Remove" .. target.kind](nil, target.names)
end

-- Objects come and go with their entity, so the ones near the player are read again on an interval
local function syncAttachedTargets()
    local pedCoords = GetEntityCoords(PlayerPedId())

    for id, target in pairs(targets) do
        local registration = registrations[id]

        if (registration and registration.attached) then
            local wanted = {}
            local entities = getCandidates(registration, pedCoords)

            for i = 1, #entities do
                local entity = entities[i]
                local objects = entity and DoesEntityExist(entity) and registration.attached(entity) or {}

                for j = 1, #objects do
                    if (DoesEntityExist(objects[j])) then wanted[objects[j]] = entity end
                end
            end

            local parents = attachedParents[id] or {}
            attachedParents[id] = parents

            for attached in pairs(parents) do
                if (not wanted[attached]) then
                    parents[attached] = nil

                    if (target.system == "OX") then
                        exports["ox_target"]:removeLocalEntity(attached, target.names)
                    elseif (target.system == "KORA") then
                        if (target.attachedIds[attached]) then exports["kora_target"]:removeEntity(attached, target.attachedIds[attached]) end

                        target.attachedIds[attached] = nil
                    else
                        exports["qb-target"]:RemoveTargetEntity(attached, target.names)
                    end
                end
            end

            for attached, entity in pairs(wanted) do
                if (not parents[attached]) then
                    if (target.system == "OX") then
                        exports["ox_target"]:addLocalEntity(attached, target.options)
                    elseif (target.system == "KORA") then
                        target.attachedIds[attached] = exports["kora_target"]:addEntity(attached, target.options, target.distance)
                    else
                        exports["qb-target"]:AddTargetEntity(attached, target.options)
                    end
                end

                parents[attached] = entity
            end
        end
    end
end

backends.target = {
    tick = syncAttachedTargets,
    ---@param registration InteractionRegistration
    add = function(registration)
        removeTarget(registration.id)

        if (Target == "QB") then return addQbTarget(registration) end
        if (Target == "KORA") then return addKoraTarget(registration) end

        addOxTarget(registration)
    end,
    ---@param registration InteractionRegistration
    remove = function(registration)
        removeTarget(registration.id)
    end,
    clear = function()
        for id in pairs(targets) do
            removeTarget(id)
        end
    end,
}

-- ##### Points near the player ##### --

-- What a refresh works with is kept for the next one, as a table each would be there for the collector several times a second.
-- One that is outdated by another leaves all of it alone
---@param list table
local function empty(list)
    for i = #list, 1, -1 do
        list[i] = nil
    end
end

-- Points of an earlier refresh that nothing holds any more, filled anew in place of a table each
---@type InteractionPoint[]
local spare = {}

---@param registration InteractionRegistration
---@param spot ResolvedSpot
---@return InteractionPoint point
local function createPoint(registration, spot)
    local point = table.remove(spare) or {entries = {}}

    spot.key = spot.key or ("%s:%s:%s"):format(registration.id, spot.entity or 0, spot.id)

    point.key, point.entity, point.coords = spot.key, spot.entity, spot.coords
    point.reach, point.flat, point.showDistance, point.exactShowDistance = spot.reach, spot.flat, spot.showDistance, spot.exactShowDistance
    point.opacity, point.rooms, point.ignoreRooms = spot.opacity, spot.rooms, registration.ignoreRooms
    point.always, point.inReach, point.held = false, false, true
    point.title, point.note, point.attention = nil, nil, nil

    return point
end

-- Nothing outside a refresh holds on to a point
---@param old InteractionPoint[]
local function recycle(old)
    for i = 1, #old do
        empty(old[i].entries)

        spare[#spare + 1] = old[i]
    end
end

-- The points of a refresh by where they are, in cubes. A spot shares one that is nearer than a cube's side, so the cubes it
-- touches hold every point it could share
---@class InteractionGrid
---@field cells table<integer, InteractionPoint>
---@field size number
---@field reach number @ The distance spots are merged within

---@type InteractionGrid
local grid = {cells = {}, size = 0.1, reach = 0.0}

local function clearGrid()
    for cell in pairs(grid.cells) do
        grid.cells[cell] = nil
    end

    grid.size, grid.reach = math.max(settings.mergeDistance * 4.0, 0.1), settings.mergeDistance
end

---@param x integer
---@param y integer
---@param z integer
---@return integer cell
local function getCell(x, y, z)
    return (x & 0x1FFFFF) | (y & 0x1FFFFF) << 21 | (z & 0x1FFFFF) << 42
end

---@param coords vector3
---@return InteractionPoint? point @ The first one collected near enough
local function findShared(coords)
    local size, reach = grid.size, grid.reach
    local x, y, z = coords.x, coords.y, coords.z
    -- A little more than the reach, as dividing rounds
    local around = reach + 0.001
    local best

    for cellX = math.floor((x - around) / size), math.floor((x + around) / size) do
        for cellY = math.floor((y - around) / size), math.floor((y + around) / size) do
            for cellZ = math.floor((z - around) / size), math.floor((z + around) / size) do
                local point = grid.cells[getCell(cellX, cellY, cellZ)]

                while (point) do
                    if ((not best or point.index < best.index) and #(point.coords - coords) <= reach) then best = point end

                    point = point.nextInCell
                end
            end
        end
    end

    return best
end

---@param point InteractionPoint
local function putInGrid(point)
    local coords, size = point.coords, grid.size
    local cell = getCell(math.floor(coords.x / size), math.floor(coords.y / size), math.floor(coords.z / size))

    point.nextInCell = grid.cells[cell]
    grid.cells[cell] = point
end

---@param spot ResolvedSpot
---@param pedCoords vector3
---@return number? distance @ Nil when it is too far away to be marked
local function getShownDistance(spot, pedCoords)
    local distance = #(spot.coords - pedCoords)

    return distance <= math.max(spot.showDistance or getShowDistance(), spot.reach) and distance or nil
end

---@param spot ResolvedSpot
---@param pedCoords vector3
---@return boolean isInReach
local function isInReach(spot, pedCoords)
    return (spot.flat and #(spot.coords.xy - pedCoords.xy) or #(spot.coords - pedCoords)) <= spot.reach
end

---@param registration InteractionRegistration
---@param spot ResolvedSpot
---@param pedCoords vector3
---@return InteractionContext ctx
local function getContext(registration, spot, pedCoords)
    if (not settings.mostPoints) then return createContext(registration, spot, nil, pedCoords) end

    local ctx = spot.context or createContext(registration, spot, nil, pedCoords)

    spot.context, ctx.distance, ctx.look = ctx, #(spot.coords - pedCoords), refreshId

    return ctx
end

-- Asks a spot what it offers. Out of reach too, so a ring is only marked where walking over to it offers something
---@param registration InteractionRegistration
---@param spot ResolvedSpot
---@param pedCoords vector3
---@return boolean isOffering
local function readSpot(registration, spot, pedCoords)
    local branches = createBranches(spot.nodes, getContext(registration, spot, pedCoords), true, spot.entry and spot.entry.branches)

    if (not spot.entry or spot.entry.branches ~= branches) then spot.entry = {registration = registration, spot = spot, branches = branches} end

    return #branches > 0
end

-- Puts a spot that was read on the point it shares, or on one of its own
---@param collected InteractionPoint[]
---@param registration InteractionRegistration
---@param spot ResolvedSpot
---@param pedCoords vector3
local function collectSpot(collected, registration, spot, pedCoords)
    local inReach = isInReach(spot, pedCoords)
    local point = findShared(spot.coords)

    if (not point) then
        point = createPoint(registration, spot)
        point.index = #collected + 1
        collected[point.index] = point

        putInGrid(point)
    end

    spot.point = point
    point.held = point.held and isHeld(registration, spot.entity)
    -- Points that share a place show the first of each
    point.title = point.title or spot.title
    point.note = point.note or spot.note
    point.attention = point.attention or spot.attention

    if (inReach and not point.inReach) then
        point.inReach, point.always = true, false

        empty(point.entries)
    end

    if (inReach ~= point.inReach or #spot.entry.branches == 0) then return end

    local priority = registration.priority or 0
    local index = #point.entries + 1

    for i = 1, #point.entries do
        if ((point.entries[i].registration.priority or 0) < priority) then
            index = i

            break
        end
    end

    -- A spot with nothing to offer may head the point, so the one that offers something decides this
    if (spot.always) then point.always = true end

    table.insert(point.entries, index, spot.entry)
end

-- An interaction at coords or on one entity is its own spot, so one too far away to be marked is known before
-- anything of it is read. Most of a resource's interactions are, which keeps a refresh from asking each of them
-- whether it is enabled
---@param registration InteractionRegistration
---@param pedCoords vector3
---@return boolean inSight @ Always true for a scope, spots of its own or a bone, whose place is only known once read
local function isInSight(registration, pedCoords)
    if (registration.scope or registration.spots) then return true end

    local coords, slack = registration.coords, 0.0

    if (not coords) then
        if (not registration.entity or registration.bone) then return true end

        -- The spot is the offset's length from the entity at most, whichever way the entity faces
        coords, slack = GetEntityCoords(registration.entity), #(registration.offset or zeroOffset)
    end

    return #(coords - pedCoords) - slack <= math.max(registration.showDistance or getShowDistance(), registration.reach)
end

-- Of the refresh that is spread over frames, there is only one at a time
local pacedFrom, pacedFrameAt, pacedMs, pacedShare = 0, 0, 0, 0

-- The game's timer stands still within a frame, the network's does not
local function startPacing()
    pacedFrom = GetNetworkTimeAccurate()
    pacedFrameAt, pacedMs = pacedFrom, 0
    pacedShare = math.max(frameMs, math.min(lastTookMs or 0, beforeTookMs or 0) * GetFrameTime() * 1000 / spreadMs)
end

-- Waits for the next frame when this one has had enough
---@param id integer @ The refresh it is for
---@param isSpread? boolean
---@return boolean goesOn @ False when the refresh is outdated
local function goOn(id, isSpread)
    if (not isSpread) then return refreshId == id end

    local now = GetNetworkTimeAccurate()

    if (now - pacedFrameAt >= pacedShare and now - pacedFrom < spreadMs) then
        pacedMs += now - pacedFrameAt

        Wait(0)

        pacedFrameAt = GetNetworkTimeAccurate()
    end

    return refreshId == id
end

-- In the order they were added
---@type InteractionRegistration[]?
local listed

---@return InteractionRegistration[] list
local function getListed()
    if (listed) then return listed end

    listed = {}

    for _, registration in pairs(registrations) do
        listed[#listed + 1] = registration
    end

    table.sort(listed, function(a, b) return a.sequence < b.sequence end)

    return listed
end

-- The interactions a refresh reads
---@type InteractionRegistration[]
local near = {}
-- The spots it found, and whose each is
---@type ResolvedSpot[]
local found = {}
---@type InteractionRegistration[]
local owners = {}

---@param registration InteractionRegistration
---@param pedCoords vector3
local function findSpots(registration, pedCoords)
    if (registration.enabled and not registration.enabled()) then return end

    local entities = getCandidates(registration, pedCoords)
    -- A resource's own list can name an entity twice, such as a vehicle on two lines
    local listed = #entities > 1 and {} or nil

    for i = 1, #entities do
        local entity = entities[i] or nil

        if (not (listed and listed[entity or 0]) and (not entity or DoesEntityExist(entity))) then
            if (listed) then listed[entity or 0] = true end

            resolveSpots(registration, entity, pedCoords, found)
        end
    end

    for i = #owners + 1, #found do
        owners[i] = registration
    end
end

-- With more spots than may be marked, metres one has to be nearer than a marked one to take its place. So none comes and goes
-- where two are as far away
local keptNearer = 0.3
-- What is chosen before the nearest
local firstRank, reachRank = -2.0, -1.0

-- Of the spots found, as they are chosen
---@type ResolvedSpot[]
local ranked = {}
---@type vector3[] @ The places that count, one for all that share a point
local counted = {}

---@param a ResolvedSpot
---@param b ResolvedSpot
---@return boolean isBefore
local function isRankedBefore(a, b)
    if (a.rank ~= b.rank) then return a.rank < b.rank end

    return a.order < b.order
end

---@param coords vector3
---@return boolean isCounted
local function isCounted(coords)
    for i = 1, #counted do
        if (#(counted[i] - coords) <= settings.mergeDistance) then return true end
    end

    return false
end

-- Asks the spots found for what they offer, the nearest first, until there are as many points as may be marked
---@param pedCoords vector3
---@param id integer @ The refresh it is for
---@param isSpread? boolean
---@return boolean isDone @ False when the refresh is outdated
local function chooseSpots(pedCoords, id, isSpread)
    empty(ranked)
    empty(counted)

    for i = 1, #found do
        local spot = found[i]
        local distance = getShownDistance(spot, pedCoords)

        spot.isChosen = false

        if (distance) then
            local own = settings.first and settings.first[owners[i].id]

            spot.order = i
            spot.rank = own and own[spot.id] and firstRank or isInReach(spot, pedCoords) and reachRank or math.max(distance - (spot.isMarked and keptNearer or 0.0), 0.0)
            ranked[#ranked + 1] = spot
        end
    end

    table.sort(ranked, isRankedBefore)

    -- Up to which one more can only share the place of a point that counts
    local lastRank

    for i = 1, #ranked do
        local spot = ranked[i]

        if (not lastRank and spot.rank >= 0.0 and #counted >= settings.mostPoints) then lastRank = (ranked[i - 1] or spot).rank + settings.mergeDistance end
        if (lastRank and spot.rank > lastRank) then break end

        local isShared = isCounted(spot.coords)

        if (not lastRank or isShared) then
            spot.isChosen = true

            -- One that offers nothing takes no place, and can still head a point
            if (readSpot(owners[spot.order], spot, pedCoords) and not isShared) then counted[#counted + 1] = spot.coords end
            if (not goOn(id, isSpread)) then return false end
        end
    end

    return true
end

-- By system, empty between two refreshes
---@type table<string, InteractionPoint[]>
local collections = {}

---@param system string @ Only the interactions shown through this system
---@param id integer @ The refresh it is for
---@param isSpread? boolean
---@return InteractionPoint[]? collected @ A point in reach with nothing to offer is left out. Nil when the refresh is outdated
local function collectPoints(system, id, isSpread)
    local pedCoords = GetEntityCoords(PlayerPedId())
    local list, isLimited = getListed(), settings.mostPoints and true or false
    local collected = collections[system] or {}

    collections[system] = collected

    -- Left by one that did not get through
    recycle(collected)
    empty(collected)
    empty(near)
    empty(found)
    empty(owners)
    clearGrid()

    -- One that is added again while this waits is still shown by what it was, so they are picked before
    for i = 1, #list do
        if (list[i].system == system and isInSight(list[i], pedCoords)) then near[#near + 1] = list[i] end
    end

    for i = 1, #near do
        local registration = near[i]
        local first = #found + 1

        findSpots(registration, pedCoords)

        for j = first, isLimited and 0 or #found do
            if (getShownDistance(found[j], pedCoords)) then
                readSpot(registration, found[j], pedCoords)
                collectSpot(collected, registration, found[j], pedCoords)
            end

            if (not goOn(id, isSpread)) then return nil end
        end

        if (isLimited and #found >= first and not goOn(id, isSpread)) then return nil end
    end

    if (isLimited) then
        if (not chooseSpots(pedCoords, id, isSpread)) then return nil end

        for i = 1, #found do
            if (found[i].isChosen) then collectSpot(collected, owners[i], found[i], pedCoords) end
        end

        for i = 1, #found do
            found[i].isMarked = found[i].isChosen and #found[i].point.entries > 0
        end
    end

    -- What was asked can have refreshed itself
    if (refreshId ~= id) then return nil end

    local count = 0

    for i = 1, #collected do
        local point = collected[i]

        collected[i] = nil

        if (#point.entries > 0) then
            count += 1
            collected[count] = point
        else
            spare[#spare + 1] = point
        end
    end

    return collected
end

-- ##### Interaction points, drawn by zyke_target ##### --

-- always holds the spots used without aiming, which only a set without aim shows expanded
local pointSets = {rooms = "zyke_interact", open = "zyke_interact_open", always = "zyke_interact_always"}
local shownSets = {}

-- What was sent is kept to compare with, while a resource can change its own table
---@param value any
---@return any copy
local function copyValue(value)
    if (type(value) ~= "table") then return value end

    local copy = {}

    for key, entry in pairs(value) do
        copy[key] = copyValue(entry)
    end

    return copy
end

---@param branches InteractionBranch[]
---@param rows table[]
---@return table[] rows
local function createPointRows(branches, rows)
    for i = 1, #branches do
        local branch = branches[i]

        rows[#rows + 1] = {
            id = branch.node.name,
            label = branch.label,
            hint = branch.hint,
            meter = copyValue(branch.node.meter),
            attention = branch.node.attention,
            disabled = branch.node.disabled,
            options = branch.options and createPointRows(branch.options, {}) or nil,
        }
    end

    return rows
end

---@param branches InteractionBranch[]
---@param rows table[]
---@param before integer @ Rows of the entries before it
---@return integer? last @ Its last row, nil when they are not those of the branches
local function matchPointRows(branches, rows, before)
    for i = 1, #branches do
        local branch, row = branches[i], rows[before + i]
        local node, options = branch.node, branch.options

        if (not row or row.id ~= node.name or row.label ~= branch.label or row.hint ~= branch.hint or row.attention ~= node.attention or row.disabled ~= node.disabled) then return nil end
        if ((options == nil) ~= (row.options == nil) or not isSameValue(row.meter, node.meter)) then return nil end
        if (options and matchPointRows(options, row.options, 0) ~= #row.options) then return nil end
    end

    return before + #branches
end

---@param marker? InterestPoint @ As it was sent last
---@param point InteractionPoint
---@param offset? vector3
---@param reach? number
---@return boolean isSame
local function isSameMarker(marker, point, offset, reach)
    if (not marker or marker.active or marker.entity ~= point.entity or marker.coords ~= point.coords or marker.offset ~= offset or marker.reach ~= reach) then return false end
    if (marker.opacity ~= point.opacity or marker.showDistance ~= point.showDistance or marker.exactShowDistance ~= point.exactShowDistance) then return false end
    if (marker.held ~= point.held or marker.title ~= point.title or marker.attention ~= point.attention) then return false end
    if (not isSameValue(marker.note, point.note) or not isSameValue(marker.rooms, point.rooms)) then return false end
    if (not point.inReach) then return marker.options == nil end
    if (not marker.options) then return false end

    local count = 0

    for i = 1, #point.entries do
        local last = matchPointRows(point.entries[i].branches, marker.options, count)
        if (not last) then return false end

        count = last
    end

    return count == #marker.options
end

---@param point InteractionPoint
---@param last? InterestPoint @ As it was sent last
---@return InterestPoint marker @ The one sent last where nothing of it changed
local function createMarker(point, last)
    local offset = point.entity and GetOffsetFromEntityGivenWorldCoords(point.entity, point.coords.x, point.coords.y, point.coords.z) or nil
    -- Out of reach a plain ring that can not be aimed at. Aim is judged more often than the points refresh, a flat reach is
    -- only known here
    local reach = not point.inReach and 0.0 or not point.flat and point.reach or nil

    if (isSameMarker(last, point, offset, reach)) then return last --[[@as InterestPoint]] end

    local marker = {
        id = point.key, entity = point.entity, coords = point.coords, offset = offset, opacity = point.opacity, showDistance = point.showDistance, exactShowDistance = point.exactShowDistance,
        rooms = copyValue(point.rooms), held = point.held, title = point.title, note = copyValue(point.note), attention = point.attention, reach = reach,
    }

    if (point.inReach) then
        marker.options = {}

        for i = 1, #point.entries do
            createPointRows(point.entries[i].branches, marker.options)
        end
    end

    return marker
end

-- What a refresh marks, by set
---@type table<string, InterestPoint[]>
local markers = {rooms = {}, open = {}, always = {}}
---@type table<string, boolean>
local hasChanged = {}

backends.points = {
    ---@param shown InteractionPoint[]
    sync = function(shown)
        for kind, set in pairs(markers) do
            empty(set)

            hasChanged[kind] = false
        end

        for i = 1, #shown do
            local point = shown[i]
            local kind = point.ignoreRooms and "open" or "rooms"
            local last = sent[kind] and sent[kind].markers[point.key]
            local marker = createMarker(point, not point.always and last or nil)

            if (point.always) then
                local first = marker.options and marker.options[1]

                -- Out of reach it is not marked, there is nothing to walk over to
                kind = first and "always" or nil
                -- Used without aiming, such as standing up from a seat, so it never waits for the target key
                marker.options, marker.reach, marker.held = nil, nil, nil
                marker.label, marker.hint, marker.active = first and first.label, first and first.hint, true
                last = sent.always and sent.always.markers[point.key]

                if (isSameValue(marker, last)) then marker = last end
            end

            if (kind) then
                local set = markers[kind]

                set[#set + 1] = marker
                hasChanged[kind] = hasChanged[kind] or marker ~= last
            end
        end

        for kind, id in pairs(pointSets) do
            local set, last = markers[kind], sent[kind]

            -- Each call is an export into zyke_target, which keeps a set until the next one. So one that says the same is not
            -- sent again, and an empty one is only cleared once
            if (#set > 0) then
                if (hasChanged[kind] or not last or last.count ~= #set or last.aimRadius ~= settings.aimRadius) then
                    Functions.setInterestPoints(id, set, {aim = kind ~= "always", interact = true, ignoreRooms = kind ~= "rooms", aimRadius = settings.aimRadius})

                    shownSets[kind] = true
                    last = {markers = {}, count = #set, aimRadius = settings.aimRadius}

                    for i = 1, #set do
                        last.markers[set[i].id] = set[i]
                    end

                    sent[kind] = last
                end
            elseif (shownSets[kind]) then
                Functions.clearInterestPoints(id)

                shownSets[kind], sent[kind] = nil, nil
            end
        end
    end,
    clear = function()
        for kind, id in pairs(pointSets) do
            if (shownSets[kind]) then Functions.clearInterestPoints(id) end

            shownSets[kind], sent[kind] = nil, nil
        end
    end,
    ---@param key string
    shake = function(key)
        for _, id in pairs(pointSets) do
            Functions.shakeInterestPoint(id, key)
        end
    end,
    ---@return string? key
    ---@return string? name
    getAimed = function()
        for kind, id in pairs(pointSets) do
            if (shownSets[kind] and kind ~= "always") then
                local key, name = Functions.getAimedInterestPoint(id)
                if (key) then return key, name end
            end
        end

        return nil, nil
    end,
}

---@param resourceName string
---@param setId string
---@param pointId string
---@param optionName? string
AddEventHandler("zyke_lib:InterestPointUsed", function(resourceName, setId, pointId, optionName)
    if (resourceName ~= ResName or not used.points) then return end
    if (setId ~= pointSets.rooms and setId ~= pointSets.open and setId ~= pointSets.always) then return end

    selectPoint(pointId, optionName)
end)

-- ##### sleepless_interact ##### --

---@type table<string, {signature: string, names: string[], netId?: integer, entity?: integer, coordsId?: string}>
local sleeplessPoints = {}
-- Metres of height a flat reach is given there
local flatReachMargin = 1.5

---@param key string
local function removeSleeplessPoint(key)
    local applied = sleeplessPoints[key]
    if (not applied) then return end

    sleeplessPoints[key] = nil

    if (applied.netId) then return exports["sleepless_interact"]:removeEntity(applied.netId, applied.names) end
    if (applied.entity) then return exports["sleepless_interact"]:removeLocalEntity(applied.entity, applied.names) end

    exports["sleepless_interact"]:removeCoords(applied.coordsId, applied.names)
end

---@param point InteractionPoint
local function addSleeplessPoint(point)
    local offset

    if (point.entity) then
        -- Centimetres, so a point on a bone is not added again for every twitch
        local exact = GetOffsetFromEntityGivenWorldCoords(point.entity, point.coords.x, point.coords.y, point.coords.z)

        offset = vector3(math.floor(exact.x * 100 + 0.5) / 100, math.floor(exact.y * 100 + 0.5) / 100, math.floor(exact.z * 100 + 0.5) / 100)
    end

    local options, names, parts = {}, {}, {tostring(offset or point.coords), tostring(point.reach)}

    for i = 1, #point.entries do
        local leaves = flattenBranches(point.entries[i].branches)

        for j = 1, #leaves do
            local node = leaves[j].node
            if (node.disabled) then goto continue end

            names[#names + 1] = node.name
            parts[#parts + 1] = ("%s\0%s"):format(node.name, leaves[j].label)
            options[#options + 1] = applyExtras({
                name = node.name,
                label = leaves[j].label,
                icon = node.icon,
                -- It measures in three dimensions, a flat reach is then held by the lib alone
                distance = point.flat and point.reach + flatReachMargin or point.reach,
                -- Left to each option's canInteract, as with every other system
                allowInVehicle = true,
                -- Entity-local metres there, despite its name
                offsetAbsolute = offset,
                onSelect = function()
                    selectPoint(point.key, node.name)
                end,
            }, node.extras and node.extras["sleepless_interact"])

            ::continue::
        end
    end

    local signature = table.concat(parts, "\1")
    local applied = sleeplessPoints[point.key]
    if (applied and applied.signature == signature) then return end

    removeSleeplessPoint(point.key)

    applied = {signature = signature, names = names}

    if (not point.entity) then
        applied.coordsId = exports["sleepless_interact"]:addCoords(point.coords, options)
    elseif (NetworkGetEntityIsNetworked(point.entity)) then
        -- It only reads an offset on a networked entity from the options added by network id
        applied.netId = NetworkGetNetworkIdFromEntity(point.entity)

        exports["sleepless_interact"]:addEntity(applied.netId, options)
    else
        applied.entity = point.entity

        exports["sleepless_interact"]:addLocalEntity(point.entity, options)
    end

    sleeplessPoints[point.key] = applied
end

backends.sleepless_interact = {
    ---@param shown InteractionPoint[]
    sync = function(shown)
        local seen = {}

        for i = 1, #shown do
            seen[shown[i].key] = true

            addSleeplessPoint(shown[i])
        end

        for key in pairs(sleeplessPoints) do
            if (not seen[key]) then removeSleeplessPoint(key) end
        end
    end,
    clear = function()
        for key in pairs(sleeplessPoints) do
            removeSleeplessPoint(key)
        end
    end,
}

-- ##### Selecting the system ##### --

-- The resource each target system is reached through
local targetResources = {OX = "ox_target", QB = "qb-target", KORA = "kora_target"}

---@param style? "auto" | "point" | "target" @ An interaction's own style, the resource's when omitted
---@return "points" | "target" | "sleepless_interact" system
local function getSystem(style)
    style = style or settings.style

    -- sleepless_interact also answers as a target system, but only places an option where its own exports tell it to
    if (Target and style ~= "point" and InteractionSystem == "TARGET") then return "target" end
    if (InteractionSystem == "SLEEPLESS") then return "sleepless_interact" end

    -- zyke_target draws the points and stands in for the target system, so it shows every interaction itself
    if (GetResourceState("zyke_target") == "started") then return "points" end

    -- Without zyke_target nothing draws the points, so the target system shows them where there is one. Only while it
    -- runs, as a restarting zyke_target leaves ox_target's name answering nothing
    if (Target and GetResourceState(targetResources[Target]) == "started") then return "target" end

    return "points"
end

-- The system can change while the resource runs: its resource starts or stops, or the style is set later
---@param registration InteractionRegistration
---@param name? "points" | "target" | "sleepless_interact" @ When it is known already
local function assignSystem(registration, name)
    name = name or getSystem(registration.style)
    if (name == registration.system) then return end

    local previous = registration.system and backends[registration.system]
    if (previous and previous.remove) then previous.remove(registration) end

    registration.system = name
    used[name] = true

    if (backends[name].add) then backends[name].add(registration) end
end

---@param registration InteractionRegistration
local function releaseSystem(registration)
    local shownBy = registration.system and backends[registration.system]
    if (shownBy and shownBy.remove) then shownBy.remove(registration) end

    registration.system = nil
end

---@return boolean isOffered
local function isOffering()
    -- A NUI with focus has the player's input, so no point is offered behind it. A resource leaves that check out
    -- of its own functions: a target menu holds focus itself while an option is picked, and would drop its options
    if ((selecting and settings.keepWhileSelecting ~= true) or IsNuiFocused()) then return false end

    return not settings.canOffer or settings.canOffer() == true
end

-- What was read in an earlier frame can be gone since
---@param shown InteractionPoint[]
local function dropGone(shown)
    local count = 0

    for i = 1, #shown do
        local point, entries = shown[i], shown[i].entries

        for j = #entries, 1, -1 do
            -- One added again under its id is read anew by the next refresh, as always
            if (not registrations[entries[j].registration.id]) then table.remove(entries, j) end
        end

        shown[i] = nil

        if (#entries > 0 and (not point.entity or DoesEntityExist(point.entity))) then
            count += 1
            shown[count] = point
        else
            spare[#spare + 1] = point
        end
    end
end

---@type table<string, string> @ The system of each style, during a refresh
local byStyle = {}
---@type string[] @ The systems of a refresh
local systems = {}
---@type InteractionPoint[] @ Takes turns with the points that are offered
local offered = {}

---@param isSpread? boolean @ Over a few frames when there is much to read, from a thread only
---@return boolean nearby @ A point is close enough to keep refreshing at the full rate
function refresh(isSpread)
    if (not HasLoaderFinished) then return false end

    refreshId += 1

    local id = refreshId

    for style in pairs(byStyle) do
        byStyle[style] = nil
    end

    for _, registration in pairs(registrations) do
        local style = registration.style or settings.style

        byStyle[style] = byStyle[style] or getSystem(style)

        assignSystem(registration, byStyle[style])
    end

    if (isSpread) then startPacing() end

    empty(systems)
    empty(offered)

    -- Which are used can change while it waits
    for name in pairs(used) do
        systems[#systems + 1] = name
    end

    local frame, hasCollected = GetGameTimer(), isOffering()

    for i = 1, hasCollected and #systems or 0 do
        if (backends[systems[i]].sync and not collectPoints(systems[i], id, isSpread)) then return #points > 0 end
    end

    local hasWaited = GetGameTimer() ~= frame
    local isOffered = hasCollected and (not hasWaited or isOffering())

    -- A system that has shown points is synced on with none, which takes them away again
    for i = 1, #systems do
        local shownBy = backends[systems[i]]

        if (shownBy.sync) then
            local shown = collections[systems[i]] or {}

            collections[systems[i]] = shown

            if (not isOffered) then
                recycle(shown)
                empty(shown)
            elseif (hasWaited) then
                dropGone(shown)
            end

            shownBy.sync(shown)

            for j = 1, #shown do
                offered[#offered + 1] = shown[j]
            end

            empty(shown)
        elseif (shownBy.tick) then
            shownBy.tick()
        end
    end

    recycle(points)

    points, offered = offered, points

    if (isSpread) then
        local tookMs = pacedMs + GetNetworkTimeAccurate() - pacedFrameAt

        lastTookMs, beforeTookMs = tookMs, lastTookMs or tookMs
    end

    return #points > 0
end

local function startRefreshing()
    if (running) then return end

    running = true

    CreateThread(function()
        while (not HasLoaderFinished) do
            Wait(50)
        end

        while (running) do
            -- canInteract and spots come from the resource, one that fails must not end every interaction it has
            local startedAt = GetGameTimer()
            local succeeded, nearby = xpcall(refresh, debug.traceback, true)

            if (not succeeded) then print(("^1[zyke_lib] Z.interact refresh failed: %s^7"):format(nearby)) end

            local pause = succeeded and nearby and settings.refreshMs or settings.idleMs

            -- As often as before, however many frames it took
            Wait(math.max(pause - (GetGameTimer() - startedAt), 0))
        end
    end)
end

-- ##### Public ##### --

-- Adds an interaction, or replaces the one with the same id. Call it again when a label changes, such as on a language change
---@param id string @ Unique within the calling resource
---@param details InteractionDetails
---@return string id
function Functions.interact.add(id, details)
    if (type(id) ~= "string") then error(("[zyke_lib] Z.interact.add expected an id string, got %s"):format(type(id)), 2) end
    if (type(details) ~= "table" or type(details.options) ~= "table") then error(("[zyke_lib] Z.interact.add: '%s' has no options"):format(id), 2) end
    if (not details.entity and not details.coords and not details.scope and not details.spots) then error(("[zyke_lib] Z.interact.add: '%s' needs an entity, coords, a scope or spots"):format(id), 2) end
    if (details.scope == "model" and type(details.models) ~= "table") then error(("[zyke_lib] Z.interact.add: '%s' has the model scope but no models"):format(id), 2) end

    local previous = registrations[id]
    if (previous) then releaseSystem(previous) end

    sequence += 1

    local registration = {}

    for key, value in pairs(details) do
        registration[key] = value
    end

    registration.id = id
    registration.sequence = previous and previous.sequence or sequence
    registration.reach = details.reach or defaultReach
    registration.byName = {}
    registration.nodes = createNodes(id, details.options, registration.byName)

    if (details.models) then
        registration.modelLookup = {}

        for i = 1, #details.models do
            local model = details.models[i]

            registration.modelLookup[type(model) == "string" and joaat(model) or model] = true
        end
    end

    registrations[id], listed = registration, nil

    if (HasLoaderFinished) then assignSystem(registration) end

    startRefreshing()

    return id
end

---@param id string
function Functions.interact.remove(id)
    local registration = registrations[id]
    if (not registration) then return end

    registrations[id], listed = nil, nil

    releaseSystem(registration)
end

-- Removes every interaction the resource added
function Functions.interact.clear()
    registrations, listed = {}, nil
    points = {}

    for name in pairs(used) do
        backends[name].clear()
    end
end

-- Judges the points again now instead of on the next refresh, such as right after the state an option reads changed
function Functions.interact.refresh()
    if (running) then refresh() end
end

-- Settings for every interaction of the resource
---@param changes InteractionSettings
function Functions.interact.configure(changes)
    for key, value in pairs(changes) do
        settings[key] = value
    end

    if (running) then refresh() end
end

-- What the resource's interactions are shown through right now
---@param style? "auto" | "point" | "target" @ For an interaction with a style of its own
---@return "points" | "target" | "sleepless_interact" system
function Functions.interact.getSystem(style)
    return getSystem(style)
end

-- The points offered near the player right now, for a resource that draws or lists them itself. Empty in a target menu
---@return {key: string, entity?: integer, coords: vector3, inReach: boolean, options: string[]}[] offered
function Functions.interact.getPoints()
    local offered = {}

    for i = 1, #points do
        local point = points[i]
        local options = {}

        for j = 1, #point.entries do
            local branches = point.entries[j].branches

            for k = 1, #branches do
                options[#options + 1] = branches[k].node.id
            end
        end

        offered[#offered + 1] = {key = point.key, entity = point.entity, coords = point.coords, inReach = point.inReach, options = options}
    end

    return offered
end

-- The spot the interact key would use right now, for a resource that previews what it does there. A system without
-- aim gives the nearest spot in reach, a target menu gives none
---@return {id: string, spot: string, option?: string, entity?: integer, coords: vector3, data?: any}? aimed
function Functions.interact.getAimed()
    local key, name

    for system in pairs(used) do
        local shownBy = backends[system]

        if (shownBy.getAimed) then
            key, name = shownBy.getAimed()
            if (key) then break end
        end
    end

    local pedCoords = GetEntityCoords(PlayerPedId())
    local aimed, aimedDistance

    for i = 1, #points do
        local point = points[i]
        local distance = #(point.coords - pedCoords)
        -- Removed since the last refresh, so nothing shows it any more
        local shownBy = backends[point.entries[1].registration.system or ""]
        local isAimed = point.key == key or (not key and shownBy ~= nil and not shownBy.getAimed)

        if (isAimed and point.inReach and (not aimedDistance or distance < aimedDistance)) then aimed, aimedDistance = point, distance end
    end

    if (not aimed) then return nil end

    local entry, node

    if (name) then entry, node = findOffered(aimed, name) end

    entry = entry or aimed.entries[1]

    return {id = entry.registration.id, spot = entry.spot.id, option = node and node.id or nil, entity = entry.spot.entity, coords = entry.spot.coords, data = entry.spot.data}
end

---@param resourceName string
AddEventHandler("onResourceStop", function(resourceName)
    if (resourceName ~= ResName) then return end

    running = false

    for name in pairs(used) do
        backends[name].clear()
    end
end)

return Functions.interact