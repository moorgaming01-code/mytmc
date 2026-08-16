TMC = TMC or (exports and exports.core and exports.core:getCoreObject() or nil)
TMC_PillPress = TMC_PillPress or {}

local Config = TMC_PillPress.Config
local Recipes = TMC_PillPress.Recipes
local PillEffects = TMC_PillPress.PillEffects

local pressProp = 0
local pressZoneName = nil
local pressPrompt = nil
local isPickingUp = false
local isCrafting = false

Citizen.CreateThread(function()
    while not TMC do
        TMC = (exports and exports.core and exports.core:getCoreObject() or nil)
        Wait(100)
    end
end)

local function FormatRecipe(recipe)
    local parts = {}
    for k, v in pairs(recipe.recipe) do
        table.insert(parts, ('%sx %s'):format(v, k))
    end
    local str = table.concat(parts, ', ')
    local batch = recipe.batchSize or Config.CraftAmount
    return ('%s -> %sx pills'):format(str, batch)
end

-- ============ active effect stacking ============
-- Active effects are tracked in a list; visuals are recomputed from the
-- aggregate every time the set changes:
--   speed     -> strongest value
--   visuals   -> from the strongest (highest intensity) effect
--   shake     -> strongest value
--   heal/armor-> applied once, immediately, on pill use
--   duration  -> per-effect; expired effects drop out of the aggregate

local ActiveEffects = {} -- { id, item, effect, effectMult, interactionShake, expires }
local effectIdCounter = 0
local effectMonitorRunning = false
local visualsApplied = false

local function ClearVisuals()
    local playerPed = PlayerPedId()
    ClearTimecycleModifier()
    StopGameplayCamShaking(true)
    AnimpostfxStopAll()
    ResetPedMovementClipset(playerPed, 0.0)
    SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
    visualsApplied = false
end

local function ApplyAggregateVisuals()
    local playerPed = PlayerPedId()

    if #ActiveEffects == 0 then
        if visualsApplied then ClearVisuals() end
        return
    end

    -- strongest speed
    local bestSpeed = 1.0
    -- strongest visual source (by effectMult-weighted shake as intensity proxy)
    local strongest = nil
    local strongestScore = -1
    local bestShake = 0

    for _, ae in ipairs(ActiveEffects) do
        local e = ae.effect
        if e.speed and e.speed > 1.0 then
            local speed = 1.0 + ((e.speed - 1.0) * ae.effectMult)
            if speed > bestSpeed then bestSpeed = speed end
        end
        local score = (e.shake or 0) * ae.effectMult
        if score > strongestScore then
            strongestScore = score
            strongest = ae
        end
        local shake = math.max(e.shake or 0, ae.interactionShake or 0)
        if shake > bestShake then bestShake = shake end
    end

    -- reset then reapply the aggregate
    ClearVisuals()
    visualsApplied = true

    if bestSpeed > 1.0 then
        SetRunSprintMultiplierForPlayer(PlayerId(), math.min(bestSpeed, 1.49))
    end

    if strongest then
        local e = strongest.effect
        if e.timecycle and e.timecycle ~= '' then
            SetTimecycleModifier(e.timecycle)
        end
        if e.screenEffect and e.screenEffect ~= '' then
            AnimpostfxPlay(e.screenEffect, 0, true)
        end
        if e.movement and e.movement ~= '' then
            RequestAnimSet(e.movement)
            while not HasAnimSetLoaded(e.movement) do Wait(0) end
            SetPedMovementClipset(playerPed, e.movement, 1.0)
        end
    end

    if bestShake > 0 then
        ShakeGameplayCam('DRUNK_SHAKE', bestShake)
    end
end

local function StartEffectMonitor()
    if effectMonitorRunning then return end
    effectMonitorRunning = true
    Citizen.CreateThread(function()
        while #ActiveEffects > 0 do
            Wait(1000)
            local now = GetGameTimer()
            local removedAny = false
            for i = #ActiveEffects, 1, -1 do
                if ActiveEffects[i].expires <= now then
                    table.remove(ActiveEffects, i)
                    removedAny = true
                end
            end
            if removedAny then
                ApplyAggregateVisuals()
            end
        end
        effectMonitorRunning = false
        ClearVisuals()
    end)
end

local function ClearAllPillEffects()
    ActiveEffects = {}
    ClearVisuals()
end

local blackoutToken = 0

local function DoBlackout(blackoutTime)
    blackoutToken = blackoutToken + 1
    local myToken = blackoutToken

    local playerPed = PlayerPedId()
    DoScreenFadeOut(1500)
    Wait(1500)
    if myToken ~= blackoutToken then return end -- a newer blackout took over
    SetPedToRagdoll(playerPed, blackoutTime, blackoutTime, 0, false, false, false)
    Wait(blackoutTime)
    if myToken ~= blackoutToken then return end
    DoScreenFadeIn(2000)
end

local function ApplyPillEffect(itemName, data)
    local effect = PillEffects[itemName]
    if not effect then return end
    data = data or {}

    local effectMult = data.effectMult or 1.0
    local durationMult = data.durationMult or 1.0

    local playerPed = PlayerPedId()

    -- take pill animation
    RequestAnimDict('mp_suicide')
    while not HasAnimDictLoaded('mp_suicide') do Wait(0) end
    TaskPlayAnim(playerPed, 'mp_suicide', 'pill', 8.0, -8.0, 2100, 49, 0, false, false, false)
    Wait(2000)
    StopAnimTask(playerPed, 'mp_suicide', 'pill', 1.0)
    RemoveAnimDict('mp_suicide')

    -- immediate, non-stacking benefits
    if effect.heal and effect.heal > 0 then
        local health = GetEntityHealth(playerPed)
        SetEntityHealth(playerPed, math.min(health + math.floor(effect.heal * effectMult), 200))
    end
    if effect.armor and effect.armor > 0 then
        -- don't stack armor: only top up if the pill grants more than current
        local newArmor = math.floor(effect.armor * effectMult)
        local current = GetPedArmour(playerPed)
        if current < 100 then
            AddArmourToPed(playerPed, math.min(newArmor, 100 - current))
        end
    end

    -- interaction damage
    if data.interaction and data.interaction.extraDamage and data.interaction.extraDamage > 0 then
        local health = GetEntityHealth(playerPed)
        SetEntityHealth(playerPed, math.max(health - data.interaction.extraDamage, 105))
    end

    -- if the same pill is already active, refresh/extend its duration instead of stacking a copy
    local duration = math.floor(effect.duration * durationMult) * 1000
    local expires = GetGameTimer() + duration
    local refreshed = false
    for _, ae in ipairs(ActiveEffects) do
        if ae.item == itemName then
            ae.expires = math.max(ae.expires, expires)
            ae.effectMult = math.max(ae.effectMult, effectMult)
            ae.interactionShake = math.max(ae.interactionShake or 0, (data.interaction and data.interaction.shake) or 0)
            refreshed = true
            break
        end
    end

    if not refreshed then
        effectIdCounter = effectIdCounter + 1
        table.insert(ActiveEffects, {
            id = effectIdCounter,
            item = itemName,
            effect = effect,
            effectMult = effectMult,
            interactionShake = (data.interaction and data.interaction.shake) or 0,
            expires = expires
        })
    end

    -- overdose: heavy visuals overlaid as their own temporary effect
    if data.overdose then
        effectIdCounter = effectIdCounter + 1
        table.insert(ActiveEffects, {
            id = effectIdCounter,
            item = '__overdose',
            effect = {
                timecycle = 'drug_wobbly',
                screenEffect = 'DrugsMichaelAliensFight',
                movement = 'move_m@drunk@verydrunk',
                shake = 1.5
            },
            effectMult = 2.0, -- ensures overdose wins the "strongest visual" contest
            interactionShake = 0,
            expires = GetGameTimer() + 30000
        })
        TMC.Functions.Notify({ message = 'You feel very ill... you took too much.', notifType = 'error', length = 6000 })
    end

    ApplyAggregateVisuals()
    StartEffectMonitor()

    -- blackout: pass out
    if data.blackout then
        Citizen.CreateThread(function()
            DoBlackout(data.blackoutTime or 15000)
        end)
    end
end

-- ============ calibration + crafting ============

local function ApproxRange(target)
    -- show a rough band, not the exact answer; players narrow it down by experimenting
    local lo = math.max(0, math.floor((target - 10) / 5) * 5)
    local hi = math.min(100, lo + 25)
    return ('%s-%s%%'):format(lo, hi)
end

local function RecipeInfoText(recipe)
    if recipe.calibration then
        return ('Approx. target: Pressure %s | Temp %s | Compression %s'):format(
            ApproxRange(recipe.calibration.pressure),
            ApproxRange(recipe.calibration.temperature),
            ApproxRange(recipe.calibration.compression))
    end
    return 'No calibration required.'
end

local function OpenCraftMenu()
    if isCrafting then return end
    isCrafting = true

    -- stable ordered list of recipes for the dropdown
    local recipeKeys = {}
    for key in pairs(Recipes) do table.insert(recipeKeys, key) end
    table.sort(recipeKeys, function(a, b) return Recipes[a].label < Recipes[b].label end)

    local recipeOptions = {}
    for _, key in ipairs(recipeKeys) do
        table.insert(recipeOptions, {
            label = ('%s (%s)'):format(Recipes[key].label, FormatRecipe(Recipes[key])),
            value = key
        })
    end

    local firstRecipe = Recipes[recipeKeys[1]]

    TMC.Functions.OpenMenu({
        namespace = 'tmc_pillpress_craft',
        title = 'Pill Press',
        subtitle = 'Pick a pill and calibrate the press',
        form = true
    }, {
        {
            type = 'select',
            name = 'recipe',
            label = 'Pill to Press',
            options = recipeOptions,
            selectedOption = 1
        },
        {
            name = 'info',
            type = 'button',
            label = RecipeInfoText(firstRecipe),
            description = ('Tolerance: +/-%s%% for a quality bonus, +/-%s%% acceptable. Worse risks wasted ingredients, low quality and press damage.'):format(Config.Calibration.goodTolerance, Config.Calibration.okTolerance),
            disabled = true
        },
        { type = 'linebreak' },
        {
            name = 'pressure',
            type = 'slider',
            label = 'Pressure (%)',
            min = 0, max = 100, step = 1, value = 50
        },
        {
            name = 'temperature',
            type = 'slider',
            label = 'Temperature (%)',
            min = 0, max = 100, step = 1, value = 50
        },
        {
            name = 'compression',
            type = 'slider',
            label = 'Compression (%)',
            min = 0, max = 100, step = 1, value = 50
        }
    }, function(values, confirmed)
        if confirmed and values and values.recipe then
            local recipeKey = values.recipe
            -- select may return the option index instead of the value
            if not Recipes[recipeKey] and tonumber(recipeKey) then
                recipeKey = recipeKeys[tonumber(recipeKey)]
            end
            if Recipes[recipeKey] then
                TriggerServerEvent('tmc_pillpress:server:craft', recipeKey, {
                    pressure = tonumber(values.pressure) or 0,
                    temperature = tonumber(values.temperature) or 0,
                    compression = tonumber(values.compression) or 0
                })
                return
            end
        end
        isCrafting = false
    end, false, function(change)
        -- live-update the calibration target info when the pill selection changes
        if change and change.elementChanged == 'recipe' then
            local key = change.newValue
            if not Recipes[key] and tonumber(key) then
                key = recipeKeys[tonumber(key)]
            end
            local recipe = Recipes[key]
            if recipe then
                TMC.Functions.UpdateMenuElement({
                    name = 'info',
                    label = RecipeInfoText(recipe)
                })
            end
        end
    end)
end

local currentCraftId = nil

RegisterNetEvent('tmc_pillpress:client:startCraft')
AddEventHandler('tmc_pillpress:client:startCraft', function(label, craftTime, craftId, recipeKey, calibrationGrade, calibration)
    isCrafting = true
    currentCraftId = craftId

    if TMC_PillPress.StartProductionEffects then
        TMC_PillPress.StartProductionEffects(craftTime, craftId, recipeKey, calibrationGrade, calibration)
    end
end)

RegisterNetEvent('tmc_pillpress:client:craftResult')
AddEventHandler('tmc_pillpress:client:craftResult', function(data)
    local success, craftId = false, nil
    local resultData = data
    if type(data) == 'table' then
        success = data.success
        craftId = data.craftId
    else
        success = data
    end

    -- a stale result for an old/unknown craft shouldn't clear the player's current action
    if craftId and currentCraftId and craftId ~= currentCraftId then
        return
    end
    currentCraftId = nil
    isCrafting = false
    ClearPedTasks(PlayerPedId())

    if TMC_PillPress.StopProductionEffects then
        TMC_PillPress.StopProductionEffects(resultData)
    end
end)

-- ============ press status / validation ============

local function ShowPressStatus()
    TriggerServerEvent('tmc_pillpress:server:requestPressStatus')
end

RegisterNetEvent('tmc_pillpress:client:pressStatus')
AddEventHandler('tmc_pillpress:client:pressStatus', function(condition)
    if condition then
        local state = 'Good'
        if condition <= Config.Durability.failThreshold then
            state = 'Critical - batches may fail!'
        elseif condition <= Config.Durability.slowThreshold then
            state = 'Worn - crafting slowed'
        end
        TMC.Functions.Notify({ message = ('Press condition: %s%% (%s)'):format(condition, state), notifType = 'info', length = 5000 })
    end
end)

local function RemoveLocalPress()
    if pressProp ~= 0 then
        DeleteEntity(pressProp)
        pressProp = 0
    end
    if pressPrompt then
        TMC.Functions.HidePromptGroup(pressPrompt)
        TMC.Functions.DeletePromptGroup(pressPrompt)
    end
    pressZoneName = nil
    pressPrompt = nil
end

RegisterNetEvent('tmc_pillpress:client:validatePress')
AddEventHandler('tmc_pillpress:client:validatePress', function(exists)
    if exists then
        OpenCraftMenu()
    else
        -- server says no press: clean up the desynced local prop
        RemoveLocalPress()
        TMC.Functions.Notify({ message = 'The press is no longer usable.', notifType = 'error', length = 4000 })
    end
end)

-- ============ pickup ============

local function PickupPress()
    if isPickingUp then return end
    isPickingUp = true

    -- don't remove anything locally; the server confirms via
    -- 'tmc_pillpress:client:removePress' only when pickup succeeds
    TriggerServerEvent('tmc_pillpress:server:pickupPress')

    Citizen.CreateThread(function()
        Wait(1000)
        isPickingUp = false
    end)
end

-- ============ press placement / zone ============

local function AddPressTarget(coords)
    if pressZoneName or pressPrompt then
        return
    end

    pressZoneName = ('tmc_pillpress_zone_%s'):format(GetPlayerServerId(PlayerId()))
    TMC.Functions.AddCircleZone(pressZoneName, coords, Config.Press.distance, { useZ = true, data = {} })

    pressPrompt = TMC.Functions.CreatePromptGroup({
        {
            Id = 'tmc_pillpress_craft',
            Complete = function()
                -- validate with the server before opening; opens the menu on response
                TriggerServerEvent('tmc_pillpress:server:validatePress')
            end,
            Title = 'Craft',
            Description = 'Open pill craft menu',
            Icon = 'fa-flask'
        },
        {
            Id = 'tmc_pillpress_status',
            Complete = function()
                ShowPressStatus()
            end,
            Title = 'Inspect',
            Description = 'Check press condition',
            Icon = 'fa-wrench'
        },
        {
            Id = 'tmc_pillpress_pickup',
            Complete = function()
                PickupPress()
            end,
            Title = 'Pick Up',
            Description = 'Pack up the press',
            Icon = 'fa-hand-rock'
        }
    })

    TMC.Functions.AddPolyZoneEnterHandler(pressZoneName, function(data)
        TMC.Functions.ShowPromptGroup(pressPrompt)
    end)

    TMC.Functions.AddPolyZoneExitHandler(pressZoneName, function(data)
        TMC.Functions.HidePromptGroup(pressPrompt)
    end)
end

-- try the main prop, then fall back to alternatives if the model won't load
local function LoadPressModel()
    local candidates = { Config.Press.prop }
    for _, p in ipairs(Config.Press.fallbackProps or {}) do
        table.insert(candidates, p)
    end
    for _, model in ipairs(candidates) do
        local hash = GetHashKey(model)
        if IsModelValid(hash) then
            RequestModel(hash)
            local deadline = GetGameTimer() + 5000
            while not HasModelLoaded(hash) and GetGameTimer() < deadline do
                Wait(0)
            end
            if HasModelLoaded(hash) then
                return hash
            end
        end
    end
    return nil
end

local function SpawnPressPropAt(pos, heading, placeOnGround)
    local propHash = LoadPressModel()
    if not propHash then
        TMC.Functions.Notify({ message = 'Failed to load press model.', notifType = 'error', length = 4000 })
        return false
    end

    pressProp = CreateObject(propHash, pos.x, pos.y, pos.z, false, false, false)
    SetEntityAsMissionEntity(pressProp, true, true)
    SetModelAsNoLongerNeeded(propHash)
    if placeOnGround then
        PlaceObjectOnGroundProperly(pressProp)
    end
    SetEntityHeading(pressProp, heading or 0.0)
    FreezeEntityPosition(pressProp, true)
    return true
end

local function CreatePressProp()
    if pressProp ~= 0 or pressPrompt then
        return
    end
    local playerPed = PlayerPedId()
    local pCoords = GetEntityCoords(playerPed)
    local forward = GetEntityForwardVector(playerPed)
    local pos = vector3(
        pCoords.x + forward.x * Config.Press.placeDistance,
        pCoords.y + forward.y * Config.Press.placeDistance,
        pCoords.z
    )

    if not SpawnPressPropAt(pos, GetEntityHeading(playerPed), true) then
        TriggerServerEvent('tmc_pillpress:server:placeFailed')
        return
    end

    local finalCoords = GetEntityCoords(pressProp)
    local finalHeading = GetEntityHeading(pressProp)

    TriggerServerEvent('tmc_pillpress:server:pressPlaced', finalCoords, finalHeading)
    TMC.Functions.Notify({ message = 'Pill press placed. Walk up to it to use.', notifType = 'success', length = 4000 })

    AddPressTarget(finalCoords)
end

-- re-creates the local press prop exactly where it was left, used after a
-- resource restart, server crash, or simply relogging while one is placed
local function RestorePressProp(coords, heading)
    if pressProp ~= 0 or pressPrompt or not coords then
        return
    end

    if not SpawnPressPropAt(coords, heading, false) then
        return
    end

    AddPressTarget(coords)
    TMC.Functions.Notify({ message = 'Your pill press was restored where you left it.', notifType = 'info', length = 4000 })
end

-- ============ events ============

RegisterNetEvent('tmc_pillpress:client:placePress')
AddEventHandler('tmc_pillpress:client:placePress', function()
    CreatePressProp()
end)

RegisterNetEvent('tmc_pillpress:client:restorePress')
AddEventHandler('tmc_pillpress:client:restorePress', function(coords, heading)
    RestorePressProp(coords, heading)
end)

RegisterNetEvent('tmc_pillpress:client:removePress')
AddEventHandler('tmc_pillpress:client:removePress', function()
    RemoveLocalPress()
end)

RegisterNetEvent('tmc_pillpress:client:usePill')
AddEventHandler('tmc_pillpress:client:usePill', function(itemName, data)
    ApplyPillEffect(itemName, data)
end)

function TMC_PillPress.GetPressProp()
    return pressProp
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    ClearAllPillEffects()

    if pressProp ~= 0 then
        DeleteEntity(pressProp)
        pressProp = 0
    end
end)
