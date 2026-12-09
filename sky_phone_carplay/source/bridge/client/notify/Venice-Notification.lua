CarplayBridge.notifications['Venice-Notification'] = {
    resource = 'Venice-Notification',
    show = function(data)
        local kinds = { success = 'check', warning = 'info' }
        exports['Venice-Notification']:Notify(CarplayBridge.notificationText(data), data.duration, kinds[data.type] or data.type)
    end
}
