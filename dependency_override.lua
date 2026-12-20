-- Dependency Override Config
-- Every value can also be set with a convar in server.cfg, which an update never replaces, see "Settings in server.cfg" in the README
-- Use this file to explicitly define which system you use for each category.
-- By default, everything is set to "auto", which means zyke_lib will
-- automatically detect the first available system.
--
-- If you are getting stuck on the dependency loading step, set the
-- appropriate system to the exact resource name you use.
--
-- Options:
--   "auto"             - Automatically detect which system to use (default)
--   "<resource_name>"  - Use a specific resource (will wait for it to start)
--   "none"             - Skip detection entirely, use your framework's built-in system
--
-- NOTE: "none" is only valid for optional systems (interaction, gang, fuel, vehicleKeys, doorlock, death, banking, notification, phone, dispatch, time, status, skills).
-- Setting "none" means the library will fall back to your framework's default behavior.
-- For example, gang = "none" will use QB's built-in gang system.

return {
    ---========================================---
    --- REQUIRED SYSTEMS
    --- These must always be set to a valid resource
    ---========================================---

    -- Your core framework
    -- Options: "auto", "es_extended", "kora_core", "qbx_core", "qb-core"
    -- On a Qbox server "auto" selects "qbx_core", which calls Qbox's own exports
    -- "qb-core" on a Qbox server keeps going through Qbox's QBCore bridge, unless qbx:enablebridge is false
    -- On a Kora server "auto" and "qb-core" both select "kora_core", which calls Kora's own exports
    framework = "auto",

    -- Your inventory system
    -- Options: "auto", "qs-inventory", "ox_inventory", "tgiann-inventory", "codem-inventory", "core_inventory", "one_inventory",
    -- "kora_inventory"
    inventory = "auto",

    -- Your targeting system
    -- Options: "auto", "zyke_target", "kora_target", "ox_target", "qb-target"
    target = "auto",

    ---========================================---
    --- OPTIONAL SYSTEMS
    --- Set to "none" to skip and use your framework's defaults
    ---========================================---

    -- Interaction system, which shows what players can interact with in the world (set to "none" to always use
    -- zyke_target's interaction points)
    -- "auto" uses sleepless_interact when it is started and zyke_target's interaction points otherwise
    -- "target" lists every interaction in the target system above instead
    -- Options: "auto", "none", "target", "sleepless_interact"
    interaction = "auto",

    -- Gang system (set to "none" to use your framework's built-in gangs)
    -- Options: "auto", "none", "pug-gangs"
    gang = "auto",

    -- Fuel system (set to "none" if you don't need fuel management)
    -- Options: "auto", "none", "ox_fuel", "kora_fuel", "LegacyFuel", "cdn-fuel", "lc_fuel", "rcore_fuel", "Renewed-Fuel", "lyre_fuel",
    -- "ps-fuel", "qb-fuel", "qs-fuelstations", "BigDaddy-Fuel", "esx-sna-fuel", "ti_fuel"
    fuel = "auto",

    -- Vehicle key system
    -- Options: "auto", "none", "zyke_vehiclekeys", "jg-vehiclekeys", "MrNewbVehicleKeys", "vehicles_keys", "mk_vehiclekeys",
    -- "t1ger_keys", "kora_vehiclekeys", "qb-vehiclekeys", "qbx_vehiclekeys", "qs-vehiclekeys", "wasabi_carlock",
    -- "Renewed-Vehiclekeys", "mVehicle", "cd_garage", "okokGarage"
    -- mVehicle, cd_garage and okokGarage are only used when no dedicated key resource runs, and their own keys have to be enabled
    vehicleKeys = "auto",

    -- Door lock system, used by resources that lock their doors to a job (set to "none" to add doors yourself)
    -- qb-doorlock can't take doors from another resource, resources ship a config file for it instead
    -- Options: "auto", "none", "ox_doorlock", "rcore_doorlock", "kora_doorlock", "qb-doorlock"
    doorlock = "auto",

    -- Death check system (set to "none" to use your framework's built-in death checks)
    -- Also read for injuries, deaths and revives, which the framework's own ambulance resources answer too
    -- Options: "auto", "none", "sky_ambulancejob", "wasabi_ambulance_v2", "wasabi_ambulance", "osp_ambulance", "p_ambulancejob",
    -- "qbx_medical", "kora_ambulance", "qb-ambulancejob", "esx_death", "esx_ambulancejob"
    death = "auto",

    -- HUD system (set to "none" if you don't use a HUD resource)
    -- Options: "auto", "none", "jg-hud", "esx_hud", "wais-hudv6", "0r-hud-v3", "17mov_Hud",
    -- "izzy-hudv6", "vms_hud", "rhud", "envi-hud", "cx-hud", "tgiann-lumihud", "izzy-hudv7",
    -- "hex_4_hud", "minimal-hud", "izzy-hudv5", "tgg-hud", "sync-hud", "hex_hud_prem", "bablo-hud", "kora_hud"
    hud = "auto",

    -- Banking system (set to "none" if you don't use society banking)
    -- Options: "auto", "none", "tgg-banking", "Renewed-Banking", "RxBanking", "okokBanking", "bablo-banking", "sky_banking", "kartik-banking", "lation_banking",
    -- "kora_banking"
    banking = "auto",

    -- Notification system (set to "none" to use your framework's built-in notifications)
    -- Options: "auto", "none", "wasabi_notify", "okokNotify", "brutal_notify", "t-notify", "pNotify", "mythic_notify",
    -- "ox_lib", "lation_ui", "wasabi_uikit"
    notification = "auto",

    -- Phone system, used for phone numbers and texts (set to "none" to only use your framework's phone numbers)
    -- Phones are never waited for, the library follows them as they start & stop
    -- Options: "auto", "none", "kora_phone", "sd-phone", "lb-phone", "yseries", "okokPhone", "roadphone", "gksphone",
    -- "qs-smartphone-pro", "qs-smartphone", "high-phone", "17mov_Phone", "npwd"
    phone = "auto",

    -- Dispatch system, used for police alerts (set to "none" to send them as a notification & a map blip instead)
    -- Dispatches are never waited for, the library follows them as they start & stop
    -- Options: "auto", "none", "cd_dispatch3d", "ps-dispatch", "cd_dispatch", "qs-dispatch", "rcore_dispatch",
    -- "core_dispatch", "tk_dispatch", "codem-dispatchv2", "fd_dispatch", "linden_outlawalert", "kora_dispatch",
    -- "origen_police", "redutzu-mdt", "wasabi_mdt", "p_mdt", "bub-mdt", "lb-tablet"
    dispatch = "auto",

    -- Progressbar system
    -- Options: "auto", "zyke_lib", "ox_lib", "lation_ui", "wasabi_uikit"
    -- Defaults to zyke_lib. You must explicitly set "ox_lib", "lation_ui" or "wasabi_uikit" here if you want to use their progressbars.
    -- wasabi_uikit has no per-call cancel setting, so its cancel key can stop progressbars that should not be cancellable.
    progressbar = "auto",

    -- Billing system, for bills and fines a player pays later (set to "none" to charge the bank at once)
    -- Options: "auto", "none", "okokBilling", "lation_banking", "esx_billing"
    billing = "auto",

    -- Jail system, for sentences handed out by other resources (set to "none" if you don't run one)
    -- Options: "auto", "none", "qb-prison", "rcore_prison", "esx_jail"
    jail = "auto",

    -- Vehicle mileage system (set to "none" if you don't track mileage)
    -- Options: "auto", "none", "jg-vehiclemileage", "zyke_garages", "zyke_mechanic", "jim-mechanic"
    mileage = "auto",

    -- Appearance system, which keeps each character's saved clothes, used to put them back on after a work outfit
    -- (set to "none" if you don't run one, work outfits then stay on until the player changes)
    -- Options: "auto", "none", "onex-creation", "illenium-appearance", "rcore_clothing", "kora_clothing", "qb-clothing", "esx_skin"
    appearance = "auto",

    -- Time sync system, which keeps the server's clock, read for the time of day on the server
    -- (set to "none" if you don't run one, resources then fall back to a player's own clock)
    -- Options: "auto", "none", "cd_easytime", "kora_weathersync", "qb-weathersync", "av_weather"
    time = "auto",

    -- Status system, which keeps needs such as hunger, thirst, stress and drunk, read on the server
    -- (set to "none" to read hunger, thirst and stress from QBCore's, Qbox's or Kora's player metadata, ESX has none of its own)
    -- Options: "auto", "none", "zyke_status", "esx_status"
    status = "auto",

    -- Skills system, which keeps players' XP and levels in skills such as lockpicking, read and changed by resources
    -- that reward XP or need a level (set to "none" if you don't run one, levels then never hold anything back)
    -- Options: "auto", "none", "pickle_xp", "evolent_skills", "OT_skills", "kora_skills", "devhub_skillTree"
    skills = "auto",
}