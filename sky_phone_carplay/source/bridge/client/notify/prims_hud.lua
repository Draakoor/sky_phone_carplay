CarplayBridge.notifications['prims_hud'] = {
    resource = 'prims_hud',
    show = function(data)
        exports.prims_hud:prims_Notification_show({
            msg = CarplayBridge.notificationText(data), type = data.type, time = data.duration
        })
    end
}
