TMC_PillPress = TMC_PillPress or {}

TMC_PillPress.Config = {
    Press = {
        prop = 'bkr_prop_coke_press_01b',
        fallbackProps = {
            'bkr_prop_coke_press_01aa',
            'prop_tool_bench02'
        },
        distance = 1.8,
        craftTime = 1800000, -- default craft time (ms) = 30 min, recipes scale this with craftTimeMult
        craftTimeVariance = 0.2, -- +/- 20% random variance rolled per-craft, so it's never the exact same time twice
        placeDistance = 1.2,
        abandonedDays = 21, -- presses untouched (no place/repair/damage) for this many days get auto-cleaned, but only if the owner is currently offline
        cleanupIntervalHours = 6 -- how often the server checks for abandoned presses to clean up
    },
    CraftAmount = 10, -- default batch size, recipes can override with batchSize
    AdminCommand = 'pilladmin',
    AdminGroups = { 'admin', 'superadmin', 'god' },

    Durability = {
        maxCondition = 100,
        lossPerCraft = { min = 3, max = 8 },     -- condition lost per craft (random in range)
        slowThreshold = 50,                      -- below this: crafting takes longer
        slowMultiplier = 1.75,                   -- craft time multiplier when below slowThreshold
        failThreshold = 25,                      -- below this: chance of failed batch
        failChance = 30,                         -- % chance of failed batch when below failThreshold
        breakAtZero = true,                      -- press breaks (destroyed) at 0 condition
        repairAmount = { min = 25, max = 50 }    -- condition restored by a repair kit
    },

    Quality = {
        -- weight = roll chance, effectMult scales heal/armor/speed bonus, durationMult scales effect duration
        { name = 'Poor',     weight = 20, effectMult = 0.6, durationMult = 0.6, purity = { 40, 60 } },
        { name = 'Standard', weight = 50, effectMult = 1.0, durationMult = 1.0, purity = { 60, 80 } },
        { name = 'High',     weight = 22, effectMult = 1.2, durationMult = 1.15, purity = { 80, 92 } },
        { name = 'Premium',  weight = 8,  effectMult = 1.4, durationMult = 1.35, purity = { 92, 100 } }
    },

    Calibration = {
        enabled = true,
        -- how far (in %) each setting can be off target before penalties apply
        goodTolerance = 8,    -- within this = calibration bonus (better quality odds)
        okTolerance = 18,     -- within this = normal
        -- worse than okTolerance = bad calibration: wasted ingredients / low quality / press damage
        badQualityPenalty = 1,     -- shifts quality roll down this many tiers
        badPressDamage = { min = 5, max = 12 },
        badFailChance = 25         -- % chance the batch fails outright on bad calibration
    },

    Production = {
        -- visual/audio feedback while the press runs, scaled by calibration grade
        startAnimMs = 6000, -- how long the player is locked in place / animated before they're free to walk away
        uiDistance = 3.0, -- how close a player must be to the press to see the status overlay
        stages = {
            prepare = 0.15,   -- share of craft time spent 'Preparing'
            calibrate = 0.15, -- share spent 'Calibrating'
            press = 0.55,     -- share spent 'Pressing Batch'
            finalize = 0.15   -- share spent 'Finalizing'
        },
        pressStroke = {
            -- procedural ram stroke during the 'Pressing Batch' stage - the whole press
            -- plunges down and rises back up on a loop, scaled by calibration grade
            amplitude = { good = 0.15, ok = 0.25, bad = 0.4 }, -- how far down it plunges (game units)
            cycleMs = { good = 900, ok = 650, bad = 450 }      -- time for one full down-and-up stroke
        },
        shake = { good = 0.05, ok = 0.12, bad = 0.28 },          -- ambient cam shake while pressing
        clunkInterval = { good = 0, ok = 4500, bad = 1800 },     -- ms between mechanical clunks (0 = none)
        soundDistance = 10.0, -- how close a player must be to actually hear the clunk (HUD sounds ignore real 3D falloff)
        dustInterval = { good = 1400, ok = 1000, bad = 600 },    -- ms between dust puffs
        dustScale = { good = 0.35, ok = 0.55, bad = 0.9 },
        dustBaseScale = 0.35,                                      -- base scale multiplier for powder puffs
        soundSet = 'HUD_FRONTEND_DEFAULT_SOUNDSET',
        clunkSound = 'CANCEL',         -- heavier clunk on bad/ok calibration
        successSound = 'PICK_UP',      -- batch complete
        failSound = 'NO',              -- batch failure / jam
        particleAsset = 'core',
        particleEffect = 'ent_dst_gen_dust',       -- powder / dust puffs
        smokeEffect = 'ent_amb_smoke_foundry',     -- ambient press smoke (also used on failure, bigger burst)
        smokeInterval = { good = 3500, ok = 2500, bad = 1500 }, -- ms between ambient smoke puffs while pressing
        smokeScale = { good = 0.25, ok = 0.4, bad = 0.65 },     -- ambient smoke puff scale while pressing
        sparkEffect = 'ent_brk_sparking_wires'     -- failure sparks
    },

    SmokeAlert = {
        -- while a batch is cooking, the press smokes and can draw police attention at random intervals
        enabled = true,
        minInterval = 180000,  -- 3 min - shortest wait before the next check
        maxInterval = 420000,  -- 7 min - longest wait before the next check
        chance = 20,           -- % chance a check actually results in a police call
        jobType = 'police',
        urgency = 2,
        title = 'Suspicious Smoke',
        description = 'Thick chemical smoke and a strong odor have been reported coming from this location.',
        limits = { 'Suspicious Activity' }
    },

    FailOutcomes = {
        -- when a batch fails, one of these is rolled (weights)
        { name = 'jam',          weight = 50, recoverPct = 60, damage = 8,
          message = 'PRESSURE ERROR - The pill press jammed. Some ingredients recovered.' },
        { name = 'contaminated', weight = 30, recoverPct = 0,  damage = 4,
          message = 'CONTAMINATED BATCH - The whole batch had to be scrapped.' },
        { name = 'burnout',      weight = 20, recoverPct = 30, damage = 15,
          message = 'OVERHEAT - The press overheated and damaged itself.' }
    },

    Tolerance = {
        enabled = true,
        window = 300,          -- seconds - pill uses within this window stack tolerance
        overdoseAt = 3,        -- pills within the window to trigger overdose effects
        blackoutAt = 4,        -- pills within the window to trigger blackout
        blackoutTime = 15000   -- ms unconscious
    },

    Interactions = {
        -- effects applied when two pill families are active within the tolerance window
        -- families: opioid (fetty/perc/roxie/blue), benzo (xanx/bars), stim (molly)
        ['stim+benzo']   = { label = 'Euphoric sedation', shake = 0.6, extraDamage = 0 },
        ['opioid+benzo'] = { label = 'Heavy sedation',    shake = 0.9, extraDamage = 25 },
        ['opioid+stim']  = { label = 'Speedball',         shake = 0.7, extraDamage = 10 },
        ['stim+stim']    = { label = 'Diminishing high',  shake = 0.4, extraDamage = 0 }
    },

    PillFamilies = {
        fetty_pill = 'opioid',
        perc10_pill = 'opioid',
        perc15_pill = 'opioid',
        perc30_pill = 'opioid',
        blue_pill = 'opioid',
        roxie_pill = 'opioid',
        mollyx_pill = 'stim',
        xanx_pill = 'benzo',
        white_bar = 'benzo',
        yellow_bar = 'benzo'
    }
}

TMC_PillPress.Recipes = {
    fentanyl = {
        label = 'Fetty Pills',
        item = 'fetty_pill',
        recipe = { fentanyl_powder = 5, binder = 5, blue_capsule = 5 },
        batchSize = 10, craftTimeMult = 1.2, -- slowest opioid press, longer than average
        calibration = { pressure = 85, temperature = 60, compression = 90 },
        fx = { shakeMult = 1.3, dustMult = 1.2 } -- heavy opioid pressing
    },
    molly = {
        label = 'Mollyx Pills',
        item = 'mollyx_pill',
        recipe = { mdma_powder = 5, binder = 5, blue_capsule = 5 },
        batchSize = 10, craftTimeMult = 1.0,
        calibration = { pressure = 70, temperature = 75, compression = 80 },
        fx = { shakeMult = 1.0, dustMult = 1.1 } -- fast, energetic cycle
    },
    xanax = {
        label = 'Xanx Pills',
        item = 'xanx_pill',
        recipe = { alprazolam = 5, binder = 5, white_capsule = 5 },
        batchSize = 10, craftTimeMult = 1.0,
        calibration = { pressure = 65, temperature = 70, compression = 75 },
        fx = { shakeMult = 0.6, dustMult = 0.6 } -- clean, quiet pressing
    },
    perc10 = {
        label = 'Perc 10',
        item = 'perc10_pill',
        recipe = { oxycodone_powder = 5, binder = 5, white_capsule = 5 },
        batchSize = 10, craftTimeMult = 1.0,
        calibration = { pressure = 75, temperature = 65, compression = 85 },
        fx = { shakeMult = 1.2, dustMult = 1.0 } -- heavy opioid pressing
    },
    perc15 = {
        label = 'Perc 15',
        item = 'perc15_pill',
        recipe = { oxycodone_powder = 5, binder = 5, white_capsule = 5 },
        batchSize = 8, craftTimeMult = 1.1,
        calibration = { pressure = 78, temperature = 68, compression = 86 },
        fx = { shakeMult = 1.2, dustMult = 1.0 }
    },
    perc30 = {
        label = 'Perc 30',
        item = 'perc30_pill',
        recipe = { oxycodone_powder = 5, binder = 5, yellow_capsule = 5 },
        batchSize = 5, craftTimeMult = 1.4, -- slowest recipe overall, heavy compression
        calibration = { pressure = 82, temperature = 74, compression = 91 },
        fx = { shakeMult = 1.4, dustMult = 1.1 } -- slow, heavy compression
    },
    blue20 = {
        label = 'Blue Pill (20)',
        item = 'blue_pill',
        recipe = { oxycodone_powder = 5, binder = 5, blue_capsule = 5 },
        batchSize = 8, craftTimeMult = 1.1,
        calibration = { pressure = 76, temperature = 66, compression = 84 },
        fx = { shakeMult = 1.2, dustMult = 1.0 }
    },
    roxie = {
        label = 'Roxie Pills',
        item = 'roxie_pill',
        recipe = { oxycodone_powder = 5, binder = 5, blue_capsule = 5 },
        batchSize = 6, craftTimeMult = 1.3,
        calibration = { pressure = 80, temperature = 72, compression = 88 },
        fx = { shakeMult = 1.3, dustMult = 1.1 }
    },
    whiteBar = {
        label = 'White Bars',
        item = 'white_bar',
        recipe = { alprazolam = 5, binder = 5, white_capsule = 5 },
        batchSize = 8, craftTimeMult = 1.0,
        calibration = { pressure = 68, temperature = 72, compression = 78 },
        fx = { shakeMult = 1.5, dustMult = 0.8 } -- strong metallic compression
    },
    yellowBar = {
        label = 'Yellow Bars',
        item = 'yellow_bar',
        recipe = { alprazolam = 5, binder = 5, yellow_capsule = 5 },
        batchSize = 8, craftTimeMult = 1.0,
        calibration = { pressure = 70, temperature = 74, compression = 80 },
        fx = { shakeMult = 1.5, dustMult = 0.8 }
    }
}

TMC_PillPress.PillEffects = {
    fetty_pill = {
        label = 'Fetty Pill', duration = 90, heal = 10, armor = 5, speed = 1.12,
        timecycle = 'spectator5', screenEffect = 'DrugsTrevorClownsFight',
        movement = 'move_m@drunk@moderatedrunk', shake = 0.35
    },
    mollyx_pill = {
        label = 'Mollyx Pill', duration = 100, heal = 6, armor = 3, speed = 1.15,
        timecycle = 'spectator6', screenEffect = 'DrugsTrevorClownsFight',
        movement = 'move_m@drunk@slightlydrunk', shake = 0.30
    },
    xanx_pill = {
        label = 'Xanx Pill', duration = 110, heal = 5, armor = 4, speed = 1.08,
        timecycle = 'NG_filmic01', screenEffect = 'Rampage',
        movement = 'move_m@drunk@moderatedrunk', shake = 0.25
    },
    perc10_pill = {
        label = 'Perc 10', duration = 80, heal = 8, armor = 4, speed = 1.10,
        timecycle = 'spectator5', screenEffect = 'DrugsTrevorClownsFight',
        movement = 'move_m@drunk@slightlydrunk', shake = 0.30
    },
    perc15_pill = {
        label = 'Perc 15', duration = 95, heal = 10, armor = 5, speed = 1.12,
        timecycle = 'spectator6', screenEffect = 'DrugsTrevorClownsFight',
        movement = 'move_m@drunk@moderatedrunk', shake = 0.35
    },
    perc30_pill = {
        label = 'Perc 30', duration = 120, heal = 14, armor = 7, speed = 1.15,
        timecycle = 'drug_wobbly', screenEffect = 'DrugsMichaelAliensFight',
        movement = 'move_m@drunk@verydrunk', shake = 0.45
    },
    blue_pill = {
        label = 'Blue Pill (20)', duration = 100, heal = 9, armor = 4, speed = 1.12,
        timecycle = 'spectator5', screenEffect = 'DrugsTrevorClownsFight',
        movement = 'move_m@drunk@moderatedrunk', shake = 0.32
    },
    roxie_pill = {
        label = 'Roxie Pill', duration = 130, heal = 15, armor = 8, speed = 1.16,
        timecycle = 'drug_wobbly', screenEffect = 'DrugsMichaelAliensFight',
        movement = 'move_m@drunk@verydrunk', shake = 0.50
    },
    white_bar = {
        label = 'White Bar', duration = 120, heal = 6, armor = 3, speed = 1.06,
        timecycle = 'NG_filmic01', screenEffect = 'Rampage',
        movement = 'move_m@drunk@slightlydrunk', shake = 0.22
    },
    yellow_bar = {
        label = 'Yellow Bar', duration = 115, heal = 7, armor = 4, speed = 1.08,
        timecycle = 'spectator5', screenEffect = 'Rampage',
        movement = 'move_m@drunk@moderatedrunk', shake = 0.24
    }
}

TMC_PillPress.Items = {
    ['pill_press'] = {
        label = 'Pill Press',
        weight = 8500,
        type = 'item',
        image = 'pill_press.webp',
        unique = true,
        stackable = false,
        useable = true,
        shouldClose = true,
        description = 'Portable pill press. Use to place and craft.'
    },
    ['pill_press_repairkit'] = {
        label = 'Press Repair Kit',
        weight = 500,
        type = 'item',
        image = 'pill_press_repairkit.webp',
        unique = false,
        stackable = true,
        useable = true,
        shouldClose = true,
        description = 'Repairs a placed pill press.'
    },
    ['fentanyl_powder'] = { label = 'Fentanyl Powder', weight = 50, type = 'item', image = 'fentanyl_powder.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },
    ['mdma_powder'] = { label = 'MDMA Powder', weight = 50, type = 'item', image = 'mdma_powder.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },
    ['oxycodone_powder'] = { label = 'Oxycodone Powder', weight = 50, type = 'item', image = 'oxycodone_powder.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },
    ['alprazolam'] = { label = 'Alprazolam', weight = 50, type = 'item', image = 'alprazolam.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },
    ['binder'] = { label = 'Binder / Filler', weight = 25, type = 'item', image = 'binder.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },
    ['blue_capsule'] = { label = 'Blue Capsule', weight = 10, type = 'item', image = 'blue_capsule.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },
    ['white_capsule'] = { label = 'White Capsule', weight = 10, type = 'item', image = 'white_capsule.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },
    ['yellow_capsule'] = { label = 'Yellow Capsule', weight = 10, type = 'item', image = 'yellow_capsule.webp', unique = false, stackable = true, useable = false, shouldClose = true, description = '' },

    ['fetty_pill'] = { label = 'Fetty Pill', weight = 1, type = 'item', image = 'fetty_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['mollyx_pill'] = { label = 'Mollyx Pill', weight = 1, type = 'item', image = 'mollyx_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['xanx_pill'] = { label = 'Xanx Pill', weight = 1, type = 'item', image = 'xanx_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['perc10_pill'] = { label = 'Perc 10', weight = 1, type = 'item', image = 'perc10_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['perc15_pill'] = { label = 'Perc 15', weight = 1, type = 'item', image = 'perc15_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['perc30_pill'] = { label = 'Perc 30', weight = 1, type = 'item', image = 'perc30_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['blue_pill'] = { label = 'Blue Pill (20)', weight = 1, type = 'item', image = 'blue_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['roxie_pill'] = { label = 'Roxie Pill', weight = 1, type = 'item', image = 'roxie_pill.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['white_bar'] = { label = 'White Bar', weight = 1, type = 'item', image = 'white_bar.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' },
    ['yellow_bar'] = { label = 'Yellow Bar', weight = 1, type = 'item', image = 'yellow_bar.webp', unique = false, stackable = true, useable = true, shouldClose = true, description = '' }
}
