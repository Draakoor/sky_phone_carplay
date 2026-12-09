CarplayBridge.notifications['rtx_notify'] = {
    resource = 'rtx_notify',
    show = function(data)
        exports.rtx_notify:Notify(data.title, data.message, data.duration, data.type)
    end
}
