TMC_PillPress = TMC_PillPress or {}
TMC_PillPress.Persistence = TMC_PillPress.Persistence or {}

local Config = TMC_PillPress.Config

-- ============ table setup ============

local function EnsureTable()
    TMC.Functions.ExecuteSql([[
        CREATE TABLE IF NOT EXISTS `tmc_pillpress_presses` (
            `citizenid` VARCHAR(50) NOT NULL,
            `x` FLOAT NOT NULL,
            `y` FLOAT NOT NULL,
            `z` FLOAT NOT NULL,
            `heading` FLOAT NOT NULL DEFAULT 0,
            `condition` INT NOT NULL DEFAULT 100,
            `updated_at` INT NOT NULL DEFAULT 0,
            PRIMARY KEY (`citizenid`)
        )
    ]], {})
end

-- ============ CRUD ============

-- upserts the placed press for a citizenid; called any time position/condition changes
-- (placement, repair, damage) so a restart/crash never loses more than the last update
function TMC_PillPress.Persistence.Save(citizenid, press)
    if not citizenid or not press or not press.coords then return end

    TMC.Functions.ExecuteSql([[
        INSERT INTO `tmc_pillpress_presses` (citizenid, x, y, z, heading, `condition`, updated_at)
        VALUES (@citizenid, @x, @y, @z, @heading, @condition, @updated_at)
        ON DUPLICATE KEY UPDATE
            x = @x, y = @y, z = @z, heading = @heading, `condition` = @condition, updated_at = @updated_at
    ]], {
        ['@citizenid'] = citizenid,
        ['@x'] = press.coords.x,
        ['@y'] = press.coords.y,
        ['@z'] = press.coords.z,
        ['@heading'] = press.heading or 0.0,
        ['@condition'] = press.condition or Config.Durability.maxCondition,
        ['@updated_at'] = os.time()
    })
end

function TMC_PillPress.Persistence.Delete(citizenid)
    if not citizenid then return end
    TMC.Functions.ExecuteSql('DELETE FROM `tmc_pillpress_presses` WHERE citizenid = @citizenid', {
        ['@citizenid'] = citizenid
    })
end

function TMC_PillPress.Persistence.LoadOne(citizenid, callback)
    TMC.Functions.ExecuteSql('SELECT * FROM `tmc_pillpress_presses` WHERE citizenid = @citizenid LIMIT 1', {
        ['@citizenid'] = citizenid
    }, function(rows)
        callback(rows and rows[1] or nil)
    end)
end

-- ============ startup / cleanup ============

function TMC_PillPress.Persistence.Init()
    EnsureTable()
end

-- removes presses that haven't been touched (placed/repaired/damaged) in a long time
-- AND whose owner isn't currently online, so we never yank an active player's press
-- out from under them mid-session
function TMC_PillPress.Persistence.CleanupAbandoned()
    local abandonedDays = (Config.Press and Config.Press.abandonedDays) or 21
    if not abandonedDays or abandonedDays <= 0 then return end

    local cutoff = os.time() - (abandonedDays * 86400)

    TMC.Functions.ExecuteSql('SELECT citizenid FROM `tmc_pillpress_presses` WHERE updated_at < @cutoff', {
        ['@cutoff'] = cutoff
    }, function(rows)
        if not rows or #rows == 0 then return end

        for _, row in ipairs(rows) do
            -- skip anyone currently online - don't clean up a press they might be
            -- actively standing at just because it's old
            local onlinePlayer = TMC.Functions.GetPlayerByCitizenId and TMC.Functions.GetPlayerByCitizenId(row.citizenid)
            if not onlinePlayer then
                TMC_PillPress.Persistence.Delete(row.citizenid)
                print(('[tmc_pillpress] Cleaned up an abandoned press (citizenid: %s, untouched for %s+ days)'):format(row.citizenid, abandonedDays))
            end
        end
    end)
end
