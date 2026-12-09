CarplayBridge.notifications['brutal_notify'] = {
    resource = 'brutal_notify',
    show = function(data)
        exports.brutal_notify:SendAlert(data.title, data.message, data.duration, data.type, true)
    end
}
