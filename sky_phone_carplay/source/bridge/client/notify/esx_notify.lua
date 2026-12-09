CarplayBridge.notifications['esx_notify'] = {
    resource = 'esx_notify',
    show = function(data)
        exports.esx_notify:Notify(data.type, data.duration, data.message, data.title)
    end
}
