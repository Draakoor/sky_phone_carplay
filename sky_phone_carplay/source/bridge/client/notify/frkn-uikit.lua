CarplayBridge.notifications['frkn-uikit'] = {
    resource = 'frkn-uikit',
    show = function(data)
        exports['frkn-uikit']:Notify(data.type, data.duration, CarplayBridge.notificationText(data))
    end
}
