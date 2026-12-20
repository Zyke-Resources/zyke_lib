# Interactions

`Z.interact` is the one way a resource says what a player can do at a place in the world. The resource declares the interaction once: where it is, and which options it has. The library shows it through the interaction system the server runs:

| System | How it shows |
| --- | --- |
| `zyke_target`'s interaction points | A point in the world at each spot, used with the interact key |
| `sleepless_interact` | Its own prompt, placed at each spot |
| `ox_target` / `qb-target` / `kora_target` | The options in the target menu of the entity or zone |

The resource code is the same for all of them. A new interaction system is a new backend in `functions/interact/client.lua`; no resource has to change for it.

Add `"interaction"` (and `"target"`, when the resource should work with target systems) to the resource's `zyke_systems` in `fxmanifest.lua`.

## Which System Is Used

The server picks it in `dependency_override.lua`:

```lua
-- Options: "auto", "none", "target", "sleepless_interact"
interaction = "auto",
```

- `"auto"`: `sleepless_interact` when it is started, `zyke_target`'s interaction points otherwise.
- `"none"`: always `zyke_target`'s interaction points.
- `"target"`: every interaction goes to the target system set under `target`.
- `"sleepless_interact"`: always `sleepless_interact`.

`zyke_target` draws the interaction points. While it runs it also stands in for the target system (it answers `ox_target`, `qtarget` and `qb-target` calls), so every interaction is shown as its points whatever the setting, except on a server that runs `sleepless_interact`. Without `zyke_target`, interactions go to the target system when there is one, and nothing is drawn when there is none.

A resource can hold itself to one kind with `Z.interact.configure({style = ...})`:

- `"auto"` (default): follows the server's choice.
- `"point"`: never the target menu while `zyke_target` runs. Points are drawn by `zyke_target`, or by `sleepless_interact` when the server uses it.
- `"target"`: the target menu, when a target system is running. A server that runs `sleepless_interact` still gets its prompts, as it stands in for the target system there.

The interact key is one key for every resource: `interact` under `Config.Keys` in `zyke_target`'s `shared/config.lua` (default `E`). Players rebind it under FiveM's key bindings.

## Quick Start

```lua
Z.interact.add("shopCounter", {
    coords = vector3(25.7, -1347.3, 29.5),
    reach = 1.5,
    options = {
        {
            id = "open",
            label = T("openShop"),
            icon = "fa-solid fa-cart-shopping",
            onSelect = function(ctx)
                openShop()
            end,
        },
    },
})
```

On a vehicle, with a spot at each bumper and an option that only shows at one of them:

```lua
Z.interact.add("towDetach", {
    scope = "vehicle",
    entities = getTowVehicles, -- Optional: the vehicles this can apply to
    spots = function(vehicle)
        return {
            {id = "front", offset = vector3(0.0, 2.3, 0.0), options = {"detach"}},
            {id = "rear", offset = vector3(0.0, -2.4, 0.0), options = {"detach", "inspect"}},
        }
    end,
    reach = 1.6,
    options = {
        {id = "detach", label = T("detach"), canInteract = canDetach, onSelect = detach},
        {id = "inspect", label = T("inspect"), onSelect = inspect},
    },
})
```

## API

### `Z.interact.add(id, details)`

Declares an interaction, replacing one with the same id. `id` is unique within the resource. Everything a resource added is removed when it stops.

### `Z.interact.remove(id)`

Removes one interaction.

### `Z.interact.clear()`

Removes all of the resource's interactions.

### `Z.interact.refresh()`

Reads spots and options again right away, in place of waiting for the next refresh. Call it when state changed that a player would see at once, such as after an option was used.

### `Z.interact.configure(settings)`

Settings for all of the resource's interactions. Call it before the first `add`.

| Field | Default | Meaning |
| --- | --- | --- |
| `style` | `"auto"` | `"auto"`, `"point"` or `"target"`, see above |
| `canOffer` | | Function; nothing is offered while it returns false. Do not check NUI focus in it, see below |
| `refreshMs` | `300` | How often spots and options are read near the player |
| `idleMs` | `1000` | The same, while nothing is near |
| `showDistance` | | Metres a spot is marked from |
| `mergeDistance` | `0.3` | Spots closer together than this share one point |
| `aimRadius` | | 1080p pixels from the screen centre a point can be and still count as aimed at, for systems that judge aim |
| `keepWhileSelecting` | `false` | Points stay marked while an `onSelect` runs |

No point is offered while a NUI has focus; the library checks that itself. Leave `IsNuiFocused()` out of `canOffer`, `enabled` and `canInteract`: a target menu holds NUI focus while the player picks an option, so such a check hides the options the moment the cursor shows.

### `Z.interact.getSystem(style)`

The system in use for this resource: `"points"`, `"target"` or `"sleepless_interact"`. Pass a style to ask for an interaction that has its own. Only needed when the resource shows something of its own that depends on it, such as a key hint.

### `Z.interact.getAimed()`

The spot the interact key would use right now: `{id, spot, option, entity, coords, data}`, or nil. For a resource that previews what an option does there, such as a ghost of the player where they would end up. A system without aim gives the nearest spot in reach, a target menu gives none.

### `Z.interact.getPoints()`

The points offered near the player right now, for a resource that draws or lists them itself. Empty in a target menu.

## Details

Where the interaction is. Give one of `coords`, `entity` or `scope`. An interaction can also be `spots` alone, each with its own world `coords`, for places that come and go; those are points only, as a target menu needs an entity or a zone to open on.

| Field | Meaning |
| --- | --- |
| `coords` | A fixed world position |
| `entity` | One entity |
| `scope` | Every entity of a kind: `"vehicle"`, `"ped"`, `"player"`, `"object"` or `"model"` |
| `models` | Model names or hashes, for the `"model"` scope |
| `entities` | Function returning the scope's entities, when the resource knows them. Saves reading the game's pools |
| `spots` | A list of spots, or a function `(entity)` returning the spots the entity has right now |
| `attached` | Function `(entity)` returning objects fixed to the entity, so a target menu opens on them too |
| `zone` | For `coords`: the area a target menu opens on (`size` and `rotation` for a box, `radius` for a sphere). `offset` moves its middle away from the coords, in world metres, for a point that sits at the edge of what it is on |
| `targetDistance` | Metres a target menu lists the options from. Defaults to the reach |
| `enabled` | Function; the interaction is skipped while it returns false. Checked before anything else is read, so keep it cheap |
| `ignoreRooms` | Marked from other rooms too |
| `priority` | Higher lists its options first where spots share a point |
| `style` | `"auto"`, `"point"` or `"target"` for this interaction alone, in place of the resource's style. Lets one resource keep some interactions as points and list others in the target menu |
| `options` | The options, see below |

An interaction with no `spots` has one spot, described by the same fields on the details themselves (`offset`, `bone`, `reach` and so on).

## Spots

A spot is one place on the entity, or in the world, where options are offered.

| Field | Meaning |
| --- | --- |
| `id` | Stable name within the interaction. Defaults to its index |
| `offset` | Entity-local metres, measured from the bone when one is given |
| `bone` | Bone name or index |
| `coords` | A world position, taken as is |
| `reach` | Metres the player can use it from |
| `flat` | Reach ignores height |
| `showDistance` | Metres it is marked from |
| `opacity` | 0 to 1. Dims a point that can not be used right now, where a system can |
| `exactShowDistance` | The show distance is held as given, where a system would mark the spot from a little past its reach |
| `rooms` | Room indexes of the spot's interior that count as one room, for a system that hides spots in other rooms |
| `always` | Used with the interact key without aiming at it, where a system judges aim. For the one thing a player can do right now, such as standing up from a seat |
| `title` | Names what the options are for, above several of them, where a system can |
| `note` | `{label, hint, distance}`: text beside the point while the player is within `distance` (2.5 m) but not aiming at it, where a system can. Only the nearest point with one shows it |
| `attention` | Marks the point as needing the player, such as something that has run out, where a system can |
| `options` | Ids of the top-level options offered here. All of them when omitted |
| `data` | Anything; handed to the option functions as `ctx.data` |

Target menus have no spots: they list an option when the player is in reach of any spot that offers it, and hand the nearest one to the option functions.

## Options

| Field | Meaning |
| --- | --- |
| `id` | Unique within the interaction, submenus included |
| `label` | Shown text. Use a locale key. A function `(ctx)` returning the text is read on every refresh; a target menu reads it once when the interaction is added, without an entity |
| `icon` | Font Awesome classes, for systems that show icons |
| `hint` | Smaller line under the label, for systems that show one. A string, or a function `(ctx)` like the label |
| `canInteract` | Function `(ctx)`; the option is hidden while it returns false. Must not yield |
| `onSelect` | Function `(ctx)`; may yield. Return `false` when the action was refused, which shakes the point where a system can |
| `meter` | `{value, colour}`: a level bar in front of the hint, `value` from 0 to 1 and `colour` a CSS colour, where a system can. Add the interaction again when the level changes |
| `attention` | The hint stands out, where a system can |
| `disabled` | Listed dimmed and refused where a system can, otherwise hidden. Let the hint say why |
| `options` | Options that open as a submenu. Listed with the parent's label where a system has no menus |
| `extras` | Raw option fields for one system, keyed `"ox_target"`, `"qb-target"`, `"kora_target"` or `"sleepless_interact"` |

Both functions get one context table:

| Field | Meaning |
| --- | --- |
| `id` | The interaction |
| `option` | The option id |
| `spot` | The spot id, `"main"` for an interaction with a single spot |
| `entity` | The entity, when there is one |
| `coords` | World position of the spot |
| `distance` | Metres from the player to the spot |
| `data` | The spot's data, or the interaction's |
| `aimedAt` | Where a target menu's ray landed, when the system gives it. For an option that reads which part of an entity was aimed at |

## The Old Methods

`Z.target.addEntity`, `addBox`, `addModel`, `addGlobalVehicle`, `addGlobalPlayer` and `remove` are deprecated. They keep working as before, so resources and custom work written against them do not break, but they only reach target systems. New code uses `Z.interact`.

`Z.setInterestPoints` stays for points a resource draws itself, such as markers with no action. zyke_target draws them, so it must be started. For anything a player uses, declare it with `Z.interact`, which draws those points and serves the other systems too.
