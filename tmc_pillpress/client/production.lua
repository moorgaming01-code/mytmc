TMC = TMC or (exports and exports.core and exports.core:getCoreObject() or nil)
TMC_PillPress = TMC_PillPress or {}

local Config = TMC_PillPress.Config
local Recipes = TMC_PillPress.Recipes

local activeProduction = nil

-- ============ helpers ============

local function PlayNativeSound(sound, set)
    if not sound or sound == '' then return end
    set = set or (Config and Config.Production and Config.Production.soundSet) or 'HUD_FRONTEND_DEFAULT_SOUNDSET'
    PlaySoundFrontend(-1, sound, set, true)
end

-- HUD/frontend sounds (like CANCEL/SELECT) ignore 3D positioning entirely, even when played
-- via PlaySoundFromEntity - that attenuation is baked into the sound bank, not the native
-- used to trigger it. So instead we gate it ourselves: only actually play it if the local
-- player is within range of the press, giving a hard "only audible when close" cutoff.
local function PlaySoundNearEntity(entity, sound, set, maxDistance)
    if not sound or sound == '' or not entity or not DoesEntityExist(entity) then return end
    local playerCoords = GetEntityCoords(PlayerPedId())
    local entityCoords = GetEntityCoords(entity)
    if #(playerCoords - entityCoords) > (maxDistance or 10.0) then return end
    PlayNativeSound(sound, set)
end

local function LoadParticleAsset(asset)
    RequestNamedPtfxAsset(asset)
    local deadline = GetGameTimer() + 1500
    while not HasNamedPtfxAssetLoaded(asset) and GetGameTimer() < deadline do
        Wait(0)
    end
    return HasNamedPtfxAssetLoaded(asset)
end

local function SpawnParticleAtEntity(entity, asset, effect, scale, durationMs)
    if not entity or not DoesEntityExist(entity) then return nil end
    if not LoadParticleAsset(asset) then return nil end
    UseParticleFxAssetNextCall(asset)
    local handle = StartParticleFxLoopedOnEntity(effect, entity, 0.0, 0.0, 0.65, 0.0, 0.0, 0.0, scale or 0.5, false, false, false)
    if durationMs and durationMs > 0 and handle and handle ~= 0 then
        Citizen.SetTimeout(durationMs, function()
            if DoesParticleFxLoopedExist(handle) then
                StopParticleFxLooped(handle, false)
            end
        end)
    end
    return handle
end

local function SpawnParticleAtCoords(coords, asset, effect, scale, durationMs)
    if not coords then return nil end
    if not LoadParticleAsset(asset) then return nil end
    UseParticleFxAssetNextCall(asset)
    local handle = StartParticleFxLoopedAtCoord(effect, coords.x, coords.y, coords.z + 0.3, 0.0, 0.0, 0.0, scale or 0.6, false, false, false, false)
    if durationMs and durationMs > 0 and handle and handle ~= 0 then
        Citizen.SetTimeout(durationMs, function()
            if DoesParticleFxLoopedExist(handle) then
                StopParticleFxLooped(handle, false)
            end
        end)
    end
    return handle
end

local function StopAllParticles(particles)
    for _, pt in ipairs(particles or {}) do
        if pt and DoesParticleFxLoopedExist(pt) then
            StopParticleFxLooped(pt, false)
        end
    end
end

local function SendNui(action, payload, sessionId)
    local data = payload or {}
    if sessionId then
        data.session = sessionId
    end
    SendNUIMessage({
        type = action,
        data = data
    })
end

-- ============ control lock ============

local function LockControlsThread(craftId, durationMs)
    Citizen.CreateThread(function()
        local endAt = GetGameTimer() + (durationMs or 0)
        while activeProduction and activeProduction.craftId == craftId and GetGameTimer() < endAt do
            DisableControlAction(0, 30, true)
            DisableControlAction(0, 31, true)
            DisableControlAction(0, 32, true)
            DisableControlAction(0, 33, true)
            DisableControlAction(0, 34, true)
            DisableControlAction(0, 35, true)
            DisableControlAction(0, 21, true) -- sprint
            DisableControlAction(0, 36, true) -- duck
            DisablePlayerFiring(PlayerId(), true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 37, true)
            DisableControlAction(0, 47, true)
            DisableControlAction(0, 140, true)
            DisableControlAction(0, 141, true)
            DisableControlAction(0, 142, true)
            DisableControlAction(0, 143, true)
            Wait(0)
        end
    end)
end

-- ============ prop animation ============

-- bkr_prop_coke_press_01b is a single rigid mesh with no independently-moving ram part,
-- and its baked-in object animation clip doesn't reliably loop through script natives.
-- So instead we drive a fully procedural stroke ourselves - guaranteed to keep cycling
-- since it's just math every frame, not dependent on native anim playback state.
local function AnimatePressThread(prop, grade, recipeFx, durationMs)
    Citizen.CreateThread(function()
        if not prop or not DoesEntityExist(prop) then return end
        local base = GetEntityCoords(prop)
        local baseHeading = GetEntityHeading(prop)
        local start = GetGameTimer()
        local endAt = start + durationMs

        local stages = (Config and Config.Production and Config.Production.stages) or {}
        local prepareEnd = durationMs * (stages.prepare or 0.15)
        local calibrateEnd = prepareEnd + durationMs * (stages.calibrate or 0.15)
        local pressEnd = calibrateEnd + durationMs * (stages.press or 0.55)

        local fxMult = (recipeFx and recipeFx.shakeMult) or 1.0
        local strokeConfig = (Config and Config.Production and Config.Production.pressStroke) or {}
        local strokeAmp = (strokeConfig.amplitude and strokeConfig.amplitude[grade] or 0.25) * fxMult
        local strokeCycle = (strokeConfig.cycleMs and strokeConfig.cycleMs[grade]) or 650

        local idleIntensity = 0.0
        if Config and Config.Production and Config.Production.shake then
            idleIntensity = (Config.Production.shake[grade] or 0.12) * fxMult
        end

        while activeProduction and activeProduction.prop == prop and GetGameTimer() < endAt do
            local t = GetGameTimer() - start
            local zOffset, rotZ = 0.0, 0.0

            if t >= calibrateEnd and t < pressEnd then
                -- pressing stage: a clear, mechanical ram stroke - plunges down then rises
                local cycle = (t % strokeCycle) / strokeCycle
                zOffset = -strokeAmp * (0.5 - 0.5 * math.cos(cycle * math.pi * 2))
            else
                -- prepare/calibrate/finalize: a much smaller idle wobble
                local cycle = (t % 650) / 650
                local pulse = math.sin(cycle * math.pi * 2)
                zOffset = math.max(0.0, pulse * (0.008 + idleIntensity * 0.025))
                if idleIntensity > 0.18 then
                    rotZ = math.sin((t % 420) / 420 * math.pi * 2) * (idleIntensity * 0.4)
                end
            end

            SetEntityCoordsNoOffset(prop, base.x, base.y, base.z + zOffset, false, false, false)
            SetEntityRotation(prop, 0.0, 0.0, baseHeading + rotZ, 2, true)
            Wait(0)
        end

        if DoesEntityExist(prop) then
            SetEntityCoordsNoOffset(prop, base.x, base.y, base.z, false, false, false)
            SetEntityRotation(prop, 0.0, 0.0, baseHeading, 2, true)
        end
    end)
end

local function JamPropAnimation(prop)
    Citizen.CreateThread(function()
        if not prop or not DoesEntityExist(prop) then return end
        local base = GetEntityCoords(prop)
        local start = GetGameTimer()
        while GetGameTimer() - start < 900 do
            local t = GetGameTimer() - start
            local shake = math.sin((t % 90) / 90 * math.pi * 2) * 0.035
            SetEntityCoordsNoOffset(prop, base.x + shake, base.y, base.z + math.abs(shake * 0.5), false, false, false)
            Wait(0)
        end
        if DoesEntityExist(prop) then
            SetEntityCoordsNoOffset(prop, base.x, base.y, base.z, false, false, false)
        end
    end)
end

-- ============ proximity-based UI ============

-- the status overlay is only shown while the player is actually standing near the
-- press - walk away and it hides, so you have to keep coming back to check on it
local function ProximityUiThread(craftId, prop, recipe, craftTime, calibrationGrade)
    Citizen.CreateThread(function()
        local prodConfig = (Config and Config.Production) or {}
        local uiDistance = prodConfig.uiDistance or 3.0

        while activeProduction and activeProduction.craftId == craftId do
            local near = false
            if prop and DoesEntityExist(prop) then
                local playerCoords = GetEntityCoords(PlayerPedId())
                local propCoords = GetEntityCoords(prop)
                near = #(playerCoords - propCoords) <= uiDistance
            end

            if near and not activeProduction.uiVisible then
                activeProduction.uiVisible = true
                SendNui('showProduction', {
                    label = recipe.label or recipe.item,
                    duration = craftTime,
                    grade = calibrationGrade
                }, craftId)
            elseif not near and activeProduction.uiVisible then
                activeProduction.uiVisible = false
                SendNui('hideProduction', {}, craftId)
            end

            Wait(300)
        end
    end)
end

-- ============ stage management ============

local function ProductionStageThread(craftId, durationMs, grade, recipeKey, calibration)
    Citizen.CreateThread(function()
        local recipe = Recipes and Recipes[recipeKey] or {}
        local stages = (Config and Config.Production and Config.Production.stages) or {}
        local prepareEnd = durationMs * (stages.prepare or 0.15)
        local calibrateEnd = prepareEnd + durationMs * (stages.calibrate or 0.15)
        local pressEnd = calibrateEnd + durationMs * (stages.press or 0.55)
        local finalizeEnd = durationMs * (stages.finalize or 0.15)
        -- guard against rounding drift
        if pressEnd + finalizeEnd < durationMs then finalizeEnd = durationMs - pressEnd end
        local start = GetGameTimer()

        while activeProduction and activeProduction.craftId == craftId do
            local elapsed = GetGameTimer() - start
            local pct = math.min(100, math.floor((elapsed / durationMs) * 100))
            local stage, description = 'PREPARING', 'Checking ingredients...'

            if elapsed < prepareEnd then
                stage = 'PREPARING'
                description = 'Checking ingredients...'
            elseif elapsed < calibrateEnd then
                stage = 'CALIBRATING'
                local cal = recipe.calibration or {}
                description = ('Pressure: %s%% | Temperature: %s%% | Compression: %s%%'):format(
                    cal.pressure or 0, cal.temperature or 0, cal.compression or 0)
            elseif elapsed < pressEnd then
                stage = 'PRESSING BATCH'
                description = 'Compressing tablets...'
            elseif elapsed < durationMs then
                stage = 'FINALIZING'
                description = 'Checking purity...'
            else
                stage = 'FINALIZING'
                description = 'Wrapping up...'
            end

            if activeProduction.uiVisible then
                SendNui('productionUpdate', {
                    stage = stage,
                    description = description,
                    progress = pct,
                    grade = grade,
                    recipe = recipe.label or recipeKey
                }, activeProduction.craftId)
            end

            if elapsed >= durationMs then break end
            Wait(250)
        end
    end)
end

-- ============ ambient sounds & particles ============

local function AmbientEffectsThread(craftId)
    Citizen.CreateThread(function()
        local prod = activeProduction
        if not prod then return end

        local recipe = Recipes and Recipes[prod.recipeKey] or {}
        local recipeFx = recipe.fx or {}
        local grade = prod.grade or 'ok'
        local prodConfig = (Config and Config.Production) or {}
        local dustInterval = prodConfig.dustInterval and prodConfig.dustInterval[grade] or 1000
        local clunkInterval = prodConfig.clunkInterval and prodConfig.clunkInterval[grade] or 0
        local soundDistance = prodConfig.soundDistance or 10.0
        local dustBase = prodConfig.dustBaseScale or 0.35
        local dustScale = (prodConfig.dustScale and prodConfig.dustScale[grade] or 0.5) * (recipeFx.dustMult or 1.0)
        local asset = prodConfig.particleAsset or 'core'
        local effect = prodConfig.particleEffect or 'ent_dst_gen_dust'
        local smokeAsset = prodConfig.smokeParticleAsset or asset
        local smokeEffect = prodConfig.smokeEffect
        local smokeInterval = prodConfig.smokeInterval and prodConfig.smokeInterval[grade] or 2500
        local smokeScale = (prodConfig.smokeScale and prodConfig.smokeScale[grade] or 0.4) * (recipeFx.smokeMult or 1.0)
        local prop = prod.prop

        local nextDust = 0
        local nextClunk = 0
        local nextSmoke = 0

        while activeProduction and activeProduction.craftId == craftId do
            local t = GetGameTimer()

            if prop and DoesEntityExist(prop) then
                if t >= nextDust then
                    local scale = dustBase * dustScale
                    SpawnParticleAtEntity(prop, asset, effect, scale, 700)
                    nextDust = t + dustInterval
                end

                if clunkInterval > 0 and t >= nextClunk then
                    PlaySoundNearEntity(prop, prodConfig.clunkSound or 'CANCEL', prodConfig.soundSet, soundDistance)
                    nextClunk = t + clunkInterval
                end

                if smokeEffect and t >= nextSmoke then
                    SpawnParticleAtEntity(prop, smokeAsset, smokeEffect, smokeScale, 1800)
                    nextSmoke = t + smokeInterval
                end
            end

            Wait(150)
        end
    end)
end

-- ============ public start/stop ============

function TMC_PillPress.StartProductionEffects(craftTime, craftId, recipeKey, calibrationGrade, calibration)
    if activeProduction then
        TMC_PillPress.StopProductionEffects({ success = false, craftId = activeProduction.craftId, message = 'Interrupted.' })
        Wait(150)
    end

    local prop = 0
    if TMC_PillPress.GetPressProp then
        prop = TMC_PillPress.GetPressProp()
    end
    if prop == 0 then
        return
    end

    activeProduction = {
        craftId = craftId,
        startAt = GetGameTimer(),
        endAt = GetGameTimer() + craftTime,
        grade = calibrationGrade or 'ok',
        recipeKey = recipeKey,
        calibration = calibration,
        prop = prop,
        particles = {},
        uiVisible = false
    }

    local recipe = Recipes and Recipes[recipeKey] or {}
    local prodConfig = (Config and Config.Production) or {}
    local intensity = (prodConfig.shake and prodConfig.shake[calibrationGrade] or 0.12) * ((recipe.fx and recipe.fx.shakeMult) or 1.0)

    -- overlay only shows up while the player is standing near the press (see ProximityUiThread)
    ProximityUiThread(craftId, prop, recipe, craftTime, calibrationGrade)

    -- brief "starting the press" animation - after this the player is free to walk away
    -- while the press keeps running (and smoking) on its own
    local startAnimMs = math.min(craftTime, prodConfig.startAnimMs or 6000)
    local playerPed = PlayerPedId()
    RequestAnimDict('mini@repair')
    while not HasAnimDictLoaded('mini@repair') do Wait(0) end
    TaskPlayAnim(playerPed, 'mini@repair', 'fixing_a_ped', 8.0, -8.0, -1, 1, 0, false, false, false)

    -- ambient camera shake only during the start animation
    if intensity > 0 then
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', intensity)
    end

    Citizen.SetTimeout(startAnimMs, function()
        if DoesEntityExist(playerPed) then
            ClearPedTasks(playerPed)
        end
        RemoveAnimDict('mini@repair')
        StopGameplayCamShaking(true)
    end)

    LockControlsThread(craftId, startAnimMs)
    AnimatePressThread(prop, calibrationGrade, recipe.fx or {}, craftTime)
    ProductionStageThread(craftId, craftTime, calibrationGrade, recipeKey, calibration)
    AmbientEffectsThread(craftId)
end

local function SpawnFailureEffects(prop)
    if not prop or not DoesEntityExist(prop) then return end
    local prodConfig = (Config and Config.Production) or {}
    local asset = prodConfig.particleAsset or 'core'

    -- smoke burst
    if prodConfig.smokeEffect then
        SpawnParticleAtEntity(prop, asset, prodConfig.smokeEffect, 1.2, 2500)
    end
    -- sparks
    if prodConfig.sparkEffect then
        SpawnParticleAtCoords(GetEntityCoords(prop), asset, prodConfig.sparkEffect, 0.8, 1500)
    end
    -- screen shake
    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.45)
    Citizen.SetTimeout(900, function()
        StopGameplayCamShaking(true)
    end)
end

function TMC_PillPress.StopProductionEffects(resultData)
    local prod = activeProduction
    local sessionId = prod and prod.craftId
    activeProduction = nil

    -- stop camera shake and player anim
    StopGameplayCamShaking(true)
    local playerPed = PlayerPedId()
    if DoesEntityExist(playerPed) then
        ClearPedTasks(playerPed)
    end
    RemoveAnimDict('mini@repair')

    if prod then
        StopAllParticles(prod.particles)
        local prop = prod.prop
        if resultData then
            if resultData.success then
                PlayNativeSound(Config.Production.successSound or 'PICK_UP', Config.Production.soundSet)
            else
                PlayNativeSound(Config.Production.failSound or 'NO', Config.Production.soundSet)
                if prop and DoesEntityExist(prop) then
                    JamPropAnimation(prop)
                    SpawnFailureEffects(prop)
                end
            end
        end
    end

    SendNui('showResult', resultData or { success = false }, sessionId)
    Citizen.SetTimeout(7000, function()
        SendNui('hideProduction', {}, sessionId)
    end)
end

-- safety net: if resource stops mid-production, clean up
AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if activeProduction then
        TMC_PillPress.StopProductionEffects({ success = false, message = 'Production interrupted.' })
    end
end)
