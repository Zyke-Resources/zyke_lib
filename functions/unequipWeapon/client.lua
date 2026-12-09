---@diagnostic disable-next-line: duplicate-set-field
function Functions.unequipWeapon()
    local _inv = Inventory

    if (_inv == "OX") then
        TriggerEvent("ox_inventory:disarm")
    elseif (_inv == "ONE") then
        exports["one_inventory"]:DisarmPlayer()
    elseif (_inv == "TGIANN") then
        TriggerEvent("inventory:client:removeWeapon")
    else
        -- QS, CODEM, C8RE, KORA and DEFAULT have no dedicated export, kora_inventory notices the weapon leaving the
        -- hand and puts it back on the body
        SetCurrentPedWeapon(PlayerPedId(), `WEAPON_UNARMED`, true)
    end
end

return Functions.unequipWeapon