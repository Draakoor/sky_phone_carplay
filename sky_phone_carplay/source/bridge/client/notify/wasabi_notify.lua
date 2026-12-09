CarplayBridge.notifications['wasabi_notify'] = {
    resource = 'wasabi_notify',
    show = function(data)
        exports.wasabi_notify:notify(data.title, data.message, data.duration, data.type)
    end
}
