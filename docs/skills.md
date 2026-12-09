# Skills

The skills bridge reads and changes a player's XP and level in a skill, such as lockpicking or fishing, through whichever skill or XP resource the server runs. Resources use it to reward XP and to keep content behind a level ("needs lockpicking level 3"). zyke_lib stores no XP of its own: without a skills resource nothing is held back and XP goes nowhere.

## Quick Start

```lua
-- Server, once the resource has loaded
CreateThread(function()
    while (not HasLoaderFinished) do Wait(10) end

    Z.skills.register("lockpicking", {label = "Lockpicking", maxLevel = 10})
end)

-- Server, when a lockpick attempt starts
if (not Z.skills.hasLevel(plyId, "lockpicking", 3)) then return end

-- Server, after it succeeded
Z.skills.addXp(plyId, "lockpicking", 25)
```

List `"skills"` in the resource's `zyke_systems`.

---

## Setup

Detection is automatic. To pin a skills resource or disable the bridge, set `skills` in `dependency_override.lua` or `setr zyke_skills "<value>"` in `server.cfg`:

- `"auto"` (default) -- use the first running skills resource in the order below.
- `"<resource name>"` -- use only that resource.
- `"none"` -- skip skills resources: every level check passes and XP calls do nothing.

Auto-detection order: `pickle_xp`, `evolent_skills`, `OT_skills`, `kora_skills`, `devhub_skillTree`.

- `devhub_skillTree` comes last because servers may run it beside an XP resource for its perks.

Each skill a resource uses has to exist in the skills resource under the same name. Some take it from `Z.skills.register`, others only from their own config; see [Providers](#providers) for what the server owner adds by hand.

---

## Terms

- **Skill**: the name the skills resource knows it by, such as `"lockpicking"`. It is the resource's own key, not a label.
- **XP**: the total XP a player has earned in the skill. It does not start again at 0 on each level.
- **Level**: the skills resource's own level. Where levels start (0 or 1) and how high they go is the resource's choice, see [Providers](#providers).
- **Next level XP**: the total XP at which the player reaches the next level, on the same scale as XP, so `xp / nextLevelXp` is a progress bar.

---

## API

Every call takes the skill name as a string. A call with an empty or non-string name returns the same as without a skills system, except `hasLevel`, which returns what it would for a level it can not read.

### `Z.skills.isAvailable()` (client, server)

Returns `true` while a skills resource runs. Use it to show or hide requirement text.

```lua
if (Z.skills.isAvailable()) then
    description = ("Needs lockpicking level %d"):format(3)
end
```

### `Z.skills.hasLevel(plyId, skill, level)` (server)

Returns `true` when the player's level in the skill is `level` or higher. This is the call that gates content.

- Without a skills resource: always `true`, so nothing is held back.
- With one that can not tell (the player is not loaded in it yet, or the skill does not exist in it): `false`.

```lua
if (not Z.skills.hasLevel(plyId, "lockpicking", 3)) then
    Z.notify(plyId, "needsLevel")

    return
end
```

### `Z.skills.hasLevel(skill, level)` (client)

The same check for the local player, for showing a requirement or greying out an option. The server checks again with its own `hasLevel`, a client's answer never decides anything.

Returns `true` without a skills resource and `nil` when the skills resource can not read levels on the client.

```lua
local canLockpick = Z.skills.hasLevel("lockpicking", 3)
```

### `Z.skills.getLevel(plyId, skill)` (server), `Z.skills.getLevel(skill)` (client)

Returns the player's level as a number, or `nil` without a skills resource or when it can not tell on that side.

```lua
local level = Z.skills.getLevel(plyId, "lockpicking")
```

### `Z.skills.getXp(plyId, skill)` (server), `Z.skills.getXp(skill)` (client)

Returns the player's total XP in the skill, or `nil` without a skills resource or when it can not tell on that side.

```lua
local xp = Z.skills.getXp("lockpicking")
```

### `Z.skills.addXp(plyId, skill, amount)` (server)

Adds XP. `amount` is rounded down and has to be above 0. Returns `true` when the call was passed to the skills resource, `false` without one, for an invalid skill or amount, or when the skills resource can not take it for this player yet. The skills resource has the last word: it may cap the amount, or refuse a skill it does not have.

XP is only changed on the server. Reward it where the server has checked the action, never on a client's word.

```lua
Z.skills.addXp(plyId, "lockpicking", 25)
```

### `Z.skills.removeXp(plyId, skill, amount)` (server)

Removes XP, the same way as `addXp`. XP never goes below 0, and some skills resources never take a level away, see [Providers](#providers).

```lua
Z.skills.removeXp(plyId, "lockpicking", 10)
```

### `Z.skills.getLabel(skill)` (client, server)

Returns the skill's label from the skills resource, or `nil` when it has none on that side. Fall back to your own locale text.

```lua
local label = Z.skills.getLabel("lockpicking") or T("lockpicking")
```

### `Z.skills.getNextLevelXp(plyId, skill)` (server), `Z.skills.getNextLevelXp(skill)` (client)

Returns the total XP at which the player reaches the next level, or `nil` at the highest level, without a skills resource or when it can not tell.

```lua
local xp, nextXp = Z.skills.getXp("lockpicking"), Z.skills.getNextLevelXp("lockpicking")
if (xp and nextXp) then
    progress = xp / nextXp
end
```

### `Z.skills.register(skill, definition)` (server)

Declares a skill the resource uses, for the skills resources that take skills from other resources. Call it once from a thread that waited for `HasLoaderFinished`. zyke_lib registers it again whenever the skills resource restarts, since it forgets registered skills.

- `definition` (SkillDefinition):

| Field | Type | Default | Meaning |
|---|---|---|---|
| `label` | string | required | Shown in the skills resource's menu |
| `description` | string | the label | Shown with the label where the skills resource has room for it |
| `maxLevel` | integer | `10` | Highest level |
| `providers` | table | none | Settings by skills resource name, see [Providers](#providers) for what each takes |

Returns `true` when the skills resource has the skill afterwards: registered now, or found in its config (pickle_xp, evolent_skills, kora_skills). Returns `false` without a skills resource, when it can not register now (OT_skills with players online), or when the skill is missing from a config that only the server owner fills (evolent_skills, kora_skills, devhub_skillTree). pickle_xp keeps a category its config already has; for OT_skills, see [Providers](#providers).

```lua
Z.skills.register("lockpicking", {
    label = "Lockpicking",
    maxLevel = 10,
    providers = {
        pickle_xp = {xpStart = 500, xpFactor = 0.25},
    },
})
```

---

## Providers

| Resource | Levels | Server reads | Client reads | Label | Next level XP | Register | XP down |
|---|---|---|---|---|---|---|---|
| `pickle_xp` | Per skill, from 1 | Level (no XP) | XP, level | Both sides | Both sides | Yes | Yes, levels too |
| `evolent_skills` | Per skill, from 1 | XP, level | XP, level | Both sides | Both sides | No, config only | Yes, levels too |
| `OT_skills` | Per skill | XP, level | XP, level | No | No | Yes, with no player online | Yes, levels too |
| `kora_skills` | Per skill, from 1 to 99 | XP, level | XP, level | Both sides | Both sides | No, config only | No |
| `devhub_skillTree` | Per skill tree | XP, level | None | Client only | No | No, config only | Within the level only |

### pickle_xp

- Skills are pickle_xp's categories. `Z.skills.register` adds a category that is not in its `Config.Categories` with `RegisterXPCategory`, using `xpStart` (default `1000`), `xpFactor` (default `0.2`) and `maxLevel` from `providers.pickle_xp` or the definition. A category in its config is never replaced.
- The server has no export for a player's XP, so `Z.skills.getXp` returns `nil` there. The client answers it.
- Levels start at 1. XP stops at the highest level's XP.
- A player's XP is loaded when their client starts pickle_xp. XP added or removed before that replaces the player's saved XP in the skill.

### evolent_skills

- Skills only come from `Skills` in evolent_skills's `config.lua`. The server owner adds every skill the resources use there, with `label`, `baseXp`, `nextLevelMultiplier`, `maxLevel`, `icon` and `color`, and restarts evolent_skills. `Z.skills.register` adds nothing: it returns `true` when the skill is in that config and prints a console warning naming the skill when it is not.
- A skill missing from its config makes evolent_skills print a warning on every call, and reads return `nil`.
- Levels start at 1. A player it has not loaded yet reads as level 0 and XP 0. Their XP is not passed on, since evolent_skills throws an error for it, and `addXp` and `removeXp` return `false`. It loads a player when their character loads.
- Client reads ask the server, so they wait for an answer. Call them from a thread, not every frame.

### OT_skills

- The resource folder is `OT_skills`, with capitals, as its docs install it. `"ot_skills"` in `dependency_override.lua` does not match it.
- Skills come from `Config.skills` in its config or from its `registerSkill` export. `Z.skills.register` calls `registerSkill` only while no player is online, since OT_skills warns that registering with players online can cause problems. So a resource restarted while players are online registers nothing, and returns `false`; the skill stays as long as OT_skills keeps running. Servers that restart resources while players are online add the skill to OT_skills's config instead.
- The registered skill takes `description` (default: the label), `maxLevel`, and these defaults from OT_skills's own example config: `multiplier = 2.5`, `maxReward = 20`, `maxDeduction = 20`. Any of its `registerSkill` fields can be set in `providers.OT_skills`, such as `maxReward`, `autoRemove` or `bonusmultiplier`.
- `maxReward` and `maxDeduction` are the most XP one `addXp` or `removeXp` may change. Set them to at least the largest amount the resource gives or takes. Whether a larger amount is cut down or refused is not in its docs.
- Its docs do not say whether `registerSkill` replaces a skill already in its config, so the server owner defines a skill in only one place.
- It has no export for a skill's label or the XP of the next level, so `getLabel` and `getNextLevelXp` return `nil`. Its docs do not say where levels start.

### kora_skills

- Kora's skills resource. Skills only come from `Config.skills` and `Config.skillOrder` in its `shared/config.lua` (the `config.lua` at its root is not loaded). The server owner adds every skill the resources use to both, with a `label`, and restarts kora_skills. `Z.skills.register` adds nothing: it returns `true` when the skill is in that config and prints a console warning naming the skill when it is not.
- Levels start at 1 and go to its `Config.maxLevel` (99), on one XP curve shared by every skill.
- `addXp` returns kora_skills's own answer: `false` for a skill missing from its config, a player without a character, or an amount above its `Config.maxAward` (default `100000`). XP stops at the highest level's XP.
- It has no way to take XP away, so `removeXp` always returns `false`.
- The client reads the player's skills that kora_skills sends it, so `getXp`, `getLevel` and `getNextLevelXp` return `nil` there until the character's skills have loaded.

### devhub_skillTree

- A skill is one of its skill trees, the `skill` uid of an entry in `Config.SkillsCategory`, such as `"personal"`. Its own skills inside a tree (perks a player unlocks with points) are not covered by this bridge.
- The server owner adds a tree for every skill the resources use, to `Config.SkillsCategory` (`skill`, `title`) and `Config.MaxLevel`, with the skills inside it that the tree needs. `Z.skills.register` adds nothing and returns `false`.
- XP reads are its total XP in the tree, from `getPlayerTotalXp`. A tree or player it does not know reads as level 0 and XP 0.
- `removeXp` only takes XP within the current level, never a level or an unlocked skill.
- Its daily XP limit (`Config.DailyXpLimit`) caps the XP a player earns per day in each tree. Its docs do not say whether that covers `addXp`.
- The client has no export for XP or levels, so the client's `getXp` and `getLevel` return `nil` and its `hasLevel` returns `nil`. Check levels on the server.
- `getLabel` answers on the client only, from the tree's `title`. Its XP per level comes from a function in its config, so `getNextLevelXp` returns `nil`.

---

## Without a skills resource

With `skills = "none"`, or no skills resource running:

| Call | Returns |
|---|---|
| `isAvailable` | `false` |
| `hasLevel` | `true` |
| `getLevel`, `getXp`, `getLabel`, `getNextLevelXp` | `nil` |
| `addXp`, `removeXp`, `register` | `false`, nothing happens |