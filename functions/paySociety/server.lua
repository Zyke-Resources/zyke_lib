---@param name string
---@param amount number
---@param reason? string @ Shown on the account's statement, where the banking system keeps one
---@return boolean @success
function Functions.paySociety(name, amount, reason)
    return Functions.society.add(name, amount, reason)
end

return Functions.paySociety