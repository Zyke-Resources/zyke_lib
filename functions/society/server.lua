Functions.society = {}

-- Exports only answer to the resource's own name, so a banking resource that provides qb-banking is called by its name
---@return string resourceName
local function getQbBankingResource()
    local provider = nil

    for i = 0, GetNumResources() - 1 do
        local resourceName = GetResourceByFindIndex(i)
        local isStarted = resourceName and GetResourceState(resourceName) == "started"

        if (isStarted and resourceName == "qb-banking") then return resourceName end

        if (isStarted and not provider) then
            for j = 0, GetNumResourceMetadata(resourceName, "provide") - 1 do
                if (GetResourceMetadata(resourceName, "provide", j) == "qb-banking") then provider = resourceName end
            end
        end
    end

    return provider or "qb-banking"
end

-- Milliseconds, for an esx_addonaccount that is running but not ready to answer
local esxAnswerTimeout = 5000

-- Hands use the society's shared account and answers what it returns. Nil for a society that does not exist, and when
-- nothing on the server answers the event
---@param name string @ Society account name
---@param use fun(account: table): any
---@return any result
local function withEsxAccount(name, use)
    local answer = promise.new()
    local isWaiting = true

    TriggerEvent("esx_addonaccount:getSharedAccount", name, function(account)
        -- An answer after the wait ended would move money the caller was told did not move
        if (not isWaiting) then return end

        isWaiting = false

        answer:resolve(account and use(account))
    end)

    -- Another resource may answer the event in its place, which has happened by now
    if (isWaiting and GetResourceState("esx_addonaccount") ~= "started") then
        isWaiting = false

        return nil
    end

    SetTimeout(esxAnswerTimeout, function()
        isWaiting = false

        answer:resolve(nil)
    end)

    return Citizen.Await(answer)
end

---@param name string @ Society account name
---@return number? balance
function Functions.society.get(name)
    if (type(name) ~= "string" or name == "") then return nil end

    if (BankingSystem == "TGG_BANKING") then
        return exports["tgg-banking"]:GetSocietyAccountMoney(name)
    elseif (BankingSystem == "RENEWED_BANKING") then
        return exports["Renewed-Banking"]:getAccountMoney(name)
    elseif (BankingSystem == "RX_BANKING") then
        local account = exports["RxBanking"]:GetSocietyAccount(name)

        return account and account.balance
    elseif (BankingSystem == "OKOK_BANKING") then
        return exports["okokBanking"]:GetAccount(name)
    elseif (BankingSystem == "BABLO_BANKING") then
        return exports["bablo-banking"]:GetSocietyBalance(name)
    elseif (BankingSystem == "SKY_BANKING") then
        return exports["sky_base"]:getJobBalance(name)
    elseif (BankingSystem == "KARTIK_BANKING") then
        return exports["kartik-banking"]:GetAccountMoney(name)
    elseif (BankingSystem == "LATION_BANKING") then
        return exports["lation_banking"]:GetAccountBalance(name)
    elseif (BankingSystem == "KORA_BANKING") then
        -- Its GetAccountBalance reads 0 for a missing account too
        local account = exports["kora_banking"]:GetAccount(name)

        return account and tonumber(account.account_balance)
    end

    -- QBCore and Qbox keep no society accounts themselves, qb-banking or a resource that provides it does
    -- Kora keeps none either, kora_banking holds them and is found by its own name, so without it there are none
    if (Framework == "QB" or Framework == "QBX") then
        return exports[getQbBankingResource()]:GetAccountBalance(name)
    end

    if (Framework == "ESX") then
        return withEsxAccount(name, function(account) return account.money end)
    end

    return nil
end

---@param name string @ Society account name
---@param amount number @ Amount to add
---@param reason? string @ Shown on the account's statement, where the banking system keeps one
---@return boolean success
function Functions.society.add(name, amount, reason)
    if (type(name) ~= "string" or name == "") then return false end

    amount = math.floor(tonumber(amount) or 0)
    if (amount <= 0) then return false end

    if (BankingSystem == "TGG_BANKING") then
        return exports["tgg-banking"]:AddSocietyMoney(name, amount)
    elseif (BankingSystem == "RENEWED_BANKING") then
        return exports["Renewed-Banking"]:addAccountMoney(name, amount) ~= false
    elseif (BankingSystem == "RX_BANKING") then
        return exports["RxBanking"]:AddSocietyMoney(name, amount, reason or "payment", nil, nil) ~= false
    elseif (BankingSystem == "OKOK_BANKING") then
        return exports["okokBanking"]:AddMoney(name, amount) ~= false
    elseif (BankingSystem == "BABLO_BANKING") then
        local result = exports["bablo-banking"]:AddSocietyMoney(name, amount)

        return result and result.success == true
    elseif (BankingSystem == "SKY_BANKING") then
        return exports["sky_base"]:addJobBalance(name, amount) ~= false
    elseif (BankingSystem == "KARTIK_BANKING") then
        return exports["kartik-banking"]:AddAccountMoney(name, amount) ~= false
    elseif (BankingSystem == "LATION_BANKING") then
        return exports["lation_banking"]:AddAccountMoney(name, amount, nil) ~= false
    elseif (BankingSystem == "KORA_BANKING") then
        return exports["kora_banking"]:AddMoney(name, amount) == true
    end

    if (Framework == "QB" or Framework == "QBX") then
        return exports[getQbBankingResource()]:AddMoney(name, amount, reason) ~= false
    end

    if (Framework == "ESX") then
        return withEsxAccount(name, function(account)
            account.addMoney(amount)

            return true
        end) == true
    end

    return false
end

---@param name string @ Society account name
---@param amount number @ Amount to remove
---@param reason? string @ Shown on the account's statement, where the banking system keeps one
---@return boolean success
function Functions.society.remove(name, amount, reason)
    if (type(name) ~= "string" or name == "") then return false end

    amount = math.floor(tonumber(amount) or 0)
    if (amount <= 0) then return false end

    if (BankingSystem == "TGG_BANKING") then
        return exports["tgg-banking"]:RemoveSocietyMoney(name, amount)
    elseif (BankingSystem == "RENEWED_BANKING") then
        return exports["Renewed-Banking"]:removeAccountMoney(name, amount) ~= false
    elseif (BankingSystem == "RX_BANKING") then
        return exports["RxBanking"]:RemoveSocietyMoney(name, amount, reason or "payment", nil, nil) ~= false
    elseif (BankingSystem == "OKOK_BANKING") then
        return exports["okokBanking"]:RemoveMoney(name, amount) ~= false
    elseif (BankingSystem == "BABLO_BANKING") then
        local result = exports["bablo-banking"]:RemoveSocietyMoney(name, amount)

        return result and result.success == true
    elseif (BankingSystem == "SKY_BANKING") then
        return exports["sky_base"]:removeJobBalance(name, amount) == true
    elseif (BankingSystem == "KARTIK_BANKING") then
        return exports["kartik-banking"]:RemoveAccountMoney(name, amount) ~= false
    elseif (BankingSystem == "LATION_BANKING") then
        return exports["lation_banking"]:RemoveAccountMoney(name, amount, nil) ~= false
    elseif (BankingSystem == "KORA_BANKING") then
        -- Refuses to go below zero
        return exports["kora_banking"]:RemoveMoney(name, amount) == true
    end

    if (Framework == "QB" or Framework == "QBX") then
        return exports[getQbBankingResource()]:RemoveMoney(name, amount, reason) ~= false
    end

    if (Framework == "ESX") then
        return withEsxAccount(name, function(account)
            if (not account.money or account.money < amount) then return false end

            account.removeMoney(amount)

            return true
        end) == true
    end

    return false
end

-- Makes the society account when it is missing, where the banking system can make one. The others only report
-- whether it exists
---@param name string @ Society account name
---@param label string @ Shown in the banking system
---@return boolean exists
---@return boolean created @ This call made the account, false where the banking system does not tell
function Functions.society.ensure(name, label)
    if (type(name) ~= "string" or name == "") then return false, false end

    if (BankingSystem == "TGG_BANKING") then
        -- Returns the account as it is when it already exists
        local result = exports["tgg-banking"]:CreateBusinessAccount(name, 0, label)

        return result ~= nil and (result.success == true or result.account ~= nil), false
    elseif (BankingSystem == "RENEWED_BANKING") then
        -- CreateJobAccount only checks its cache, which it fills from the database a moment after it starts, so
        -- during boot it inserts an account that already exists and errors on the duplicate key
        if (MySQL.scalar.await("SELECT 1 FROM `bank_accounts_new` WHERE `id` = ?", {name})) then return true, false end

        -- It raises on a new account although it writes the row, and then drops the account until its next start
        local called, account = pcall(function()
            return exports["Renewed-Banking"]:CreateJobAccount({name = name, label = label}, 0)
        end)
        local created = called and account ~= nil

        return created, created
    elseif (BankingSystem == "KORA_BANKING") then
        if (exports["kora_banking"]:GetAccount(name)) then return true, false end

        -- It has no account labels, and makes the accounts of every job and gang itself when it starts
        local created = exports["kora_banking"]:CreateJobAccount(name, 0) ~= false

        return created, created
    elseif (BankingSystem) then
        local balance = Functions.society.get(name)

        return type(balance) == "number", false
    end

    if (Framework == "QB" or Framework == "QBX") then
        -- CreateJobAccount doesn't check for an existing account
        if (MySQL.scalar.await("SELECT 1 FROM `bank_accounts` WHERE `account_name` = ?", {name})) then return true, false end

        local created = exports[getQbBankingResource()]:CreateJobAccount(name, 0) ~= nil

        return created, created
    end

    if (Framework == "ESX") then
        if (withEsxAccount(name, function() return true end)) then return true, false end

        -- AddSharedAccount came with later esx_addonaccount versions
        local called, account = pcall(function()
            return exports["esx_addonaccount"]:AddSharedAccount({name = name, label = label}, 0)
        end)
        local created = called and account ~= nil

        return created, created
    end

    return false, false
end

-- esx_society keeps a job's shared account as society_<job>, QBCore and Qbox banking use the job name
---@param job string
---@return string account
function Functions.society.getAccountName(job)
    if (Framework == "ESX" and job:sub(1, 8) ~= "society_") then return "society_" .. job end

    return job
end

return Functions.society