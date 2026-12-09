# Dispatch

The dispatch bridge sends a police alert, such as a store robbery or an alarm, through whichever dispatch resource the server runs. When none runs, the on-duty players of the alert's jobs get a notification and a temporary map blip instead, so an alert is never lost.

## Quick Start

```lua
-- Server, from a thread or handler
local taken = Z.sendDispatchAlert({
    coords = vector3(25.7, -1347.3, 29.5),
    title = "Store robbery",
    code = "10-90",
    description = "The clerk is being held at gunpoint",
    blip = {sprite = 52, colour = 1, radius = 40.0, duration = 300},
    priority = 1,
})

if (not taken) then
    print("No dispatch resource took the alert, the fallback was sent instead")
end
```

List `"dispatch"` in the resource's `zyke_systems`.

---

## Setup

Detection is automatic. To pin a dispatch or disable the bridge, set `dispatch` in `dependency_override.lua`:

- `"auto"` (default) -- use the first running dispatch in the order below.
- `"<resource name>"` -- use only that dispatch.
- `"none"` -- skip dispatches and always send the fallback.

Dispatches are never waited for at startup. The bridge follows dispatch resources as they start and stop, so a dispatch started later takes over, and the next one (or the fallback) takes over when it stops.

Auto-detection order: `cd_dispatch3d`, `ps-dispatch`, `cd_dispatch`, `qs-dispatch`, `rcore_dispatch`, `core_dispatch`, `tk_dispatch`, `codem-dispatchv2`, `fd_dispatch`, `linden_outlawalert`, `kora_dispatch`, `origen_police`, `redutzu-mdt`, `wasabi_mdt`, `p_mdt`, `bub-mdt`, `lb-tablet`.

- `cd_dispatch3d` comes first because it also answers the alerts of the dispatches it replaces (ps-dispatch, cd_dispatch, lb-tablet, rcore_dispatch).
- Police and MDT resources with a dispatch of their own (`origen_police` onwards) come after the dedicated dispatches, so a server that runs both sends its alerts through the dispatch.
- `lb-tablet` comes last because servers often run it for its other apps beside another dispatch.

---

## API

### `Z.sendDispatchAlert(data)` (server)

Sends an alert. Returns `true` when a dispatch resource took it, `false` when the fallback was sent instead. May yield through the dispatch's exports, so call it from a thread or handler.

- `data` (DispatchAlert, required):

| Field | Type | Default | Meaning |
|---|---|---|---|
| `coords` | vector3 | required | Where it happened |
| `title` | string | required | Short, such as `"Store robbery"` |
| `code` | string | none | Such as `"10-90"` |
| `description` | string | none | The longer text officers read |
| `jobs` | string[] | the police jobs | Jobs that receive the alert |
| `blip` | table | see below | The map blip |
| `priority` | integer | none (normal) | `1` is the highest |
| `sound` | boolean | `true` | `false` asks for a silent alert |

`blip` fields:

| Field | Type | Default | Meaning |
|---|---|---|---|
| `sprite` | integer | `161` | Blip sprite ID |
| `colour` | integer | `1` (red) | Blip colour ID |
| `scale` | number | `1.2` | Blip size |
| `radius` | number | none | Metres, adds a radius blip |
| `duration` | integer | `300` | Seconds the blip stays on the map |
| `flash` | boolean | `false` | Makes the blip flash |

The police jobs are every job whose type is `"leo"` on QBCore and Qbox. ESX jobs have no type, so there they are `police` and `sheriff`, whichever exist. Pass `jobs` when the server uses other job names.

When the dispatch resource throws an error or refuses the alert (lb-tablet when no MDT takes any of the jobs, codem-dispatchv2 when it returns `false`, fd_dispatch when `addAlert` does not return `true`, redutzu-mdt when it rejects the call, wasabi_mdt when its dispatch module is unavailable, kora_dispatch when it refuses the call), the fallback is sent and the result is `false`.

---

## Fallback

With `dispatch = "none"`, when no supported dispatch runs, or when the dispatch refuses the alert, every player on one of the `jobs` gets:

- a notification through zyke_lib's notification system, in that player's language, with the code, title and description;
- a blip at `coords` with the `blip` settings, plus the radius blip when `radius` is set, removed after `duration` seconds;
- the GTA alert sound unless `sound = false`.

Players whose job is off duty are skipped. ESX jobs without a duty state count as on duty.

---

## Support

| Dispatch | How the alert is sent | Notes | Source |
|---|---|---|---|
| ps-dispatch | Client export `CustomAlert`, sent from the player closest to `coords` | See below | source on GitHub (3.0.0, Aug 2026) |
| cd_dispatch3d | Server event `cd_dispatch:AddNotification` | | official docs |
| cd_dispatch | Client event `cd_dispatch:AddNotification` sent to every client, each keeps it when its job is in the list | | official docs |
| qs-dispatch | Server event `qs-dispatch:server:CreateDispatchCall` | Each job must also be in its `Config.JobsAllowed`. No radius blip | official docs (Nov 2026) |
| rcore_dispatch | Server event `rcore_dispatch:server:sendAlert` | Title and description are joined into its single text | official docs |
| core_dispatch | Server export `addCall` | The description becomes an extra info row. No radius blip or sound setting | official docs |
| tk_dispatch | Server export `addCall` | Jobs must be in its `Config.Dispatch` | official docs |
| codem-dispatchv2 | Server export `SendDispatchAlert` | Title and description are joined into its single text | official docs |
| fd_dispatch | Server export `addAlert` | Jobs must be in its `allowedGroups`. With `radius`, it hides the sprite and places the blip at a random spot inside the radius. No sound setting. The street is left empty, the server cannot read street names | official docs |
| linden_outlawalert | Server event `wf-alerts:svNotify` | ESX only, it matches the job names on its client. `priority = 1` shows as its officer-down style. The notification shows for 10 seconds and the blip fades out over about 50, `blip.duration` is not used. No radius, flash or sound setting, it plays its sound for every alert | source on GitHub (2.7.1, Nov 2021) |
| kora_dispatch | Server export `createCall` | Kora's dispatch. It only takes calls from resources listed in its `Config.trustedCallers`, and the alert runs in the resource that sends it, so add each resource that sends alerts there; otherwise every alert gets the fallback. All `jobs` must be Kora jobs of one job type (`leo`, `ems`), else it refuses the call. `priority` is clamped to its three levels, without one it uses its default 2. `blip.duration` sets how long the call stays live. Its config sets the map blip and the sound, so the other `blip` fields and `sound` are not used | source on GitHub (1.0.0, Dec 2026) |
| origen_police | Server export `SendAlert` | It takes one job group: `police` when it is in `jobs`, else the first job. The code goes in front of the title, the type is always `GENERAL`. No blip, priority or sound setting | official docs |
| redutzu-mdt | Server export `CreateDispatchCall` | The alert type is the title in lower case with underscores (`"Store robbery"` becomes `store_robbery`). Its `Config.Dispatch.Alerts` entry of that name sets the blip and how long the call stays, so `blip` is not used, and a new alert close to an open call of the same type joins that call. Without a `code` it gets `10-00`. No sound setting. With a third-party dispatch set in its config, it passes the alert on to that dispatch | official docs |
| wasabi_mdt | Server export `CreateDispatch` | It sends every call to the departments in its config, so `jobs` is not used. Its type stays the default `disturbance`, and its priority the default, since its docs leave open which end is urgent. Its own config sets the blip. No sound setting | official docs |
| p_mdt | Server export `CreateAlert` | pScripts' Police MDT v2. No radius or flash setting. Its `sound` names one of its sound files, so the bridge leaves it out and `sound = false` is not passed on. It also shows the alerts of ps-dispatch, cd_dispatch, qs-dispatch and lb-tablet, so with one of those running the alert still reaches it | official docs |
| bub-mdt | Server export `createCall` | QBCore and Qbox. It reaches every player whose job type is `leo`, so `jobs` is not used. Its map blips are its own, so `blip` is not used. `priority = 1` marks the call as an emergency. Without a `code` it gets `10-80`, its own default. No sound setting | source on GitHub (0.0.23, Jul 2025) |
| lb-tablet | Server export `AddDispatch` | Jobs reach every MDT whose default permissions hold them. The location label is the title | official docs |

### ps-dispatch

ps-dispatch makes a call for a whole job only through its client export `CustomAlert`, which also reads the street name on that client. Its server event takes alerts from clients only, and its server export `SendTargetedAlert` only reaches named players and only exists in newer versions. So the bridge sends the alert to the online player closest to `coords` (in a robbery, usually the robber), and zyke_lib's client hands it to `CustomAlert` there. That player sees nothing; the call shows only for the jobs in `jobs`.

- `sound` is ignored: ps-dispatch plays its alert sound for every call. Officers mute it in its settings.
- `priority = 1` shows as its red priority call, anything else as a normal call.
- When nobody is online the alert has no client to go through, the fallback is sent and the result is `false`.

### Units the dispatches leave undocumented

The bridge passes `blip.duration` in the unit each dispatch documents: minutes for ps-dispatch, cd_dispatch and codem-dispatchv2 (rounded up to whole minutes for the last two), milliseconds for qs-dispatch, core_dispatch, tk_dispatch, fd_dispatch and kora_dispatch, and seconds for rcore_dispatch and p_mdt. lb-tablet's `time` has no documented unit and is given in seconds. Check these against the real resource once it is tested on a server.
