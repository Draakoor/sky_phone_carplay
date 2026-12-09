CarplayBridge.notifications['RxNotify'] = {
    resource = 'RxNotify',
    show = function(data)
        local kind = data.type == 'warning' and 'warn' or data.type
        exports.RxNotify:Notify(data.title, data.message, kind, data.duration)
    end
}
