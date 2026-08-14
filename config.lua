Config = {}

Config.Debug = false
Config.CurrencySymbol = '£'

-- The airport guide appears for characters that have never selected a path.
Config.AirportNPC = {
    model = `s_m_m_highsec_01`,
    coords = vec4(-1037.63, -2737.74, 20.17, 329.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    interactionDistance = 2.0
}

-- Move this contact to your own hidden location before starting the resource.
Config.HiddenNPC = {
    model = `g_m_m_armboss_01`,
    coords = vec4(1240.12, -3179.55, 7.10, 90.0),
    scenario = 'WORLD_HUMAN_SMOKING',
    interactionDistance = 2.0
}

Config.ChangeCooldownDays = 30
Config.LegalToIllegalPrice = 50000
Config.PaymentAccount = 'bank' -- bank or cash
Config.RobIllegalCash = true   -- takes all cash when an Illegal player asks to become Legal

-- If true, jobs missing from JobAccess remain available to both routes.
-- Set false to make this a strict allow-list.
Config.AllowUnlistedJobs = true

-- Configure each job independently. Garbage is shared; trusted jobs are Legal.
-- Add entries for illegal jobs and set legal = false, illegal = true.
Config.JobAccess = {
    unemployed = { legal = true, illegal = true },
    garbage = { legal = true, illegal = true },
    taxi = { legal = true, illegal = true },
    tow = { legal = true, illegal = true },

    police = { legal = true, illegal = false },
    ambulance = { legal = true, illegal = false },
    ems = { legal = true, illegal = false },
    sheriff = { legal = true, illegal = false },
    doj = { legal = true, illegal = false },
    judge = { legal = true, illegal = false },

    -- Examples:
    -- highnotes = { legal = true, illegal = true },
    -- drugdealer = { legal = false, illegal = true },
    -- carthief = { legal = false, illegal = true }
}

-- Items are awarded once, immediately after the initial route is saved.
-- Item names must exist in ox_inventory/data/items.lua.
Config.RouteItems = {
    legal = {
        { item = 'phone', count = 1 },
        -- { item = 'legal_id_pack', count = 1, metadata = { route = 'legal' } }
    },
    illegal = {
        { item = 'phone', count = 1 },
        -- { item = 'burnerphone', count = 1 },
        -- { item = 'lockpick', count = 1 }
    }
}

Config.Text = {
    airportTarget = 'Speak to the city representative',
    hiddenTarget = 'Speak quietly',
    chooseTitle = 'Choose Your Life Path',
    legalTitle = 'Legal Route',
    legalDescription = 'Access trusted careers such as Police and EMS. You may turn to crime later, but only after 30 days.',
    illegalTitle = 'Illegal Route',
    illegalDescription = 'Access criminal activities and ordinary civilian work. Police, EMS and other trusted careers will be unavailable.',
    alreadyChosen = 'This character has already chosen a life path.',
    chosenLegal = 'You chose the Legal route.',
    chosenIllegal = 'You chose the Illegal route. There is no route back to a trusted life.',
    switchTitle = 'Abandon Your Legal Status?',
    switchWarning = 'This costs £50,000. This change is permanent and there is no going back. Are you absolutely sure?',
    switched = 'Your Legal status has been removed. There is no going back.',
    tooSoon = 'You must remain Legal for another %s day(s) before this contact will help you.',
    cannotAfford = 'You need £50,000 in your bank account.',
    robbed = 'You chose this life. There is no way back. Get out of here.',
    legalDenied = 'This career requires Legal status.',
    routeDenied = 'Your chosen life path cannot access this job.',
    itemWarning = 'Your route was saved, but one or more starter items could not be carried.',
    cancelled = 'You decided to keep your Legal status.'
}
