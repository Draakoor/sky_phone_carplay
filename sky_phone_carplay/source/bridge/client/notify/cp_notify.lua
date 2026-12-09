CarplayBridge.notifications['cp_notify'] = {
    resource = 'cp_notify',
    show = function(data)
        exports.cp_notify:Notify(data.title, data.message, data.type, '', CarplayBridge.notificationIcon(data.type), data.duration, true)
    end
}
