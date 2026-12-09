CarplayBridge.notifications['codem-supreme-notification'] = {
    resource = 'codem-supreme-notification',
    show = function(data)
        local kind = data.type == 'warning' and 'info' or data.type
        exports['codem-supreme-notification']:Notify(kind, CarplayBridge.notificationText(data), data.duration)
    end
}
