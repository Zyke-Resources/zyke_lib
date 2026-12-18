-- Polygon zones in plain Lua. Zones live in the resource that creates them, and only clients draw them or follow the player

---@class PolyZoneInput
---@field minZ? number
---@field maxZ? number
---@field points (vector2 | Vector2Table)[]

---@class PolygonZoneDebugColors @ RGB lists, a color left out uses the default
---@field walls? integer[]
---@field outline? integer[]
---@field grid? integer[]

---@class PolygonZoneOptions
---@field minZ? number @ Open downwards when left out
---@field maxZ? number @ Open upwards when left out
---@field debugPoly? boolean @ Draws the walls and edges until the zone is destroyed, client only
---@field debugGrid? boolean @ Draws the walls, edges and a grid across the top until the zone is destroyed, client only
---@field debugColors? PolygonZoneDebugColors

---@class PolygonZoneGridLine
---@field startX number
---@field startY number
---@field endX number
---@field endY number

---@class PolygonZone
---@field points Vector2Table[] @ Copy of the points the zone was created with
---@field minX number
---@field minY number
---@field maxX number
---@field maxY number
---@field minZ? number
---@field maxZ? number
---@field debugColors PolygonZoneDebugColors
---@field gridLines? PolygonZoneGridLine[]
---@field cellWidth? number
---@field cellHeight? number
---@field cells? table<integer, integer> @ Cell answers kept so far, by cell index, left out for a zone that contains nothing
---@field isDestroyed boolean
---@field isPointInside fun(self: PolygonZone, point: vector3 | Vector3Table): boolean
---@field onPlayerInOut fun(self: PolygonZone, callback: fun(isInside: boolean, coords: vector3), interval?: integer) @ Client only
---@field destroy fun(self: PolygonZone)
local polygonZone = {}
polygonZone.__index = polygonZone

Functions.polyzone = {}

-- Cells per axis, for the debug grid and the kept cell answers
local gridDivisions = 30

-- Cell answers, a cell no edge touches is inside or outside as a whole
local cellOutside = 0
local cellInside = 1
local cellOnEdge = 2

-- Metres, so rounding never hides an edge at a cell border
local cellMargin = 0.001

-- Metres drawn above and below the player for a zone without a height limit
local openDrawHeight = 45.0

-- RGB
local defaultWallColor = {0, 255, 0}
local defaultOutlineColor = {255, 0, 0}
local defaultGridColor = {255, 255, 255}

-- Weak, so a zone nobody uses anymore can still be collected
---@type table<PolygonZone, true>
local zones = setmetatable({}, {__mode = "k"})

---@type table<PolygonZone, true>
local debugZones = {}
local isDrawingZones = false

---@param p0 vector2 | Vector2Table
---@param p1 vector2 | Vector2Table
---@param p2 vector2 | Vector2Table
---@return number side @ Positive when p2 is left of the line from p0 to p1
local function isLeft(p0, p1, p2)
    local p0x = p0.x
    local p0y = p0.y

    return ((p1.x - p0x) * (p2.y - p0y)) - ((p2.x - p0x) * (p1.y - p0y))
end

---@param p0 vector2 | Vector2Table @ Edge start
---@param p1 vector2 | Vector2Table @ Edge end
---@param p2 vector2 | Vector2Table @ Tested point
---@return integer winding
local function getWindingNumberForPoint(p0, p1, p2)
    local p2y = p2.y

    if (p0.y <= p2y) then
        if (p1.y > p2y and isLeft(p0, p1, p2) > 0) then return 1 end
    elseif (p1.y <= p2y and isLeft(p0, p1, p2) < 0) then
        return -1
    end

    return 0
end

-- Winding number algorithm
---@param point vector2 | Vector2Table
---@param points (vector2 | Vector2Table)[]
---@return boolean isInside
local function getInsideUsingWinding(point, points)
    local num = 0
    for i = 1, #points - 1 do
        num += getWindingNumberForPoint(points[i], points[i + 1], point)
    end

    num += getWindingNumberForPoint(points[#points], points[1], point)

    return num ~= 0
end

---@param points (vector2 | Vector2Table)[]
---@return number minX
---@return number minY
---@return number maxX
---@return number maxY
local function getBounds(points)
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    for i = 1, #points do
        local point = points[i]
        minX = math.min(minX, point.x)
        minY = math.min(minY, point.y)
        maxX = math.max(maxX, point.x)
        maxY = math.max(maxY, point.y)
    end

    return minX, minY, maxX, maxY
end

---@param pos vector3 | Vector3Table
---@param polyValues PolyZoneInput
---@return boolean isInside
function Functions.polyzone.isInside(pos, polyValues)
    local minX, minY, maxX, maxY = getBounds(polyValues.points)
    if (pos.x < minX or pos.x > maxX or pos.y < minY or pos.y > maxY) then return false end
    if (polyValues.minZ and pos.z < polyValues.minZ) then return false end
    if (polyValues.maxZ and pos.z > polyValues.maxZ) then return false end

    return getInsideUsingWinding(pos, polyValues.points)
end

-- Gives a rough idea, not reliable in all scenarios
---@param points (vector2 | Vector2Table)[]
---@return vector2
function Functions.polyzone.getMiddle(points)
    local x, y = 0, 0

    for i = 1, #points do
        x += points[i].x
        y += points[i].y
    end

    return vec2(x / #points, y / #points)
end

-- Where a line along one axis runs inside the polygon
---@param points Vector2Table[]
---@param axis "x" | "y" @ Axis the line stands on
---@param value number @ The line's position on that axis
---@param lines PolygonZoneGridLine[] @ Gets the parts inside the polygon
local function addGridLines(points, axis, value, lines)
    local otherAxis = axis == "x" and "y" or "x"

    local crossings = {}
    for i = 1, #points do
        local from, to = points[i], points[i % #points + 1]

        if ((from[axis] > value) ~= (to[axis] > value)) then
            local progress = (value - from[axis]) / (to[axis] - from[axis])
            crossings[#crossings + 1] = from[otherAxis] + progress * (to[otherAxis] - from[otherAxis])
        end
    end

    table.sort(crossings)

    for i = 1, #crossings - 1 do
        local from, to = crossings[i], crossings[i + 1]

        if (getInsideUsingWinding({[axis] = value, [otherAxis] = (from + to) / 2}, points)) then
            lines[#lines + 1] = {
                startX = axis == "x" and value or from,
                startY = axis == "x" and from or value,
                endX = axis == "x" and value or to,
                endY = axis == "x" and to or value,
            }
        end
    end
end

---@param zone PolygonZone
---@return PolygonZoneGridLine[] lines
local function getGridLines(zone)
    local cellWidth = (zone.maxX - zone.minX) / gridDivisions
    local cellHeight = (zone.maxY - zone.minY) / gridDivisions

    local lines = {}
    for i = 1, gridDivisions - 1 do
        addGridLines(zone.points, "x", zone.minX + cellWidth * i, lines)
        addGridLines(zone.points, "y", zone.minY + cellHeight * i, lines)
    end

    return lines
end

-- Has to be called every frame, client only
---@param from vector2 | Vector2Table
---@param to vector2 | Vector2Table
---@param minZ number
---@param maxZ number
---@param r integer
---@param g integer
---@param b integer
---@param a integer
function Functions.polyzone.drawWall(from, to, minZ, maxZ, r, g, b, a)
    if (Context ~= "client") then return end

    -- Natives read a whole number from saved data as a broken float
    local fromX, fromY, toX, toY = from.x + 0.0, from.y + 0.0, to.x + 0.0, to.y + 0.0
    local bottom, top = minZ + 0.0, maxZ + 0.0

    -- DrawPoly is one-sided, so both triangles are drawn once per side
    DrawPoly(fromX, fromY, bottom, fromX, fromY, top, toX, toY, bottom, r, g, b, a)
    DrawPoly(fromX, fromY, top, toX, toY, top, toX, toY, bottom, r, g, b, a)
    DrawPoly(toX, toY, bottom, toX, toY, top, fromX, fromY, top, r, g, b, a)
    DrawPoly(toX, toY, bottom, fromX, fromY, top, fromX, fromY, bottom, r, g, b, a)
end

---@param zone PolygonZone
---@param playerZ number
local function drawZone(zone, playerZ)
    local points = zone.points
    local minZ = zone.minZ or playerZ - openDrawHeight
    local maxZ = zone.maxZ or playerZ + openDrawHeight
    local wall = zone.debugColors.walls or defaultWallColor
    local outline = zone.debugColors.outline or defaultOutlineColor

    for i = 1, #points do
        local point = points[i]

        -- One point is a single edge and two points a single wall, so a zone shows while it is being placed
        local nextPoint = points[i + 1] or (#points > 2 and points[1])

        DrawLine(point.x, point.y, minZ, point.x, point.y, maxZ, outline[1], outline[2], outline[3], 164)

        if (nextPoint) then
            DrawLine(point.x, point.y, maxZ, nextPoint.x, nextPoint.y, maxZ, outline[1], outline[2], outline[3], 184)
            Functions.polyzone.drawWall(point, nextPoint, minZ, maxZ, wall[1], wall[2], wall[3], 48)
        end
    end

    if (not zone.gridLines) then return end

    local grid = zone.debugColors.grid or defaultGridColor

    for i = 1, #zone.gridLines do
        local line = zone.gridLines[i]

        DrawLine(line.startX, line.startY, maxZ, line.endX, line.endY, maxZ, grid[1], grid[2], grid[3], 196)
    end
end

---@param zone PolygonZone
---@param hasGrid? boolean
local function startDrawing(zone, hasGrid)
    if (Context ~= "client") then return end
    if (hasGrid) then zone.gridLines = getGridLines(zone) end

    debugZones[zone] = true

    if (isDrawingZones) then return end

    isDrawingZones = true

    CreateThread(function()
        while (next(debugZones)) do
            local playerZ = GetEntityCoords(PlayerPedId()).z

            for debugZone in pairs(debugZones) do
                drawZone(debugZone, playerZ)
            end

            Wait(0)
        end

        isDrawingZones = false
    end)
end

-- Touching counts, so an edge along a cell's border makes it a cell on the edge
---@param from Vector2Table
---@param to Vector2Table
---@param minX number
---@param minY number
---@param maxX number
---@param maxY number
---@return boolean touches
local function doesEdgeTouchRect(from, to, minX, minY, maxX, maxY)
    if (math.max(from.x, to.x) < minX or math.min(from.x, to.x) > maxX) then return false end
    if (math.max(from.y, to.y) < minY or math.min(from.y, to.y) > maxY) then return false end

    -- Apart when every corner lies on the same side of the edge's line
    local dx, dy = to.x - from.x, to.y - from.y
    local bottomLeft = dx * (minY - from.y) - (minX - from.x) * dy
    local bottomRight = dx * (minY - from.y) - (maxX - from.x) * dy
    local topLeft = dx * (maxY - from.y) - (minX - from.x) * dy
    local topRight = dx * (maxY - from.y) - (maxX - from.x) * dy
    if (bottomLeft > 0 and bottomRight > 0 and topLeft > 0 and topRight > 0) then return false end
    if (bottomLeft < 0 and bottomRight < 0 and topLeft < 0 and topRight < 0) then return false end

    return true
end

---@param zone PolygonZone
---@param cellX integer
---@param cellY integer
---@return integer cellAnswer
local function getCellAnswer(zone, cellX, cellY)
    local minX = zone.minX + cellX * zone.cellWidth - cellMargin
    local minY = zone.minY + cellY * zone.cellHeight - cellMargin
    local maxX = minX + zone.cellWidth + cellMargin * 2
    local maxY = minY + zone.cellHeight + cellMargin * 2
    local points = zone.points
    for i = 1, #points do
        if (doesEdgeTouchRect(points[i], points[i % #points + 1], minX, minY, maxX, maxY)) then return cellOnEdge end
    end

    return getInsideUsingWinding({x = (minX + maxX) / 2, y = (minY + maxY) / 2}, points) and cellInside or cellOutside
end

-- A destroyed zone contains nothing
---@param point vector3 | Vector3Table
---@return boolean isInside
function polygonZone:isPointInside(point)
    if (self.isDestroyed) then return false end
    if (point.x < self.minX or point.x > self.maxX or point.y < self.minY or point.y > self.maxY) then return false end
    if (self.minZ and point.z < self.minZ) then return false end
    if (self.maxZ and point.z > self.maxZ) then return false end
    if (not self.cells) then return false end

    -- A point on the far border belongs to the last cell
    local cellX = math.min(math.floor((point.x - self.minX) / self.cellWidth), gridDivisions - 1)
    local cellY = math.min(math.floor((point.y - self.minY) / self.cellHeight), gridDivisions - 1)
    local index = cellY * gridDivisions + cellX + 1
    local answer = self.cells[index]
    if (not answer) then
        answer = getCellAnswer(self, cellX, cellY)
        self.cells[index] = answer
    end

    if (answer ~= cellOnEdge) then return answer == cellInside end

    return getInsideUsingWinding(point, self.points)
end

-- The first call comes when the player is first inside, and destroying the zone ends the checks without a last call
---@param callback fun(isInside: boolean, coords: vector3)
---@param interval? integer @ Milliseconds between checks, 500 by default
function polygonZone:onPlayerInOut(callback, interval)
    if (Context ~= "client") then return end

    CreateThread(function()
        local wasInside = false
        while (not self.isDestroyed) do
            local coords = GetEntityCoords(PlayerPedId())
            local isInside = self:isPointInside(coords)

            if (isInside ~= wasInside) then
                wasInside = isInside

                callback(isInside, coords)
            end

            Wait(interval or 500)
        end
    end)
end

-- Stops the drawing and the player checks
function polygonZone:destroy()
    self.isDestroyed = true
    zones[self] = nil
    debugZones[self] = nil
end

-- A zone with fewer than three points can be drawn, but contains nothing
---@param points (vector2 | Vector2Table)[]
---@param options? PolygonZoneOptions
---@return PolygonZone zone
function Functions.polyzone.create(points, options)
    options = options or {}

    -- Natives read a whole number from saved data as a broken float
    local zonePoints = {}
    for i = 1, #points do
        zonePoints[i] = {x = points[i].x + 0.0, y = points[i].y + 0.0}
    end

    local minX, minY, maxX, maxY = getBounds(zonePoints)

    ---@type PolygonZone
    local zone = setmetatable({
        points = zonePoints,
        minX = minX,
        minY = minY,
        maxX = maxX,
        maxY = maxY,
        minZ = options.minZ and options.minZ + 0.0,
        maxZ = options.maxZ and options.maxZ + 0.0,
        debugColors = options.debugColors or {},
        isDestroyed = false,
    }, polygonZone)

    -- A flat zone has no cells, and like a zone under three points it contains nothing
    if (#zonePoints >= 3 and maxX > minX and maxY > minY) then
        zone.cellWidth = (maxX - minX) / gridDivisions
        zone.cellHeight = (maxY - minY) / gridDivisions
        zone.cells = {}
    end

    zones[zone] = true

    if (options.debugPoly or options.debugGrid) then startDrawing(zone, options.debugGrid) end

    return zone
end

---@param resourceName string
AddEventHandler("onResourceStop", function(resourceName)
    if (resourceName ~= ResName) then return end

    for zone in pairs(zones) do
        zone:destroy()
    end
end)

return Functions.polyzone