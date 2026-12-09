local activeResource

CarplayBridge.progressbars.hex = {
    resource = {
        'hex_4_hud', 'hex_2_hud', 'hex_final_hud', 'hex_finalhud_v2',
        'hex_future_hud', 'hex_genesis_hud', 'hex_hud_prem'
    },
    run = function(data, resource)
        if exports[resource]:StartProgressbar(data.duration, data.label) == false then return false end
        activeResource = resource
        Wait(data.duration)
        local completed = activeResource == resource and GetResourceState(resource) == 'started'
        activeResource = nil
        return completed
    end
}

AddEventHandler('onClientResourceStop', function(stopped)
    if stopped == activeResource then
        activeResource = nil
    elseif activeResource and stopped == GetCurrentResourceName() and GetResourceState(activeResource) == 'started' then
        exports[activeResource]:StopProgressbar()
    end
end)
