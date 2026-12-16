# Phone

The phone bridge reads a character's phone number, finds the owner of a number, sends texts, hears texts sent to a number, reads and saves to a character's photo gallery, puts apps of your resource on the phone and checks whether it has mobile data, through whichever phone resource the server runs. When no phone is running it falls back to the number the framework keeps (`charinfo.phone` on QBCore and Qbox, `users.phone_number` on ESX when a phone resource added that column).

zyke_lib never caches numbers. Many phones tie the number to the phone item or SIM card, so it changes when the player swaps phones and is `nil` while they carry none. Read it each time you need it, and cache it yourself for a short time if you read it often.

## Quick Start

```lua
-- Server, from a thread or handler
local phoneNumber, reason = Z.getPhoneNumber(source)
if (not phoneNumber) then
    print("No phone number:", reason)
    return
end

if (Z.canSendPhoneMessage()) then
    Z.sendPhoneMessage(source, "Your code is 4821", {number = "8255", name = "Messenger"})
end
```

---

## Setup

Detection is automatic. To pin a phone or disable the bridge, set `phone` in `dependency_override.lua`:

- `"auto"` (default) -- use the first running phone in the order below.
- `"<resource name>"` -- use only that phone.
- `"none"` -- skip phones and use the framework's number only.

Phones are never waited for at startup. The bridge follows phone resources as they start and stop, so a phone started later takes over, and the next one (or the framework) takes over when it stops.

Auto-detection order: `kora_phone`, `sd-phone`, `lb-phone`, `yseries`, `okokPhone`, `roadphone`, `gksphone`, `qs-smartphone-pro`, `qs-smartphone`, `high-phone`, `17mov_Phone`, `npwd`.

- `kora_phone` and `sd-phone` come first because they `provide` the names of the phones they imitate, which then report as started. kora_phone provides `lb-phone`, `sd-phone`, `17mov_Phone`, `yseries` and `high-phone`. Any provide alias is resolved to the real resource.
- `qs-smartphone` with `qs-base` running is treated as the legacy Quasar phone.
- `qb-phone` needs no entry. It uses the framework's `charinfo.phone`, which the fallback reads.

The SQL fallbacks run in the calling resource, so it must load `@oxmysql/lib/MySQL.lua`.

---

## API

All server methods may yield (phone exports and database reads). Call them from a thread or handler.

### `Z.getPhoneNumber(player)` (server)

Returns the character's phone number as the phone stores it, or `nil` and a reason.

```lua
local phoneNumber, reason = Z.getPhoneNumber(source)
local offlineNumber = Z.getPhoneNumber("char1:1a2b3c")
```

- `player` (PlayerId | CharacterIdentifier | Character, required) -- an online player, or the identifier of an online or offline character.

sd-phone assigns a number to an online character on first use, like opening the phone does. It never assigns one to an offline character.

When a phone is running but returns no number, the result is `nil, "noNumber"`. It does not fall back to the framework, whose number that phone does not use.

---

### `Z.getPhoneNumber()` (client)

Returns the local player's own number through a server callback. Same returns as the server version.

```lua
local phoneNumber, reason = Z.getPhoneNumber()
```

---

### `Z.getPhoneNumberOwner(phoneNumber)` (server)

Returns the identifier of the character that owns a number, its player id when online, or a reason.

```lua
local identifier, plyId, reason = Z.getPhoneNumberOwner("5551234567")
```

- `phoneNumber` (string, required) -- the number as `Z.getPhoneNumber` returned it. Most phones compare the exact stored string, so a reformatted number may not match. sd-phone accepts any formatting.

Offline owners are found through sd-phone, QBCore/Qbox and ESX `users.phone_number`. The other phones only find online owners and return `"offlineUnsupported"` on a miss.

---

### `Z.sendPhoneMessage(target, message, sender?)` (server)

Sends a text to a player's phone. Returns `true`, or `false` and a reason.

```lua
local sent, reason = Z.sendPhoneMessage(source, "Your code is 4821", {number = "8255", name = "Messenger"})
```

- `target` (PlayerId | CharacterIdentifier | Character | string, required) -- a player, or a number as `Z.getPhoneNumber` returned it. A string of digits and separators (`+`, spaces, `-`, brackets) is a number, any other string is an identifier. Prefer a player target, it avoids number format problems.
- `message` (string, required) -- the text.
- `sender` (PhoneMessageSender, optional) -- `{number?, name?}`. Defaults to `"0000"` and the calling resource's name. Use digits for `number`, sd-phone strips everything else. `name` is shown by phones that support a sender name.

---

### `Z.onPhoneMessage(phoneNumber, handler)` (server)

Calls `handler` each time a player texts `phoneNumber`. The number does not need an owner, so a resource can run its own contact, such as an informant who answers with `Z.sendPhoneMessage`. Texts are heard only while sd-phone, lb-phone or yseries runs. The handler stays registered while another phone runs, and hears texts again once a supported one starts.

```lua
Z.onPhoneMessage("5550199", function(message)
    if (not message.plyId) then return end

    Z.sendPhoneMessage(message.plyId, "Who is this?", {number = "5550199", name = "5550199"})
end)
```

- `phoneNumber` (string | number, required) -- compared with `Z.normalizePhoneNumber`. Use digits only, sd-phone strips everything else.
- `handler` (fun(message: IncomingPhoneMessage), required) -- may yield. `message` holds `from` and `to` (as the phone stores them), `message` (the text) and `plyId` (the sender, `nil` when they could not be found online).

Only plain texts from players reach the handler. Pictures, group texts and sd-phone's system texts (the ones `Z.sendPhoneMessage` sends) are skipped, so a reply never loops back. On lb-phone and yseries the sender is found through `Z.getPhoneNumberOwner`, since its event carries no player id.

---

### `Z.canSendPhoneMessage()` (server)

Returns whether the running phone can deliver a text, without sending anything. `false` when no phone is running.

---

### `Z.canUsePhonePhotos()` (server)

Returns whether the running phone's gallery can be read and saved to, so a resource can hide its phone photo features up front. `false` when no phone is running.

---

### `Z.getPhonePhotos(player, limit?)` (server)

Returns the photos and videos in the character's phone gallery, newest first, or `nil` and a reason.

```lua
local photos, reason = Z.getPhonePhotos(source)
if (not photos) then return end

for _, photo in ipairs(photos) do
    if (not photo.isVideo) then print(photo.id, photo.url, photo.takenAt) end
end
```

- `player` (PlayerId | Character, required) -- an online player.
- `limit` (integer, optional) -- at most 200, the default.

Each `PhonePhoto` holds `id` (the phone's own id), `url`, `isVideo`, `favorite` and `takenAt` (Unix seconds). The URL is wherever the phone hosts its media, such as Fivemanage or Zyke Media Studio, so show it as it is and never hand it to players who could not already see it.

The gallery belongs to the character, but the player has to carry a phone to reach it: without one the result is `nil, "noPhone"`.

---

### `Z.addPhonePhoto(player, url)` (server)

Saves an already hosted picture into the character's phone gallery. Returns the phone's id for the new photo, or `nil` and a reason.

```lua
local photoId, reason = Z.addPhonePhoto(source, "https://cdn.example.com/photo.webp")
```

- `player` (PlayerId | Character, required) -- an online player carrying a phone.
- `url` (string, required) -- an HTTPS URL. The phone stores and shows it as given, it never uploads it again.

sd-phone keeps at most `Photos.MaxPhotosPerPlayer` photos (200 by default) and drops the oldest past that, so saving many at once can push old photos out.

---

### `Z.onPhonePhotoChange(handler)` (server)

Calls `handler` each time a character's phone gallery gains or loses a photo, so an open view of the gallery can refresh.

```lua
Z.onPhonePhotoChange(function(change)
    if (not change.plyId) then return end

    print(change.plyId, change.change, change.id)
end)
```

- `handler` (fun(change: PhonePhotoChange), required) -- may yield. `change` holds `change` (`"added"` or `"removed"`), `id`, `url`, `identifier` (whose gallery) and `plyId` (`nil` when the owner is offline).

Photos taken, saved and deleted on the phone count, and so do saves through `Z.addPhonePhoto`. sd-phone fires no event for an accepted AirShare, so those are not heard.

---

### `Z.normalizePhoneNumber(phoneNumber)` (shared)

Returns the comparison key for a number: upper case with everything but letters and digits removed, or `nil` when nothing is left. Use it for account keys and comparisons, and keep the raw number for calls into the phone.

```lua
Z.normalizePhoneNumber("(555) 123-4567") -- "5551234567"
Z.normalizePhoneNumber("+49 764 9867") -- "497649867"
Z.normalizePhoneNumber("555-BUSINESS") -- "555BUSINESS"
```

Leading zeros and country codes are left alone, so `+1 555 123 4567` and `5551234567` stay different keys.

---

### `Z.registerPhoneApp(app)` (client)

Puts an app of your resource on the running phone. The phone shows your page in a frame of its own, and the page reaches your resource's NUI callbacks with `fetch` like any NUI page. Returns whether the phone took the app, and a reason when it did not.

```lua
Z.registerPhoneApp({
    id = "my_resource_menu",
    name = "Menu",
    description = "Today's menu and opening hours",
    ui = GetCurrentResourceName() .. "/web/phone.html",
    icon = ("https://cfx-nui-%s/web/icon.png"):format(GetCurrentResourceName()),
    preinstalled = true,
})
```

- `id` (string, required) -- unique across every resource.
- `name` (string, required) and `description` (string, required) -- shown on the home screen and in the phone's App Store. Call `Z.registerPhoneApp` again with the same `id` to change them, for example when the player's language changes.
- `ui` (string, required) -- a page of your resource as `"resource/path/page.html"`. List it in your `files`.
- `icon` (string, required) -- an image URL. A square image works best, the phone rounds its corners.
- `developer` (string, optional) -- shown in the App Store.
- `preinstalled` (boolean, optional) -- on every phone from the start. Otherwise players install it from the App Store.
- `price` (integer, optional) -- what installing it costs, on phones that sell apps (lb-phone, qs-smartphone).
- `remSizing` (boolean, optional) -- your page sizes everything in `rem` or `em`. lb-phone then draws it sharp (`fixBlur`) instead of scaling a fixed-size page.

The phone forgets the apps of other resources when it stops, so zyke_lib adds yours again when it starts. While no phone that takes apps is running the result is `false, "unsupported"`, and the app is added once one starts.

The app only draws an icon and a page. Anything the page asks your server for must still be checked there, also whether the player has a phone at all: use `Z.hasPhoneData` for that.

---

### `Z.hasPhoneData(player)` (server)

Returns whether the player's phone can go online over mobile data right now, and a reason when it can not. Use it on the server for what an app on the phone asks for, the way a real app needs a connection.

```lua
local hasData, reason = Z.hasPhoneData(source)
if (not hasData) then return {ok = false, error = "offline"} end
```

- `player` (PlayerId, required) -- an online player.

sd-phone answers with its airplane mode and its cell signal, which counts the Wi-Fi network the phone is on. lb-phone has no signal the server can read, so only its airplane mode and whether the player carries a phone count.

---

## Reasons

| Reason | Meaning |
|---|---|
| `invalidPlayer` | The input is not an online player or a known character identifier |
| `noPhoneSystem` | No phone is running and the framework keeps no number (plain ESX) |
| `noNumber` | The phone is running but the character has no number, usually no phone or SIM equipped. For owner lookups: nobody owns the number |
| `noPhone` | Gallery methods and `Z.hasPhoneData`: the player carries no phone |
| `airplaneMode` | `Z.hasPhoneData`: the phone is in airplane mode |
| `noService` | `Z.hasPhoneData`: the phone has no data signal |
| `invalidUrl` | `Z.addPhonePhoto`: the URL is not an HTTPS string |
| `offlineUnsupported` | The character is offline and the phone has no offline read or lookup |
| `unsupported` | The phone can not do this |
| `failed` | The phone rejected the call or threw an error |

---

## Support

Apps (`Z.registerPhoneApp`) work on sd-phone (local source, 1.0.5), lb-phone, yseries and the current qs-smartphone (official docs, checked 2026-12-16), and on kora_phone (see below). yseries documents no return value, so it always answers `true`. qs-smartphone refuses an app without a category, so its apps go in `Utilities`, the only category its docs name. The data check (`Z.hasPhoneData`) works on sd-phone and lb-phone. Every other phone answers `false, "unsupported"`.

| Phone | Number | Offline number | Owner lookup | Texts | Hears texts | Gallery | Source |
|---|---|---|---|---|---|---|---|
| sd-phone | yes | yes | online & offline | yes, stored for offline players | yes | yes | local source (1.0.5) |
| lb-phone | yes | yes | online | yes | yes | no | official docs |
| yseries | yes | yes | online (primary phone only) | yes, the target number must exist | yes | no | official docs |
| okokPhone | yes | no | online | yes | no | no | official docs |
| roadphone | yes (Pro by source, base by identifier) | yes | online | yes | no | no | official docs |
| gksphone | yes | no | online | yes, system message | no | no | official docs |
| qs-smartphone-pro | yes (by identifier) | yes | no | online players only, as an app | no | no | archived docs only |
| qs-smartphone (V3) | yes | no | no | online players only, as an app | no | no | official docs |
| qs-smartphone (legacy, with qs-base) | yes | no | no | no | no | no | archived docs only |
| high-phone | yes | no | online | yes | no | no | official docs, ownership model undocumented |
| npwd | yes | no | online | yes | no | no | source |
| kora_phone | yes | no | online, players who used their phone since they joined | no | no | no | source on GitHub (1.0.0, Dec 2026) |
| 17mov_Phone | unsupported | unsupported | unsupported | unsupported | unsupported | unsupported | export signatures unverified |
| Framework (QBCore, Qbox) | `charinfo.phone` | yes | online & offline | no | no | no | source |
| Framework (ESX) | the `phoneNumber` player variable, else `users.phone_number` when the column exists | yes | online & offline | no | no | no | source |

The lb-phone and yseries docs do not say whether they fire their sent event for a number nobody owns, so test `Z.onPhoneMessage` on such a server before relying on it.

The gallery methods cover sd-phone only. The other phones were not checked for gallery exports yet, and return `"unsupported"`.

Phones known only from archived docs, or with undocumented behaviour, may need adjusting once tested against the real resource.

### kora_phone

Kora's phone. Its number belongs to the SIM in the handset the player has selected, so `Z.getPhoneNumber` is `nil, "noNumber"` without a handset or SIM. It reads no number of an offline character.

- `Z.getPhoneNumberOwner` compares digits only, so any formatting matches. It only finds players who used their phone since they joined (the phone opens a session on first use), so an owner who has not, or is offline, returns `"offlineUnsupported"`.
- It has no server export for texts, the gallery or the data signal, so `Z.sendPhoneMessage`, `Z.getPhonePhotos`, `Z.addPhonePhoto` and `Z.hasPhoneData` answer `"unsupported"`, and `Z.onPhoneMessage` and `Z.onPhonePhotoChange` hear nothing. Its `SendNotification` and `SendSystemMail` exports send a push notification and a mail, not a text, so they are not used for texts.
- `Z.registerPhoneApp` uses its client export `RegisterApp`. The page has to load kora_phone's bridge as early as possible: `<script src="https://cfx-nui-kora_phone/compat.js"></script>`. Without it the phone keeps the page covered, and after 10 seconds says the app did not respond. On other phones the script does not load and the page works as before. `developer`, `price` (it shows a price but never charges one) and `remSizing` are not used.