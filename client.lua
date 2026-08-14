local airportPed, hiddenPed

local function notify(description, type)
    lib.notify({
        title = 'Life Path',
        description = description,
        type = type or 'inform'
    })
end

local function loadModel(model)
    if not IsModelInCdimage(model) then return false end
    RequestModel(model)
    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(50) end
    return HasModelLoaded(model)
end

local function createNPC(settings)
    if not loadModel(settings.model) then return nil end
    local ped = CreatePed(0, settings.model, settings.coords.x, settings.coords.y, settings.coords.z - 1.0,
        settings.coords.w, false, false)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    if settings.scenario then TaskStartScenarioInPlace(ped, settings.scenario, 0, true) end
    SetModelAsNoLongerNeeded(settings.model)
    return ped
end

local function choosePath(path)
    local label = path == 'legal' and Config.Text.legalTitle or Config.Text.illegalTitle
    local warning = path == 'legal'
        and 'Choose the Legal route for trusted city careers?'
        or 'Choose the Illegal route? You will never be eligible for trusted careers such as Police or EMS.'

    local response = lib.alertDialog({
        header = label,
        content = warning,
        centered = true,
        cancel = true,
        labels = { confirm = 'Choose route', cancel = 'Go back' }
    })
    if response ~= 'confirm' then return end

    local result = lib.callback.await('sprtn_lifepath:server:choose', false, path)
    if result and result.ok then
        notify(path == 'legal' and Config.Text.chosenLegal or Config.Text.chosenIllegal, 'success')
        if result.itemWarning then notify(result.itemWarning, 'warning') end
    else
        notify(result and result.message or 'Unable to save your choice.', 'error')
    end
end

local function openAirportMenu()
    local state = lib.callback.await('sprtn_lifepath:server:getState', false)
    if state and state.path then
        return notify(Config.Text.alreadyChosen, 'error')
    end

    lib.registerContext({
        id = 'sprtn_lifepath_choice',
        title = Config.Text.chooseTitle,
        options = {
            {
                title = Config.Text.legalTitle,
                description = Config.Text.legalDescription,
                icon = 'scale-balanced',
                onSelect = function() choosePath('legal') end
            },
            {
                title = Config.Text.illegalTitle,
                description = Config.Text.illegalDescription,
                icon = 'user-secret',
                iconColor = '#d14b4b',
                onSelect = function() choosePath('illegal') end
            }
        }
    })
    lib.showContext('sprtn_lifepath_choice')
end

local function useHiddenContact()
    local state = lib.callback.await('sprtn_lifepath:server:getState', false)
    if not state or not state.path then return notify('Choose a route at the airport first.', 'error') end

    if state.path == 'illegal' then
        local result = lib.callback.await('sprtn_lifepath:server:illegalAskedForLegal', false)
        return notify(result and result.message or Config.Text.robbed, 'error')
    end

    if not state.canChange then
        return notify(Config.Text.tooSoon:format(state.daysRemaining or Config.ChangeCooldownDays), 'error')
    end

    local response = lib.alertDialog({
        header = Config.Text.switchTitle,
        content = Config.Text.switchWarning,
        centered = true,
        cancel = true,
        labels = { confirm = 'Yes, remove it permanently', cancel = 'No, keep Legal status' }
    })
    if response ~= 'confirm' then return notify(Config.Text.cancelled) end

    local typed = lib.inputDialog('Final Confirmation', {
        {
            type = 'input',
            label = 'Type NO GOING BACK to confirm',
            required = true
        }
    })
    if not typed or string.upper(typed[1] or '') ~= 'NO GOING BACK' then
        return notify(Config.Text.cancelled)
    end

    local result = lib.callback.await('sprtn_lifepath:server:becomeIllegal', false)
    notify(result and result.message or 'The contact refused.', result and result.ok and 'success' or 'error')
end

CreateThread(function()
    airportPed = createNPC(Config.AirportNPC)
    hiddenPed = createNPC(Config.HiddenNPC)

    if airportPed then
        exports.ox_target:addLocalEntity(airportPed, {{
            name = 'sprtn_lifepath_airport',
            icon = 'fa-solid fa-passport',
            label = Config.Text.airportTarget,
            distance = Config.AirportNPC.interactionDistance,
            onSelect = openAirportMenu
        }})
    end

    if hiddenPed then
        exports.ox_target:addLocalEntity(hiddenPed, {{
            name = 'sprtn_lifepath_hidden',
            icon = 'fa-solid fa-user-secret',
            label = Config.Text.hiddenTarget,
            distance = Config.HiddenNPC.interactionDistance,
            onSelect = useHiddenContact
        }})
    end
end)

RegisterNetEvent('sprtn_lifepath:client:openChoice', openAirportMenu)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if airportPed and DoesEntityExist(airportPed) then DeleteEntity(airportPed) end
    if hiddenPed and DoesEntityExist(hiddenPed) then DeleteEntity(hiddenPed) end
end)
