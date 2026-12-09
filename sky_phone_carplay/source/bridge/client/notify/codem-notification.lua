CarplayBridge.notifications['codem-notification'] = {
    resource = 'codem-notification',
    show = function(data)
        local kind = data.type == 'warning' and 'info' or data.type
        TriggerEvent('codem-notification:Create', data.message, kind, data.title, data.duration)
    end
}
