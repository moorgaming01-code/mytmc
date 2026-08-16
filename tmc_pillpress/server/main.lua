TMC = TMC or (exports and exports.core and exports.core:getCoreObject() or nil)
TMC_PillPress = TMC_PillPress or {}

local Config = TMC_PillPress.Config
local Recipes = TMC_PillPress.Recipes
local PillEffects = TMC_PillPress.PillEffects

local PlacedPress = {}    -- [src] = { coords, heading, condition, pending } - mirrored to the DB (see persistence.lua) so it survives restarts/crashes
local CraftBusy = {}      -- [src] = true while a craft is in progress
local PillHistory = {}    -- [src] = { { time, item, family }, ... }
local OverdoseState = {}  -- [src] = { overdoseAt = time, blackoutAt = time }
local batchCounter = 0

-- ============ helpers ============

local function Notify(src, message, notifType, length)
    TMC.Functions.Notify(src, { message = message, notifType = notifType or 'info', length = length or 4000 })
end

local function RollWeighted(entries)
    local total = 0
    for _, e in ipairs(entries) do total = total + e.weight end
    local roll = math.random(total)
    local acc = 0
    for i, e in ipairs(entries) do
        acc = acc + e.weight
        if roll <= acc then return i, e end
    end
    return #entries, entries[#entries]
end

local function RollQuality(qualityShift)
    -- positive qualityShift = better quality, negative = worse
    local idx, tier = RollWeighted(Config.Quality)
    if qualityShift and qualityShift ~= 0 then
        idx = math.max(1, math.min(#Config.Quality, idx + qualityShift))
        tier = Config.Quality[idx]
    end
    return tier
end

local function NewBatchId()
    batchCounter = batchCounter + 1
    return string.format('%05d-%03d', os.time() % 100000, batchCounter % 1000)
end

local function GetCalibrationGrade(recipe, calibration)
    -- returns 'good' | 'ok' | 'bad'
    if not Config.Calibration.enabled or not recipe.calibration then return 'ok' end
    if not calibration then return 'bad' end

    local worst = 0
    for setting, target in pairs(recipe.calibration) do
        local value = tonumber(calibration[setting]) or 0
        local diff = math.abs(value - target)
        if diff > worst then worst = diff end
    end

    if worst <= Config.Calibration.goodTolerance then return 'good' end
    if worst <= Config.Calibration.okTolerance then return 'ok' end
    return 'bad'
end

local function GetCitizenId(pData)
    return pData and pData.PlayerData and pData.PlayerData.citizenid or nil
end

local function IsNearPress(src, maxDist)
    local press = PlacedPress[src]
    if not press or press.pending or not press.coords then return false end
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local pCoords = GetEntityCoords(ped)
    return #(pCoords - vector3(press.coords.x, press.coords.y, press.coords.z)) <= (maxDist or 5.0)
end

local function DamagePress(src, amount)
    local press = PlacedPress[src]
    if not press then return end
    press.condition = math.max(0, (press.condition or Config.Durability.maxCondition) - amount)

    local pData = TMC.Functions.GetPlayer(src)
    local citizenid = GetCitizenId(pData)

    if press.condition <= 0 and Config.Durability.breakAtZero then
        PlacedPress[src] = nil
        if citizenid then TMC_PillPress.Persistence.Delete(citizenid) end
        TriggerClientEvent('tmc_pillpress:client:removePress', src)
        Notify(src, 'Your pill press broke beyond repair!', 'error', 6000)
        return true -- broke
    end

    if citizenid then TMC_PillPress.Persistence.Save(citizenid, press) end
    return false
end

-- ============ tolerance / interactions ============

function HandlePillUse(src, itemName, pillQuality)
    local now = os.time()
    local family = Config.PillFamilies[itemName] or 'opioid'

    PillHistory[src] = PillHistory[src] or {}
    local history = PillHistory[src]

    -- purge old entries
    for i = #history, 1, -1 do
        if now - history[i].time > Config.Tolerance.window then
            table.remove(history, i)
        end
    end

    table.insert(history, { time = now, item = itemName, family = family })
    local count = #history

    -- find quality tier for effect scaling
    local qualityTier = nil
    for _, tier in ipairs(Config.Quality) do
        if tier.name == pillQuality then qualityTier = tier break end
    end
    qualityTier = qualityTier or Config.Quality[2]

    -- build the set of active drug families within the window
    local families = {}
    for _, entry in ipairs(history) do
        families[entry.family] = true
    end

    -- check every family pair for interactions, keep the most severe
    local interaction = nil
    local famList = {}
    for fam in pairs(families) do table.insert(famList, fam) end
    for i = 1, #famList do
        for j = i, #famList do
            local a, b = famList[i], famList[j]
            if not (i == j and count < 2) then -- same-family interactions require 2+ pills
                local found = Config.Interactions[a .. '+' .. b] or Config.Interactions[b .. '+' .. a]
                if found and (not interaction or (found.extraDamage or 0) > (interaction.extraDamage or 0)) then
                    interaction = found
                end
            end
        end
    end

    -- overdose/blackout only trigger once per tolerance window
    local odState = OverdoseState[src] or {}
    local overdose, blackout = false, false

    if Config.Tolerance.enabled then
        if count >= Config.Tolerance.overdoseAt then
            if not odState.overdoseAt or (now - odState.overdoseAt) > Config.Tolerance.window then
                overdose = true
                odState.overdoseAt = now
            end
        end
        if count >= Config.Tolerance.blackoutAt then
            if not odState.blackoutAt or (now - odState.blackoutAt) > Config.Tolerance.window then
                blackout = true
                odState.blackoutAt = now
            end
        end
    end
    OverdoseState[src] = odState

    TriggerClientEvent('tmc_pillpress:client:usePill', src, itemName, {
        effectMult = qualityTier.effectMult,
        durationMult = qualityTier.durationMult,
        quality = qualityTier.name,
        interaction = interaction,
        overdose = overdose,
        blackout = blackout,
        blackoutTime = Config.Tolerance.blackoutTime,
        stackCount = count
    })

    if interaction and interaction.extraDamage and interaction.extraDamage > 0 then
        Notify(src, ('You feel the effects mixing... (%s)'):format(interaction.label), 'error', 5000)
    end
end

-- ============ useable items ============

local function RegisterUseables()
    TMC.Functions.CreateUseableItem('pill_press', function(source, item, extraData)
        if PlacedPress[source] then
            Notify(source, 'You already have a press placed.', 'error', 3000)
            return
        end

        local pData = TMC.Functions.GetPlayer(source)
        if not pData then return end

        -- mark as pending immediately so rapid re-use can't double-place
        local condition = (item.info and item.info.condition) or Config.Durability.maxCondition
        PlacedPress[source] = { pending = true, condition = condition }

        if pData.Functions.RemoveItem('pill_press', 1, item.slot, extraData) then
            TriggerClientEvent('tmc_pillpress:client:placePress', source)
        else
            PlacedPress[source] = nil
            Notify(source, 'Failed to remove pill press.', 'error', 3000)
        end
    end)

    TMC.Functions.CreateUseableItem('pill_press_repairkit', function(source, item, extraData)
        local press = PlacedPress[source]
        if not press or press.pending or not IsNearPress(source, 5.0) then
            Notify(source, 'You need to be next to your placed press to repair it.', 'error', 3000)
            return
        end

        if press.condition >= Config.Durability.maxCondition then
            Notify(source, 'The press is already in perfect condition.', 'info', 3000)
            return
        end

        local pData = TMC.Functions.GetPlayer(source)
        if not pData then return end

        if pData.Functions.RemoveItem('pill_press_repairkit', 1, item.slot, extraData) then
            local restored = math.random(Config.Durability.repairAmount.min, Config.Durability.repairAmount.max)
            press.condition = math.min(Config.Durability.maxCondition, press.condition + restored)
            local citizenid = GetCitizenId(pData)
            if citizenid then TMC_PillPress.Persistence.Save(citizenid, press) end
            Notify(source, ('Press repaired (+%s%%). Condition: %s%%'):format(restored, press.condition), 'success', 5000)
        else
            Notify(source, 'Failed to use repair kit.', 'error', 3000)
        end
    end)

    for pill, _ in pairs(PillEffects) do
        TMC.Functions.CreateUseableItem(pill, function(source, item, extraData)
            local pData = TMC.Functions.GetPlayer(source)
            if not pData then return end
            if pData.Functions.RemoveItem(item.name, 1, item.slot, extraData) then
                -- pillQuality is our tier string; info.quality stays numeric for the inventory UI
                local pillQuality = (item.info and item.info.pillQuality) or 'Standard'
                HandlePillUse(source, item.name, pillQuality)
            else
                Notify(source, 'Failed to remove pill.', 'error', 3000)
            end
        end)
    end
end

Citizen.CreateThread(function()
    while not TMC or not TMC.Functions or not TMC.Functions.CreateUseableItem do
        TMC = TMC or (exports and exports.core and exports.core:getCoreObject() or nil)
        Wait(100)
    end
    math.randomseed(os.time())
    RegisterUseables()

    TMC_PillPress.Persistence.Init()
    TMC_PillPress.Persistence.CleanupAbandoned()

    -- resource restarts don't kick players already online, so `TMC:Server:OnPlayerLoaded`
    -- won't fire for them again - restore their press directly here too
    for src, _ in pairs(TMC.Players or {}) do
        RestorePressForSource(src)
    end

    local cleanupIntervalMs = ((Config.Press and Config.Press.cleanupIntervalHours) or 6) * 3600000
    Citizen.CreateThread(function()
        while true do
            Wait(cleanupIntervalMs)
            TMC_PillPress.Persistence.CleanupAbandoned()
        end
    end)
end)

-- ============ restore after restart/crash/relog ============

function RestorePressForSource(src)
    local pData = TMC.Functions.GetPlayer(src)
    local citizenid = GetCitizenId(pData)
    if not citizenid then return end

    TMC_PillPress.Persistence.LoadOne(citizenid, function(row)
        if not row or PlacedPress[src] then return end

        PlacedPress[src] = {
            coords = vector3(row.x, row.y, row.z),
            heading = row.heading or 0.0,
            condition = row.condition or Config.Durability.maxCondition
        }

        TriggerClientEvent('tmc_pillpress:client:restorePress', src, PlacedPress[src].coords, PlacedPress[src].heading)
    end)
end

-- fired by TMC core once a player's character has fully loaded in
AddEventHandler('TMC:Server:OnPlayerLoaded', function(src)
    RestorePressForSource(src)
end)

-- ============ press placement ============

RegisterNetEvent('tmc_pillpress:server:pressPlaced')
AddEventHandler('tmc_pillpress:server:pressPlaced', function(coords, heading)
    local src = source
    if not PlacedPress[src] or not PlacedPress[src].pending then return end

    -- validate the submitted coords are actually near the player
    local ped = GetPlayerPed(src)
    local pCoords = ped and ped ~= 0 and GetEntityCoords(ped) or nil
    if not pCoords or not coords or #(pCoords - vector3(coords.x, coords.y, coords.z)) > 10.0 then
        -- reject bogus placement: refund the press item
        local condition = PlacedPress[src].condition
        PlacedPress[src] = nil
        local pData = TMC.Functions.GetPlayer(src)
        if pData then
            pData.Functions.AddItem('pill_press', 1, nil, { condition = condition })
        end
        TriggerClientEvent('tmc_pillpress:client:removePress', src)
        Notify(src, 'Invalid press placement.', 'error', 3000)
        return
    end

    PlacedPress[src] = {
        coords = coords,
        heading = heading,
        condition = PlacedPress[src].condition or Config.Durability.maxCondition
    }

    local pData = TMC.Functions.GetPlayer(src)
    local citizenid = GetCitizenId(pData)
    if citizenid then TMC_PillPress.Persistence.Save(citizenid, PlacedPress[src]) end
end)

RegisterNetEvent('tmc_pillpress:server:placeFailed')
AddEventHandler('tmc_pillpress:server:placeFailed', function()
    local src = source
    local press = PlacedPress[src]
    -- only refundable while still pending (i.e. the client never confirmed placement)
    if not press or not press.pending then return end

    local condition = press.condition
    PlacedPress[src] = nil

    local pData = TMC.Functions.GetPlayer(src)
    if pData then
        pData.Functions.AddItem('pill_press', 1, nil, { condition = condition })
        Notify(src, 'Press placement failed. Item returned.', 'error', 4000)
    end
end)

RegisterNetEvent('tmc_pillpress:server:pickupPress')
AddEventHandler('tmc_pillpress:server:pickupPress', function()
    local src = source
    local pData = TMC.Functions.GetPlayer(src)
    if not pData then return end

    local pressData = PlacedPress[src]
    if not pressData then
        Notify(src, 'No press to pick up.', 'error', 3000)
        return
    end

    if pressData.pending then
        Notify(src, 'The press is still being placed.', 'error', 3000)
        return
    end

    if CraftBusy[src] then
        Notify(src, 'Cannot pick up while crafting.', 'error', 3000)
        return
    end

    if not IsNearPress(src, 5.0) then
        Notify(src, 'You are too far from the press.', 'error', 3000)
        return
    end

    PlacedPress[src] = nil

    if pData.Functions.AddItem('pill_press', 1, nil, { condition = pressData.condition }) then
        local citizenid = GetCitizenId(pData)
        if citizenid then TMC_PillPress.Persistence.Delete(citizenid) end
        TriggerClientEvent('tmc_pillpress:client:removePress', src)
        Notify(src, ('Press picked up. Condition: %s%%'):format(pressData.condition or 100), 'success', 3000)
    else
        PlacedPress[src] = pressData
        Notify(src, 'No space for press.', 'error', 3000)
    end
end)

-- ============ press status / validation ============

RegisterNetEvent('tmc_pillpress:server:requestPressStatus')
AddEventHandler('tmc_pillpress:server:requestPressStatus', function()
    local src = source
    local press = PlacedPress[src]
    if not press or press.pending or not IsNearPress(src, 5.0) then
        TriggerClientEvent('tmc_pillpress:client:pressStatus', src, nil)
        return
    end
    TriggerClientEvent('tmc_pillpress:client:pressStatus', src, press.condition)
end)

RegisterNetEvent('tmc_pillpress:server:validatePress')
AddEventHandler('tmc_pillpress:server:validatePress', function()
    local src = source
    local press = PlacedPress[src]
    local exists = press ~= nil and not press.pending and IsNearPress(src, 5.0)
    TriggerClientEvent('tmc_pillpress:client:validatePress', src, exists)
end)

-- ============ crafting ============

RegisterNetEvent('tmc_pillpress:server:craft')
AddEventHandler('tmc_pillpress:server:craft', function(recipeKey, calibration)
    local src = source
    local pData = TMC.Functions.GetPlayer(src)
    if not pData then return end

    local craftId = math.random(100000, 999999)

    local function Reject(msg)
        Notify(src, msg, 'error', 3000)
        TriggerClientEvent('tmc_pillpress:client:craftResult', src, {
            success = false,
            craftId = craftId,
            message = msg
        })
    end

    local recipe = Recipes[recipeKey]
    if not recipe then
        Reject('Unknown recipe.')
        return
    end

    local press = PlacedPress[src]
    if not press or press.pending then
        Reject('No press placed.')
        return
    end

    if not IsNearPress(src, 5.0) then
        Reject('You are too far from the press.')
        return
    end

    if CraftBusy[src] then
        Reject('Already crafting.')
        return
    end

    -- check ingredients
    for ing, amount in pairs(recipe.recipe) do
        if pData.Functions.GetItemAmountByName(ing) < amount then
            Reject('Missing ingredients for ' .. recipe.label)
            return
        end
    end

    -- reserve (remove) ingredients BEFORE the timer starts
    local removed = {}
    for ing, amount in pairs(recipe.recipe) do
        if pData.Functions.RemoveItem(ing, amount) then
            table.insert(removed, { item = ing, amount = amount })
        else
            for _, r in ipairs(removed) do
                pData.Functions.AddItem(r.item, r.amount, nil, nil, true, true)
            end
            Reject('Failed to remove ingredients.')
            return
        end
    end

    CraftBusy[src] = true

    -- craft time: base time scaled per-recipe, with random variance so it's never identical twice
    local baseTime = Config.Press.craftTime * (recipe.craftTimeMult or 1.0)
    local variance = Config.Press.craftTimeVariance or 0
    local randFactor = 1 + (math.random() * 2 - 1) * variance
    local craftTime = math.floor(baseTime * randFactor)
    if press.condition < Config.Durability.slowThreshold then
        craftTime = math.floor(craftTime * Config.Durability.slowMultiplier)
        Notify(src, 'The press is worn - crafting will take longer.', 'info', 4000)
    end

    local calibrationGrade = GetCalibrationGrade(recipe, calibration)

    TriggerClientEvent('tmc_pillpress:client:startCraft', src, recipe.label, craftTime, craftId, recipeKey, calibrationGrade, calibration)

    -- smoke from the press can draw police attention at random intervals while it's running,
    -- regardless of whether the player stuck around to watch it
    if Config.SmokeAlert and Config.SmokeAlert.enabled then
        local craftEndAt = GetGameTimer() + craftTime
        local function ScheduleSmokeCheck()
            local remaining = craftEndAt - GetGameTimer()
            if remaining <= 0 then return end

            local delay = math.random(Config.SmokeAlert.minInterval, Config.SmokeAlert.maxInterval)
            if delay > remaining then delay = remaining end

            SetTimeout(delay, function()
                if not CraftBusy[src] or GetGameTimer() >= craftEndAt then return end

                local pressNow = PlacedPress[src]
                if pressNow and pressNow.coords and math.random(100) <= Config.SmokeAlert.chance then
                    local pos = vector3(pressNow.coords.x, pressNow.coords.y, pressNow.coords.z)
                    pcall(function()
                        exports.dispatch:AddCall({
                            title = Config.SmokeAlert.title,
                            description = Config.SmokeAlert.description,
                            jobType = Config.SmokeAlert.jobType,
                            position = pos,
                            originalPosition = pos,
                            urgency = Config.SmokeAlert.urgency,
                            limits = Config.SmokeAlert.limits
                        })
                    end)
                end

                ScheduleSmokeCheck()
            end)
        end
        ScheduleSmokeCheck()
    end

    SetTimeout(craftTime, function()
        CraftBusy[src] = nil

        -- press may have broken/picked up/player left during craft
        local pressNow = PlacedPress[src]
        local pDataNow = TMC.Functions.GetPlayer(src)
        if not pDataNow then return end -- player left; ingredients are lost

        if not pressNow then
            for _, r in ipairs(removed) do
                pDataNow.Functions.AddItem(r.item, r.amount, nil, nil, true, true)
            end
            Notify(src, 'The press is gone. Ingredients returned.', 'error', 4000)
            TriggerClientEvent('tmc_pillpress:client:craftResult', src, {
                success = false,
                craftId = craftId,
                label = recipe.label,
                message = 'The press is gone. Ingredients returned.'
            })
            return
        end

        -- determine failure chance
        local failChance = 0
        if pressNow.condition < Config.Durability.failThreshold then
            failChance = failChance + Config.Durability.failChance
        end
        if calibrationGrade == 'bad' then
            failChance = failChance + Config.Calibration.badFailChance
        end

        if failChance > 0 and math.random(100) <= failChance then
            -- failed batch: roll an outcome
            local _, outcome = RollWeighted(Config.FailOutcomes)

            local recoveredLines = {}
            if outcome.recoverPct > 0 then
                for _, r in ipairs(removed) do
                    local recovered = math.floor(r.amount * (outcome.recoverPct / 100))
                    if recovered > 0 and pDataNow.Functions.AddItem(r.item, recovered, nil, nil, true, true) then
                        table.insert(recoveredLines, ('%sx %s recovered'):format(recovered, r.item))
                    end
                end
            end

            local broke = DamagePress(src, outcome.damage)
            local msg = outcome.message
            if #recoveredLines > 0 then
                msg = msg .. ' (' .. table.concat(recoveredLines, ', ') .. ')'
            end
            if not broke then
                msg = msg .. (' Press condition: %s%%'):format(PlacedPress[src] and PlacedPress[src].condition or 0)
            end
            if broke then
                msg = msg .. ' The press broke during production!'
            end

            local failResult = {
                success = false,
                craftId = craftId,
                label = recipe.label,
                outcome = outcome.name,
                message = outcome.message,
                recoverPct = outcome.recoverPct,
                recovered = recoveredLines,
                damage = outcome.damage,
                pressCondition = PlacedPress[src] and PlacedPress[src].condition or 0,
                broke = broke
            }
            Notify(src, msg, 'error', 8000)
            TriggerClientEvent('tmc_pillpress:client:craftResult', src, failResult)
            return
        end

        -- success: roll quality (calibration shifts the roll)
        local qualityShift = 0
        if calibrationGrade == 'bad' then
            qualityShift = -Config.Calibration.badQualityPenalty
        elseif calibrationGrade == 'good' then
            qualityShift = 1 -- shift up a tier
        end
        local quality = RollQuality(qualityShift)

        local batchSize = recipe.batchSize or Config.CraftAmount
        local batchId = NewBatchId()
        local purity = math.random(quality.purity[1], quality.purity[2])

        -- NOTE: info.quality must stay NUMERIC (TMC inventory uses it for the quality bar),
        -- so we map purity onto it and keep our tier name in pillQuality
        local info = {
            quality = purity,
            pillQuality = quality.name,
            batch = batchId,
            purity = purity
        }

        if pDataNow.Functions.AddItem(recipe.item, batchSize, nil, info) then
            local damage = math.random(Config.Durability.lossPerCraft.min, Config.Durability.lossPerCraft.max)
            if calibrationGrade == 'bad' then
                damage = damage + math.random(Config.Calibration.badPressDamage.min, Config.Calibration.badPressDamage.max)
            end
            local broke = DamagePress(src, damage)

            local msg = ('BATCH #%s - %sx %s | Quality: %s | Purity: %s%%'):format(batchId, batchSize, recipe.label, quality.name, purity)
            if broke then
                msg = msg .. ' | The press broke during production!'
            elseif PlacedPress[src] then
                msg = msg .. (' | Press: %s%%'):format(PlacedPress[src].condition)
            end

            local successResult = {
                success = true,
                craftId = craftId,
                label = recipe.label,
                item = recipe.item,
                batchId = batchId,
                batchSize = batchSize,
                quality = quality.name,
                purity = purity,
                pressCondition = PlacedPress[src] and PlacedPress[src].condition or 0,
                damage = damage,
                broke = broke,
                calibrationGrade = calibrationGrade
            }
            Notify(src, msg, 'success', 8000)
            TriggerClientEvent('tmc_pillpress:client:craftResult', src, successResult)

            TMC.Functions.TriggerEvent('tmc:log', 'drugs', 'Pill Press', 'green',
                string.format('%s crafted batch #%s: %sx %s (Quality: %s, Purity: %s%%)',
                    TMC.Player and TMC.Player.Log and TMC.Player.Log(src) or src,
                    batchId, batchSize, recipe.item, quality.name, purity))
        else
            for _, r in ipairs(removed) do
                pDataNow.Functions.AddItem(r.item, r.amount, nil, nil, true, true)
            end
            Notify(src, 'Inventory full. Ingredients refunded.', 'error', 5000)
            TriggerClientEvent('tmc_pillpress:client:craftResult', src, {
                success = false,
                craftId = craftId,
                label = recipe.label,
                message = 'Inventory full. Ingredients refunded.'
            })
        end
    end)
end)

AddEventHandler('playerDropped', function()
    local src = source
    PlacedPress[src] = nil
    CraftBusy[src] = nil
    PillHistory[src] = nil
    OverdoseState[src] = nil
end)
