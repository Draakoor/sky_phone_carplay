CarplayBridge.notifications['qs-interface'] = {
    resource = 'qs-interface',
    show = function(data)
        exports['qs-interface']:AddNotify(data.message, data.title, data.duration, CarplayBridge.notificationIcon(data.type))
    end
}
