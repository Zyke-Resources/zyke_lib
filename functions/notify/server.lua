---@param plyId PlayerId
---@param key string
---@param formatting? any[] | string | number @ Values for the %s placeholders; a single value fills the only one
---@param length? number @ ms
---@param raw? boolean @ If true, we will not translate the key & use it as the translated string, it also does not apply any formatting
---@param _notifyType? string @ If provided, we will use it as the notification type instead of the default, primarily meant to substitute for raw
---@param position? string @ ox_lib position name, used by ox_lib, lation_ui & pNotify. The others show their own position
---@diagnostic disable-next-line: duplicate-set-field
function Functions.notify(plyId, key, formatting, length, raw, _notifyType, position)
    TriggerClientEvent(ResName .. ":notify", plyId, key, formatting, length, raw, _notifyType, position)
end

return Functions.notify