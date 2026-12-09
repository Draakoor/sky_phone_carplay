local resource = 'ZSX_UIV2'
local active = {}

local function remove(serial)
    if not active[serial] then return end
    active[serial] = nil
    if GetResourceState(resource) == 'started' then
        exports[resource]:DefaultNotification_Remove(serial)
    end
end

CarplayBridge.notifications.ZSX_UIV2_default = {
    resource = resource,
    show = function(data)
        local serial = exports[resource]:DefaultNotification({
            header = { text = data.title, icon = CarplayBridge.notificationIcon(data.type) },
            text = data.message,
            persistent = true
        })
        if not serial then return end
        active[serial] = true
        SetTimeout(data.duration, function() remove(serial) end)
    end
}

AddEventHandler('onClientResourceStop', function(stopped)
    if stopped == resource then
        active = {}
    elseif stopped == GetCurrentResourceName() then
        for serial in pairs(active) do remove(serial) end
    end
end)
