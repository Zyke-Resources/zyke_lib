---@class InterestPointMeter
---@field value number @ 0-1
---@field colour? string @ CSS colour of the filled part

---@class InterestPointNote
---@field label string
---@field hint? string
---@field distance? number @ Metres from the player it shows within, 2.5 by default

---@class InterestPointOption
---@field id string @ Stable within its point, so the selection holds across updates
---@field label string
---@field hint? string @ Smaller line under the label while this option is selected
---@field meter? InterestPointMeter @ A level bar in front of the hint, which then shows on every row and not only the selected one
---@field attention? boolean @ The hint is drawn in amber
---@field disabled? boolean @ Dimmed, the resource refuses it when it is used
---@field options? InterestPointOption[] @ A submenu the option opens, its ids unique across the point's whole tree

---@class InterestPoint
---@field id string @ Unique within its set and stable, so the marker keeps animating across updates
---@field entity? integer @ Entity the point follows
---@field offset? vector3 @ Entity-local point, defaults to the entity origin
---@field coords? vector3 @ World point when there is no entity
---@field key? string @ Key label shown while active, or a "+" prefixed command resolved to its bound key when the prompt shows
---@field label? string @ Text beside the key while active
---@field hint? string @ Smaller line under the label while active, such as what the action needs first
---@field options? InterestPointOption[] @ Replaces the label and hint with a scrollable timeline, read through getInterestPointOption
---@field active? boolean @ Expands the ring into the key prompt; aim sets decide this themselves
---@field opacity? number @ 0-1, defaults to 1
---@field reach? number @ Metres from the player an aim set's point can be aimed at, any distance when omitted
---@field showDistance? number @ Metres from the player the marker shows within, overrides the set's. Raised to a little past the reach unless exactShowDistance is set
---@field exactShowDistance? boolean @ The point's own showDistance is used as given, with a shorter fade where needed so the marker is full within reach
---@field rooms? integer[] @ Room indexes of the point's interior that count as one room
---@field title? string @ Smaller line above the first of several options
---@field note? InterestPointNote @ Text beside the ring while the point is near but not aimed at. Only the nearest point with one shows it
---@field attention? boolean @ An amber dot on the ring, and an amber note hint, for something that needs the player
---@field held? boolean @ Only shows, and can only be aimed at, while zyke_target's target key is held

---@class InterestPointOptions
---@field aim? boolean @ The marker nearest the screen centre across every aim set is aimed at and shown active, read through getAimedInterestPoint
---@field aimRadius? number @ 1080p pixels from the screen centre a marker can be and still count as aimed at
---@field ignoreRooms? boolean @ Points show and can be aimed at from another room, and from outside their interior
---@field showDistance? number @ Metres from the player the markers show within. Aim sets default to zyke_target's showDistance, other sets show at any distance
---@field interact? boolean @ The shared interact key acts on the set, each press is sent to the set's resource as zyke_lib:InterestPointUsed

local warned = false

-- Interaction points are drawn by zyke_target. Replaces the calling resource's set; call again whenever a point is
-- added, removed or changes state. For anything a player uses, declare it with Z.interact instead
---@param id string @ Set identifier within the calling resource
---@param points InterestPoint[]
---@param options? InterestPointOptions
function Functions.setInterestPoints(id, points, options)
    if (GetResourceState("zyke_target") ~= "started") then
        if (not warned) then
            warned = true

            print(("^3[zyke_lib] %s shows interaction points, which zyke_target draws, but zyke_target is not started^7"):format(ResName))
        end

        return
    end

    exports["zyke_target"]:setInterestPoints(id, points, options)
end

return Functions.setInterestPoints