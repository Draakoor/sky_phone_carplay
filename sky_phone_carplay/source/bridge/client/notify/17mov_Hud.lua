CarplayBridge.notifications['17mov_Hud'] = {
    resource = '17mov_Hud',
    show = function(data)
        local kind = data.type == 'warning' and 'info' or data.type
        exports['17mov_Hud']:ShowNotification(data.message, kind, data.title, data.duration)
    end
}
