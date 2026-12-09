CarplayBridge.notifications['core_notify'] = {
    resource = 'core_notify',
    show = function(data)
        exports.core_notify:ShowNotification({
            text = CarplayBridge.notificationText(data), type = data.type, duration = data.duration, flash = true
        })
    end
}
