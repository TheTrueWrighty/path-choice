local DAY_SECONDS = 86400

local function getPlayer(source)
    return exports.qbx_core:GetPlayer(source)
end

local function getCitizenId(player)
    return player and player.PlayerData and player.PlayerData.citizenid
end

local function getState(citizenid)
    return MySQL.single.await([[
        SELECT life_path, selected_at, next_change_at, permanently_illegal
        FROM sprtn_lifepaths WHERE citizenid = ?
    ]], { citizenid })
end

local function audit(citizenid, oldPath, newPath, action, amount)
    MySQL.insert.await([[
        INSERT INTO sprtn_lifepath_history (citizenid, old_path, new_path, action, amount)
        VALUES (?, ?, ?, ?, ?)
    ]], { citizenid, oldPath, newPath, action, amount or 0 })
end

local function giveRouteItems(source, path)
    local failed = {}
    for _, reward in ipairs(Config.RouteItems[path] or {}) do
        local count = math.max(1, tonumber(reward.count) or 1)
        local success = exports.ox_inventory:AddItem(source, reward.item, count, reward.metadata)
        if not success then failed[#failed + 1] = reward.item end
    end
    return failed
end

local function moneyAmount(player, account)
    if player.Functions and player.Functions.GetMoney then
        return player.Functions.GetMoney(account) or 0
    end
    return (player.PlayerData.money and player.PlayerData.money[account]) or 0
end

local function removeMoney(player, account, amount, reason)
    if not player.Functions or not player.Functions.RemoveMoney then return false end
    return player.Functions.RemoveMoney(account, amount, reason) == true
end

lib.callback.register('sprtn_lifepath:server:getState', function(source)
    local player = getPlayer(source)
    local citizenid = getCitizenId(player)
    if not citizenid then return nil end
    local row = getState(citizenid)
    if not row then return { path = nil } end

    local now = os.time()
    local nextChange = row.next_change_at and tonumber(row.next_change_at) or 0
    return {
        path = row.life_path,
        permanentlyIllegal = row.permanently_illegal == 1,
        canChange = row.life_path == 'legal' and now >= nextChange,
        daysRemaining = math.max(0, math.ceil((nextChange - now) / DAY_SECONDS))
    }
end)

lib.callback.register('sprtn_lifepath:server:choose', function(source, path)
    if path ~= 'legal' and path ~= 'illegal' then return { ok = false, message = 'Invalid path.' } end
    local player = getPlayer(source)
    local citizenid = getCitizenId(player)
    if not citizenid then return { ok = false, message = 'Character not loaded.' } end
    if getState(citizenid) then return { ok = false, message = Config.Text.alreadyChosen } end

    local now = os.time()
    local nextChange = path == 'legal' and (now + Config.ChangeCooldownDays * DAY_SECONDS) or nil
    local inserted = MySQL.insert.await([[
        INSERT IGNORE INTO sprtn_lifepaths
            (citizenid, life_path, selected_at, next_change_at, permanently_illegal)
        VALUES (?, ?, ?, ?, ?)
    ]], { citizenid, path, now, nextChange, path == 'illegal' and 1 or 0 })

    if not inserted then return { ok = false, message = Config.Text.alreadyChosen } end
    audit(citizenid, nil, path, 'initial_choice', 0)
    local failedItems = giveRouteItems(source, path)
    return {
        ok = true,
        path = path,
        itemWarning = #failedItems > 0 and Config.Text.itemWarning or nil,
        failedItems = failedItems
    }
end)

lib.callback.register('sprtn_lifepath:server:becomeIllegal', function(source)
    local player = getPlayer(source)
    local citizenid = getCitizenId(player)
    if not citizenid then return { ok = false, message = 'Character not loaded.' } end
    local row = getState(citizenid)
    if not row or row.life_path ~= 'legal' then return { ok = false, message = 'You are not eligible.' } end
    if os.time() < tonumber(row.next_change_at or 0) then
        local days = math.ceil((tonumber(row.next_change_at) - os.time()) / DAY_SECONDS)
        return { ok = false, message = Config.Text.tooSoon:format(days) }
    end
    if moneyAmount(player, Config.PaymentAccount) < Config.LegalToIllegalPrice then
        return { ok = false, message = Config.Text.cannotAfford }
    end
    if not removeMoney(player, Config.PaymentAccount, Config.LegalToIllegalPrice, 'lifepath-legal-to-illegal') then
        return { ok = false, message = 'Payment failed.' }
    end

    local changed = MySQL.update.await([[
        UPDATE sprtn_lifepaths
        SET life_path = 'illegal', permanently_illegal = 1, changed_at = UNIX_TIMESTAMP()
        WHERE citizenid = ? AND life_path = 'legal' AND next_change_at <= UNIX_TIMESTAMP()
    ]], { citizenid })

    if changed ~= 1 then
        -- A race/repeated request must not charge the player.
        if player.Functions and player.Functions.AddMoney then
            player.Functions.AddMoney(Config.PaymentAccount, Config.LegalToIllegalPrice, 'lifepath-payment-refund')
        end
        return { ok = false, message = 'Your status could not be changed.' }
    end

    audit(citizenid, 'legal', 'illegal', 'paid_conversion', Config.LegalToIllegalPrice)
    return { ok = true, message = Config.Text.switched }
end)

lib.callback.register('sprtn_lifepath:server:illegalAskedForLegal', function(source)
    local player = getPlayer(source)
    local citizenid = getCitizenId(player)
    if not citizenid then return { ok = false, message = Config.Text.robbed } end
    local row = getState(citizenid)
    if not row or row.life_path ~= 'illegal' then return { ok = false, message = 'The contact ignores you.' } end

    local stolen = 0
    if Config.RobIllegalCash then
        stolen = moneyAmount(player, 'cash')
        if stolen > 0 then removeMoney(player, 'cash', stolen, 'lifepath-contact-robbery') end
    end
    audit(citizenid, 'illegal', 'illegal', 'robbed_for_requesting_legal', stolen)
    return { ok = false, message = Config.Text.robbed, stolen = stolen }
end)

local function pathForCitizen(citizenid)
    local row = getState(citizenid)
    return row and row.life_path or nil
end

exports('GetPath', function(sourceOrCitizenId)
    local citizenid = sourceOrCitizenId
    if type(sourceOrCitizenId) == 'number' then
        citizenid = getCitizenId(getPlayer(sourceOrCitizenId))
    end
    return citizenid and pathForCitizen(citizenid) or nil
end)

exports('IsLegal', function(sourceOrCitizenId)
    return exports[GetCurrentResourceName()]:GetPath(sourceOrCitizenId) == 'legal'
end)

exports('IsIllegal', function(sourceOrCitizenId)
    return exports[GetCurrentResourceName()]:GetPath(sourceOrCitizenId) == 'illegal'
end)

exports('CanAccessJob', function(sourceOrCitizenId, jobName)
    local rule = Config.JobAccess[jobName]
    if not rule then return Config.AllowUnlistedJobs end
    local path = exports[GetCurrentResourceName()]:GetPath(sourceOrCitizenId)
    return path ~= nil and rule[path] == true
end)

lib.callback.register('sprtn_lifepath:server:canAccessJob', function(source, jobName)
    return exports[GetCurrentResourceName()]:CanAccessJob(source, jobName)
end)

RegisterCommand('resetlifepath', function(source, args)
    if source ~= 0 and not IsPlayerAceAllowed(source, 'sprtn.lifepath.admin') then return end
    local citizenid = args[1]
    if not citizenid then
        if source ~= 0 then TriggerClientEvent('ox_lib:notify', source, { type = 'error', description = 'Usage: /resetlifepath citizenid' }) end
        return
    end
    local old = pathForCitizen(citizenid)
    MySQL.query.await('DELETE FROM sprtn_lifepaths WHERE citizenid = ?', { citizenid })
    audit(citizenid, old, nil, 'admin_reset', 0)
    if source ~= 0 then TriggerClientEvent('ox_lib:notify', source, { type = 'success', description = 'Life path reset for ' .. citizenid }) end
end, false)
