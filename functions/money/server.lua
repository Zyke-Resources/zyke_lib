Functions.money = {}

-- Elaborate system to translate multi-inputs for different framework accounts
-- Even though I will probably never add anything else (•_•)
-- And most other methods are probably more performant －O－
---@param account string
---@return string
local function translateAccount(account)
    if (account == "bank") then return account end

    local accountNames = {
        ["QB"] = {"cash", "bank", "dirty_cash"},
        -- Qbox has no dirty money account, ox_inventory's black_money item stands in for it
        ["QBX"] = {"cash", "bank", "black_money"},
        -- Kora has no dirty money account either
        ["KORA"] = {"cash", "bank", "black_money"},
        ["ESX"] = {"money", "bank", "black_money"}
    }

    -- Check your own accounts
    if (Functions.table.contains(accountNames[Framework], account)) then return account end

    -- After that, check all other accounts, if you have a hit, return the index from your own accounts
    -- This is because frameworks might have slightly different names, but will never mistake a completely different currency type, so it will work reliably

    for framework, accounts in pairs(accountNames) do
        if (framework == Framework) then goto continue end

        for i = 1, #accounts do
            if (account == accounts[i]) then -- If the name is matching what we're searching for
                return accountNames[Framework][i] -- Return the index in the correct account list
            end
        end

        ::continue::
    end

    return account
end

-- False when nothing was added: the character isn't found, has no room for cash carried as an item, or the framework refused
---@param player Character | CharacterIdentifier | PlayerId
---@param account string? @cash default
---@param amount number
---@param details string?
---@return boolean added
function Functions.money.add(player, account, amount, details)
    local player = Functions.getPlayerData(player)
    if (not player) then return false end

    if (not account) then account = "cash" end

    account = translateAccount(account)

    -- Hotfix for qbox servers because they don't carry the dirty cash feature??
    if (
        Inventory == "OX"
        and (account == "black_money" or account == "dirty_cash")
    ) then
        -- ESX does not say whether the item was added
        if (not Functions.canCarryItem(player, "black_money", amount)) then return false end

        return Functions.addItem(player, "black_money", amount) == true
    end

    -- Older versions answer nothing
    if (Framework == "ESX") then return player.addAccountMoney(account, amount, details) ~= false end
    if (Framework == "QB") then return player.Functions.AddMoney(account, amount, details) ~= false end
    if (Framework == "QBX") then return exports["qbx_core"]:AddMoney(player.PlayerData.citizenid, account, amount, details) == true end

    -- Kora's optional tax on money can credit less than the amount
    if (Framework == "KORA") then return exports["kora_core"]:addMoney(player.source, account, amount, details) == true end

    return false
end

---@param player Character | CharacterIdentifier | PlayerId
---@param account string? @cash default
---@return number | nil
function Functions.money.get(player, account)
    local player = Functions.getPlayerData(player)
    if (not player) then return end

    if (not account) then account = "cash" end

    account = translateAccount(account)

    -- Hotfix for qbox servers because they don't carry the dirty cash feature??
    if (
        Inventory == "OX"
        and (account == "black_money" or account == "dirty_cash")
    ) then
        local invItem = Functions.getPlayerItem(player, "black_money", false, true)[1]

        return invItem?.amount or 0
    end

    if (Framework == "ESX") then return player.getAccount(account).money end
    if (Framework == "QB" or Framework == "QBX") then return player.PlayerData.money[account] end

    -- Kora's cash can be an item in kora_inventory, which leaves the money table at 0, so it is asked
    if (Framework == "KORA") then return (exports["kora_core"]:getMoney(player.source, account)) end

    return nil
end

-- False when nothing was taken: the character isn't found, can't afford it, or the framework refused
---@param player Character | CharacterIdentifier | PlayerId
---@param account string? @cash default
---@param amount number
---@param details? string
---@return boolean removed
function Functions.money.remove(player, account, amount, details)
    local player = Functions.getPlayerData(player)
    if (not player) then return false end

    -- ESX throws when asked to take nothing
    if (amount == 0) then return true end

    if (not account) then account = "cash" end

    account = translateAccount(account)

    -- Hotfix for qbox servers because they don't carry the dirty cash feature??
    if (
        Inventory == "OX"
        and (account == "black_money" or account == "dirty_cash")
    ) then
        return Functions.removeItem(player, "black_money", amount)
    end

    -- ESX lets an account go below zero and older versions answer nothing, so the balance is checked here
    if (Framework == "ESX") then
        local balance = player.getAccount(account)?.money
        if (not balance or balance < amount) then return false end

        return player.removeAccountMoney(account, amount, details) ~= false
    end

    if (Framework == "QB") then return player.Functions.RemoveMoney(account, amount, details) == true end

    -- qbx_core lets bank go below zero by default, so the balance is checked here
    if (Framework == "QBX") then
        local balance = player.PlayerData.money[account]
        if (not balance or balance < amount) then return false end

        return exports["qbx_core"]:RemoveMoney(player.PlayerData.citizenid, account, amount, details) == true
    end

    -- kora_core lets an account go below zero when its config allows it, so the balance is checked here
    if (Framework == "KORA") then
        local balance = exports["kora_core"]:getMoney(player.source, account)
        if (type(balance) ~= "number" or balance < amount) then return false end

        return exports["kora_core"]:removeMoney(player.source, account, amount, details) == true
    end

    return false
end

-- The accounts this server's framework holds money in, by the names it uses, to pick from in a UI
-- ox_inventory carries dirty money as the black_money item, which is listed when the framework has no account for it
---@return {name: string, label: string}[] accounts @ Sorted by label, the label is the name where the framework has none
function Functions.money.getAccounts()
    local accounts = {}

    if (Framework == "ESX") then
        for name, account in pairs(ESX.GetConfig().Accounts) do
            accounts[#accounts + 1] = {name = name, label = account.label or name}
        end
    elseif (Framework == "QB") then
        -- Qbox's qb-core object holds its config in lowercase
        local money = QB.Config.Money or QB.Config.money
        local moneyTypes = money.MoneyTypes or money.moneyTypes

        for name in pairs(moneyTypes) do
            accounts[#accounts + 1] = {name = name, label = name}
        end
    elseif (Framework == "QBX") then
        -- qbx_core exports no config, but every character holds all of its money types, so a loaded one is read
        local money = nil
        local players = Functions.getPlayers()

        for i = 1, #players do
            local player = Functions.getPlayerData(players[i])
            money = player and player.PlayerData.money
            if (money) then break end
        end

        -- With nobody loaded these are the money types qbx_core ships with
        for name in pairs(money or {cash = 0, bank = 0, crypto = 0}) do
            accounts[#accounts + 1] = {name = name, label = name}
        end
    elseif (Framework == "KORA") then
        -- kora_core exports no config, but every character holds all of its money types, so a loaded one is read
        local money = nil
        local players = Functions.getPlayers()

        for i = 1, #players do
            money = exports["kora_core"]:getPlayerData(players[i], {"money"})
            if (type(money) == "table") then break end
        end

        -- With nobody loaded these are the money types kora_core ships with
        for name in pairs(type(money) == "table" and money or {cash = 0, bank = 0, crypto = 0}) do
            accounts[#accounts + 1] = {name = name, label = name}
        end
    end

    local hasDirtyMoney = false
    for i = 1, #accounts do
        if (accounts[i].name == "black_money" or accounts[i].name == "dirty_cash") then hasDirtyMoney = true end
    end

    if (Inventory == "OX" and not hasDirtyMoney) then
        local item = Functions.getItem("black_money")

        if (item) then accounts[#accounts + 1] = {name = "black_money", label = item.label} end
    end

    table.sort(accounts, function(a, b)
        return a.label < b.label
    end)

    return accounts
end

return Functions.money