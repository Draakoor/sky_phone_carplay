CarplayBridge.notifications['risk-notify'] = {
    resource = 'risk-notify',
    show = function(data)
        local kind = data.type == 'warning' and 'info' or data.type
        exports['risk-notify']:Notify({ title = data.title, message = data.message, type = kind, duration = data.duration })
    end
}
