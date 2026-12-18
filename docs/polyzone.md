# Polygon Zones

`Z.polyzone` checks points against polygons and makes zones that follow the player. It is plain Lua inside zyke_lib, so a resource needs no other zone resource and no extra entry in `zyke_systems`.

## Quick Start

```lua
-- Client
local points = {
    {x = 100.0, y = 100.0},
    {x = 120.0, y = 100.0},
    {x = 120.0, y = 120.0},
    {x = 100.0, y = 120.0},
}

local zone = Z.polyzone.create(points, {minZ = 28.0, maxZ = 32.0})

zone:onPlayerInOut(function(isInside, coords)
    print(isInside and "entered" or "left", coords)
end)

-- When the zone is no longer needed
zone:destroy()
```

---

## Zones

### `Z.polyzone.create(points, options?)` (client, server)

Returns a zone. `points` is a list of `vector2`, `vector3` or tables with `x` and `y`, in the order they are connected. The last point connects to the first. The points are copied, so changing the list later does not change the zone: destroy it and create a new one.

A zone with one or two points can be drawn, but contains nothing.

| Option | Purpose |
|---|---|
| `minZ`, `maxZ` | Height range. A limit left out is open in that direction |
| `debugPoly` | Draws the walls and edges until the zone is destroyed (client) |
| `debugGrid` | The same, with a grid across the top (client) |
| `debugColors` | `{walls = {r, g, b}, outline = {r, g, b}, grid = {r, g, b}}`. Green walls, a red outline and a white grid by default |

### `zone:isPointInside(point)` (client, server)

Returns whether the point is inside. Points outside the polygon's bounding box or height range are rejected before the polygon itself is checked. The box is split into 30 by 30 cells, and the first check in a cell keeps whether that cell is wholly inside, wholly outside or crossed by an edge. Later checks in a cell no edge crosses skip the polygon, so a zone with many points costs about the same as a small one. A destroyed zone returns `false`.

### `zone:onPlayerInOut(callback, interval?)` (client)

Checks the player's position every `interval` milliseconds, `500` by default, and calls `callback(isInside, coords)` each time they enter or leave. The first call comes when the player is first inside, so a player who starts outside gets none. A zone can have several callbacks.

### `zone:destroy()` (client, server)

Stops the drawing and the player checks. It does not call the `onPlayerInOut` callbacks, also when the player is inside.

A resource's zones are destroyed when it stops.

---

## Helpers

| Function | Purpose |
|---|---|
| `Z.polyzone.isInside(pos, {points, minZ?, maxZ?})` (client, server) | One check without making a zone. For repeated checks, create a zone, which keeps its bounding box |
| `Z.polyzone.getMiddle(points)` (client, server) | The average of the points as a `vector2`. It can lie outside an irregular polygon |
| `Z.polyzone.drawWall(from, to, minZ, maxZ, r, g, b, a)` (client) | One wall, visible from both sides. Call it every frame |

---

## Moving from PolyZone

Remove `@PolyZone/client.lua` and the `PolyZone` dependency from `fxmanifest.lua`, then:

| PolyZone | zyke_lib |
|---|---|
| `PolyZone:Create(points, options)` | `Z.polyzone.create(points, options)` |
| `zone:isPointInside(point)` | The same |
| `zone:onPlayerInOut(callback, waitInMS)` | The same |
| `zone:destroy()` | The same |
| `_drawWall(...)` | `Z.polyzone.drawWall(...)` |

`minZ`, `maxZ`, `debugPoly`, `debugGrid` and `debugColors` mean the same. `name`, `data`, `useGrid`, `lazyGrid` and `gridDivisions` are not used: every zone keeps its cell answers as PolyZone's lazy grid does, and also keeps the cells that are wholly outside. There are no box, circle, entity or combo zones.
