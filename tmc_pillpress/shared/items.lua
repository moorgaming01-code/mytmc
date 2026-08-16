TMC = TMC or (exports and exports.core and exports.core:getCoreObject() or nil)
TMC_PillPress = TMC_PillPress or {}

local function RegisterItems()
    if not TMC or not TMC.Shared or not TMC.Shared.Items then
        return
    end

    local count = 0
    for k, v in pairs(TMC_PillPress.Items or {}) do
        TMC.Shared.Items[k] = v
        count = count + 1
    end

    print(('[tmc_pillpress] registered %s items'):format(count))
end

if TMC and TMC.Shared and TMC.Shared.Items then
    RegisterItems()
else
    Citizen.CreateThread(function()
        while not TMC or not TMC.Shared or not TMC.Shared.Items do
            TMC = TMC or (exports and exports.core and exports.core:getCoreObject() or nil)
            Wait(100)
        end

        RegisterItems()
    end)
end
